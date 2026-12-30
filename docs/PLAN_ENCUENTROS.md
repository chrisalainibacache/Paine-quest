# Paine — Plan de implementación: escenas de encuentro con los 3 vivos (Arturo, Hernán, la muchacha)

Dirección técnica y de cinemática (Opus), 15-12-2026. **Propuesta: no se editó el repo.** Rama leída: `desarrollo` (a4bb196).
Leído: `CLAUDE.md`, `docs/PLAN_ENCUENTROS_CINEMATICOS.md`, `docs/GUION_MEJORADO.md` (§E, decisiones de Chris, notas aplicadas),
`docs/PROPUESTA_SUSPENSO.md` (curva, E0, dev-7), `docs/PLAN_MOVIMIENTO_GRAFICA.md` §3b y §5 (S5, S7), y el código citado abajo.
Encuadres: calculados con las posiciones, objetivos y FOV reales de las cámaras de `tools/level_gen/*.py` (proyección de Godot,
FOV vertical, `stretch/aspect=expand`, 16:9 y 20:9 del Redmi 13C). Script: `/tmp/claude-0/s/182397790207/scratchpad/proj.py`
(y `proj2.py`, `proj3.py`). **No hay Godot ni renders en esta sesión: todo lo de encuadre y rig queda «a verificar con captura».**

---

## A. Diagnóstico: qué hay hoy y qué falta

### A1. Lo que ya existe y sirve

| Pieza | Dónde | Sirve para |
|---|---|---|
| Modelo civil vivo (piel, ojos, ropa lisa, maletín) | `levels/kit/fleeing_survivor.gd:244-319` (`_build_model`, `_dress`, `_attach_briefcase`) | El aspecto de los 3. Se extrae tal cual a un ayudante común. |
| Retarget de clips UAL a los vinish | `fleeing_survivor.gd:333-357` (`_library_for`) | Hoy solo copia `Sprint` (`:10`, `:340`). `ual_humanoid.glb` trae además **Idle, Walk, Jog_Fwd, Interact**, PickUp_Table, Hit_* (medido en el GLB). Basta generalizar la lista de clips. |
| «¿Se ve en pantalla?» | `fleeing_survivor.gd:151-156` (`_is_on_screen`) | Validar entrada/salida fuera de cámara en juego y en pruebas. |
| Puerta viva que se abre | `levels/kit/runner_door.gd:48-57` | Solo si alguna salida quedara a la vista (no se propone usarla en las 3 escenas). |
| Prueba de recorrido sin atravesar muros | `tests/levels_test.gd:182-226` (cápsula 0,3 m con `cast_motion`, entrada/salida fuera de cámara) | Se generaliza a los encuentros (más estricta: sin la excepción «lleva sonido de puerta», `:224-226`). |
| Zona que marca bandera | `levels/kit/flag_zone.gd:16-18`, `roomkit.py:469` | Disparador de E2. |
| Guardia de cinemática | `systems/cinematic_guard.gd:9-24` | Bloquea controles, Isabella inmune, enemigos en `PROCESS_MODE_DISABLED` y los restaura a su modo previo. **No** restaura `controls_locked` (lo hace quien llama, como `scene_loader.gd:175,204`). |
| Ocultar HUD durante una escena | `scene_loader.gd:176-202`, `corpse_loot.gd:68-71,151-152` | Patrón probado (guardar y restaurar `hud.visible`). |
| Barras de cine + texto dentro de la barra | `levels/kit/interact/corpse_closeup_fx.gd:7,116-156` y `corpse_loot.gd:208-216` | Ya hay barras (8,5 %) y un texto puesto **dentro** de la barra de abajo. Se reaprovecha la idea en un componente propio. |
| Hablantes con nombre y color | `ui/dialogue/dialogue.gd:311-335` (`SPEAKERS`, `speaker_of`) | Arturo, Hernán y Muchacha ya están (crema). Se reutiliza el `static` desde el subtítulo nuevo. |
| Gestos por hueso encima de la animación | `actors/enemies/infected_gait.gd:107-127,234-263` (ejes del modelo por hueso, `_base/_written`, `_restore`) y `actors/player/recoil_kick.gd:1-30` (mismo método **sobre Isabella**, con los mismos nombres de hueso) | Base exacta del «rig de gestos». Los rigs son humanoides de Godot por bone map: vinish y Cony con `mixamo_bone_map.tres`, Ignacia con `ual_bone_map.tres`. |
| Moribundos | `actors/enemies/dying_survivor.gd:141-165` (respira con `Chest`, cae la cabeza con `Neck`) | Se le suma el rig de gestos (E-etapa EN6). |
| API pública de Isabella usable desde fuera | `player.gd:212-216` (`play_action`), `:220-224` (`face_direction`), `model`, `anim`, `controls_locked`, `cinematic_immune`; `move_and_collide` (CharacterBody3D) | Mover a Isabella **sin tocar `player.gd`** (ver B4). |
| Paso con sonido según el piso | `actors/player/footsteps.gd:69` (`step()`), `:95` (`surface_below(Node3D)`) | Pasos de Isabella en el auto-caminar y pasos del personaje. |
| Sonidos de puerta | `systems/sfx.gd:21-22`; `assets/audio/sfx/door_*.ogg`, `door_close_*.ogg` | Abrir (`door`) y cerrar (`door_close`) posicionales, fuera de cámara. |

### A2. Lo que falta (y por qué hoy no se puede armar la escena)

1. **No hay sistema de encuentro.** Los 3 son corredores `k.runner` (`platform.py:184-188`, `service_corridor.py:68-70`) o ya no
   existen (la muchacha se volvió «Ferroviario» en `convoy_side.py:50-53`, **con el mismo modelo `woman`**: si E3 la pone en pantalla
   hablando, el jugador la habrá visto antes corriendo con otra identidad; hay que cambiar el modelo del ferroviario).
2. **El personaje no sabe caminar ni quedarse:** solo `Sprint` en bucle (`fleeing_survivor.gd:10,132`), avanza por posición sin
   colisión (`:191`), desaparece al final (`:208-212`), sin Idle, sin gestos, sin mirar a nadie.
3. **No hay subtítulo de escena:** `Dialogue.say` **pausa el árbol** (`dialogue.gd:110-118`, `_begin` `:283-291`). Con el árbol
   en pausa se congelan Isabella, Leo, el personaje, sus `AnimationPlayer`, los esqueletos y los tweens: no se puede «caminar y
   gesticular mientras hablan» sin poner nodo por nodo en `ALWAYS`. `Dialogue.shout` no pausa pero es un subtítulo de 2,2 s fijo
   (`:121,156`) sin barras ni control de ritmo. `dialogue.gd` ya tiene **418 líneas**: no admite crecer mucho (regla de ~300).
4. **Nadie se entera de que hay una escena en curso**: Leo puede soltar su pista vaga a los 40 s (`leo.gd:224-226`, mira
   `Dialogue.is_open()`), los `StoryBeat` con `play_now` esperan solo a `Dialogue.is_open()` (`story_beat.gd:54`), y el
   guardado de sesión de Android (`main.gd:101`) tomaría una foto a media escena. Hace falta que la escena cuente como «diálogo abierto».
5. **Mover a Isabella desde fuera**: con `controls_locked` el jugador anula la entrada (`player.gd:242-244`) pero su
   `_physics_process` sigue: reescribe `velocity` cada cuadro (`:270-273`) y elige Idle/Walk por `_speed` (`:291-302`). Por eso
   los pasos (`footsteps.gd:40`, leen `velocity`) **no sonarán** si se la mueve con `move_and_collide`: hay que llamar `step()` a mano.
   `play_action("Walk", t)` sí manda sobre el clip mientras dure (`:212-216`, `:292`). **Simular el stick (`Input.action_press`) no
   sirve:** el stick virtual sigue leyendo toques aunque el HUD esté oculto (`virtual_stick.gd:18,33-46`, `PROCESS_MODE_ALWAYS`) y
   pisaría lo inyectado.
6. **Interacción a medias:** si una interacción termina durante la escena, `player_interaction.gd:72-76` pone
   `controls_locked = false`. La escena no debe empezar con `interaction.busy`, y debe reafirmar el bloqueo cada cuadro.
7. **Cámara por zonas, «la más reciente gana»** (`room.gd:201-208`): si el auto-caminar mete a Isabella en otra zona, corta de
   cámara. Las marcas deben quedar dentro del mismo juego de zonas (lo verifica una prueba).
8. **Velocidad de caminar medida:** Walk de Isabella = **0,85 m/s** natural (PLAN_MOVIMIENTO §5 S7). `play_action` lo reproduce a
   1,0× (`player.gd:310`), así que el auto-caminar va a 0,85 m/s. Walk de los vinish **no está medido** (`tools/measure_stride.gd -- ual:<modelo> Walk`).
9. **Infectados condicionados en el andén:** `Feeding` y `Lying` existen solo con `found:pistol` (`platform.py:145-148`;
   `infected.gd:164-168` los borra si falta la bandera). E1 tiene que ocurrir antes de la pistola o no ocurrir.
10. **Prueba y regla de suites:** `run_tests.sh` corre **20** suites (CLAUDE.md dice 13: está desactualizado). `runners_test.gd`
    y `levels_test.gd:172-177` (Hernán sale por los baños) quedan obsoletos al quitar los corredores.

### A3. Las 3 salas, verificadas contra el código

