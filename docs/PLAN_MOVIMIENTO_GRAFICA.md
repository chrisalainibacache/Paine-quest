# Plan de movimiento y gráfica (Opus, diciembre) — encargos para los agentes

Complementa `docs/REVISION_CAP1_2_OPUS.md`. Se basa en el inventario medido por el agente Haiku H1
(animaciones, velocidades y estados; el resumen está en §0). Cada tarea dice **qué**, **dónde**, **valores** y
**cómo se comprueba**. Quien la ejecute **no cambia los valores sin medir**. Si un valor no sirve, anota la medición en §5.

Reglas comunes:
- Scripts de más de ~300 líneas se dividen. `infected.gd` ya es largo: la lógica nueva va en archivos nuevos (`infected_steering.gd`, `infected_motion.gd`).
- Rendimiento Android (Redmi 13C, Compatibility): nada por cuadro que pueda ir cada 0,1 s. Sin AnimationTree nuevo si basta el AnimationPlayer. Máximo 6 infectados vivos.
- Cada tarea trae una prueba en `tests/` o un criterio medible con una herramienta en `tools/`.
- Pruebas: `GODOT=… ./tools/run_tests.sh` (13 pruebas, 6 min; correr en segundo plano y esperar con `until grep -q "^EXIT" …`).

## 0. Estado actual (H1)
- **Isabella:** control relativo a la cámara. Camina a 1,5 m/s y trota a 2,5 m/s. Giro `lerp` a 10/s. Mezcla de animaciones de 0,12 s. **Sin root motion.**
  Velocidad de clip: Walk = v/1,0 y Jog = v/1,45, **sin verificar**. La velocidad toma la dirección nueva al instante mientras el modelo
  todavía gira, así que **se desliza de lado** unos 0,2–0,3 s. No hay giro rápido. Clips **sin usar**: Pistol_Idle, Pistol_Aim_Up/Down,
  PickUp_Table, Interact, Hit_Head, Sprint y Crouch_Idle (Isabella hoy corre con el clip `Sprint` a 3,8 m/s; Jog_Fwd se descartó: parecía esquiar).
- **Infectados:** **sin navegación** (línea recta + `move_and_slide`), así que se traban con los muebles. Giro con `lerp_angle`, que da un pico de
  unos 540°/s: se «clavan» mirando a Isabella. Variación solo de tinte y escala. El **rápido usa Walk acelerado**. Hay una sola muerte (Death01).
  Las vinish `zombie_*.glb` traen **Run, Scream, Bite, Attack, Death, Hit, Idle y Walk sin usar**.

---

## 1. Agente S4a (Sonnet) — Movimiento de Isabella
Archivos: `actors/player/player.gd`, `player_combat.gd`, `player_interaction.gd`. Herramienta nueva: `tools/measure_stride.gd`.

| # | Tarea | Valores | Comprobación |
|---|---|---|---|
| M1 | **Avanzar hacia donde mira el cuerpo, no hacia donde apunta el stick.** La velocidad sigue al `forward` del modelo y se escala por la alineación: `align = max(0, forward·input_dir)`, `speed *= lerp(0.25, 1.0, align*align)`. | Igual que hoy cuando el modelo ya está alineado. | Prueba: desde quieta, stick a 90° → en los primeros 0,15 s el desplazamiento lateral (perpendicular al modelo) es < 0,05 m. |
| M2 | **Giro rápido de 180°** (estilo RE3): si el ángulo entre el `forward` y el stick es > 135° y la velocidad < 1,0 m/s, gira en 0,22 s sin avanzar, con la mezcla Idle. | `QUICK_TURN_TIME = 0.22` | Prueba: stick hacia atrás desde quieta → a los 0,25 s el `forward` está a < 15° del stick y el avance fue < 0,1 m. |
| M3 | **Pies que no patinan:** `tools/measure_stride.gd` reproduce Walk y Jog y mide cuánto retrocede el pie de apoyo por ciclo en espacio del modelo (huesos LeftFoot/RightFoot, con `play()` + `pause()` + `seek()`). Da la «velocidad natural» de cada clip. Se reemplazan los divisores 1,0 y 1,45 por las medidas, como constantes con nombre. | Medido | El script imprime la velocidad natural. Deslizamiento con los valores nuevos < 10 %, anotado en §5. |
| M4 | **Pose armada en reposo:** con arma equipada y sin apuntar, `Pistol_Idle` en vez de `Idle`. Sin arma, `Idle`. | Mezcla 0,2 s | Prueba: con pistola, quieta 0,5 s → la animación actual es `Pistol_Idle`. |
| M5 | **Recoger con el cuerpo:** al tomar un pickup, `PickUp_Table` a velocidad 1,8× (≈0,46 s), mirando al objeto y con controles bloqueados solo ese tiempo. Las puertas **no** llevan animación (el juego tiene que ser rápido). | 1,8× | Prueba: tras recoger, los controles vuelven antes de 0,55 s. |
| M6 | **Apuntar arriba o abajo** (REEMPLAZADO el 24-12: el arma va al blanco, ver docs/ISABELLA.md)**:** según la altura del blanco respecto al pecho: > +0,9 m → `Pistol_Aim_Up`; < −0,6 m o blanco tumbado/arrastrándose → `Pistol_Aim_Down`; si no, Neutral. Mezcla 0,12 s. | | Prueba: con un infectado en estado `lying` a 2 m, la pose es Aim_Down. |
| M7 | **Golpes variados:** `Hit_Head` si el golpe viene de un ataque alto (rápido o Skull), si no `Hit_Chest`. | | Revisión visual con `tools/capture_gait.gd` o similar. |

No hacer: caminar apuntando, esquivar ni agacharse (fuera del género y de lo que pidió Chris).

## 2. Agente S4b (Sonnet) — Movimiento de los infectados
Archivos: `actors/enemies/infected.gd` (solo los enganches), **nuevos** `actors/enemies/infected_steering.gd` e `infected_motion.gd`,
`actors/enemies/infected_retarget.gd`, `tools/bake_infected_animations.gd`, `data/enemies/*.tres`.

| # | Tarea | Valores | Comprobación |
|---|---|---|---|
| Z1 | **HECHO (ver §5 «E1 / Z1»).** **No trabarse:** steering con 3 rayos (frente y ±35°, largo 1,2 m, capa 1 = mundo) **cada 0,1 s**. Si el frente choca, se desvía hacia el lado más libre. Si la velocidad real queda < 25 % de la pedida durante 0,6 s, hace un rodeo lateral de 0,8 s hacia el lado libre. | rayos cada 0,1 s | Herramienta nueva `tools/audit_chase.gd`: en `storeroom` y `convoy_side` pone a Isabella detrás de un mueble y a un infectado común del otro lado. Debe alcanzarla (< 1,2 m) en menos de 8 s en 5 posiciones distintas por sala. |
| Z2 | **HECHO con un desvío (ver §5 «E2»).** **Giro con velocidad angular constante** (`move_toward` del ángulo, no `lerp`): comunes 150°/s, rápido 300°/s, pesado 90°/s, Skull 120°/s. Campo nuevo `turn_deg_per_s` en `EnemyData`; el `turn_speed` viejo deja de usarse para girar. | tabla | Prueba: un infectado mirando al lado contrario tarda ≥ 1,1 s en girar 180° (común). |
| Z3 | **HECHO a medias (ver §5 «E2»: clip ±12 %, fase y perfil sí; avance ±10 %, trompicón y cojera del 30 % no, para no tocar velocidades).** **Cada uno camina distinto** (semilla estable = `hash(get_path())`): clip ±12 %, fase inicial al azar en el ciclo, avance ±10 % y **trompicón** (avance × (1 + 0,25·sin(fase del paso)), sincronizado con el clip). El 30 % **cojea**: avance −15 % y trompicón de 0,45. | | Prueba: dos infectados del mismo tipo en la misma sala tienen velocidad de clip distinta y fase distinta. |
| Z4 | **HECHO (ver §5 «Z4»).** **Clips nuevos desde vinish:** `bake_infected_animations.gd` agrega `Zombie_Run`, `Zombie_Scream`, `Zombie_Bite` y `Death02` desde `assets/…/vinish/zombie_*.glb` (retarget con el mapa de huesos que ya usa el proyecto). | | Capturas con `tools/capture_zombies.gd` de cada clip nuevo en los 3 modelos más usados, sin brazos torcidos. Si un clip no retargetea bien, **se descarta** y se anota en §5 (no se arregla a mano hueso por hueso). |
| Z5 | **Aviso al descubrir a Isabella** (IDLE/FEEDING → CHASE): `Zombie_Scream` 0,8 s, una vez por infectado, sin moverse. Los rápidos lo hacen en 0,4 s (clip a 2×). | | Prueba: el paso a CHASE pasa por el grito y luego se mueve. |
| Z6 | **El rápido corre de verdad:** en sus ráfagas usa `Zombie_Run` (velocidad de clip según M3 aplicado a Run) en vez de Walk acelerado. | | Revisión visual. |
| Z7 | **Reacción según el arma:** escopeta a < 3 m sin matar → `Hit_Knockback` + **derribo** (`LYING` 1,2 s → `RISING` con LayToIdle). Pistola → stagger como hoy. Rifle/metralleta → micro-stagger **cada 3 impactos**, no cada bala, para que no queden congelados. | | Prueba: escopeta a 2 m sobre un común con vida > daño → pasa por LYING y vuelve a CHASE. |
| Z8 | **Mordida de frente:** si Isabella está de frente a < 0,8 m, `Zombie_Bite` en vez de Scratch, con el mismo daño y el golpe al 45 %. | | Prueba de estado. |
| Z9 | **Muertes variadas:** Death01 o Death02 según la semilla. | | Revisión visual. |

