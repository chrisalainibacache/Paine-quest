#!/bin/bash
# pinta.sh <tamaño> tipo... : cuerpo y cabeza, de a cuatro a la vez
cd /home/user/work/inf; S=$1; shift; for t in "$@"; do echo "cuerpo.py $t $S"; echo "cabeza.py $t $S"; done | xargs -P 4 -L 1 python3 2>&1 | grep -v "^piel\|^iris"