| | E1 Arturo — `levels/station/platform.tscn` | E2 Hernán — `levels/station/oficina_jefe.tscn` | E3 Muchacha — `levels/tracks/switch_house.tscn` |
|---|---|---|---|
| Infectados vivos | Ninguno **sin** `found:pistol` (`platform.py:145-148`) | Ninguno (no hay `k.infected`) | Ninguno; sala segura con máquina de escribir (`switch_house.py:30`; `levels_test.gd:161-164`) |
| Puertas | Sala de espera (3,0; 5,45) `:166`; servicio oeste (-6,9; 0,5) `:168` con hoja viva `ServicePanel` `:202`; portón al andén sur (6,95; 2,6), trancado `:175-178` | Boletería (-2,0; 3,85), cabina (4,85; 0), máquinas (0; -3,85) `:63-68`; baño de Raúl (-5,0; 2,3) `:103-107` | Paso bajo nivel (-3,0; 0) `:12,29`; vía norte (3,0; 0,6) `:13,36` (salida de capítulo); cuarto de relés (0,6; 2,5) `:42-46` (Jorge) |
| Cámara al llegar | `West` (pos 2,2/3,1/4,2 → -4,4/0,5/1,4, FOV 58) `:132-139`; inicio (-5; 3) mirando al este `:192` | Desde boletería (spawn -2; 3): zonas `Desk` y `Entry` se solapan; por el orden de `pick_camera_for` (`room.gd:144-149,205`) gana **`Entry`**. Ambas se analizaron. `:95-98` | `West` (pos 2,6/2,5/2,1 → -2,4/0,4/-0,6, FOV 64) `:50`; spawn (-2,1; 0) `:52` |
| Puerta **fuera** de cámara | **Sala de espera**: DETRÁS de `West` | **Cabina**: fuera en `Desk` (x=2,26) y DETRÁS en `Entry` | **Vía norte**: fuera en `West` (x=1,65, y=-2,31) |
| Puerta **a la vista** | Servicio oeste (0,0; 0,27 en pantalla) | Boletería, máquinas y baño de Raúl | Paso bajo nivel (-0,12; 0,20) y relés |
| Otros sistemas en la sala | Intro del juego (`intro_lines` `:35`), pistas de Leo `:199-200` | `StoryPaz1` (requiere pistola, `beat:paz_1`) `:109`; Raúl (voice_door) | Jorge (voice_door), pista de Leo `:54`, salida de capítulo `:36` |

**Consecuencia directa:** las puertas que proponía `GUION_MEJORADO` §E para salir **se ven** en E1 (servicio oeste) y en E3 (paso
bajo nivel). Para cumplir «sale por una puerta que NO se ve», cada personaje entra **y sale** por la puerta fuera de cuadro:
Arturo por la sala de espera, Hernán por la cabina, la muchacha por la vía norte. (Decisiones F3 y F4.)

### A4. Evaluación crítica del plan de ChatGPT (`PLAN_ENCUENTROS_CINEMATICOS.md`)

**Sirve (se adopta):** franjas reutilizables con entrada/salida de ~0,25 s; diálogos normales sin franjas; texto que no tape rostros;
no duplicar `CinematicGuard`; reutilizar rig UAL y retargeter; gestos procedurales pequeños, sin `AnimationTree` ni root motion;
actor sin colisión; una sola ejecución por bandera; continuidad de cadáveres (`track_north`, `derailed_train`); gestos de
Fuentes/Rojas (§5) con su distinción cabo/sargento; la batería de pruebas de §6.

**Sobra o es riesgoso:**
1. **Pausa obligatoria del árbol (§1)** para una escena donde todos deben moverse. Obliga a poner en `ALWAYS` el actor, su
   `AnimationPlayer`, su `Skeleton3D`, el de Isabella, su `AnimationPlayer`, Leo, tweens… y a restaurarlos sin fugas aunque se
   salte. Contradice «Isabella camina sola y gesticula». La protección real (sin daño, enemigos congelados) ya la da
   `CinematicGuard`, y además se exige **cero infectados vivos** para empezar. **Se reemplaza** por: árbol sin pausa +
   `CinematicGuard` + `Dialogue.hold()` (ver B6). La pausa + `ALWAYS` solo se usa donde sí corresponde: los moribundos, que hablan con `Dialogue.say` (EN6).
2. `Dialogue.say_cinematic` **dentro de `dialogue.gd`**: ese archivo ya pasa de 400 líneas. Va en un componente aparte.
3. «ARRIVING: **entra corriendo**» contradice a Chris (camina lento).
4. **Hojas de puerta 3D animadas en salas prerenderizadas (§3):** trabajo y riesgo de re-render. Innecesario si la salida es fuera de cuadro.
5. **La muchacha «sale hacia underpass»:** esa puerta está en el centro del encuadre `West`.
6. Apertura con telaraña (§4) y la rama `chatgpt/desarrollo-apk`, CodeRabbit: fuera de este encargo y del flujo del equipo.
7. No prevé: el guardado de sesión de Android a media escena, la pista de Leo a los 40 s, la interacción que desbloquea
   (`player_interaction.gd:72-76`), el corte de cámara por zonas, los pasos mudos con `move_and_collide`, ni la jugada «pistola
   antes de cruzar la zona» en el andén.

---

## B. Diseño de la escena

### B1. Componentes (nombres, responsabilidades, tope de líneas)

| Archivo nuevo | Tipo | Hace | Líneas |
|---|---|---|---|
| `ui/cinematic/letterbox.gd` | `CanvasLayer` (capa 25: sobre el HUD=10, bajo `Dialogue`=30 y `Fade`=40) | Franjas, subtítulo dentro de la franja de abajo, captura de toques. `PROCESS_MODE_ALWAYS`. | ≤ 160 |
| `levels/kit/encounter/encounter_director.gd` | `Node3D` en `Interactables` | Máquina de estados, condiciones, banderas, guion de líneas y señales, salto, aborto y limpieza. | ≤ 300 |
| `levels/kit/encounter/encounter_actor.gd` | `Node3D` hijo del director | Arma el modelo, camina un recorrido, se detiene, gira, mira, gesticula, utilería, pasos, sale. | ≤ 250 |
| `levels/kit/encounter/isabella_puppet.gd` | `RefCounted` | Bloqueo, auto-caminar a una marca, girar, mirar y gestos de Isabella **desde fuera**; restaura todo. | ≤ 180 |
| `actors/shared/gesture_rig.gd` | `SkeletonModifier3D` | Capa aditiva por hueso: mirada (cabeza+cuello+pecho), respiración, cambio de peso, gestos con ataque/sostén/salida. | ≤ 280 |
| `actors/shared/gesture_catalog.gd` | `RefCounted` con `const` | Datos de los gestos (huesos, ángulos en ejes del modelo, tiempos). | ≤ 200 |
| `levels/kit/civilian_look.gd` | ayudante `static` | Sale de `fleeing_survivor.gd:244-357`: construir/vestir modelo, maletín, biblioteca con **lista** de clips. `fleeing_survivor.gd` baja de 357 a ~250. | ≤ 160 |

Cambios en archivos existentes (mínimos): `dialogue.gd` (+~10: `hold()`/`release()`), `roomkit.py` (`k.encounter(...)`),
los 3 `.py` de sala, `convoy_side.py` (modelo del ferroviario), `service_corridor.py` y `platform.py` (quitar corredores),
`track_north.py`/`derailed_train.py` (textos T67/T72 originales), `leo_body.gd` (opcional, +~10: `scene_look`). **`player.gd`,
`leo.gd`, `room.gd`, `scene_loader.gd`, `cinematic_guard.gd`: sin cambios.**

### B2. Máquina de estados (director)

```
WAITING ──(condiciones)──► ARMING ──► ARRIVING ──► SETTLING ──► TALKING ──► LEAVING ──► AFTER ──► DONE
   │                         │            └────────────── SKIP (toque largo, si F2=sí) ───────────────► CLEANUP ─► DONE
   └─(bloqueada: pistola en el andén / vieja bandera seen:*)──► DONE (sin escena)        ABORT (cualquier fallo) ─► CLEANUP
```

| Estado | Entra cuando | Hace | Sale cuando |
|---|---|---|---|
| **WAITING** | `_ready` sin `once_flag` | Sondea cada 0,25 s. Si `once_flag` o `skip_if_flag` existen: DONE. El actor ya está construido y oculto (la carga del GLB ocurre al cargar la sala, no en mitad de la escena). | Se cumple el disparador (B3) **y** las guardas. |
| **Guardas** | — | `Encounter.enabled` (las pruebas y capturas lo apagan, como `SceneLoader.intros_enabled`); `not SceneLoader.is_busy()`; `not Dialogue.is_open()`; `not player.interaction.busy`; Isabella viva; `not GameState.cooperative`; **0 infectados vivos en la sala** (grupo `enemies`, ancestro la sala, `is_alive()` y estado ≠ corpse/dead) y ningún `appear_flag` pendiente; `requires_flag`/`forbid_flag`. | Si falla una guarda «permanente» (`forbid_flag`), marca `once_flag` + `encounter_skipped:<id>` y DONE. Si falla una temporal, sigue esperando. |
| **ARMING** (0,25 s) | guardas OK | `CinematicGuard.begin`; guarda `controls_locked`, `hud.visible`; oculta HUD; `Dialogue.hold()`; `Letterbox.open(0,25)`; adjunta `GestureRig` a Isabella; `Sfx.play("door", puerta)` (fuera de cuadro). | Franjas arriba. |
| **ARRIVING** | — | Actor visible en `entry` (fuera de cámara), camina por `path` a `walk_speed` con Walk; pasos con `Sfx step_<piso>` a −14 dB. Isabella: gira la cabeza hacia la puerta (sonido) y, cuando el actor entra en pantalla (`_is_on_screen`), camina a su marca (B4). | Actor en `stop_mark` (±0,05 m) **y** Isabella en su marca o detenida. Tope 9 s (si no, ABORT seguro). |
| **SETTLING** (0,4–0,6 s) | — | Ambos giran el cuerpo para mirarse (máx. 180°/s), Idle, cambio de peso. | Ángulo < 10°. |
| **TALKING** | — | Recorre `lines[i]` con `seconds[i]`: subtítulo en la franja, gestos de `actor_cues[i]` e `isabella_cues[i]`, mirada de `look[i]`. Toque = adelantar (mínimo 0,6 s por línea; primer toque completa el texto). | Última línea cumplida. |
| **LEAVING** | — | **Marca `once_flag` aquí** (la conversación ya se vio). Gesto de salida, gira, camina (o trota) por `exit_path`; Isabella lo sigue con la mirada; franjas bajan cuando el actor sale de pantalla. Al llegar al último punto (fuera de cuadro): oculto, `Sfx door` + 0,8 s + `door_close`. | Puerta cerrada. |
| **CLEANUP** | siempre (también tras SKIP/ABORT) | Quita rig de Isabella, `Letterbox.close(0,25)`, restaura HUD, `CinematicGuard.end`, `controls_locked` al valor previo, `Dialogue.release()`, `actor.queue_free()`. Idempotente (doble llamada no rompe). | — |
| **AFTER** | — | Remate opcional: `Dialogue.shout(after_lines)` a los `after_delay` s (solo si sigue en la sala, como `fleeing_survivor.gd:225-239`) y `after_sfx` (tos de Raúl en E2). | DONE. |

Durante TALKING el director reafirma `player.controls_locked = true` cada cuadro (defensa contra A2-6) y aborta si
`SceneLoader.is_busy()` o la sala cambió.

### B3. Disparador y banderas (una sola vez)