**PRIORIDAD (reclamo de Chris tras probar: «se paran del piso como karatecas» y «que muestren más daño a las balas»). Hacer Z10–Z13 ANTES que Z1–Z9.**

| # | Tarea | Valores | Comprobación |
|---|---|---|---|
| Z10 | **Levantarse torpe, no de un salto.** Antes de levantarse, se queda tirado 0,6–1,4 s (según la semilla) con 2–3 espasmos (sacudidas de la cadera de ±4° hechas por código, sin clip nuevo). Después reproduce `LayToIdle` a **0,45×** (≈3,4 s) y se puede volver a derribar con un disparo durante los primeros 2/3. Los que se hacen los muertos (`lying` inicial) hacen lo mismo. Aplica también al derribo de Z7. | 0,45× | Prueba: desde que recibe el disparo hasta volver a CHASE pasan ≥ 3,5 s; un disparo durante RISING lo devuelve a LYING. |
| Z11 | **Heridas de bala visibles en el teléfono.** `InfectedGore.wound()` usa `Decal`, que **el renderer Compatibility no dibuja**: hoy las heridas no se ven en el celular. Reescribirla con el método del carabinero: proyección en `material_overlay` con un shader del estilo de `actors/enemies/corpse_blood.gdshader`, con hasta 8 heridas por infectado como uniforms (posición local al hueso más cercano y radio). Herida = agujero oscuro + chorreado hacia abajo. | máx. 8 | Captura con `--rendering-driver opengl3` (Compatibility) de un infectado con 3 impactos: se ven. |
| Z12 | **Chorro de sangre en cada impacto:** `GPUParticles3D` o `CPUParticles3D` con **un pool de 4 emisores por sala** (no uno por infectado), 12 partículas y 0,35 s, en el punto y la dirección del impacto. En la cabeza, más grande. | pool 4 | Captura del impacto. Sin caída de fps con 6 infectados disparados (medir en escritorio y anotar). |
| Z13 | **El daño se nota en el cuerpo:** con vida ≤ 50 %, el infectado pasa a «herido»: clip −20 %, trompicón de 0,4 y cojera (los valores de Z3). Un impacto en una pierna (punto de impacto < 0,6 m sobre los pies) lo hace cojear al tiro y lo frena 0,5 s. Un tiro en la cabeza que no mata lo echa hacia atrás con `Hit_Head` y lo deja tambaleando 0,8 s. | | Prueba: a la mitad de la vida, su velocidad de avance baja; un tiro en la pierna activa la cojera. |

No hacer: NavigationServer ni navmesh (costo y riesgo en Android para salas de 1–3 cámaras), ragdoll ni agarre con forcejeo.

## 3. Agente S3 (Sonnet) — Gráfica
Archivos: `actors/player/player_combat.gd` (efectos de disparo), escena nueva `ui/screen_fx/screen_fx.tscn` + `screen_fx.gdshader`,
`shaders/modern_surface.gdshader` (o el material de personajes que corresponda), `levels/kit/camera_zone.gd`, `systems/graphics_settings.gd`.

| # | Tarea | Valores | Comprobación |
|---|---|---|---|
| G4 | **Sensación de disparo.** Revisar primero qué existe en `player_combat.gd` y sumar solo lo que falte: luz `OmniLight3D` en la boca 0,05 s (energía 2,0, alcance 4 m), sacudida de la cámara fija con `h_offset`/`v_offset` (pistola 0,02 m / 0,06 s; escopeta 0,07 m / 0,14 s; metralleta 0,015 m por bala), pausa de impacto `Engine.time_scale = 0.05` durante 0,04 s **solo** al matar o con impacto de escopeta, y casquillos: 6 mallas pequeñas en pool que saltan en arco y desaparecen a los 1,5 s. | tabla | Prueba: tras disparar, `h_offset` vuelve a 0 y `time_scale` vuelve a 1 en < 0,2 s. Captura del destello. |
| G2 | **Look de cine:** `CanvasLayer` entre el mundo y el HUD, con un `ColorRect` y un shader en un solo pase: grano animado (0,035), viñeta (0,35), tinte de sombras y luces, y saturación. Paletas: estación (sombras azul frío, luces sodio), vías (luces naranja de fuego), casa de cambios (gris de amanecer). Se eligen por la carpeta de la sala (`station/`, `tracks/`) y por excepción en `switch_house`. Interruptor «EFECTO CINE» en GRÁFICOS, encendido por defecto. | | Medición en escritorio (`--rendering-driver opengl3`, 1600×720): costo del pase < 0,5 ms por cuadro (anotar en §5). Capturas con y sin efecto en `platform` y `derailed_train`. |
| G3 | **Isabella legible en lo oscuro:** término de borde (rim) en el shader de personajes: `pow(1 - dot(N, V), 3) * rim_color * 0.35`. `rim_color` lo da la zona de cámara activa (export nuevo en `camera_zone.gd`, por defecto azul frío 0.55, 0.65, 0.9). Sin luces nuevas. | | Capturas antes y después en `storeroom` y `underpass`. |
| G5 | **Objetos legibles:** los bolsos de munición (O9, los hace S2) usan el destello que ya existe en los pickups (`Pickup.FLASH_PERIOD`). Revisar las puertas que marca `tools/audit_doors.gd` en los capítulos 1 y 2 y dibujar marco en `Interactables` donde de verdad no se vea. | | Capturas. |
| G1 | **Al final de todo:** re-render de `banos`, `storeroom`, `track_north` y `wagon_interior`, más todas las salas que S1, S2 o S4 hayan cambiado en geometría prerenderizada, y primer fondo de `galpon_carga`. Con `tools/prerender/run_all.sh`. Ese script hace `git commit` sin filtrar rutas: **antes de lanzarlo, no puede quedar nada staged**. | | `check_bg.py` OK y capturas. |

## 3b. Agente S5 (Sonnet) — Mordidos que hablan («moribundos»), gente que huye y milicia

Pedido de Chris: 2 o 3 personas mordidas que todavía son gente. Hablan con Isabella como cualquier persona y mueren.
Un rato después se levantan como infectados. **Va después de S4b**, porque se levantan con la caída torpe de Z10.

**Nombre:** en el juego ya no hay «carabineros». Se dice **milicia** («miliciano», «sargento de la milicia»), y el parche del uniforme dice `MILICIA` (Opus ya lo cambió en `corpse_gear.gd`).
Cambiar todo texto que se ve en pantalla: `display_name` de `corpse_carabinero.tres` → «Miliciano», exámenes, pistas de Leo, notas y `ui/options/solucion_texto.gd`.
Los ids internos (`corpse_carabinero`, `carabinero_notebook`, nombres de nodos) **se quedan como están**, para no romper partidas guardadas ni pruebas.

