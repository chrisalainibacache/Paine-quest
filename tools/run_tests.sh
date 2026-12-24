#!/usr/bin/env bash
# Corre las pruebas (+ culatazo, encuentros) (más las de regresión dev-7: puertas, persecución, líneas) y FALLA también si Godot imprime "SCRIPT ERROR".
# Uso: GODOT=/ruta/godot ./tools/run_tests.sh
GODOT="${GODOT:-godot}"
status=0
for t in smoke systems session_resume collisions levels credits splash enemies vertical chapter2 chapter3 chapter4 chapter5 doors_reach chase lines recoil impact_sound documents encounters progress_loss movement_re3 scares live_scene reel_scene live_cue finger_bend joint_range logic traps placement bag_slots people isabella pursuit pursuit_escape; do
    # La persecución dura minutos de juego: va con el reloj acelerado, como el jugador automático.
    case $t in pursuit*) speed="--fixed-fps 60" ;; *) speed="" ;; esac
    out=$("$GODOT" --headless $speed --path . -s "res://tests/${t}_test.gd" 2>&1)
    code=$?
    echo "== $t: $(echo "$out" | grep 'RESULTADO' | tail -1)"
    echo "$out" | grep -E "^  XX" | head -20
    if echo "$out" | grep -q "SCRIPT ERROR"; then
        echo "✗ $t: errores de script:"
        echo "$out" | grep -A2 "SCRIPT ERROR" | head -40
        status=1
    fi
    if [ $code -ne 0 ] || ! echo "$out" | grep -q "RESULTADO: OK"; then
        echo "✗ $t falló (código $code)"
        status=1
    fi
done

# Jugador automático: los capítulos 1 y 2 completos, de cuatro maneras a la vez (cada una con su carpeta de guardado).
# --fixed-fps acelera el juego todo lo que da el procesador: unos 45 minutos de juego en uno o dos de reloj.
home=$(mktemp -d)
ways="completa apurada mochila porfiada"
for w in $ways; do
    mkdir -p "$home/$w"
    ( XDG_DATA_HOME="$home/$w" timeout 600 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/playthrough_test.gd -- "$w" > "$home/$w.log" 2>&1
      echo $? > "$home/$w.code" ) &
done
wait
for w in $ways; do
    echo "== jugador $w: $(grep 'RESULTADO' "$home/$w.log" | tail -1)"
    grep -E "terminado:|^FALLA" "$home/$w.log"
    if grep -q "SCRIPT ERROR" "$home/$w.log"; then
        echo "✗ jugador $w: errores de script:"
        grep -A2 "SCRIPT ERROR" "$home/$w.log" | head -40
        status=1
    fi
    if [ "$(cat "$home/$w.code")" != 0 ] || ! grep -q "RESULTADO: OK" "$home/$w.log"; then
        echo "✗ jugador $w falló (código $(cat "$home/$w.code"))"
        status=1
    fi
done
rm -rf "${home:?}"
exit $status
