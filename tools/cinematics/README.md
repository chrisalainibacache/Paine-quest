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