### Motor
- Nuevo `start_state = "dying"` en `infected.gd`. Mientras está así:
  - no ataca, no persigue y no recibe daño (sin hurtbox);
  - su IA está apagada y los demás infectados lo ignoran;
  - respira: el pecho sube y baja a 0,35 Hz, de forma sutil;
  - cada 6–10 s tose (reutilizar un audio existente con el pitch más alto);
  - tiene la piel más gris y la herida visible (Z11).
- La lógica va en un componente aparte: `actors/enemies/dying_survivor.gd`, hijo del infectado, como los otros `*_kit.gd`. `infected.gd` ya pasa de 600 líneas: ahí solo se agrega el estado y un método público `turn()`, que hace la caída torpe de Z10, gruñe y lo pone en `CHASE`.
- La interacción (prompt **HABLAR**) dice `lines` con `Dialogue.say` y bloquea a Isabella como `voice_door`. Después hace esto:
  1. entrega `gives_item` (si hay) y marca `gives_flag`;
  2. dice `death_lines`;
  3. la cabeza cae hacia adelante en 1,5 s;
  4. marca `talked:<id>`;
  5. empieza a contar `rise_after_s`.
- Al terminar ese tiempo, o al activarse `rise_flag`, llama a `turn()`. **`rise_flag` solo cuenta si ya habló.** Si no ha hablado, sigue vivo aunque estalle la emboscada, porque nunca se puede perder el arma que entrega.
- Al volver a cargar la sala:
  - si tiene `talked:<id>` y no está muerto (ya pasó el tiempo), aparece como infectado en `lying` (se hace el muerto y se levanta al acercarse);
  - si no habló, sigue moribundo, sin apuro.
- Nunca en salas seguras (con máquina de escribir): `Scene.save` borra los infectados vivos.
- `roomkit.py`: `k.dying(name, pos, yaw, kind, pose, survivor_id, lines, death_lines, gives_item="", gives_amount=0, gives_flag="", rise_after_s=20.0, rise_flag="")`. La pista de Leo va aparte con `hide_if="talked:<id>"`.
- Pruebas en `enemies_test.gd`:
  - no recibe daño antes de hablar;
  - hablar entrega el ítem una sola vez;
  - `rise_flag` sin haber hablado no lo levanta;
  - con haber hablado, se levanta y persigue;
  - al recargar la sala aparece en `lying`.

### Los tres (textos finales, tal cual)

**1. Cabo Fuentes — bodega (`storeroom.py`, capítulo 1).** Reemplaza al cadáver `Carabinero` y a `CorpseShotgun`. Usa el mismo modelo y el mismo equipo, con el parche MILICIA, en pose `sit_wall`.
`gives_item="shotgun"`, `gives_flag="found:shotgun"` (mismo flag de hoy: no cambia la progresión). `rise_flag` = bandera del cajón (`_BURST`) y `rise_after_s=25`. Se quitan los exámenes `CarabineroLook` y el `look_text` del cuerpo.
```
(Un hombre de uniforme, sentado contra la pared. Respira con un silbido. Tiene el cuello envuelto en un trapo rojo.)
Fuentes: No se acerque tanto, señorita. Me mordieron subiendo al andén.
Fuentes: A mí ya no me miran. Saben que soy de ellos.
Fuentes: El sargento Rojas se quedó en el tren volcado, con los heridos. Si lo ve… dígale que llegué a Paine.
Fuentes: Tome la escopeta. Quedan cinco cartuchos.
Fuentes: Y si me levanto, no me hable. A la cabeza.
```
`death_lines`:
```
Isabella: ¿Cabo?
No contesta. El pecho ya no se mueve.
Leo: Aléjate de él, Isabella. Ahora.
```
Pista de Leo junto a él: `Leo: Huele a sangre fresca. Ese hombre todavía respira.` / `Leo: Háblale. Y cuando se calle, aléjate.`
`LeoKey`, tercera línea: `Leo: Registra el cajón de la mesa: ahí está la llave del candado. Y el hombre del rincón todavía respira.`

Libreta del cabo (`carabinero_notebook.tres`). La línea de tiempo pasa a la noche, porque llega vivo poco antes que Isabella:
```
Viernes, 6:50. Llamado del tren 6:30: incidente en el coche 3. Salimos de Buin a pie por la vía, el sargento Rojas y yo.

8:20. El tren está volcado en el desvío, antes de Linderos. Nos quedamos con los heridos todo el día. No llegó nadie.
```
```
22:30. Rojas me mandó a Paine a pedir ayuda.

Algo me siguió por la vía. Alto. Mucho más alto que un hombre. No corría. Cada vez que me daba vuelta estaba un poco más cerca.
```
```
Uno me mordió subiendo al andén. Llegué a la bodega. Aquí hay un guardia tapado con una frazada. No se mueve.

Me quedan cinco cartuchos.

— Cabo Fuentes, Milicia de Buin
```
Diario de Raúl (`stationmaster_diary.tres`): la página 1 no cambia. La página 2:
```
En la noche llegó un miliciano desde la vía, mordido en el cuello. Se sentó en el suelo de la bodega, abrazado a su escopeta, y no quiso que lo tocáramos.

Le puse candado a la reja de la rampa para que no suban más desde la vía. La llave está en el cajón de esta mesa.
```
Página 3 (la última frase cambia):
```
Don Héctor se está moviendo debajo de la frazada.

Le hablo y no contesta. Se le oyen los dientes.

Si alguien lee esto: el miliciano tiene una escopeta. Pídasela mientras pueda hablar. La llave está en el cajón. Yo no alcan

(La letra se corta. Una raya de lápiz cruza la hoja hasta el borde.)
```

**2. Sargento Rojas — coche de pasajeros (`wagon_interior.py`, capítulo 2).** Reemplaza al cadáver `Seated` y al examen `RojasLook` de S2. Lleva el modelo de miliciano, sentado.
No entrega nada: el Mauser sigue en el portaequipaje. `rise_flag` = bandera del estuche (estallido 1), así que se levanta junto con los de las ventanas. `rise_after_s=40`.
```
(Un sargento de la milicia, sentado en un asiento del coche. Tiene la mano vendada y negra hasta el codo.)
Rojas: ¿Usted viene de Paine? ¿Llegó Fuentes?
Isabella: Llegó, sargento. Llegó.
Rojas: Bien… Mi Mauser está arriba, en el portaequipaje. Lléveselo. Usa las mismas balas que su pistola.
Rojas: Lo alto que siguió a Fuentes anda por el patio del desvío. No lo enfrente. Corra.
```
`death_lines`:
```
Rojas cierra los ojos. Por un momento parece dormido.
Leo: Toma el arma, Isabella. Rápido.
```
`LeoMauser`, primera línea: `Leo: El sargento dejó su arma arriba, en el portaequipaje.`

**3. Don Lucho, guardavías — cuarto de drenaje (`cuarto_drenaje.py`, capítulo 2).** Está tendido junto a la escotilla, con chaleco naranjo (modelo de infectado civil con tinte naranjo en el torso; si no se puede, uno civil sin tinte).
`gives_item` = munición 9 mm, 15 balas (ítem de munición que ya exista). `rise_after_s=8`: se levanta casi al tiro y hay pelea antes de bajar.
Antes, revisar que `cuarto_drenaje` **no** sea sala segura. Si lo es, ponerlo en la sala anterior del recorrido y anotarlo en §5.
```
(Un hombre con chaleco naranjo de la vía, tendido junto a la escotilla. Se aprieta una pierna mordida.)
Lucho: No baje todavía, niña. Escuche.
Lucho: Abajo, en el paso, se cortó la luz. Arriba camina algo grande. Usted corra derecho y no pare.
Lucho: En mi bolso quedan balas. Lléveselas. Yo ya no las voy a ocupar.
```
`death_lines`:
```
Don Lucho suelta la pierna. Se queda mirando el techo.
Leo: Isabella… se está moviendo de nuevo.
```
La pista de Leo de §3.2-E («…y a alguien que no alcanzó a salir») se queda: ahora habla de él.

