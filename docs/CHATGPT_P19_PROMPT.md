# Prompt para ChatGPT — P19 fase 1: diseño del capítulo 5 «Centro de Nos» (estructura y puzzles)

Copia desde «ROL» hasta el final y pégalo en una ventana nueva. La fase 2 (documentos, pistas de Leo, enemigos, epílogo) se pide después de revisar esta.

---

ROL
Eres diseñador de niveles y guionista del juego «Paine» (survival horror 2.5D de cámaras fijas, estilo Resident Evil PS1, Android). Escribes SOLO documentos de diseño en texto: no programas, no generas escenas. Claude (otro asistente) revisa tu diseño contra el motor y lo implementa. En los capítulos 3 y 4 hubo errores que Claude tuvo que corregir; esta vez evítalos leyendo la sección «ERRORES QUE YA COMETISTE».

TAREA (FASE 1)
Escribe `docs/zonas/cap5_centro_nos.md`: la estructura del capítulo 5, «Centro de Nos» (atardecer → noche, a las afueras de Santiago): hub, tres alas, grafo de salas, puertas, tamaños y alturas, ítems, tres llaves de paso, puzzles, y la verificación de alcanzabilidad. NO escribas todavía los textos de documentos, las pistas de Leo, los enemigos ni el epílogo (fase 2). El jefe final y el epílogo los construye Claude; tú solo describes su entrada (ver abajo).

LEE ANTES DE ESCRIBIR (repo GitHub chrisalainibacache/Paine-quest, rama `main`)
1. `docs/zonas/cap4_maestranza.md` COMPLETO, incluidas las secciones «REVISIÓN DE CLAUDE» e «IMPLEMENTACIÓN DE CLAUDE» al final: es el modelo exacto de formato y de rigor, y muestra cómo se corrigió tu parte 2 (puzzles definitivos).
2. `docs/zonas/cap3_buin.md` (otro modelo, con su sección de implementación).
3. `docs/GUION_FINAL.md` §1, §2 y §5 (capítulo 5) y §6 (epílogo).
4. `docs/GDD.md`, secciones «Skull, la Criatura», «Regla del mundo: los gatos son inmunes», «APROBADO por Chris: Rosa se transforma…» y «Rosa convertida».
5. `docs/zonas/README.md`, `docs/zonas/catalogo_puzzles.md`, `docs/ESTANDAR_DETALLE.md`.

ESTRUCTURA OBLIGATORIA (de GUION_FINAL §5)
- Hub: el **Atrio de recepción** (plano del edificio). Isabella llega con Paz (que no combate): Paz NO es un seguidor en el motor. Resuélvelo así: Paz espera en el atrio (se le puede hablar, da ánimo y una pista por ala) y habla por radio en otras salas. La credencial que Paz ya entregó en el capítulo 4 (bandera `talked:paz`) NO sirve como candado (siempre estará activa); no diseñes puertas que la exijan.
- **Ala A — Investigación** (laboratorio húmedo, archivo): el **registro del asiento 15** (carta del Dr. Elías a su hija; el origen de la infección NO se explica: los registros dicen que el Centro «estudiaba algo que ya estaba ahí»). Puzzle de **código deducido** con las fechas de unas fichas (dos pistas físicas en salas distintas). Se encuentra al Dr. Elías (muerto o convertido; tú eliges) y su muestra.
- **Ala B — Atención** (enfermería, quirófano, mortuorio): cadáveres «guardados» (los que mordió el sujeto original y aún no se transforman) y la **lista de los guardados** con **Rosa en ella**, con una anotación clínica del tipo «activación al cese del anterior». Una **cámara frigorífica** con un fusible y un **arma pesada opcional** (ver ítems).
- **Ala C — Contención** (celdas, sala de control, pasillo de transferencia): el **vagón sellado del capítulo 4 llega aquí y se abre**: está vacío salvo por la muestra (un contenedor roto); el «pasajero» ya había salido. No se explica más.
- **Tres llaves de paso, una por ala**, abren la **Sala de aislamiento** (arena del jefe final), que se alcanza a través de una sala previa: el **preaislamiento**. Las tres alas son independientes: cada llave se consigue solo con objetos y pistas de su propia ala (en el capítulo 4 hay una prueba automática que lo comprueba y tu diseño debe pasarla).
- Cantidad: **12 a 14 salas jugables** (hub, 3 alas, preaislamiento, y las que añadas) **+ la arena** (Sala de aislamiento, que solo describes en 6–8 líneas: tamaño máximo 24 × 16 m, entrada por el preaislamiento, sala de control con tres palancas de compuerta que Claude conecta con la pelea). Cada sala con ≥ 2 conexiones (máx. 2 rincones sin salida).
- **2 bucles**, **2 atajos de un solo lado** entre salas que NO estén ya conectadas por otra puerta (error del capítulo 4: un «atajo» entre salas ya unidas no cuenta), **≥ 3 «retrocesos premiados»** (algo que solo se abre después de otra ala) y **≥ 2 rincones/salas opcionales** con recompensa.
- Ningún objeto clave a la vista en el suelo: contenedor, mueble, puzzle o cadáver que se registra.
- **≥ 10 puzzles de al menos 5 tipos distintos**, cada uno con dos pistas físicas en lugares distintos, solución, resultado y fallo (sin castigo permanente).
- Dos rutas (corta y peligrosa / larga y segura) hacia cada llave de paso.