| Escena | Disparador | Bloqueo permanente | `once_flag` | Además |
|---|---|---|---|---|
| E1 Arturo | **Al terminar la intro de la sala** (`intro:<ruta>` presente, `Dialogue` cerrado) + 1,2 s; o la zona `zone:arturo_platform` (lo que ocurra primero) | `forbid_flag="found:pistol"` (con pistola el andén tiene infectados) y `skip_if_flag="seen:arturo_runs"` (partidas viejas que ya vieron al corredor) | `met:arturo` | El disparo «tras la intro» hace que en una partida nueva ocurra siempre: Isabella aparece en el andén, lee la intro y Arturo sale. No depende de cruzar la zona (hoy se puede ir al pasillo por el oeste sin cruzarla). |
| E2 Hernán | Zona nueva `zone:hernan_office` frente al escritorio (centro -2,2; 1; 2,4, tamaño 2,4×2×2,2), dentro de `Desk`∩`Entry` | — | `met:hernan` | `requires_flag="found:pistol"` (el «¡No dispare!» necesita a Isabella armada). Si `StoryPaz1` suena al entrar, la escena espera a que termine (guarda `Dialogue.is_open`). `skip_if_flag="seen:hernan_runs"`. |
| E3 Muchacha | Al llegar a la sala (`visited:switch_house` + `SceneLoader` libre) + 1,0 s | — | `met:muchacha` | `skip_if_flag="seen:muchacha_runs"` solo si se decide (el corredor del convoy ya es ferroviario). |

`met:*` **no** es bandera de progreso (`game_state.gd:96-101`), así que no reinicia los contadores de Leo; para que Leo no
hable a media escena basta `Dialogue.hold()` (B6).

**Guardado y carga:**
- Máquina de escribir: no se puede usar durante la escena (controles bloqueados). Guardar después: la bandera viaja con
  `GameState.flags`; al cargar, el director ve `once_flag` en `_ready` y no construye el actor (igual que `fleeing_survivor.gd:87-90`).
- Guardado de sesión de Android: `main.gd:101` no toma foto si `Dialogue.is_open()`; con `hold()` la escena cuenta como abierta,
  así que **no hay foto a media escena** (se borra la anterior, como al leer una nota). Si Android solo pausa el proceso, al
  volver la escena sigue donde estaba.
- Si el proceso muere: antes de LEAVING la escena se repite completa la próxima vez (aceptable); después de LEAVING no se repite.
- Si existía una partida con el corredor ya visto (`seen:*_runs`), el encuentro se da por hecho (no se duplica el personaje).

### B4. Isabella: auto-caminar sin tocar `player.gd` (`isabella_puppet.gd`)

- **Bloqueo:** `CinematicGuard.begin` (controles, inmunidad, enemigos). Con eso `player._physics_process` deja la entrada en cero,
  frena `_speed` a 0 en ~0,1 s y queda en Idle.
- **Caminar a la marca:** en `_physics_process` del títere (después del jugador: `process_physics_priority = 10`):
  `player.move_and_collide(dir * 0.85 * delta)` sobre el plano (respeta muros y muebles); `player.face_direction(dir, 8.0 * delta)`
  (giro suave); `player.play_action("Walk", tiempo_restante + 0,1)` **una vez** al arrancar (manda sobre el Idle: `player.gd:292`).
  A 0,85 m/s el clip a 1,0× no patina (medición S7). Pasos: busca el hijo `Footsteps` y llama `step()` cada 0,55 s (a verificar
  contra el ciclo real del clip; alternativa: detectar el pie como `footsteps.gd:56-64`).
- **Llegada:** a < 0,08 m de la marca, o si `move_and_collide` choca 0,3 s seguidos (se queda donde está; la distancia de
  conversación tolera 1,4–2,6 m). Corta la acción con `player.play_action("Idle", 0.05)`.
- **Recorridos cortos:** ≤ 2 m en las 3 escenas (E1 0–1,5 m; E2 ~1,1 m; E3 ~1,8 m). Nunca se teletransporta en cuadro.
- **Girar hacia el otro:** `face_direction` limitado a 180°/s.
- **Mirar y gestos:** un `GestureRig` hijo del `Skeleton3D` de `player.model` (como `recoil_kick.gd`), añadido en ARMING y
  `queue_free()` en CLEANUP. Convive con `recoil_kick` (que no actúa con `controls_locked`, `recoil_kick.gd:63`).
- **Arma:** al bloquear, `player_combat` suelta el apuntado (`player_combat.gd:125,135`) y el arma se oculta (`:121`). No se
  propone «Isabella apunta a Hernán»: el arma solo se ve apuntando y eso exige tocar combate.
- **Ignacia** (modelo alternativo, `player.gd:81-90`): mismos nombres humanoides por `ual_bone_map`; el rig salta los huesos que
  falten. *A verificar con captura.*

### B5. Franjas, subtítulo, HUD y toques (`letterbox.gd`)

- **Altura:** 12 % del alto visible cada una (86 px a 720 de alto lógico), entrada 0,25 s `TRANS_SINE/EASE_OUT`, salida 0,25 s.
  Más altas que las de `corpse_closeup_fx` (8,5 %) para que el subtítulo quepa dentro.
- **Rostros:** las cabezas de las 6 marcas quedan entre y = +0,07 y +0,23 del centro (NDC) en su cámara; las franjas cubren
  |y| > 0,76. Los pies quedan visibles salvo Hernán en `Entry` (y = −0,77: le cortan los zapatos, no la cara). *A verificar con captura.*
- **Subtítulo dentro de la franja de abajo:** nombre (20 px, color de `Dialogue.SPEAKERS`) sobre el texto (26 px, color de texto
  de `Dialogue.TEXT_COLOR`, contorno 6). Con ≤ 70 caracteres cabe en 1 línea a 1280 de ancho lógico. Nunca tapa caras.
- **Notch / zona segura:** en horizontal la gota del Redmi 13C queda a la izquierda o derecha, no arriba/abajo: las franjas no se
  afectan. Los márgenes laterales del texto = `max(48 px, borde inseguro + 24 px)` con `DisplayServer.get_display_safe_area()`
  escalado al viewport. *A verificar en el teléfono en ambas orientaciones.*
- **HUD:** se oculta entero (stick, botones, AYUDA). El stick virtual sigue recibiendo toques oculto (`virtual_stick.gd:33`), pero
  con `controls_locked` no mueve a Isabella. El letterbox pone un `Control` de pantalla completa `MOUSE_FILTER_STOP` que convierte
  toques en «adelantar línea» y evita que el toque llegue a otra UI.
- **Mochila / anuncios:** `hud.gd:83` y `ads.gd:115` ya respetan `controls_locked`.

### B6. Pausa y qué sigue procesando

- **El árbol NO se pausa.** Procesan: actor, Isabella (anima Idle/Walk + rig), Leo, franjas, sonidos, luces que parpadean.
- **Congelado:** todo nodo del grupo `enemies` (`CinematicGuard`, modo previo guardado en meta). En las 3 salas no hay ninguno vivo
  (guarda de B2): es doble seguridad. Nunca se pone un infectado en `ALWAYS`.
- **«Diálogo abierto» sin pausa:** `dialogue.gd` gana `static func hold()` / `release()` y un contador `_holds`; `is_open()` devuelve
  `_depth > 0 or _holds > 0`. `_begin/_end`, `_paused_before` y el watchdog (`:380-392`, mira solo `_depth`) **no cambian**.
  Efecto: Leo no da su pista vaga, los `StoryBeat` esperan, Android no toma foto de sesión, `fleeing_survivor._after` no habla encima.
- Si por error se abriera un `Dialogue.say` durante la escena, se ve encima (capa 30) y pausa: el director lo detecta
  (`_depth`) y se queda esperando sin avanzar el guion. Prueba específica.

### B7. Cámara

**Fija, la de la sala, sin cortes.** Las marcas se eligieron para que el par quede en «plano de dos» con la línea entre ambos
casi perpendicular al eje de la cámara (los dos en tres cuartos, a la misma distancia de cámara), cabezas en el tercio central:

| Escena | Cámara | Isabella (marca → mira a) | Personaje (marca) | Distancia | En pantalla (x, y de la cabeza) |
|---|---|---|---|---|---|
| E1 | `West` | (-2,97; 3,27) | (-2,23; 1,53) | 1,89 m | Isabella (−0,18; 0,11), Arturo (0,11; 0,15) |
| E2 | `Entry` (y `Desk`) | (-2,90; 2,40) | (-1,10; 2,05) | 1,83 m | Entry: (−0,16; 0,09) y (0,11; −0,09); Desk: (−0,32; 0,14) y (0,00; 0,08) |
| E3 | `West` | (-0,60; -0,90) | (-1,45; 0,70) | 1,81 m | (0,19; 0,23) y (−0,12; 0,23) |

Sin plano auxiliar en v1. Si la captura muestra caras ilegibles por tamaño (la cámara del andén está a ~5 m), la etapa EN7
puede proponer **un solo** plano auxiliar fijo por escena (Camera3D en `Interactables`, `make_current` durante TALKING y vuelta a
la de la sala), con su propia prueba de «no ve el vacío». *Decisión F5.*

### B8. Salida: personaje y puerta

El personaje desanda su recorrido hasta un punto fuera de cuadro a ≥ 1 m de la puerta, se oculta y suenan `door` (abre) y, 0,8 s
después, `door_close` (cierra), **posicionales en la puerta**. No se anima ninguna hoja. Prueba: el último punto y la puerta
quedan fuera de las cámaras que cubren las dos marcas (sin la excepción de `levels_test.gd:224-226`).

---

## C. Gestos y actuación

### C1. Técnica

- **Capa base:** clip retargeteado (Idle del actor; Idle/Walk de Isabella). Idle UAL ya respira; el rig agrega lo humano.
- **Capa de gestos:** `GestureRig` (`SkeletonModifier3D`), copia el método probado de `infected_gait.gd`: por hueso guarda los ejes
  del modelo (X lateral, Y arriba, Z frente) vistos desde el padre en reposo (`_cache_bones`), suma un giro `offset * base` y
  detecta cuando la animación reescribió el hueso (`_base/_written`), con `_restore` al apagarse. Así un mismo gesto sirve en
  vinish (Mixamo), Cony (Mixamo) e Ignacia (UAL).
- **Huesos:** Hips, Spine, Chest, Neck, Head, Left/RightShoulder, Left/RightUpperArm, Left/RightLowerArm, Left/RightHand (12–14).
  Sin dedos ni mandíbula en v1 (el bone map Mixamo no trae `Jaw`; los dedos suman 30 huesos y casi no se ven a 4–5 m).
