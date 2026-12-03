#!/bin/bash
# Renderiza una lista de salas (carpeta/sala:exposición ...) y publica cada grupo en main si las imágenes pasan la revisión automática.
# Se puede relanzar tras un reinicio del contenedor: salta las salas ya hechas (render_src/final_done.txt).
# Uso: GODOT=... tools/prerender/run_all.sh $(cat /tmp/render_list.txt)
cd "$(dirname "$0")/../.."
mkdir -p render_src
n=0
for entry in "$@"; do
  p="${entry%%:*}"; r=$(basename "$p")
  grep -qx "$p" render_src/final_done.txt 2>/dev/null && continue
  tools/prerender/render_queue.sh "$entry"
  if python3 tools/prerender/check_bg.py "assets/backgrounds/$r" >> /tmp/check_bg.log 2>&1; then
    git add "assets/backgrounds/$r"
    echo "$p" >> render_src/final_done.txt
    n=$((n+1))
    if [ $((n % 4)) -eq 0 ]; then
      git commit -q -m "Fondos: salas re-renderizadas con la geometría nueva ($n)

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01JEaRkRBEtcTbxdj5X3J2Qv" && git push -q origin HEAD:main 2>&1 | tail -1
    fi
  else
    echo "$p" >> render_src/final_bad.txt
    git checkout -q "assets/backgrounds/$r"
  fi
done
git commit -q -m "Fondos: últimas salas re-renderizadas

Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01JEaRkRBEtcTbxdj5X3J2Qv" 2>/dev/null && git push -q origin HEAD:main 2>&1 | tail -1
echo "TODO LISTO $(date +%H:%M)" >> /tmp/rq_progress.log