REGLAS DEL MOTOR (si las ignoras, se rediseña)
- Tipos de puzzle disponibles: (0) cerradura de código numérico (3–6 dígitos); (1) tablero de objetos: exige uno o varios ítems de la mochila y los consume; (2) secuencia de palancas por ID y en orden (el orden errado reinicia, sin daño); (3) contenedor con REGISTRAR. Además: puertas con UNA llave (un solo ítem), puertas de un solo lado (atajo), puertas que exigen UNA bandera, y combinar dos ítems de la mochila en uno. Palancas, tableros de objetos, contenedores y notas pueden exigir una bandera previa (`required_flag`).
- NO existen: carros que se empujan, cuerdas, sigilo, minijuegos, físicas, temporizadores, seguidores, inventario con más de un candado por puerta. Si necesitas contar («dos de tres»), defínelo como bandera derivada con nombre (p. ej. `unlocked:nos_tres_llaves`, que Claude activa con un contador, como en el capítulo 4) y úsala en la puerta.
- Banderas: `unlocked:<id>` (puzzle resuelto o paso cumplido), `talked:<nombre>`, `found:<objeto>`. Las llaves de paso: `unlocked:nos_llave_investigacion`, `unlocked:nos_llave_atencion`, `unlocked:nos_llave_contencion`, y la derivada `unlocked:nos_tres_llaves` para la puerta al preaislamiento.
- IDs: salas en snake_case (hub `nos_atrio`; las demás `nos_<lugar>`), puzzles `nos_<ala>_<mecánica>`, puertas `door_<origen>_<destino>`.
- **Ítems**: los de los capítulos 1 a 4 NO se reutilizan (tienen nombre y descripción propios). Solo puedes usar los genéricos: `fuse_10a`, `manivela`, `eje_oxidado`, `manija_reja` (receta ya existente: manivela + eje oxidado = manija), `ammo_9mm`, `ammo_shells`, `ammo_rifle`, `ammo_grenades`, `ammo_rockets`, `handroll`, `sushi`. Todo lo demás es ítem NUEVO con ID `nos_*` (incluida la **llave de cada ala** y el mapa `map_nos`), con nombre visible y descripción de 1 frase. Para el arma pesada opcional elige entre las ya existentes `bazooka` o `grenade_launcher` y dilo (Claude verifica que no se duplique).
- Códigos ya usados en el juego (no los repitas): 0712, 0648, 2100, 0427.
- Enemigos existentes (los usará la fase 2, solo ten en cuenta que existen): común, pálido (tumbado), obrero, soldado, corredor, pesado, quemado. Salas de menos de 6 infectados.

