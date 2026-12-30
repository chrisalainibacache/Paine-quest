# Propuesta: zombis, colisiones, puertas, mapa, notas y suspenso (capítulos 1 y 2)

Autor: Opus (dirección de diseño y revisión). Fecha: 14-12-2026.
Base revisada: `origin/main` @ `6213582`, en una copia aparte (worktree de solo lectura). No se modificó el repositorio.
Alcance: capítulos 1 y 2 (lo que va a Google Play).

**Qué NO se pudo verificar:** en esta máquina no hay Godot, así que no corrí `audit_bounds`, `audit_doors`, `capture_rooms`
ni las pruebas. Todo lo que sigue sale de leer código, generadores, `.tscn` y `.tres`, y de 3 scripts de Python propios
que cruzan puertas, spawns y mapa (en el scratchpad, `scripts/`). Lo que depende de ver el fondo prerenderizado está marcado
como **«a verificar con captura»**.

**Lo que respeta esta propuesta:** no se toca `actors/player/player.gd`. No se regenera ningún fondo: todo lo nuevo vive en
`Interactables`, `Enemies`, `Lights`, audio o UI. Máximo 6 infectados vivos, sin sombras nuevas y sin `Decal`. No hay puzles nuevos
ni baúl. Se dice «milicia». No duplica Z4 (clips de vinish), que otro agente tiene en curso en `desarrollo`
(`infected_clips.gd` y `bake_infected_animations.gd` sin commit); lo complementa.

---

## A. Diagnóstico

### A1. Los zombis no caminan como zombis

**Qué hay:**
- Un solo clip de caminar para todos: `Zombie_Walk_Fwd` (`infected.gd:616`). Viene de `ual2_zombie.glb`, que solo trae
  `Consume, Hit_Knockback, LayToIdle, Zombie_Idle, Zombie_Scratch, Zombie_Walk_Fwd` (lo leí del JSON del GLB).
- `infected_retarget.gd:12-20` adelanta los brazos de **todos** por igual (`ARM_REACH`, `ARM_SWAY 0.35`) y encorva la espalda
  con `STOOP_KEEP 0.5`. El resultado son 6 infectados con la misma pose de sonámbulo y el mismo vaivén.
- La variación por individuo es solo tinte, brillo y escala ±6 % (`infected.gd:346-354`) y la cara del modelo (`:175`).
- Giro con `lerp_angle(..., turn_speed*delta)` (`infected.gd:776-780`): gira muy rápido al principio y se «clava» mirando a
  Isabella (H1 midió un pico de unos 540°/s). Es la sensación de robot.
- Avance en línea recta hacia Isabella (`infected.gd:455-463`). Ya existe herido/cojera (Z13, `infected_hurt.gd`) y levantada torpe
  (Z10, `infected_rise.gd`), pero solo se activan con daño.
- **No oyen disparos.** El GDD (`docs/GDD.md:278`) se lo encargó a ChatGPT (P14). En el código no hay nada (busqué `hear`, `noise` y `alert`).
  Los que se hacen los muertos solo despiertan por distancia (`LYING_WAKE_RANGE 3.2`, `infected.gd:86`).
- **Recurso sin usar:** cada `vinish/zombie_*.glb` trae su propio `Walk` de zombi, además de `Run, Attack, Bite, Hit, Death, Scream`.
  Z4 se ocupa de Run, Scream, Bite y Death. **El `Walk` nativo de vinish no está en Z4.** Es la segunda forma de caminar más barata
  que hay: mismo esqueleto, sin retarget.

**Qué falta (y no está en Z1–Z9):** perfiles de andar por individuo (cabeza ladeada, brazos caídos o al frente, pie que se
arrastra, torso torcido, balanceo lateral), una pausa antes de girar, y que oigan los disparos.

### A2. Choques y paredes (infectados y gente que huye)

| # | Hallazgo | Evidencia | Efecto en pantalla |
|---|---|---|---|
| C1 | **Los infectados se atraviesan entre ellos.** Capa 8 (enemigos), máscara `1\|2` (mundo y jugador): no se ven entre sí. | `infected.gd:163-164` y `:275-276` | En el vagón (pasillo de 2 m, hasta 6 vivos) y en la bodega (Héctor + 4 de la emboscada + Fuentes) se apilan en un solo bulto que camina. |
| C2 | **Sin esquivar obstáculos** (Z1 pendiente): línea recta + `move_and_slide`. | `infected.gd:462-463` | Se quedan pegados a muebles y esquinas, y empujan contra el muro. |
| C3 | **Los brazos atraviesan muros y puertas.** La cápsula mide 0,30 m de radio (`infected.tscn`), pero el clip adelanta las manos unos 0,55–0,6 m (`ARM_REACH z=0.84` del largo del brazo). | `infected.tscn`, `infected_retarget.gd:13-14` | Pegado a un muro (pasa a cada rato por C2), las manos y la cabeza se meten en la pared. El fondo prerenderizado escribe profundidad, así que se ven «cortadas» por el muro: es la queja de «atraviesan paredes». |
| C4 | **En otro piso siguen caminando contra el muro.** Con `not same_level` igual avanzan. | `infected.gd:462` | En el galpón (entrepiso a 2,7 m) y bajo la pasarela empujan y gruñen contra la pared sin parar. |
| C5 | **Una aparición dentro de la escalera del galpón.** `Horde0` en (-2,2; 0,05; -1,9). La escalera va de x=-6,5 a -2,0 en z=-1,9. Sus peldaños son bloques llenos hasta el piso, pero `solid=False`; la única colisión es una rampa delgada. | `horde_spots.json` («galpon_carga»: [-2.2,-1.9]), `galpon_carga.py:18`, `tools/level_gen/vertical.py:46` y `:54` | El infectado aparece dentro del bloque visible de la escalera y puede caminar «a través» de ella. Isabella también puede pasar por debajo del tramo alto: bajo la rampa hay unos 1,6 m caminables. `plan_hordes`/`audit_bounds` probablemente no lo ven porque solo cuentan la rampa (**a verificar con `audit_bounds`**). |
| C6 | **La emboscada aparece encima del punto de llegada.** `Ambush0-3` en x de -3,0 a -2,4 y z de 0,8 a 2,4, alrededor de `from_service_corridor` (-2,7; 1,6). Con la bandera ya puesta al cargar la sala, empiezan directo en CHASE. | `storeroom.py:74-76` y `:92-93`, `infected.gd:241-242` | Si Isabella vuelve a la bodega por el pasillo con emboscadores vivos, aparece dentro de 4 infectados. Puede recibir un golpe instantáneo, y la recuperación de la cápsula puede empujarla contra la puerta. |
| C7 | **Las emboscadas aparecen de la nada, a la vista.** `_check_appear` no mira si el punto se ve en cámara ni si Isabella está encima. | `infected.gd:268-281` | El infectado aparece de golpe en medio del encuadre (vagón, bodega, paso bajo nivel). Rompe la ilusión, y si Isabella está en el punto, se solapan. |
| C8 | **Hernán atraviesa a un infectado tirado y a Isabella.** El corredor no tiene colisión: avanza por posición (`fleeing_survivor.gd:174-176`). Su recorrido es z=0,1 en todo el pasillo. El `Lying` está en (1,2; 0,25) y la zona que lo dispara (x=-0,6) ocupa todo el ancho del pasillo. | `service_corridor.py:66-71` | Pasa a través del cuerpo y a través de Isabella, que está justo en su camino cuando lo dispara. |
| C9 | **Hernán sale de una puerta trancada.** Parte del extremo este (x=5,2): es la puerta a la bodega, «trancada con una barra, desde este lado», y suena `door_metal`. Su condición es solo `found:pistol`, no la barra quitada. | `service_corridor.py:33-35`, `:44`, `:67-69` | Sale una persona por una puerta que el juego dice que está trancada desde el lado de Isabella. |
| C10 | **Los infectados ignoran a los vivos.** La muchacha pasa a ~1,1 m del `Runner` y a ~1,7 m del `Feeding` en `convoy_side`. | `convoy_side.py:49-57` | Pasa gritando junto a infectados que ni la miran. Basta con que giren la cabeza. |

### A3. Puertas donde corresponden