### Gente viva que huye (pedido de Chris)
Hay personas vivas que cruzan corriendo, le gritan algo a Isabella y se pierden de vista. Más adelante se las encuentra muertas.
Dan suspenso sin frenar el juego: **nunca bloquean a Isabella**. Los textos salen como subtítulos que no detienen la acción.

**Motor:** `levels/kit/fleeing_survivor.gd`, con su helper `k.runner(name, kind, points, lines, trigger_flag, once_flag, after_sfx="", after_lines=[], chaser_flag="")`.
- **Disparo:** espera `trigger_flag` (zona `flag_zone.gd` o una bandera de progreso) y aparece en `points[0]`.
- **Recorrido:** corre a 4,5 m/s por los puntos con la animación Run de Z4 (si no está, Walk a 1,8x) y gira rápido. No choca con Isabella: capa 0 y máscara 1.
- **Gritos:** al aparecer dice `lines` con `Dialogue.say` en modo que no bloquea. Si `Dialogue` no lo tiene, agrega `Dialogue.shout(lines)`, que se muestra abajo 2,2 s por línea y no pausa.
- **Salida:** al llegar al último punto, que siempre queda fuera de cámara (detrás de una puerta, en la boca de un túnel o en la oscuridad), desaparece. Marca `once_flag`, suena `after_sfx` (grito lejano) 3 s después y, si las hay, dice `after_lines`.
- **Perseguidor:** si `chaser_flag` no está vacío, al salir marca esa bandera. Así un infectado con `appear_flag` sale detrás por el mismo camino y persigue a Isabella.
- **Aspecto:** son personas vivas, nada de infectado:
  - modelo civil de `assets/characters/infected/` con piel normal, sin ojos lechosos, sin heridas ni tinte gris;
  - un color de ropa propio por persona;
  - si los modelos de infectado no sirven, usa `assets/characters/animations/ual_humanoid.glb` con material de ropa.
- **Seguridad:** pueden pasar por salas seguras, porque no son infectados. Que `Scene.save` no los borre ni los guarde vivos.
- **Prueba** en `systems_test.gd`: corre, desaparece, marca `once_flag`, no vuelve al recargar y no bloquea el control.

**Los que huyen y dónde aparecen muertos (textos finales):**

| Quién | Dónde huye | Qué grita | Dónde se le encuentra después |
|---|---|---|---|
| **Don Arturo**, terno gris y maletín | `platform` (andén norte), apenas Isabella baja al andén (zona al lado del inicio, una vez). Sale de la sala de espera y se mete al túnel norte. | `¡Sal de aquí, niña! ¡Vienen por la vía, son un montón!` — `after_sfx` grito lejano, `after_lines`: `Leo: No lo sigas, Isabella. Ese grito ya no era de él.` | Capítulo 2, `track_north`: cadáver boca abajo entre los durmientes, con maletín. Examen: `Un hombre de terno, boca abajo entre los durmientes. Todavía aprieta un maletín.` / `Es el que gritó en el andén. Corrió hacia el lado equivocado.` |
| **Hernán**, chaqueta de trabajo | `service_corridor`, requiere `found:pistol`. Sale de la puerta del fondo y corre hacia el andén. | `¿Vio a una mujer de abrigo rojo? ¡Es mi esposa! ¡Venía en el tren de las 6:30!` / `¡Tengo que encontrarla!` / `Isabella: ¡Espere! ¡Por ahí no!` | Capítulo 2, `derailed_train`, junto al coche (ver abajo). |
| **Una muchacha** con uniforme escolar | `convoy_side` (lateral del convoy), zona a la mitad de la sala. Corre hacia Paine, en sentido contrario a Isabella. | `¡No vayas a Buin! ¡Allá los juntan a todos en el andén!` / `¡No dejes que te muerdan! ¡No dejes que te—!` — `after_lines`: `Leo: Venía de Buin. Corría como si algo la siguiera.` — `chaser_flag`: 2 s después pasa **un infectado rápido** (`appear_flag`) por el mismo camino y va por Isabella. | No se ve en los capítulos 1 y 2. Opus la deja para el capítulo 3 (lista del tren sanitario: «Muchacha sin identificar, uniforme del Liceo de Buin»), a escribir cuando se retome el capítulo 3. |

**Escena de Hernán en `derailed_train`** (junto a la puerta del coche):
- **Cadáver de Hernán** (`state="corpse"`, misma chaqueta y color que cuando huyó). Examen: `El hombre del pasillo de servicio. Tiene una mordida en el cuello y una foto en la mano: él y una mujer de abrigo rojo.` / `Leo: La encontró, Isabella.`
- **Celular** en el suelo, entre los dos (examen, no se recoge): `Un celular con la pantalla trizada. 37 llamadas perdidas: HERNÁN.`
- **La esposa**: infectada con abrigo rojo (tinte rojo en el torso), en `state="lying"`, a 2 m del celular. Se hace la muerta y se levanta cuando Isabella se acerca a leer el celular.

**Ritmo:** con esto, cada capítulo tiene señales vivas además de las notas. Capítulo 1: Arturo como señal y Hernán como amenaza. Capítulo 2: la muchacha más el infectado rápido como amenaza, y la escena de Hernán como golpe de terror. No agregar más: el juego tiene que seguir siendo rápido.

### Comprobación
- Las 3 pruebas nuevas, `run_tests.sh` completo y `audit_progression.py` sin problemas: la escopeta sigue saliendo en el capítulo 1.
- Prueba de la gente que huye. Capturas de Arturo y de la muchacha a mitad de la carrera: deben verse vivos, no infectados.
- Capturas con `tools/capture_rooms.gd` de los tres antes de hablar. Deben verse como personas: sentados o tendidos, sin ojos lechosos en Fuentes y Rojas (los ojos lechosos solo después de `turn()`).
- `grep -ri carabiner` sobre los textos visibles (`data/`, `tools/level_gen/`, `ui/`) debe quedar sin resultados en lo que se muestra en pantalla.
- Anotar en GDD §2 los moribundos y el cambio a milicia.

## 4. Orden y verificación
1. S1 (motor + cap. 1, ya en curso) → **H** verifica.
2. S2 (cap. 2 + física + bolsos) → **H** verifica.
3. S4b (infectados, Z10–Z13 primero) → S5 (moribundos y milicia) → **H** verifica → **APK para Chris**.
4. S4a (Isabella) → **H** verifica (pruebas, `audit_chase`, `audit_bounds`).
5. S3 (G4, G2, G3, G5) → **H** verifica → G1 (render, tiempo de máquina) → APK.
5. Opus revisa capturas de cada etapa y decide. Chris prueba en el teléfono el APK de cada etapa grande (después de 2, de 3 y de 4).

Los agentes trabajan **de a uno** en el mismo checkout: comparten generadores, `infected.gd`, Godot y las pruebas de 6 minutos.
Haiku puede trabajar en paralelo **solo** si lo que hace es de lectura.

## 5. Notas de ejecución (cada agente anota aquí mediciones y desvíos)

### S4b (Sonnet, diciembre) — Z10 a Z13 hechos; Z1 a Z9 pendientes
Commits: Z10 `6c2ec8d`, Z11 `f76f4bd`, Z12 `eef0219`, Z13 `88fcafa` (más la nota final). Pruebas nuevas en `tests/enemies_test.gd`
(`_rise_clumsy`, `_wounds_cap`, `_blood_pool`, `_hurt_state`); `run_tests.sh` terminó en EXIT 0 antes de cada commit (una corrida de Z11 falló en
`systems_test` P12 por cambios ajenos sin commitear en `data/zones` y `ui/inventory`; en la corrida siguiente ya pasaba).
- **Z10 (`infected_rise.gd`):** RISING = tirado `delay` (0,6–1,4 s según `hash(get_path())`) con 2–3 espasmos de cadera de ±4° (hueso `Hips`, por código) y luego
  `LayToIdle` a 0,45× (el clip dura 1,53 s → 3,41 s; total medido desde el disparo hasta CHASE: 4,38 s con delay 1,15). Un disparo mientras está tirado o en los primeros
  2/3 del clip lo vuelve a LYING y queda 1,2 s tirado (`_lie_hold`); un disparo estando LYING con `_lie_hold` activo no lo despierta. Sirve tal cual para el derribo de Z7.
  `turn()` de S5 puede hacer `_enter(State.RISING)` desde LYING (no hace falta tocar nada más).
