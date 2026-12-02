# Encargo para Opus — revisión de diseño de puzles y escenarios de «Paine»

Eres el director de diseño de un survival horror 2.5D de cámaras fijas (estilo Resident Evil 3 de PS1), para Android horizontal,
hecho en Godot 4.7. El dueño del proyecto (Chris) prueba en su teléfono y dice, con razón, que **los puzles no tienen sentido**,
que hay **puertas en medio de la nada**, **cajones/muebles que no parecen lo que son** y **accesorios sin sentido**.
Otra IA (ChatGPT) rehízo gran parte del juego sin poder jugarlo y sin revisar el resultado. Tu trabajo es **revisar y rediseñar**;
otro ingeniero (Claude Code) ejecutará tus cambios en el repositorio, así que lo que entregues debe ser **concreto y ejecutable**.

## Qué leer (en este orden)
1. `docs/REVISION_PUZLES_INVENTARIO.md` — inventario generado de TODOS los puzles, cerrojos, contenedores y notas por capítulo.
2. `docs/GUION.md` y `docs/GUION_FINAL.md` — historia, línea de tiempo y personajes (hay datos que deben ser coherentes: p. ej. el reloj parado a las 7:12).
3. `docs/GDD.md` — diseño; `docs/ARCHITECTURE.md` — cómo está hecho el código; `CLAUDE.md` — reglas del proyecto.
4. `data/puzzles/*.tres`, `data/documents/*.tres`, `data/items/*.tres` y las escenas `levels/<capítulo>/*.tscn`
   (se generan desde `tools/level_gen/*.py`; mira el `.py` de la sala, es más legible que el `.tscn`).
5. Mapa de zonas: `data/zones/*.tres`.

## Qué existe (no inventes tecnología nueva sin justificarla)
- Tipos de puzle: cerradura de código (3–6 dígitos), caja de fusibles (pide ítems), secuencia de palancas (orden), contenedor/registro (se busca y da ítems).
- Llaves y puertas con `lock_id`, banderas `unlocked:*` que abren puertas/contenedores, atajos de un solo sentido.
- Ítems clave, notas/documentos (paginados), «examinar» (texto), combinar ítems, mapa de zona, Leo (gato) que da pistas en 3 niveles.
- 5 capítulos: 1 Estación Paine, 2 Las vías, 3 Buin, 4 Maestranza, 5 Centro de Nos. Salas pequeñas (rendimiento en Android).
- Los muebles ahora se dibujan con `roomkit.furniture(kind=…)`: armario, casillero, archivador de cajones, cofre, caja de herramientas.

## Qué revisar (para CADA puzle y cerrojo del inventario)
1. **Sentido narrativo**: ¿por qué esa cosa está cerrada y por qué la llave/código está donde está? ¿Alguien lo habría hecho así en ese lugar?
2. **Pista antes que candado**: el jugador debe poder haber visto la pista ANTES de toparse con el candado, y la pista debe ser deducible (no adivinable).
3. **Causa y efecto visible**: al resolverlo, ¿algo cambia en pantalla de forma legible (puerta que se abre, luz que vuelve, ruido)?
4. **Recompensa coherente**: el ítem que da encaja con el lugar y con lo que necesita después (una llave en el cajón del jefe, no en una cisterna).
5. **Ritmo**: ¿hay demasiadas idas y vueltas? ¿Puzles repetidos (tres palancas, tres fusibles) en capítulos seguidos? Pide variedad real.
6. **Legibilidad en pantalla**: ¿el objeto se reconoce desde cámara fija a 3 m? ¿El jugador entiende que se puede interactuar?
7. **Puertas**: cada puerta debe llevar a una sala coherente con su cartel y estar pegada a un muro; marca las que no tengan lógica en el mapa.
8. **Accesorios**: objetos del decorado que no tengan función ni sentido en esa sala (marcar cuáles quitar).
9. **Coherencia de historia**: horas, nombres, quién estuvo ahí y por qué dejó cada cosa.

## Qué entregar (en español de Chile, en un solo documento Markdown)
Para cada capítulo:
- **Diagnóstico por puzle**: `MANTENER` / `AJUSTAR` / `REEMPLAZAR` / `ELIMINAR`, con la razón en una frase.
- **Cadena de progresión nueva** (diagrama de texto): objetivo → sala → qué se ve → pista → acción → recompensa → qué abre.
- **Tabla de cambios ejecutables**, una fila por cambio, con columnas: `Sala | Nodo/archivo | Cambio exacto`.
  Ejemplos de «cambio exacto»: «mover `gate_key` del casillero 04 al cajón del escritorio de la oficina»; «cambiar el código 0712 por 0427 y que
  la pista sea el reloj de pared examinable»; «quitar el nodo `X`»; «añadir una nota `data/documents/…` con este texto: …».
- **Textos listos para pegar**: notas, líneas de «examinar», líneas de Leo (3 niveles), carteles. Máx. ~60 palabras cada uno.
- **Lista de decoración sin sentido** a eliminar, por sala.
- **Orden de ejecución** por prioridad (lo que más mejora la experiencia primero) y una estimación de cuántos archivos toca cada paso.

## Reglas
- No cambies el motor ni la arquitectura; trabaja con los tipos de puzle que ya existen. Si propones uno nuevo, justifícalo y descríbelo mínimo.
- Mantén la historia y los personajes (Isabella, Leo el gato, Ignacia, Tomás, Rosa, Kiara y Nala, etc.) salvo contradicciones que debas señalar.
- Rendimiento: salas pequeñas, pocas luces; no pidas más salas ni más modelos.
- Cada puzle tiene que poder resolverse sin guía externa, con una pista que el jugador ya haya visto.
- Sé crítico y específico: nombra salas, nodos y archivos reales del repositorio. No generalices.
- **No edites archivos del repositorio** salvo el documento de entrega (`docs/REVISION_PUZLES_OPUS.md`); la ejecución la hace otro.
