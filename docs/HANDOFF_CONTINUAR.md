# Paine — prompt para continuar en otro chat (2026-11-30)

Pega todo esto como primer mensaje de un chat nuevo de Claude Code (repo `chrisalainibacache/Paine-quest`, rama `main`).

---

## Quién es quién y cómo trabajar
- **Chris** (dueño) prueba SOLO en su Android; no tiene PC. Responde **en español, corto y práctico**. Decide poco: **Claude decide y avanza sin pedir autorizaciones**. Si Chris se enoja (pasó varias veces), reconoce lo tuyo, arregla y avisa; no culpes a ChatGPT sin pruebas. Horas en **Chile (UTC‑3)**; el contenedor está en UTC. Gasta tokens con cuidado (modelo Sonnet 5.5; nunca `/model`).
- **Claude** (tú) hace TODO lo que toca el motor, los niveles y la lógica. **ChatGPT** solo escribe texto/diseño en Markdown y sube a ramas `chatgpt/*` (puede pushear a ramas, no a `main`); **no puede ejecutar el juego ni revisar lógica**: verifica siempre en GitHub (hash de commit) lo que diga que «terminó». Prompts listos para él: `docs/CHATGPT_P20_PROMPT.md` y `docs/CHATGPT_P20B_PROMPT.md` (QA, auditoría de continuidad y de Leo, guía de jugada, créditos).
- Proyecto: **survival horror 2.5D de cámaras fijas (estilo Resident Evil PS1), Godot 4.7.2, renderer Compatibility, Android horizontal**. Lee `CLAUDE.md`, `docs/GDD.md`, `docs/ROADMAP.md`, `docs/GUION_FINAL.md`.

## Entorno (cómo correr cosas)
- Godot: `/tmp/claude-0/-home-user/701dc0e9-18a3-556a-8004-4ee670e89427/scratchpad/gd47/Godot_v4.7.2-stable_linux.x86_64` (si no existe, descargar Godot 4.7.2 headless). `export GODOT=...` en cada llamada Bash. Trabajos largos: en segundo plano + `until grep -q "^done" log; do sleep 8; done`.
- Pruebas (10): `GODOT=$GODOT ./tools/run_tests.sh` → deben dar `0 fallas` y NO `SCRIPT ERROR` (smoke, systems, levels, credits, enemies, vertical, chapter2…chapter5). Auditoría de detalle: `python3 tools/audit_detail.py --check`. Auditoría de cámaras: `godot --headless --path . -s res://tools/audit_cameras.gd` (puntos malos por sala). Auditoría de sólidos: `tools/audit_solids.gd`; de tipos de objeto: `tools/audit_prop_types.gd`.
- Salas: **nunca editar `.tscn` a mano**. Se generan con `tools/level_gen/*.py` (`./tools/level_gen/regenerar_todo.sh` regenera todo; revertir `levels/kit/items/pistol_item.tscn` si cambia solo). Capítulos 4 y 5 usan `tools/level_gen/mz.py` (helpers: `new_room`, `link`, `loft`, `Slots`/`fix`, `foe`, `finish`). Datos: `data_maestranza.py`, `data_nos.py`, `zone_*.py` generan `.tres`.
- **Cámaras**: se planifican con `tools/plan_cameras.gd -- sala…` (env `PLAN_OUT=/tmp/x.json` para correr en paralelo y luego fusionar en `tools/level_gen/cameras.json`); al regenerar, `camera_plan.py` las aplica. El planificador entiende pisos elevados (cámaras «Hi…» con prioridad). **Tras cambiar la geometría de una sala, vuelve a planificar sus cámaras.** Salas prerenderizadas (platform, track_north, derailed_train, convoy_side, field, vineyard): no añadir geometría sólida.
- GitHub: el MCP de GitHub ya no existe; usar `gh api` (REST). Push directo a `main`; CI «APK Android» publica un APK por cada push (`releases/download/build-N/paine.apk`, N = número de ejecución; último confirmado: **build-183**, el commit `25d625e` debería ser build-184). No crear PRs salvo que Chris lo pida. Commits terminan con `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>` y `Claude-Session: https://claude.ai/code/session_01JEaRkRBEtcTbxdj5X3J2Qv`.

## Estado del juego (todo en `main`)
- **5 capítulos jugables**: 1 Estación de Paine (10 salas), 2 Las vías (10), 3 Buin (11), 4 La Maestranza (13 + arena del jefe), 5 Centro de Nos (14 + sala de aislamiento, jefe final Rosa‑Skull en 3 fases, `levels/kit/final_boss.gd`). Cada capítulo es no lineal: hub + 3 alas/sellos independientes (`docs/zonas/cap*.md`, con secciones «Revisión/Implementación de Claude»). **El epílogo «Para Leo» fue ELIMINADO por Chris**; el juego termina en la pantalla de fin del capítulo 5.
- Canon: nadie dice «Skull»; el origen de la infección no se explica; Kiara y Nala NO existen; gatos inmunes; sin cruces médicas rojas/blancas; Paz no combate (en cap. 5 espera en el atrio).
- Mapa de zona (pestaña MAPA de la mochila): disposición automática por fuerzas, marca «◆ Estás aquí», disponible desde que se entra a la zona.
- Muebles de piso sin colisión reciben una caja sólida automática (`room.gd::_solidify_props`).

