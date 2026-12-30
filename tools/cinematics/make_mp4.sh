#!/usr/bin/env bash
# Graba una escena en vivo y arma un MP4 que se ve en cualquier teléfono (H.264 + AAC, 30 cuadros por segundo).
# Uso: GODOT=<ruta> [SIZE=1600x720] tools/cinematics/make_mp4.sh <lista|tope> <salida.mp4> <carpeta de trabajo> <corte en segundos> <largo>
# La imagen se graba en dos tramos a la vez (el corte va en un cambio de plano) y el sonido aparte.
cd "$(dirname "$0")/../.."
size="${SIZE:-1600x720}"; work="$3"; mkdir -p "$work/i"; rm -f "$work"/i/*.jpg "$work"/a*
run() { xvfb-run -a -s "-screen 0 1920x1080x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 --resolution "$size" --fixed-fps 30 "$@"; }
run --write-movie "$work/a.png" -s res://tools/record_live_scene.gd -- "$1" sonido > "$work/log_a" 2>&1 && rm -f "$work"/a*.png
run -s res://tools/record_live_scene.gd -- "$1" "$work/i" 0 "$4" > "$work/log_1" 2>&1 &
run -s res://tools/record_live_scene.gd -- "$1" "$work/i" "$4" "$5" > "$work/log_2" 2>&1 &
wait
grep -h -A3 "SCRIPT ERROR" "$work"/log_*
rm -f "$work/i/$(printf %05d $(python3 -c "print(round($5*30))")).jpg"; a=$(grep -oP '^INICIO \K\d+' "$work/log_a"); n=$(ls "$work/i" | wc -l)
s=$(python3 -c "print($a/30)"); d=$(python3 -c "print($n/30)"); o=$(python3 -c "print($n/30-0.35)")
ffmpeg -y -loglevel error -framerate 30 -pattern_type glob -i "$work/i/*.jpg" -ss "$s" -i "$work/a.wav" -t "$d" \
    -vf "fade=in:st=0:d=0.3,fade=out:st=$o:d=0.35,scale=out_range=tv:in_range=pc,format=yuv420p" -af "afade=in:d=0.1,afade=out:st=$o:d=0.35" \
    -c:v libx264 -profile:v high -level 4.0 -preset slow -crf 20 -color_range tv -c:a aac -b:a 160k -ar 44100 -ac 2 -movflags +faststart "$2"
echo "$1: $n cuadros, sonido desde el cuadro $a"