- **Mirada:** objetivo en el mundo; yaw/pitch repartidos 20 % pecho, 30 % cuello, 50 % cabeza; tope ±70° yaw, ±25° pitch;
  seguimiento crítico amortiguado (~6/s). Cuando el giro pedido supera 70°, el director gira el cuerpo.
- **Vida en reposo:** respiración (Chest ±0,02 rad, 0,25 Hz), cambio de peso cada 3–5 s (Hips ladeo ±0,03 rad + desplazamiento
  lateral 0,02 m del modelo, como `_sway`), micro-mirada (±4° cada 1,5–3 s). Desfase por semilla.
- **Gesto =** pose objetivo por hueso (pitch/yaw/roll en ejes del modelo) + ataque/sostén/salida + oscilación opcional (negar,
  asentir, contar). Varios gestos se suman con pesos; máximo 2 a la vez por brazo.
- **Clips UAL útiles:** `Interact` (mano al frente) para «mostrar la foto»; `Jog_Fwd` para la salida de Hernán; `PickUp_Table` no.
  `Interact` sobre vinish: *a verificar con captura* (si tuerce el brazo, se descarta y se usa el gesto procedural, como Z4).
- **Utilería:** maletín (existe), **foto** (QuadMesh 0,09×0,13 blanco con borde, `BoneAttachment3D` en RightHand),
  **mochila** (BoxMesh 0,32×0,4×0,16 en Chest, color de lona). Sin texturas nuevas.
- **Costo Android:** ~14 huesos × (2–3 `Quaternion` por valor) por personaje y cuadro, sin asignaciones; 2 rigs activos (Isabella
  + actor) frente a 6–10 `infected_gait` en una sala de combate. Despreciable. El costo real es el modelo vinish (ya usado por los
  corredores) y cargar `ual_humanoid.glb` para el retarget: se hace en `_ready` con caché estática; si la medición en el Redmi
  da un tirón > 100 ms al entrar a la sala, hornear la biblioteca a `.res` con una herramienta (como `bake_infected_animations.gd`).

### C2. Catálogo de gestos reutilizables (`gesture_catalog.gd`)

| Gesto | Huesos (ángulos aprox., ejes del modelo) | Tiempos (ataque/sostén/salida) | Quién lo usa |
|---|---|---|---|
| `look_at(target)` | Chest/Neck/Head reparto 20/30/50 % | seguimiento continuo | todos |
| `look_down` | Neck +0,25, Head +0,3 pitch | 0,4 / — / 0,5 | Isabella E1/E3, Muchacha |
| `look_back` | Chest yaw 0,5, Neck 0,4, Head 0,6 hacia un lado | 0,35 / 0,8 / 0,5 | Muchacha (hacia Buin), Hernán |
| `nod` | Head pitch ±0,18 × 1–2 veces, 2,5 Hz | 0,5 total | Arturo, Isabella |
| `head_shake` | Head yaw ±0,22, 3 Hz × 2 | 0,7 total | Arturo, Hernán |
| `raise_hand_open` | UpperArm R −1,6 (adelante-arriba), LowerArm −0,5, Hand palma al frente | 0,3 / 0,6 / 0,6 | Arturo («¿Hija?»), Muchacha |
| `height_mark` | UpperArm R −0,9 lateral, LowerArm −1,2, Hand palma abajo | 0,4 / 1,0 / 0,5 | Arturo («así de alta») |
| `point(dir)` | UpperArm hacia dir (yaw/pitch), LowerArm 0, Hand recta | 0,35 / 0,8 / 0,5 | Arturo (norte con maletín), Rojas (portaequipaje), Muchacha |
| `hand_chest` | UpperArm −0,5, LowerArm −2,0, Hand al esternón | 0,4 / 0,8 / 0,5 | Hernán (palmada al bolsillo), Fuentes |
| `hand_face` | UpperArm −1,2, LowerArm −2,2, Head pitch +0,15 | 0,5 / 0,8 / 0,6 | Hernán, Lucho |
| `hands_up` | ambos UpperArm −2,4, LowerArm −1,3 | 0,25 / 1,0 / 0,6 | Hernán («¡No dispare!») |
| `hands_front` | ambos UpperArm −0,9, LowerArm −0,6 | 0,25 / 0,8 / 0,5 | Muchacha (retrocede) |
| `shrink` (encogerse) | Shoulders +0,2 arriba, Chest pitch +0,15, UpperArm aducción 0,3 | 0,3 / 0,8 / 0,6 | Muchacha, Isabella |
| `self_hold` | brazo izq. cruzado: UpperArm L −0,6 + yaw 0,7, LowerArm L −1,6 | 0,5 / sostén / 0,6 | Isabella (se abraza el brazo) |
| `count(n)` | UpperArm R −1,0, LowerArm −1,3; pequeño golpe de muñeca/antebrazo n veces | 0,3 + 0,35·n + 0,4 | Muchacha («Los cuentan») |
| `show_object` | UpperArm R −1,3 adelante, LowerArm −0,3 (o clip `Interact`) | 0,4 / 1,2 / 0,5 | Hernán (foto) |
| `fist` | LowerArm −0,4 + Hand cerrar (sin dedos: giro de muñeca y tensión de hombro) | 0,2 / 0,8 / 0,4 | Hernán |
| `adjust_tie` | ambos UpperArm −0,7, LowerArm −2,1, Hand al cuello; Head pitch −0,1 | 0,4 / 0,6 / 0,5 | Arturo |
| `adjust_strap` | UpperArm R −0,4, LowerArm −2,3 al hombro; Chest roll 0,08 | 0,35 / 0,5 / 0,4 | Muchacha |
| `step_back` | desplazamiento del nodo −0,25 m en 0,35 s + Chest pitch −0,15 | 0,35 / — / 0,5 | Muchacha, Isabella |
| `weight_shift` | Hips roll ±0,03 + sway 0,02 m | continuo | todos los de pie |
| `breath(deep)` | Chest ±0,02–0,04 rad | continuo | todos |

Moribundos (EN6), con el mismo rig y gestos: **Fuentes** (`sit`): `look_at(Isabella)` + `hand_chest` en «Llegó…»
y `point` a la escopeta; **Rojas** (sentado en asiento): `look_at` + `point` arriba al portaequipaje (Mauser) en «Mi Mauser está
arriba»; **Lucho** (tendido): solo cabeza (`look_at` limitado a ±40°) + `hand_face` corto. Sus diálogos sí pausan
(`dying_survivor.gd:94`): durante `say`, el `Skeleton3D` del infectado pasa a `PROCESS_MODE_ALWAYS` (el rig es su hijo) y vuelve
a su modo al terminar; **nunca** el nodo `Infected`. La respiración y la caída de cabeza actuales no se tocan. *A verificar que
`Skeleton3D` procese modificadores en pausa con su propio modo (Godot 4.7).*

---

## D. Guion de dirección (textos de `GUION_MEJORADO.md` §E, tal cual)

Convenciones: t = segundos desde ARMING. «I» = Isabella, «P» = personaje. Las duraciones de línea son las de §E. Velocidad del
personaje entrando = Walk natural medido del modelo (objetivo 1,0–1,1 m/s; **a medir** con `measure_stride.gd -- ual:<modelo> Walk`).

### E1 — Arturo, andén norte (`platform`, cámara `West`)

**Entrada (t 0 → 4,8 s).** Intro termina; 1,2 s de silencio. Franjas bajan (0,25). Suena `door` en la sala de espera (3,0; 1; 5,3),
detrás de cámara. I gira la cabeza hacia el sonido (derecha-abajo del cuadro), `self_hold`. P aparece en (2,0; 4,0) (fuera de
cuadro, abajo), camina 1,05 m/s: (2,0; 4,0) → (0,3; 2,6) → (−2,23; 1,53), 4,95 m ≈ 4,7 s; entra al cuadro por abajo a la derecha
hacia los 1,6 s; maletín en la derecha, mirada al suelo. Cuando entra al cuadro, I camina a (−2,97; 3,27) (≤ 1,5 m) y gira hacia él.
P se detiene a 1,9 m. `door_close` a los 0,8 s del `door`.

| t | Línea (s) | P: gesto · mirada | I: gesto · mirada |
|---|---|---|---|
| 4,8 | **Arturo: ¿Hija?** (0,8) | `step_forward` 0,2 m + `raise_hand_open` (izq., el maletín sigue en la der.) · a la cara de I | quieta, `look_at(P)`, leve `step_back` del torso (Chest −0,1) |
| 5,6 | **Arturo: No… Perdone. Con esta luz, se parecen.** (1,6) | baja la mano lento + `head_shake` · `look_down` al final | suelta `self_hold` |
| 7,2 | **Arturo: Estudia en Buin. Ningún tren la trajo de vuelta.** (1,8) | `height_mark` (mano a la altura del hombro) · a I | `look_at(P)` |
| 9,0 | **Arturo: Voy a pie. Usted también busca a alguien, ¿no?** (1,8) | `point` con el maletín hacia la boca del túnel por donde sigue la vía a Buin (cuál de los dos túneles es el norte: a confirmar con `track_north`) y vuelve a mirarla | sigue el maletín con la mirada y vuelve a él |
| 10,8 | **Isabella: «…A mi hermana.»** (0,9) | `nod` una vez + `adjust_tie` | `look_down` |

**Diálogo: 6,9 s.** **Salida (t 11,7 → 15,0).** P termina la corbata, gira (0,5 s), camina 1,05 m/s de vuelta por
(0,3; 2,6) → (2,0; 4,0); sale de cuadro ~1,7 s después; las franjas suben al salir; al llegar (fuera de cuadro) suenan `door` y `door_close`.
I lo sigue con la mirada hasta que sale. Remate opcional (`shout`, a los 3 s): «Leo: Camina como los que no vuelven.»
**Total: ~15 s (entrada 4,8 + diálogo 6,9 + salida 3,3).** *Puerta: sala de espera (F3).*

### E2 — Hernán, oficina del jefe (`oficina_jefe`, cámaras `Entry`/`Desk`)

**Entrada (t 0 → 4,4).** Isabella entra con la pistola y pisa `zone:hernan_office`. Franjas. Suena `door` en la puerta de la cabina
(4,85; 1; 0), fuera de cuadro a la derecha. I gira la cabeza al sonido y camina a (−2,9; 2,4) (1,1 m, retrocediendo hacia la pared
de Raúl). P aparece en (3,3; 1,0), camina 1,0 m/s mirando la foto (mano der. al pecho, `look_down`): (3,3; 1,0) → (1,4; 2,0) →
(−1,1; 2,05), 4,65 m ≈ 4,4 s. Entra al cuadro por la derecha ~1,2 s después. Al levantar la vista (a ~2,5 m) se frena en seco.

