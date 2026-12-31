# Assets

Estado de los assets necesarios para el capítulo 1. Los packs del proyecto anterior
están en Google Drive (`assets/` del proyecto Forge) y se migran aquí pack por pack,
revisando licencia y peso.

Leyenda: ✅ lo tenemos · ⚠️ lo tenemos pero hay que revisar/adaptar · ❌ falta

## Personajes

| Asset | Estado | Origen / nota |
| --- | --- | --- |
| Isabella (modelo con rig Mixamo) | ⚠️ | `models/Erika_Walking.fbx` + `psx_character/`. Revisar cuál es la versión final. |
| Animaciones de Isabella: idle, caminar, correr, apuntar pistola, disparar, recargar, recibir daño, morir | ⚠️ | `animations/` (Mixamo + UAL2). Falta apuntar/disparar/recargar/morir (Mixamo las tiene gratis). |
| Leo (gatita) | ✅ | Gato del Animal Pack Vol.2 de Quaternius (CC0): proporciones de gato real, gris con pecho y patas blancas, ojos verdes con brillo (`tools/convert_leo.gd`). Idle, Walk, Run. |
| Infectado (modelo + rig) | ✅ | `infected/infected_psx_05.glb` (PSX, ~850 triángulos). Licencia del pack por confirmar. |
| Animaciones infectado | ✅ | Quaternius UAL2: Zombie_Idle/Walk/Scratch, LayToIdle, Consume, Hit_Knockback + UAL1: Hit_Chest, Death01. |
| Infectados variados | ✅ | `infected_pale`, `infected_worker`, `infected_burnt` (PSX del Drive, textura "infectada" generada). Cada infectado varía al azar tono y estatura. |
| Infectado detallado (modo Moderno) | ✅ | `infected/infected_city.glb`: Male City Zombie (OpenGameArt, CC0), 7k triángulos, re-teñido. |
| Infectado con polera (modo Moderno) | ✅ | `infected/infected_shirt.glb`: Zombie de Pixelhouse (OpenGameArt, CC-BY 3.0, pide crédito), esqueleto Biped con `bone_maps/biped_bone_map.tres`. |
| Hacha y tijera de los infectados | ✅ | `assets/props/infected_tools/` (386 y 1.099 triángulos): hacha CC0 y tijera de CamilleLeclercq, CC BY 4.0 (pide crédito). `tools/make_infected_tools.py`. |
| Botella, piedra, fierro y ladrillo que lanzan | ✅ | `assets/props/thrown/` (44 a 288 triángulos), CC0 de OpenGameArt. `tools/make_thrown_props.py`. |
| Maullidos de Leo | ✅ | `sfx/meow_1..3` y `meow_alarm_1..2`: gato de verdad, Kerzoven (OpenGameArt), CC0. |
| Infectado rápido (cap. 2) | ⚠️ | Mismo rig con otra textura y animación de correr. |

## Escenarios (kits modulares)

| Zona | Estado | Origen / nota |
| --- | --- | --- |
| Estación (andén, muros, techos, bancas) | ⚠️ | `psx_buildings/`, `railway/`, `railway_v69/`, `signs/`. |
| Tren y vagones | ✅ | Hechos con el kit: `levels/kit/props/train_wagon`, `locomotive`, `seat_pair`, `fire` (`tools/level_gen/train_props.py`). |
| Detalle de estación | ✅ | Columna de fierro, banca de andén, farol, arco, afiche y macetero (`tools/level_gen/station_props.py`; texturas con `tools/make_station_textures.gd`). |
| Calle/callejón (vehículos, barreras, conos) | ✅ | `urban_apocalypse/`, `atomic_realm_post_apocalyptic/`. |
| Interior de vagón | ⚠️ | Se arma con el kit modular + asientos de `railway_v69/`. |
| Paso bajo nivel / casa de cambios | ⚠️ | Kit modular de concreto + props. |
| Texturas PS1 (concreto, grafiti, grava, metal) | ✅ | `textures/`, `materials/`. |
| Grafitis y murales | ✅ | `assets/environment/graffiti/` (6 grafitis + 2 murales de la estación, del Drive). Se gastan con el shader `decal`. |
| Calcomanías (sangre, mano, huellas, arrastre, hoyos, impactos, grietas, aceite, humedad, escombros) | ✅ | `assets/environment/decals/`, generadas con `tools/make_decals.gd`. |