- **Z11 (`infected_wounds.gd` + `infected_wound.gdshader`):** shader propio (agujero oscuro, borde de sangre irregular y chorreado hacia abajo, procedural, sin texturas), máx. 8 por infectado.
  Se engancha como `next_pass` del overlay de sangre que ya pone `InfectedGore.dress` (el `material_overlay` es uno solo por malla). Las heridas siguen al hueso: se recalculan a 20 Hz
  solo mientras hay heridas y el cuerpo está visible; muerto y quieto (4 s) se apagan. Verificado con `--rendering-driver opengl3` (capturas abajo). Ya no hay `Decal`.
  Las texturas `wound_*.png` quedaron sin uso (no las borré).
- **Z12 (`BloodBurst.spurt`):** pool de 4 `CPUParticles3D` colgados de la sala (meta `blood_pool` del padre del infectado), 12 partículas, 0,35 s; en la cabeza más rápido y más grande.
  Con 6 infectados disparados a la vez solo hay 4 chorros (así es el pool). `BloodBurst.spawn` queda para el desmembramiento y los objetos arrojados.
- **Z13 (`infected_hurt.gd`):** `health*2 <= data.health` → herido (clip ×0,8, avance ×0,85, trompicón 0,4 con `sin` de la fase del clip: 2 pasos por ciclo). Pierna = impacto a < 0,6 m de los pies
  estando de pie: cojera, trompicón 0,45 y freno ×0,25 durante 0,5 s. Cabeza = > 1,45 m: fuerza STAGGER con `Hit_Head` (aunque no caiga el azar del stagger), más 0,8 s de tambaleo (`_daze_hold`)
  y balanceo del modelo en Z. Skull (jefe) queda exento. Medido en la prueba: 4 s de persecución, sano 3,01 m vs herido 2,56 m (−15 %).
- **Costo (escritorio, llvmpipe, 1600×720):** 18 tiros (6 infectados × 3) = 18,5 ms en total (≈1 ms por tiro, incluye la búsqueda del hueso y el primer refresco). Tiempo de cuadro con software
  rendering: 96 ms antes de la ráfaga, 106 ms durante (+10 %); no es representativo del teléfono, medir en el Redmi 13C. Nada por cuadro asigna memoria salvo el refresco de 3 arreglos pequeños a 20 Hz por infectado herido.
- **Capturas:** `/tmp/claude-0/-home-user/701dc0e9-18a3-556a-8004-4ee670e89427/scratchpad/s4b_heridas.png` (heridas con tiros al pecho, 5 tipos), `.../s4b_heridas_6.png` y `.../s4b_chorros.png`
  (6 infectados con ráfaga, herramienta nueva `tools/capture_hurt.gd`).
- **Lo que no calzó:** `Infected.State` y el orden de `_enter` no cambiaron; pero el trompicón usa la posición del clip de caminar, y con el «rápido» (Walk acelerado) la fase se ve distinta.
  En las pruebas hay que usar una arena lejos (`ORIGIN`) porque las pruebas anteriores dejan muros y suelos en `stage` que empujaban a los infectados.
- **Pendiente (no alcancé):** Z1 (steering y `tools/audit_chase.gd`), Z2 a Z9 (giro constante, andar distinto, clips nuevos de vinish con `bake_infected_animations.gd`, grito, Run, reacción por arma, mordida, muertes). Z7 puede reutilizar RISING y `_lie_hold` tal cual. (Después: Z7 hecho solo para escopeta, ver S7; Z4, Z5, Z6, Z8 y Z9 hechos en §5 «Z4».)


### S5 (Sonnet, diciembre) — moribundos que hablan, gente que huye, milicia
- **Hecho** (commits 9bbb1b2, 6dea2aa, 7902a54, fdbc0a7, 3f094a6 y el de docs):
  - Motor: `start_state="dying"` + `dying_survivor.gd` + `Infected.turn()` + `k.dying(...)`, con 14 comprobaciones en `enemies_test.gd`. Poses nuevas `sit_seat` y `prone`.
  - Fuentes (bodega, escopeta con `found:shotgun`), Rojas (vagón) y don Lucho (drenaje; no es sala segura). Libreta, diario de Raúl y bitácora pasan a «milicia»; el GDD también.
  - Gente que huye: `levels/kit/fleeing_survivor.gd`, `k.runner`, `Dialogue.shout` (subtítulo sin pausa). Arturo, Hernán y la muchacha (con infectado rápido detrás). Cadáver de Arturo (`track_north`) y escena de Hernán con teléfono y esposa (`derailed_train`). Prueba «huye:» en `systems_test.gd`.
  - `audit_progression.py` reconoce `chaser_flag`/`once_flag`: PROBLEMAS: 0. `run_tests.sh`: EXIT 0, 13 suites OK.
  - Extra: `Sfx.play` acepta `pitch`; `cloth_tint.gd`; modelos `infected_office/laborer/woman`.
- **No calzó / pendiente:**
  - Falta el clip Z4 `Zombie_Run`: el corredor usa «Sprint» de UAL retargeteado en ejecución; se mueve por posición, sin colisión.
  - Los modelos vinish traen sangre y rostro de zombi en la textura; se apagan textura, normal y color de vértice, pero las caras siguen algo rígidas y la ropa de la muchacha viene rota (descalza). Lucho se sigue viendo zombi-ish.
  - Tras `turn()` los ojos del modelo carabinero (textura única) no quedan lechosos.
  - Hernán parte del extremo este del pasillo (su puerta con barra). La muchacha no aparece muerta en cap. 1–2 (queda para el cap. 3).
  - `tools/capture_corpse_closeup.gd` quedó obsoleto (usa CorpseShotgun); `solucion_texto.gd` solo se parchó para Fuentes (Rojas y Lucho sin entrada).
  - Los dos primeros commits corrieron las pruebas una sola vez para los bloques 1–3; el de 9bbb1b2 tiene el trailer pegado al asunto.
- **Re-render:** no se tocó geometría estática (solo `Enemies`/`Interactables`), no hace falta.
- **Capturas** (`/tmp/claude-0/-home-user/701dc0e9-18a3-556a-8004-4ee670e89427/scratchpad/`): `s5_fuentes_antes.png`, `s5_fuentes_muerto.png`, `s5_rojas_antes.png`, `s5_lucho_antes.png`, `s5_arturo_carrera.png`, `s5_arturo_cara.png`, `s5_muchacha_t1.4.png`, `s5_muchacha_t2.0.png`, `s5_muchacha_t2.6.png`, `s5_hernan_carrera.png`, `s5_arturo_cadaver.png`, `s5_hernan_cadaver.png`.

