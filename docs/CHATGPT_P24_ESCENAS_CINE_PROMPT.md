# P24 para ChatGPT: escenas de encuentro «tipo película» (cortes de cámara, primeros planos, presencia)

> **Para Chris:** copia este documento completo y pégaselo a ChatGPT. Es largo a propósito, porque ChatGPT no ve el juego y necesita
> todo por escrito. Antes de pegarlo, contesta las decisiones del §2 (basta con «sí» o «no» a cada una). Si no contestas, ChatGPT usa
> los valores por defecto que dice cada una.
>
> **Para ChatGPT:** este es tu encargo completo. Léelo entero antes de tocar nada. Si algo de aquí no calza con el código real,
> **manda el código**: no inventes, anótalo en tu entrega (§12) y sigue con lo demás.

Documento escrito por Claude (Opus) el 16-12-2026, después de leer el código de la rama `desarrollo` (commit 4583939).
Análisis de fondo: `docs/ANALISIS_ESCENAS_CINE.md` (léelo primero, sobre todo §2 y §3).

---

## Índice

0. Qué es Paine y qué pasó
1. Reglas duras (si rompes una, la entrega se rechaza entera)
2. Decisiones de Chris y su valor por defecto
3. Quién hace qué: lo que tú ejecutas, lo que requiere a Chris y lo que hace Claude
4. Archivos que DEBES leer antes de escribir una línea
5. Cómo funciona hoy el sistema (resumen del código real, para que no inventes APIs)
6. Tareas: T1 (imágenes 2D), T2 (subtítulos legibles), T3 (cortes entre cámaras pintadas), T4 (primeros planos en vivo)
7. Formato de datos nuevo (lista de planos)
8. Especificación plano a plano de las 3 escenas
9. Qué se restaura al terminar y al abortar
10. Pruebas exigidas
11. Cosas que ya fallaron con ChatGPT antes (evítalas)
12. Formato de entrega
13. Glosario: planos, lentes y FOV en Godot

---

## 0. Qué es Paine y qué pasó

- **Paine** es un survival horror 2.5D con cámaras fijas, estilo Resident Evil de PlayStation 1. Motor **Godot 4.7.2**, renderer
  **Compatibility**, para **Android en horizontal**. Ocurre de noche en la estación de trenes de Paine, Chile. La protagonista es
  **Isabella** y la acompaña **Leo**, una gatita que habla. Se publican **solo los capítulos 1 y 2**.
- Dirección de Chris (el dueño): **pocos puzles, harto disparo, juego rápido, suspenso.** Chris prueba **solo en su teléfono Android**
  (un Redmi 13C, pantalla 20:9). No tiene PC.
- **Fondos prerenderizados:** cada sala tiene varias cámaras fijas (`CameraZone`) y cada cámara tiene una imagen pintada
  `assets/backgrounds/<sala>/<CamN>.png`. Los personajes van en 3D encima. **Esas imágenes NO se vuelven a renderizar en este encargo.**
- **Las 3 escenas de encuentro** con gente viva ya existen (etapas EN0–EN5 de `docs/PLAN_ENCUENTROS.md`):
  - **Arturo** (andén norte, `levels/station/platform.tscn`): un padre de terno con maletín que busca a su hija.
  - **Hernán** (oficina del jefe, `levels/station/oficina_jefe.tscn`): busca a su señora, «abrigo rojo», tiene una foto.
  - **La muchacha** (casa de cambios, `levels/tracks/switch_house.tscn`): es la hija de Arturo. Viene de Buin.
  Hoy: franjas negras, la cámara fija de la sala sin cortes, la persona entra por una puerta que no se ve, camina hasta Isabella, habla 5
  líneas y se va.
- **Chris probó la versión dev-16 y dijo que «no es funcional»** y que los tres «se ven muy raros». Quiere algo como la escena de
  **Dario Rosso** en Resident Evil 3 (1999): una escena propia, tipo película, con **cortes de cámara**, **primeros planos** y un personaje
  con presencia (cara, gestos, entrada y salida con intención).
- **Lo confirmado de esa escena de RE3** (detalle y fuentes en `docs/ANALISIS_ESCENAS_CINE.md` §1): Dario **ya está** en el almacén cuando
  llega Jill; es un sobreviviente asustado y terco que perdió a su hija; se niega a ir con ella y se encierra en un contenedor; más tarde
  muere fuera de cámara. **No está confirmado** cuántos planos tiene ni cuáles. No describas planos de RE3 como si los supieras.
- **Por qué falla hoy** (medido en el código, ver el análisis §2): los subtítulos corren a 22–29 caracteres por segundo (no se alcanzan
  a leer), las caras miden 22–37 píxeles de alto, la persona aparece detrás de la cámara, y los modelos son **zombis con la piel pintada
  de liso** (`levels/kit/civilian_look.gd:23,49-52`).

---

## 1. Reglas duras (si rompes una, la entrega se rechaza entera)

1. **Rama propia: `chatgpt/escenas-cine`**, creada desde `origin/desarrollo`. **Nada en `main`**: ni commits, ni merges, ni Pull Requests
   hacia `main`. Si abres un PR, que sea **hacia `desarrollo`**.
2. **NO toques estos archivos ni carpetas:**
   - `actors/player/player.gd` (a Isabella se la controla **desde fuera**, como ya hace `levels/kit/encounter/isabella_puppet.gd`).
   - `assets/backgrounds/` (los fondos pintados).
   - `tools/prerender/` (el sistema que pinta los fondos).
   - Nada dentro de `.godot/`, ni builds, ni APK.
3. **Las salas se cambian solo con `tools/level_gen/`**: editas el `.py` de la sala y regeneras el `.tscn` con ese script
   (`python3 tools/level_gen/<sala>.py`). **Nunca edites un `.tscn` de sala a mano.** Lee `tools/level_gen/README.md` antes de empezar.
4. **No inventes APIs.** Antes de llamar una función de Godot o del proyecto, **búscala en el código** (y cita archivo:línea en tu
   entrega). Si una función de Godot que quieres usar no aparece en el proyecto, comprueba que exista en Godot 4.7 y en el renderer
   Compatibility. Si no puedes confirmarlo, no la uses y anótalo.
5. **Los textos de las escenas van tal cual.** Las 15 líneas de diálogo están en los `.py` de las salas (§8) y salen de
   `docs/GUION_MEJORADO.md` §E. **No cambies ni una coma.** Puedes cambiar los **tiempos**, no los textos.
6. **Pruebas:** antes de entregar corre `GODOT=<ruta-a-godot-4.7.2> ./tools/run_tests.sh`. Debe terminar en **EXIT 0** y la salida
   **no debe contener «SCRIPT ERROR»** (una prueba suelta puede decir OK con un script roto: por eso se busca el texto). Pega en tu
   entrega las líneas `== <suite>: RESULTADO...` de las 20 suites y el código de salida.
   - **Si tu entorno no tiene Godot 4.7.2 o no puede clonar el repo:** dilo **en la primera línea** de tu entrega. Entonces lanza a mano el
     workflow **«Pruebas en PR»** (`.github/workflows/pruebas-pr.yml`, tiene `workflow_dispatch`) **sobre tu rama** y pega el enlace del
     run, su resultado y el resultado de buscar «SCRIPT ERROR» en el log completo. Si tampoco puedes, escribe
     **«PRUEBAS NO EJECUTADAS»** y no digas nunca que algo funciona.
7. **Reglas de código del proyecto:** GDScript **tipado**, **4 espacios**, comentarios **breves en español**. Nombres por función, nunca por
   versión (`cine_camera.gd`, no `encounter_v2.gd`). **Ningún script de más de ~300 líneas:** `encounter_director.gd` ya tiene 308, así
   que **no puede crecer**: lo nuevo va en archivos aparte. `class_name` solo en clases base reutilizables (aquí **no** hace falta ninguno).
   Una escena por cosa.