Comparé las 20 salas: puertas de la escena, spawns de destino, puerta de vuelta, marcos en vivo y `map_doors`
(`scripts/doors_vs_map.py`, `door_spawn.py` y `door_frames.py` en el scratchpad).

- **`map_doors` calza con las escenas:** ninguna puerta de escena sin su puerta en el mapa, salvo `RaulDoor` y `JorgeDoor`, que son
  `voice_door` y está bien que no figuren. Llaves y `lock_id` coinciden.
- **P1 — Spawn al otro extremo del andén (bug real).** El portón del andén sur hacia el norte (`GateToNorth`, `south_platform.py:56`)
  lleva a `platform/from_south_platform` en (-5,0; 2,0) (`platform.py:194`). La puerta de vuelta, `Gate`, está en (6,55; 2,6)
  (`platform.py:175`). Isabella cruza el portón y aparece **11,6 m lejos**, en el extremo oeste. Arreglo: spawn en (6,0; 0,05; 2,6)
  mirando al oeste.
- **P2 — Puerta sin nada visible en una sala sin fondo.** En `galpon_carga` no hay fondo todavía (G1 pendiente). `ToWalkway`, en el
  entrepiso (7,4; 2,7; -1,9), no tiene marco ni hoja en vivo (`galpon_carga.py:19`). Solo se ve el texto «PASARELA».
- **P3 — Puertas que solo dibuja el fondo** (sin marco en vivo a menos de 1,3 m): `convoy_side/ToWagon`, `derailed_train/ToWagon` y
  `derailed_train/ToWalkway` (en esta última está la escalera `WalkwayLadder`). **A verificar con captura** que el fondo muestre la
  puerta justo donde está el punto de interacción.
- **P4 — Geografía incoherente entre salas** (es la base del problema del mapa, A4). Cada sala se modeló en su propio sistema de ejes.
  Por ejemplo, la puerta del andén norte hacia la sala de espera está en su muro +Z, y la de la sala de espera hacia el andén también
  está en su muro +Z: las dos miran «al sur». En el juego no molesta mucho (las cámaras son fijas), pero el plano no puede pegarlas.
  Lo que sí se puede arreglar sin tocar escenas: **rotar las salas en el plano** (A4).
- Todos los spawns quedan a 0,15–1,3 m de su puerta de vuelta y miran hacia adentro de la sala. Bien.

### A4. Mapa de la mochila

| # | Hallazgo | Evidencia |
|---|---|---|
| M1 | **Las puertas no quedan pegadas en el plano.** `_place` solo traslada, no rota (`tools/build_zone_maps.gd:364-421`). Si dos salas tienen sus puertas en el mismo lado, la segunda se empuja hasta que deja de encimarse. Medido: en la estación se unen solo **2 de 15 pares** de puertas (oficina–máquinas y boletería–sala de espera). En las vías, **3 de 11** (p. ej. tren descarrilado–vía norte queda a 4,6 m y en perpendicular). `zone_map_view.gd:112` solo dibuja el pasillo si están a menos de 8 m y enfrentadas, así que casi no hay conectores: el plano parece islas. | cálculo con `scripts/map_links.py` sobre `data/zones/station.tres` y `tracks.tres` |
| M2 | **No hay objetivo actual.** Ni texto ni marca. Con el reclamo de «laberinto» (`docs/AUDITORIA_FLUJO_SALAS.md`), es lo que más ayuda. | `zone_map_view.gd` (no existe) |
| M3 | **«Despejada» con la escopeta todavía ahí.** `is_room_pending` cuenta pickups, notas, códigos, fusibles, palancas y contenedores, pero no el moribundo que entrega un ítem (`gives_item`). Si en la bodega se registra el cajón y se toman las balas, la sala sale azul aunque no se haya hablado con Fuentes (escopeta). Pasa lo mismo con Lucho (15 balas). | `zone_map_data.gd:66-116`, `storeroom.tscn:550`, `cuarto_drenaje.tscn:283` |
| M4 | **Tirón al abrir el mapa.** `is_room_pending` hace `load()` + `instantiate()` de **cada sala** de la zona cada vez que se dibuja (10 escenas con modelos, luces y props) y después `free()`. En el Redmi 13C es probable un tirón notorio (**a medir**). | `zone_map_data.gd:73-115`, llamado desde `zone_map_view.gd:97` |
| M5 | **Candado engañoso.** Las puertas de un solo sentido (portón «trancado del otro lado») y las de bandera (la barra) se dibujan con candado rojo, y la leyenda dice «Cerrada con llave». El jugador busca una llave que no existe. | `zone_map_data.gd:128-137`, `zone_map_draw.gd:72-73` y `:116` |
| M6 | Falta lo clásico de RE: ícono de **sala segura** (máquina de escribir) y marca de **puerta con alguien detrás** (Raúl y Jorge). | — |
| M7 | La guía de prueba `ui/options/solucion_texto.gd:4` está desactualizada: pone el fusil de asalto en el casillero de Héctor (está en la boletería) y habla de «Supply» como cajas sueltas. Es una ayuda de depuración («se quitará»), pero confunde a quien prueba. | `ticket_office.py:47-48`, `service_corridor.py:56` |

### A5. Notas y documentos (coherencia)

Revisé los 12 documentos de los capítulos 1 y 2 contra ítems, escenas y voces.

| # | Contradicción | Dónde | Propuesta |
|---|---|---|---|
| N1 | **Héctor «tapado con una frazada»** (libreta de Fuentes, diario de Raúl, pág. 3: «se está moviendo debajo de la frazada»), pero en la bodega está **de pie, mirando la pared** (`Guard`, idle). | `storeroom.py:70`, `carabinero_notebook.tres`, `stationmaster_diary.tres` | Convertirlo en un susto (B, idea 3): Héctor tendido bajo una frazada que respira y se levanta. |
| N2 | **«La barra del pasillo cede»** al sacar la llave, pero la barra **ya la quitó Isabella** para entrar (`FallenBar`). | `storeroom.py:72-73`, `service_corridor.py:44` | Texto nuevo para que Opus lo apruebe: «Un golpe contra la puerta del pasillo. Se abre de un empujón.» / «Leo: ¡Vienen por la puerta, Isabella!» |
| N3 | **«Quedan cinco cartuchos»** (Fuentes, libreta), pero la escopeta se entrega con el cargador lleno: `clip_size = 6`. Además es de **dos cañones superpuestos** (GDD) y le caben 6. | `storeroom.py:56`, `data/weapons/shotgun.tres:13`, `dying_survivor.gd:98-100` | Mínimo: entregarla con 5 en el cargador (`gives_clip=5` en `dying_survivor`). El cargador de 6 en un arma de dos cañones lo decide Chris (no lo cambio: es «harto disparo»). |
| N4 | **El hombre tirado del andén** (`platform_note`, pág. 2: «Hay un hombre tirado en el andén… me siguió con los ojos») **no está** cuando Isabella lee la nota: el `Lying` tiene `requires_flag found:pistol`. | `platform.py:146-148`, `platform_note.tres` | Antes de la pistola hay un cadáver de decorado en ese punto. Al volver con la pistola ya no está y queda un rastro (B, idea 5). |
| N5 | **Hernán sale de la puerta trancada** (ver C9). | `service_corridor.py:67` | Que entre por la puerta de los baños (`door_pasillo_banos`, -4,0; 1,0) y salga por la del andén. |
| N6 | `walkway_note` no tiene autor y habla de «dejar la vía norte libre», que ya no es ninguna acción del jugador (los puzles se quitaron). Calza con `Switchframe` («trabado en vía libre al norte»), pero confunde. | `walkway_note.tres`, `switch_house.py:34` | Firmarla («— F.», un guardavía) o reemplazarla por una línea sobre Skull desde la altura. El texto lo aprueba Opus. |
| N7 | El diario de Raúl se corta («Yo no alcan»), como si lo hubieran atacado en la bodega, pero Raúl está vivo tras la puerta de su oficina y dice «Me mordió uno en el andén». | `stationmaster_diary.tres`, `oficina_jefe.py` (voz) | Agregar una línea a Raúl tras la puerta (texto lo aprueba Opus): «Raúl: Escribía en la bodega cuando Héctor se levantó. Alcancé a salir.» |
| N8 | Infección: Héctor tarda unas 16 h en transformarse (herido a las 7:20, se mueve en la noche), Fuentes 25 s después de morir y Lucho 8 s. | GDD, línea de tiempo | Aceptable: el tiempo corre desde la muerte, no desde la mordida. Anotarlo en el GDD como regla para que las notas futuras no choquen. |
| N9 | Los infectados de `south_platform.py:88-89` (`Feeding`, `Lying`) se borran porque es sala segura: código muerto que confunde al leer el generador. | `south_platform.py:88-89` | Quitarlos del `.py`. |