| t | Línea (s) | P | I |
|---|---|---|---|
| 4,4 | **Hernán: ¡No dispare! Estoy vivo.** (1,1) | `hands_up` (foto en la mano der.) · a I | `shrink` leve, `look_at(P)` |
| 5,5 | **Hernán: Busco a mi señora. Abrigo rojo. Venía en el 6:30.** (1,9) | baja las manos; `show_object` (foto hacia I, clip `Interact` si sirve) | mira la foto (look a la mano de P) y luego a su cara |
| 7,4 | **Hernán: En Buin juntan a la gente en el andén. Ella no estaba.** (2,0) | `head_shake` + `fist` (mano izq.) · `look_down` al final | `look_at(P)` |
| 9,4 | **Hernán: Así que está en la vía.** (1,0) | guarda la foto: `hand_chest` ×2 (palmada) · a I | — |
| 10,4 | **Hernán: Viva.** (0,6) | ya gira el cuerpo hacia la cabina (`look_back` hacia I a mitad del giro) | da medio paso hacia él (0,15 m) |

**Diálogo: 6,6 s.** **Salida (t 11,0 → 13,4).** P sale **al trote** (`Jog_Fwd` a su velocidad natural, ~2,4 m/s, *a medir*) por
(1,4; 2,0) → (3,3; 1,0) → (4,3; 0,2); franjas suben al salir de cuadro; `door` + 0,5 s + `door_close` a +2 dB («se cierra fuerte»).
**+1,2 s:** tos de Raúl (`Sfx hurt`, pitch 1,55, −9 dB, como `dying_survivor.gd:129`) en la puerta del baño (−5,0; 1,2; 2,3), que sí
está en cuadro; I gira la cabeza hacia esa puerta. **Total: ~14,6 s.**

### E3 — La muchacha, casa de cambios (`switch_house`, cámara `West`)

**Entrada (t 0 → 4,0).** Isabella llega del paso bajo nivel. 1,0 s. Franjas. I camina sola a (−0,6; −0,9) (1,8 m, ~2,1 s) mirando el
bastidor. A t 1,6 suena `door_metal` en la puerta de la vía (3,0; 1; 0,6), detrás de la cámara: I se detiene, gira la cabeza.
P aparece en (2,75; 0,6) con mochila, camina 0,95 m/s, con `look_back` a los 0,8 s (hacia la puerta: alguien la sigue): (2,75; 0,6) →
(1,4; 0,9) → (−1,45; 0,7), 4,2 m ≈ 4,4 s; entra al cuadro por abajo a la derecha. Ve a I a ~2,5 m.

| t | Línea (s) | P | I |
|---|---|---|---|
| 6,0 | **Muchacha: ¡Ay! ¿Estái mordida? ¿Estái viva?** (1,3) | `step_back` 0,25 m + `hands_front` · a I | `look_at(P)`, quieta |
| 7,3 | **Muchacha: Vengo de Buin. No bajes allá. Los cuentan.** (1,7) | `count(3)` con el índice · mirada alterna I / suelo | `look_at(P)` |
| 9,0 | **Muchacha: ¿Viste a un caballero de terno gris? Con maletín.** (1,7*) | dibuja el maletín: `hands_front` + abrir manos | `look_down` a mitad de la línea |
| 10,7 | **Isabella: «…»** (0,6*) | espera, `look_at(I)` | `look_at(Leo)` (posición real de Leo); Leo baja la cabeza (opcional, EN5) |
| 11,3 | **Muchacha: Es mi papá. Me debe estar esperando en Paine.** (1,6) | sonríe nerviosa (Head roll 0,08) + `adjust_strap` | vuelve a mirarla, `self_hold` |

\* Ajuste para cumplir 6–7 s: la línea 3 baja de 1,9 a 1,7 s y la 4 de 0,8 a 0,6 s. **Diálogo: 6,9 s.**
**Salida (t 12,9 → 16,8).** P se despide con la mirada, gira, camina por donde llegó: (1,4; 0,9) → (2,75; 0,6) → (3,0 fuera);
`door_metal` + 0,8 s + `door_close`. Franjas suben al salir de cuadro. Silencio largo (2 s, sin música si `AudioDirector` lo
permite). Remate opcional (`shout` a los 3 s): «Leo: No le dijiste.» / «Isabella: No.» **Total: ~17 s.**
*Puerta: vía norte, ella sigue a Paine por la vía (F4).*

---

## E. Plan por etapas (Sonnet implementa en serie; Haiku verifica entre etapas)

Regla común: cada etapa corre `GODOT=<ruta> ./tools/run_tests.sh` (las 20 suites + la nueva `encounters`) con EXIT 0 y sin
«SCRIPT ERROR»; salas solo por `tools/level_gen/*.py` + regenerar; nada en `.godot/`; anota mediciones y desvíos al final de
este plan (§5 del documento que Opus adopte) y la decisión de diseño en `docs/GDD.md`.

| Etapa | Qué | Archivos | Pruebas automáticas (nueva suite `tests/encounters_test.gd`, agregada a `run_tests.sh`) | Haiku verifica |
|---|---|---|---|---|
| **EN0 — Franjas + «diálogo abierto» sin pausa** | `letterbox.gd`; `Dialogue.hold/release` | `ui/cinematic/letterbox.gd` (nuevo), `ui/dialogue/dialogue.gd` (+~10) | Franjas 0 → 12 % en ≤ 0,3 s y vuelven a 0; `close()` doble no rompe; `close()` tras `queue_free` del dueño; con `hold()` `is_open()` es verdadero y `get_tree().paused` **no cambia**; `release()` de más no baja de 0; con `hold()` Leo no pide pista vaga (forzar `_no_progress_time`); `main._notification(PAUSED)` no guarda sesión con `hold()`. | Lee el diff: `_begin/_end/_paused_before/_watch_invisible` intactos. Captura xvfb de las franjas con un texto de 70 caracteres en 1280×720 y 1600×720. |
| **EN1 — Rig de gestos + títere de Isabella** | `gesture_rig.gd`, `gesture_catalog.gd`, `isabella_puppet.gd` | `actors/shared/*` (nuevo), `levels/kit/encounter/isabella_puppet.gd` (nuevo) | En una sala de prueba: `walk_to` deja a Isabella a ≤ 0,1 m en ≤ 3 s; con un muro en medio se detiene sin atravesarlo; `controls_locked` verdadero durante y **igual al previo** al terminar; la cámara activa no cambia; un infectado vecino no procesa (modo DISABLED) y `take_damage` no baja salud; el rig se borra y los huesos vuelven a la pose del clip (comparar `get_bone_pose_rotation` con y sin rig tras 2 cuadros); `git diff --stat` no toca `player.gd`. | Capturas xvfb de Isabella (Cony **e Ignacia**) con `look_at` a 60°, `nod`, `self_hold`, `look_down`, `step_back`: sin brazos torcidos ni cuello roto. |
| **EN2 — Actor + director + escena de una persona de prueba** | `civilian_look.gd` (extraído), `encounter_actor.gd`, `encounter_director.gd`, `k.encounter(...)`; medir Walk/Jog_Fwd de `office_worker`, `brute`, `woman` | `levels/kit/*`, `fleeing_survivor.gd` (usa el ayudante, sin cambio de conducta), `tools/level_gen/roomkit.py`, `tools/level_gen/puzzle_lab.py` (escena de prueba) | Escena completa con `Engine.time_scale = 4`: pasa por los 7 estados en orden; `once_flag` se marca en LEAVING y no antes; al recargar la sala no hay actor; **saltar** en ARRIVING, TALKING y LEAVING deja el mismo estado final (franjas 0, HUD como antes, controles como antes, guard terminado, `Dialogue.is_open()` falso, actor fuera); ABORT forzado (borrar al jugador del grupo) limpia igual; no empieza con un infectado vivo en la sala y empieza al matarlo; no empieza con `interaction.busy`; con `forbid_flag` presente marca `encounter_skipped:*` sin escena. `runners_test`/`systems_test` de corredores siguen verdes. | Lee: ningún archivo > 300 líneas; `fleeing_survivor.gd` < 300. Video/capturas de la escena de prueba cada 0,5 s. |
| **EN3 — E1 Arturo** | Quita `add_runner` de Arturo; agrega `k.encounter` (o `add_encounter` en `platform.py`, que no usa `Kit`) con E1 de §D; T67 vuelve al texto original («Iba a Buin, a buscar a su hija.») | `tools/level_gen/platform.py`, `track_north.py`; `tests/runners_test.gd` → reemplazado por el caso E1 en `encounters_test.gd`; `tests/levels_test.gd` (`_check_encounters`) | `_check_encounters` en **todas** las salas: cada tramo de `path` y `exit_path` libre (cápsula 0,3, `cast_motion` ≥ 0,999); marcas fuera de sólidos; distancia entre marcas 1,6–2,2 m; entrada y salida **fuera** de toda cámara cuya zona contenga la marca de Isabella (sin excepción por sonido); cabeza y pies de ambas marcas **dentro** de esas cámaras; la marca de Isabella está en las mismas zonas que el disparador; la sala no tiene infectados vivos sin `forbid_flag`. Caso E1: partida nueva → tras la intro empieza solo; con `found:pistol` no ocurre; con `seen:arturo_runs` no ocurre. | Capturas xvfb de E1 en t = 2, 5, 8, 11, 13 s; texto en la franja; comprueba que la puerta de servicio no se anima. |
| **EN4 — E2 Hernán** | Quita el corredor de `service_corridor.py:67-70` y su zona; agrega E2 + zona `zone:hernan_office`; foto en la mano; tos de Raúl; T72 → «El hombre de la oficina de Raúl.» | `oficina_jefe.py`, `service_corridor.py`, `derailed_train.py`, `tests/levels_test.gd` (quitar `:172-177`) | `_check_encounters` en `oficina_jefe` para `Entry` **y** `Desk`; caso E2: sin pistola no ocurre; con `StoryPaz1` pendiente, primero Paz y luego Hernán (no se solapan); `audit_progression.py` sin problemas. | Capturas en ambas cámaras (llegar desde boletería y desde máquinas). |
| **EN5 — E3 Muchacha + ferroviario** | E3; mochila; ferroviario de `convoy_side` con modelo `prisoner` y overol naranjo (`cloth={"Orange": ...}`) para no repetir la cara de la muchacha; opcional `leo_body.gd` `scene_look` (Leo baja la cabeza) | `switch_house.py`, `convoy_side.py`, `actors/companion/leo_body.gd` (opcional) | `_check_encounters` en `switch_house`; caso E3 completo; `chapter2_test` intacto (la salida de capítulo sigue usable después de la escena); `levels_test` «sala segura sin infectados vivos» sigue verde. | Capturas; confirma visualmente que la muchacha no se ve descalza/rota en plano medio (S5 avisó de la ropa rota del modelo `woman`). Si se ve, anotar para S3. |
| **EN6 — Gestos de moribundos** | Fuentes, Rojas, Lucho con `GestureRig` durante `say` (Skeleton3D en `ALWAYS` acotado) | `actors/enemies/dying_survivor.gd` (+~40, queda < 300) | `enemies_test`: durante `say` el árbol está pausado, el `Infected` no procesa, el esqueleto sí; al cerrar (y al saltar) el `process_mode` del esqueleto vuelve exacto al previo; `turn()` sigue igual. | Capturas del gesto de cada uno; Fuentes ≠ Rojas (cabo/escopeta, sargento/Mauser). |
| **EN7 — Auditoría y APK** | Capturas finales, `tools/export_probe.gd` (textos en la APK), medición de cuadros en el Redmi; decidir plano auxiliar solo si la captura lo justifica | — | `run_tests.sh` completo; `audit_cameras`, `audit_progression.py`. | Prueba manual de Chris en el teléfono: guion de QA de 6 pasos (abajo). |