8. **Rendimiento en Android es requisito.** Nada que se cree o se cargue por cuadro; nada de `load()` en mitad de una escena; una sola
   cámara de cine por escena (se reutiliza en cada corte); como mucho **una** luz extra y sin sombra.
9. **Commits con rutas explícitas** (`git add ruta1 ruta2`), **nunca** `git add -A` ni `git add .`.
10. **Cualquier cosa que dependa de ver el juego** (si un encuadre se ve bien, si una cara se lee, si un brazo se tuerce) **no la afirmes**:
    escribe «a verificar con captura» y Claude la revisa con capturas.

---

## 2. Decisiones de Chris y su valor por defecto

Cada decisión se programa como **un dato** (un `@export` o un parámetro de `roomkit`), para que cambiarla después sea cambiar un valor.
Si Chris no contestó, usa el **valor por defecto** de la tabla.

| # | Pregunta | Dato | Por defecto |
|---|---|---|---|
| D1 | ¿Se permiten cortes de cámara en estas escenas (reabre «sin plano extra»)? | `shots` no vacío | **sí** |
| D2 | ¿La persona ya está en la sala cuando llega Isabella (la «descubre», como Dario) o entra por una puerta? | `start_mode = "discovered"` o `"door"` | **"discovered"** |
| D3 | ¿Tocar la pantalla pasa a la línea siguiente (sin saltar la escena)? | `tap_advance` | **false** (hoy Chris decidió que no se salta) |
| D4 | ¿Primeros planos en vivo (cámara nueva cerca de la cara)? | `closeups` | **false** hasta que haya modelos nuevos aprobados (§3) |
| D5 | ¿Arturo sigue apareciendo apenas termina la intro del juego, o cuando Isabella se acerca? | `trigger_flag` de Arturo | **no cambiar** (sigue tras la intro) |
| D6 | ¿ChatGPT programa? (`CLAUDE.md` dice que ChatGPT nunca hace código) | — | Si Chris dice **no**, haz **solo T1** y detente. |

---

## 3. Quién hace qué

### 3.1 Lo que TÚ puedes ejecutar en este encargo
- **T1:** imágenes 2D (storyboard, hojas de personaje, foto de la señora de Hernán). Sí puedes generar imágenes.
- **T2:** subtítulos legibles (tiempos, pausa sin texto, opción de tocar para avanzar).
- **T3:** cortes entre las cámaras que **ya tienen** imagen pintada + puesta en escena de «descubrimiento».
- **T4:** código de primeros planos en vivo **detrás de un interruptor apagado** (`closeups = false`), con sus pruebas.
- Pruebas automáticas nuevas y la nota de avance.

### 3.2 Lo que NO puedes hacer (no lo intentes, no lo prometas)
- **Modelos 3D:** no puedes generar, riggear, pesar ni convertir modelos. Los nuevos modelos de Arturo, Hernán y la muchacha los arma
  **Claude** (etapa M1 del análisis) a partir de una base CC0 («Universal Base Characters» de Quaternius, la misma de Ignacia).
- **Ver el juego:** no puedes juzgar si un encuadre, una cara o un gesto se ven bien.
- **Texturas que calcen con un modelo:** una cara o una ropa pintada por ti **no** se puede poner en un modelo sin su plantilla UV.
  No las hagas. La **única** textura tuya que va al juego es la foto de la señora de Hernán (un rectángulo plano: no necesita UV).
- **Re-renderizar fondos** o tocar `tools/prerender/`.

### 3.3 Lo que requiere a Chris
- Contestar §2. Aprobar el aspecto de los tres personajes (con tus hojas de personaje de T1). Probar en el teléfono.

### 3.4 Lo que hace Claude después de tu entrega
- Revisa tu código, corre otra vez las 20 suites, saca **capturas con xvfb** (`tools/capture_encounter.gd`) y decide si se fusiona en `desarrollo`.
- Arma los modelos humanos (M1) y, cuando Chris los apruebe, prende `closeups`.

---

## 4. Archivos que DEBES leer antes de escribir una línea

Léelos **completos**. En tu entrega, di cuáles leíste.

**Proyecto y diseño**
- `CLAUDE.md` (reglas del equipo).
- `docs/ANALISIS_ESCENAS_CINE.md` (el porqué de este encargo).
- `docs/PLAN_ENCUENTROS.md` (todo, incluidas las notas EN0–EN5 al final: dicen qué se desvió del plan y por qué).
- `docs/GUION_MEJORADO.md` §E (las 3 escenas) y «DECISIONES DE CHRIS».
- `docs/GDD.md` §«Escenas de encuentro con franjas».
- `docs/PENDIENTES_PRUEBA_CHRIS.md`.
- `tools/level_gen/README.md` (cómo se generan las salas).

**Sistema de encuentros (lo que vas a extender)**
- `levels/kit/encounter/encounter_director.gd` (máquina de estados, 308 líneas).
- `levels/kit/encounter/encounter_config.gd` (los `@export`).
- `levels/kit/encounter/encounter_actor.gd` (la persona: modelo, clips, recorrido, gestos).
- `levels/kit/encounter/encounter_cues.gd` (texto de gestos «nombre@lado:arg;look=…;point=…»).
- `levels/kit/encounter/isabella_puppet.gd` (mueve a Isabella desde fuera, sin tocar `player.gd`).
- `levels/kit/encounter/scene_lock.gd` (bloquea y restaura controles, HUD, stick, enemigos, «diálogo abierto»).
- `levels/kit/civilian_look.gd` (aspecto de la persona, utilería, biblioteca de clips).
- `actors/shared/gesture_rig.gd` y `actors/shared/gesture_catalog.gd` (gestos por hueso; lista de 23 nombres en `gesture_catalog.gd:23-25`).
- `ui/cinematic/letterbox.gd` (franjas y subtítulo).

**Cámaras y fondos (lo que manda en los cortes)**
- `levels/kit/room.gd` (zonas de cámara; `get_active_camera()` `:184`; «la más reciente gana» `:201-218`; señal `camera_changed` `:6`).
- `levels/kit/camera_zone.gd`.
- `systems/prerendered_background.gd` (**clave**: cómo elige la imagen según la cámara activa, `:80-92`, y qué pasa con una cámara sin imagen, `:86-89`, `:95-150`).
- `tools/level_gen/cameras.json` (posición, objetivo y FOV **reales** de cada cámara. Las cámaras de los `.py` NO son las que se usan: las reales salen de aquí).
- `levels/kit/interact/corpse_loot.gd` (`:42-160`) y `corpse_closeup_fx.gd`: el único acercamiento de cámara que ya existe en el juego.

**Salas y generador**
- `tools/level_gen/roomkit.py` (`add_encounter` `:73`, `Kit.encounter` `:519`).
- `tools/level_gen/platform.py` (`:180-200`, Arturo), `tools/level_gen/oficina_jefe.py` (`:110-131`, Hernán),
  `tools/level_gen/switch_house.py` (`:48-66`, la muchacha).

**Isabella, Leo, sonido (solo leer)**
- `actors/player/player.gd` (**solo leer**): `play_action` `:212`, `face_direction` `:220`, `model`, `anim`, `controls_locked`, `cinematic_immune`.
- `actors/player/player_combat.gd` (cómo se muestra el arma: `_refresh_held` `:105-121`, `held.visible`).
- `actors/companion/leo.gd` (grupo `"leo"`, `:62`).
- `systems/sfx.gd` (nombres de sonidos que existen: `door`, `door_close`, `door_metal`, `step_<piso>`, `hurt`… **verifica** cada nombre).
- `systems/cinematic_guard.gd`.

