#!/usr/bin/env bash
# Graba una escena hecha de planos (live_reel.gd) y arma un MP4 que se ve en cualquier teléfono (H.264 + AAC, 30 cuadros por segundo).
# Uso: GODOT=<ruta> [SIZE=1600x720] tools/cinematics/make_reel_mp4.sh <id> <salida.mp4> <carpeta de trabajo>
# TRAMOS="8.3 13;16.2 22.4" regraba solo esos segundos sobre lo ya grabado (y el sonido entero).
# LIMPIO=1 saca las franjas y los subtítulos (con SIZE=1280x720 queda una copia para otro programa).
# La imagen va en cuatro tramos a la vez, cortados en cambios de plano; el sonido, aparte.
cd "$(dirname "$0")/../.."
size="${SIZE:-1600x720}"; work="$3"; mkdir -p "$work/i"; 
[ -n "$TRAMOS" ] || rm -f "$work"/i/*.jpg
rm -f "$work"/a[0-9]*.png
run() { xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 --resolution "$size" --fixed-fps 30 "$@"; }
export -f run; export size GODOT work
python3 - "$1" > "$work/tramos" <<'P'
import json, sys
d = json.load(open("data/live/%s/escena.json" % sys.argv[1])); L = d["length"]; at = [s["at"] for s in d["shots"]][1:]
b = [0.0] + sorted({min(at, key=lambda x: abs(x - L * k / 4)) for k in (1, 2, 3)}) + [L]
b = [round(x * 30) / 30 for x in b]   # en cuadros enteros, para que los tramos calcen
for x, y in zip(b, b[1:]): print(round(x, 4), round(y, 4))
P
[ -z "$TRAMOS" ] || tr ';' '\n' <<< "$TRAMOS" > "$work/tramos"
xargs -P 4 -L1 bash -c 'run -s res://tools/capture_reel.gd -- '"$1"' "$work/i" tramo $0 $1 > "$work/log_$0" 2>&1' < "$work/tramos"
size=320x144 run --write-movie "$work/a.png" -s res://tools/capture_reel.gd -- "$1" "$work/i" sonido > "$work/log_a" 2>&1; rm -f "$work"/a*.png
grep -h -A3 "SCRIPT ERROR" "$work"/log_*
fin=$(python3 -c "import json; print('%05d' % round(json.load(open('data/live/$1/escena.json'))['length'] * 30))"); rm -f "$work/i/$fin.jpg"   # ese cuadro ya es el juego de vuelta
a=$(grep -oP '^INICIO \K\d+' "$work/log_a"); n=$(ls "$work/i" | wc -l)
s=$(python3 -c "print($a/30)"); d=$(python3 -c "print($n/30)"); o=$(python3 -c "print($n/30-0.35)")
ffmpeg -y -loglevel error -framerate 30 -pattern_type glob -i "$work/i/*.jpg" -ss "$s" -i "$work/a.wav" -t "$d" \
    -vf "fade=in:st=0:d=0.3,fade=out:st=$o:d=0.35,scale=out_range=tv:in_range=pc,format=yuv420p" -af "alimiter=limit=0.85:level=false,afade=in:d=0.1,afade=out:st=$o:d=0.35" \
    -c:v libx264 -profile:v high -level 4.0 -preset slow -crf 20 -color_range tv -c:a aac -b:a 160k -ar 44100 -ac 2 -movflags +faststart "$2"
echo "$1: $n cuadros, sonido desde el cuadro $a"