Lo que sí calza: Rosa, boletería, casillero y reloj (0712), Paz 1 y Paz 2, el aviso, el conductor, la llave del maquinista, el boleto del
asiento 14 contra el «asiento 15» del capítulo 5, Rojas y el Mauser, y Jorge tras la puerta. `grep carabiner` solo da ids internos.

### A6. Suspenso y atmósfera: qué hay y qué falta

**Inventario (medido en los `.tscn`):**

| Recurso | Dónde hay | Observación |
|---|---|---|
| `flicker_light.gd` (parpadeo al azar cada 1,5–5 s) | banos, cabina, oficina, sala de máquinas, pasillo, bodega, boletería, casa de cambios, paso bajo nivel, vagón (10 salas) | **Casi no se ve en el modo Moderno.** El fondo prerenderizado es `unshaded` (`shaders/prerendered_projection.gdshader:6`), y en `prerendered_background.gd:105-109` las luces quedan solo para iluminar personajes. El parpadeo oscurece a Isabella mientras la sala sigue igual de clara: parece un error, no un apagón. Además es al azar y constante, así que el jugador se acostumbra. |
| `fire_light.gd` | fuego del tren (`props/fire.tscn`), túnel norte | Bien. |
| `flag_light.gd`, `flag_toggle.gd` | flag_toggle en el pasillo (barra) y el andén sur | La base para «cosas que cambian al volver» ya existe y casi no se usa. |
| `flag_zone.gd` | andén (Arturo), pasillo (Hernán), convoy (muchacha), paso bajo nivel (emboscada) | Bien. |
| `story_beat.gd` | 7 salas | Usa `Dialogue.say`, que **pausa el juego**: corta la acción en mitad de un susto. Para la acción está `Dialogue.shout` (no pausa) y no se usa en los beats. |
| Emboscadas `appear_flag` | bodega (4), vagón (3), paso bajo nivel (2), convoy (1) | Aparecen de la nada a la vista (C7). |
| Música (`AudioDirector`) | `explore_night`, `safe`, `tension` (cuando alguien persigue), por sala | **No existen silencio, stinger (golpe musical) ni bajada antes de un susto.** `AUDIO_PLAN.md:69` lo pide («Silencio es una herramienta») y no está hecho (`audio_director.gd:62-71`, `:90-97`). |
| Sonidos fuera de cámara | solo gruñidos (`groan_far` si el infectado está fuera de cámara, `infected.gd:743-753`) | Muestras **sin usar** en salas: `creature_step_far` (×3), `creature_breath` (×3), `creature_door_smash`, `creature_roar_far`, `creature_scream_far` (solo cinemática), `glass_break` (solo botellas), `hum_far` (nadie), `radio_static` (solo final), `impact_metal`, `door_close`, `door_metal`, `brick_thud`, `heartbeat` (solo el acercamiento). No hay componente para un sonido suelto, con lugar y condición. |
| Leo | bufa ante cualquier enemigo cercano (`leo.gd:296-307`), **también los que se hacen los muertos** | Delata a todos los `lying`: el susto del «muerto que se levanta» no llega nunca. |
| Puertas animadas | ninguna (la hoja está en el fondo) | `PLAN_ENCUENTROS_CINEMATICOS.md §3` propone animarlas solo cuando están en cuadro. Coordinar para no duplicar. |

**Salas «muertas»** (sin evento propio aparte de recoger cosas): boletería (se toma la pistola y no pasa nada), baños (solo el
espejo), sala de máquinas (2 infectados y nada más), galpón de carga (5 infectados, nada de historia) y caseta de combustible
(sala segura sin nada).

**Recursos que faltan del todo:** apagón guionado, golpe musical, silencio previo, pasos sobre el techo que **se oyen** (hoy es
solo texto), silueta que cruza, puerta que golpea o tiembla, teléfono o radio que suena, cadáver que cambia al volver, zombi
golpeando un vidrio, y que oigan los disparos.

---

## B. Catálogo de recursos de suspenso

**Base técnica (5 piezas nuevas y pequeñas; todo lo demás reutiliza lo que hay).**

| Pieza | Qué es | Archivo | Tamaño | Costo Android |
|---|---|---|---|---|
| **K1 `RoomLightFx`** | Controla la «luz de la sala» en los dos modos: (a) uniform `exposure` y `flash` en el pase de pantalla completa de G2 (S3); si G2 todavía no existe, un `ColorRect` en `blend_mul` entre el mundo y el HUD. (b) Energía de las OmniLights de la sala. (c) Linterna con `Player.set_flashlight()` (método público ya existente: no se edita `player.gd`). Modos: `steady`, `flicker_burst` (una ráfaga, no al azar), `blackout` (con bandera), `emergency` (rojo pulsante), `restore`. | `levels/kit/room_light_fx.gd` | ~120 líneas | 0 pases extra si va dentro del shader G2; si no, 1 pase (~0,2–0,4 ms; a medir) |
| **K2 `SoundCue`** | Node3D que reproduce un `Sfx` en su posición. Disparo por bandera, al entrar en una zona, al pasar N s en la sala o a intervalos (mín./máx., tope de veces). Opción `only_offscreen` y `shout_lines` (subtítulo que no pausa). También puede mover el sonido de A a B (pasos que cruzan el techo). | `levels/kit/sound_cue.gd` + `k.sound_cue(...)` | ~80 líneas | despreciable (usa el pool de 8 de `Sfx`) |
| **K3 Música dirigida** | `AudioDirector.hush(seg)` (baja la música a −60 dB y la deja ahí), `AudioDirector.sting(nombre)` (golpe musical encima de todo) y `Room.music` (`""` = la de siempre, `"none"` = silencio). Se pueden llamar desde `SoundCue` y `StoryBeat`. | `systems/audio_director.gd`, `levels/kit/room.gd` | ~45 líneas + 3 golpes `.ogg` (CC0, o sintetizados en `sfx.gd` como los que ya existen) | despreciable |
| **K4 `DoorRattle`** | Sacude un marco o panel **en vivo** (los de `Interactables`, como el de Raúl o el de Jorge) con un tween de 0,3 s + `impact_metal`/`door`. Disparo por bandera, a intervalos o al acercarse. | `levels/kit/interact/door_rattle.gd` | ~50 líneas | despreciable |
| **K5 Silueta** | Modo `shadow` en `fleeing_survivor.gd`: material sin luz, negro, sin gritos, caminando lento (Walk de vinish, o el de zombi a 0,8×) por detrás de una ventana o al fondo. Modo `still`: pose congelada (AnimationPlayer en pausa), sin proceso. **No es `Infected`**, así que puede estar en salas seguras sin que `Scene.save` la borre. | `levels/kit/fleeing_survivor.gd` (+~60 líneas, o un hermano `silhouette.gd`) | ~60 líneas | 1 malla con esqueleto durante unos 4 s; `still` sin proceso. Máximo 3 a la vez. |

Además, cambios pequeños en lo que ya existe: `StoryBeat.shout_only` (líneas sin pausa), `Infected.hear(pos, radio)` (oído),
grupo `leo_threats` en `leo.gd` (Leo mira o bufa ante un punto guionado) y `voice_door.turned_flag/turned_lines`.

### Ideas, en orden de prioridad (14)

**1. Apagón en el estallido** (lo más rentable).
- *Se ve y suena:* al abrir el cajón, `hum_far` se corta, golpe seco y la sala queda **a negro 1,2 s**. Se enciende la linterna y una
  luz roja de emergencia pulsa. En esa oscuridad entran los infectados.