**Pruebas**
- `tools/run_tests.sh` (las 20 suites).
- `tests/test_case.gd` (`_start_game`, `_seconds`, `_check`; ahí se apaga el director en las demás suites).
- `tests/encounters_test.gd` (las pruebas actuales de las 3 escenas: **todas deben seguir verdes** salvo las que cambies a propósito y expliques).
- `tests/levels_test.gd` (`_check_encounters`: recorridos, marcas, cámaras, zona de disparo).
- `tools/capture_encounter.gd` (capturas; tú no puedes verlas, pero no lo rompas).

---

## 5. Cómo funciona hoy el sistema (resumen del código real)

Esto es un resumen para orientarte. **Si el código dice otra cosa, manda el código.**

- **Director** (`encounter_director.gd`): estados `WAITING → ARMING → ARRIVING → STOPPING → TALKING → LEAVING → CLEANUP → DONE` (`:13`).
  - WAITING sondea cada 0,25 s las guardas (`_guards_ok` `:143-150`: Isabella viva y libre, sin diálogo abierto, sin coop, `trigger_flag` y
    `requires_flag`, **cero infectados vivos en la sala**).
  - ARMING (`_arm` `:162-172`): guarda `camera_at_start`, `SceneLock.begin`, títere de Isabella, franjas, sonido de puerta.
  - ARRIVING (`:175-198`): la persona aparece en `entry_path[0]` y camina; Isabella camina a su marca cuando la persona se ve en pantalla.
  - TALKING (`_talking` `:211-224`): una línea cada `seconds[i]`; muestra el texto en la franja y aplica los gestos `actor_cues[i]` e
    `isabella_cues[i]`. Si alguien abre un `Dialogue.say` (que pausa el árbol), espera.
  - LEAVING (`_leave` `:227-239`, `_leaving` `:242-257`): **marca `once_flag` al empezar a salir**; la persona camina `exit_path` (o la entrada al
    revés); al salir de pantalla bajan las franjas y se apura ×1,8; al final suena la puerta y, si hay, el remate (`after_sfx`, la tos de Raúl).
  - CLEANUP (`_cleanup` `:292-308`): idempotente; también corre desde `_exit_tree` (`:75-77`) y desde `abort()` (`:89-91`). Aborta si
    Isabella muere o `SceneLoader.is_busy()` (`:102-104`).
- **Persona** (`encounter_actor.gd`): `build(...)` arma el modelo oculto al cargar la sala (`:38-66`), clips `Idle`, `Walk`, `Jog_Fwd` (`:10`),
  `place()`, `walk_path()`, `hurry()`, `stop()`, `face_toward()`, `gesture()`, `look_at_node()`, `look_at_point()`, `is_on_screen()` (`:143-148`).
- **Isabella** (`isabella_puppet.gd`): `begin()`, `walk_to()`, `face_point()`, `look_at_*`, `gesture()`, `is_settled()`, `step()`, `end()`.
  Camina a 0,85 m/s con `play_action("Walk", …)` y `move_and_collide`. **No toca `player.gd`.**
- **Gestos:** «nombre@lado:arg» separados por `;` (`encounter_cues.gd:6-25`). `look=player|actor|none|x,y,z`, `point=x,y,z@lado`.
  Nombres válidos: los 23 de `gesture_catalog.gd:23-25`. Lado 0 = izquierdo, 1 = derecho.
- **Franjas** (`letterbox.gd`): 12 % arriba y abajo, 0,25 s; `open()`, `close()`, `show_line()`, `clear_line()`.
- **Fondos** (`prerendered_background.gd`): busca la imagen por **el nombre del nodo padre de la cámara activa**. Si la cámara activa no tiene
  imagen, **la sala entera vuelve al render en vivo** (devuelve materiales, prende sombras). Si tiene imagen, solo cambia la textura.
- **Sala** (`room.gd`): cambia de cámara cuando Isabella entra o sale de una zona (`_on_zone_entered`/`_exited` `:188-198`). Si nadie entra ni
  sale de una zona, no toca la cámara activa.
- **Velocidades medidas** (no las cambies sin medir): Walk natural de los modelos 0,73–0,90 m/s, Jog_Fwd 2,16–2,65 m/s
  (`encounter_actor.gd:13-14`), Isabella Walk 0,85 m/s.

---

## 6. Tareas

Hazlas **en este orden**. Un commit por tarea. Si una tarea queda a medias, entrega lo que sí funciona y dilo.

### T1 — Imágenes 2D (no tocan el repo salvo la foto)

Genera y entrega a Chris (adjuntas en el chat; las que vayan al repo, en la rama):

1. **Hoja de personaje de Arturo**: hombre chileno de ~55 años, contextura algo gruesa, pelo canoso corto, **terno gris** gastado,
   camisa blanca, **corbata** granate, zapatos negros, **maletín** café. Expresión cansada, ojos de no haber dormido. Tres vistas (frente,
   perfil, tres cuartos), cuerpo entero, de pie, brazos a los lados, fondo gris neutro liso, luz pareja, estilo realista sobrio de videojuego
   de terror, sin texto ni logos.
2. **Hoja de personaje de Hernán**: hombre de ~45 años, delgado y fibroso, barba de tres días, **chaqueta de trabajo gris verdosa** cerrada,
   pantalón de trabajo, botines. En la mano derecha, una foto pequeña. Mismas tres vistas y reglas.
3. **Hoja de personaje de la muchacha**: estudiante de ~17 años, pelo oscuro amarrado, **uniforme escolar chileno** (blusa blanca, falda
   azul marino a la rodilla, calcetas azules, zapatos negros escolares), **mochila azul** a la espalda, polerón amarrado a la cintura
   opcional. Asustada pero entera. Mismas tres vistas y reglas. **No** sexualizada, ropa completa.
4. **Storyboard** de cada escena: **un cuadro por plano** del §8 (10–11 cuadros por escena), en formato apaisado muy ancho (como se ve
   con las franjas en un teléfono 20:9), con el número de plano y la línea de diálogo debajo. Bocetos simples en gris; es para que Chris
   entienda el ritmo, no para el juego.
5. **La foto de la señora de Hernán** (esta sí va al juego): foto de papel antigua, 10×13 cm, colores desvaídos, una **mujer de ~40 años con
   abrigo rojo** en un andén de día, sonriendo. Borde blanco. Que **no** se parezca a una persona real conocida. Entrégala como
   `assets/props/hernan_photo.png`, **256×320 px**, sin transparencia. Escribe su origen en `CREDITS.md` («generada con ChatGPT para el
   proyecto») y en un `assets/props/hernan_photo.LICENSE.txt`.

Las hojas de personaje **no** van al juego: son para que Chris apruebe el aspecto y para que Claude arme los modelos.
Puedes guardarlas en `docs/arte/escenas_cine/` (crea la carpeta) si tu entorno lo permite.

### T2 — Subtítulos legibles (etapa C0)

1. En los 3 `.py` (`platform.py:193`, `oficina_jefe.py:123`, `switch_house.py:60`) cambia `seconds` por la regla
   **`max(1,4; caracteres_del_texto_sin_el_nombre / 14 + 0,6)`**, redondeado a una décima. Valores esperados (compruébalos tú):
   - Arturo: `[1.4, 3.3, 4.0, 3.9, 1.7]`
   - Hernán: `[2.3, 4.1, 4.5, 2.2, 1.4]`
   - Muchacha: `[3.0, 3.6, 4.1, 1.4, 3.8]`
   («Caracteres» = largo del texto después de «Nombre: », contando espacios y signos. Si tu cálculo da otra cosa, usa el tuyo y muestra la cuenta.)
2. Agrega el dato `tap_advance` (`encounter_config.gd`, `roomkit.add_encounter`, por defecto **false**). Con `true`: un toque en la pantalla
   **durante TALKING** pasa a la línea siguiente, pero **solo si la línea actual lleva al menos 1,0 s** en pantalla. **Nunca** salta la escena
   entera ni la salida. El toque lo recibe el `Control` de pantalla completa del letterbox (lee `letterbox.gd` antes; no agregues otro).
