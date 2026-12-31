#!/usr/bin/env bash
# Corre las pruebas (+ culatazo, encuentros) (más las de regresión dev-7: puertas, persecución, líneas) y FALLA también si Godot imprime "SCRIPT ERROR".
# Uso: GODOT=/ruta/godot ./tools/run_tests.sh
GODOT="${GODOT:-godot}"
status=0
home=$(mktemp -d)
tests="smoke clip_probe systems session_resume collisions levels credits splash enemies vertical chapter2 chapter3 chapter4 chapter5 doors_reach chase lines recoil impact_sound documents encounters progress_loss movement_re3 scares live_scene reel_scene live_cue voices finger_bend joint_range logic traps placement bag_slots finale people isabella reload skull_feet way_out signs pursuit pursuit_escape tension infected_legs corpse_walls"

# Una prueba, con su propia carpeta de guardado: así corren varias a la vez sin pisarse la partida.
run_one() {
    local t=$1 speed=""
    # La persecución dura minutos de juego: va con el reloj acelerado, como el jugador automático.
    case $t in pursuit*|way_out|skull_feet|tension|corpse_walls) speed="--fixed-fps 60" ;; esac
    mkdir -p "$home/$t"
    XDG_DATA_HOME="$home/$t" "$GODOT" --headless $speed --path . -s "res://tests/${t}_test.gd" > "$home/$t.log" 2>&1
    echo $? > "$home/$t.code"
}
export -f run_one
export GODOT home
cores=$(nproc)
printf '%s\n' $tests | xargs -P "$((cores > 3 ? 3 : cores))" -I{} bash -c 'run_one {}'
for t in $tests; do
    echo "== $t: $(grep -a 'RESULTADO' "$home/$t.log" | tail -1)"
    grep -aE "^  XX" "$home/$t.log" | head -20
    if grep -aq "SCRIPT ERROR" "$home/$t.log"; then
        echo "✗ $t: errores de script:"
        grep -a -A2 "SCRIPT ERROR" "$home/$t.log" | head -40
        status=1
    fi
    code=$(cat "$home/$t.code" 2>/dev/null || echo "sin terminar")
    if [ "$code" != 0 ] || ! grep -aq "RESULTADO: OK" "$home/$t.log"; then
        echo "✗ $t falló (código $code)"
        status=1
    fi
done

# Jugador automático: los capítulos 1 y 2 completos, de cuatro maneras a la vez (cada una con su carpeta de guardado).
# La «completa» además mira los cuerpos (CHOQUES=1, tests/bot/clip_probe.gd): falla si alguien queda dentro de un muro, un riel o un mueble.
# --fixed-fps acelera el juego todo lo que da el procesador: unos 45 minutos de juego en uno o dos de reloj.
ways="completa apurada mochila porfiada"
for w in $ways; do
    mkdir -p "$home/$w"
    choques=""; [ "$w" = completa ] && choques=1
    ( XDG_DATA_HOME="$home/$w" CHOQUES=$choques timeout 600 "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/playthrough_test.gd -- "$w" > "$home/$w.log" 2>&1
      echo $? > "$home/$w.code" ) &
done
wait
for w in $ways; do
    echo "== jugador $w: $(grep 'RESULTADO' "$home/$w.log" | tail -1)"
    grep -E "terminado:|^FALLA|choques:|  AVISO " "$home/$w.log"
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
