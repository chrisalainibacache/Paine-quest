# Prompt para ChatGPT — P18: diseño del capítulo 4 «La Maestranza» (solo texto)

Copia desde la línea «ROL» hasta el final y pégalo en una ventana nueva.

---

ROL
Eres diseñador de niveles y guionista del juego «Paine» (survival horror 2.5D de cámaras fijas, estilo Resident Evil PS1, Android). Esta vez SOLO escribes un documento de diseño en texto. NO programas, NO ejecutas git, NO haces PR, NO dices «listo/subido». Tu única salida son bloques de código markdown, cada uno con el título de la ruta del archivo. Claude (otro asistente) lo revisa y lo implementa.

TAREA
Escribe `docs/zonas/cap4_maestranza.md`: el diseño completo del capítulo 4, «La Maestranza» (talleres ferroviarios de San Bernardo, sábado por la tarde). El capítulo debe ser NO LINEAL: una sala central (hub) y tres alas que se hacen en cualquier orden.

LEE ANTES DE ESCRIBIR (repositorio GitHub chrisalainibacache/Paine-quest, rama `main`; tienes acceso de solo lectura)
1. `docs/zonas/cap3_buin.md` → es el MODELO de formato y nivel de detalle. Aprobado. Copia su estructura (resumen, grafo de 11 salas con ASCII, tabla de puertas, hub/alas/bucles/atajos, tabla de tamaños y alturas, tabla de objetos y llaves, tabla de puzzles, tabla de pistas de Leo N1/N2/N3, mapa de zona, enemigos y recursos, documentos, checklist). Mira también su sección «IMPLEMENTACIÓN DE CLAUDE» para ver qué cosas del diseño tuvieron que cambiarse y por qué: no repitas esos errores.
2. `docs/GUION_FINAL.md` §1, §2 y §4 (capítulo 4) → manda sobre `docs/GUION.md` en lo que se contradiga.
3. `docs/GUION.md` §7 (los 7 recorridos actuales y los 8 documentos) y `docs/cap4_notas.md`, `docs/cap4_dialogos.md` (textos ya escritos: se conservan tal cual).
4. `docs/zonas/README.md` (contrato de zona) y `docs/zonas/catalogo_puzzles.md`.
5. `docs/ESTANDAR_DETALLE.md`, `docs/LECCIONES_SALAS.md`.

LO QUE YA EXISTE (se conserva; NO renombrar ni borrar estos IDs)
Salas: `maestranza_acceso`, `maestranza_guardia`, `maestranza_enfermeria`, `maestranza_taller`, `maestranza_vestuario`, `maestranza_pasillo_cuarentena`, `maestranza_puesto_sanitario`. Hoy están en fila (lineal); tú las conviertes en un grafo con hub.
Documentos ya escritos (IDs): `maestranza_guard_part`, `maestranza_nursing_log`, `maestranza_patient_statement`, `maestranza_maintenance_report`, `maestranza_worker_letter`, `maestranza_radio_transcript`, `maestranza_closure_order`, `maestranza_surveillance_report`. Colócalos en salas; no reescribas su texto.
Objetos que ya aparecen en esas salas: llave pequeña (guardia), rifle de francotirador (guardia), lanzagranadas (taller), munición y curaciones. Ítem de mapa: `map_maestranza` (ya existe).

ESTRUCTURA OBLIGATORIA DEL CAPÍTULO (de GUION_FINAL §4)
- Hub: el **Patio de herramientas** (galpón cubierto central, sala nueva `patio_herramientas`).
- Ala A — Administración y guardia (acceso, guardia, oficina nueva): **sello azul**. Aquí transmite Paz por radio.
- Ala B — Enfermería y cuarentena (enfermería, vestuario, pasillo de cuarentena con el vagón sellado, y la **cuarentena de Tomás**, opcional): **sello rojo**. Tomás (7 años) tiene fiebre y NO se transforma; Leo se sienta junto a él. Ayudarlo (suero + llave de la rejilla) da una pista que ahorra un puzzle. Su ficha queda registrada como único «no transformado».
- Ala C — Talleres y tablero (taller, cuarto de herramientas nuevo, fosa nueva): **sello verde**. El tablero eléctrico da luz a todo.
- Reencuentro con Paz en `maestranza_puesto_sanitario` (sala segura): se abre al reunir DOS sellos cualesquiera. Paz da la credencial del Centro de Nos y la cinta de Paz (opcional). Escena corta: «Tenías la gata. Siempre la tenías.» (sin explicar).
- Tercer sello → portón del **patio de maniobras** (sala nueva `patio_maniobras`: arena del jefe, 2,3–2,6 m, vagones como coberturas). Descríbela con 3 puntos de cobertura, una palanca de desvío, un barril de combustible y un vagón en pendiente (el jefe puede ser herido con el entorno además de balas). El cuerpo completo NO se ve antes del combate.
- Tras el jefe: la mujer de pelo gris y chaqueta verde oliva aplaude lento, sin rostro, a lo lejos; los infectados del patio se apartan; Leo: «Eso no debió pasar.» Tú solo escribes el disparador y esas líneas; Claude decide la puesta en escena.
- Pantalla de fin: «FIN DEL CAPÍTULO 4 — La Maestranza. Skull cayó. Alguien lo vio caer, y aplaudió.»