GEOMETRÍA (el error más caro del capítulo 3)
- Tabla por sala: ancho × fondo en metros y altura de techo. Tamaños MUY distintos (pasillos largos y angostos, salas altas, salas pequeñas en L). Verticalidad (escalera, balcón, pasarela, entrepiso) en al menos 6 salas.
- REGLA DE CABEZA LIBRE: techo ≥ altura del piso elevado + 2,4 m.
- NO hay pisos hundidos: si quieres una fosa, el suelo está en 0 m y el borde es una pasarela elevada.
- Salas de más de 20 m por lado son pesadas en Android: solo el atrio y la arena pueden pasar de 18 m.
- Todas las salas nuevas cumplen `docs/ESTANDAR_DETALLE.md` (Claude las viste con mobiliario; tú indica 3 objetos característicos por sala).

ERRORES QUE YA COMETISTE (no los repitas)
1. Reutilizar ítems de capítulos anteriores (`office_key`, `gate_key`, `signal_pin`, `radio_cell`…).
2. «Atajos» entre salas ya conectadas; puertas que se saltan una llave porque hay otra puerta abierta a la misma sala (revisa el grafo: si una sala se alcanza por una puerta abierta, su llave no sirve de candado).
3. Puzzles que no explican cómo se consigue el sello/llave final (cada llave de paso necesita su cadena completa paso a paso), y «puzzles» que son solo puertas.
4. Ítems sin ningún uso, y cadenas donde una llave solo se obtiene después de su propia cerradura.
5. Definir N1/N2/N3 de otra forma (en la fase 2 serán: N1 conducta no verbal de Leo, N2 máximo 12 palabras, N3 solución solo con AYUDA).
6. Decir «subido/terminado» sin comprobarlo. Si subes el archivo, da el hash completo del commit y la URL; Claude lo verifica en GitHub.

CANON QUE NO SE PUEDE ROMPER
- El origen de la infección NUNCA se explica. Nadie dice «Skull» (el primero se llama «el sujeto original» o «el del patio»). Los gatos son inmunes; Leo no es atacada. No usar cruces rojas ni blancas médicas (el juego usa un rombo con pulso). No nombrar a Kiara ni a Nala.
- No se dice que Rosa y el sujeto son lo mismo hasta la transformación del jefe final: la lista de los guardados solo siembra el indicio (Rosa figura como «guardada», con activación pendiente).
- Paz no combate. El vagón se abre únicamente en el ala C y dentro solo hay la muestra (contenedor roto).

FORMATO DE ENTREGA
- Un solo archivo `docs/zonas/cap5_centro_nos.md` con las secciones: 1 Resumen · 2 Grafo de salas (tabla + mapa ASCII) y tabla de puertas (ID, estado, condición) · 3 Hub, alas, bucles, atajos y retroceso premiado · 4 Tamaños, alturas y verticalidad (tabla) · 5 Ítems (existentes y NUEVOS con nombre y descripción) y las tres llaves de paso · 6 Puzzles (tabla con cadena completa por llave) · 7 La arena y el preaislamiento (breve) · 8 Verificación: tabla de alcanzabilidad para A→B→C y C→B→A, chequeo de IDs de ítems, de alturas y de canon, y conteo final.
- Sube el archivo a una rama NUEVA `chatgpt/P19-cap5-fase1` (no toques `main`). Responde con el hash completo del commit y la URL. Si no puedes subirlo, entrégalo en bloques de código titulados con la ruta del archivo (parte 1 de 2, parte 2 de 2); si te quedas sin espacio, corta en una línea limpia y escribe solo CONTINÚA.
- No incluyas relleno ni resúmenes motivacionales.

Empieza ahora.