- *Implementación:* K1 con `blackout` en la bandera `_BURST` y K3 (`hush` 1 s antes y `sting` al encender).
- *De paso arregla C7:* los infectados aparecen **durante el negro** y nunca se ve el «pop». Es el estilo del libro de la boletería
  («6:55 — Se cortó la luz dos minutos»).
- *Salas:* bodega (cap. 1), vagón (cap. 2, el foco del coche muere al sacar la llave) y paso bajo nivel (ya está a oscuras: un
  `flicker_burst` de la luz roja al cruzar la mitad).

**2. Silencio y golpe musical.** Antes de cada estallido, la música baja a cero 2–4 s (solo queda el ambiente). Cuando aparece la
amenaza, un golpe de 1,5 s y entra `tension`. *Implementación:* K3. Ningún susto suena «plano». *Salas:* las 4 de los estallidos, el
susto de Héctor (3), Skull desde la pasarela y el portón final del andén sur.

**3. Héctor bajo la frazada** (arregla N1).
- *Se ve:* en el rincón este de la bodega, un bulto en el suelo tapado con una frazada (bloque y prop en `Interactables`) que
  **respira** (tween de escala Y ±3 % a 0,3 Hz). Cerca, un `SoundCue` de dientes (`bite` a −20 dB con el tono bajo, cada 3–5 s).
- *Disparo:* al acercarse a menos de 2,5 m o con un disparo, la frazada se cae (`flag_toggle`) y Héctor pasa de `lying` a la
  levantada torpe Z10 (ya existe). Leo **no** bufa: se queda mirando el bulto (grupo `leo_threats`, modo `stare`).
- *Implementación:* `k.infected("Guard", ..., state="lying", heavy=True)` + blanket + `SoundCue`. ~10 líneas en `storeroom.py`.

**4. Pasos sobre el techo que se oyen.** Hoy, el beat de la sala de espera es solo texto.
- *Se ve y suena:* 5 `creature_step_far` que avanzan por el techo de un lado a otro, polvo que cae (`CPUParticles3D`, 30 partículas,
  1 s) en el último paso, la lámpara en vivo que se mece (tween de rotación) y silencio musical. Después, el texto que ya existe.
- *Implementación:* K2 (sonido que se mueve) + K3 `hush`, encadenado al `StoryTecho` existente.
- *Salas:* sala de espera (cap. 1, ya escrito). En el paso bajo nivel (cap. 2) va con la intro y suma una sacudida de cámara pequeña
  (`h_offset` de la cámara fija 0,02 m, como en G4) en cada paso.

**5. El cuerpo que ya no está** (arregla N4).
- *Se ve:* al empezar hay un cadáver de decorado en el andén (el «borracho» de la nota). Al volver con la pistola ya no está:
  queda un rastro de sangre (plano en el piso con `flag_toggle`) hacia donde ahora está tirado el `Lying`, que se levanta al acercarse.
- *Implementación:* corpse con `flag_toggle visible_when_set=false` + plano de rastro con `visible_when_set=true` sobre `found:pistol`.
- *Sala:* andén norte. Variante en el cap. 2: en el tren descarrilado, el cadáver `Body` desaparece después de la llave del maquinista
  y aparece como `lying` cerca de la escalera a la pasarela.

**6. Puertas que golpean y tiemblan** (K4).
- Pasillo: la puerta trancada de la bodega se sacude 2 veces cuando Isabella se acerca (ya lo dice el texto: «algo arrastra los pies»).
- Oficina: después de hablar con Raúl, cada vez que Isabella vuelve a entrar se oye su respiración. Después del cajón (`_BURST`),
  `turned_lines` («(Un golpe seco contra la puerta. Raúl ya no habla: gruñe.)») y la puerta tiembla. Esto **cierra el arco de Raúl**.
- Casa de cambios: la puerta de Jorge da un golpe al entrar y otro al tomar la radio.
- Baños: la puerta de un cubículo se cierra sola (solo sonido `door_close` fuera de cámara) mientras se lee el espejo.

**7. Teléfono de la boletería.**
- *Se ve y suena:* al tomar la pistola suena el teléfono interno (3 timbres, `SoundCue` con `click` sintetizado en bucle o un
  `ring.ogg` CC0) y se corta. Al examinar el fono: «(Levanto el fono. Solo una respiración, cansada. Después, cuelgan.)» y
  «Leo: Llaman desde adentro de la estación.»
- *Por qué:* le da vida a la sala muerta y **lleva al jugador hacia la oficina de Raúl** (guía sin flecha). Es la primera señal humana.
- *Texto:* nuevo, lo aprueba Opus.

**8. Siluetas en la vía que se acercan** (K5 `still`).
- *Se ve:* desde el andén sur, abajo, 3 siluetas negras quietas mirando la estación (hoy solo es texto en `RampBarrierLook`). Cada vez
  que Isabella vuelve a entrar (o al tomar la llave), están **un poco más cerca** (3 juegos de posiciones con `flag_toggle`).
- *Por qué:* sala segura sin infectados (las siluetas no son `Infected`). Es suspenso puro antes de bajar a la vía.
- *Cap. 2:* desde la ventana del vagón («Afuera, algo se mueve entre los vagones»), una silueta cruza en modo `shadow` antes de la llave.

**9. Skull se ve, no solo se lee.** Durante la intro de la pasarela («hay alguien parado. Muy alto»), una silueta alta (modelo de
Skull, negro y quieto, K5 `still`) al fondo del patio. Cuando se cierra el diálogo (`Parpadeo, y ya no está`) se oculta: corte en
`flash` de K1 (1 cuadro blanco al 30 %) y un `creature_breath` lejano. *Costo:* 1 modelo durante unos 3 s. **Sin combate.**

**10. Zombi golpeando un vidrio** (anuncia el estallido).
- *Se ve y suena:* un infectado afuera de la ventana del vagón golpea el vidrio con `Zombie_Scratch` a 0,6× y suena `impact_metal`
  o `glass_break` suave cada 1,1 s. No puede entrar (está fuera del área caminable, o es una silueta K5 con clip).
- *Implementación:* estado o componente `pound` (~40 líneas: idle que reproduce Scratch y el sonido). Al activarse `_BURST`, el vidrio
  se rompe (`glass_break` fuerte) y entra la emboscada. Calza con «Golpes en las ventanas».
- *Salas:* vagón; boletería (la ventanilla hacia el andén, después de la pistola; **a verificar con captura** dónde cae la ventanilla en el fondo).

**11. Leo presiente** (y deja de delatar a los muertos).
- Leo **no** bufa ante infectados `lying` a más de 2 m: los mira fijo, quieta. El jugador atento lo nota; el distraído se lleva el susto.
- Grupo `leo_threats`: puntos guionados donde Leo se detiene, mira y bufa bajo antes de un evento (la puerta del pasillo, el extremo
  este del vagón, la mitad del paso bajo nivel).
- *Implementación:* ~20 líneas en `leo.gd` (`_find_threat` excluye `lying` lejanos y suma el grupo). No toca a Isabella.

**12. Oyen los disparos.** `Infected.hear(origen, radio)`: cada disparo avisa a los infectados de la sala a menos de 12 m (escopeta
16 m). Los IDLE y FEEDING pasan a CHASE (con el grito de Z5 cuando exista). Los LYING se quedan quietos 1–2 s y se levantan:
**el que se hacía el muerto se levanta por el ruido**. *Implementación:* llamada desde `player_combat.gd` (no desde `player.gd`), ~25 líneas.
*Efecto:* más acción, con decisiones (¿disparo o paso de largo?).

**13. Radio que se cuela.** Una `field_radio` en la oficina del jefe (prop ya existente) suelta estática y medias palabras a intervalos
(`radio_static` + `shout`: «…Buin… no… bajen…»). Anuncia el final del capítulo 2 sin explicarlo. Solo se activa con `talked:raul`. K2.

**14. Trampa del galpón.** Al entrar, el portón grande se cierra solo detrás (`door_metal` fuerte + sacudida K4 de su marco en vivo +
`hush`). Desde la estiba cae algo (`brick_thud` + polvo K2) y despierta a los de abajo (oído, idea 12). Le da a la sala muerta
del capítulo 2 su «estallido chico». No bloquea: la puerta se puede volver a abrir.

