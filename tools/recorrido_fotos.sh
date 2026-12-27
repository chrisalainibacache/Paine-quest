#!/usr/bin/env bash
# Recorrido con fotos: el jugador automático juega los capítulos 1 y 2 y saca una foto por cada cámara nueva, cada 2,5 s de cada escena
# y una de cerca de cada cuerpo que queda dentro de algo (tests/bot/clip_probe.gd). Al final arma hojas de contacto para revisarlas.
# Uso: GODOT=/ruta/godot ./tools/recorrido_fotos.sh <carpeta>     (necesita xvfb-run y python3 con Pillow)
#      SOLO_CHOQUES=1 saca solo las fotos de cerca de los choques.
set -e
GODOT="${GODOT:-godot}"
out="${1:?carpeta de salida}"
mkdir -p "$out/fotos" "$out/hojas"
extra=""; [ -n "$SOLO_CHOQUES" ] && extra="FOTOS_SOLO_CHOQUES=1"
env CHOQUES_TODO=1 FOTOS="$out/fotos" $extra timeout 1800 xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --path . --rendering-driver opengl3 \
    --resolution 1280x720 --fixed-fps 60 -s res://tests/playthrough_test.gd -- completa > "$out/partida.log" 2>&1 || true
grep -a -E "terminado|choques:|CHOQUE " "$out/partida.log" || true
python3 - "$out/fotos" "$out/hojas" <<'PY'
import os, sys
from PIL import Image, ImageDraw
src, dst = sys.argv[1], sys.argv[2]
for kind, cols, rows, w, h in (("vista", 4, 4, 480, 270), ("choque", 3, 3, 640, 360)):
    files = sorted(f for f in os.listdir(src) if f.endswith(".jpg") and (("choque" in f) == (kind == "choque")))
    n = cols * rows
    for i in range(0, len(files), n):
        sheet = Image.new("RGB", (cols * w, rows * h), "black")
        d = ImageDraw.Draw(sheet)
        for j, f in enumerate(files[i:i + n]):
            x, y = (j % cols) * w, (j // cols) * h
            sheet.paste(Image.open(os.path.join(src, f)).convert("RGB").resize((w, h)), (x, y))
            d.rectangle([x, y, x + w, y + 14], fill="black")
            d.text((x + 3, y + 1), f[:-4][:70], fill="yellow")
        sheet.save(os.path.join(dst, "%s_%02d.jpg" % (kind, i // n + 1)), quality=80)
    print(kind, len(files), "fotos")
PY
