# P24 para ChatGPT: escenas de encuentro «tipo película» — solo T2 (subtítulos legibles) y T3 (cortes entre cámaras ya pintadas)

> **Para Chris:** copia este documento completo y pégaselo a ChatGPT. Es largo a propósito: ChatGPT no ve el juego y necesita todo
> por escrito. **Ya no hay decisiones abiertas** (las contestaste el 16-12-2026; están fijadas en el §2). Cuando ChatGPT entregue,
> un agente Haiku lo verifica y Claude lo revisa antes de fusionar.
>
> **Para ChatGPT:** este es tu encargo completo. Léelo entero antes de tocar nada. Si algo de aquí no calza con el código real,
> **manda el código**: no inventes, anótalo en tu entrega (§12) y sigue con lo demás.

Documento escrito por Claude (Opus/Sonnet) el 16-12-2026, después de leer el código de la rama `desarrollo` (commit 17f98ac).
Análisis de fondo: `docs/ANALISIS_ESCENAS_CINE.md` (léelo primero, sobre todo §2 y §3).

**Qué cambió respecto de la primera versión de este documento:** se **quitaron T1** (hojas de personaje y storyboard: ChatGPT no tiene
créditos de imagen; las imágenes las genera Chris en Nano Banana, ver `docs/NANOBANANA_PERSONAJES_PROMPTS.md`) y **T4** (primeros planos
en vivo: los hace Claude, junto con los modelos 3D nuevos). Quedan **T2 y T3**.

---

## Índice

0. Qué es Paine y qué pasó
1. Reglas duras (si rompes una, la entrega se rechaza entera)
2. Decisiones fijadas (ya no hay valores «por defecto»)
3. Quién hace qué
4. Archivos que DEBES leer antes de escribir una línea (con líneas reales)
5. Cómo funciona hoy el sistema, y las trampas que ya conocemos
6. Tareas T2 y T3, con criterios de aceptación medibles
7. Formato de datos nuevo
8. Especificación de las 3 escenas (lista de planos)
9. Qué se restaura al terminar y al abortar
10. Pruebas exigidas
11. Cosas que ya fallaron con ChatGPT antes (evítalas)
12. Formato de entrega
13. Glosario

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
  **Dario Rosso** en Resident Evil 3 (1999). **Lo confirmado** de esa escena (detalle en `docs/ANALISIS_ESCENAS_CINE.md` §1): Dario
  **ya está** en el almacén cuando llega Jill; es un sobreviviente asustado y terco que perdió a su hija; se niega a ir con ella y se
  encierra en un contenedor; más tarde muere fuera de cámara. **No está confirmado** cuántos planos tiene ni cuáles: **no describas
  planos de RE3 como si los supieras.**
- **Por qué falla hoy** (medido en el código, análisis §2): los subtítulos corren a 22–29 caracteres por segundo (no se alcanzan a leer),
  la persona aparece detrás de la cámara, no hay cortes, y los modelos son zombis con la piel pintada de liso
  (`levels/kit/civilian_look.gd:23,49-52`). **Este encargo arregla los dos primeros puntos y la puesta en escena. Los modelos nuevos y los
  primeros planos los hace Claude después, no tú.**

---

## 1. Reglas duras (si rompes una, la entrega se rechaza entera)

1. **Rama propia: `chatgpt/escenas-cine`**, creada desde `origin/desarrollo`. **Nada en `main`**: ni commits, ni merges, ni Pull Requests
   hacia `main`. Si abres un PR, que sea **hacia `desarrollo`**.
2. **NO toques estos archivos ni carpetas:**
   - `actors/player/player.gd` y `actors/player/player_combat.gd` (a Isabella se la controla **desde fuera**, como ya hace
     `levels/kit/encounter/isabella_puppet.gd`).
   - `assets/backgrounds/` (los fondos pintados) y `tools/prerender/` (el sistema que los pinta).
   - `systems/prerendered_background.gd` (en este encargo **no hace falta**: solo cambias entre cámaras que ya tienen imagen).
   - Los modelos y texturas (`assets/characters/`, `levels/kit/civilian_look.gd`): de eso se encarga Claude.
   - Nada dentro de `.godot/`, ni builds, ni APK.
3. **Las salas se cambian solo con `tools/level_gen/`**: editas el `.py` de la sala y regeneras el `.tscn`
   (`python3 tools/level_gen/<sala>.py`; o dejas que lo haga el workflow **«Regenerar escenas»**, que corre solo en ramas `chatgpt/**`
   cuando cambias algo de `tools/level_gen/`: `.github/workflows/regenerar-escenas.yml`). **Nunca edites un `.tscn` de sala a mano.**
   Lee `tools/level_gen/README.md` antes de empezar.
4. **No inventes APIs.** Antes de llamar una función de Godot o del proyecto, **búscala en el código** y cita archivo:línea en tu
   entrega. Si una función de Godot no aparece en el proyecto, comprueba que exista en Godot 4.7 y en Compatibility; si no puedes
   confirmarlo, no la uses y anótalo.
5. **Los textos de las escenas van tal cual.** Las 15 líneas de diálogo están en los `.py` de las salas (§8) y salen de
   `docs/GUION_MEJORADO.md` §E. **No cambies ni una coma.** Cambias **tiempos**, no textos.
6. **Pruebas:** antes de entregar corre `GODOT=<ruta-a-godot-4.7.2> ./tools/run_tests.sh`. Debe terminar en **EXIT 0** y la salida
   **no debe contener «SCRIPT ERROR»** (una prueba suelta puede decir OK con un script roto: por eso se busca el texto). Pega en tu
   entrega las líneas `== <suite>: RESULTADO...` de **todas** las suites y el código de salida (`echo "EXIT $?"` justo después).
   - **Si tu entorno no tiene Godot 4.7.2 o no puede clonar el repo:** dilo **en la primera línea** de tu entrega. Entonces lanza a mano el
     workflow **«Pruebas en PR»** (`.github/workflows/pruebas-pr.yml`, tiene `workflow_dispatch`) **sobre tu rama** y pega el enlace del
     run, su resultado y el resultado de buscar «SCRIPT ERROR» en el log completo. Si tampoco puedes, escribe
     **«PRUEBAS NO EJECUTADAS»** y no digas nunca que algo funciona.
7. **Reglas de código del proyecto:** GDScript **tipado**, **4 espacios**, comentarios **breves en español**. Nombres por función, nunca por
   versión (`encounter_shots.gd`, no `encounter_v2.gd`). **Ningún script nuevo de más de ~300 líneas.** `encounter_director.gd` ya tiene
   **308 líneas**: **no puede crecer**; al final debe quedar en **≤ 300** (ver T3.8). `class_name` solo en clases base reutilizables
   (aquí **no** hace falta ninguno). Una escena por cosa.
8. **Rendimiento en Android es requisito.** Nada que se cree o se cargue por cuadro; nada de `load()` en mitad de una escena
   (usa `preload` o carga al construir). **No se crea ninguna `Camera3D`, ninguna luz ni ningún nodo de imagen nuevo** en este encargo.
9. **Commits con rutas explícitas** (`git add ruta1 ruta2`), **nunca** `git add -A` ni `git add .`.
10. **Cualquier cosa que dependa de ver el juego** (si un encuadre se ve bien, si una cara se lee, si un brazo se tuerce) **no la afirmes**:
    escribe «a verificar con captura» y Claude la revisa con capturas (`tools/capture_encounter.gd`).
11. **Entrega verificable:** un agente Haiku comprobará tu entrega mecánicamente (§12.1). Cada afirmación suya debe poder repetirse
    con un comando que tú dejes escrito.

---

## 2. Decisiones fijadas (Chris, 16-12-2026)

Todo esto ya está decidido. Se programa como **dato** (un `@export` y un parámetro de `roomkit`) para que cambiarlo después sea cambiar un
valor, pero **el valor de las 3 escenas es el de esta tabla**.

