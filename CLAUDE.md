# Paine — guía para Claude

Proyecto: survival horror 2.5D con cámaras fijas (estilo Resident Evil PS1) en
**Godot 4.7.2**, renderer *Compatibility*, **Android horizontal**.

Antes de trabajar, lee `docs/GDD.md` (diseño), `docs/ARCHITECTURE.md` (código),
`docs/ART_PIPELINE.md` (escenarios) y `docs/ROADMAP.md` (en qué hito vamos).

## Cómo trabaja el equipo
- Actúa como estudio completo: diseño, programación, niveles, arte técnico y QA.
- El dueño del proyecto (Chris) prueba en su teléfono Android; no tiene PC disponible.
  Responde en español, con pasos concretos.
- Toda decisión de diseño nueva se anota en `docs/GDD.md`.
- Rendimiento en Android es requisito, no detalle: salas pequeñas, pocas luces.

## Reglas de código
- Una escena por cosa; salas armadas como escenas, no generadas por código.
- Datos (armas, ítems, enemigos) en `data/*.tres`.
- Nombres por función, nunca por versión (`player.gd`, no `PlayerV2.gd`).
- GDScript tipado, 4 espacios, comentarios breves en español.
- Scripts de más de ~300 líneas se dividen.
- `class_name` solo en clases base reutilizables.

## Cómo se arman las salas
- Las salas se generan con `tools/level_gen/` (ver su README): editar el `.py` y
  regenerar, no el `.tscn` a mano. Salas nuevas con `roomkit.Kit`.
- Revisar el arte con `tools/capture_rooms.gd` (necesita xvfb).

## Verificación antes de cada commit
- Ejecutar `GODOT=<ruta> ./tools/run_tests.sh` (20 suites, ~6 min). Debe terminar en EXIT 0 y sin «SCRIPT ERROR»: las pruebas sueltas pueden decir OK con un script roto.
- No subir archivos de `.godot/` ni builds.

## Plan vigente (memoria del equipo, diciembre)
- **Publicar en Google Play solo los capítulos 1 y 2.** El capítulo 2 termina en suspenso (cartel BUIN). El 3 y el 4 llegan después.
- Dirección de Chris: **pocos puzles, harto disparo, juego rápido, suspenso.** Sin baúl. No hay «carabineros»: es la **milicia** (parche MILICIA).
- Plan maestro: `docs/REVISION_CAP1_2_OPUS.md` (límites, lógica de objetos, guion con textos finales, suspenso y acción, gráfica, quién hace qué). Los textos de ese documento se usan **tal cual**.
- Reparto: Opus decide y revisa; **agentes Sonnet implementan en serie** (S1 motor + cap. 1, S2 cap. 2 + física, S3 gráfica); un **agente Haiku** verifica cada entrega; ChatGPT hace textos de tienda y revisión del habla (`docs/CHATGPT_P22_PROMPT.md`) y **puede programar solo tareas acotadas con un prompt de encargo** (hoy: T2 subtítulos legibles y T3 cortes entre cámaras pintadas de `docs/CHATGPT_P24_ESCENAS_CINE_PROMPT.md`, en una rama `chatgpt/...`, nunca en `main`, y **siempre verificado por un agente Haiku y revisado por Claude** antes de fusionar); no genera imágenes (las hace Chris en Nano Banana, `docs/NANOBANANA_PERSONAJES_PROMPTS.md`).
- Movimiento (Isabella e infectados) y gráfica: `docs/PLAN_MOVIMIENTO_GRAFICA.md` (encargos S4a, S4b y S3 con valores y comprobaciones). Orden: S1 → S2 → S4b (infectados, primero Z10–Z13) → S5 (moribundos que hablan, gente viva que huye + milicia) → S4a → S3 → re-render → APK, con verificación de Haiku entre etapas.
- Las notas de avance de cada agente van al final de su documento (§5).