### S7 (Sonnet, diciembre) — gente que huye, trote de Isabella y escopeta
- **Medición** (`tools/measure_stride.gd`: retroceso del pie de apoyo por segundo, en el espacio del modelo): Walk 0,85 m/s (la constante del juego dice 1,0), Jog de Mixamo 0,83 (no sirve de referencia), **Jog_Fwd 2,44 m/s**, **Sprint 3,16 m/s** en Isabella; Sprint reasignado a los vinish: woman 2,79, nurse 2,82, office_worker 2,88, prisoner 2,93, soldier 2,98, brute 3,42. El clip «Run» de los vinish mide 1,17 m/s (carrera de zombi, descartado). Uso: `godot --headless -s res://tools/measure_stride.gd -- cony Walk Jog_Fwd Sprint` o `-- ual:woman Sprint`.
- **Isabella (B):** clip `Sprint` a 3,8 m/s (Jog_Fwd se descartó: parecía esquiar; la elección inicial fue Jog_Fwd con `JOG_SPEED` 2,7 m/s y el clip a 1,1×, antes el Jog de Mixamo iba a 1,72×); en «Peligro» el clip no baja de 0,8×. Mezcla 0,12 s y aceleración sin cambios. **M1 hecho:** la velocidad sigue al frente del cuerpo y se escala por la alineación (0,25 a 1,0). Pruebas en `smoke_test.gd`. Walk queda como estaba: a 1,5 m/s va a 1,5× según la constante, pero la medición da 0,85 m/s natural; si Chris la ve «apurada» al caminar, bajar `WALK_SPEED` a ~1,1 o medir mejor.
- **Corredores (A):** Sprint a 1,1× con `speed` = natural del modelo × 1,1 (3,1 a 3,8 m/s; no llega a 3,5–4,5 en todos porque con el clip a 1,1× los pies patinarían: es el largo de paso del clip). Entrada y salida por puerta con sonido (`entry_sfx`/`exit_sfx`) o fuera de cámara, espera hasta 3 s a que no se vea, gritos al entrar en pantalla o a mitad del recorrido, giro ≤ 360°/s. Recorridos corregidos: Arturo ahora entra por la sala de espera y sale por la puerta de servicio (antes cruzaba la reja del borde), Hernán sale por la puerta oeste, la muchacha entra al coche por el estribo. Prueba nueva en `levels_test.gd` (cápsula de 0,3 m con `cast_motion`). La cabeza de Isabella hacia quien grita **no** se hizo: no existe esa función. Captura: `tools/capture_runner.gd` (`s7_runner_sprint.png`, `s7_isabella_Jog_Fwd.png`).
- **Escopeta (C / Z7):** hecho solo para escopeta (derribo y reacción por perdigones; ver GDD). Pistola sigue con el stagger de siempre y el micro-stagger cada 3 impactos de rifle/metralleta quedó pendiente. Los perdigones no existían como tales: se agregó `WeaponData.pellets` (8) y `pellets_at()`. Prueba en `enemies_test.gd`.
- **Pendiente / aviso:** el árbol de trabajo tenía cambios ajenos (pasos por piso, Leo, cinemáticas); `smoke_test` falla en «Leo camina/corre» por el trabajo de Leo en curso, no por esta tarea. Las capturas del corredor no se hicieron dentro de una sala real (`capture_survivors.gd` no sigue bien al corredor), sino en un escenario plano.


### Z4 (agente Sonnet, diciembre) — clips propios de infectado
- **Clips que existen:** en `vinish/zombie_*.glb` (los 6 modelos traen los mismos, en esqueleto humanoide): `Attack`, `Bite` (1,7 s), `Death` (3,0 s), `Hit`, `Idle`, `Run` (0,72 s), `Scream` (2,6 s), `Walk`. En UAL ya estaban `Death01`, `Zombie_Walk_Fwd`, `Zombie_Scratch`, etc. **No existe un «Death02» propio:** se usó el `Death` de vinish y se bautizó `Death02`. No faltó ningún clip pedido.
- **Horneado:** `tools/bake_infected_animations.gd` agrega `Zombie_Run` (en bucle), `Zombie_Scream`, `Zombie_Bite` y `Death02` a `infected_animations.res`. `infected_retarget.gd` los reorienta con el esqueleto de reposo de vinish como origen (los de UAL siguen con el suyo) y baja la pista de la cadera según la altura de cada modelo.
- **Resolver:** `actors/enemies/infected_clips.gd` (`clip_for(accion)` con respaldo: run→Walk, scream→Idle, bite→Scratch, death_b→Death01).
- **Conectado en `infected.gd`:** rápidos corren con `Zombie_Run` en la ráfaga (clip a velocidad/1,2 con tope 2,4×; la velocidad de avance no cambió); estado nuevo `SCREAM` al pasar de IDLE/FEEDING a perseguir, una sola vez por infectado, 1,0 s (clip a 2,6×), quieto, sin daño, gira hacia Isabella, no se dispara en emboscadas ni en Skull ni con el nodo congelado por `CinematicGuard`; ataque con `Zombie_Bite` a la misma duración que el rasguño (daño y enfriamiento iguales, golpe al 45 %); muerte al azar 50/50 entre `Death01` y `Death02` (los cadáveres precargados siguen con `Death01`). Un disparo durante el grito lo trata como en CHASE.
- **Medición:** `Run` de vinish mide 1,17 m/s (woman) a 1,42 m/s (brute) y el rápido avanza a 3,2 m/s: con el tope de 2,4× los pies patinan algo. Capturas con `tools/capture_zombie_clips.gd` (3 modelos, Walk de referencia): sin miembros torcidos. El brute flota ~0,15 m en todos los clips, también con Walk (ya era así).
- **Pruebas:** `enemies_test.gd` (`_clips_and_scream`): respaldo, 4 clips en los 7 tipos en modo moderno y retro, Run en la ráfaga, grito único, quieto y sin daño, congelado no grita.
- **Pendiente:** ver en el teléfono el grito (¿1 s es muy corto con el clip a 2,6×?), la carrera y la mordida.

### E1 / Z1 (agente Sonnet, diciembre) — «No atravesar»: steering, separación, guarda de brazos, otro piso y aparición
- **Qué se hizo:** componente nuevo `actors/enemies/infected_steering.gd` (hijo de cada infectado, sin `class_name`, ~250 líneas). `infected.gd` solo lo llama
  (`setup` en `_ready`, `heading()` en lugar del rumbo en CHASE, `adjust()` sobre el avance, `reset()` al cambiar de estado, `appear_ready()` en `_check_appear`). No cambié daño, vida ni velocidades.
- **Steering (Z1):** 3 rayos (centro y ±35° = 0,61 rad, 1,2 m, altura 0,5 m, capa 1) cada 0,1 s. Si el centro choca gira hasta 1,5 rad hacia el lado más libre (si empatan, hacia el lado donde está Isabella) y mantiene el giro 0,6 s. Si la velocidad real es < 25 % de la pedida durante 0,6 s, rodeo de 0,8 s a 1,2 rad.
- **Separación:** cada 0,1 s, empuje máx. 0,3 m/s (pleno a ≤ 0,45 m, nulo a 0,7 m) que se suma al avance solo en CHASE. No toqué la máscara (sin capa 8). Ignora muertos, tirados (LYING), moribundos, ocultos (capa 0) y congelados en cinemática (`can_process()` falso). Registro estático de instancias: sin asignaciones por cuadro; O(n²) con n ≤ 6 cada 0,1 s (los rayos se desfasan al azar entre infectados).
- **Guarda de brazos:** desvío de lo pedido: **no basta un rayo de 0,7 m**. Medí la muñeca al caminar: 0,47–0,50 m del centro en modo retro y 0,53–0,73 m en moderno (el pesado, 0,73). Con 0,64 m de freno la mano entraba 0,18 m en el muro. Quedó: rayo de 1,4 m a 1,1 m de altura, se mide la distancia **perpendicular** al plano del muro, freno de lo que avanza contra el muro (lo que resbala por él sigue) entre 1,0 y 0,85 m, y si se acerca a menos de 0,82 m retrocede hasta 0,25 m/s. Prueba: la mano queda a ≥ 0,29 m del plano. `arms_down` (0..1) queda expuesto; **la pose de brazos caídos no se mezcla todavía** (solo frenado): E2 (`infected_gait.gd`) debe leer `_steer.arms_down`.
- **Otro piso:** con `not same_level` y a menos de 0,8 m en horizontal queda quieto, sin empuje, con `model.rotation.x = -0,22` (se echa hacia atrás: «mira hacia arriba») y gruñe cada 3,5 s. Al cambiar de estado se endereza.
- **Aparición:** `_check_appear` espera (cada 0,25 s, hasta 1 s) a que el punto quede fuera de cámara o a < 1,0 m de Isabella; sin cámara aparece de inmediato.
- **Resultado `tools/audit_chase.gd`** (arena con Isabella quieta a 4 m, mueble a mitad de camino, 5 posiciones x = −1…+1; con el código anterior las 10 posiciones **fallaban** sin rodear): armario 4,5 / 3,5 / 4,5 / 3,4 / 3,0 s; estante de 2,6 m 4,4 / 5,8 / 7,3 / 5,9 / 4,4 s (límite 8 s; el centrado del estante es el más justo). **No lo corrí sobre `storeroom` ni `convoy_side`** (la herramienta usa una arena sintética): pendiente si se quiere el caso real.
- **Pruebas nuevas** (`enemies_test.gd`, `_no_clip` y `_ambush_off_camera`): 3 juntos a 0,3 m → a los 3 s mínima 0,70 m y siguen avanzando; un muerto no empuja; muro: mano a ≥ 0,29 m, cuerpo frenado a 0,85 m; otro piso: a 0,80 m, v = 0, sin empuje, mira arriba, gruñe; aparición: a la vista espera y a 1 s aparece, fuera de cámara o a < 1 m aparece de inmediato.
- **Qué mirar en el teléfono:** (1) puertas angostas con 2–3 infectados: que pasen en fila y no se traben (empuje máx. 0,3 m/s contra 0,75 m/s de avance; la guarda retrocede hasta 0,25 m/s al acercarse a una jamba); (2) que se detengan a ~0,85 m de un muro en vez de apoyar las manos (se verán un poco «lejos» de la pared); (3) infectado bajo la pasarela: quieto, echado hacia atrás y gruñendo; (4) emboscadas: que ya no se vea el «pop» en pantalla (esperan hasta 1 s); (5) giros lentos al rodear un mueble (el rumbo gira a `turn_speed` 3).
- **Sin hacer:** capa 8 (no se agregó), pose de brazos caídos (E2), cap de 6 vivos (no hay tope en código; el costo está calculado para n ≤ 6), `.uid` de los dos scripts nuevos (Godot los crea al abrir el editor).