## Lo que pasó hoy (lecciones)
- Los generadores de ChatGPT del capítulo 1 trajeron muros interiores que tapaban la cámara; yo los bajé a 1,5 m y quedaron «mini muros» absurdos → **se eliminaron todos** (8 salas del cap. 1). Se quitó también una baliza luminosa que puse en las puertas (se veía horrible). Se retiraron 13 muebles que estaban encima de puertas.
- Mis cámaras hechas a mano en cap. 3–5 eran malas; el planificador nuevo las rehizo (spawns malos 0; peor sala ~11 %).
- **Pendiente de feedback de Chris**: si las puertas se distinguen (hoy son marco de madera + panel; flechas/letreros opcionales en Opciones), si el jefe final es jugable/justo, y si quedan muebles o paredes atravesables (pedir sala y objeto).

- Salas «vacías» revisadas: puente (14 restos/cajas a los costados) y casa de cambios (props `detail.dress`) ya vestidas; campo, tren descarrilado y convoy ya traen decorado horneado en el fondo (árboles, cercas, rocas, etc.), no hace falta re-renderizar.

## Pendientes sugeridos (en orden)
1. Pedir a Chris el feedback del APK más nuevo; arreglar lo que reporte (cada reporte: sala + objeto).
2. Reducir puntos «malos» de cámara: `nos_celdas` ~11 %, `patio_maniobras` ~9 %, `warehouse` ~7,5 %, `sala_locomotora` ~7 %; y los «NO ALCANZABLE» del `audit_cameras` (válvulas del cap. 2, tablero de fusibles del cap. 1, etc.).
3. Poner la auditoría de cámaras (con umbral) y de sólidos en el CI.
4. Integrar lo que suba ChatGPT en la rama `chatgpt/P20-cierre` (guía de pruebas `docs/QA_GUIA_PRUEBAS.md`, `AUDITORIA_CONTINUIDAD.md`, `AUDITORIA_LEO.md`, `guia_de_jugada.md`, `CREDITOS_TEXTO.md`): verificar hashes en GitHub y corregir lo que contradiga el motor; aplicar sus correcciones de textos que sean válidas.
5. (Hecho: la pantalla de fin del cap. 5 ahora tiene el botón CRÉDITOS.) Créditos finales (`ui/title/credits_screen.gd`) con el texto aprobado; revisar licencias dudosas de `docs/MONETIZACION.md`.
6. Afinar el jefe final y el del patio (daño de entorno: palanca de desvío/barril aún sin implementar en el del patio).
7. Pulido: rendimiento en Android (salas grandes: atrio 18×14, patio de herramientas 24×18), brillo, audio.


## Actualización diciembre 2026 (fondos)
- Todas las salas con fondo se re-renderizaron con basura, casquillos y panorama de ciudad (ver `update grafica.txt` sección 11). Siguen sin fondo (se ven en vivo): andén sur (losa de madera pegada a la cámara), paso subterráneo (sala diminuta), galpón de carga (casi negro) y vestuario de la Maestranza (banca que tapa la cámara). Para arreglarlas hay que mover las cámaras en el .tscn, no subir la exposición. La sala de aislamiento ya tiene fondo (exposición 2.7).
- Pendiente de Chris: correo de soporte, publicar el script de términos, decidir la llave de firma, confirmar licencias de los 4 paquetes (agregarlos a CREDITS.md).
- Pendiente de Claude: capturas de gameplay de los capítulos 4 y 5 para la ficha de Google Play.

## Revisión de puzles y escenarios (2026-12-02) — estado

- Informe de Opus: `docs/REVISION_PUZLES_OPUS.md` (inventario: `docs/REVISION_PUZLES_INVENTARIO.md`, generado con `tools/puzzle_inventory.py`). Se ejecutó completo en los capítulos 1–5 (commit «Rediseño de puzles y escenarios…»).
- Nuevas herramientas: `tools/audit_reach.gd` (alcance: 0 problemas), `tools/audit_doors.gd` (los avisos que quedan son hojas que no reconoce o salidas de exteriores), `tools/audit_progression.py` (los 6 avisos que quedan son banderas dinámicas), `tools/prerender/bake_detail_colliders.gd` (cajas de colisión del detalle de render → `data/render_colliders/`; volver a hornear tras cambiar `room_details.py` o `python3 tools/prerender/room_details.py`).
- Pendiente: **render final de las 55 salas** (`render_src/rq_done.log` desde la línea 90). Los fondos publicados son de antes del rediseño hasta que se suban. Sube cada sala solo cuando figure en `rq_done.log` y se haya revisado una imagen.
- Docs de zona (`docs/zonas/cap1_estacion.md`, `cap4_maestranza.md`, `cap5_*`) aún describen cadenas viejas.
- Partidas guardadas del capítulo 1: cambiaron banderas; probar con NUEVA PARTIDA.