| # | Decisión de Chris | Dato | Valor en las 3 escenas |
|---|---|---|---|
| D1 | Se reabre «sin plano extra de cámara»: **cortes entre las cámaras ya pintadas** (primeros planos en vivo: Claude, después) | `shots` | no vacío en las 3 |
| D2 | **La persona ya está en la sala** cuando llega Isabella (como Dario Rosso) | `start_mode` | `"discovered"` en las 3 |
| D3 | **Tocar la pantalla pasa a la línea siguiente** sin saltar la escena | `tap_advance` | `true` en las 3 |
| D4 | Modelos nuevos sobre base Quaternius CC0 (hecho por Claude; **tú no haces nada** de esto) | — | — |
| D5 | **Mover a Arturo** para que no aparezca apenas empieza el juego | `delay` y `start_cams` de Arturo | `delay=6.0`, `start_cams=["Cam4"]` |
| D6 | ChatGPT programa **solo T2 y T3**, en la rama `chatgpt/escenas-cine`, y luego verifica Haiku | — | — |

**Cómo se cumple D5 sin tocar el disparador del andén:** hoy Arturo empieza a los 1,2 s de terminar la intro (`platform.py:199-200`,
`trigger_flag="intro:…"`, `delay=1.2`), y el jugador pierde unos 20 s de control justo al empezar. Con D2 Arturo **ya está de pie en el
andén**, visible, mirando hacia la vía. La escena empieza cuando se cumplen a la vez: la intro terminó, Isabella lleva **6,0 s** con los
controles libres (el contador `_ready_for` del director, `encounter_director.gd:138-139`, solo avanza mientras las guardas se cumplen) y
**la cámara activa es Cam4** (guarda nueva `start_cams`, ver T3.9). Así el jugador tiene unos segundos de juego antes de la escena y la escena
nunca empieza con una cámara distinta de aquella para la que se diseñaron los planos.

---

## 3. Quién hace qué

### 3.1 Lo que TÚ haces en este encargo
- **T2:** subtítulos legibles (tiempos por regla, pausa sin texto, tocar para pasar a la línea siguiente).
- **T3:** cortes entre las cámaras que **ya tienen** imagen pintada + puesta en escena de «descubrimiento» + guarda `start_cams` + movimiento
  de Arturo (D5).
- Las pruebas automáticas nuevas y la nota de avance.

### 3.2 Lo que NO haces (no lo intentes, no lo prometas)
- **Modelos 3D y texturas**: los hace Claude (etapa M1 del análisis).
- **Primeros planos en vivo** (cámara nueva cerca de la cara, placa desenfocada, luz de relleno, salida con corte, arma de Isabella en la
  escena de Hernán): los hace **Claude** (etapa C2). **No crees ninguna `Camera3D`.**
- **Imágenes, storyboard, hojas de personaje, la foto de la señora de Hernán**: las genera Chris en Nano Banana.
- **Ver el juego.** No puedes juzgar encuadres ni caras: «a verificar con captura».
- **Re-renderizar fondos** o tocar `tools/prerender/`.

### 3.3 Lo que hace Claude / Haiku después de tu entrega
- **Haiku** verifica mecánicamente (rama, archivos tocados, `wc -l`, corre las pruebas, busca «SCRIPT ERROR», revisa que los textos no cambiaron).
- **Claude** revisa tu código, corre otra vez todas las suites, saca capturas con xvfb de cada plano, y decide si se fusiona en `desarrollo`.
- **Chris** prueba en su teléfono.

---

## 4. Archivos que DEBES leer antes de escribir una línea

Léelos **completos**. En tu entrega, di cuáles leíste.

**Proyecto y diseño**
- `CLAUDE.md` (reglas del equipo).
- `docs/ANALISIS_ESCENAS_CINE.md` (el porqué de este encargo; §2.1 trae la tabla de tiempos, §3.2-A la de encuadres).
- `docs/PLAN_ENCUENTROS.md` (todo, incluidas las notas EN0–EN5 al final: dicen qué se desvió del plan y por qué).
- `docs/GUION_MEJORADO.md` §E (las 3 escenas) y «DECISIONES DE CHRIS».
- `docs/GDD.md` §«Escenas de encuentro con franjas» (línea ~759).
- `docs/PENDIENTES_PRUEBA_CHRIS.md`.
- `tools/level_gen/README.md`.

**Sistema de encuentros (lo que vas a extender)** — líneas reales de la rama
- `levels/kit/encounter/encounter_director.gd` (308 líneas): estados `:13`; constantes `:20-29`; `_ready` `:55-63`; `_build_actor` `:66-72`;
  `_physics_process` `:94-119`; `_wait` `:124-140`; `_guards_ok` `:143-150`; `_room` `:153-157`; `_arm` `:162-172`; `_arrive` `:175-183`;
  `_arriving` `:186-198`; `_stop_and_face` `:201-206`; `_talking` `:211-224` (**aquí van los tiempos**: `:224`); `_leave` `:227-239`;
  `_leaving` `:242-257`; `_after` `:260-267`; `_cue` `:280-281`; `_cleanup` `:292-308`.
- `levels/kit/encounter/encounter_config.gd` (40 líneas, solo `@export`).
- `levels/kit/encounter/encounter_actor.gd` (186 líneas): `CLIPS` `:10`; `build` `:38-66`; `place` `:70`; `walk_path` `:80`; `hurry` `:96`;
  `stop` `:104`; `face_toward` `:111`; `facing_error` `:118`; `gesture` `:122`; `look_at_node` `:127`; `look_clear` `:137`; `is_on_screen` `:143`.
- `levels/kit/encounter/encounter_cues.gd` (32 líneas; gestos «nombre@lado:arg;look=…;point=…»).
- `levels/kit/encounter/isabella_puppet.gd` (162 líneas): `begin` `:34`; `walk_to` `:50`; `is_settled` `:88`; `step` `:97`; `end` `:152`.
- `levels/kit/encounter/scene_lock.gd` (71 líneas): bloquea y restaura controles, HUD, stick, enemigos, «diálogo abierto».
- `actors/shared/gesture_rig.gd` y `actors/shared/gesture_catalog.gd` (los 23 nombres de gestos, `gesture_catalog.gd:23-25`).
- `ui/cinematic/letterbox.gd` (167 líneas): constantes `:9-16`; `_ready` y el `Control` que se traga los toques `:31-49` (`_catcher` `:35-39`);
  `show_line` `:106-117`; `clear_line` `:120`.

**Cámaras y fondos (lo que manda en los cortes)**
- `levels/kit/room.gd`: señal `camera_changed` `:6`; `get_active_camera()` `:184`; `_on_zone_entered/exited` `:188-198`; `_refresh` `:201-218`
  (**lee la trampa 1 del §5.2**).
- `levels/kit/camera_zone.gd` (33 líneas): `get_camera()` `:29` devuelve el primer hijo `Camera3D`. En las salas: `Cameras/CamN` es la zona
  (`Area3D`) y `Cameras/CamN/Camera` es la cámara.
- `systems/prerendered_background.gd` (**solo leer**): `_check_camera` `:81-93` busca la imagen por **el nombre del nodo padre de la cámara
  activa**; una cámara **sin** imagen manda `_set_projecting(false)` (`:89`) y la sala vuelve al render en vivo: **por eso en este encargo solo se
  corta a cámaras de zona, que sí tienen imagen**.
- `tools/level_gen/cameras.json`: posición, objetivo y FOV **reales** de cada cámara (las cámaras de los `.py` NO son las que se usan).