3. Regenera las 3 salas con sus `.py`.
4. Prueba de datos nueva (ver §10, P-T2).

### T3 — Cortes entre cámaras ya pintadas + descubrimiento (etapa C1)

1. **Lista de planos** (`shots`, formato en §7). Si `shots` está vacío, **todo funciona exactamente como hoy** (las pruebas actuales lo
   prueban). Con `shots`, TALKING recorre **planos** en vez de líneas: cada plano puede o no mostrar una línea.
2. **Corte** = `make_current()` sobre la `Camera3D` de la `CameraZone` que nombra el plano (`cam=Cam1`). **Corte seco**, sin fundido ni
   movimiento. Busca la zona por nombre bajo la sala (`Room`). No crees cámaras en T3.
3. Al terminar el último plano, la cámara activa vuelve a la de la sala (`Room.get_active_camera()`; si es `null`, `camera_at_start`).
4. **Isabella solo camina** (títere) durante planos que usan **la cámara de la sala con la que empezó la escena**, para que no cruce zonas
   (si cruzara, `room.gd` cambiaría la cámara solo). Prueba P-T3-6.
5. **Descubrimiento** (`start_mode = "discovered"`): la persona se construye **visible** al cargar la sala en `discovered_pos`, mirando a
   `discovered_yaw` (radianes, mismo criterio que `atan2(dx, dz)` del director, `:178`), con el clip `discovered_clip` (`Idle` o `Crouch_Idle`;
   `Crouch_Idle` existe en `ual_humanoid.glb`: agrégalo a la lista de clips del actor, `encounter_actor.gd:10`) y su gesto `discovered_cue`.
   - Si la escena **no puede ocurrir** (falta `requires_flag`, hay `forbid_flag`, ya se vio), la persona **no se muestra**.
   - No hay estado ARRIVING: de ARMING pasa directo al primer plano. El primer plano hace que se dé vuelta (`face_toward` hacia Isabella) y
     que Isabella camine a su marca.
   - Con `start_mode = "door"` todo queda como hoy.
6. **Salida en T3:** como hoy (`exit_path`, validado por `levels_test._check_encounters`). El corte de salida es de T4.
7. **No** cambies las marcas de Isabella ni las zonas de disparo (están validadas: no hay corte de cámara por zonas). Las posiciones de
   descubrimiento propuestas en §8 son **candidatas**: si una prueba de `levels_test` falla con ellas, ajústalas lo mínimo y anótalo.
8. **El director no puede crecer.** Mete la lógica de planos en `levels/kit/encounter/encounter_shots.gd` (nuevo, `RefCounted`: lee el texto
   del plano, lo valida, dice qué cámara, qué línea, cuánto dura y qué gestos) y, si hace falta, saca algo del director a otro archivo.
   Meta: director ≤ 300 líneas al final.

### T4 — Primeros planos en vivo (etapa C2), detrás de `closeups = false`

**Todo esto queda apagado por defecto.** Con `closeups = false`, cada plano `cam=cine` usa su cámara `fallback=` (§7) y el resultado es
idéntico a T3. Se prende cuando Claude tenga modelos nuevos y Chris los apruebe.

1. **Una cámara de cine** por escena: `levels/kit/encounter/cine_camera.gd` (nuevo). Se crea en ARMING (no antes), en el grupo
   `cine_camera`, y en cada plano solo se mueve (posición, mira, FOV). Se borra en CLEANUP.
2. **Encuadre calculado, no a mano** (§8.0 trae las fórmulas): plano medio corto (`mcu`), primer plano (`cu`), detalle (`insert`), a partir
   de la posición de la cabeza del sujeto y del otro personaje. **Regla de los 180°:** todas las cámaras de cine quedan del mismo lado de la
   línea que une a la persona con Isabella, **el lado donde está `camera_at_start`**. Así nadie «salta» de lado de la pantalla.
3. **Capa visual de cine:** al empezar la escena, a cada `GeometryInstance3D` de la persona, de Isabella (`player.model`) y de Leo (grupo
   `"leo"`) se le **suma** la capa visual 20 (`layers |= 1 << 19`), guardando el valor anterior de cada uno. La cámara de cine usa
   `cull_mask = 1 << 19`: dibuja solo a los personajes. Al terminar o abortar, cada `layers` vuelve a su valor guardado. Hoy el proyecto no
   usa capas visuales (compruébalo con una búsqueda de `layers` y `cull_mask`).
4. **Placa de fondo** (`levels/kit/encounter/cine_plate.gd`, nuevo): un `CanvasLayer` con un `TextureRect` a pantalla completa detrás del 3D.
   La imagen se prepara **una vez por plano en ARMING** (nunca por cuadro):
   - Elige, entre las cámaras de la sala que tienen PNG, la que mire más parecido a la cámara de cine (mayor producto punto de sus «hacia
     adelante»). Si ninguna pasa de 0,3, usa una placa oscura de degradé (noche).
   - Proyecta con esa cámara un punto 3 m detrás del sujeto en la dirección de la cámara de cine; recorta alrededor de ese punto un
     rectángulo de alto `alto_png × tan(fov_cine/2) / tan(fov_sala/2)` (mínimo 64 px) con la proporción de la pantalla.
   - Desenfoque barato en CPU: `Image.resize` a 1/12 y de vuelta al tamaño del recorte (interpolación bilineal). Oscurece a ×0,65.
   - Los PNG de fondo se importan **sin** compresión de VRAM (`assets/backgrounds/platform/Cam4.png.import`: `compress/mode=1`,
     `vram_texture=false`): `Texture2D.get_image()` debería devolver una imagen usable. **Compruébalo** en la prueba; si devuelve `null`
     o una imagen comprimida, usa la placa oscura y anótalo.
   - Mide cuánto tarda preparar todas las placas de una escena (`Time.get_ticks_usec()`) y escríbelo en la salida de la prueba.
5. **Gancho mínimo en `systems/prerendered_background.gd`** (ese archivo **sí** se puede tocar, con cuidado): si la cámara activa está en el
   grupo `cine_camera`, **no** se llama `_set_projecting(false)`: se deja la proyección como estaba y se oculta solo su `_canvas` (para que se
   vea la placa); al volver a una cámara de sala, se vuelve a mostrar `_canvas` y sigue como siempre. Unas 8–12 líneas. Sin gancho, cada
   corte recorre toda la geometría y prende sombras: **prohibido**.
   En el modo **Retro** (sin fondos pintados) no hay `PrerenderedBackground`: la cámara de cine usa `cull_mask` completo y no hay placa.
6. **Luz de relleno:** una `OmniLight3D` sin sombra, del lado de la cámara, a 1,2 m del sujeto y 0,3 m sobre sus ojos, energía 0,6, rango 3 m,
   color cálido suave. Solo en planos `cine`; se apaga en planos de sala; se borra en CLEANUP. **Una sola.**
7. **Salida con corte** (`exit_mode = "cut"`, solo con `closeups = true`): en el plano de salida (§8) la persona se da vuelta; a los
   `hide_at` segundos del plano se oculta (`visible = false`) y se libera al terminar el plano; durante el plano suenan pasos que se alejan
   (`Sfx.play("step_<piso>", punto, …)` en 3 puntos del `exit_path`, cada 0,45 s) y luego la puerta (`door_sfx` en `door_pos`) y su cierre
   0,8 s después. Con `exit_mode = "walk"` (o `closeups = false`), la salida es la de hoy.
8. **La foto (T1)** en el plano de detalle de Hernán: `civilian_look.attach_photo` (`civilian_look.gd:88-103`) hoy es una caja beige. Si
   existe `assets/props/hernan_photo.png`, ponle esa textura **solo a la cara que mira al frente** (un `QuadMesh` encima de la caja sirve).
   Cárgala con `preload` o al construir el actor, nunca en mitad de la escena.