(Descartadas por costo o por ritmo: espejo con reflejo animado (Compatibility y fondo prerenderizado), lluvia o niebla
volumétrica, más corredores (Chris pidió que el juego siga rápido) y sustos con cámara nueva (cámaras fijas y fondos intocables).)

### Dónde va cada cosa

**Capítulo 1 — La estación**

| Sala | Recurso | Disparador | Efecto |
|---|---|---|---|
| Andén norte (`platform`) | 5 · Cuerpo que ya no está | `found:pistol` | El «borracho» de la nota desaparece; rastro hacia el `Lying`. |
| Andén norte | 12 · Oído | disparos | La horda (`requires found:pistol`) acude al primer tiro. |
| Sala de espera (segura) | 4 · Pasos en el techo | beat `StoryTecho` (`found:pistol`) | Pasos que cruzan, polvo, lámpara que se mece, silencio. |
| Boletería | 7 · Teléfono | `found:pistol` (al tomarla) | 3 timbres; examinar: respiración. Lleva a la oficina. |
| Boletería | 10 · Golpes en la ventanilla (**a verificar con captura**) | volver a entrar con `found:pistol` | Un infectado golpea desde el andén; anuncia la horda. |
| Baños | 1 · `flicker_burst` + 6 · cubículo | examinar el espejo | Un corte de luz de 0,8 s; la puerta del cubículo se cierra. Leo mira el cubículo (11). |
| Pasillo de servicio | 6 · Puerta trancada que tiembla | acercarse a menos de 2 m sin la barra quitada | Dos golpes y arrastre de pies (el texto ya existe). |
| Pasillo de servicio | 11 · Leo presiente | `zone:hernan_corridor` | Leo mira la puerta este; Hernán sale por los baños (arregla C8/C9). |
| Oficina del jefe | 13 · Radio | `talked:raul` | Estática y medias palabras cada 15–30 s. |
| Oficina del jefe | 6 · Raúl se transforma | `_BURST` (al volver) | `turned_lines`, golpes, puerta que tiembla. |
| Sala de máquinas | 1 · Apagón corto + 12 | primer disparo, o 6 s en la sala | `hum_far` se corta; luz roja de emergencia; los 2 se levantan por el ruido. |
| Cabina de señales | 8 · Linterna en la vía | examinar `TrackWindow` | Un punto de luz emisivo, lejos, que se mueve (hoy solo es texto). |
| **Bodega** | 3 · Héctor bajo la frazada | acercarse / disparo | La frazada respira; se levanta torpe. |
| **Bodega** | 1 + 2 · **Apagón del estallido** | `_BURST` | Negro 1,2 s, golpe musical, emergencia roja, 4 entran a oscuras. |
| Andén sur (segura) | 8 · Siluetas que se acercan | cada entrada / `gate_key` | 3 siluetas quietas cada vez más cerca. |
| Andén sur | 2 · Silencio final | abrir el portón | Música a cero; solo viento. Fin del capítulo. |

**Capítulo 2 — Las vías**

| Sala | Recurso | Disparador | Efecto |
|---|---|---|---|
| Vía norte | (existente) video de Skull + 12 | disparos | El `Runner` y la horda acuden al ruido. |
| Tren descarrilado | 5 · Cadáver que se movió | después de la llave del maquinista | `Body` desaparece; reaparece `lying` junto a la escalera. |
| Tren descarrilado | 2 · Explosión lejana | primera entrada, a los 5 s | `explosion` a −12 dB + `flash` naranjo de K1; despierta al `Heavy` (que comía). |
| Caseta de combustible (segura) | 13 · Radio de la caseta (opcional) | `found:engineer_key` | Una sola vez: estática. Respiro sin amenaza. |
| **Coche de pasajeros** | 10 · Golpes en el vidrio + 8 · silueta | entrar | Infectado golpeando afuera; una sombra cruza. |
| **Coche de pasajeros** | 1 + 2 · **Apagón al sacar la llave** | `_BURST` del estuche | Se apaga el foco; el vidrio se rompe; entran 3 (ya existen) a oscuras. |
| Costado del convoy | (existente) muchacha + perseguidor; 11 | `zone:muchacha_convoy` | Leo mira hacia el este 1 s antes de que pase el rápido; los infectados giran la cabeza (C10). |
| Galpón de carga | 14 · Trampa | entrar | Portón que se cierra, algo cae de la estiba, despiertan. |
| Pasarela | 9 · Skull se ve | intro | Silueta alta al fondo que desaparece en un parpadeo. |
| Cuarto de drenaje | 2 · Silencio | hablar con Lucho | Música a cero mientras habla; golpe musical cuando se levanta. |
| **Paso bajo nivel** | 4 · Pasos sobre el techo + polvo + sacudida | intro | Algo enorme camina encima (texto ya existente). |
| **Paso bajo nivel** | 1 · Ráfaga de la luz roja + 11 | `zone:underpass_mid` | La luz roja falla, Leo bufa hacia atrás, los 2 de la emboscada salen a la espalda. |
| Casa de cambios (segura) | 6 · Jorge golpea | entrar / tomar la radio | La puerta tiembla; silencio; final. |

### Curva de tensión (0 = calma, 5 = estallido)

**Capítulo 1** (15–25 min):
```
Andén (0) → Sala de espera (1, segura) → Boletería: pistola + teléfono (2) → Sala de espera: techo (3)
→ Andén con horda: disparos (4) → Pasillo: Hernán, puerta que tiembla (3) → Oficina: Raúl (2, respiro humano)
→ [opcional: baños (2), máquinas (3), cabina (1)] → Bodega: frazada (4) → cajón: APAGÓN + 5 infectados (5)
→ Andén sur, segura: Paz 2, siluetas (1) → portón: silencio (2) → fin
```
Calma, señal, amenaza y estallido, siempre con una sala segura después. Hay dos picos de acción (andén y bodega) y nunca dos salas
de 0 seguidas.

**Capítulo 2** (15–25 min):
```
Vía norte: Skull en video, primer rápido (3) → Descarrilado: explosión, Hernán (3) → Caseta segura (0)
→ Coche: Rojas, vidrio golpeado (3) → llave: APAGÓN + 3 (5) → Convoy: muchacha + rápido (4)
→ Galpón: trampa (4) → Pasarela: Skull se ve, 3 en la pasarela (4) → Drenaje: Lucho (2→4)
→ Paso bajo nivel: pasos encima, emboscada por la espalda (5) → Casa de cambios: Jorge, radio (1) → final en suspenso
```

---

## C. Plan de ejecución (agentes en serie: Sonnet implementa, Haiku verifica)

Reglas para todas las etapas: un commit por paso, `GODOT=… ./tools/run_tests.sh` en segundo plano antes de cada commit, salas solo
por `.py`, sin re-render, y notas de avance al final de este documento o de `PLAN_MOVIMIENTO_GRAFICA.md §5`. **Antes de E1, esperar a
que el agente de Z4 haga commit** (comparte `infected_retarget.gd`, `infected_animations.res` y `bake_infected_animations.gd`).