CONTRATO DE ZONA (todo obligatorio)
- 11 a 13 salas jugables + la arena del jefe. Cada sala con al menos 2 conexiones (máximo 2 rincones sin salida).
- 2 bucles, 2 atajos de un solo lado (se abren desde la otra cara), 2 rutas a cada objetivo principal (corta y peligrosa / larga y segura).
- Al menos 3 lugares que solo se abren después de otra ala («volver atrás es premiado») y al menos 2 salas u rincones opcionales con recompensa.
- Ningún objeto clave a la vista en el suelo: contenedor, mueble, puzzle o enemigo que lo suelta.
- Al menos 8 puzzles de al menos 5 tipos distintos.
- Los 3 sellos son INDEPENDIENTES: cada uno se consigue solo con cosas de su propia ala. Muestra explícitamente las dos órdenes A→B→C y C→B→A.
- Alturas y tamaños: sala por sala una tabla con ancho×fondo en metros y altura del techo. Salas de tamaños MUY distintos (un pasillo largo y angosto, un galpón grande y alto, una sala pequeña en L, etc.). Verticalidad (escalera, balcón, pasarela, entrepiso) en al menos 6 salas. REGLA DE CABEZA LIBRE: la altura del techo debe ser como mínimo (altura del piso elevado + 2,4 m). Ejemplo: piso elevado 2,3 m exige techo ≥ 4,7 m. Esto falló en el capítulo 3.
- Pistas de Leo por sala: N1 conducta no verbal (mira/maúlla), N2 máximo 12 palabras, N3 solución explícita solo con el botón AYUDA. Sin flechas amarillas permanentes dentro de la zona.

REGLAS DEL MOTOR (si las ignoras, Claude tiene que rehacerte el diseño)
- Tipos de puzzle disponibles: (0) cerradura de código numérico; (1) tablero de fusibles/objetos requeridos; (2) secuencia de palancas (se accionan por ID y en orden); (3) contenedor con REGISTRAR (opcionalmente se abre tras una bandera). Además: puertas con llave, puertas de un solo lado (atajo), puertas que exigen una bandera, y combinar dos objetos de la mochila en uno. NO inventes mecánicas nuevas (no carros que se empujan, no cuerdas, no sigilo, no minijuegos, no físicas).
- Banderas: `unlocked:<id>` (se activa al resolver un puzzle o abrir una cerradura), `talked:<nombre>` (hablar con alguien), `puzzle:<id>:code_solved|lever_solved|fuse_solved`. Los sellos se llaman `unlocked:maestranza_sello_azul`, `..._rojo`, `..._verde`. Usa ese patrón y no inventes otros.
- IDs: salas en snake_case; puzzles `maestranza_<objeto_o_mecanica>`; puertas `door_<origen>_<destino>`; cerraduras `lock_<objeto>`.
- Ítems que YA existen (úsalos): `ammo_9mm`, `ammo_shells`, `ammo_rifle`, `ammo_grenades`, `ammo_rockets`, `handroll` (curación), `sushi` (curación), `fuse_10a`, `fuse_station_a`, `fuse_station_b`, `gate_key`, `office_key`, `engineer_key`, `signal_key`, `signal_pin`, `manivela`, `eje_oxidado`, `manija_reja`, `radio_cell`, `map_maestranza`. Si necesitas un ítem nuevo, márcalo «NUEVO» en una lista aparte («Ítems nuevos que Claude debe crear») con ID, nombre visible y descripción de 1 frase. Nunca uses un ID que no esté en esta lista sin marcarlo.
- Enemigos disponibles: `infected` (común), `infected_pale` (pálido, tumbado), `infected_worker`, `infected_soldier` (casco, aguanta más), `infected_fast` (corredor), `infected_heavy`, `infected_burnt`. Estados posibles: de pie, tumbado, comiendo, cadáver. El jefe es el único «Skull» (nadie lo nombra en ningún texto del juego; en el documento de diseño llámalo «el jefe del patio»).
- Zonas con fondo prerenderizado no admiten geometría sólida nueva: las salas nuevas de la Maestranza son «vivas», así que no te afecta. No propongas cámaras ni coordenadas: eso lo hace Claude.
- Rendimiento Android: salas pequeñas, pocas luces. No más de 5 infectados por sala (el patio y la arena pueden llegar a 6).