9. **El arma de Isabella en la escena de Hernán** («¡No dispare!»): hoy el arma se oculta al bloquear los controles (`player_combat.gd`, el
   `held.visible` de `_refresh_held` `:121` y lo que lo reescribe en `_physics_process`). **Sin tocar `player.gd` ni `player_combat.gd`**,
   investiga si se puede mostrar desde fuera (por ejemplo, poniendo `held.visible = true` después de combate cada cuadro, con
   `process_physics_priority` mayor, y `player.play_action("Pistol_Aim_Down", …)`, que existe en la biblioteca: compruébalo). Si se puede y
   es limpio, hazlo detrás del dato `isabella_armed` (por defecto `false`) y restáuralo. Si no, **no lo hagas** y anótalo.

---

## 7. Formato de datos nuevo

Todos van en `encounter_config.gd` como `@export` y en `roomkit.add_encounter(...)` como parámetros con valor por defecto (para que las
salas que no los usen no cambien).

| Dato | Tipo | Defecto | Qué es |
|---|---|---|---|
| `shots` | `PackedStringArray` | `[]` | Un texto por plano (abajo). Vacío = comportamiento de hoy. |
| `start_mode` | `String` | `"door"` | `"door"` (hoy) o `"discovered"`. |
| `discovered_pos` | `Vector3` | `ZERO` | Posición de la persona al cargar la sala (coordenadas de la sala). |
| `discovered_yaw` | `float` | `0.0` | Hacia dónde mira (rad, `atan2(dx, dz)`). |
| `discovered_clip` | `String` | `"Idle"` | `Idle` o `Crouch_Idle`. |
| `discovered_cue` | `String` | `""` | Gesto mientras espera (sintaxis de `encounter_cues.gd`). |
| `tap_advance` | `bool` | `false` | T2. |
| `closeups` | `bool` | `false` | T4. |
| `exit_mode` | `String` | `"walk"` | `"walk"` (hoy) o `"cut"` (T4, solo con `closeups`). |
| `isabella_armed` | `bool` | `false` | T4.9. |

**Texto de un plano:** claves separadas por ` | ` (espacio, barra, espacio). Las claves y sus valores:

| Clave | Valores | Obligatoria | Ejemplo |
|---|---|---|---|
| `cam` | nombre de una `CameraZone` de la sala (`Cam1`…), o `cine` | sí | `cam=Cam4` |
| `frame` | `mcu`, `cu`, `insert` (solo con `cam=cine`) | con `cine` | `frame=cu` |
| `on` | `actor`, `isabella`, `leo`, `photo` (sujeto del plano de cine) | con `cine` | `on=actor` |
| `fallback` | nombre de `CameraZone`, o `skip` (el plano no se muestra) | con `cine` | `fallback=Cam1` |
| `line` | índice en `lines`, o `-` (plano sin texto) | sí | `line=2` |
| `dur` | `auto` (= `seconds[line]`) o segundos | sí | `dur=auto`, `dur=1.0` |
| `a` | gestos de la persona al empezar el plano (sintaxis de `encounter_cues.gd`, separados por `;`) | no | `a=head_shake;look_down` |
| `i` | gestos de Isabella al empezar el plano | no | `i=look=actor` |
| `do` | acción especial: `isabella_walk` (camina a su marca), `actor_turn` (se da vuelta hacia Isabella), `actor_stand` (de `Crouch_Idle` a `Idle` en 0,25 s), `exit` (empieza la salida), `after` (remate sonoro existente) | no | `do=actor_turn` |
| `hide_at` | segundos dentro del plano en que se oculta la persona (solo `exit_mode=cut`) | no | `hide_at=0.4` |

- `encounter_cues.gd` debe aceptar además `look=leo` (busca el grupo `"leo"`). Es el único cambio de sintaxis de gestos.
- **Validación:** `encounter_shots.gd` revisa cada plano al cargar la sala y, si algo está mal (cámara que no existe, línea fuera de rango,
  clave desconocida), avisa con `push_warning` y la escena usa el comportamiento de hoy. Prueba P-T3-1.
- `once_flag` se marca **al empezar el plano con `do=exit`** (igual que hoy al empezar LEAVING).

---

## 8. Especificación plano a plano

### 8.0 Fórmulas de encuadre (planos `cine`)

Coordenadas del mundo. `S` = cabeza del sujeto (posición del personaje + 1,55 m; muchacha 1,45 m; Leo 0,25 m). `O` = cabeza del otro
personaje de la conversación. `L` = vector horizontal de `S` a `O`, normalizado. `side` = +1 o −1, el lado de la línea persona–Isabella donde
está `camera_at_start` (signo de la componente vertical de `cross(L, camara_sala − S)`), **el mismo en toda la escena**.

| `frame` | Distancia al sujeto | Giro desde `L` hacia `side` | Altura de cámara | Mira a | FOV vertical (≈ lente 35 mm) |
|---|---|---|---|---|---|
| `mcu` (plano medio corto: de pecho a cabeza) | 2,0 m | 25° | `S.y − 0,05` | `S − (0, 0,08, 0)` | **30°** (≈ 45 mm) |
| `cu` (primer plano: cara) | 1,6 m | 20° | `S.y − 0,02` | `S − (0, 0,03, 0)` | **18°** (≈ 75 mm) |
| `insert` foto | 0,7 m de la foto, desde el lado de Isabella | 15° | altura de la foto + 0,1 | centro de la foto | **14°** (≈ 100 mm) |
| `insert` Leo | 1,2 m | 30° | 0,40 m | cabeza de Leo | **30°** |

- Con estas medidas, el otro personaje queda **fuera de cuadro** (cálculo: a ~60–80° del eje de la cámara). Si el otro aparece en cuadro, la
  prueba P-T4-3 debe fallar.
- La cámara nunca queda a menos de 0,4 m de ningún personaje (prueba).
- Con franjas del 12 %, la franja visible es el 76 % del alto. La cabeza del sujeto debe caer en el **tercio superior de la franja visible**
  (y entre +0,05 y +0,45 en NDC). Si no cae, ajusta la altura de mira, no el FOV.
- Todo **a verificar con captura** por Claude.

### 8.1 E1 — Arturo, andén norte (`platform`)

**Contexto (no se cambia):** sin infectados (antes de la pistola). Disparo: al terminar la intro del andén + 1,2 s
(`platform.py:199`). Marca de Isabella `(-4.2, 0.05, 3.1)`: está validada y no cruza a otra zona de cámara.
Cámara de la sala al empezar: **Cam4** (FOV 56). Otra cámara pintada útil: **Cam1** (FOV 68, más cerca de Isabella).

**Descubrimiento (candidato):** `discovered_pos = (-2.3, 0.05, 3.1)` (la parada de hoy, validada), `discovered_yaw` hacia el túnel norte
(el punto que ya usa su gesto de señalar, `(-7, 1.2, -3.3)`: `atan2(-7 − (−2,3), −3,3 − 3,1) ≈ −2,51 rad`), `discovered_clip = "Idle"`,
`discovered_cue = "look_down"` (mira la vía, cabizbajo, maletín en la derecha). Durante la intro del juego ya se le ve de espaldas,
quieto, mirando hacia la vía: un hombre de terno esperando un tren que no va a llegar.

**Planos** (duraciones de T2; total ≈ 22 s):

