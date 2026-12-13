# P23 para ChatGPT: obstáculos ambientales (imágenes limpias + propuesta de ubicación)

Contexto: Paine es un survival horror 2.5D con cámaras fijas (estilo Resident Evil de PS1) en una estación de
trenes de Paine, Chile, de noche. Se publican solo los capítulos 1 y 2. Dirección de Chris: pocos puzles,
harto disparo, juego rápido, suspenso. Lee `docs/OBSTACULOS.md` (catálogo y reglas) y `docs/GDD.md`.

**Reglas:** trabaja en la rama `chatgpt/P23-obstaculos`. Toca **solo** `docs/zonas/obstaculos_propuesta.md`
(nuevo) y `docs/CHATGPT_LOG.md`. **No** edites código, escenas, `tools/`, `levels/`, `data/`, `actors/`,
`systems/`, `ui/` ni `assets/`. Español de Chile, frases cortas.

## Tarea 1: imágenes limpias (las genera ChatGPT, Chris las descarga y se las pasa a Claude)
Genera **una imagen por pieza**, PNG de 1024×1024 con **fondo transparente real** (sin gris, sin halo,
sin sombra proyectada, sin brillo alrededor). Todas con el mismo estilo:
«Realistic hand-painted game asset, dark survival-horror, muted desaturated colors, soft overhead light,
3/4 front view, isolated object, transparent background, no text, no logo, no frame».

Piezas, en este orden (nombre del archivo → descripción):
1. `bloqueo_raices.png`: thick gnarled tree roots completely blocking a 2 m wide corridor opening, packed earth between them.
2. `bloqueo_puerta_ramas.png`: an old concrete door frame fully clogged with tangled dry branches, vines and a few dead leaves.
3. `bloqueo_raices_tierra.png`: two broken wooden posts with roots, earth and concrete chunks piled between them, waist-high.
4. `telarana_pasillo.png`: a dense dusty spider web stretched between two dark wooden pillars, sagging, with hanging threads.
5. `raices_colgantes.png`: dry thin roots hanging down from a ceiling edge, no wall behind them.
6. `enredadera_techo.png`: dark ivy and thick vines hanging from a broken concrete ceiling beam.
7. `escombros_piedras.png`: a low pile of broken concrete blocks with a few weeds, seen from 3/4 above.
8. `muro_hoyo_raices.png`: a cracked plaster wall section with a large hole filled with roots and exposed rebar.

Si la imagen sale con fondo gris o con halo, pídele que la repita con «fully transparent background, alpha channel».

## Tarea 2: propuesta de ubicación (`docs/zonas/obstaculos_propuesta.md`)
Salas disponibles (no se crean salas nuevas):
- Estación: `platform`, `south_platform`, `waiting_room`, `ticket_office`, `storeroom`, `banos`,
  `service_corridor`, `oficina_jefe`, `cabina_senales`, `sala_maquinas`.
- Vías: `track_north`, `derailed_train`, `convoy_side`, `wagon_interior`, `switch_house`, `galpon_carga`,
  `pasarela_convoy`, `cuarto_drenaje`, `underpass`, `sala_locomotora`.

Propón **máximo 6 ubicaciones** en una tabla: sala | dónde (puerta o rincón, dicho con palabras) | pieza del
catálogo | ¿bloquea o decora? | por qué tiene sentido en la historia.
Condiciones:
- Ningún bloqueo puede cortar el único camino de la historia; el jugador siempre tiene otra ruta.
- Los bloqueos sirven para **ordenar el recorrido** (evitar que Isabella vuelva atrás sin sentido) y dar sensación
  de abandono, no para crear puzles.
- Telarañas solo en sótanos, túneles y cuartos cerrados.
- Nada de obstáculos en salas seguras (`waiting_room`, `switch_house`, `south_platform`, `sala_locomotora`),
  salvo decoración de pared.
- Explica en 2–3 frases **por qué** crecen raíces en una estación (debe calzar con el brote y con el tiempo que
  pasó; no inventes hechos nuevos de la historia: si algo no calza, márcalo **[CONFIRMAR]**).

Opcional: hasta 6 frases cortas que Isabella diría la primera vez que ve un bloqueo (máx. 60 caracteres cada una,
tono asustado y cansado, sin humor).

Al terminar, anota un resumen en `docs/CHATGPT_LOG.md`. Claude (Opus) revisa la propuesta antes de implementarla.