**Salas y generador**
- `tools/level_gen/roomkit.py`: `add_encounter` `:73-110` (parámetros y cómo se escriben); `Kit.encounter` `:519`.
- `tools/level_gen/platform.py` `:180-200` (Arturo; **esta sala usa `tscn.py` directo y `roomkit.add_encounter`**, no `Kit`),
  `tools/level_gen/oficina_jefe.py` `:110-131` (Hernán), `tools/level_gen/switch_house.py` `:48-66` (la muchacha).

**Isabella, Leo, sonido (solo leer)**
- `actors/player/player.gd` (**solo leer**): `play_action` `:212`, `face_direction` `:220`, `model`, `anim`, `controls_locked`, `cinematic_immune`.
- `actors/companion/leo.gd` (grupo `"leo"`, `:62`).
- `systems/sfx.gd` (nombres de sonidos: `door`, `door_close`, `door_metal`… **verifica** cada nombre antes de usarlo).
- `ui/dialogue/dialogue.gd:418-424` (cómo el proyecto detecta un toque con `InputEventScreenTouch` y lo consume) y `levels/kit/cinematic.gd:88-96`.
- `project.godot:44` (`pointing/emulate_touch_from_mouse=true`: en escritorio un clic llega como toque).

**Pruebas**
- `tools/run_tests.sh` (la lista de suites está en la línea 6; **hoy son 20**).
- `tests/test_case.gd` (`_start_game`, `_seconds` `:110`, `_frames` `:105`, `_check` `:99`; en `_init` apaga el director de encuentros: tus pruebas
  lo prenden con `DIRECTOR.enabled = true`).
- `tests/encounters_test.gd` (1120 líneas: las pruebas actuales de las 3 escenas; **todas deben seguir verdes** salvo las que cambies a
  propósito y expliques). Mira sobre todo: `_ndc` `:448` (proyección con aspecto), `_platform_new` `:619`, `_run_until` `:635`, `_arturo` `:644`,
  `_office_new` `:810`, `_hernan` `:826`, `_house_new` `:1007`, `_muchacha` `:1021`, y el toque `:566`.
- `tests/levels_test.gd:232-262` (`_check_encounters`: recorridos libres de sólidos, marcas fuera de sólidos y **distancia marca–parada entre
  1,6 y 2,2 m**; por eso `entry_path` se conserva aunque la persona ya esté en su sitio).
- `tools/capture_encounter.gd` (capturas; tú no puedes verlas, pero **no lo rompas**: espera que el director pase por `State.ARRIVING`, ver T3.5).

---

## 5. Cómo funciona hoy el sistema, y las trampas que ya conocemos

### 5.1 Resumen del código real (si el código dice otra cosa, manda el código)

- **Director** (`encounter_director.gd`): `WAITING → ARMING → ARRIVING → STOPPING → TALKING → LEAVING → CLEANUP → DONE` (`:13`).
  - WAITING sondea cada 0,25 s (`POLL`, `:20`, `:96-101`) las guardas (`_guards_ok` `:143-150`: Isabella viva, libre, sin herida, sin diálogo abierto,
    sin coop, sin `interaction.busy`, `trigger_flag` y `requires_flag`, **cero infectados vivos en la sala**) y acumula `_ready_for` hasta `delay`.
  - ARMING (`_arm` `:162-172`): guarda `camera_at_start` (`:164`), `SceneLock.begin`, títere de Isabella, franjas, sonido de puerta.
  - ARRIVING (`:175-198`): la persona aparece en `entry_path[0]` y camina; Isabella camina a su marca cuando la persona se ve en pantalla.
  - TALKING (`_talking` `:211-224`): una línea cada `seconds[i]` (`:224`; la última suma `LINE_PAD = 0.5`); muestra el texto en la franja y aplica
    `actor_cues[i]` e `isabella_cues[i]`. Si alguien abre un `Dialogue.say` (que pausa el árbol), espera (`:212-213`).
  - LEAVING (`_leave` `:227-239`, `_leaving` `:242-257`): **marca `once_flag` al empezar a salir**; la persona camina `exit_path` (o la entrada al
    revés); al salir de pantalla bajan las franjas y se apura ×1,8; al final suena la puerta y, si hay, el remate (`after_sfx`).
  - CLEANUP (`_cleanup` `:292-308`): idempotente; también corre desde `_exit_tree` (`:75-77`) y desde `abort()` (`:89-91`). Aborta si
    Isabella muere o `SceneLoader.is_busy()` (`:102-104`).
- **Fondos** (`prerendered_background.gd:81-93`): cada cuadro mira la cámara activa del viewport; si el nombre de su nodo padre tiene imagen,
  **solo cambia la textura** (barato). Si no tiene, la sala entera vuelve al render en vivo (caro y feo). **Cortar entre cámaras de zona es gratis.**
- **Sala** (`room.gd`): cambia de cámara cuando Isabella entra o sale de una zona.
- **Velocidades medidas** (no las cambies sin medir): Walk de los modelos 0,73–0,90 m/s, Jog_Fwd 2,16–2,65 m/s
  (`encounter_actor.gd:13-14`), Isabella Walk 0,85 m/s.

### 5.2 Trampas conocidas (léelas dos veces)

1. **`Room._refresh` te devuelve la cámara sin avisar** (`room.gd:201-218`). Si ocurre **cualquier** evento de zona (Isabella entra o sale de
   cualquier `CameraZone`), `_refresh` hace `camera.make_current()` sobre la cámara de la zona activa de la sala (`:212-215`: si `best == _active`
   y la cámara no es la actual, la vuelve a poner). Si ese evento llega en mitad de un corte a otra cámara, **el corte se deshace solo**. Por eso:
   Isabella solo camina (títere) durante planos con la **cámara de inicio**, y las marcas ya validadas no cruzan zonas. **Prueba P-T3-6.**
2. **Hay que restaurar la cámara de la sala**, no la del último plano: `Room.get_active_camera()` (`room.gd:184`; devuelve `null` si nunca entró a una
   zona: usa entonces `camera_at_start`). Restauración con `make_current()` y **sin** emitir `camera_changed` (no la emitas tú: `Room` es quien la emite).
3. **`camera_at_start` es `get_viewport().get_camera_3d()`** (`encounter_director.gd:164`) y hoy solo se guarda (para las pruebas). En T3 pasa a ser
   necesario: si es `null`, la escena **no empieza** (guarda en `_guards_ok`, ver T3.9).
4. **Una cámara sin imagen = render en vivo.** Cortar solo a `Cameras/<CamN>/Camera` con `<CamN>.png` en `assets/backgrounds/<sala>/`. Hay PNG de
   Cam1–Cam6 en `platform`, Cam1–Cam2 en `oficina_jefe`, Cam1–Cam4 en `switch_house`. **En modo «Retro»** no hay fondos pintados
   (`PrerenderedBackground` no existe): los cortes igual funcionan, porque la cámara es 3D y la sala está en vivo.
5. **`tools/capture_encounter.gd:32-35`** espera hasta que `director.state == State.ARRIVING` y falla si llega a DONE sin pasar por ahí. Con
   `start_mode="discovered"` **no hay ARRIVING** (T3.5). **Ajusta ese script** para esperar `ARRIVING` **o** `TALKING` (lo que ocurra primero);
   `tools/` no está en la lista prohibida de `tools/prerender/`. Anótalo en tu entrega.
6. **`FlagZone` marca la bandera una sola vez** (`levels/kit/flag_zone.gd:15-18`) y no se desmarca: no sirve como guarda continua. Por eso la guarda
   de cámara (`start_cams`) es un dato nuevo y no una zona.
7. **Aspect `expand`**: el alto lógico es fijo y el ancho crece en pantallas anchas (`project.godot`, `window/stretch/aspect`). Un punto cercano al
   borde derecho a 16:9 queda **más adentro** a 20:9. El caso estricto es 16:9 (`tests/encounters_test.gd:448-451`, `_ndc`).