**Orden recomendado:** EN0 → EN1 → EN2 (escena de una persona en `puzzle_lab`) → EN3 → EN4 → EN5 → EN6 → EN7. EN6 es
independiente de EN3–EN5 y puede ir después si hay apuro. Encaja en el orden maestro de CLAUDE.md como parte de **S5** (gente viva).

**QA de Chris en el teléfono (EN7):** 1) Partida nueva: tras la intro, Arturo sale, conversa y se va; no se ve ninguna puerta
moverse. 2) Tocar la pantalla durante la escena: adelanta líneas, Isabella no se mueve. 3) Salir a WhatsApp a mitad de E2 y
volver: la escena sigue. 4) Guardar en la casa de cambios después de E3, cargar: la muchacha no vuelve. 5) Girar el teléfono
(notch al otro lado): el texto no queda bajo el notch. 6) Ningún tirón al entrar a las 3 salas.

### Riesgos y mitigación

| Riesgo | Prob. | Mitigación |
|---|---|---|
| Los rostros se ven pequeños/rígidos a 4–5 m (modelos vinish con cara de zombi apagada, S5) | Alta | Cabeza y manos hacen el trabajo; captura en EN3; plano auxiliar solo si se demuestra (F5). |
| `Interact` o gestos tuercen brazos en vinish/Ignacia | Media | Ejes del modelo por hueso (método de `infected_gait`); topes por gesto; descarte si falla (regla Z4); capturas de EN1/EN2. |
| Auto-caminar choca con utilería al azar de `detail.dress` | Media | Recorridos ≤ 2 m; `move_and_collide`; detenerse si choca; `_check_encounters` valida la marca. |
| Corte de cámara por zona durante la escena | Baja | Marcas dentro de las mismas zonas (prueba); el director registra la cámara al empezar y la prueba exige que no cambie. |
| Controles que quedan bloqueados (aborto a medias) | Media | CLEANUP idempotente en todos los caminos (`_exit_tree` también lo llama); pruebas de salto y aborto por estado; `_recover_if_stuck` de `player_interaction` no ayuda aquí: por eso la prueba. |
| Doble escena con partidas viejas (`seen:*_runs`) | Baja | `skip_if_flag`. |
| La pistola antes del andén (E1 no ocurre) | Baja | Disparo tras la intro (partida nueva siempre empieza en el andén); con `found:pistol` se salta y marca `encounter_skipped:arturo`. T67 queda coherente igual (Isabella podría no saber lo de la hija: aceptable, o usar la variante si `encounter_skipped:arturo`). |
| Tirón al cargar `ual_humanoid.glb` para el retarget en el Redmi | Media | Caché estática ya existe; medir; hornear a `.res` si > 100 ms. |
| Cooperativo (`GameState.cooperative`) | Baja | Encuentros desactivados en coop (guarda); anotar en GDD. |
| `Skeleton3D` en pausa no procesa modificadores (EN6) | Media | Prueba en EN6; si no funciona, Fuentes/Rojas/Lucho gesticulan solo al abrir y cerrar el diálogo (fuera de la pausa). |

---

## F. Decisiones que necesito de Chris (con mi recomendación)

1. **¿Isabella camina sola a su sitio (1–2 m) o se queda quieta y solo gira y gesticula?** Recomiendo **que camine** (lo pediste,
   y se puede sin tocar su control). Si se ve rara en el teléfono, se apaga con un dato por escena.
2. **¿Se puede saltar la escena?** Recomiendo: **tocar = adelantar línea** (mínimo 0,6 s por línea; nunca se pierde el texto) y
   **sin botón SALTAR**. Cada escena dura 15–17 s en total, y el juego tiene que seguir siendo rápido.
3. **Arturo: ¿por qué puerta se va?** El guion decía la puerta de servicio, pero **esa puerta se ve en la cámara**. Recomiendo
   **la puerta de la sala de espera** (por donde entró, fuera de cuadro: solo suena). Alternativa ya hecha: la de servicio, con la
   hoja que se abre a la vista (`runner_door.gd`).
4. **La muchacha: ¿por dónde se va?** El guion decía el paso bajo nivel, pero **esa puerta está al centro de la cámara**. Recomiendo
   **la puerta de la vía** (por donde entró, detrás de la cámara): sigue a Paine por la vía. La culpa de Isabella pesa igual.
5. **¿Plano de cámara auxiliar para la conversación?** Recomiendo **no** en la primera versión: cámara fija de la sala (estilo RE).
   Solo si en la captura las caras no se leen, un plano fijo extra por escena.
6. **E1 al terminar la intro del andén (no al cruzar una zona).** Recomiendo **sí**: asegura que nadie se la pierda y que no haya
   infectados (todavía no hay pistola). Y el ferroviario del convoy cambia a otro modelo (overol naranjo) para que no tenga la cara
   de la muchacha.

---

## Notas de avance: EN0–EN2 (agente Sonnet)

**Hecho**
- **EN0** (`575f194`): `ui/cinematic/letterbox.gd` (franjas 12 %, 0,25 s, subtítulo en la franja, zona segura), `Dialogue.hold/release` (abierto sin pausa; `is_speaking()` solo para diálogo real), `VirtualStick.set_enabled`, `levels/kit/encounter/scene_lock.gd` (bloquea controles/HUD/stick, congela enemigos con `CinematicGuard`, restaura todo; idempotente).
- **EN1** (`089b183`): `actors/shared/gesture_rig.gd` + `gesture_catalog.gd` (23 gestos, mirada repartida 20/30/50 % pecho/cuello/cabeza, vida en reposo) e `isabella_puppet.gd` (camina a 0,85 m/s con Walk/Idle, pasos, giro, sin tocar `player.gd`). `tools/capture_gestures.gd` genera la hoja de contacto.
- **EN2**: `encounter_actor.gd`, `encounter_director.gd`, `civilian_look.gd` (extraído de `fleeing_survivor.gd` sin cambiar su comportamiento), `roomkit.Kit.encounter(...)`, sala `levels/test/encounter_lab.tscn` (generada por `encounter_lab.py`), `tools/capture_encounter.gd`. Tests en `tests/encounters_test.gd` (184 comprobaciones, 0 fallas).

**Valores**: franjas 0,12 / 0,25 s; Isabella 0,85 m/s; persona 1,0 m/s; tope de llegada 15 s, de detención 1,5 s; margen final de línea 0,5 s.
Velocidad natural de clip medida (`measure_stride.gd`): Walk mujer 0,73, enfermera 0,74, oficinista 0,77, preso 0,78, soldado 0,79, bruto 0,90, Cony 0,85 m/s; Jog_Fwd 2,16–2,65 m/s.

**Desvíos del plan**: estado `STOPPING` en vez de SETTLING; no hay estado AFTER; la sala de prueba es nueva (`encounter_lab`), no `puzzle_lab`; pasos manuales (cada medio ciclo de Walk); los tests del rig leen la pose en `modification_processed` porque Godot restaura la pose local tras los modificadores; el director se apaga en las pruebas (`DIRECTOR.enabled = false` en `test_case.gd`) salvo en `encounters_test`.

**Falta**: EN3 (Arturo real en el andén), EN4 (muchacha), EN5 (convoy ferroviario con overol naranjo), EN6–EN7 (pulido, captura final en las salas reales, APK).

**Revisar en el teléfono** (sala de prueba o escenas reales cuando existan): que las franjas no tapen la zona táctil ni la muesca; que Isabella caminando sola no se vea rara; que el subtítulo se lea; que los toques durante la escena no hagan nada; que al terminar vuelvan stick, HUD y controles; que el consumo no baje de 30 fps.

---

## Nota EN3: Arturo en el andén (agente Sonnet)