## Armas e ítems

| Asset | Estado | Origen / nota |
| --- | --- | --- |
| Pistola | ✅ | Low poly hecha con piezas (`actors/player/pistol.tscn`). |
| Arsenal (7 armas) | ✅ | `assets/weapons/`: Heavy Weapons Pack (Mauser, lanzagranadas, bazuca; licencia por confirmar) + Quaternius CC0 (escopeta, fusil, rifle). Ver su `LICENSE.txt`. |
| Munición nueva | ✅ | Cartuchos, balas de fusil, granadas y cohetes: modelos en `levels/kit/items/` (`tools/level_gen/ammo_items.py`). |
| Íconos de inventario | ✅ | `assets/ui/icons/<id>.png` (512 px, fondo transparente), hechos en Blender con `tools/icons/render_iconos.py`: mismas luces y mismo ángulo, y la esquina de la cantidad libre. Comida, municiones, pistola y Mauser son modelos propios; escopeta, fusil, rifle, lanzagranadas y bazuca usan los de `assets/weapons/`. |
| Llaves, notas, comida | ✅ | Modelos en `levels/kit/items/`. Sushi y handroll al estilo chileno (salmón, palta, queso crema) con texturas de `tools/make_food_textures.gd`. |

## Interfaz

| Asset | Estado | Nota |
| --- | --- | --- |
| Stick virtual y botones | ✅ | `thumb-stick-*.png`, `icons/`. |
| Fuente estilo RE | ❌ | Buscar fuente libre (OFL). |
| Ícono de la app | ❌ | `icon.png` no está en el repo anterior. |

## Audio

| Asset | Estado | Nota |
| --- | --- | --- |
| Efectos (pasos, disparos, golpes, gemidos) | ⚠️ | Hoy se sintetizan en código. Mejor reemplazar por muestras reales (OGG). |
| Ambientes (viento, mina) | ⚠️ | Igual que arriba. |
| Música (sala de guardado, tensión) | ❌ | Falta. |

## Reglas para agregar assets

- Formatos: modelos `.glb`, texturas `.png`, audio `.ogg`.
- Texturas ≤ 512 px (estilo PS1 y memoria en Android).
- Cada pack lleva su licencia en un `LICENSE.txt` dentro de su carpeta.
- Binarios en git normal (sin LFS) mientras el total sea razonable; cada archivo < 50 MB.

| Infectados (los que salen en el juego) | ✅ | `infected/{obrero,overol,oficina,mujer,enfermera,joven,miliciano,bombero,pesado,quemado}/`: diez cuerpos de Microsoft Rocketbox (MIT), 7.200 a 9.200 triángulos, 2 o 3 superficies, texturas de 1024 comprimidas (unos 3 MB cada uno). Se arman con `tools/infected_bodies/`. |
| Infectados de realismo medio (modo Moderno) | 🟡 sin uso en los infectados | `infected/vinish/zombie_*.glb`: Nurse, Soldier, Office Worker, Prisoner, Woman de vinish.dev (CC BY 4.0, exige crédito: está en CREDITS.md). Esqueleto Mixamo (mismo `mixamo_bone_map`), mallas simplificadas a 12–16k vértices y texturas 512 px. Reemplazan por completo al pack «caricatura» de Polyy.AI (borrado del proyecto): todos los tipos de infectado Moderno usan estos modelos. El «Brute» se quitó el 2026-12-21 (Chris: «parece un calamar»): el pesado usa el infectado de polera y jeans al 112 % y Hernán, el modelo Prisoner con overol gris-verde. |