8. **Entre salas:** una escena en curso se **aborta** si `SceneLoader.is_busy()` (`:102`) y en `_exit_tree` (`:75-77`): tus cambios de cámara deben
   restaurarse **también** ahí (T3.3).

---

## 6. Tareas

Hazlas **en este orden**. **Un commit por tarea** (T2, T3). Si una tarea queda a medias, entrega lo que sí funciona y dilo.

### T2 — Subtítulos legibles + tocar para pasar a la línea siguiente (etapa C0)

**T2.1 Tiempos por regla.** En los 3 `.py` (`platform.py:193`, `oficina_jefe.py:123`, `switch_house.py:60`) cambia `seconds` por la regla
**`max(1,4; caracteres_del_texto_sin_el_nombre / 14 + 0,6)`**, redondeado a una décima. «Caracteres» = largo del texto después de «Nombre: »,
contando espacios y signos (incluidas las comillas « » y las «…»). Valores **ya calculados y comprobados por Claude** (si tu cuenta da otra
cosa, usa estos y muestra tu cuenta):

| Escena | Caracteres por línea | `seconds` |
|---|---|---|
| Arturo | 6, 38, 48, 46, 16 | `[1.4, 3.3, 4.0, 3.9, 1.7]` |
| Hernán | 24, 49, 54, 23, 5 | `[2.3, 4.1, 4.5, 2.2, 1.4]` |
| Muchacha | 33, 42, 49, 3, 45 | `[3.0, 3.6, 4.1, 1.4, 3.8]` |

La línea sin texto real de la muchacha (`Isabella: «…»`, 3 caracteres) queda en 1,4 s: es una pausa.

**T2.2 Tocar = línea siguiente.** Agrega el dato `tap_advance` (`encounter_config.gd`, `roomkit.add_encounter`; valor en las 3 escenas: `True`;
**valor por defecto del dato: `false`** para que otras salas y pruebas no cambien).
- **Dónde se lee el toque.** En `letterbox.gd` agrega una señal `tapped` y emítela cuando llegue un `InputEventScreenTouch` con `pressed = true`.
  Copia el patrón de `ui/dialogue/dialogue.gd:418-424` (un `_input` que mira `InputEventScreenTouch`). **No** cuentes también `InputEventMouseButton`:
  con `emulate_touch_from_mouse = true` un clic ya llega como toque y contarías dos veces. El `Control` de pantalla completa (`_catcher`,
  `letterbox.gd:35-39`) debe **seguir** tragándose los toques para que no lleguen a ninguna otra interfaz (comprobación actual:
  `tests/encounters_test.gd:566-572`).
- **Regla de avance.** En TALKING, si `tap_advance` y llegó un toque **y la línea actual lleva al menos 1,0 s en pantalla** (`MIN_TAP_SECONDS = 1.0`),
  pasa a la línea siguiente: es decir, pon `_line_t = 0.0`. **Nunca** salta la escena entera: el toque de la **última** línea pasa a LEAVING igual que
  hoy (no es «saltar», es adelantar la espera; la salida y todo lo demás ocurre igual). Durante ARMING/ARRIVING/STOPPING y **LEAVING** un toque
  **no hace nada**. Un toque a menos de 1,0 s **no hace nada** (y no «se guarda»).
- **Una pista para el jugador (opcional, solo si cabe sin más código):** nada. No agregues iconos ni textos nuevos.
- **Dónde va el código.** El director **no puede crecer**: conecta la señal en `_arm` (una línea) y deja el resto del manejo en una función
  corta; si no cabe, mueve código a `encounter_shots.gd` (T3.8). Desconecta la señal en `_cleanup`.

**T2.3** Regenera las 3 salas con sus `.py`. **T2.4** Escribe las pruebas **P-T2-1…P-T2-3** del §10.

**Criterios de aceptación de T2 (todos medibles)**
1. `seconds[i] ≥ max(1,4; caracteres/14 + 0,6) − 0,05` en **todos** los `EncounterDirector` de **todas** las salas (P-T2-1), con los valores de la tabla.
2. Con `tap_advance=false`, un toque no cambia la línea (P-T2-2a); con `true`, un toque a los 0,5 s no la cambia y uno a los 1,1 s sí (P-T2-2b).
3. Un toque durante la salida no hace nada y la escena termina con las **mismas banderas** y la **misma restauración** (P-T2-3).
4. Las pruebas que ya existían siguen verdes, salvo las que dependían de los tiempos viejos (las que midan `seconds` o la duración total): lista de
   cuáles cambiaste y por qué en tu entrega.
5. `wc -l` de `encounter_director.gd` **no aumenta** respecto de 308.

### T3 — Cortes entre cámaras ya pintadas + descubrimiento (etapa C1)

**T3.1 Lista de planos (`shots`, formato en §7).** Si `shots` está vacío, **todo funciona exactamente como hoy** (la prueba P-T3-2 lo exige con el lab
`levels/test/encounter_lab.tscn`). Con `shots`, TALKING recorre **planos** en vez de líneas: cada plano puede o no mostrar una línea.

**T3.2 Corte.** Un corte es `make_current()` sobre la `Camera3D` de la `CameraZone` que nombra el plano (`cam=Cam1`). Corte **seco**: sin fundido ni
movimiento. Busca la cámara por nombre de zona bajo la sala: `room.find_child(<CamN>, true, false)` y luego su `Camera3D` con `get_camera()`
(`camera_zone.gd:29`). **No crees cámaras.** `cam=start` significa «la cámara que estaba activa al empezar la escena» (`camera_at_start`).

**T3.3 Restauración de la cámara.** Al terminar el último plano **y al abortar** (en `_cleanup`, incluido el que corre por `_exit_tree`): la cámara
activa vuelve a `Room.get_active_camera()`; si es `null`, a `camera_at_start`; **solo si la cámara a restaurar sigue dentro del árbol**
(`is_inside_tree()`; al borrar la sala puede no estarlo). Sin emitir `camera_changed`.

**T3.4 Isabella solo camina en planos con la cámara de inicio.** El títere (`isabella_puppet.gd`) camina a su marca durante el plano que lleva
`do=isabella_walk`; ese plano usa `cam=start` (§8). Si cruzara una zona, `room.gd` cambiaría la cámara solo (trampa 1 del §5.2). **P-T3-6.**

**T3.5 Descubrimiento (`start_mode = "discovered"`).** La persona se construye **visible** al cargar la sala en `discovered_pos`, mirando a
`discovered_yaw` (radianes; mismo criterio que `atan2(dx, dz)` de `encounter_director.gd:178`), con el clip `discovered_clip` (`Idle` o `Crouch_Idle`)
y el gesto `discovered_cue`.
- `Crouch_Idle` existe en `assets/characters/animations/ual_humanoid.glb`: **agrégalo** a `CLIPS` (`encounter_actor.gd:10`). **Verifica** que exista con
  una prueba (P-T3-7c); si no existe en el GLB, no inventes: usa `Idle`, anótalo y avisa.
- **Si la escena no puede ocurrir** (falta `requires_flag`, hay `forbid_flag`, `once_flag` o `skip_if_flag` ya puestos), la persona **no se muestra**:
  el director ya libera al actor en esos casos (`:57-62`, `:127-135`); **no lo rompas**.
- **No hay estado ARRIVING.** De ARMING pasa directo al primer plano (se arma como hoy: franjas, bloqueo, títere). El estado `STOPPING` se conserva
  como espera corta hasta que Isabella llegue a su marca **solo** si el primer plano no la mueve (en las 3 escenas el plano 1 la mueve: `do=isabella_walk`).
  Para que `capture_encounter.gd` y la historia de estados no se rompan: ARMING → TALKING (la lista `history` seguirá teniendo `ARMING, TALKING`).