| Etapa | Qué | Archivos | Pruebas o criterio | Riesgo |
|---|---|---|---|---|
| **E0 — Bugs rápidos** (Sonnet, ~2 h) | P1 (spawn del andén), C8/C9/N5 (recorrido y puerta de Hernán, carril opuesto a Isabella), C6 (emboscadores a ≥1,5 m del spawn; spawn alternativo `from_service_corridor` a (-2,0; 0,4) si `_BURST`), C5 (sacar (-2,2; -1,9) de `horde_spots.json` y de la escalera; `vertical.stairs` con una caja sólida bajo el tramo alto), N2 (texto aprobado), N3 (`gives_clip`), N9, M7 (regenerar `solucion_texto`). | `platform.py`, `service_corridor.py`, `storeroom.py`, `horde_spots.json`, `vertical.py`, `dying_survivor.gd`, `south_platform.py`, `solucion_texto.gd` | `levels_test` (corredores con cápsula), `audit_bounds` en las 4 salas, `audit_progression` sin problemas. Haiku: distancia spawn–puerta < 1,5 m en las 20 salas con `scripts/door_spawn.py`. | Bajo. `vertical.stairs` toca la sala de máquinas de los caps. 3–5 (`sala_locomotora` también la usa): correr `levels_test` completo. |
| **E1 — No atravesar** (= Z1 ampliado) | `infected_steering.gd`: Z1 tal como está escrito + **separación** entre infectados (cada 0,1 s, empuje suave si están a menos de 0,7 m; 6 infectados son 15 pares) + **guarda de brazos**: rayo al frente de 0,7 m; si hay muro, frena y baja los brazos (mezcla hacia la pose de brazos caídos del perfil de E2) + **otro piso**: con `not same_level`, se queda debajo mirando hacia arriba y gruñe, sin empujar. `_check_appear` espera hasta 1 s a que el punto quede fuera de cámara **o** a menos de 1,0 m de Isabella; si no, aparece igual (se apoya en el apagón de E4). | nuevo `infected_steering.gd`; enganches en `infected.gd` (solo llamadas) | `tools/audit_chase.gd` (Z1). Prueba nueva en `enemies_test`: 3 infectados juntos persiguiendo, distancia mínima entre ellos > 0,45 m a los 3 s. Prueba: un infectado contra un muro no tiene la mano a menos de 0,1 m del plano del muro. | Medio: puertas angostas (la separación no debe trabarlos; empuje máx. 0,3 m/s). |
| **E2 — Andar de zombi** (complementa Z2, Z3 y Z4) | `infected_gait.gd` (**SkeletonModifier3D**; confirmar la API en 4.7.2 en la primera hora; si no sirve, `Skeleton3D.set_bone_pose_rotation` después del AnimationPlayer). **4 perfiles** con semilla `hash(get_path())`: *Arrastre* (un pie a −60 % de levantada, el torso se inclina hacia ese lado y se arrastra cada 2 pasos con `step_dirt` bajo), *Brazos caídos* (los brazos cuelgan y se balancean como péndulo, cabeza ladeada 20°), *Sonámbulo* (brazos al frente como hoy, cabeza que se mece) y *Torcido* (hombro caído, torso girado 15°, cuello roto 30°). Más: balanceo lateral del cuerpo (`model.position.x` ±0,04 a la frecuencia del paso), Z2 (giro con velocidad angular constante y **pausa de 0,2–0,5 s antes de girar** si el ángulo es > 60°), Z3 (velocidad de clip ±12 %, fase al azar). Si Z4 ya dejó el camino de vinish listo: **`Walk` de vinish como segundo clip de caminar** para el 40 % de los infectados. | nuevo `infected_gait.gd`; `data/enemies/*.tres` (`gait_weights`); `infected.gd` (enganche) | Prueba: dos del mismo tipo en la misma sala tienen perfil o fase distintos. Captura con `tools/capture_gait.gd` de los 4 perfiles en 3 modelos. Costo: < 0,1 ms por infectado (medir con 6). | Medio: que choque con la cojera de Z13 (sumar, no pisar) y con el retarget de Z4. |
| **E3 — Oído y Leo** | 12 (`Infected.hear`, llamado desde `player_combat.gd`) y 11 (`leo.gd`: `lying` lejos = mirar sin bufar; grupo `leo_threats`). | `infected.gd` (método corto), `player_combat.gd`, `leo.gd` | `enemies_test`: un disparo a 10 m despierta a un IDLE y levanta a un LYING; a 14 m no. `smoke_test`: Leo no bufa ante un LYING a 3 m. | Bajo. |
| **— APK de desarrollo para Chris** (zombis y choques) | | | Chris prueba en el Redmi 13C. | |
| **E4 — Motor de atmósfera** | K1, K2, K3, K4 y K5 + `StoryBeat.shout_only` + `voice_door.turned_flag`. Helpers en `roomkit.py`: `k.light_fx`, `k.sound_cue`, `k.door_rattle`, `k.silhouette`. **Coordinar con S3:** si G2 ya existe, K1 escribe en su shader; si no, K1 crea el `ColorRect` mínimo y G2 lo absorbe después. | `levels/kit/room_light_fx.gd`, `sound_cue.gd`, `interact/door_rattle.gd`, `fleeing_survivor.gd`, `systems/audio_director.gd`, `levels/kit/room.gd`, `story_beat.gd`, `voice_door.gd`, `roomkit.py` | `systems_test`: el apagón con bandera deja la exposición en < 0,1 y la restaura; `SoundCue` suena una vez y no se repite al volver a entrar; `hush` deja la música a −60 dB y `tension` la reanuda; la silueta no está en el grupo `enemies` ni la borra `Scene.save`. Medir el pase de pantalla (< 0,5 ms en escritorio con `opengl3`). | Medio: el pase de pantalla en Android. Debe poder apagarse en GRÁFICOS («EFECTOS DE LUZ»). |
| **E5 — Colocación cap. 1** | La tabla del cap. 1 de §B, más N1 (frazada) y N4. | `platform.py`, `waiting_room.py`, `ticket_office.py`, `banos.py`, `service_corridor.py`, `oficina_jefe.py`, `sala_maquinas.py`, `cabina_senales.py`, `storeroom.py`, `south_platform.py` | Haiku: cada fila de la tabla existe en el `.tscn` con su bandera; `audit_progression` sin problemas; `audit_economy` cap. 1 con el mismo total de enemigos ±1; recorrido de `systems_test` intacto; capturas de la bodega durante el apagón y del andén sur con siluetas. | Medio: textos nuevos (teléfono, Raúl transformado, N2, N7). **Opus los aprueba antes**; ChatGPT revisa el habla (P22). |
| **E6 — Colocación cap. 2** | La tabla del cap. 2 de §B. | `derailed_train.py`, `wagon_interior.py`, `convoy_side.py`, `galpon_carga.py`, `pasarela_convoy.py`, `cuarto_drenaje.py`, `underpass.py`, `switch_house.py`, `sala_locomotora.py` | Igual que E5 + `chapter2_test` (`_ambushes`). | Medio: máx. 6 vivos en el vagón (las siluetas no cuentan como infectados, pero sí cuentan para el rendimiento). |
| **— APK de desarrollo** (suspenso) | | | Chris prueba. | |
| **E7 — Mapa** | M1: `_place` prueba 4 rotaciones (0/90/180/270) de la sala nueva para que `door_b.dir ≈ −door_a.dir` y rota `outline` y `map_doors` (se guarda `map_rotation`; `_locate_player` también rota la flecha). M2: `ZoneMapData.objectives` (lista `{until_flag, room, door_target, text}`); la primera sin cumplir se dibuja como un anillo que pulsa sobre la sala o puerta, con «OBJETIVO: …» bajo el título. Textos de objetivo aprobados por Opus (p. ej. «Buscar un arma», «Encontrar la llave del candado (bodega)», «Bajar a la vía por el andén sur»). M3: contar moribundos con `gives_item` sin hablar. M4: **precalcular** en `build_zone_maps.gd` la lista de «fuentes pendientes» de cada sala (`node_key` + tipo + bandera) y en ejecución mirar solo banderas (sin `instantiate`). M5: un símbolo para un solo sentido (flecha) y otro para trancada (barra), y la leyenda dice «Cerrada con llave» solo para llaves. M6: ícono de máquina de escribir y de «voz tras la puerta». | `tools/build_zone_maps.gd`, `data/zones/zone_map_data.gd`, `ui/inventory/zone_map_view.gd`, `zone_map_draw.gd`, `data/zones/station.tres` y `tracks.tres` (regenerados) | `systems_test` P12 (ninguna sala encimada) + prueba nueva: en la estación y las vías, ≥ 80 % de los pares de puertas de dos sentidos quedan unidos (distancia < 1,5 m y enfrentados). Abrir el mapa no instancia escenas (contar con `Engine.get_frames_drawn` o con un contador estático). Captura con `tools/capture_map.gd`. | Medio: la rotación puede encimar salas; ajustar con `map_offset_fix` donde haga falta. |
| **E8 — Notas** | N2, N6, N7 y N8 (texto aprobado por Opus, tal cual); anotar en el GDD la regla del tiempo de transformación. | `data/documents/*.tres`, `oficina_jefe.py`, `docs/GDD.md` | Haiku: cada texto aprobado aparece literal en su archivo; `export_probe.gd` sobre el APK. | Bajo. |
| **Después** | S4a pendiente (M2–M7), S3 (G4, G2 con exposición K1, G3, G5), G1 re-render (incluye `galpon_carga` y su puerta P2), APK de Google Play. | según `PLAN_MOVIMIENTO_GRAFICA.md` | | |

