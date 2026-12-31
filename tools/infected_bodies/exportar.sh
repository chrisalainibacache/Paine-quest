#!/bin/bash
# exportar.sh tipo...: .glb al repo e importación
cd /home/user/work/inf; G=/home/claude/paine-quest; A=$G/assets/characters/infected
for t in "$@"; do mkdir -p $A/$t; python3 sacar.py $t $A/$t/$t.glb > $t/sacar.log 2>&1 & done; wait; for t in "$@"; do grep "TAM\|Error\|line " $t/sacar.log; done
I(){ (cd $G; timeout 170 /home/user/tools/g/Godot_v4.7.2-stable_linux.x86_64 --path . --headless --import > /tmp/imp.log 2>&1); }
n=0; for t in "$@"; do grep -q biped $A/$t/$t.glb.import 2>/dev/null || n=1; done
if [ $n = 1 ]; then I; python3 importar.py "$@"; fi; I; grep -i "error" /tmp/imp.log | sort | uniq -c | head -5; ls $A/$1