- **Colisión de la persona mientras espera de pie:** hoy el actor **no tiene colisión** (`encounter_actor.gd:3`); con D2 está a la vista durante el juego
  libre y Isabella podría atravesarlo. Agrega un `StaticBody3D` con una cápsula (radio 0,3, alto 1,6) **solo en modo discovered**, en la misma capa de
  colisión que los sólidos de la sala (**búscala** en `levels/kit/room.gd`, `_solidify_props`, y en `levels_test.gd`, `query.collision_mask = 1`), y bórralo
  al empezar ARMING (para no estorbar al títere). Si no consigues una capa segura, **no lo hagas** y anótalo.
- Con `start_mode = "door"` todo queda como hoy.

**T3.6 Salida.** Como hoy: la persona camina `exit_path` (o la entrada al revés) y las franjas bajan cuando sale de pantalla. En el plano con
`do=exit` el director pasa a LEAVING (código de hoy, `_leave` `:227-239`, **sin cambios**: marca `once_flag`, mira, camina). Ese plano **dura hasta
que LEAVING termina** (incluido el remate `after_sfx`). La cámara de ese plano es la que muestra a la persona saliendo (§8). **El corte de salida
con primeros planos es de Claude, no tuyo.**

**T3.7 Marcas y zonas.** **No** cambies las marcas de Isabella, `door_pos`, `entry_path`, `exit_path` ni las zonas de disparo: están validadas
(`levels_test._check_encounters`, `:232-262`). Las posiciones de descubrimiento del §8 **coinciden con la última parada de `entry_path`**, que ya
pasa esas pruebas (marca–parada 1,6–2,2 m, libre de sólidos). Si aun así una prueba falla, ajusta lo mínimo y anótalo.

**T3.8 El director no puede crecer.** Mete la lógica de planos en **`levels/kit/encounter/encounter_shots.gd`** (nuevo, `RefCounted`, ≤ 300 líneas):
lee el texto del plano, lo valida, dice qué cámara, qué línea, cuánto dura, qué gestos y qué acciones. Saca del director lo que haga falta
(por ejemplo `_guards_ok` y `_room` a **`levels/kit/encounter/encounter_guards.gd`**, nuevo, `RefCounted`) para que `encounter_director.gd` quede en
**≤ 300 líneas** (hoy 308). Verifica con `wc -l`.

**T3.9 Guarda `start_cams` y movimiento de Arturo (D5).** Dato nuevo `start_cams: PackedStringArray` (defecto `[]` = cualquiera). En `_guards_ok`, si no
está vacío: la cámara activa de la sala (`Room.get_active_camera()`) debe existir y el **nombre de su nodo padre** (`camera.get_parent().name`, la zona)
debe estar en la lista. Valores: Arturo `["Cam4"]`, Hernán `["Cam1"]`, muchacha `["Cam1", "Cam3"]`. Arturo además `delay=6.0` (hoy 1,2).
Además, si `camera_at_start` es `null` al armar (trampa 3 del §5.2) la guarda no se cumple y la escena espera. Si en la prueba (P-T3-10) Arturo no empieza dentro de los 12 s después de la intro con Isabella quieta en el `spawn start`, explica por qué.

**Criterios de aceptación de T3 (todos medibles)**
1. **Datos válidos:** cada plano de las 3 escenas usa una cámara que **existe** en la sala **y** tiene PNG en `assets/backgrounds/<sala>/` (P-T3-1b).
2. **Plano mal escrito** (cámara inexistente, línea fuera de rango, clave desconocida, `dur` ≤ 0): `push_warning` y la escena corre como hoy, con `shots`
   ignorado (P-T3-1a).
3. **Sin `shots`**, E1–E3 pasan **todas** las pruebas actuales sin tocarlas (P-T3-2).
4. **Cortes esperados:** el número de cambios de cámara y la cámara activa en cada plano coinciden con la lista del §8 (P-T3-3). Expectativas: Arturo 6 cortes,
   Hernán 6, muchacha 7 si empieza en Cam1 y 6 si empieza en Cam3.
5. **Encuadre del que habla:** en cada plano con línea, la cabeza del que habla (persona o Isabella; cabeza = posición del modelo + 1,6 m, muchacha 1,45 m)
   proyecta con la cámara de ese plano dentro de **|x| < 0,90 y |y| < 0,70 a 16:9** y de **|x| < 0,80 y |y| < 0,70 a 20:9** (P-T3-4). Los cálculos de Claude dan
   0,83 para Arturo en Cam1 a 16:9: por eso 0,90. **Si algún plano falla, no muevas cámaras ni personas: dilo en la entrega** (es un dato para Claude).
6. **Ninguna `Camera3D` nueva** durante la escena (P-T3-5).
7. **`Room.camera_changed` no se emite** durante toda la escena (P-T3-6).
8. **Descubrimiento:** persona visible al cargar la sala, en `discovered_pos` (±0,05 m); sin `requires_flag` (Hernán sin pistola) **no** visible; con `once_flag`
   puesta no existe (P-T3-7).
9. **Al terminar:** cámara activa = la de la sala (`Room.get_active_camera()`), y el estado de proyección de `PrerenderedBackground` (si existe) igual al de antes
   (P-T3-8).
10. **Abortos** en el plano 1, en un plano del medio y en el plano de salida dejan todo lo del §9 (P-T3-9).
11. **Guarda y D5:** Arturo no empieza con otra cámara activa; empieza ≥ 6,0 s después de que los controles queden libres (P-T3-10).
12. **Tamaños:** `encounter_director.gd` ≤ 300 líneas; ningún archivo nuevo o tocado pasa de ~300 (salvo `tests/encounters_test.gd`, que ya tenía 1120; tus pruebas
    nuevas van en archivo aparte, ver §10).

---

## 7. Formato de datos nuevo

Todos van en `encounter_config.gd` como `@export` y en `roomkit.add_encounter(...)` como parámetros con valor por defecto (para que las salas que no los usen
no cambien: **`encounter_lab.tscn` y las demás deben quedar idénticas**).

| Dato | Tipo | Defecto | Qué es |
|---|---|---|---|
| `shots` | `PackedStringArray` | `[]` | Un texto por plano (abajo). Vacío = comportamiento de hoy. |
| `start_mode` | `String` | `"door"` | `"door"` (hoy) o `"discovered"`. |
| `discovered_pos` | `Vector3` | `ZERO` | Posición de la persona al cargar la sala (coordenadas de la sala). Debe ser igual a `entry_path[-1]`. |
| `discovered_yaw` | `float` | `0.0` | Hacia dónde mira (rad, `atan2(dx, dz)`). |
| `discovered_clip` | `String` | `"Idle"` | `Idle` o `Crouch_Idle`. |
| `discovered_cue` | `String` | `""` | Gesto mientras espera (sintaxis de `encounter_cues.gd`). |
| `tap_advance` | `bool` | `false` | T2.2. |
| `start_cams` | `PackedStringArray` | `[]` | T3.9: nombres de zona de cámara con las que puede empezar la escena. |

**Texto de un plano:** claves separadas por ` | ` (espacio, barra, espacio). Las claves:

| Clave | Valores | Obligatoria | Ejemplo |
|---|---|---|---|
| `cam` | nombre de una `CameraZone` de la sala (`Cam1`…) o `start` (la cámara con que empezó la escena) | sí | `cam=Cam4` |
| `line` | índice (desde 0) en `lines`, o `-` (plano sin texto) | sí | `line=2` |
| `dur` | `auto` (= `seconds[line]`; con `line=-` no vale), un número de segundos > 0, o `exit` (solo con `do=exit`: dura hasta que LEAVING termina) | sí | `dur=auto`, `dur=1.0` |
| `a` | gestos de la persona al empezar el plano (sintaxis de `encounter_cues.gd`, separados por `;`) | no | `a=head_shake;look_down` |
| `i` | gestos de Isabella al empezar el plano | no | `i=look=actor` |
| `do` | acciones separadas por coma: `isabella_walk` (el títere camina a su marca), `actor_turn` (la persona se da vuelta hacia Isabella: `face_toward`), `actor_stand` (de `Crouch_Idle` a `Idle`), `exit` (empieza la salida) | no | `do=actor_turn,isabella_walk` |