**Lista para Haiku en cada etapa:** (1) las pruebas terminan en `EXIT 0` y no hay «SCRIPT ERROR» en el log; (2) `audit_bounds` de
las salas tocadas, sin «se atraviesa» nuevo; (3) `audit_progression` y `audit_economy` sin avisos nuevos; (4) no cambió
ningún `.png` de `assets/backgrounds/` (`git diff --stat -- assets/backgrounds` vacío); (5) no se tocó `actors/player/player.gd`
(`git diff --stat` vacío para ese archivo); (6) cada fila de la tabla de §B que corresponda a la etapa existe en su `.tscn`.

---

## D. Bugs concretos

| # | Área | Archivo:línea | Bug | Arreglo sugerido |
|---|---|---|---|---|
| D1 | Puerta / spawn | `tools/level_gen/platform.py:194` | `from_south_platform` en (-5,0; 2,0); el portón `Gate` está en (6,55; 2,6) (`:175`). Isabella aparece a 11,6 m de la puerta que cruzó. | Spawn en (6,0; 0,05; 2,6), rotación y = −π/2 (mirando al oeste). |
| D2 | Zombis | `actors/enemies/infected.gd:163-164`, `:275-276` | Los infectados no se ven entre sí (máscara sin la capa 8): se apilan. | Separación suave en `infected_steering.gd` (E1). No agregar la capa 8 a la máscara: se trabarían en las puertas. |
| D3 | Zombis / paredes | `actors/enemies/infected.tscn` (radio 0,3), `infected_retarget.gd:13-14` | Las manos sobresalen ~0,3 m de la cápsula: atraviesan muros al empujar. | Guarda de brazos en E1 (rayo de 0,7 m; bajar los brazos o frenar). |
| D4 | Zombis | `actors/enemies/infected.gd:462` | En otro piso siguen avanzando contra el muro. | Con `not same_level` y distancia horizontal < 3 m: quieto, mirando hacia arriba, gruñendo. |
| D5 | Zombis / emboscada | `tools/level_gen/storeroom.py:74-76` contra `:92-93` | 4 emboscadores alrededor del spawn de llegada; con la bandera puesta empiezan en CHASE. | Moverlos a ≥1,5 m (junto a la puerta, del lado del pasillo: x≈-3,0, z≈-0,2 a 0,4) o usar otro spawn si `_BURST`. |
| D6 | Zombis / emboscada | `actors/enemies/infected.gd:268-281` | Aparecen a la vista y sin revisar si Isabella está encima. | Esperar a estar fuera de cámara (máx. 1 s) y a que Isabella esté a ≥ 1 m; apagón (K1) en los estallidos. |
| D7 | Colisión / escalera | `tools/level_gen/vertical.py:46`, `:54`; `tools/level_gen/horde_spots.json` («galpon_carga»: [-2.2,-1.9]) | La escalera se ve maciza pero solo tiene una rampa: `Horde0` aparece dentro y se puede caminar bajo el tramo alto. | Una caja sólida bajo la escalera (del piso hasta la rampa, en el tramo de más de 1,6 m), o cerrar con barandas. Sacar el punto de `horde_spots.json` y volver a correr `plan_hordes`. Revisar también `sala_locomotora` (usa `vertical.stairs`). |
| D8 | Gente que huye | `tools/level_gen/service_corridor.py:66-71` | Hernán atraviesa al `Lying` (1,2; 0,25) y a Isabella. | Recorrido por el carril opuesto a Isabella (z = −0,65·signo(z de Isabella) al arrancar) que esquive al `Lying`; o mover el `Lying` a z = −0,7. |
| D9 | Puerta / historia | `tools/level_gen/service_corridor.py:67-69` contra `:33-35`, `:44` | Hernán entra por la puerta trancada desde este lado. | Entrada por `door_pasillo_banos` (-4,0; 1,0) con `door`, salida por `DoorToTicketOffice`; o `requires_flag="unlocked:station_latch_removed"`. |
| D10 | Historia | `tools/level_gen/storeroom.py:72-73` | «La barra del pasillo cede», pero la barra ya la quitó Isabella. | Texto N2 (aprobado por Opus). |
| D11 | Notas / ítem | `tools/level_gen/storeroom.py:56`, `data/weapons/shotgun.tres:13`, `actors/enemies/dying_survivor.gd:98-100` | «Quedan cinco cartuchos», pero se entrega con 6 en el cargador. | `gives_clip` en `dying_survivor` (Fuentes = 5). |
| D12 | Notas / escena | `tools/level_gen/storeroom.py:70` | Héctor está de pie mirando la pared; tres textos dicen que está tapado con una frazada. | Idea 3 (`lying` + frazada que respira). |
| D13 | Notas / escena | `tools/level_gen/platform.py:146-148` | La nota del andén habla de un hombre tirado que no está hasta tener la pistola. | Idea 5 (cadáver de decorado que desaparece). |
| D14 | Mapa | `data/zones/zone_map_data.gd:66-116` | No cuenta el ítem del moribundo: la bodega sale «Despejada» con la escopeta adentro (también el drenaje). | Pendiente si hay un nodo `Survivor` con `gives_item` y sin `dying_gave:<id>`. |
| D15 | Mapa / rendimiento | `data/zones/zone_map_data.gd:73-115` | Instancia todas las salas de la zona cada vez que se abre el mapa. | Precalcular las fuentes pendientes en `build_zone_maps.gd` (E7). |
| D16 | Mapa | `tools/build_zone_maps.gd:364-421` | Sin rotación: 13 de 15 pares de puertas de la estación y 8 de 11 de las vías no quedan pegados. | Probar 4 rotaciones por sala (E7). |
| D17 | Mapa | `data/zones/zone_map_data.gd:128-137`, `ui/inventory/zone_map_draw.gd:72-73`, `:116` | Las puertas de un solo sentido y las de bandera se dibujan con candado («con llave»). | Símbolos distintos y leyenda correcta. |
| D18 | Mapa | `ui/inventory/zone_map_view.gd` | Sin objetivo actual. | `ZoneMapData.objectives` (E7). |
| D19 | Puerta | `tools/level_gen/galpon_carga.py:19` | `ToWalkway` sin marco ni hoja (sala sin fondo). | `k.door_frame` en vivo en el entrepiso, o un vano con letrero; o esperar a G1 y revisar con captura. |
| D20 | Puerta (a verificar con captura) | `convoy_side.py:40`, `derailed_train.py:56`, `:63` | La puerta solo está en el fondo: confirmar que el punto de interacción calza con la hoja dibujada. | `tools/audit_doors.gd` + `capture_rooms.gd`. |
| D21 | Atmósfera | `levels/kit/flicker_light.gd` (10 salas) | Con fondo prerenderizado, el parpadeo solo oscurece a los personajes, no a la sala. | Reemplazar por K1 (exposición de pantalla) en ráfagas guionadas; dejar el parpadeo al azar solo en salas sin fondo, o bajarle la amplitud. |
| D22 | Leo | `actors/companion/leo.gd:296-307` | Bufa ante los `lying` y delata el susto. | Idea 11. |
| D23 | Generador | `tools/level_gen/south_platform.py:88-89` | Infectados en sala segura que `Scene.save` borra (código muerto). | Quitarlos. |
| D24 | Depuración | `ui/options/solucion_texto.gd:4` | La solución de prueba está desactualizada (fusil en el casillero, «Supply» sueltos). | Regenerar con `tools/make_solucion.py`. |
| D25 | Audio | `systems/audio_director.gd:62-71`, `:90-97` | Sin silencio ni golpe musical (lo pide `AUDIO_PLAN.md:69`). | K3. |

### Anexos (scratchpad)
- `scripts/doors_vs_map.py`: puertas de la escena contra `map_doors`.
- `scripts/door_spawn.py`: spawns de destino contra la puerta de vuelta.
- `scripts/map_links.py`: pares de puertas unidos en el plano.
- `scripts/door_frames.py`: puertas sin marco en vivo.
- `wt_opus/`: worktree de `origin/main` usado para leer (se puede borrar con `git worktree remove`).