| # | `cam` (fallback) | Encuadre / ángulo | Dur. | Línea | Persona (`a`, `do`) | Isabella (`i`, `do`) | Sonido / notas |
|---|---|---|---|---|---|---|---|
| 1 | Cam4 | General de la sala. Arturo de espaldas mirando la vía; Isabella entra a su marca. | 2,0 | — | a los 0,0 s `look_back@1`; `do=actor_turn` (se da vuelta a 180°/s) | `do=isabella_walk`; `i=look=actor` | pasos de Isabella (el títere ya los hace) |
| 2 | cine `mcu` on=actor (Cam1) | Plano medio corto de Arturo, desde el lado de Isabella, a la altura de los ojos. | auto (1,4) | 0 «¿Hija?» | `step_forward;raise_hand_open@0;look=player` | — | silencio de ambiente |
| 3 | cine `cu` on=isabella (Cam4) | Primer plano de Isabella: reacción. | 1,0 | — | — | `step_back;look=actor` | — |
| 4 | Cam1 | Plano más cerrado de la sala: Isabella en primer término, Arturo al fondo. | auto (3,3) | 1 «No… Perdone…» | `head_shake;look_down` | `look=actor` | — |
| 5 | cine `mcu` on=actor (Cam1) | Arturo, plano medio corto. | auto (4,0) | 2 «Estudia en Buin…» | `height_mark@0;look=player` | — | — |
| 6 | Cam4 | General: se ve hacia dónde señala (el túnel). | auto (3,9) | 3 «Voy a pie…» | `point=-7,1.2,-3.3@1;look=player` | `look=-7,1.2,-3.3` | — |
| 7 | cine `cu` on=isabella (Cam4) | Primer plano de Isabella. | auto (1,7) | 4 «…A mi hermana.» | — | `look_down` | — |
| 8 | cine `mcu` on=actor (Cam1) | Arturo asiente y se arregla la corbata. | 1,6 | — | `nod;adjust_tie;look=player` | — | — |
| 9 | cine `cu` on=isabella (Cam4) | Isabella lo sigue con la mirada. **Plano de salida.** | 2,6 | — | `do=exit`; `hide_at=0.4` (solo `exit_mode=cut`) | `look=3.0,1.4,5.2` (hacia la sala de espera) | pasos que se alejan; `door` a 1,6 s en `(3.0, 1.0, 5.2)`; `door_close` 0,8 s después |
| 10 | Cam4 | General: ya no está. | 0,8 | — | — | — | franjas bajan (0,25 s); vuelven los controles |

Con `closeups = false`: los planos 2, 5 y 8 van en **Cam1**; 3, 7 y 9 en **Cam4**; y la salida es la de hoy (camina por `exit_path`).

### 8.2 E2 — Hernán, oficina del jefe (`oficina_jefe`)

**Contexto (no se cambia):** requiere `found:pistol` (por eso «¡No dispare!»). Disparo: zona `zone:hernan_office` (`oficina_jefe.py:115`).
Marca de Isabella `(-2.9, 0.05, 3.0)`. Cámara de la sala al empezar: **Cam1** (FOV 56, mira hacia el oeste desde el este).
Otra cámara pintada útil: **Cam2** (FOV 56, desde el oeste): ahí Hernán queda a ~2,4 m, centrado, en plano medio, e Isabella fuera de cuadro.
**Contraplano gratis** (cálculo; a verificar con captura).

**Descubrimiento (candidato):** `discovered_pos = (-1.4, 0.05, 1.95)` (la parada de hoy, al sur del escritorio, que va de z 0,25 a 1,35:
`oficina_jefe.py:14`), `discovered_yaw` mirando al escritorio (norte, `≈ π`; compruébalo), `discovered_clip = "Idle"`,
`discovered_cue = "hand_chest@1;look_down"` (mira la foto en la mano). **Sin pistola no se muestra** (`requires_flag`).

**Planos** (total ≈ 24 s):

| # | `cam` (fallback) | Encuadre / ángulo | Dur. | Línea | Persona | Isabella | Sonido / notas |
|---|---|---|---|---|---|---|---|
| 1 | Cam1 | General. Hernán de espaldas, inclinado sobre la foto. Isabella entra a su marca. | 1,8 | — | a los 0 s `look_back@1`; `do=actor_turn` | `do=isabella_walk`; `i=look=actor` | — |
| 2 | Cam2 | **Contraplano**: Hernán de frente, plano medio. | auto (2,3) | 0 «¡No dispare! Estoy vivo.» | `hands_up;look=player` | — | — |
| 3 | cine `mcu` on=isabella (Cam1) | Isabella, plano medio corto. (Con `isabella_armed`, apunta abajo.) | 1,0 | — | — | `look=actor` | — |
| 4 | Cam2 | Hernán muestra la foto hacia Isabella (hacia cámara). | auto (4,1) | 1 «Busco a mi señora…» | `show_object@1;look=player` | — | — |
| 5 | cine `insert` on=photo (**skip**) | Detalle de la foto en su mano: la mujer de abrigo rojo. | 1,4 | — | — | — | Sin textura de T1 o con `closeups=false`: el plano se salta. |
| 6 | cine `mcu` on=actor (Cam2) | Hernán, plano medio corto. | auto (4,5) | 2 «En Buin juntan…» | `head_shake;fist@0;look_down` | — | — |
| 7 | cine `cu` on=isabella (Cam1) | Isabella, primer plano: reacción. | 1,0 | — | — | `look=actor` | — |
| 8 | Cam1 | General. Se guarda la foto y se da una palmada. | auto (2,2) | 3 «Así que está en la vía.» | `hand_chest@1;look=player` | — | — |
| 9 | cine `cu` on=actor (Cam2) | Hernán, primer plano. Ya se está dando vuelta. | auto (1,4) | 4 «Viva.» | `look_back@1` | — | — |
| 10 | cine `cu` on=isabella (Cam1) | **Plano de salida.** Isabella lo ve irse. | 2,2 | — | `do=exit` (trote: `exit_clip`/`exit_speed` de hoy); `hide_at=0.3` | `look=4.85,1.4,0.0` | pasos de trote que se alejan; `door` a 1,0 s en `(4.85, 1.0, 0.0)`; `door_close` 0,5 s después (a 0 dB: «se cierra fuerte»; hoy `door_close` y `door_metal` son el mismo sonido, ver nota EN4) |
| 11 | Cam1 | General vacío. | 2,0 | — | `do=after` (la tos de Raúl de hoy: 1,2 s, puerta del baño `(-5, 1.2, 2.3)`) | (el remate de hoy ya gira su cabeza) | franjas bajan al final |

Con `closeups = false`: 3, 7 y 10 en **Cam1**; 6 y 9 en **Cam2**; 5 se salta; la salida es la de hoy.

### 8.3 E3 — La muchacha, casa de cambios (`switch_house`)

**Contexto (no se cambia):** sala segura, sin infectados. Disparo: zona `zone:muchacha_house` (`switch_house.py:52`) + 1,0 s. Marca de
Isabella `(-1.5, 0.05, 0.05)` (en la franja donde se solapan Cam1 y Cam3: sin corte por zonas). Cámara al empezar: **Cam1** o **Cam3**
(según por dónde quede Isabella: usa la que esté activa). Cámaras pintadas útiles: **Cam1** (ella al centro a ~2,7 m), **Cam3** (ella a
~2,2 m, plano medio), **Cam4** (desde el oeste: **contraplano** de ella, Isabella fuera de cuadro).

**Descubrimiento (candidato):** `discovered_pos = (0.3, 0.05, 0.2)` (la parada de hoy, validada y bien encuadrada en Cam1, Cam3 y Cam4),
`discovered_yaw` hacia la puerta de la vía `(3.0, 0.6)` (agachada mirando la puerta por donde llegó, como escondida de lo que la sigue),
`discovered_clip = "Crouch_Idle"`, `discovered_cue = "look_back@1"`. **Si en la captura no se lee como «escondida»**, Claude propondrá
moverla junto al bastidor `(0.0, -1.6)`; tú no la muevas sin una prueba que lo respalde.

**Planos** (total ≈ 25 s):