CANON QUE NO SE PUEDE ROMPER
- El origen de la infección NUNCA se explica. Nadie dice «Skull». El vagón del Centro de Nos sigue sellado todo el capítulo (precinto intacto; no se abre ni se ve su interior).
- No nombrar a Rosa en ningún texto de la Maestranza. No nombrar a Kiara ni a Nala (fueron eliminadas del juego).
- La mujer de chaqueta verde: solo testimonios y reacciones; nunca se le ve el rostro ni se la identifica.
- Los gatos son inmunes; Leo no es atacada. No usar cruces rojas ni blancas como símbolo médico (el juego usa un rombo con pulso).
- Paz NO pregunta por Isabella por radio hasta el reencuentro (pregunta por sobrevivientes en general).
- Horarios: respeta la línea de tiempo de GUION.md (los 8 documentos van de 13:55 a 16:12).
- Tomás: figura en la lista del tren sanitario de Buin («Muñoz, Tomás, 7 años»). No contradigas eso.

DOCUMENTOS NUEVOS QUE DEBES ESCRIBIR (texto exacto, 2 páginas como máximo cada uno, con ID, autor, hora, sala donde se encuentra y uso)
`maestranza_jorge_diary_2` (diario de Jorge, parte II, opcional, sobre el desvío), `maestranza_tomas_file` (ficha de Tomás), `maestranza_paz_tape_1`, `_2`, `_3` (cintas de Paz, opcionales), `maestranza_yard_plan` (plano del patio: da el mapa de zona), `maestranza_gate_order` (orden de bloqueo del portón: explica los tres sellos). Más los documentos que pidan tus propios puzzles (pistas): dos pistas físicas en lugares distintos por cada puzzle.

FORMATO DE LA RESPUESTA (importante: el archivo es largo)
1. Entrega el archivo en DOS bloques de código separados, cada uno con el título `docs/zonas/cap4_maestranza.md (parte 1 de 2)` y `(parte 2 de 2)`. Parte 1: secciones 1 a 6 (resumen, grafo+ASCII, tabla de puertas, hub/alas/bucles/atajos, tabla de tamaños y alturas, objetos y llaves). Parte 2: puzzles, pistas de Leo, mapa de zona, enemigos y recursos, documentos con texto exacto, cámaras/aspecto (en texto, solo intención), variante cooperativa (2 líneas por puzzle), lista de ítems nuevos, checklist.
2. Si te quedas sin espacio, termina el bloque en una línea limpia y escribe fuera del bloque solo la palabra CONTINÚA. Cuando te diga «sigue», retoma exactamente donde cortaste.
3. No pongas texto de relleno ni resúmenes motivacionales. No digas que algo está «subido», «commiteado» o «terminado».

AUTO-REVISIÓN OBLIGATORIA (inclúyela como última sección del archivo, «Verificación del diseño»)
a) Tabla de alcanzabilidad: para las dos órdenes A→B→C y C→B→A, lista qué objetos y pistas se tienen antes de cada puerta o puzzle. Si alguna llave solo se consigue después de su propia cerradura, rediseña antes de entregar.
b) Cada ID de ítem usado existe en la lista de ítems existentes o está en «Ítems nuevos».
c) Cada sala con piso elevado cumple la regla de cabeza libre (techo ≥ elevación + 2,4 m).
d) Ningún texto nombra a Rosa, Kiara, Nala ni dice «Skull»; el vagón sigue sellado.
e) Cada uno de los 3 sellos es alcanzable sin tocar las otras dos alas.
f) Conteo final: salas, puzzles (con tipos), bucles, atajos, salas con verticalidad, opcionales.

Empieza ahora por la parte 1.