### E2 (agente Sonnet, diciembre) — andar de zombi: perfiles, giro con pausa y segundo clip de caminar
- **Qué se hizo:** `actors/enemies/infected_gait.gd` (**SkeletonModifier3D**, sin `class_name`, ~290 líneas) más `infected_gait_profiles.gd` (tabla de los 4 perfiles y sorteo). API confirmada en 4.7.2: se hereda `SkeletonModifier3D`, se cuelga del `Skeleton3D` y se implementa `_process_modification_with_delta(delta)` (corre después del AnimationPlayer; el modificador guarda la pose que dejó la animación y suma su giro encima, así no se acumula). Jefes (Skull) y cadáveres llevan el nodo sin perfil. `infected.gd` solo lo llama: creación en `_ready`, `on_state()` en `_enter()`, `turn()` en `_face()`, `walk_clip()`/`gait_scale()`/`start_phase()` al caminar y `standing_turn()` al avanzar.
- **Perfiles** (semilla `hash(get_path())` mezclada; cada uno con magnitud ×0,8–1,2, lado de la cojera y de la cabeza al azar): *Arrastre* (torso 7° y cadera 5° hacia el lado cojo, cabeza gacha, muslo y pantorrilla de ese lado pierden el 60 % de su vaivén), *Brazos caídos* (brazos al 90 % de colgar, péndulo 14°, cabeza ladeada 20°), *Sonámbulo* (brazos como el clip, cabeza ladeada 10° que se mece ±7°, torso tieso) y *Torcido* (hombro caído 12°, torso girado 15°, cuello y cabeza 30° en total, un brazo colgando al 85 %). Más balanceo lateral del modelo ±0,04 m al ritmo del paso (`model.position`, se restaura al apagarse) y, si el herido (Z13) cojea, la cadera y la pierna suman su parte (no pisan). `data/enemies/*.tres`: `gait_weights` (rápido 0,0,1,1; pesado 2,1,0,1; resto 1,1,1,1).
- **`arms_down` (E1):** los brazos se mezclan del `hang` del perfil hacia 1,0 (brazos colgando) con la misma fuerza; la prueba mide la mano izquierda: baja de 0,98 a 0,63 m.
- **Estados:** aplica 70 % en IDLE, 100 % en CHASE, 40 % (solo cuerpo) en SCREAM y ATTACK; en STAGGER, THROW, CHARGE y FEEDING se desvanece (5/s); en LYING, RISING, DYING y DEAD se apaga de golpe y deja los huesos como el clip (la levantada de Z10 sigue tocando la cadera sin choque). Congelado por `CinematicGuard` (`process_mode` DISABLED) no corre.
- **Z2 (giro):** campo `EnemyData.turn_deg_per_s` (comunes 150, rápido 300, pesado 90, Skull y Rosa 120). **Desvío:** el giro no es un `move_toward` puro sino `min(diff × turn_speed, tope)` por segundo: un giro grande va a velocidad constante, pero uno chico conserva el suavizado de antes. Con tope puro, `audit_chase` fallaba (estante, x = +0,5: no llegaba en 8 s; el steering es muy sensible a cómo gira). Ahora da los mismos tiempos que antes (armario 4,5/3,5/4,5/3,4/3,0 s; estante 4,4/5,8/7,3/5,9/4,4 s). 180° tardan 1,2 s hasta que quedan a 50° y el resto es la cola suave. **Pausa:** si Isabella queda a más de 60° y no está esquivando un mueble (`_steer.detouring()`, nuevo), se queda **parado** 0,2–0,5 s y no avanza hasta que le falten menos de 60° (con otra regla caminaba de espaldas a ella); la cabeza se adelanta hacia donde va a girar. Esto cambia el tiempo de llegada de un infectado que parte de espaldas (~+1 s), no su velocidad de avance. `smoke_test` esperaba 1,2 s para el «infectado girado»: se subió a 2,6 s.
- **Z3 (cada uno distinto):** velocidad del clip ±12 % (`clip_scale`), fase inicial al azar del ciclo (`phase`, `seek` al entrar en CHASE) y perfil por semilla. **No hecho** (para no tocar velocidades reales): avance ±10 %, trompicón general y la cojera de avance del 30 %; el trompicón y la cojera de avance siguen siendo solo los de Z13 (herido). La cojera del perfil Arrastre es visual. El rápido en ráfaga mantiene el tope de 2,4× del clip de carrera, así que ahí la variación de ±12 % no se ve.
- **Clip nuevo:** `Zombie_Walk_Shamble` (el `Walk` de vinish, 1,9 s) horneado con `tools/bake_infected_animations.gd` (se regeneró `infected_animations.res`) y registrado en `infected_retarget.gd`; acción `walk_alt` en `infected_clips.gd` (respaldo `Zombie_Walk_Fwd`). Lo usa el 40 % de los infectados que no corren, con el clip a 1,19× (mismo compás que Walk_Fwd). `tools/measure_stride.gd` da 0,14 m/s de «velocidad natural» (cuenta mal con este clip: la amplitud de paso es 0,59 m y el compás da ~0,75 m/s); a vista se ve un caminar normal con brazos que se balancean, menos «zombi» que Walk_Fwd. **Mirar en el teléfono** si patina; si no gusta, bajar `SHAMBLE_CHANCE` a 0.
- **Pruebas** (`enemies_test.gd`, `_gait`): 4 perfiles y sorteo; 8 infectados del mismo tipo con 8 fases y 8 velocidades distintas; semilla estable; giro ≤ 2,5°/cuadro, 180° ≥ 1,1 s, pausa 0,2–0,5 s sin avanzar, 40° sin pausa; `turn_deg_per_s` por tipo; `arms_down` baja la mano; clip `Shamble` y `Walk_Fwd`; congelado, muerto y tirado no animan y dejan la pose del clip. Costo medido en headless: ~8 µs por infectado y cuadro (6 infectados, 200 cuadros).
- **Capturas:** `tools/capture_zombie_clips.gd -- <png> <seg> gait [frente|lado|tres] [clip] [arms] [modelo 0..2] [retro]` (4 perfiles por modelo). Vistas: sin miembros torcidos ni hombros rotos en los tres modelos; el cuello del perfil Torcido (30 %) se ve roto pero no deformado; el pesado sigue flotando ~0,15 m (viene de Z4).
- **Qué mirar en el teléfono:** (1) que los 4 andares se distingan a simple vista en una sala con 3–4 infectados y que ninguno parezca «patinar» (sobre todo con `Walk_Shamble`); (2) la pausa de giro: un infectado al que Isabella pasa por la espalda se queda parado un instante y gira, ¿se siente a propósito o a falla?; (3) brazos caídos al acercarse a un muro (E1); (4) el balanceo lateral ±4 cm no debe verse como temblor; (5) el rápido corriendo sin cambios.
- **Sin hacer:** `step_dirt` del arrastre (no existe ese sonido), medición con 6 infectados en el teléfono (solo en headless) y captura de los perfiles en `storeroom` real.

