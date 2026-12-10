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
  PickUp_Table, Interact, Hit_Head, Sprint, Jog_Fwd y Crouch_Idle.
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
| M6 | **Apuntar arriba o abajo:** según la altura del blanco respecto al pecho: > +0,9 m → `Pistol_Aim_Up`; < −0,6 m o blanco tumbado/arrastrándose → `Pistol_Aim_Down`; si no, Neutral. Mezcla 0,12 s. | | Prueba: con un infectado en estado `lying` a 2 m, la pose es Aim_Down. |
| M7 | **Golpes variados:** `Hit_Head` si el golpe viene de un ataque alto (rápido o Skull), si no `Hit_Chest`. | | Revisión visual con `tools/capture_gait.gd` o similar. |

No hacer: caminar apuntando, esquivar ni agacharse (fuera del género y de lo que pidió Chris).

## 2. Agente S4b (Sonnet) — Movimiento de los infectados
Archivos: `actors/enemies/infected.gd` (solo los enganches), **nuevos** `actors/enemies/infected_steering.gd` e `infected_motion.gd`,
`actors/enemies/infected_retarget.gd`, `tools/bake_infected_animations.gd`, `data/enemies/*.tres`.

| # | Tarea | Valores | Comprobación |
|---|---|---|---|
| Z1 | **No trabarse:** steering con 3 rayos (frente y ±35°, largo 1,2 m, capa 1 = mundo) **cada 0,1 s**. Si el frente choca, se desvía hacia el lado más libre. Si la velocidad real queda < 25 % de la pedida durante 0,6 s, hace un rodeo lateral de 0,8 s hacia el lado libre. | rayos cada 0,1 s | Herramienta nueva `tools/audit_chase.gd`: en `storeroom` y `convoy_side` pone a Isabella detrás de un mueble y a un infectado común del otro lado. Debe alcanzarla (< 1,2 m) en menos de 8 s en 5 posiciones distintas por sala. |
| Z2 | **Giro con velocidad angular constante** (`move_toward` del ángulo, no `lerp`): comunes 150°/s, rápido 300°/s, pesado 90°/s, Skull 120°/s. Campo nuevo `turn_deg_per_s` en `EnemyData`; el `turn_speed` viejo deja de usarse para girar. | tabla | Prueba: un infectado mirando al lado contrario tarda ≥ 1,1 s en girar 180° (común). |
| Z3 | **Cada uno camina distinto** (semilla estable = `hash(get_path())`): clip ±12 %, fase inicial al azar en el ciclo, avance ±10 % y **trompicón** (avance × (1 + 0,25·sin(fase del paso)), sincronizado con el clip). El 30 % **cojea**: avance −15 % y trompicón de 0,45. | | Prueba: dos infectados del mismo tipo en la misma sala tienen velocidad de clip distinta y fase distinta. |
| Z4 | **Clips nuevos desde vinish:** `bake_infected_animations.gd` agrega `Zombie_Run`, `Zombie_Scream`, `Zombie_Bite` y `Death02` desde `assets/…/vinish/zombie_*.glb` (retarget con el mapa de huesos que ya usa el proyecto). | | Capturas con `tools/capture_zombies.gd` de cada clip nuevo en los 3 modelos más usados, sin brazos torcidos. Si un clip no retargetea bien, **se descarta** y se anota en §5 (no se arregla a mano hueso por hueso). |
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

## 4. Orden y verificación
1. S1 (motor + cap. 1, ya en curso) → **H** verifica.
2. S2 (cap. 2 + física + bolsos) → **H** verifica.
3. S4a (Isabella) → S4b (infectados) → **H** verifica (pruebas, `audit_chase`, `audit_bounds`).
4. S3 (G4, G2, G3, G5) → **H** verifica → G1 (render, tiempo de máquina) → APK.
5. Opus revisa capturas de cada etapa y decide. Chris prueba en el teléfono el APK de cada etapa grande (después de 2, de 3 y de 4).

Los agentes trabajan **de a uno** en el mismo checkout: comparten generadores, `infected.gd`, Godot y las pruebas de 6 minutos.
Haiku puede trabajar en paralelo **solo** si lo que hace es de lectura.

## 5. Notas de ejecución (cada agente anota aquí mediciones y desvíos)

-
