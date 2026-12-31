#!/bin/bash
# todo.sh [malla]: arma el infectado y lo deja en el repo, importado
cd /home/user/work/obrero; G=/home/claude/paine-quest; A=$G/assets/characters/infected/obrero; mkdir -p $A
[ "$1" = malla ] && { python3 malla.py 2>&1 | grep -i "tris\|error\|line"; python3 ao.py >/dev/null 2>&1; }
[ "$1" != solo ] && { python3 cabeza.py 2048 & python3 cuerpo.py 2048; wait; }
python3 sacar.py $A/obrero.glb ${TEX:-1024,1024,512} ${TEXC:-1024,1024,512} 2>&1 | grep "TAM\|Error\|line"
cd $G; I(){ timeout 120 /home/user/tools/g/Godot_v4.7.2-stable_linux.x86_64 --path . --headless --import > /tmp/imp.log 2>&1; }; [ -f $A/obrero.glb.import ] || cp assets/characters/hernan/hernan.glb.import /tmp/h.import
grep -q biped $A/obrero.glb.import 2>/dev/null || { I; python3 /home/user/work/obrero/importar.py $A; }; I; grep -i "error" /tmp/imp.log | head -5; ls -la $A