| # | `cam` (fallback) | Encuadre / ángulo | Dur. | Línea | Persona | Isabella | Sonido / notas |
|---|---|---|---|---|---|---|---|
| 1 | (la activa: Cam1/Cam3) | General. Isabella entra; una figura agachada al centro. | 1,6 | — | a los 0 s `look=player` | `do=isabella_walk`; `i=look=actor` | — |
| 2 | Cam3 | Plano medio: se para de golpe y retrocede. | auto (3,0) | 0 «¡Ay! ¿Estái mordida? ¿Estái viva?» | `do=actor_stand`; `step_back;hands_front;look=player` | — | — |
| 3 | cine `mcu` on=isabella (Cam1) | Isabella, quieta. | 1,0 | — | — | `look=actor` | — |
| 4 | cine `mcu` on=actor (Cam3) | Ella, plano medio corto: cuenta con el índice. | auto (3,6) | 1 «Vengo de Buin…» | `count@1:3;look=player` | — | — |
| 5 | Cam4 | **Contraplano** de ella. | auto (4,1) | 2 «¿Viste a un caballero…?» | `hands_front;look=player` | `look=actor` | — |
| 6 | cine `cu` on=isabella (Cam1) | Primer plano de Isabella. No contesta. Baja la vista y mira a Leo. | auto (1,4) | 3 «…» | — | `look_down` (y a los 0,7 s `look=leo`: si no hay forma de diferir un gesto dentro del plano, divide el plano en dos de 0,7 s) | — |
| 7 | cine `insert` on=leo (**skip**) | Leo, a ras de suelo. | 1,2 | — | — | — | Leo no tiene «bajar la cabeza» (`leo_body.gd` no lo trae): queda quieto. |
| 8 | cine `mcu` on=actor (Cam3) | Ella, sonrisa nerviosa, se acomoda la mochila. | auto (3,8) | 4 «Es mi papá…» | `adjust_strap@1;head_tilt;look=player` | `self_hold;look=actor` | — |
| 9 | Cam1 | General: asiente y se da vuelta hacia la puerta de la vía. | 1,2 | — | `nod` | — | — |
| 10 | cine `cu` on=isabella (Cam1) | **Plano de salida.** Isabella sola. | 3,0 | — | `do=exit`; `hide_at=0.4` | `look=3.0,1.4,0.6` | pasos que se alejan; `door_metal` a 1,4 s en `(3.0, 1.0, 0.6)`; cierre 0,8 s después; luego silencio |
| 11 | Cam1 | General, Isabella sola. | 1,5 | — | — | — | silencio; franjas bajan al final |

Con `closeups = false`: 3, 6 y 10 en **Cam1**; 4 y 8 en **Cam3**; 7 se salta; salida de hoy.

### 8.4 Reglas comunes de dirección (para las tres)
- **Cortes secos.** Nada de fundidos, barridos ni movimientos de cámara (si quieres, un acercamiento de 3 % en los `cu`, apagado por defecto).
- Ningún plano de cine dura más de 4,5 s ni menos de 1,0 s. Ningún plano de cine muestra los pies.
- La línea se muestra **al empezar** el plano que la tiene; el texto se borra al empezar un plano sin línea.
- Las franjas suben en ARMING y bajan al final del último plano (o al salir la persona, como hoy, si `exit_mode = "walk"`).
- Sin música nueva. No cambies el `AudioDirector`.

---

## 9. Qué se restaura al terminar y al abortar

Al **terminar** (último plano cumplido) y al **abortar** (muerte de Isabella, `SceneLoader.is_busy()`, la sala se borra, carga de partida),
en **cualquier** estado y plano, `_cleanup` deja:

1. Controles, inmunidad, enemigos, HUD, stick y «diálogo abierto» como antes (`scene_lock.end()`, ya existe).
2. Títere y rig de Isabella quitados (`isabella_puppet.end()`, ya existe). Isabella **no** se teletransporta: queda donde está.
3. Franjas cerradas y borradas.
4. **Cámara activa = la de la sala** (`Room.get_active_camera()`; si es `null`, `camera_at_start`).
5. **Cámara de cine, placa y luz de relleno borradas** (no queda ningún nodo `CineCamera`, `CinePlate` ni `CineFill`).
6. **`layers` de cada malla** de la persona, Isabella y Leo **igual al valor guardado**.
7. **Gancho de `prerendered_background.gd` suelto** y `_canvas` visible si la sala proyecta.
8. Persona oculta y liberada (`queue_free`).
9. **Banderas:** `once_flag` solo si se alcanzó el plano con `do=exit`. Si se abortó antes, **no** se marca y la próxima vez la escena se repite
   completa (igual que hoy). Con `start_mode="discovered"`, al volver a la sala la persona vuelve a estar en su sitio.
10. `isabella_armed`: el arma vuelve a su visibilidad normal.
11. Doble llamada a `_cleanup` no rompe nada (idempotente).

---

## 10. Pruebas exigidas

Agrégalas a `tests/encounters_test.gd` (o, si pasa de ~300 líneas por función de prueba, a un archivo nuevo `tests/encounters_cine_test.gd`
**agregado a `tools/run_tests.sh`**: entonces serán 21 suites y debes decirlo). Usa `tests/test_case.gd` (`_check`, `_seconds`, `_frames`).
Las pruebas que ya existen deben seguir verdes. Si una cambia a propósito (por ejemplo, los tiempos), explica cuál y por qué.

**T2**
- **P-T2-1:** en **todas** las salas (`.tscn` de `levels/`), cada nodo con el script del director cumple
  `seconds[i] ≥ max(1,4; car/14 + 0,6) − 0,05`.
- **P-T2-2:** con `tap_advance = false`, un toque no cambia la línea. Con `true`: un toque a los 0,5 s no cambia la línea, un toque a los 1,1 s
  sí; un toque durante la salida no hace nada; la escena termina igual (mismas banderas, misma restauración).

**T3**
- **P-T3-1:** un plano mal escrito (cámara inexistente, línea 99, clave desconocida) produce `push_warning` y la escena corre como hoy.
- **P-T3-2:** con `shots` vacío, las escenas E1–E3 pasan **todas** las pruebas actuales sin cambios.
- **P-T3-3:** en E1–E3 con `shots`, la cámara activa en cada plano es la que pide la lista (o su `fallback` con `closeups=false`), y el número
  de cambios de cámara es el esperado.
- **P-T3-4:** en cada plano con línea, la cabeza del que habla (persona o Isabella) proyecta con la cámara de ese plano dentro de
  |x| < 0,8 y |y| < 0,7, a relación 16:9 **y** 20:9 (usa `Camera3D.unproject_position` como `encounter_actor.is_on_screen`).
- **P-T3-5:** en T3 no se crea ninguna `Camera3D` nueva (cuenta las cámaras antes y durante).
- **P-T3-6:** `Room.camera_changed` **no** se emite durante toda la escena (conecta la señal y cuenta).
- **P-T3-7:** con `start_mode="discovered"`: la persona está visible al cargar la sala, en `discovered_pos` (±0,05 m); sin `requires_flag` (Hernán
  sin pistola) **no** está visible; con `once_flag` ya puesta no existe.
- **P-T3-8:** al terminar, cámara activa = la de la sala; estado de proyección de `PrerenderedBackground` (si existe) igual al de antes.
- **P-T3-9:** abortar en el plano 1, en un plano del medio y en el plano de salida (forzando `SceneLoader` ocupado o borrando al jugador del
  grupo, como hacen las pruebas actuales) deja todo lo del §9.

**T4** (con `closeups = true` forzado en la prueba)
- **P-T4-1:** con `closeups = false` el resultado es idéntico a T3 (mismas cámaras, sin `CineCamera`).
- **P-T4-2:** con `closeups = true`: existe **una sola** cámara de cine durante la escena y está en el grupo `cine_camera`.
- **P-T4-3:** en cada plano `cine`, el sujeto proyecta dentro de |x| < 0,6 y su cabeza entre +0,05 y +0,45 (NDC); **el otro personaje proyecta
  fuera de cuadro** (|x| > 1 o detrás de la cámara); la cámara está a ≥ 0,4 m de todo personaje; todas las cámaras de cine quedan del mismo
  lado de la línea persona–Isabella que `camera_at_start`.
