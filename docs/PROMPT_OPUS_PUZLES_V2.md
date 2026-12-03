# Encargo para Opus — segunda revisión: MENOS puzles, con sentido, y todo a la vista

Contexto: lee primero `CLAUDE.md`, `docs/REVISION_PUZLES_OPUS.md` (tu revisión anterior, ya ejecutada), `docs/REVISION_PUZLES_INVENTARIO.md`
(regenerable con `python3 tools/puzzle_inventory.py`), `docs/GUION.md`, `docs/GUION_FINAL.md` y `docs/AUDITORIA_VISIBILIDAD_INICIAL.txt`.

## Lo que dijo el dueño (Chris) tras probar el juego con tu rediseño
1. «Achica la cantidad de puzles y que Opus les dé sentido.» Hoy hay ~90 archivos en `data/puzzles/` y demasiadas cadenas
   (llave→cajón→fusible→caja→palanca→llave…). Se siente como trámite, no como juego.
2. «Dejaste el fusible en el piso del baño y ni siquiera se ve.» Un objeto importante que no se distingue en cámara fija = puzle roto.
3. «Quizás una metralleta en la caja fuerte. Cosas con sentido.» Las recompensas deben tener lógica: lo valioso va en un lugar
   que lo justifique (caja fuerte, armario de armas, oficina del jefe); lo trivial no se esconde tras tres candados.
4. Las puertas siguen viéndose cortadas por murallitas o tapadas por objetos (eso lo arreglo yo, pero tú no debes pedir nada que lo empeore).

## Qué entregar (UN solo documento: `docs/REVISION_PUZLES_V2_OPUS.md`, en español de Chile)
**Meta numérica**: por capítulo, como máximo **2 puzles reales** (uno obligatorio para avanzar + uno opcional con premio grande), y todo lo demás
resuelto con cosas simples y obvias: una llave que se ve sobre un mueble reconocible, una puerta que se abre con una llave que ya viste, una nota
que da un código en la MISMA sala o en la anterior. Elimina o fusiona sin miedo. Los 5 capítulos tienen hoy: Estación (cap. 1), Las vías (cap. 2), Buin (cap. 3),
Maestranza (cap. 4), Centro de Nos (cap. 5).

Para cada capítulo:
1. **Qué se elimina** (lista de `data/puzzles/*.tres`, nodos y cerrojos) y qué queda abierto/sin candado en su lugar. Cuida que ninguna bandera
   `unlocked:*`, `puzzle:*` o ítem quede sin productor/consumidor (corre `python3 tools/audit_progression.py`).
2. **Cadena de progresión final** (diagrama de texto): objetivo → sala → qué se ve → pista → acción → recompensa → qué abre.
3. **Recompensas con sentido**: dónde va cada arma/munición/curación importante. Armas disponibles: `pistol`, `shotgun`, `assault_rifle` (la «metralleta»),
   `mauser`, `sniper_rifle`, `grenade_launcher`, `bazooka` (ver `data/items/`). Propón dónde va cada una, con una caja fuerte (cap. 1 ya tiene `station_safe`),
   armario de armas del puesto de guardia/Carabineros, etc. Máx. 1 arma grande por capítulo.
4. **Tabla de cambios ejecutables** (`Sala | Nodo/archivo | Cambio exacto`), usando los generadores `tools/level_gen/*.py` (NO se edita el `.tscn`), `data_maestranza.py`, `data_nos.py`
   y los `.tres`. No renombres nodos existentes salvo que lo indiques (las banderas guardadas usan la ruta del nodo).
5. **Textos nuevos o cambiados** listos para pegar (notas, «examinar», Leo en 3 niveles, carteles), máx. ~60 palabras cada uno.
6. **Orden de ejecución** por prioridad con cuántos archivos toca cada paso.

## Reglas de legibilidad (obligatorias — el motor tiene fondos prerenderizados y objetos en vivo)
- **Todo objeto interactuable importante** (llave, fusible, nota, caja, palanca, cerradura) va sobre una superficie visible y reconocible: mesa, repisa, mostrador,
  dentro de un mueble que se vea como mueble (armario, casillero, archivador, caja fuerte). **Nunca** un ítem pequeño en el piso ni pegado a un muro bajo una repisa.
- Las puertas se ven desde la cámara cuando te acercas: no pidas muebles pegados a puertas ni relleno en un radio de 1.8 m de una puerta.
- Si propones mover un interactuable, indica a qué punto de la sala (x, z) y sobre qué mueble, comprobando en el `.py` que ese punto está libre y a la vista de la cámara que cubre ahí.
- Pistas siempre ANTES del candado, y en una sala por la que el jugador ya pasó o la misma sala.
- Tipos de puzle disponibles: cerradura de código, caja de fusibles, secuencia de palancas, contenedor/registro (+ llaves con `lock_id`). No inventes tipos nuevos.

## Cómo verificar lo que propones (puedes ejecutarlos, son de solo lectura)
`GODOT=/tmp/claude-0/-home-user/701dc0e9-18a3-556a-8004-4ee670e89427/scratchpad/gd47/Godot_v4.7.2-stable_linux.x86_64`
- `$GODOT --headless --path . -s res://tools/audit_visibility.gd -- <sala>` — qué puertas/objetos se ven tapados o fuera de cuadro.
- `$GODOT --headless --path . -s res://tools/audit_reach.gd` — alcanzabilidad.
- `python3 tools/audit_progression.py` — banderas e ítems huérfanos.

## Reglas generales
- **No edites ningún archivo del repositorio salvo `docs/REVISION_PUZLES_V2_OPUS.md`.** La ejecución la hace otro ingeniero.
- Mantén la historia y los personajes (Isabella, Leo, Ignacia, Tomás, Rosa, Kiara y Nala…). Rendimiento: salas pequeñas, pocas luces.
- Sé específico: nombra salas, nodos y archivos reales. Sin generalidades.