**Hecho**
- **Escena E1 real** en `levels/station/platform.tscn` (generada por `tools/level_gen/platform.py`, con `add_encounter`; se quitó el corredor `add_runner` y la zona `zone:arturo_platform`). Textos tal cual de `GUION_MEJORADO.md` §E1 (5 líneas, la más larga 56 caracteres; `systems_test` ya revisa el tope de 70 en todos los `.tscn`).
- **Decisiones de Chris aplicadas**: Isabella camina sola a su marca; la escena no se salta; Arturo entra y sale por la sala de espera, fuera de cámara (solo suena la puerta; sin hoja animada); sin plano de cámara extra; empieza al terminar la intro del andén (`trigger_flag = intro:res://levels/station/platform.tscn` + `Dialogue` cerrado + 1,2 s); una sola vez (`met:arturo`, viaja en el guardado); no arranca con un infectado vivo en la sala; con `found:pistol` no ocurre (anota `encounter_skipped:arturo`) y con `seen:arturo_runs` (partidas viejas) tampoco.
- **Geometría** (las cámaras reales salen de `cameras.json`, no de `platform.py`): el inicio cae solo en la zona `Cam4`. Isabella se queda en z ≥ 3,0 (la zona `Cam1` empieza en z < 2,93 con la cápsula), así que **no hay corte de cámara** en toda la escena. Entrada `(3,2; 4,9)` → `(3,0; 4,2)` → `(2,2; 3,4)` → `(0,5; 3,2)` → `(-2,3; 3,1)`; marca de Isabella `(-4,2; 3,1)` (a 1,90 m; ella camina 0,8 m). Salida = entrada al revés. A 20:9 (1640×720) la puerta cae justo en el borde izquierdo: por eso la persona **aparece al empezar a caminar** (no parada en ARMING) y la prueba exige entrada/salida fuera de cuadro a relación 2,28.
- **Director**: la persona aparece en ARRIVING (antes en ARMING); si `forbid_flag` ya está al cargar la sala no se construye el modelo (y si llega después se libera); al quedar fuera de pantalla en LEAVING acelera ×1,8 (`EncounterActor.hurry`) para que Isabella no espere ~3 s con los controles bloqueados; los gestos pasaron a `encounter_cues.gd` (el director bajó a 319 líneas).
- **Pruebas**: `levels_test._check_encounters` corre en **todas** las salas (más `encounter_lab`): tramos de entrada y salida libres (cápsula 0,3, `cast_motion` ≥ 0,999), marcas fuera de sólidos y a 1,6–2,2 m, entrada/salida fuera de las cámaras de mayor prioridad que cubren la marca (sin excepción por sonido), cabeza y pies de las marcas dentro de cuadro, y ningún infectado vivo que no dependa del `forbid_flag` de la escena. `encounters_test.gd` (222 comprobaciones, 0 fallas): E1 completo (intro → empieza sola, misma cámara, sin pausa, z mínima, 5 líneas en la franja, `met:arturo` solo al salir y guardado, restauración, una sola vez, con pistola, con `seen:arturo_runs`, con infectado vivo), **muerte del jugador a mitad** (aborta limpio, no marca la escena, el reintento la repite completa) y **carga de partida a mitad** (se destruye el juego y se levanta otro desde el guardado: sin bloqueo, franjas ni diálogo colgados; la escena corre completa). `tests/runners_test.gd` se eliminó (solo cubría a Arturo corredor; ya no está en `run_tests.sh`). T67 volvió al texto del guion: «Iba a Buin, a buscar a su hija.»
- **Captura xvfb** (`tools/capture_encounter.gd` ahora siembra la bandera de intro; nombres de archivo con décimas): fotogramas t = 1–17,5 s revisados. Salida t = 15–17,5 s: camina sin deslizarse hacia el borde izquierdo (la puerta), el maletín sale con él, las franjas bajan cuando el pecho sale de cuadro (en t = 17 queda asomando solo una mano, 0,25 s) y Isabella queda en Idle mirando hacia donde salió.

**Desvíos del plan**: la prueba de cámaras usa «las zonas de mayor prioridad que contienen la marca» y no «todas las zonas» (en el laboratorio hay una cámara general de menor prioridad que sí ve la puerta); el caso E1 vive en `encounters_test.gd`, no en un archivo aparte.

**Falta**: EN4 (muchacha), EN5 (ferroviario del convoy con overol naranjo), EN6–EN7. `CLAUDE.md` dice «13 suites, ~6 min»: hoy `run_tests.sh` corre 19.

**Riesgos / revisar en el teléfono**: (1) a 20:9 el borde izquierdo muestra el marco de la puerta de la sala de espera; la entrada se ve «desde el borde», no desde un hueco. (2) La escena no se salta (decisión de Chris): dura ~18 s; si en el teléfono se siente larga, bajar `delay` o los tiempos de línea. (3) Las caras de Arturo a 5,7 m de la cámara se leen pequeñas (cabeza y manos hacen el trabajo; si no basta, plano auxiliar = decisión F5). (4) Si el jugador deja el andén por la puerta oeste mientras espera los 1,2 s, la escena espera a la próxima visita sin pistola.


## Nota EN4: Hernán en la oficina del jefe (agente Sonnet)

**Hecho**
- **Escena E2 real** en `levels/station/oficina_jefe.tscn` (generada por `oficina_jefe.py`, `k.encounter` + zona `zone:hernan_office`). Se quitó el corredor `k.runner("Hernan")` y su zona `zone:hernan_corridor` de `service_corridor.py`. Textos tal cual de `GUION_MEJORADO.md` §E2 (5 líneas, la más larga 62 caracteres). Requiere `found:pistol`; una sola vez (`met:hernan`, se marca al empezar la salida, viaja en el guardado); `seen:hernan_runs` (partidas viejas) la salta. Ninguna otra sala leía las banderas viejas (`zone:hernan_corridor`, `seen:hernan_runs`: grep antes de borrar). T72 → «El hombre de la oficina de Raúl. Mordido en el cuello.» (`derailed_train.py`).
- **Cámaras reales** (`cameras.json`, no las `Desk/Entry` del `.py`): la oficina tiene solo `Cam1` (mitad oeste, mira desde el este) y `Cam2`. La puerta de la cabina (4,85; 0) queda DETRÁS de `Cam1`: Hernán aparece en (4,5; -0,4), pasa junto a la cámara por el borde y camina a (-1,6; -0,5); Isabella retrocede a (-2,8; -1,9) (a 1,84 m, en diagonal para que no se tapen). Zona de disparo x −3,5…−1,2, z −3…3: sola dentro de `Cam1` (la prueba exige que sus 4 esquinas vean las mismas cámaras que la marca → sin corte). Llegando por boletería empieza al segundo de entrar; por máquinas o cabina, al pisar la mitad oeste.
- **Salida**: al trote (`Jog_Fwd` a 2,4 m/s, ×1,8 fuera de pantalla), `door` + `door_close`; luego remate nuevo del director: `after_sfx` («hurt», pitch 1,55, −9 dB, como los moribundos) a `after_delay` 1,2 s en la puerta del baño de Raúl (-5; 1,2; 2,3), que está en cuadro; Isabella gira la cabeza hacia allá y 0,7 s después recupera los controles. Escena total ~15 s (entra a 1,4 m/s).
- **Código**: `encounter_config.gd` (nuevo, solo los `@export`; el director bajó de 345 a 308 líneas), `photo` (foto en la mano derecha, `CivilianLook.attach_photo`), remate sonoro dentro de LEAVING (sin estado nuevo), `roomkit.add_encounter(photo, after_*)`. `capture_encounter.gd` acepta `PAINE_PISTOL=1`.
- **Pruebas**: `levels_test._check_encounters` ahora también valida el disparo por zona (`_check_encounter_trigger`: esquinas y marca ven las mismas cámaras; remate con lugar) y se quitó la comprobación obsoleta de Hernán en `service_corridor`. `encounters_test.gd`: sin pistola no ocurre / con pistola empieza sola, textos y tope de 70, foto, sin corte ni pausa, entrada fuera de cuadro, `met:hernan` solo al salir y guardado, la tos va después de la puerta, una sola vez, `seen:hernan_runs`, llegada por las máquinas sin cambio de cámara, **Paz primero y luego Hernán sin solaparse**, aborto durante la tos.

**Desvíos del plan**: la sala no usa `Entry/Desk` (ver arriba); la zona y las marcas cambiaron; «se cierra fuerte» no se pudo (`door_close` y `door_metal` son el mismo sonido y el director lo reproduce a −2 dB); `CLAUDE.md` decía 13 suites: `run_tests.sh` corre 20.

**Riesgos / revisar en el teléfono**: (1) al pasar junto a la cámara Hernán se ve grande unos instantes en el borde. (2) Las caras se leen pequeñas a ~5 m (decisión F5 pendiente). (3) Los fondos prerenderizados de `oficina_jefe` no coinciden del todo con el mobiliario actual del `.py` (no se tocó `assets/backgrounds`). (4) Si Isabella llega por la cabina y se queda en la mitad este, la escena espera hasta que pise la oeste.

**Falta**: EN5 (muchacha + ferroviario), EN6–EN7.


## Nota EN5: la muchacha en la casa de cambios + ferroviario naranja (agente Sonnet)

**Hecho**
- **Escena E3 real** en `levels/tracks/switch_house.tscn` (generada por `switch_house.py`, `k.encounter` + zona `zone:muchacha_house`). Hoy la muchacha **no era corredor en esa sala**: el único resto era el ferroviario de `convoy_side` (grep antes de tocar: `seen:muchacha_runs`, `zone:muchacha_convoy` y `chase:muchacha` los usa solo el convoy y se conservan). Textos tal cual de `GUION_MEJORADO.md` §E3 (5 líneas, la más larga 59 caracteres; la 4 es «Isabella: «…»»), tiempos del plan 1,3 / 1,7 / 1,7 / 0,6 / 1,6 s. Una sola vez (`met:muchacha`, se marca al empezar la salida y viaja en el guardado); no se salta; sin plano extra; sin infectados (sala segura).
- **Geometría** (cámaras reales de `cameras.json`, no las `West/East` del `.py`): la puerta de la vía (3,0; 0,6) queda DETRÁS de Cam1 y Cam3, así que entra y sale por ahí, fuera de cámara, solo suena (`door_metal`). Zona de disparo, marca de Isabella `(-1,5; 0,05)` y parada de ella `(0,3; 0,2)` (a 1,8 m) caen en la franja donde se solapan Cam1 y Cam3 (|z| < 0,5): no hay corte. Empieza al llegar del paso bajo nivel (Isabella aparece dentro de la zona) + 1,0 s. La escena dura ~13 s (la sala es chica: ella camina 2,4 m a 0,95 m/s, no 4,2 m como en el plan).
- **Mochila** (`CivilianLook.attach_backpack`, `backpack` en director/actor/`roomkit.add_encounter`): caja azul en el pecho por detrás.
- **Ferroviario del convoy**: modelo `prisoner` con `cloth={"Orange": ...}`, sin blusa ni falda; rutas, banderas, sonidos y el rápido (`chase:muchacha`) intactos. Texto sin cambios.
- **Pruebas**: `levels_test._check_encounters` valida la sala sin cambios de código (tramos, marcas, cámaras, zona de disparo). `encounters_test.gd` (+24 comprobaciones): textos y tope de 70, mochila, entrada/salida por la vía, sin corte ni pausa, las 5 líneas en la franja, `met:muchacha` al salir y guardado, banderas del convoy intactas, controles/HUD devueltos, salida de capítulo presente, una sola vez, aborto a mitad de la charla, y el ferroviario (modelo, naranja, banderas).
- **Capturas xvfb** (entrada, charla, salida y ferroviario) revisadas: sin corte de cámara, subtítulos en la franja, mochila bien puesta, overol naranja visible en el convoy.

