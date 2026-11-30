#!/bin/bash
# Renderiza en cola los fondos de varias salas (CPU, lavapipe). Uso: GODOT=... tools/prerender/render_queue.sh carpeta/sala [carpeta/sala ...]
# Cada sala: borra su carpeta de fondos (trampa del §9 de «update grafica.txt»), renderiza todas las cámaras, importa y
# deja las imágenes con compresión «con pérdida» (el APK pesa ~4 veces menos).
cd "$(dirname "$0")/../.."
for p in "$@"; do
  r=$(basename "$p")  # PAINE_EXPOSURE (opcional) sube la exposición en salas oscuras
  rm -rf "assets/backgrounds/$r"
  VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 2560x1440x24" "$GODOT" --path . \
    --rendering-method forward_plus --rendering-driver vulkan --resolution 2520x1080 \
    -s res://tools/prerender/render_backgrounds.gd -- "res://levels/$p.tscn" 40 > "/tmp/rq_$r.log" 2>&1
  "$GODOT" --headless --path . --import > /dev/null 2>&1
  for f in assets/backgrounds/$r/*.png.import; do
    sed -i 's/^compress\/mode=0/compress\/mode=1/; s/^compress\/lossy_quality=.*/compress\/lossy_quality=0.82/' "$f"
  done
  "$GODOT" --headless --path . --import > /dev/null 2>&1
  echo "fin $p $(ls assets/backgrounds/$r/*.png 2>/dev/null | wc -l) cams $(date +%H:%M)" >> /tmp/rq_progress.log
done
echo "TODO LISTO" >> /tmp/rq_progress.log
