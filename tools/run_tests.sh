#!/usr/bin/env bash
# Corre las pruebas (+ culatazo, encuentros) (más las de regresión dev-7: puertas, persecución, líneas) y FALLA también si Godot imprime "SCRIPT ERROR".
# Uso: GODOT=/ruta/godot ./tools/run_tests.sh
GODOT="${GODOT:-godot}"
status=0
for t in smoke systems session_resume collisions levels credits splash enemies vertical chapter2 chapter3 chapter4 chapter5 doors_reach chase lines recoil impact_sound documents encounters progress_loss movement_re3 scares live_scene logic; do
    out=$("$GODOT" --headless --path . -s "res://tests/${t}_test.gd" 2>&1)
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
exit $status