**Desvíos**: no se hizo `leo_body.scene_look` (opcional: Leo no baja la cabeza; Isabella solo mira abajo); sin remate «No le dijiste» (opcional del guion); en línea 4 Isabella mira al suelo, no a Leo.

**Riesgos / revisar en el teléfono**: (1) el modelo `woman` se ve **descalzo** y con el borde de la falda roto/pálido en plano medio, sobre todo al salir (pasa cerca de la cámara por abajo a la derecha): anotar para S3 (ropa/zapatos). (2) Al salir se ve grande unos instantes en el borde inferior. (3) Si el jugador sale de la franja central en el segundo previo al inicio, la cámara puede cambiar a una que vea la puerta (mismo riesgo que Hernán). (4) Caras pequeñas a ~5 m (decisión F5 pendiente). (5) `convoy_side` sigue con la misma iluminación roja: el overol naranja se ve, pero apagado.

**Falta**: EN6–EN7.


## Video muchacha (FMV): la escena E3 como video generado por IA (agente Sonnet, 16-12-2026)

**Decisión de Chris:** usar el video de 10 s hecho en Nano Banana (`assets/video/muchacha_descubrimiento.ogv`, 960×540, Theora/Vorbis, 1,1 MB; fuente `docs/referencias_video/muchacha_descubrimiento_nanobanana.mp4`) como cinemática tipo FMV de PS1 **dentro** del juego. Es el **primer caso** y depende de la prueba en el teléfono.

**Qué hace**
- Reemplaza la escena viva EN5 de la casa de cambios con la **misma condición** de disparo (zona `zone:muchacha_house` + 1,0 s, sin infectado vivo, sin diálogo, una sola vez con `met:muchacha`). Corre dentro del director (`encounter_director.gd`, estado nuevo `VIDEO`) con el mismo `SceneLock` (controles, inmunidad, HUD, stick, enemigos congelados, `Dialogue.hold`) y las mismas franjas de cine (`letterbox.gd`).
- Código: `levels/kit/encounter/encounter_video.gd` (el nodo que reproduce), `encounter_fmv.gd` (decide, arma y devuelve el mando a la escena viva si falla), datos nuevos en `encounter_config.gd` (`video_path`, `video_starts`, `video_ends`, `video_cues`, `video_flag_at`, `video_seconds`) que escribe `roomkit.add_encounter(video_*=...)` desde `tools/level_gen/switch_house.py`.
- **Encuadre:** el video va **contenido** (sin recortar) entre las dos franjas (12 % arriba y abajo): en 16:9 y en 20:9 se ve entero, con las caras completas, y no pasa bajo la muesca. En 20:9 quedan bandas negras a los lados.
- **No se salta** (decisión de Chris): el `Catcher` de las franjas se traga los toques; las pruebas tocan la pantalla a mitad y el video sigue.
- **Estado final = el del video:** la muchacha no se arma (sin modelo vivo en la sala); Isabella y Leo no se mueven; `met:muchacha` se marca a los 8,96 s (cuando ella sale) y viaja en el guardado; no se tocan las banderas del convoy ni `encounter_skipped`. Nada más que la escena viva estableciera (grep: solo `met:muchacha`; no hay ítems ni diálogos extra).
- **Subtítulos:** las 5 líneas del guion §E3, tal cual (≤ 70), sincronizadas con la **posición del video** (no con el reloj): 1,2–2,9 / 3,0–4,7 / 4,75–6,75 / 6,85–7,4 (Isabella «…»: su silencio es el plano 5) / 7,45–9,35. Cortes del video: 1,67 · 2,96 · 4,46 · 5,67 · 7,42 · 8,96 s. **Los tiempos son una estimación por los cortes** (no se pudo oír el audio con voces de la IA): ajustarlos en `switch_house.py` (`video_starts`/`video_ends`) viendo el video en el teléfono.
- **Audio:** el del video va en **silencio** (`volume_db = -80`). Suena el ambiente de la sala (el de siempre) y sonidos del juego sincronizados (`video_cues`): puerta a 0,35 s, tres pasos de madera, puerta al salir (9,05 s) y cierre (9,85 s).
- **Interruptor:** `EncounterDirector.video_enabled` (variable estática en `encounter_director.gd`; `true` = video). También se vuelve a la viva quitando el bloque `video_*` de `switch_house.py` y regenerando. La escena viva **no se borró**.
- **Respaldo automático:** si el `.ogv` falta (`ResourceLoader.exists`), si no se puede cargar, o si carga pero no avanza en 2 s (`START_TIMEOUT`), corre la escena viva completa (con los controles ya bloqueados si ya había empezado). Seguro adicional: si el video se traba a media reproducción, se corta a los 13 s de juego y se cierra normal.
- **Transiciones:** fundido a negro 0,3 s al empezar y al terminar; mientras suena, el render 3D de la sala se apaga (`Viewport.disable_3d`) para ahorrar GPU/batería, y se restaura siempre (fin, aborto, cambio de sala, carga: `_exit_tree`).

**Rendimiento Android (Redmi 13C, Helio G85) — medido en headless (x86, solo referencia) y riesgo**
- No se carga hasta que se arma la escena (`load()` al disparar, no al entrar a la sala): el stream abre en ~1 ms (es perezoso); al reproducir la memoria estática sube ~4,6 MB y al soltarlo (`stream = null` + `queue_free`) baja a ~0,1 MB. Se libera al terminar o abortar.
- Decodificar los 240 cuadros en un PC x86 toma ~1,3 s (≈ 5 ms por cuadro, ≈ 8× tiempo real). **Eso no dice cuánto tarda el teléfono**: Godot decodifica Theora **en CPU** (un hilo) y sube cada cuadro como textura; en un Helio G85 con núcleos A75/A55 puede acercarse a tiempo real (cuadros perdidos, audio fuera de sincronía, calor). **Hay que probarlo en el teléfono antes de publicar.**
- **Cómo bajar la carga:** (1) `LOW_RES = true` en `encounter_video.gd` (o `VIDEO.low_res` en pruebas): usa `muchacha_descubrimiento_low.ogv` (640×360, sin audio, 0,6 MB, generado con ffmpeg desde el mp4 fuente a `-q:v 6`; 2,25× menos píxeles); (2) apagar el video con `video_enabled = false` (vuelve la escena viva). Los tiempos de subtítulos y sonidos no cambian (siguen la posición del video).
- Riesgos: (a) la IA pudo meter voces en el audio: va silenciado, pero el movimiento de labios no coincide con el subtítulo si el tiempo está mal; (b) Leo sale como un gato en el video y Isabella con capucha/chaleco: confirmar con Chris que esa es la identidad que quiere (el resto del juego aún usa los modelos 3D); (c) el estilo del video es distinto del resto del juego (3D en vivo/placas pintadas): el salto puede notarse.

**Pruebas** (`tests/encounters_test.gd`): se dispara una sola vez; las 5 líneas en la franja y en orden; no se salta con un toque; controles/HUD/inmunidad bloqueados y devueltos; audio en silencio; 3D apagado y restaurado; Isabella y Leo en su sitio; flag a tiempo y guardado; aborto por muerte y reintento; cambio de sala y carga a mitad del video; respaldo con el archivo ausente, roto o que no arranca; interruptor apagado; `LOW_RES`. Las pruebas de la escena viva EN5 corren con el video apagado.

**Capturas xvfb:** el entorno **sí decodifica** el video (software). `tools/capture_encounter.gd` con `PAINE_VIDEO=1` (p. ej. `... -- /tmp/m levels/tracks/switch_house.tscn from_underpass 0.5,2,3.5,5,6.2,7,8.4,9.5 Muchacha`) muestra el video entre las franjas con el subtítulo dentro de la franja inferior; sin esa variable captura la escena viva.

## Video Arturo: la escena E1/EN3 del andén como FMV (agente Sonnet, 20-12-2026)

Segundo caso del mismo mecanismo que «Video muchacha» (mismo código: `encounter_fmv.gd`, `encounter_video.gd`, estado `VIDEO`; solo cambian los datos en `tools/level_gen/platform.py`, regenerado con `python3 tools/level_gen/platform.py`).

- **Archivos:** `assets/video/arturo_anden.ogv` (960×540, Theora q6 + Vorbis, 1,5 MB), `arturo_anden_low.ogv` (640×360 sin audio, 0,8 MB, para `LOW_RES`); fuente `docs/referencias_video/arturo_anden_nanobanana.mp4` (1280×720, 10,03 s).
- **Disparo idéntico a la escena viva:** tras la intro del andén (`intro:...platform.tscn`) y la espera de siempre, cámara Cam4, una sola vez (`met:arturo`), no con `found:pistol` (queda `encounter_skipped:arturo`), no con `seen:arturo_runs`, no con infectado vivo. No se salta; controles/HUD/stick bloqueados y devueltos al terminar o abortar; 3D apagado mientras suena.
- **Estado final = el del video:** Arturo no se arma (sin modelo vivo); Isabella y Leo no se mueven; `met:arturo` se marca a los **9,4 s**, cuando Arturo sale del cuadro (revisado a 10 cuadros/s: sale a 8,5–9,4 s).
- **Cortes del video:** 2,0 y 5,96 s (plano general, plano cerrado de Arturo 2,0–5,96, plano general). Subtítulos (las 5 líneas del guion, tal cual): 1,0–2,0 / 2,2–4,0 / 4,1–6,0 / 6,0–7,6 / 7,7–8,5 (Isabella «…A mi hermana.», con el plano general de nuevo).
- **Audio del juego** (el del video va en silencio): ambiente `station_night` de la sala, 4 pasos sobre adoquín al entrar (`step_gravel`), 4 al salir apurado y una puerta lejana (`door_close`, -16 dB) a 9,75 s.
- **Respaldo e interruptor:** igual que la muchacha (`.ogv` ausente/roto/que no avanza en 2 s → escena viva EN3 completa; `EncounterDirector.video_enabled = false` o quitar el bloque `video_*` de `platform.py`).
- **Pruebas** (`tests/encounters_test.gd`, `_arturo_video*`): disparo único, líneas y estado final, bloqueo y restauración, aborto por muerte y reintento, respaldo (falta el archivo, no arranca, interruptor), no disparo (pistola, `seen:arturo_runs`, intro hablando). Las pruebas de la escena viva EN3 corren con el video apagado.
- **Capturas xvfb:** `PAINE_VIDEO=1 ... -- /tmp/a levels/station/platform.tscn start 1,2.5,3.5,5,6.5,7.5,8.7,9.7 Arturo`.
- Pendiente (como la muchacha): probar el rendimiento Theora en el teléfono.