- **Orden de efectos al empezar un plano:** corte de cámara → gestos de la línea (`actor_cues[line]`, `isabella_cues[line]`, como hoy) → `a` e `i` del plano →
  `do` → texto de la línea (o se borra el texto si `line=-`).
- `encounter_cues.gd` debe aceptar además `look=leo` (busca el grupo `"leo"`). Es el único cambio de sintaxis de gestos. Si no hay Leo en la sala, no hace nada.
- **Validación:** `encounter_shots.gd` revisa cada plano al cargar la sala y, si algo está mal, `push_warning` con el número de plano y la escena usa el comportamiento
  de hoy (P-T3-1a). La escena **tampoco** puede quedar a medias: valida **todos** los planos antes de usar ninguno.
- `once_flag` se marca **al empezar el plano con `do=exit`** (igual que hoy al empezar LEAVING).
- **Se exige**: el último plano es el único con `do=exit`; `dur=exit` solo en ese plano; `do=isabella_walk` aparece **una vez** y en un plano con `cam=start`.

---

## 8. Especificación de las 3 escenas

Los textos de las líneas **no se tocan**. Los índices de línea son los de `lines` en cada `.py` (empiezan en 0). `Isabella:` y `Arturo:` etc. ya están en el texto.
Las duraciones `auto` salen de T2.1. Los encuadres de este §8 son **cálculos de Claude, a verificar con captura**, no mediciones.

### 8.1 E1 — Arturo, andén norte (`platform`)

**Contexto (no se cambia):** sin infectados (antes de la pistola: `forbid_flag="found:pistol"`), `trigger_flag="intro:res://levels/station/platform.tscn"`,
`skip_if_flag="seen:arturo_runs"`, `once_flag="met:arturo"`. Marca de Isabella `(-4.2, 0.05, 3.1)`; `spawn start` de Isabella ≈ `(-5.0, 0, 3.0)`.
Cámara de la sala al empezar: **Cam4** (FOV 56). Otra cámara pintada útil: **Cam1** (FOV 68, plano más cerrado: la persona queda cerca del borde derecho).

**Datos:** `start_mode="discovered"`, `discovered_pos=(-2.3, 0.05, 3.1)` (igual a `entry_path[-1]`), `discovered_yaw=-2.51` (hacia el túnel norte:
`atan2(-7 − (−2.3), −3.3 − 3.1) ≈ −2.51`; compruébalo), `discovered_clip="Idle"`, `discovered_cue="look_down"`, `tap_advance=True`, `delay=6.0`,
`start_cams=["Cam4"]`. `door_pos`, `door_sfx`, `entry_path` y `exit_path` **sin cambio** (la salida es la de hoy, camina por `exit_path` hacia la sala de espera).

**Planos** (los `a`/`i` de cada línea ya están en `actor_cues`/`isabella_cues` del `.py`; aquí solo lo que se suma):

```
shots = [
 "cam=start | line=- | dur=2.0 | a=look_back@1 | i=look=actor | do=actor_turn,isabella_walk",
 "cam=Cam1 | line=0 | dur=auto",
 "cam=Cam4 | line=- | dur=1.0 | i=look=actor",
 "cam=Cam1 | line=1 | dur=auto",
 "cam=Cam1 | line=2 | dur=auto",
 "cam=Cam4 | line=3 | dur=auto",
 "cam=Cam4 | line=4 | dur=auto",
 "cam=Cam1 | line=- | dur=1.6 | a=nod;adjust_tie;look=player",
 "cam=Cam4 | line=- | dur=exit | do=exit",
]
```
Duración de TALKING ≈ 2,0 + 1,4 + 1,0 + 3,3 + 4,0 + 3,9 + 1,7 + 1,6 = **18,9 s** (+ 0,5 de la última línea) y luego la salida. Cortes: Cam4→Cam1→Cam4→Cam1→(sin corte)→Cam4→(sin corte)→Cam1→Cam4: **6 cortes**.
(El primer plano es `cam=start` = Cam4, así que no hay corte al empezar.)

### 8.2 E2 — Hernán, oficina del jefe (`oficina_jefe`)

**Contexto (no se cambia):** `requires_flag="found:pistol"` (por eso «¡No dispare!»), `trigger_flag="zone:hernan_office"` (`ZoneHernan`, `oficina_jefe.py:115`),
`skip_if_flag="seen:hernan_runs"`, `once_flag="met:hernan"`, salida al trote (`exit_clip="Jog_Fwd"`, `exit_speed=2.4`), remate `after_sfx="hurt"` (la tos de Raúl).
Marca de Isabella `(-2.9, 0.05, 3.0)`. Cámara de la sala al empezar: **Cam1** (FOV 56). **Cam2** (FOV 56, desde el oeste): Hernán queda ~2,4 m, centrado, en plano medio;
Isabella queda **fuera de cuadro**: es el contraplano gratis.

**Datos:** `start_mode="discovered"`, `discovered_pos=(-1.4, 0.05, 1.95)` (la parada de hoy, al sur del escritorio), `discovered_yaw` hacia el escritorio (norte;
calcula `atan2(dx, dz)` hacia `(-1.4, 1.0)` y compruébalo), `discovered_clip="Idle"`, `discovered_cue="hand_chest@1;look_down"`, `tap_advance=True`,
`start_cams=["Cam1"]`, `delay` sin cambio (1,0).

```
shots = [
 "cam=start | line=- | dur=1.8 | a=look_back@1 | i=look=actor | do=actor_turn,isabella_walk",
 "cam=Cam2 | line=0 | dur=auto",
 "cam=Cam1 | line=- | dur=1.0 | i=look=actor",
 "cam=Cam2 | line=1 | dur=auto",
 "cam=Cam2 | line=2 | dur=auto",
 "cam=Cam1 | line=- | dur=1.0 | i=look=actor",
 "cam=Cam1 | line=3 | dur=auto",
 "cam=Cam2 | line=4 | dur=auto",
 "cam=Cam1 | line=- | dur=exit | do=exit",
]
```
Cortes: Cam1→Cam2→Cam1→Cam2→(sin corte)→Cam1→(sin corte)→Cam2→Cam1: **6 cortes**. TALKING ≈ 1,8 + 2,3 + 1,0 + 4,1 + 4,5 + 1,0 + 2,2 + 1,4 = **18,3 s**.
**Sin pistola no se muestra** (`requires_flag`). Los planos sin línea no borran nada que no deban (el texto se borra al empezar un plano `line=-`).

### 8.3 E3 — La muchacha, casa de cambios (`switch_house`)

**Contexto (no se cambia):** sala segura, sin infectados. `trigger_flag="zone:muchacha_house"` (`switch_house.py:52`), `once_flag="met:muchacha"`, `delay=1.0`,
marca de Isabella `(-1.5, 0.05, 0.05)` (franja donde se solapan Cam1 y Cam3: sin corte por zonas). Cámara al empezar: **Cam1 o Cam3** (la que esté activa: `cam=start`).
Cámaras pintadas útiles: **Cam1** (ella al centro a ~2,7 m), **Cam3** (ella a ~2,2 m, plano medio), **Cam4** (desde el oeste: **contraplano**, Isabella fuera de cuadro).

**Datos:** `start_mode="discovered"`, `discovered_pos=(0.3, 0.05, 0.2)` (la parada de hoy), `discovered_yaw` hacia la puerta de la vía `(3.0, 0.6)`
(`atan2(3.0 − 0.3, 0.6 − 0.2)`; compruébalo), `discovered_clip="Crouch_Idle"`, `discovered_cue="look_back@1"`, `tap_advance=True`, `start_cams=["Cam1", "Cam3"]`.
**Si en la captura de Claude no se lee como «escondida»**, Claude propondrá moverla junto al bastidor `(0.0, -1.6)`; tú no la muevas.