### Culatazo y sonido de impactos (agente Sonnet, 2026-12-15)
- **Culatazo:** `actors/player/recoil_kick.gd` (**SkeletonModifier3D**, sin `class_name`, ~160 líneas), hijo del esqueleto de Isabella; lo crea `PlayerCombat._attach_hand` y lo dispara UNA llamada en `_fire_one` (`_recoil.kick(recoil, recoil_time, recoil_step)`). API confirmada en 4.7.2 (`_process_modification_with_delta`, igual que `infected_gait.gd`). **Ojo:** el esqueleto restaura la pose local después de los modificadores; solo la pose global y el dibujo la ven (las pruebas miden en `modification_processed`).
  Mueve cabeceo (hacia atrás/arriba, eje lateral del modelo) de cadera, columna, pecho, cuello, cabeza, hombros y brazos con un resorte amortiguado en forma cerrada (ζ = 0,85, igual a cualquier fps, pico = la fuerza del arma). Ráfagas suman con tope 1,6×. Sin asignaciones por cuadro; se apaga solo al reposar. No actúa con `cinematic_immune`, `controls_locked` ni muerta. No toca `player.gd`, el movimiento ni las velocidades.
- **Datos** (`WeaponData`: `recoil`, `recoil_time`, `recoil_step`, `impact`): pistola 0,8 / 0,18 s; Mauser 1,1 / 0,22; fusil 0,55 / 0,15 (ráfaga de 3 ≈ 0,9 de tope); escopeta 2,2 / 0,34 con paso de 5 cm; francotirador 1,7 / 0,28 / 2 cm; lanzagranadas 1,5 / 0,28 / 3 cm; bazuca 2,4 / 0,34 / 6 cm.
- **Medido** (`tests/recoil_test.gd`, rotación global): pistola pecho 0,07 rad (4°), cabeza 0,12 (7°), brazo derecho 0,17 (10°), vuelve en 0,14 s; escopeta pecho 0,19 (11°), cabeza 0,32 (18°), brazo 0,46 (26°), cadera 5 cm, vuelve en 0,25 s; fusil por bala: pecho 0,05, cabeza 0,08, brazo 0,11, 0,10 s. Todas las armas vuelven a la pose en < 0,5 s y con cinemática, controles bloqueados o `CinematicGuard` no se mueve nada. Captura con opengl3 (xvfb) de la escopeta: brazos suben, hombros caen hacia atrás, cabeza se echa atrás; sin miembros torcidos.
- **Sin hacer (G4):** sacudida de cámara, luz de fogonazo y pausa de impacto (no existía ninguna sacudida ya hecha, se dejó para G4).
- **Impactos en carne:** antes `hit_1..4` (un golpe filtrado + chapoteo, 0,5–0,67 s, sin cuerpo ni diferencia por arma; todos sonaban igual en pistola y escopeta y a cualquier altura). Ahora `tools/audio/build_impacts.py` (síntesis con numpy, **sin bancos de terceros**, sin licencias nuevas; `build_foley.py` lo llama) genera 30 muestras: `hit_<clase>_1..5` y `head_<clase>_1..5` con clase `pistol` (seca y corta, 0,23 s), `light` (subfusil/fusil, 0,18 s) y `heavy` (escopeta, 0,41 s). Capas: thump con barrido de tono, cuerpo de carne (ruido en banda con ataque de 4 ms, no palmada), definición breve, chapoteo (burbujas y reventones al azar), retumbo en la escopeta, y en la cabeza 3 chasquidos de hueso/cartílago más el hueco del cráneo. `infected.take_hit` recibe la clase (`WeaponData.impact`) y suena `Sfx.play_varied` (tono ±8 %, volumen ±1,5 dB); `Sfx` nunca repite la misma muestra dos veces seguidas. Mismo reproductor del pool (1 por impacto), mismos buses y −2 dB.
- **Medición de audio** (22,05 kHz, primeros 120 ms para el brillo; antes → después): centroide de `hit_1..4` 640–1050 Hz pero muy opacas (0,5–0,67 s); `impact_wall` (pared, sin cambios) 3 820 Hz con 85 % de la energía bajo 4 150 Hz. Nuevos: `hit_pistol` 1 600 Hz (85 % bajo 990 Hz), `hit_light` 1 870 Hz (bajo 1 250), `hit_heavy` 1 240 Hz (bajo 510), `head_pistol` 1 660, `head_light` 1 950, `head_heavy` 1 260 Hz. Es decir 2–3 veces más grave que la pared. Picos −2,6 a −7,2 dBFS, RMS −15 a −22 dB, 0 muestras recortadas, correlación cruzada máxima entre variantes 0,40–0,71 (la pared: 0,68). Ojo: el altavoz del Redmi casi no reproduce < 200 Hz, por eso el cuerpo se apoya en 150–1 000 Hz y no solo en el thump.
- **Pruebas nuevas:** `tests/recoil_test.gd` (datos, huesos que se mueven y vuelven, ráfaga con tope, cinemática, disparo real) y `tests/impact_sound_test.gd` (clases, 4–6 variantes, sin repetir, sonido según arma y zona); ambas en `tools/run_tests.sh` (ahora 19 suites).
- **Qué mirar/escuchar en el teléfono:** (1) pistola: sacudida corta y limpia, escopeta: golpe grande con el torso hacia atrás y un pasito, fusil: tres sacudidas pequeñas que no se acumulan de más; si la escopeta se ve exagerada, bajar `recoil` en `shotgun.tres`; (2) impactos: pistola un golpe húmedo corto, escopeta un golpe grave y pesado, tiro a la cabeza con un «crac» de hueso encima; pared y metal suenan distinto (más agudos). Si aún suena a «palmada», subir el cuerpo (`body`/`thump` en `CLASSES` de `build_impacts.py`) y regenerar.

### S4a-RE3 (Claude, 2026-12-22) — paquete «movimiento como Jill en RE3», rama `feature/isabella-movimiento-re3`
- **Hecho:** M2 giro rápido (`player_quick_turn.gd`: 135°, 0,22 s, hasta 1,65 m/s, frena a 30 m/s²), M4 pose armada (solo armas con `impact = "pistol"`; el arma se ve en `Pistol_Idle`), M6 apuntar arriba/abajo (rehecho el 24-12: el arma va al blanco, sin esos dos clips), M7 `Hit_Head` con el parámetro nuevo `take_damage(..., high)` (corredor, pesado, embestida, objeto lanzado). Golpe: giro a 18/s hacia el atacante en vez de un salto de un cuadro (al morir sigue de golpe).
- **Postura** (`player_posture.gd`, SkeletonModifier3D como `recoil_kick.gd`): Precaución y Peligro con pesos que entran a 2,5/s; cojera de la pierna derecha según qué pie está más bajo en el clip (diferencia de 6 cm = apoyo completo): cadera −3,5 cm, giro de cadera 0,06 rad y torso 0,10 rad. Brazo izquierdo al estómago (giros en ejes del modelo, medidos con la pose actual del padre), suelto al apuntar, recargar, en una acción o en la pose armada. El modificador se apaga solo con salud llena (si quedaba siempre activo movía 0,0007 rad los huesos del culatazo en `recoil_test`). Revisión visual: `tools/capture_posture.gd` (Bien, Precaución y Peligro, caminando o con la pose armada). **Ojo:** `Pistol_Idle` de UAL es una pose de «listo» con el arma al frente, a la altura del pecho; no es el arma abajo de Jill.
- **No hecho:** M5 (recoger con el cuerpo), muertes variadas. `player.gd` queda en ~420 líneas (ya pasaba de 300).
- **Pruebas:** `tests/movement_re3_test.gd` (nueva, en `run_tests.sh`); `smoke_test` acepta la pose armada como reposo. `run_tests.sh` completo con Godot 4.7.2: 21 de 21 OK, EXIT 0.
- **Ajeno a esta rama:** el chequeo «.tscn coinciden con su generador» de `pruebas-pr.yml` falla en desarrollo por `ui/inventory/inventory_menu.tscn`.