---

## Notas de avance

### E0 (agente Sonnet) — bugs rápidos, hecho en `desarrollo` (commits locales, sin push)

**Hecho (todo por generador, sin tocar fondos ni `player.gd`):**
- **P1/D1** `platform.py`: `from_south_platform` ahora en (6,0; 0,05; 2,6) mirando al oeste, a 0,55 m del portón `Gate`.
- **C8/C9/N5/D8/D9** `service_corridor.py`: Hernán entra por la puerta de los baños (x=-4,0), con sonido `door`, y corre al andén por el extremo oeste. Ya no sale de la bodega trancada ni cruza a Isabella ni al `Lying` (x=1,2).
- **C6/D5** `storeroom.py`: `Ambush0-3` a (-3,0; 0,1), (-2,3; 0,1), (-1,6; 0,1), (-2,5; -0,5): todos a ≥1,5 m del punto de llegada desde el pasillo. En vez del «spawn alternativo si `_BURST`» (el motor no tiene spawn condicional) se separó a los emboscadores. Además `from_south_platform` de la bodega pasó de (1,7; -0,2) a (2,2; 0,6): estaba a 1,8 m del pestillo (el documento decía que ninguna llegada pasaba de 1,3 m; esta sí).
- **C5/D7** `vertical.stairs(..., fill=True)` (opcional, por defecto apagado: ninguna otra sala cambia) agrega colisión maciza invisible bajo la rampa. Solo `galpon_carga` lo usa. Se sacó (-2,2; -1,9) de `horde_spots.json`.
- **N2/D10** `storeroom.py`: «Un golpe contra la puerta del pasillo. Se abre de un empujón.» (la barra ya la quitó Isabella).
- **N3/D11** `dying_survivor.gd` nuevo `gives_clip` (-1 = lleno), `roomkit.dying(gives_clip=)`; Fuentes entrega la escopeta con 5 cartuchos en el cargador (también si ya hay otra arma equipada, vía `GameState.clips`).
- **N9/D23** `south_platform.py`: quitados `Feeding` y `Lying` (código muerto; el `.tscn` solo cambió la numeración de recursos).
- **M7/D24** `tools/make_solucion.py` ahora lista los moribundos que entregan ítem (Fuentes, Lucho); `solucion_texto.gd` regenerado (ya no pone el fusil en el casillero ni «recoge» en los bolsos).
- Prueba nueva `_check_e0` en `tests/levels_test.gd` (todas las salas): llegadas `from_*` a ≤1,6 m de una puerta, infectados vivos fuera de sólidos, emboscadas a ≥1,5 m de las llegadas, salas seguras sin infectados vivos, `gives_clip`, portón y Hernán.

**Omitido / falso:**
- N1 (Héctor bajo la frazada), N4, N6, N7: necesitan escena o texto nuevo (E5/E8). N8: solo GDD.
- `sala_locomotora` usa `vertical.stairs` sin `fill`: no se tocó (no hay horda ni emboscada bajo su escalera, a revisar con captura).
- Sin re-render pendiente en E0.

**Texto por aprobar (Opus):** N2 usa la propuesta del documento tal cual (se aplicó para que la frase sea verdadera). Alternativa mínima si no gusta: «Un crujido. La puerta del pasillo se abre de golpe.»

### Regresiones dev-7 (agente Opus)

Reporte de Chris tras el APK dev (6213582..faec566). Cada punto con su prueba permanente en `tests/` (corren en `tools/run_tests.sh`).

- **A. «No se puede entrar a la bodega».** Física y foco de todas las puertas de los caps. 1 y 2 están bien (`tests/doors_reach_test.gd` + `tests/room_reach.gd`: cápsula real, caminar hasta cada puerta, foco de ACCIÓN, pares de ida y vuelta, `lock_id`, atajos de un sentido, banderas). La causa: 15 llegadas quedan a 0,4 m de la puerta de vuelta (bodega desde el pasillo, pasillo desde la bodega, baños, sala de máquinas, vagón, drenaje…), dentro de la distancia en que ACCIÓN ignora hacia dónde mira Isabella; un toque guardado o doble al terminar el fundido la devolvía al tiro (pasillo ↔ bodega en bucle, reproducido de punta a punta). Arreglo: `SceneLoader.ARRIVAL_GUARD_MS` (0,8 s) — recién llegada, ninguna puerta responde (`Door.can_interact`). Sin mover llegadas (el `_check_e0` pide ≤1,6 m de una puerta). **Verificar:** entrar y salir de la bodega por el pasillo tocando ACCIÓN dos veces seguidas; quedarse 1 s quieta al llegar y ver que VOLVER aparece.
- **B. Tirones.** Medido con `tools/bench_infected.gd`: crear el primer infectado de cada modelo pasó de 75 a 170 ms (pesado: 64 → 121 ms) porque la biblioteca de animaciones creció (clips de vinish + su retarget, 203 → 312 KB) y se arma al entrar a la sala. En el teléfono ≈0,5–1 s de tirón al cargar una sala con un modelo nuevo. Arreglo: `actors/enemies/infected_library.gd` arma las bibliotecas en un hilo durante el splash (`precache_async`); con eso, crear un infectado ≈3 ms. El costo por cuadro de E1/E2 es pequeño (6 infectados: 0,15–0,24 ms; el andar E2, 0,05 ms). La biblioteca sigue compartida por modelo. **Verificar:** entrar a salas con infectados nuevos (andén, pasillo, bodega) sin congelones.
- **C. Cuelgue al leer el primer archivo.** NO REPRODUCIDO: con intros, Leo y toques reales, la primera nota del andén abre (cuadro máx. 7 ms) y cierra. `tests/lines_test.gd` pasa las 295 líneas de salas de los caps. 1–2 por la caja nueva (nombre y color) y abre/hojea/cierra los 44 documentos: la peor línea 0,18 ms. Hipótesis: era el tirón de B (carga en frío del primer infectado al llegar al andén justo cuando se abre la nota). **Verificar:** si vuelve a pasar, captura de la pantalla DIAG.
- **D. Arturo atraviesa la puerta cerrada.** La puerta de servicio del andén (`ServicePanel`, pieza viva) se ve en cámara y él desaparecía delante de ella. Arreglo: `levels/kit/runner_door.gd` + `exit_door` en `fleeing_survivor.gd` / `roomkit.add_runner`: la hoja se abre hacia el andén (~92°) con un hueco oscuro detrás, la cruza y se cierra; último punto en (-6,55; 0,5), pegado a la hoja. Generado con `platform.py` (sin tocar el fondo).
- **E. «No lo sigas» sin hecho.** El comentario de Leo salía 3 s después de la salida de Arturo aunque Isabella no lo hubiera visto, con un diálogo abierto o ya en la sala de espera (el subtítulo seguía en pantalla). Ahora solo si lo vio, sigue en el andén y no hay diálogo; el temporizador respeta la pausa y el subtítulo se corta al salir de la sala (`Dialogue.stop_shout`). Pistas de Leo del andén y la sala de espera revisadas: coinciden con sus banderas. Prueba: `tests/runners_test.gd`.
- **F. Zombis que se paran (cabina de señales, 4.ª sala).** Reproducido: el infectado del rincón norte quedaba tras la consola hasta 18 s quieto. Causas: (1) el rayo de esquive iba a 0,5 m y pasaba bajo el canto de la consola; (2) el giro grande de E2 lo dejaba parado hasta 1,3 s; (3) un rincón en «U» (estante de tubos + consola) del que el esquive local no sale. Arreglo: barrido de cápsula delgada en vez de rayo, avance de 40 % al girar fuerte (pausa solo la breve de E2), rodeo que alterna de lado si no sirvió y, si sigue atascado o 2 s sin acercarse, camino corto A* (`infected_path.gd`, grilla 0,25 m, solo cuando se atasca). Prueba `tests/chase_test.gd`: en CHASE nunca >1,0 s quieto con camino libre y llega a Isabella. **Verificar:** cabina de señales y andén: los infectados siempre avanzan salvo el grito y giros cortos.