```
shots = [
 "cam=start | line=- | dur=1.6 | a=look=player | i=look=actor | do=isabella_walk",
 "cam=Cam3 | line=0 | dur=auto | do=actor_stand",
 "cam=Cam1 | line=- | dur=1.0 | i=look=actor",
 "cam=Cam3 | line=1 | dur=auto",
 "cam=Cam4 | line=2 | dur=auto",
 "cam=Cam1 | line=3 | dur=auto",
 "cam=Cam3 | line=4 | dur=auto",
 "cam=Cam1 | line=- | dur=exit | do=exit",
]
```
Cortes si empieza en Cam1: Cam1→Cam3→Cam1→Cam3→Cam4→Cam1→Cam3→Cam1 = **7 cortes**; si empieza en Cam3: **6** (el primero no corta). El plano 1 **no** hace `actor_turn`: ella
se pone de pie con `actor_stand` en el plano 2 y retrocede con el gesto de la línea 0 (ya está en `actor_cues[0]`). TALKING ≈ 1,6 + 3,0 + 1,0 + 3,6 + 4,1 + 1,4 + 3,8 = **18,5 s**.

### 8.4 Reglas comunes de dirección
- **Cortes secos.** Nada de fundidos, barridos ni movimientos de cámara.
- La línea se muestra **al empezar** el plano que la tiene; el texto se borra al empezar un plano sin línea.
- Las franjas suben en ARMING y bajan cuando la persona sale de pantalla (como hoy).
- Sin música nueva. No cambies el `AudioDirector`. Sin sonidos nuevos (la puerta y el remate son los de hoy).
- Con `tap_advance`, el texto de cada línea nunca está menos de 1,0 s.

---

## 9. Qué se restaura al terminar y al abortar

Al **terminar** (último plano cumplido) y al **abortar** (muerte de Isabella, `SceneLoader.is_busy()`, la sala se borra, carga de partida), en **cualquier** estado y plano,
`_cleanup` deja:

1. Controles, inmunidad, enemigos, HUD, stick y «diálogo abierto» como antes (`scene_lock.end()`, ya existe).
2. Títere y rig de Isabella quitados (`isabella_puppet.end()`, ya existe). Isabella **no** se teletransporta: queda donde está.
3. Franjas cerradas y borradas; **señal `tapped` desconectada**.
4. **Cámara activa = la de la sala** (`Room.get_active_camera()`; si es `null`, `camera_at_start`; solo si sigue en el árbol).
5. Persona oculta y liberada (`queue_free`); **el `StaticBody3D` de espera**, si lo agregaste, liberado.
6. **Banderas:** `once_flag` solo si se alcanzó el plano con `do=exit`. Si se abortó antes, **no** se marca y la próxima vez la escena se repite completa (igual que hoy).
   Con `start_mode="discovered"`, al volver a la sala la persona vuelve a estar en su sitio.
7. Doble llamada a `_cleanup` no rompe nada (idempotente).

---

## 10. Pruebas exigidas

Tus pruebas nuevas van en un **archivo nuevo `tests/encounters_cine_test.gd`** (el de `encounters_test.gd` ya tiene 1120 líneas y no debe crecer), que **agregas a la
lista de la línea 6 de `tools/run_tests.sh`** (`... documents encounters encounters_cine`): serán **21 suites** y debes decirlo. Usa `tests/test_case.gd`
(`_check`, `_seconds`, `_frames`) y copia los ayudantes que necesites de `tests/encounters_test.gd` (`_ndc` `:448`, `_platform_new` `:619`, `_office_new` `:810`,
`_house_new` `:1007`, `_run_until` `:635`). **Actualiza también `CLAUDE.md`** («20 suites» → «21 suites») y `.github/workflows/*.yml` si listan las suites
(búscalas con `grep -rn "encounters" .github tools`). Las pruebas que ya existen deben seguir verdes; si una cambia a propósito (por ejemplo, los tiempos), explica cuál y por qué.

**T2**
- **P-T2-1:** en **todas** las salas (`.tscn` de `levels/`), cada nodo con el script del director cumple `seconds[i] ≥ max(1,4; caracteres/14 + 0,6) − 0,05`
  (caracteres del texto sin el nombre) y `seconds.size() == lines.size()`. Imprime la tabla `sala/nodo/línea/caracteres/seconds`.
- **P-T2-2a:** con `tap_advance = false`, un toque (`InputEventScreenTouch` por `Input.parse_input_event`, como `encounters_test.gd:566`) no cambia la línea.
- **P-T2-2b:** con `true`: un toque a los 0,5 s de empezar una línea no la cambia; uno a los 1,1 s sí (la línea sube en 1 y su texto cambia).
- **P-T2-3:** un toque durante LEAVING no hace nada; la escena termina con las mismas banderas (`met:*` puesta, `encounter_skipped:*` no) y la misma restauración que sin toques.
- **P-T2-4:** el toque de la **última** línea lleva a LEAVING (no a DONE directo): `history` contiene `LEAVING` antes de `DONE`.
- **P-T2-5:** un toque **no** llega a la interfaz de abajo (el `Catcher` lo sigue consumiendo; igual que `encounters_test.gd:566-572`).

**T3**
- **P-T3-1a:** un plano mal escrito (cámara inexistente, línea 99, clave desconocida, `dur=0`) produce `push_warning` y la escena corre como hoy (`shots` ignorado).
  (Cómo detectar un `push_warning` en una prueba: si no hay forma limpia, agrega un contador `warnings` en `encounter_shots.gd` y léelo.)
- **P-T3-1b:** en las 3 escenas reales, cada `cam=` (salvo `start`) nombra una zona que existe y cuyo `assets/backgrounds/<sala>/<CamN>.png` existe.
- **P-T3-2:** con `shots` vacío, el lab de encuentros y E1–E3 (cargadas **sin** `shots`) pasan **todas** las pruebas actuales sin cambios.
- **P-T3-3:** en E1–E3 con `shots`, la cámara activa en cada plano es la que pide la lista, y el número de cambios de cámara es el del §6 (T3, criterio 4).
- **P-T3-4:** en cada plano con línea, la cabeza del que habla proyecta dentro de |x| < 0,90 y |y| < 0,70 a 16:9 **y** |x| < 0,80 y |y| < 0,70 a 20:9
  (usa `_ndc`). **Imprime** el valor de cada plano (así Claude ve cuánto margen hay).
- **P-T3-5:** no se crea ninguna `Camera3D` nueva (cuenta `find_children("*", "Camera3D", true, false)` antes y durante la escena).
- **P-T3-6:** `Room.camera_changed` **no** se emite durante toda la escena (conecta la señal y cuenta).
- **P-T3-7a:** con `start_mode="discovered"`: la persona está visible al cargar la sala, en `discovered_pos` (±0,05 m). **7b:** sin `requires_flag` (Hernán sin pistola)
  **no** está visible. **7c:** con `once_flag` ya puesta no existe; la escena de la muchacha tiene `Crouch_Idle` entre los clips del actor.
- **P-T3-8:** al terminar, cámara activa = la de la sala; estado de proyección de `PrerenderedBackground` (si existe) igual al de antes.
- **P-T3-9:** abortar en el plano 1, en un plano del medio y en el plano de salida (forzando `SceneLoader` ocupado o sacando al jugador del grupo, como hacen las
  pruebas actuales) deja todo lo del §9.
- **P-T3-10:** Arturo con Isabella quieta en `start`: no empieza antes de 6,0 s tras quedar libre; empieza con Cam4; si la cámara activa es otra, no empieza.
- **P-T3-11:** el orden de efectos de un plano (corte → gestos de la línea → `a`/`i` → `do` → texto) con un doble de prueba que registre las llamadas.