- **P-T4-4:** durante toda la escena, el estado de proyección de `PrerenderedBackground` no cambia (si la sala tiene fondos) y no se prende
  ninguna sombra de luz.
- **P-T4-5:** las placas se preparan solo en ARMING (cuenta llamadas o marca de tiempo) y la prueba imprime el tiempo total de preparación.
- **P-T4-6:** al terminar y al abortar en cada plano: sin `CineCamera`, `CinePlate` ni `CineFill`; `layers` de todas las mallas iguales a las
  guardadas; gancho suelto.
- **P-T4-7:** 20 escenas seguidas (cargar, forzar, terminar) sin que crezca el número de nodos del árbol.
- **P-T4-8:** con `exit_mode="cut"`, la persona queda oculta a los `hide_at` s del plano de salida y ya no existe al terminar ese plano;
  `once_flag` se marca al empezar ese plano.

**Siempre**
- `GODOT=<ruta> ./tools/run_tests.sh` con **EXIT 0** y **sin «SCRIPT ERROR»** (pega la salida, §1 regla 6).
- `wc -l` de cada archivo que tocaste o creaste: ninguno > ~300 líneas; `encounter_director.gd` ≤ 300.
- `git diff --stat origin/desarrollo` **no** muestra `actors/player/player.gd`, `assets/backgrounds/`, `tools/prerender/` ni `.godot/`.

---

## 11. Cosas que ya fallaron con ChatGPT antes (evítalas)

1. **Afirmar qué clip usa alguien sin leer el valor.** Hubo afirmaciones falsas sobre `Jog_Fwd` y `Sprint`. La verdad, en el código:
   Isabella corre con **`Sprint`** (`actors/player/player.gd:19`: `const JOG_CLIP := "Sprint"`). **El nombre de la constante dice «JOG» pero
   el valor es `Sprint`**: `Jog_Fwd` se descartó porque «se veía esquiando» (`player.gd:18`; `docs/PLAN_MOVIMIENTO_GRAFICA.md` §B). En cambio,
   la salida al trote de Hernán **sí** usa `Jog_Fwd` a 2,4 m/s (`oficina_jefe.py`, `exit_clip="Jog_Fwd"`). **Lección:** lee el valor, no el
   nombre, y cita archivo:línea en cada afirmación técnica.
2. **Tocar `actors/player/player.gd`.** Ya pasó en una entrega anterior (`docs/CHATGPT_LOG.md:651`, lista de archivos tocados). Aquí está
   prohibido. Todo lo de Isabella va por `isabella_puppet.gd` y la API pública (`play_action`, `face_direction`, `model`, `anim`).
3. **Entregar documentos o código sin ejecutar las pruebas.** Varias entregas quedaron con «no ejecutadas localmente; pendiente el CI»
   (`docs/CHATGPT_LOG.md:530-559`, `:699-752`) y le tocó a Claude descubrir los errores. Otro riesgo: tomar como válido un CI verde de un
   commit **anterior** (en `:734` ChatGPT lo advirtió bien: haz lo mismo). Regla: o pegas la salida real del commit que entregas, o escribes
   «PRUEBAS NO EJECUTADAS».
4. **Editar `.tscn` a mano «en paralelo» con los generadores** (`docs/CHATGPT_LOG.md:743`: 17 `.tscn` editados a mano). Prohibido: se cambia
   el `.py` y se regenera.
5. **Decir en el chat una cosa y tener otra en la rama** (`docs/CHATGPT_LOG.md:432`). Tu entrega lista **cada commit** con su hash y su mensaje.
6. **Heurísticas por nombre** (`contains("pesado")`, `contains("gate")`): se rompen al renombrar (`docs/CHATGPT_LOG.md:431`). Usa datos explícitos.
7. **Los primeros CI fallaron por errores de tipado en las pruebas** (`docs/CHATGPT_LOG.md:652`). GDScript tipado: declara tipos y revisa que
   no haya `Variant` implícitos donde el proyecto usa `:=`.
8. **Inventar sobre RE3.** Si describes la escena de Dario, di solo lo confirmado (§0). No inventes planos.
9. **PR hacia `main`.** `Pruebas en PR` se dispara con PR a `main`; **no** lo uses así. Usa `workflow_dispatch` sobre tu rama.

---

## 12. Formato de entrega

Responde en español de Chile, frases cortas. En este orden:

1. **Primera línea:** «PRUEBAS EJECUTADAS: sí / no» y, si es no, por qué (sin Godot, sin clon, etc.).
2. **Rama y commits:** `chatgpt/escenas-cine`, lista de commits (hash corto + mensaje). Un commit por tarea (T1 foto, T2, T3, T4).
3. **Archivos leídos** (de §4) y **archivos tocados** (con `wc -l` de cada uno).
4. **Por tarea:** qué hiciste, qué **no** hiciste y por qué, y cada afirmación técnica con archivo:línea.
5. **Pruebas:** la salida de `run_tests.sh` (las líneas `== suite: RESULTADO…`), el código de salida y el resultado de buscar «SCRIPT ERROR»;
   o el enlace del run de CI con lo mismo. Las pruebas nuevas, por nombre (P-T2-1…).
6. **Mediciones:** tiempo de preparación de placas (P-T4-5), y cualquier valor que hayas medido.
7. **A verificar con captura** (lista para Claude): cada encuadre de §8, la placa, la cara de Isabella de cerca, el arma.
8. **Desvíos** del encargo y por qué.
9. **Decisiones que necesitas de Chris** (si aparecieron nuevas).
10. **Imágenes de T1** adjuntas, con su nombre de archivo.

Además, agrega **al final de `docs/ANALISIS_ESCENAS_CINE.md`, sección §8 «Notas de avance»**, una nota corta con lo mismo (sin las imágenes),
y una entrada en `docs/CHATGPT_LOG.md` con el formato de las anteriores.

---

## 13. Glosario: planos, lentes y FOV en Godot

- **Plano general:** se ven los cuerpos enteros y la sala. En Paine, son las cámaras de la sala (`Cam1`…).
- **Plano medio (MS):** de la cintura a la cabeza. **Plano medio corto (MCU):** del pecho a la cabeza. **Primer plano (CU):** la cara.
  **Detalle (insert):** un objeto (la foto) o un detalle (Leo).
- **Contraplano:** la cámara mira desde el lado opuesto, hacia el que habla. En Paine solo se permite **del mismo lado de la línea** de la
  conversación (regla de los 180°), salvo los contraplanos pintados de la sala (Cam2 de la oficina, Cam4 de la casa de cambios), que ya
  existen y Claude verificará con captura.
- **Reacción:** plano de quien escucha. Es lo que da presencia: el jugador ve cómo le llega lo que oye.
- **Corte seco:** cambio instantáneo de cámara (`make_current()`), sin transición.
- **FOV en Godot:** `Camera3D.fov` es el ángulo **vertical** (el proyecto usa `window/stretch/aspect="expand"`: en horizontal el alto lógico queda fijo y el ancho crece en
  pantallas anchas). Equivalencias aproximadas con una lente de cine de 35 mm (alto de imagen 24 mm): FOV 56° ≈ 23 mm, 68° ≈ 18 mm (las de la sala),
  30° ≈ 45 mm, 24° ≈ 56 mm, 18° ≈ 75 mm, 14° ≈ 100 mm. Lente más larga = fondo más grande y más desenfocado, cara más plana y cercana.
- **NDC:** coordenadas de pantalla de −1 a 1 (centro = 0). Las franjas tapan |y| > 0,76.
