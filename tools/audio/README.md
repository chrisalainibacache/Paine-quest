# Herramientas de audio

Corren en el servidor (Python 3 + `ffmpeg` + `oggenc` de vorbis-tools + `numpy`; el 7z de la biblioteca
de armas necesita `pip install py7zr`). **No se usan en el teléfono.** Resultado: `assets/audio/sfx/*.ogg`
(mono, 32 kHz, Vorbis q3), siguiendo el contrato de nombres de `docs/AUDIO_PLAN.md`.

- `shots.py` — cortar disparos de un archivo largo (`explore`), recortar, normalizar y exportar `.ogg`.
- `build_weapons.py` — arma los sonidos de armas (disparos, explosiones, recargas, mecánica) desde los
  bancos CC0 de OpenGameArt. `AUDIO_RAW=/ruta/raw python3 tools/audio/build_weapons.py`.
- `build_impacts.py` — impactos en carne (`hit_<clase>_N`, `head_<clase>_N`): **sintetizados** con numpy por capas (thump, cuerpo, chapoteo, chasquido de hueso), sin bancos. `python3 tools/audio/build_impacts.py [--report]`; `build_foley.py` lo llama.
- `build_infected.py` — infectados (gruñidos, gritos, estertores, mordidas, golpes, caídas, pasos) e Isabella (quejidos, respiración).
- `build_objects.py` — puertas, llaves, cadena, objetos, páginas, máquina de escribir, menú, comer, radio.
- `build_creature.py` — Skull y el aplauso (`creature_step_far`, `creature_door_smash`, `creature_roar_far`, `applause_slow_1`, `hum_far_1`): **sintetizados** con numpy, sin bancos de terceros. `python3 tools/audio/build_creature.py`.
- `measure_gain.py` — empareja el volumen: mide cada efecto y ambiente y escribe `systems/sound_gain.gd` (ver `docs/AUDIO_PLAN.md` §10). Correrlo después de cambiar sonidos.
- `build_ambience.py` — 14 ambientes en bucle (mezcla de capas CC0). `build_music.py` — música en bucle (Kevin MacLeod, CC BY 4.0: descargar los .mp3 de incompetech en `raw/music/`).
- Fuentes (todas **CC0**, ver `CREDITS.md`): descargar cada página de OpenGameArt en `raw/<página>/` y
  descomprimir los `.zip` como `<carpeta>_x` (el `.7z` de la biblioteca de armas va en
  `raw/firearms/`, solo las armas usadas).

Lo que **no** se puede hacer desde el servidor: oír el resultado. Cada tanda se aprueba por oído en el teléfono.