**Siempre**
- `GODOT=<ruta> ./tools/run_tests.sh` con **EXIT 0** y **sin «SCRIPT ERROR»** (pega la salida, §1 regla 6).
- `wc -l` de cada archivo que tocaste o creaste: ninguno > ~300 líneas; `encounter_director.gd` ≤ 300.
- `git diff --stat origin/desarrollo` **no** muestra `actors/player/`, `assets/backgrounds/`, `tools/prerender/`, `systems/prerendered_background.gd` ni `.godot/`.
- `bash tools/level_gen/regenerar_todo.sh` no deja diferencias inesperadas: `git diff --stat` solo muestra
  los 3 `.tscn` de las escenas y los archivos que tocaste a propósito.

---

## 11. Cosas que ya fallaron con ChatGPT antes (evítalas)

1. **Afirmar qué clip usa alguien sin leer el valor.** Hubo afirmaciones falsas sobre `Jog_Fwd` y `Sprint`. La verdad, en el código: Isabella corre con **`Sprint`**
   (`actors/player/player.gd:19`: `const JOG_CLIP := "Sprint"`). **El nombre de la constante dice «JOG» pero el valor es `Sprint`**. En cambio, la salida al trote de Hernán
   **sí** usa `Jog_Fwd` a 2,4 m/s (`oficina_jefe.py`, `exit_clip="Jog_Fwd"`). **Lección:** lee el valor, no el nombre, y cita archivo:línea en cada afirmación técnica.
2. **Tocar `actors/player/player.gd`.** Ya pasó (`docs/CHATGPT_LOG.md:651`). Aquí está prohibido. Todo lo de Isabella va por `isabella_puppet.gd` y la API pública.
3. **Entregar código sin ejecutar las pruebas.** Varias entregas quedaron con «no ejecutadas localmente; pendiente el CI» (`docs/CHATGPT_LOG.md:530-559`, `:699-752`) y le tocó a
   Claude descubrir los errores. Otro riesgo: tomar como válido un CI verde de un commit **anterior** (en `:734` ChatGPT lo advirtió bien: haz lo mismo). Regla: o pegas la salida real
   del commit que entregas, o escribes «PRUEBAS NO EJECUTADAS».
4. **Editar `.tscn` a mano «en paralelo» con los generadores** (`docs/CHATGPT_LOG.md:743`: 17 `.tscn` editados a mano). Prohibido: se cambia el `.py` y se regenera.
5. **Decir en el chat una cosa y tener otra en la rama** (`docs/CHATGPT_LOG.md:432`). Tu entrega lista **cada commit** con su hash y su mensaje.
6. **Heurísticas por nombre** (`contains("pesado")`, `contains("gate")`): se rompen al renombrar (`docs/CHATGPT_LOG.md:431`). Usa datos explícitos.
7. **Los primeros CI fallaron por errores de tipado en las pruebas** (`docs/CHATGPT_LOG.md:652`). GDScript tipado: declara tipos y revisa que no haya `Variant` implícitos donde el
   proyecto usa `:=`.
8. **Inventar sobre RE3.** Si describes la escena de Dario, di solo lo confirmado (§0). No inventes planos.
9. **PR hacia `main`.** `Pruebas en PR` se dispara con PR a `main`; **no** lo uses así. Usa `workflow_dispatch` sobre tu rama.
10. **Pruebas que «pasan» sin probar nada.** Una prueba suelta puede decir OK con un script roto. Cada prueba tuya debe fallar si se rompe lo que prueba: antes de entregar, rompe a
    propósito una cosa (por ejemplo, pon `seconds[0] = 0.5`) y comprueba que la prueba **falla**; cuéntalo en la entrega.
11. **Crear lo que está prohibido «por si acaso»** (una cámara, una luz, una placa). T4 no es tuya: si ves algo que parece faltar para los primeros planos, anótalo y no lo hagas.

---

## 12. Formato de entrega

Responde en español de Chile, frases cortas. En este orden:

1. **Primera línea:** «PRUEBAS EJECUTADAS: sí / no» y, si es no, por qué (sin Godot, sin clon, etc.).
2. **Rama y commits:** `chatgpt/escenas-cine`, lista de commits (hash corto + mensaje). **Un commit por tarea** (T2, T3).
3. **Archivos leídos** (de §4) y **archivos tocados** (con `wc -l` de cada uno, antes y después si ya existían).
4. **Por tarea:** qué hiciste, qué **no** hiciste y por qué, y cada afirmación técnica con archivo:línea.
5. **Pruebas:** la salida de `run_tests.sh` (las líneas `== suite: RESULTADO…`), el código de salida y el resultado de buscar «SCRIPT ERROR»; o el enlace del run de CI con lo mismo.
   Las pruebas nuevas, por nombre (P-T2-1…). **La salida literal de P-T3-4** (valores de proyección por plano).
6. **Mediciones:** cuántos segundos duran de verdad las 3 escenas en la prueba (de ARMING a DONE, con y sin toques).
7. **A verificar con captura** (lista para Claude): cada plano de §8 (cámara, encuadre de cada cara), que Arturo se vea «esperando» al empezar el juego, que la muchacha se lea
   «escondida», que el modelo de Hernán se vea (hoy parece sin cabeza en la captura de Claude: ver `docs/capturas_escenas/`).
8. **Desvíos** del encargo y por qué.
9. **Decisiones que necesitas de Chris** (si aparecieron nuevas).

Además, agrega **al final de `docs/ANALISIS_ESCENAS_CINE.md`, sección §8 «Notas de avance»**, una nota corta con lo mismo, y una entrada en `docs/CHATGPT_LOG.md` con el formato de las anteriores.

### 12.1 Qué comprobará Haiku (para que lo dejes escrito y fácil)
Haiku repetirá, en este orden, y cada uno debe pasar: (1) rama = `chatgpt/escenas-cine` y `git log origin/desarrollo..` solo trae tus commits; (2) `git diff --stat origin/desarrollo`
sin archivos prohibidos; (3) los 15 textos de líneas idénticos a `origin/desarrollo` (`git diff origin/desarrollo -- tools/level_gen | grep '^[-+].*lines='` vacío); (4) `wc -l` (director ≤ 300,
nuevos ≤ 300); (5) `GODOT=… ./tools/run_tests.sh` → EXIT 0, 21 suites, sin «SCRIPT ERROR»; (6) la prueba P-T2-1 falla si se pone un `seconds` a 0,5 (ensayo de mutación);
(7) `grep -rn "Camera3D.new\|OmniLight3D.new" levels/kit/encounter` no trae nada nuevo; (8) tu nota en `docs/ANALISIS_ESCENAS_CINE.md` §8.

---

## 13. Glosario

- **Plano general:** se ven los cuerpos enteros y la sala. En Paine, son las cámaras de la sala (`Cam1`…).
- **Plano medio:** de la cintura a la cabeza. **Primer plano:** la cara. (Los primeros planos en vivo no son parte de este encargo.)
- **Contraplano:** la cámara mira desde el lado opuesto, hacia el que habla. En este encargo solo se usan los contraplanos **ya pintados** de la sala (Cam2 de la oficina, Cam4 de la casa de cambios).
- **Reacción:** plano de quien escucha. Es lo que da presencia: el jugador ve cómo le llega lo que oye.
- **Corte seco:** cambio instantáneo de cámara (`make_current()`), sin transición.
- **FOV en Godot:** `Camera3D.fov` es el ángulo **vertical** (el proyecto usa `window/stretch/aspect="expand"`: el alto lógico queda fijo y el ancho crece en pantallas anchas).
- **NDC:** coordenadas de pantalla de −1 a 1 (centro = 0). Las franjas del 12 % tapan |y| > 0,76.
