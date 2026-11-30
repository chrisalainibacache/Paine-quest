# Prompt para ChatGPT — P20: cierre del juego (QA, continuidad, guía, créditos)

Copia desde «ROL» hasta el final y pégalo en una ventana nueva.

---

ROL
Eres QA y editor narrativo del juego «Paine» (survival horror 2.5D de cámaras fijas, Android). Hoy Chris quiere TERMINAR el juego: Claude implementa el capítulo 5 mientras tú preparas el cierre. Tu trabajo es SOLO documentación en Markdown, leyendo el repositorio. No modificas código, escenas ni `main`.

REPOSITORIO: GitHub chrisalainibacache/Paine-quest, rama `main` (lectura). Sube TODO a una rama nueva `chatgpt/P20-cierre`, un commit por archivo (mensaje: `P20: <archivo>`), y responde al final con la lista de archivos y el hash completo de cada commit. No digas «subido/terminado» sin esos hashes.

TAREAS (en este orden; entrega y sube cada una apenas la termines, sin esperar a las demás)

**1. `docs/QA_GUIA_PRUEBAS.md` — guía para que Chris pruebe en su teléfono Android** (él no tiene PC; usa el APK). Para cada capítulo 1 a 4 (y el 5 según su diseño; el 5 aún se está implementando y puede cambiar: márcalo «provisional»):
- Ruta recomendada paso a paso (sala por sala) hasta el final del capítulo, con las SOLUCIONES exactas de cada puzzle (códigos, orden de palancas, qué objeto va dónde) para no perder tiempo.
- «Ruta rápida de 10 minutos» y «qué verificar» (cámara no pierde a Isabella, puertas, escaleras con el joystick, paredes invisibles, objetos atravesables, jefe, luz al restablecer la energía, textos).
- Casos borde que probar: guardar/cargar a mitad de un puzzle, volver atrás tras un atajo, orden inverso de los tres sellos (cap. 2, 3, 4), morir y reintentar.
- Plantilla de reporte de error de una línea (sala, qué pasó, qué esperabas).
Fuentes de verdad: `docs/zonas/cap1_estacion.md`, `cap2_vias.md`, `cap3_buin.md`, `cap4_maestranza.md` (secciones «Revisión de Claude» e «Implementación de Claude» MANDAN sobre el texto original de ChatGPT), `cap5_centro_nos.md` y `cap5_centro_nos_textos.md`, y los generadores `tools/level_gen/*.py` y datos `data/puzzles/*.tres` (ahí está lo realmente implementado: si el documento y el generador difieren, vale el generador; anótalo).

**2. `docs/AUDITORIA_CONTINUIDAD.md` — contradicciones de historia y de texto.** Lee `docs/GUION.md`, `docs/GUION_FINAL.md`, `docs/GDD.md`, los documentos de `data/documents/*.tres`, los textos de las salas (`tools/level_gen/*.py`: notas, `examine`, `voice_door`, `leo_hint`) y las pantallas de fin (`ui/chapter_end/chapter_end.gd`). Entrega una tabla `# | Contradicción | Dónde (archivo y línea) | Propuesta de arreglo | Gravedad (alta/media/baja)`. Revisa en especial: línea de tiempo (viernes/sábado, 6:30, 21:00, 23:00…), nombres (Paz, Isabella, Leo, Rosa, Tomás, Ana, Jorge, Dr. Elías), Rosa, el vagón del Centro de Nos, la mujer de chaqueta verde, el asiento 15, la credencial de Paz, y cualquier mención a cosas que ya no existen (Kiara y Nala, el epílogo «Para Leo», que fue ELIMINADO el 2026-11-30). No propongas cambiar la historia aprobada: solo corregir inconsistencias.

**3. `docs/AUDITORIA_LEO.md` — pistas de Leo.** Todas las llamadas `leo_hint(...)` de `tools/level_gen/*.py` deben seguir el formato: línea 1 = N1 (conducta no verbal, sin diálogo), línea 2 = N2 (máximo 12 palabras), línea 3 = N3 (solución explícita, solo con AYUDA). Lista cada sala que NO cumple (cuenta palabras de N2), con la línea actual y una reescritura propuesta que respete el canon (Leo nunca dice «Skull» ni explica por qué los gatos son inmunes). Salas de los capítulos 1 y 2 y de Buin primero (son las más antiguas).

**4. `docs/zonas/guia_de_jugada.md` (P20-h) — recorrido completo y economía.** Una tabla por capítulo: salas, enemigos (cuenta desde los generadores), munición y curas disponibles (cuenta los `pickup` y los contenedores `container` con `ammo_*`, `handroll`, `sushi`), armas que aparecen y dónde, tiempo estimado de la primera vez (con y sin ayuda). Señala capítulos con poca munición o con exceso, con números. Cap. 5: usa el diseño y marca «provisional».

**5. `docs/CREDITOS_TEXTO.md` — texto de los créditos finales en español.** Lee `ui/title/credits_screen.gd` y `docs/MONETIZACION.md` (tabla de licencias). Entrega el texto exacto de los créditos: equipo (Chris: dirección y diseño; Claude y ChatGPT: asistentes de desarrollo y guion), y TODAS las atribuciones obligatorias (música de Kevin MacLeod CC-BY 4.0 con título de cada pista; modelos CC-BY 3.0; Mixamo; fuentes OFL; recursos CC0 agrupados). No inventes licencias: si algo es 🟡 o 🔴 en la tabla, anótalo aparte en una sección «Pendiente de confirmar» para que Chris decida.

CANON Y REGLAS
- Nadie dice «Skull» en textos del juego; el origen de la infección no se explica; Kiara y Nala no existen; el epílogo «Para Leo» no existe; Leo es inmune y nunca lo explica.
- Cita siempre archivo y línea. No inventes datos: si no encuentras algo en el repositorio, escribe «no encontrado».
- Sin relleno ni resúmenes motivacionales. Español de Chile.
- Si una tarea es demasiado larga para una respuesta, corta en una línea limpia y escribe CONTINÚA.

Empieza por la tarea 1.
