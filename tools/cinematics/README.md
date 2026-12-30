# Escenas en vivo con captura de movimiento

Escenas dentro del juego (no videos) con personas y movimientos descargados. Primera: el teniente Salinas en el galpón («La lista» y «El tope»).

1. **Fuente:** Microsoft Rocketbox (MIT). Los FBX no van al repositorio; se bajan de https://github.com/microsoft/Microsoft-Rocketbox.
2. `salinas_model.py` (Blender): cuerpo → `assets/characters/salinas/salinas.glb` (7.510 triángulos, texturas de 1024).
   `salinas_cortado.py`: el mismo cuerpo partido por la cintura, para «El tope».
3. `rocketbox_extract.py` (Blender): cada clip → giros por hueso en el mundo (`clips/*.npz`) y el reposo de cada cuerpo.
4. `dump_skeleton.gd`: reposo del esqueleto que usa Godot (Salinas e Isabella).
5. `galpon_salinas_anim.py`: la actuación. Mezcla clips (`choreo.py`) y suma mirada, ojos, boca según el texto, manos apoyadas y pies clavados (`cast.py`). `her_face()` mueve la cara de Isabella con las formas de su modelo (`docs/ISABELLA.md`).
6. `bake_clips.gd`: `.bin` → `data/live/<escena>/*.res`.
7. La escena la corre `levels/kit/live/`: `live_scene.gd` (reloj, planos, subtítulos), `live_cast.gd` (elenco) y un script por escena con sus datos.
8. Revisar: `tools/capture_live_scene.gd` (cuadros sueltos). Grabar un MP4: `make_mp4.sh`.

`cast.py` espera los datos intermedios en `DATA` (cámbialo a tu carpeta). Las rutas de los scripts de Blender también.

## Escenas hechas de planos (capítulo 1)

`reel.py` + `escenas/<id>.py` → `/home/user/cine/planos/<id>/*.bin` y `data/live/<id>/escena.json` → `bake_clips.gd` → `.res`. Cada plano trae su cámara, su actuación, sus objetos y sus luces; el corte esconde el cambio.

1. `python3 tools/cinematics/escenas/<id>.py` (boleteria, cumpli, manos, arturo, muchacha, hernan); las pantallas del teléfono salen de `telefono.py`.
2. `godot --headless --path . -s res://tools/cinematics/bake_clips.gd -- <carpeta de .bin> res://data/live/<id>` y después `--import` si hay imágenes nuevas.
3. Revisar: `tools/capture_reel.gd` (cuadros sueltos, tramos o sonido). Grabar el MP4: `make_reel_mp4.sh`.
4. Manos con más forma: `manos.py` (subdivide), `manos_tex.py` (piel y uñas), `bake_hands.gd` (las guarda como recursos con los huesos del juego).
5. Sonidos propios: `planos_sfx.py`.
6. Fusil terciado con correa: `correa.py` (escribe `correa.json`). El recuerdo de don Arturo en la escena de la muchacha: `escenas/recuerdo.py`, se fotografía una vez y su carpeta `zz_recuerdo` no va al repositorio.
7. Texto o plano según la partida: `E.say(…, (bandera, texto))`, `si=` y `no=`; `banderas=[…]` son las del video.

8. Al escribir la escena, `Reel.revisar()` imprime «OJO …» si alguien aparece o desaparece en cámara, si un objeto se despega de los dedos o si dos cuerpos se atraviesan. `sale=("quien",)` es para quien sale a propósito.
9. Caminar: `camina(quién, t, clip, desde, velocidad, …)`; darse vuelta con pasos: `girar`. Capturas de la CMU: `cmu_clip.py`.
10. Polvo de un golpe contra el suelo: `levels/kit/live/dust_burst.gd` (`polvo={"Polvo": segundo}` en el plano).
11. Copia sin franjas ni textos, para trabajarla en otro programa: `LIMPIO=1 SIZE=1280x720 make_reel_mp4.sh <id> …`.
12. Música: `E.music(tema, dB, desde, [segundo, dB], …)` antes de `E.write()`, o `tracks` en las escenas de Salinas. La toca `live_track.gd` pegada al reloj; se aparta sola mientras hay texto.

## Muñecas y codos
- `articulaciones.py` reparte el giro de la mano con el antebrazo y corre el codo. La prueba es `tests/joint_range_test.gd`.

## Dedos
- Cada falange parte del giro de la anterior (`choreo.py`, `Body.align` con base) y la última conserva su nombre de origen (`Bip01 X FingerN2`): si se pierde ese nombre, el dedo se quiebra hacia atrás.
- `cast.natural()` limita toda actuación a lo que dobla una mano; `finger`, `curl` y `thumb` ponen ángulos absolutos, no se suman a la captura.
- El agarre del teléfono sale de `resolver_agarre.py` (escribe `agarre.json`). La prueba es `tests/finger_bend_test.gd`: un cuerpo nuevo se agrega a su lista `BODIES`.
