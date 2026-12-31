# Paine — Documento de diseño (GDD)

> Documento vivo. Cada decisión de diseño importante se anota aquí antes de programarla.

## 1. Concepto

**Paine** es un survival horror en 3D con **cámaras fijas por sala** (2.5D al estilo
*Resident Evil 3* de PlayStation 1), para **Android en horizontal**.

**Isabella** y su gatita **Leo** despiertan en Paine (Chile) después de que *algo pasó*:
la gente se convirtió en infectados. Intentan salir siguiendo la línea del tren hacia
Santiago.

### Pilares
1. **Espacios cortos y cerrados.** Nada de mundo abierto: salas pequeñas con muros,
   rejas, vagones o escombros que las cierran. El escenario guía al jugador.
2. **Cámara cercana y cinematográfica.** Cada sala tiene 1–3 cámaras fijas que encuadran
   a Isabella de cerca; la cámara cambia (corte seco) al cruzar zonas invisibles.
3. **Tensión con recursos escasos.** Poca munición, curación limitada, guardado manual
   en máquinas de escribir.
4. **Look PS1, no "Roblox".** Texturas sucias de baja resolución, niebla, luz cálida de
   sodio, filtro de pantalla con tramado. Nada de colores planos ni bloques lisos.
5. **Rendimiento primero.** 60 fps estables en el teléfono. Una sala cargada a la vez.

## 2. Historia (capítulos 1 y 2)

> **Nombres (decisión de Chris, noviembre):** la protagonista se llama **Isabella** (antes
> "Cony") y su hermana **Paz** (antes "Javiera"). Los archivos internos conservan `cony`
> (`cony.glb`, `cony_animations.res`); en todo texto del juego y de los documentos se usa
> Isabella y Paz.

**Por qué viaja Isabella:** su hermana **Paz** vive en Santiago. A las 22:10 le escribe:
«Dicen en la tele que esta noche pasa un tren de evacuación por Paine. Súbete con Leo.
Te espero en Alameda.» El juego empieza con esa intro (se muestra una vez, al llegar).

### Línea de tiempo (viernes) — las notas deben respetarla
| Hora | Qué pasó | Dónde se cuenta |
| --- | --- | --- |
| 6:30 | Sale el tren D-16008 Paine–Alameda (212 pasajeros). Sube un hombre con la mano vendada (asiento 15, coche 3). | Boleto con un mensaje |
| 6:41–6:48 | Mordidas en el coche 3. El conductor lo cierra. El maquinista **Jorge Muñoz** mete el tren al desvío a propósito, antes de Linderos, para que no llegue a Santiago. | Planilla del conductor, Nota del maquinista |
| 7:05 | Llaman de Buin: el tren nunca pasó. | Libro de la boletería |
| 7:12 | Pasajeros mordidos vuelven caminando por la vía. Uno muerde a otro en el andén; el guardia **don Héctor** dispara (el reloj de la sala de espera queda con un balazo, parado a las 7:12). | Libro de la boletería, reloj |
| 7:20–7:40 | Héctor, herido, se encierra en la bodega y se convierte. **Rosa** (boletería) deja su pistola y balas en el escritorio. | Libro de la boletería |
| 7:50 | Un pasajero escribe la nota del andén. | Nota arrugada |
| 13:00 | El jefe de estación **Raúl** cierra el portón sur; la llave queda en la bodega con Héctor. | Diario del jefe de estación |
| Tarde | Aviso oficial: «un tren de evacuación pasará esta noche». | Aviso de la estación |
| 23:00 | Rosa escribe abajo: el tren no vendrá, cerraron la línea en Buin. | Aviso (2ª página) |
| 23:40 | **Llega Isabella** con Leo. Capítulo 1. | Intro del andén norte |
| Medianoche → amanecer | Capítulo 2 por la vía hasta la casa de cambios y el vagón reventado. Termina en negro: CONTINUARÁ. | Intro de la vía norte, finales |

Geografía (Línea Sur, de sur a norte): Hospital – **Paine** – Linderos – Buin – … – Alameda.
Santiago queda al **norte**; todo el viaje es hacia el norte por la vía.

### Capítulo 1 — La estación de Paine
Isabella llega a la estación vacía buscando un tren a Santiago. La estación es un **hub de diez salas** (ver §8). Sin puzles de fusibles, palancas ni válvulas: un **objeto de paso** (la llave del candado, en el cajón de la mesa de Raúl, en la bodega) y un casillero opcional (0712, solo munición). Objetivo: bajar a la vía por la rampa del andén sur, cerrada con candado. El mapa de zona está en el estante de la oficina del jefe.

**Escalada en tres tiempos**
- *Señal:* andén norte en calma; con la pistola, algo pesado camina sobre el techo de la sala de espera.
- *Amenaza:* **Raúl**, el jefe de estación, mordido, habla con Isabella a través de la puerta «BAÑO PERSONAL» de su oficina (primera voz humana; no abre; dice dónde está la llave). Una puerta trancada del pasillo arrastra pies.
- *Estallido:* al sacar la llave del cajón en la bodega ceden la barra y entran 4 infectados, además de don Héctor. Un bolso deja balas. Después, el andén sur (sala segura) y la reja.

**Hilo de Paz:** dos mensajes (23:52 y 00:31) que cambian el objetivo: Paz no espera en Alameda, a ella también la sacan en buses. «No vengas a la estación.»
**Milicia (parche MILICIA):** el cabo **Fuentes** (bodega) deja su libreta: salió de Buin con el sargento Rojas y «algo alto» lo siguió por la vía. **Rosa** se fue caminando a Buin (mensaje en el espejo de los baños, linterna vista desde la cabina).
Leo da señales y maúlla; la instrucción explícita se reserva para AYUDA. El capítulo termina cuando Isabella baja a la vía desde el andén sur.

### Capítulo 2 — Las vías
Isabella y Leo siguen la vía hacia el norte, de noche, con el resplandor del tren de las 6:30 al fondo. Un solo objeto de paso: la **llave del maquinista** (estuche del conductor, en el vagón), que abre el candado del galpón de carga. Sin puzles; el fuego es escenografía. La vía se divide en un desvío: el ramal termina en un tope de vía donde el último vagón quedó descarrilado. El túnel por donde llegaron se vino abajo apenas salieron: la boca queda libre y el derrumbe llena el tubo un metro adentro, hasta la bóveda (así se entiende por dónde pasaron y por qué no hay vuelta atrás). La primera vez que se entra, antes de la intro, retumba el derrumbe: golpe grave, polvo que sale por la boca y vibración del teléfono (sin mover la cámara, para no desfasar el fondo prerenderizado); la intro abre con «Detrás, el túnel se vino abajo.». Las vías nunca terminan en una pared.

**Escalada en tres tiempos**
- *Señal:* intro con el último mensaje de Paz; junto a la entrada, Hernán y su señora («Contesta»); en la caseta, un café con el teniente Salinas («Café»); Skull cae en el tren; en el vagón, el **sargento Rojas**, miliciano moribundo en su asiento (habla, da la pista y se levanta infectado).
- *Estallido 1:* al sacar la llave del estuche suben 3 infectados por el extremo este del coche. Después, el galpón: Salinas la borra de su lista y el vagón lo parte contra el tope («La lista» y «El tope»); recién ahí Skull puede entrar. En la pasarela, Paz le escribe «No mires» y se oye a Skull detrás de la puerta por la que entró: en la escena no se lo ve (Chris, 31-12: «no tiene sentido porque después desaparece»), y entra por ahí al volver la luz.
- *Estallido 2:* paso bajo nivel en apagón: algo enorme camina sobre el techo; al cruzar la mitad aparecen 2 infectados más a la espalda.
- *Cierre:* casa de cambios (sala segura). **Jorge**, el maquinista, golpea tras la puerta del cuarto de relés («JORGE MUÑOZ. NO ABRIR.») (su radio salió de la sala). Afuera hay un vagón cerrado, reventado desde adentro: la lista tachada, su nombre al final y una mano hundida en el fierro que calza con la suya («El vagón»). Skull entra, no la ve, y se lleva arrastrando a un miliciano vivo; el teléfono suena y la pantalla queda negra. El capítulo 2 **no es el final**: sigue con Buin (capítulo 3), La Maestranza (4) y Santiago (5), que llegan después de la versión de Google Play.

### Moribundos que hablan, gente que huye y la milicia (S5, diciembre)
- **No hay «carabineros»: es la milicia** (parche MILICIA). Nombres internos (`corpse_carabinero`, `carabinero_notebook`) se mantienen; el texto visible dice milicia / miliciano.
- **Moribundos que hablan** (`start_state = "dying"`, `actors/enemies/dying_survivor.gd`): un infectado en estado DYING es una persona viva, herida, que respira, tose y no recibe daño. Isabella lo interroga (ENTRAR), él habla, entrega su ítem una sola vez y muere; tras una cuenta regresiva (o la bandera de estallido, solo si ya habló) **se levanta infectado** (`turn()`, estado RISING). Si se recarga la sala tras hablar, queda tendido. Son tres: **cabo Fuentes** (bodega, sentado contra la pared, entrega la escopeta y la bandera `found:shotgun`), **sargento Rojas** (vagón, sentado en el asiento, Mauser) y **don Lucho** (cuarto de drenaje, sentado contra la pared, 15 balas de 9 mm; no es sala segura).
- **Gente viva que huye** (`levels/kit/fleeing_survivor.gd`, `k.runner`): al pisar una zona (`flag_zone`) un sobreviviente aparece y cruza la sala corriendo mientras grita (`Dialogue.shout`, subtítulo que no pausa ni quita el control). No es enemigo ni tiene colisión; una vez cruzada la sala no vuelve. **Arturo** (andén; su grito final es de infectado y su cadáver aparece boca abajo en `track_north`), **Hernán** (pasillo de servicio; su escena final y el teléfono en `derailed_train`) y un **ferroviario anónimo** en overol naranja (`convoy_side`; tras él sube un infectado rápido). Arturo, Hernán y la muchacha ya no corren: tienen escena de encuentro (más abajo). Pueden cruzar salas seguras, pero nunca se salvan vivos ahí.
- Regla: nunca infectados en salas seguras; los moribundos y corredores no cuentan como tales.

### Voz y tono de los capítulos 1 y 2 (decisiones de Chris, diciembre)
- Guion de referencia: `docs/GUION_MEJORADO.md` (biblia de voz, reemplazos y su sección «DECISIONES DE CHRIS», que manda). Tono: tenso, triste y cansado.
- **Sin humor negro.** Isabella puede soltar un chiste nervioso corto, nunca burlándose de muertos. Groserías moderadas en español de Chile («mierda», «chucha», «puta»; «conchetumadre» solo en un pico de terror): jamás insultos a grupos, sexuales ni en Leo. Se declaran en el cuestionario de clasificación de Play.
- **Isabella habla más** (unas 25 líneas en dos capítulos, cortas). **Paz** usa estilo chat solo en su último mensaje («te quiero hermanita»).
- **La muchacha es la hija de Arturo** (sale de la lista del tren sanitario del cap. 3). Mientras no exista la escena de la casa de cambios, el corredor del costado del convoy es un **ferroviario anónimo** que avisa del rápido.
- **Caja de diálogo:** cada hablante sale con su nombre y su color (`Dialogue.SPEAKERS`): Isabella arena cálido, Raúl ocre, Fuentes y Rojas verde militar apagado, Jorge celeste frío, Lucho gris cálido, Arturo/Hernán/muchacha crema; Leo, Paz y Rosa como antes. Solo cambia el color del nombre (Leo, Paz y Rosa siguen tiñendo también el texto).
- Límites: cada línea de diálogo ≤ 70 caracteres (con prefijo) y cada nota ≤ 4 frases; `tests/systems_test.gd` revisa el largo y que no aparezca «carabinero».

### Leo: guía y la última aventura (decisión de Chris)
Leo es la gata de Isabella. **Este juego es su última aventura**: todo lo que hace Leo se
escribe con ese cariño.
- **Guía:** si Isabella se queda quieta ~5 s, Leo camina hasta la pista activa de la sala
  (`levels/kit/leo_hint.gd`, grupo `leo_hints`), se sienta mirándola y maúlla. Al acercarse
  Isabella, Leo le explica qué hacer (una vez por pista). Si Leo tiene algo nuevo que decir,
  el botón ACCIÓN muestra **LEO**.
- **Habla:** sus líneas empiezan con `Leo: ` y salen en verde con su nombre. Habla bajito,
  tierna y segura: conoce el camino, huele el peligro y ve en la oscuridad.
- **Avisa:** bufa a los infectados cercanos, aunque se hagan los muertos.
- **Aspecto y movimiento (S8, pedido de Chris: «que se vea más real»):** modelo en metros reales (antes
  armadura ×100 y nodo ×0,1; en el teléfono las patas no se movían), pelaje gris plomo liso (sin rayas, decisión de Chris) procedural con
  pecho y patas blancos (`shaders/leo_fur*.gdshader`) y 4 capas de pelo corto, ojos con iris verde y pupila
  vertical que se dilata con poca luz o alerta, 3 bigotes finos y cortos por lado, que de lejos se desvanecen. Animaciones propias horneadas con
  `tools/bake_leo_animations.gd` (`leo_animations.res`): caminar, trotar, galopar (patas traseras juntas,
  espalda que se estira), sentarse, echarse (tras 25 s quieta), bufido (lomo arqueado, cola erizada) y
  acicalarse (sentada, cada 9–16 s). Velocidades de marcha 0,6 / 1,3 / 3,2 m/s = velocidad natural de cada
  clip (speed_scale ≈ 1, sin patinar). Capa procedural (`leo_body.gd`): cola que se mece (más rápido si
  está alerta), cabeza que mira al infectado más cercano o a Isabella, sacudida ocasional de cabeza (el
  modelo no tiene huesos de orejas) y respiración lenta.
- **Pistas sembradas (no decirlas en voz alta):** nadie ataca a Leo; Leo nunca se cansa;
  sus ojos brillan en la oscuridad; dice "siempre te he llevado yo".

### Cinemática de apertura (decisión de Chris, noviembre) — guion
Se muestra **una sola vez**, al empezar una **partida nueva** (nunca al continuar), antes de las líneas de
introducción del andén. **~7,5 s de video HD** (prerenderizado, sin personajes) + **~3 s de título** en el motor.
Se renderiza con `tools/prerender/render_cinematic.gd` (la misma técnica de los fondos del capítulo 1).
Tono: la estación de Paine de noche, vacía, **algo anda mal**; Leo e Isabella todavía no aparecen.
1. **0–2,5 s** — cámara baja junto a la vía, saliendo del túnel oeste; el andén vacío, el letrero PAINE,
   niebla; la luz de sodio **titila**. Viento lejano y zumbido eléctrico.
2. **2,5–5,5 s** — la cámara avanza despacio entre los pilares, ganando altura; los pilares pasan como cortinas.
   Cada caída de luz va con un chasquido eléctrico.
3. **5,5–7,5 s** — se detiene frente a la puerta de la sala de espera (la única ventana encendida). Fundido
   a negro con el viento que baja.
4. **Título (3 s, en el motor):** «PAINE» y debajo «Viernes · 23:40». Después, las líneas de intro de Isabella.
Reglas: saltable con un toque (tras 1 s); sin diálogo; el video vive en `assets/video/intro.ogv` (Theora + Vorbis).
La **cinemática de Skull** (puerta que estalla, capítulo 2) es otra pieza y sigue su propio ticket (T9).

### Kiara y Nala — **eliminadas** (decisión de Chris, 2026-11-26)
Se quitaron la escena, las perras y todas sus líneas; el tiempo se invierte en niveles no lineales y guion. No volver a nombrarlas. El potrero ahora es una sala de exploración con un eco de Skull (ver `docs/GUION_FINAL.md`).

### Skull, la Criatura (decisión de Chris, noviembre)
**Se llama Skull** (nombre de código y de diseño; en el juego nadie lo dice hasta que Chris lo decida). Una amenaza que **busca a Isabella** a lo largo del juego y que **nunca se ve**
(al menos hasta el encuentro). Es un recurso tipo «perseguidor»: lo que no se ve da más miedo.
- **No tiene relación con el pasajero del asiento 15 ni con el vagón del Centro de Nos** (ese misterio
  sigue su propio camino hacia el capítulo 5). Es una amenaza aparte.
- **Cinemática de entrada (capítulo 2):** al empezar el capítulo se muestra **una sola vez** una escena
  corta: en un lugar desconocido, que no volveremos a ver, la criatura **rompe una puerta**. Solo vemos
  la puerta, el polvo, la luz que titila y una **sombra enorme**. Va **en vivo** dentro del motor (no
  prerenderizada: ChatGPT no puede renderizar y no queremos inflar el APK). Ver ticket T9.
- **Ecos:** durante los capítulos 2 y 3 hay señales sueltas (un golpe lejano, Leo erizándose sin razón,
  un rugido apagado). Usan los sonidos reservados `creature_*` de `docs/AUDIO_PLAN.md`.
- **Encuentro:** **sí habrá**. Propuesta: en el **capítulo 4 (La Maestranza)**, como persecución o
  jefe final del capítulo. Lo diseña el ticket T1 (el «enemigo o jefe nuevo» del capítulo 4 es ella).

### Regla del mundo: los gatos son inmunes (decisión de Chris, noviembre)
**Los gatos son inmunes a los infectados:** no se contagian y los infectados no los atacan (tampoco Skull). Por eso nadie ataca a Leo y puede
caminar entre ellos. **No se explica por qué** (queda como misterio para la parte 2, junto al origen de la infección). Se puede sembrar en
notas y diálogos sin explicarlo (p. ej. alguien que vio un gato durmiendo junto a un infectado). Leo no lo dice en voz alta.

### Skull: cómo se ve (diseño, noviembre)
ChatGPT **no puede dibujar a Skull** (sus normas de contenido lo rechazan), así que **no se le piden imágenes**. El aspecto lo define Claude
y se arma con piezas simples en el motor (`levels/kit/skull_body.gd`; capturas en `docs/arte/`). Rasgos: **~2,6 m**, encorvado, **brazos
larguísimos que llegan al suelo y terminan en garras**, **cráneo grande y alargado** que cuelga hacia adelante (cuencas negras, sin ojos),
**púas de hueso en la espalda**, torso flaco con costillas a la vista. **Solo se ve de silueta/sombra y en destellos**; el cuerpo completo
solo en el encuentro del capítulo 4. Estado: prototipo (v0) de forma; el modelo final con textura se afina cuando se acerque el capítulo 4.

### APROBADO por Chris: Rosa se transforma en Skull en la batalla final
Idea de Chris (aprobada): **Rosa es, en realidad, Skull**, y se la ve transformarse en la **batalla final**. Para que encaje **sin tocar la línea de tiempo**
(el maquinista vio a un «sujeto grande» el viernes por la mañana, el ejército lo reportó «al sur del puente» el viernes a las 21:00, y Rosa
estaba en Paine a las 23:00 y dice que la mordieron «en el puente, anoche»), la lectura aprobada es:
- **Hay un Skull original** (el de las notas, el que rompe la puerta en la cinemática). Es el **jefe del capítulo 4**.
- **Rosa fue mordida por él en el puente.** Por eso es «un infectado distinto» (lo que sospecha Leo): su infección es la de Skull y avanza más lento.
- **Rosa lo sabe a medias** («Ándate, niña. Llévate al gato»): intenta avisar y proteger.
- **Rosa los sigue** (su puerta aparece rota más adelante: eco para el capítulo 4 o 5) y en la **batalla final se completa la transformación**:
  Rosa-Skull es el **jefe final**. Es el golpe emocional: la mujer que dejó la pistola en la boletería para Isabella.
- Sigue abierto para la parte 2 por qué Skull busca a Isabella y por qué los gatos son inmunes.
**Aplicado:** Rosa dice que «algo enorme» la agarró en el puente y la dejó «guardada»; avisa («antes de que yo cambie de idea»).
**Por hacer (P3, ChatGPT):** eco en el capítulo 4 o 5 (la puerta del galpón de Buin aparece arrancada **desde dentro**; un parte, una radio o un
soldado lo cuenta), pistas de Rosa en notas, y el **jefe final del capítulo 5: Rosa-Skull**, con la transformación a la vista del jugador.
**Reglas:** (1) **no se dice** que Rosa y Skull son lo mismo hasta la transformación; solo se siembran indicios; (2) el **Skull original**
(jefe del capítulo 4) **muere** en el capítulo 4; (3) Leo sospecha, nunca lo explica; (4) emoción: Isabella no quiere dispararle, y Rosa, por
momentos, todavía es Rosa (frases suyas dentro de la pelea).

### Rosa convertida: referencia visual (imagen de Chris, `docs/arte/rosa_convertida_ref.jpg`)
Chris trajo una imagen de referencia de **Rosa en plena transformación**. Rasgos a respetar: **sigue siendo reconociblemente una mujer** (cara y pelo
de Rosa, ojos rojos brillantes, gesto de dolor y furia), **púas y raíces de hueso/carne que le brotan de hombros, brazos y torso**, el **pecho abierto
con un resplandor rojo** (punto débil para la pelea), **manos con garras largas**, ropa rota (la chaqueta verde oliva de arriba), en un pasillo oscuro con filamentos.
**Cómo se conecta con Skull:** la imagen es la **fase intermedia**; la pelea final avanza hacia el cuerpo de Skull (más alto, encorvado, brazos al suelo,
cráneo pelado, púas en la espalda: `levels/kit/skull_body.gd`). Fases sugeridas: **1)** Rosa a medio transformar (como la imagen), **2)** brota el cuerpo de
Skull y la cara se descarna, **3)** Skull completo con el resplandor del pecho como punto débil.
**Uso:** es **solo referencia** para modelar/pintar en el motor (nada de la imagen se publica en el juego tal cual).

**Rosa sin convertirse** (`docs/arte/rosa_humana_ref.jpg`): mujer de unos **55–60 años**, pelo canoso recogido, rostro cansado y sereno, mirada firme.
Viste una **chaqueta verde oliva tipo militar** con manchas de sangre y **pantalón cargo**. Esa ropa es la que luego se rompe en la transformación.
Detalle de historia: la chaqueta apunta a que **se la dieron o la tomó en el control militar de Buin** (o venía con los soldados); no se explica.
Por eso Isabella le dice y Rosa le dice «niña»: es una mujer mayor, maternal. **Dato de cámara/pelea:** el contraste entre las dos imágenes
(la mujer tranquila y la criatura) es la herramienta emocional del capítulo 5.

### «La señora»: escalera de pistas hacia Rosa (decisión de Chris, noviembre)
En la parte avanzada del juego (**capítulos 4 y 5**), distintos personajes y notas van hablando de **«una señora»** terrorífica **sin saber que es Rosa**.
Es lo que hace que el jugador sospeche, y la **escalera** va de lo vago a lo específico. Nadie dice «Skull» ni «Rosa» hasta el último peldaño.
Quién habla: sobrevivientes y personal de La Maestranza, notas de turno, la radio y **Paz** (que nunca la vio). Tono: miedo contenido, cotidiano.

| Peldaño | Dónde | Qué se dice (borrador; ChatGPT lo escribe) | Qué debe sentir el jugador |
| --- | --- | --- | --- |
| 1 | Inicio del cap. 4, un paciente o soldado | «Por las vías de noche anda una señora. No corre. Camina. Y los infectados le abren paso.» | Curiosidad: ¿quién?, ¿por qué no la atacan? |
| 2 | Nota de turno de enfermería | «Anoche una señora se quedó parada frente a la reja, sin pestañear, tarareando. Los perros no ladraron; se echaron al suelo.» | Algo anda mal con ella |
| 3 | Un sobreviviente (diálogo) | «Era mayor, con el pelo canoso recogido. Tenía una chaqueta verde. Sonreía… y a mí me dio más miedo que el grande.» | Recuerda a Rosa; Isabella lo nota |
| 4 | Cap. 4, tras la muerte del Skull original (radio, nota o sobreviviente) | «Cuando cayó el grande, alguien aplaudió despacito en el pasillo. Una señora. Pregunta por la niña del gato.» | **Terror:** viene por ellas, y Leo se eriza |
| 5 | Paz (cara a cara o radio) | «Un paciente jura que ella lo visitó dormido. Dice que te mira con la cara de alguien que quisiste. Isabella… ¿quién es esa señora?» | Isabella calla y piensa en la puerta del galpón |
| 6 | Cap. 5, justo antes del jefe final | Una grabación o nota firmada: «…sujeto con vínculo directo, Rosa C., boletería de Paine. La infección no avanzó: **esperó**.» | **Confirmación:** la señora es Rosa |

**Decisión de Claude (Chris delegó): el peldaño 4 es una ESCENA EN VIVO** (el 5 queda como diálogo con Paz). Escena «el aplauso» (una sola vez, bandera
`scene:applause`, saltable con un toque, mismo patrón que `levels/kit/rescue_scene.gd`): tras morir el Skull original, la sala queda en silencio y la luz
parpadea. Se oye **un aplauso lento** que viene del pasillo. Leo se eriza y se pega a Isabella. En el **fondo del pasillo** hay un destello: una **silueta de
mujer** de pie (nunca se ve la cara). Por el **altavoz de La Maestranza** (voz tenue, tarareando) sale: «¿Dónde está la niña del gato?». La silueta desaparece
y se corta la luz. Isabella: «Esa voz...» · Leo: «Isabella... no te quedes. Vámonos.» **No se dice el nombre.** Sonidos nuevos (Claude los genera):
`applause_slow_1` y `hum_far_1`; el resto reutiliza `Sfx`.

**Reglas:** (1) los peldaños 1 a 5 **no nombran** a Rosa; (2) **ninguno explica el origen**; (3) en cada peldaño puede haber una **reacción de Leo** (bufa,
se eriza, se esconde detrás de Isabella: es la única vez que Leo tiene miedo); (4) la señora **nunca aparece** hasta la transformación del jefe final,
salvo **un destello** (silueta al fondo de un pasillo) en el capítulo 4; (5) los infectados le abren paso y los gatos (inmunes) no huyen de ella, los perros sí.

### Rosa y Skull en las notas (decisiones de Chris, noviembre)
- **Rosa (capítulo 3):** no se explica cómo llegó de Paine a Buin. Isabella empieza a sospechar de ella y **Leo sospecha más que Isabella**:
  cree que es **un infectado distinto**. La pregunta queda abierta (puede resolverse en la parte 2).
- **La radio** no pregunta por una persona («Constanza» se eliminó): **pregunta si hay sobrevivientes**.
- **Skull en las notas:** además de las cinemáticas y los ecos, **aparece en las notas que se encuentran en el camino** (capítulos 2, 3 y los
  siguientes) como **un infectado más grande y aterrador**: más alto que un hombre (~2,3 m), cara pelada «como una calavera», resiste el fuego
  de fusil, **no corre: espera y busca**. Las notas **no lo nombran** («algo grande», «sujeto de gran tamaño»). Ya está en: nota del maquinista,
  orden del día de Buin y carta de Ana. Toda nota nueva puede mencionarlo, siempre sin verlo.

### Origen de la infección: reservado para la parte 2 (decisión de Chris, noviembre)
**Este juego no explica por qué empezó todo.** Esa respuesta es el centro de una **segunda parte**. En esta primera parte solo
se pueden sembrar preguntas (registros incompletos, rumores, cosas que nadie sabe explicar), nunca respuestas. Skull y el
pasajero del asiento 15 siguen siendo misterios abiertos para la parte 2. Todo texto nuevo (notas, diálogos de Leo y de Paz,
capítulos 4 y 5, epílogo) debe respetar esto.

### Capítulos siguientes (dirección aprobada)
- **Capítulo 3 — Buin (hecho, ver sección 8):** puente del Maipo, control militar abandonado,
  estación de Buin, bodega agrícola, galpón de la viña. Rosa aparece viva (diálogos). Se
  descubre que el "tren de evacuación" era para llevarse a los mordidos a cuarentena.
  Enemigo nuevo: soldado infectado con casco y chaleco. Final: por una radio militar se
  escucha a Paz ("no vengas a Alameda, ven a…") y se corta.
- **Capítulo 4 — La Maestranza (San Bernardo):** el lugar de cuarentena del tren sanitario;
  Paz trabaja ahí. El vagón que nadie abre (del Centro de Nos).
- **Capítulo 5 — Santiago / el Centro de Nos:** se cierra el misterio del pasajero del
  asiento 15. Isabella y Paz juntas.

> **[PENDIENTE DE CONFIRMAR — P3]** El encargo actualizado del 20-11-2026 indica que el pasajero del asiento 15 sigue siendo un misterio para una posible segunda parte. El borrador P3 sigue esa instrucción y no lo resuelve. No se corrige esta línea heredada hasta que Chris decida qué versión queda como canon.
- ~~**Epílogo — La despedida de Leo**~~ (aprobada por Chris; **OMITIDA el 2026-11-30**: el juego termina con la pantalla de fin del capítulo 5).
- **Despedida de Leo (aprobada por Chris):** al amanecer, ya a salvo, Leo
  camina unos pasos hacia la luz por la vía, se da vuelta, maúlla una última vez y se va.
  Isabella entiende. Texto final y dedicatoria: "Para Leo".


### Decisiones tras P3 (noviembre)
**Tomadas por Claude (Chris delegó el detalle):** (1) **Skull mide 2,6 m**; las notas del ejército dicen «≈ 2,3 m» porque es una **estimación**; (2) la **grúa del patio** es la
ventana táctica contra el Skull original (aprobada); (3) **el pasajero del asiento 15 y el vagón del Centro de Nos quedan sin resolver y cerrados durante todo el primer
juego** (misterios de la parte 2; sustituye lo que decía antes «se cierra en el capítulo 5»).
**Confirmado por Chris (noviembre):** (a) **Rosa muere en paz** tras el jefe final (su forma humana reaparece unos segundos); (b) **Paz es personal sanitario de apoyo**
(canon); (c) para la parte 2 se **conservan las semillas A (orden de traslado con dos horas distintas y el origen vacío) y D (destino del asiento 15 corregido sin firma)**;
B y C se descartan.

### Estado de implementación P9 (2026-11-23)
La primera entrega técnica añade una conexión de prueba LAN, no el modo cooperativo jugable completo:
- Codec versionado y limitado por tamaño en `systems/net/net_messages.gd`; transporte ENet para anfitrión/invitado en `systems/net/net_session.gd`; descubrimiento UDP broadcast y unión manual por IPv4 en `systems/net/lan_discovery.gd`.
- Menú «COOPERATIVO (PRUEBA)» con selección de partida, IP manual, ping/pong y señal sonora en `ui/coop/`; se accede desde el título.
- Las líneas adicionales de Ignacia se almacenan en `data/coop/ignacia_lines.tres` y se consultan con `CoopLines.lines_for(room, event)`. La bandera `GameState.cooperative` es falsa por defecto, se guarda/carga y mantiene compatibilidad con partidas antiguas (ausencia de la clave = falso).
- **Fuera de esta entrega:** no hay todavía dos avatares sincronizados, simulación autoritativa, transición de sala, inventario compartido ni reconexión. No presentar P9 como multijugador terminado. Antes de jugar, Claude debe validar el handshake y la señal en dos Android reales; revisar permisos/red local y routers que bloquean broadcast. IP manual es el respaldo.

### Modo cooperativo por Wi‑Fi e **Ignacia** (decisión de Chris, 2026-11-21)
- Chris quiere poder jugar **de a dos, cada uno en su teléfono, con la misma APK**. Primera etapa: **misma red Wi‑Fi** (anfitrión + invitado); por internet queda para después.
- **Nuevo personaje: Ignacia** (jugadora 2). Guion adaptado en `docs/GUION.md` §10 (**aprobado por Chris**: Ignacia, sin apellido, existe **solo en el cooperativo**, donde avanzan juntas toda la partida; en un jugador el guion no cambia; ve a Leo como una gata normal); el diseño del personaje (aspecto, habilidad, equipo) viene **después** de aprobar el guion.
- Reglas de diseño: **dos versiones del mismo guion** (en un jugador no hay Ignacia ni compañera controlada por el juego); los dos jugadores siempre en la **misma sala**; el anfitrión manda (infectados, daño, puertas, banderas); cada teléfono usa **su propia cámara fija**; solo el anfitrión guarda.
- Antes de adaptar el juego: **prueba de conexión** en dos teléfonos (un cubo que se mueve y se ve en ambos) para medir el esfuerzo real.

### Feedback de Chris tras probar la build-129 (2026-11-23): «demasiado lineal»
- **Problemas señalados:** se avanza «hacia adelante todo el tiempo»; los **puzzles son muy básicos**; las **llaves están tiradas en el piso**; las salas son **grandes y rectas**.
- **Dirección pedida:** **mapas de zona** que se encuentran; **salas más chicas, con más curvas y más conectadas**, «casi Resident Evil 3 de PS1», **todo prerenderizado**.
- **Propuesta de Claude (pendiente de V°B° de Chris):** ver `docs/REDISENO_NIVELES.md`: zonas con bucles y atajos, mapa como objeto con pantalla propia, catálogo de puzzles (códigos deducidos de notas, fusibles, palancas, combinar objetos, llaves ocultas en contenedores y en infectados), pistas de Leo a demanda y piloto en el capítulo 1.

### Isabella: sin carcaj y caminar natural (2026-11-23, pedido de Chris)
- **Carcaj, flechas y correa quitados** del modelo de Isabella (`tools/strip_quiver.gd`: borra por piezas de geometría las flechas, el carcaj y la correa que cruza el pecho; el original queda en el historial de git).
- **Caminar más natural:** las animaciones iban más lentas que el cuerpo (los pies patinaban: ~1 m/s al caminar). Ahora la velocidad de la animación sigue a la velocidad real (`WALK_NATURAL_SPEED` 1,0 y `JOG_NATURAL_SPEED` 1,45 m/s, medidas con los pies apoyados) y hay **arranque y frenada suaves** (`ACCELERATION` 9, `DECELERATION` 14 m/s²). Patinaje medido: caminar −0,98 → −0,18 m/s; trotar −0,56 → 0,08 m/s.

### Cinemática de Skull como video renderizado y mochila con estilo del juego (2026-11-24, pedido de Chris)
- **Skull:** la cinemática en vivo (cajas grises) se veía «horrible». Ahora es un **video renderizado** (`assets/video/skull_door.ogv`, 10 s, 15 fps, 1280×544): pasillo de servicio con utilería real CC0 (tuberías, cajas militares, barriles, silla de ruedas), lámpara con jaula que parpadea, niebla volumétrica, charcos, puerta que cede y revienta con fragmentos y polvo, y **solo la silueta** de la criatura cruzando el resplandor rojo. Herramientas: `tools/prerender/render_skull_door.gd` (necesita `render_src/`) y `skull_door_video.sh`. El código de `levels/kit/cinematic.gd` reproduce el video y **conserva los sonidos y tiempos**; si el video falta, usa la escena 3D en vivo de respaldo.
- **Interfaz:** tema nuevo de metal oscuro con borde de bronce, remaches y grano (`tools/ui/build_ui_kit.py`, `build_theme.py`), casillas hundidas, deslizadores de bronce, fondo con viñeta y tipografía Josefin Sans.

### Infectados: violencia fuerte, oído y grupos (decisiones de Chris, 2026-11-24)
- **Problemas señalados:** se ven poco realistas, se mueven raro, son todos iguales, son fáciles de matar, no dan miedo. **Violencia: fuerte.** **Deben venir en grupo** y oír los disparos.
- **Hecho (Claude):** manchas de sangre propias en cada infectado, **heridas que quedan pegadas al cuerpo** en cada impacto (hasta 10), **reacciones según dónde pega** (cabeza / pecho / empujón), **desmembramiento** (la cabeza sale volando con tiro alto o de escopeta; con explosivos también brazos y piernas) con muñones, más sangre al disparar. Código: `actors/enemies/infected_gore.gd`; revisión de arte: `tools/capture_gore.gd`; texturas: `tools/ui/build_gore_textures.py`.
- **Brazos al frente (Claude):** el clip de caminar original dejaba los brazos colgando hacia atrás ("manos cruzadas atrás"). `actors/enemies/infected_retarget.gd` reorienta las animaciones al reposo de cada modelo y adelanta brazos y antebrazos (pose clásica de zombi con vaivén). Prueba: `tests/enemies_test.gd`.
- **Objetos arrojadizos (Claude):** algunos infectados traen un objeto en la mano derecha y lo **lanzan a media distancia (3–8 m)** con arco (gesto de lanzar: brazo atrás y adelante; el objeto sale a 0,5 s). Pálido: 2 **botellas** (6 de daño; se rompen en esquirlas de vidrio con sonido); obrero, bombero y policía: una sola cosa cada uno (10 de daño), **piedra, fierro, ladrillo o botella** según el infectado y siempre la misma (`throw_kind` y `throw_also`; 30-12, Chris: «solo tiran ladrillos, pueden ser más cosas»). La piedra y el fierro no se rompen: quedan un rato en el piso. Modelos en `assets/props/thrown/`. Si Isabella se mueve, el tiro puede fallar y romperse contra el suelo o la pared; un disparo al infectado interrumpe el lanzamiento. De cerca prefieren atacar. Datos en `data/enemies/*.tres` (`throw_kind`, `throw_ammo`, `throw_damage`, `throw_cooldown`, rangos). Código: `actors/enemies/infected_thrower.gd` (decide y suelta), `thrown_object.gd` (vuelo, daño, efectos); sonidos sintetizados con `tools/audio/build_throwables.py`; revisión de arte: `tools/capture_throw.gd`.
- **Heridas sin círculo y soldado rehecho (Claude, 2026-11-26):** las heridas de bala ahora son *decals* proyectados sobre el cuerpo (ya no un disco plano que sobresalía; máx. 6 por infectado). El soldado infectado se rehizo: uniforme de camuflaje boscoso mate, casco de combate sin ala (antes un "sombrero" verde), chaleco con bolsillos y cinturón (`actors/enemies/infected_soldier_kit.gd`, textura `tools/ui/build_camo.py`); en modo Retro usa el modelo vestido y teñido de oliva.
- **Infectados que aguantan el daño (S4b, diciembre):** tras un derribo o al hacerse el muerto, el infectado queda tirado 0,6–1,4 s con espasmos y se levanta a cámara lenta (≈3,4 s); un disparo en los primeros 2/3 lo vuelve a botar. Las heridas de bala (hasta 8 por infectado) ahora se ven en el teléfono (shader en `material_overlay`; los Decal no se dibujan en Compatibility) y cada impacto lanza un chorro de sangre (pool de 4 emisores por sala, más grande en la cabeza). Con la mitad de la vida o menos queda «herido» (clip −20 %, cojera, trompicón); un tiro en la pierna lo hace cojear y lo frena 0,5 s; un tiro en la cabeza que no mata lo echa atrás y lo deja tambaleando 0,8 s. Código: `infected_rise.gd`, `infected_wounds.gd`, `infected_hurt.gd`, `blood_burst.gd`.
- **Movimientos de verdad (Chris, 2026-12-25, tras jugar el dev-46: «se levantan como si levitaran», «corren como si fueran Usain Bolt», «movimientos torpes»):** levantarse, caer de espaldas y cuatro formas de andar son capturas de personas (CMU). Se sienta, apoya las manos, junta los pies y se para; el que muere en el suelo se queda en el suelo. El rápido va a 1,9 m/s (antes 3,2). Los heridos cojean. Entre una postura y otra hay un paso suave (`infected_melt.gd`). El moribundo del asiento del coche se para hacia el pasillo. Fuente: `criatura/fuente/infectados/` y `tools/bake_infected_mocap.gd`.
- **Más movimiento (Chris, 2026-12-21: «Vinish y luego Mixamo»):** se suman el zarpazo (`Zombie_Attack`) y el golpe recibido (`Zombie_Hit`) que traían los modelos vinish sin usar. El ataque se sortea entre mordida y zarpazo con la misma duración (daño y enfriamiento iguales); un tiro al cuerpo alterna `Hit_Chest` y `Zombie_Hit`, y la escopeta también puede usarlo. Cabeza y empujón no cambian. No se suben polígonos: los vinish ya pesan 15–18 mil triángulos. Se quitó el modelo Brute (Chris: «parece un calamar, elimínalo»): el infectado pesado usa el de polera y jeans (Pixelhouse) al 112 % y Hernán, vivo y muerto, el Prisoner con overol gris-verde. Siguiente: animaciones de Mixamo (gatear, levantarse, más muertes), sin subir los archivos crudos a un repositorio público.
- **En manos de ChatGPT (P14):** ruido de las armas, estado ALERT, alerta en grupo y tope de 3 agresores simultáneos.
- **Pendiente (Claude):** más variedad de modelos y ropa, más tipos de proyectil (latas, tubos), sonido distinto por tipo, que se vean mejor en la oscuridad, gatear sin piernas. **Nota de producción:** la violencia fuerte tiene implicaciones de clasificación por edades en las tiendas (ver `docs/store/`).

### Pantalla de título (decisión de Chris, noviembre)
Fondo: **bosque con niebla y la vía del tren al atardecer, con dos figuras caminando hacia el sol** (imagen aportada por Chris, `assets/ui/title_bg.jpg`; respaldo
renderizado con `tools/prerender/render_title.gd`). Título «PAINE QUEST» (el mismo nombre y la misma letra del tráiler, con una raya roja debajo; muestra del 29-12-2026) en **Josefin Sans** fina y espaciada; botones con borde fino y el principal (NUEVA PARTIDA) con
**acento dorado**. Todo alineado a la **izquierda** y un acercamiento muy lento (22 s) del fondo.

### Capítulo 4 — La Maestranza (diseño aprobado por Chris; APROBADO D, 2026-11-21)
> **2026-12-08:** los puzzles de este capítulo se redujeron a una llave (y, en el cap. 1, el casillero de la metralleta). Manda la decisión 10 («Puzzles: diseño mínimo») y la sección «Ritmo y combate».

**Marco temporal propuesto:** sábado por la tarde, continuación inmediata del capítulo 3 y hasta el atardecer. No hay salto de día.  
**Objetivo aprobado:** Isabella sigue la señal de radio y alcanza a Paz dentro de La Maestranza. La meta del capítulo es encontrarla y llegar al puesto sanitario. Paz es personal sanitario de apoyo. Al reunirse, Paz le entrega una credencial de acceso al Centro de Nos y ambas deciden continuar juntas.  
**Lugar:** instalaciones ferroviarias de La Maestranza, San Bernardo. Espacios pequeños y cerrados, conectados por pasillos de servicio, talleres y patios.

La presencia del enemigo grande se construye con sonidos, sombras, daños y testimonios. No se muestra su cuerpo completo hasta el combate del patio de maniobras. En las notas no se usa el nombre «Skull»: se habla de «algo grande», «una figura alta» o «el sujeto». El original es el jefe del capítulo 4 y muere en ese encuentro. Su altura exacta queda pendiente: las notas existentes hablan de unos 2,3 m y la ficha visual de unos 2,6 m.

El vagón rotulado Centro de Nos permanece sellado durante el capítulo 4. Nadie lo abre ni ve su interior. La radio de Paz pregunta si hay sobrevivientes en el sector; no pregunta por una persona específica.

**Encuentro con el Skull original — combate aprobado; implementación y puesta en escena a cargo de Claude**

1. **Búsqueda:** se oye el peso del sujeto sobre las vías; aparece a distancia, no corre y espera a que Isabella cruce entre carros. La cámara no entrega una vista completa.
2. **Revelación:** al entrar al patio, el sujeto queda completamente visible por primera vez. Es mucho más alto que un hombre, de brazos largos y rostro semejante a un cráneo. Los disparos de fusil lo frenan poco; no se debe convertir en un enemigo rápido.
3. **Mecánica ambiental:** Isabella usa el panel de la grúa y el carro de mantenimiento para inmovilizarlo brevemente. La grúa no lo mata por sí sola: abre una ventana para que Isabella complete el combate con el arsenal que ya tiene.
4. **Cierre:** el sujeto cae y deja de moverse. No se explica de dónde vino ni qué originó la infección. El cuerpo no entrega una muestra ni una respuesta.

**Presupuesto de recursos propuesto para el capítulo 4:** munición de pistola +20, escopeta +4, fusil +10, granada +1; sin cohetes. Una curación pequeña y una grande, repartidas antes del jefe. El combate debe poder resolverse con el entorno y no exigir gastar todos los recursos. Ajustar después de probar el balance real.

### La señora — escalera de seis pistas (semillas A y D aprobadas; escena del aplauso a cargo de Claude)

Regla: los pasos 1–5 nunca dicen «Rosa» ni explican el origen de la infección. La mujer no aparece físicamente en el capítulo 4; solo se describe en testimonios y se ve una silueta durante la escena del aplauso. El nombre se revela únicamente en el paso 6, antes del jefe final del capítulo 5.

| Paso | Quién / lugar | Texto exacto propuesto | Reacción de Leo | Condición |
|---:|---|---|---|---|
| 1 | Paciente, enfermería de La Maestranza | «Por la vía de servicio camina una señora cuando cae la tarde. No corre. Los infectados se apartan antes de que llegue a la reja. Yo me quedé quieto hasta que dejó de tararear. No pienso volver a pasar por ese pasillo.» | Adelanta las orejas y luego se queda pegado al talón de Isabella. No habla. | Leer la declaración de la camilla 4. |
| 2 | Nota de enfermería, puesto sanitario | «En el turno anterior, una mujer se detuvo frente a la reja. No parpadeó; tarareaba una melodía que no reconocí. Los perros se echaron al suelo y dejaron de ladrar. La gata de la sala siguió junto a la puerta.» | Mira la reja, baja la cola y vuelve junto a Isabella. | Leer el registro de enfermería. |
| 3 | Operario sobreviviente, vestuario | «La vi al fondo, detrás del vidrio. Pelo gris recogido, chaqueta verde oliva. No parecía perdida; miraba como si estuviera esperando a alguien. Cuando el infectado salió, se apartó para dejarla pasar. Yo me escondí antes de verle la cara.» | Se coloca entre Isabella y el pasillo; después señala la salida de servicio. | Hablar con el operario después de despejar el vestuario. |
| 4 | Escena en vivo, pasillo de cuarentena | Sin nombre ni rostro. Se oyen aplausos lentos; al fondo aparece una silueta inmóvil durante un parpadeo. Una voz sale por el altavoz: «¿Dónde está la niña del gato?». Isabella dice: «Esa voz…». Leo, por única vez asustado: «Isabella… no te quedes. Vámonos.» | Se eriza y se esconde detrás de Isabella. | Se activa una sola vez al salir del patio después de la muerte del Skull original. |
| 5 | Paz por radio, puesto sanitario | «Un paciente me habló de una mujer que se sentó junto a su cama. Dice que no parecía un infectado; hablaba como si lo conociera de antes. Yo no la vi, Isabella. Solo tengo su relato. Si la reconoces, no te acerques. Ven al puesto sanitario.» | Se acerca a Isabella y le toca la mano con el hocico. | Recibir la transmisión de Paz después de la escena del aplauso. |
| 6 | Registro de personal en audio, preaislamiento del Centro de Nos | «Registro de personal: Rosa C. — Boletería de Paine. Último turno confirmado: viernes, 23:00. El archivo la clasifica como “sujeto con vínculo directo”. La infección no avanzó. Esperó.» | Mira a Isabella y después la salida. No maúlla. | Escuchar el registro en el área de preaislamiento, antes del jefe final. |

### Escena del aplauso — guion técnico (P3; no implementar todavía)

- **Disparador:** primera salida del patio de maniobras después de que el Skull original haya muerto; ocurre en el pasillo de cuarentena, antes de llegar a Paz.
- **Duración objetivo:** 9–10 segundos. Una sola reproducción por partida, con bandera de escena scene:applause. Se puede saltar con un toque después del primer segundo, siguiendo el patrón de las cinemáticas ya existentes.
- **0–1,5 s:** silencio casi total. Plano medio de Isabella de espaldas. Dos parpadeos de luz de emergencia. El cuerpo del jefe queda fuera de cuadro.
- **1,5–3,5 s:** comienza un aplauso lento y distante (applause_slow_1). La cámara avanza despacio hacia el fondo del pasillo.
- **3,5–5 s:** durante un parpadeo aparece una silueta femenina inmóvil al final del corredor. No se ve rostro, ropa en detalle ni transformación.
- **5–6,5 s:** zumbido y tarareo por el altavoz (hum_far_1). Voz lejana: «¿Dónde está la niña del gato?».
- **6,5–8 s:** el siguiente parpadeo deja el pasillo vacío. El aplauso se corta en seco y la luz cae.
- **8–10 s:** corte a Isabella. Isabella: «Esa voz…». Leo se eriza, se esconde detrás de ella y dice: «Isabella… no te quedes. Vámonos.» La salida queda habilitada.
- **Límites:** no mostrar la cara, no pronunciar el nombre Rosa, no vincular la escena con el origen de la infección y no explicar por qué la mujer busca a la niña del gato. Los dos sonidos se crearán en una etapa posterior; este documento no añade audio ni código.

### Capítulo 5 — Santiago / Centro de Nos (P3; propuesta pendiente de aprobación)
> **2026-12-08:** los puzzles de este capítulo se redujeron a una llave (y, en el cap. 1, el casillero de la metralleta). Manda la decisión 10 («Puzzles: diseño mínimo») y la sección «Ritmo y combate».

**Marco:** continuación de la ruta desde La Maestranza hacia Santiago. Isabella y Paz ya están juntas y avanzan como aliadas. La función de Paz como personal sanitario de apoyo sigue siendo provisional hasta confirmación de Chris.

El jefe final es Rosa-Skull. La transformación debe verse durante el encuentro; Isabella no quiere dispararle y Rosa conserva momentos breves de conciencia. El combate no revela el origen de la infección. El Skull original del capítulo 4 y Rosa-Skull son dos encuentros distintos: el primero muere en La Maestranza; Rosa es la jefa final del capítulo 5.

**Fases propuestas del jefe final**

1. **Rosa reconocible:** chaqueta verde oliva, rostro todavía identificable y señales de transformación bajo la piel. Intenta impedir que Isabella avance. Primera línea propuesta: «No te acerques, niña. Llévate al gato.»
2. **Transformación visible:** aparecen estructuras óseas en hombros y brazos; el pecho comienza a iluminarse. La voz alterna entre Rosa y la criatura. Línea propuesta: «No… no quería que me vieras así.»
3. **Rosa-Skull completa:** silueta enorme, brazos largos y rostro de cráneo. El punto luminoso del pecho es la ventana de daño; la criatura no corre y no ataca a Leo. Isabella debe alternar cobertura, interruptores y disparos precisos.
4. **Golpe emocional:** Rosa recupera la voz por unos segundos. Línea propuesta: «La pistola… la dejé para que pudieras seguir.» Isabella duda antes de disparar. La derrota la deja inmóvil y la forma humana reaparece brevemente. [CONFIRMAR: si Rosa muere explícitamente o si su destino queda ambiguo.]

**Misterios que este borrador mantiene abiertos**

- El origen de la infección no se revela.
- El pasajero del asiento 15 sigue siendo un misterio para una posible segunda parte. El registro de traslado permanece incompleto; no se le asigna identidad ni se explica qué le ocurrió.
- El pasajero del asiento 15 no se relaciona con el Skull original, con Rosa-Skull ni con el vagón del Centro de Nos.
- El vagón del Centro de Nos permanece cerrado en este borrador. [CONFIRMAR: si se abre durante el capítulo 5 o si queda como misterio para la segunda parte.]

### Epílogo — «Para Leo» (dirección aprobada por Chris) — OMITIDO el 2026-11-30, no se implementa

Amanece. Isabella y Paz están a salvo en un lugar tranquilo, sin enemigos ni combate. Leo camina unos pasos hacia la luz, se detiene, gira la cabeza y maúlla una última vez. Después sigue caminando y se aleja. Isabella entiende que debe dejarla ir; no la llama ni la persigue. La escena termina con la dedicatoria:

**Para Leo**

No se explica el motivo de la partida ni se convierte el momento en una escena de muerte explícita. El cierre debe ser sereno, breve y emocional.

## 3. Cámara

> **Decisión de Chris (noviembre):** las cámaras se prefieren **más desde arriba** (picado
> ~42°, hasta 62°) y deben mostrar la **puerta de avance** cuando Isabella anda cerca de ella.
> Lo hace `tools/plan_cameras.gd` (`PREFERRED_PITCH`, `DOOR_WEIGHT`). Aplicado a los capítulos
> 2 y 3. El capítulo 1 conserva sus cámaras porque tiene fondos prerenderizados: cambiarlas
> exige re-renderizar (ver `update grafica.txt`).

- Cada sala (`Room`) es una escena propia con sus `CameraZone` (Area3D + Camera3D).
- Al entrar Isabella en una `CameraZone`, esa cámara pasa a ser la actual (corte seco).
- Opcional por zona: cámara que **sigue** a Isabella solo sobre un riel (pasillos largos).
- La cámara nunca la controla el jugador. FOV 50–60, a 3–6 m de Isabella.
- **Cámara estable (pedido de Chris, 21-12: "la cámara cambia mucho"):** el planificador elegía cada cámara por separado y en
  los capítulos 1 y 2 había 30 cortes de 75 que daban vuelta la imagen (contraplano). Las salas en `STABLE_ROOMS` de
  `tools/plan_cameras.gd` usan otra regla: todas sus cámaras miran hacia el mismo lado (±35°), van a 3,7 m o más con picado
  de 25° a 62° y la sala se reparte en pocas zonas; un recodo que no se ve desde ahí usa una dirección de reserva a 90° como
  máximo, nunca un contraplano; si ni así cabe (el extremo de un pasillo con el muro detrás), hasta 90°. Prueba: Tren
  descarrilado (5 cámaras: 4 al oeste y la de la puerta al sur; Isabella se pierde en 4,6 % de los puntos, antes 1,9 %) y
  Galpón de carga (7 cámaras al oeste y noroeste, piso y pasarelas; 4,4 %, antes 2,6 %). El Paso bajo nivel NO admite este
  modo: es un túnel de 3 m con techo a 2,8 m y el tramo del fondo solo se ve mirando al revés.
- **Parches de rincón (22-12):** en una sala estable, donde el reparto pierde a Isabella (un rincón sin salida con el muro detrás)
  el planificador pone una zona chica con más prioridad y su cámara, a 90° o menos de la dirección de la sala y entre parches,
  casi desde arriba si hace falta; se queda solo si deja menos puntos malos. Galpón de carga: 2,1 % (antes del modo estable
  2,6 %). Tren descarrilado: su tramo este sin salida solo se ve mirando al este; Chris aceptó (22-12) ese contraplano solo
  ahí (`STABLE_REVERSE_PATCH_ROOMS`): 1,1 % (antes 1,9 %).
- **Trenes de Tren descarrilado:** las cajas de choque quedan invisibles y lo que se ve son los trenes del kit
  (`levels/kit/props`, grupo «Trains»). Los fondos se renderizaron con ellos porque los modelos CC0 de
  `fetch_trains.py` y Poly Haven no se pudieron bajar; con esos modelos en `render_src/`, `derailed_train_scene.py` vuelve
  a usarlos solo (oculta el grupo «Trains»).

## 4. Controles (táctil)

- **Stick virtual flotante** (mitad izquierda de la pantalla): mover. Empujar poco =
  caminar, empujar a fondo = trotar. Dirección relativa a la cámara activa al empezar
  a empujar (evita giros bruscos en el corte de cámara).
- **APUNTAR** (mantener, pulgar izquierdo, sobre el stick): Isabella se planta y apunta
  sola al infectado más cercano.
- **DISPARAR** (pulgar derecho, botón pequeño abajo a la derecha): aparece mientras apunta.
- **ACCIÓN** (mismo lugar que DISPARAR, cuando no apunta): aparece solo si hay algo a
  mano y dice qué hace: RECOGER, LEER, ABRIR, USAR, EXAMINAR.
- **MOCHILA**: arriba a la derecha. Pausa el juego.
- Sin salto, sin cuerpo a cuerpo.
- **Movimiento estilo RE3 (pedido de Chris, 2026-12-22, rama `feature/isabella-movimiento-re3`):** stick hacia
  atrás (más de 135° del cuerpo), quieta o caminando = **giro rápido de 180°** en 0,22 s sin avanzar; trotando
  frena y gira como antes. Quieta espera con los brazos abajo, con o sin arma: la pose armada (`Pistol_Idle`) se quitó el 2026-12-26 porque parecía que apuntaba siempre (Chris).
  Apuntando, el arma y la cara **van al blanco**, a la altura en que esté (`weapon_hold.gd`), también con el culatazo.
  **Precaución:** encorvada, brazo izquierdo al costado. **Peligro:** más encorvada, brazo al estómago y **cojera
  de la pierna derecha** al caminar o trotar (`player_posture.gd`, sin clips nuevos). Un golpe alto (corredor,
  pesado, embestida, objeto lanzado) usa `Hit_Head`; al recibir un golpe gira hacia el atacante rápido, no en un
  cuadro. Sin esquiva ni control tanque (Chris eligió este paquete).

## 5. Armas (solo armas de fuego)

**Reparto por capítulo (diseño mínimo, 2026-12-08, pedido de Chris):** un arma nueva por capítulo, temprano y siempre con su munición; se encuentra sobre un mueble o junto a un muerto. El único candado con clave del juego es el casillero de la metralleta (cap. 1).
| Capítulo | Arma | Dónde | Candado |
|---|---|---|---|
| 1 Estación | Pistola 9 mm | Mesón de la boletería | Ninguno |
| 1 Estación | Escopeta (+8 cartuchos) | Mesa de Raúl en la bodega, junto al miliciano moribundo (cabo Fuentes) | Ninguno |
| 1 Estación | Metralleta (fusil de asalto, +30) | Atravesada en la puerta de la bodega, al fondo del pasillo de servicio: la entrega «SACAR FUSIL», que es paso obligatorio (2026-12-26: ni en el casillero ni en la banca la encontró) | Tener la pistola. El casillero «H. SOTO», al lado, guarda +60 balas: candado 0712 (papel de Rosa, libro de la boletería, reloj de la sala de espera) |
| 2 Las vías | Mauser C96 (+20 de 9 mm) | Portaequipaje del vagón, junto al sargento Rojas, moribundo | Ninguno |
| 3 Buin | Rifle de francotirador (+30) | Armero abierto del control militar, junto a un soldado muerto | Ninguno |
| 4 Maestranza | Lanzagranadas (+6 granadas) | Taller, junto a un soldado muerto | Ninguno |
| 5 Centro de Nos | Bazuca (+4 cohetes) | Vagón de la escolta en el andén, junto al soldado muerto | Ninguno |

Decisión: **nada de cuerpo a cuerpo ni barra de cambio rápido**. Como en RE: el arma se
elige desde la mochila (EQUIPAR); cada arma guarda las balas de su cargador.
**Isabella empieza sin arma ni munición**; encuentra las armas progresivamente durante el recorrido. Modelos de dos
packs: *Heavy Weapons Pack* (Mauser, lanzagranadas, bazuca) y Quaternius CC0
(escopeta, fusil, rifle). El cuchillo del pack no se usa.

| Arma | Munición | Cargador | Rol |
| --- | --- | --- | --- |
| Pistola 9 mm | Balas 9 mm | 10 | Arma base: 7 tiros por infectado común, 11 el pesado. |
| Mauser C96 | Balas 9 mm | 10 | Más lenta, pega el doble. |
| Escopeta | Cartuchos | 6 | 5 de daño de cerca, cae a 1 a 9 m; siempre hace tambalear. |
| Fusil de asalto | Balas de fusil | 30 | Ráfaga de 3 por toque. |
| Rifle de francotirador | Balas de fusil | 5 | 7 de daño, alcance máximo 40 m, recarga lenta. |
| Lanzagranadas | Granadas 40 mm | 6 | Explota al impactar (radio 2,6 m). Cerca, daña a Isabella. |
| Bazuca | Cohetes | 1 | Explosión grande (radio 4 m). Último recurso. |

Distribución progresiva: la tabla de arriba manda. Las armas se encuentran sobre muebles, junto a cuerpos o dentro de contenedores, nunca como pickups desnudos en el suelo. Todas las armas tienen alcance máximo configurado de 40 m; daño y caída de daño siguen sus parámetros. Recarga automática al vaciar el cargador; mientras recarga puede caminar y darse vuelta, también con APUNTAR apretado, pero no trotar (`actors/player/reload_arms.gd`, `tests/reload_test.gd`). Las balas salen de la mochila recién al terminar: si algo la interrumpe no se pierde ninguna. Sin munición: "clic".

## 6. Mecánicas

| Mecánica | Descripción |
| --- | --- |
| Salud | Bien / Precaución / Peligro (electrocardiograma en la mochila, cojea en Peligro). |
| Curación | Comida, se come desde la mochila: sushi (+30) y handroll (+70). |
| Mochila | 16 casillas. Cada tipo de munición (9 mm, fusil, cartuchos, granadas, cohetes), el sushi y el handroll ocupan una sola casilla cada uno, sin tope (pedidos de Chris, 23-12-2026); al abrir una partida anterior, lo repetido se junta solo. Las armas ocupan una casilla cada una. En los capítulos 1 y 2 se usan a lo más 9 casillas (4 armas, 3 municiones, 2 comidas). Las llaves van en una lista separada sin límite y no consumen casillas. La munición de reserva es la que hay en la mochila. |
| Examinar | Cualquier ítem se ve en 3D y se gira con el dedo. |
| Baúl | Inventario compartido de 24 casillas disponible junto a las máquinas de escribir; se puede guardar y retirar desde la cuadrícula de la mochila. |\n| Descartar | Confirmación y cantidades 1, 10 o todo. No se descartan llaves ni la única arma equipada. Si la mochila está llena al recoger, se ofrece elegir qué dejar. |\n| Guardado | Máquina de escribir (una ranura, sin cintas de tinta). Mochila, llaves y baúl persisten. Al morir, REINTENTAR vuelve a la última partida guardada. |
| Documentos | Notas legibles (papel en pantalla) que cuentan qué pasó en Paine; quedan en NOTAS. |
| Leo | Gatita gris con pecho y patas blancas y ojos verdes que brillan en la oscuridad. Guía a Isabella (ver sección 2). Sigue a Isabella y entra con ella a cada sala. Bufa y mira a cualquier infectado vivo a menos de 5,5 m, aunque se esté haciendo el muerto (es la pista para el jugador). No pelea, no muere. |
| Puertas | Fundido corto entre salas. Las que piden llave quedan abiertas para siempre; una llave se consume cuando todas las cerraduras que abre están desbloqueadas. |
| Memoria de las salas | Lo recogido no vuelve a aparecer y los infectados muertos siguen en el suelo al volver. |

## 7. Enemigos y daño

| Enemigo | Comportamiento |
| --- | --- |
| Infectado | Camina lento hacia Isabella, la agarra y muerde. Algunos están en el suelo haciéndose los muertos. |
| Infectado rápido (cap. 2) | Corre a ráfagas cortas. |

**Respuesta al daño (lo que se ve y se siente):**
- Impacto: salpicadura de sangre oscura (partículas pequeñas), el infectado se
  tambalea hacia atrás, sonido seco.
- Muerte: cae de rodillas y al suelo; queda una mancha en el piso.
- Isabella herida: pantalla con borde rojo breve, vibración del teléfono, cojea en Peligro.

## 8. Estructura de salas

Regla: **cada sala cabe en 1–3 cámaras** y está cerrada por todos lados.

### Capítulo 1 — Estación de Paine (completo)
Isabella empieza **sin arma**. Un solo objeto de paso (la llave del candado) y un casillero opcional (código 0712: el fusil y sus balas). Sin baúl. Hay dos máquinas de escribir (sala de espera y andén sur).

| # | Sala (`levels/station/`) | Qué pasa |
| --- | --- | --- |
| 1 | Andén norte (`platform`) | Inicio tranquilo, nota en la banca. Al volver con la pistola llegan infectados de la vía. |
| 2 | Sala de espera (`waiting_room`) | **Sala segura** (máquina de escribir). Aviso de la estación, reloj parado a las 7:12. Con la pistola: «algo pesado camina en el techo». Bolso con munición. |
| 3 | Boletería (`ticket_office`) | Sala segura. **Pistola** de don Héctor sobre el escritorio, balas, libro de la boletería, caja fuerte abierta con el papel de Rosa. |
| 4 | Oficina del jefe (`oficina_jefe`) | Mapa en el estante. **Raúl tras la puerta «BAÑO PERSONAL»** (primera voz humana: mordido, no abre; dice dónde está la llave). |
| 5 | Pasillo de servicio (`service_corridor`) | Barra caída; la puerta a la bodega está trancada y se oye arrastrar los pies. Casillero de Héctor (código 0712, opcional): **fusil de asalto** y 75 balas. |
| 6 | Baños (`banos`) | Espejo con el mensaje de Rosa («ME FUI A BUIN POR LA VÍA»). |
| 7 | Sala de máquinas (`sala_maquinas`) | Munición; une oficina, pasillo y andén sur. |
| 8 | Cabina de señales (`cabina_senales`) | Caja de herramientas con balas; desde aquí se ve la linterna de Rosa en la vía. |
| 9 | Bodega (`storeroom`) | Don Héctor (infectado pesado), el cabo Fuentes, moribundo, que entrega la **escopeta** y la libreta del cabo Fuentes. **Llave del candado** en el cajón de la mesa de Raúl. **Estallido:** al sacar la llave ceden la barra y entran 4 infectados; un bolso deja balas. Salida por el pestillo al andén sur. |
| 10 | Andén sur (`south_platform`) | **Sala segura** (máquina de escribir). Mensaje de Paz 2, siluetas quietas en la vía. La reja de la rampa pide el candado; **bajar a la vía** cierra el capítulo. |

Mensajes de Paz (`story_beat`): el 1.º al entrar a una sala de la estación después de la pistola; el 2.º tras tener la llave. Raúl aparece en la lista del tren sanitario del capítulo 3.

Munición: ver `tools/audit_economy.py`. Resistencia: 5 disparos para infectados comunes y 7 para el pesado, con margen para fallar.

### Versión Google Play: capítulos 1 y 2 (decisión de diciembre)
Primero se publican los capítulos 1 y 2; el 3 y el 4 llegan en una actualización. El capítulo 2 termina **en suspenso**:
fondo de andén oscurecido, cartel de estación **«BUIN»**, la radio de Jorge se enciende sola («No bajen en Buin.») y
«CONTINUARÁ…». En esa versión no hay botón CONTINUAR (`RELEASE_LAST_CHAPTER := 2` en `ui/chapter_end/chapter_end.gd`;
subirlo a 5 vuelve a ofrecer el resto).

**Cambio de guion (diciembre, revisión de Opus):** el guion ya no es solo papeles. Hay una voz humana viva (Raúl), dos milicianos con nombre (cabo Fuentes y sargento Rojas), mensajes de Paz que cambian el objetivo, Skull visto desde la pasarela y Jorge golpeando tras una puerta. Texto final en `docs/REVISION_CAP1_2_OPUS.md` §3. Cada capítulo tiene tres tiempos: señal, amenaza, estallido, y después una sala segura. Se quitaron todos los baúles de la versión publicada (el código queda sin usarse).

### Capítulo 2 — Las vías (completo)
Se llega con CONTINUAR al terminar el capítulo 1 (punto de control). Un solo objeto de paso: la **llave del maquinista** (estuche del conductor, abre el candado del galpón de carga). La reja del paso bajo nivel solo se abre desde abajo: el recorrido es galpón, pasarela, drenaje y paso. Sin puzles; el fuego es escenografía.

| # | Sala (`levels/tracks/`) | Qué pasa |
| --- | --- | --- |
| 1 | Vía norte (`track_north`) | Intro con el último mensaje de Paz. Video de Skull, primer infectado rápido. El túnel de regreso está cerrado por escombros y una reja caída. |
| 2 | Tren descarrilado (`derailed_train`) | Locomotora volcada, vagón fuera de la vía, mapa de la zona en una maleta, rieles sueltos junto al coche. |
| 3 | Interior del vagón (`wagon_interior`) | El **sargento Rojas** (cadáver sentado), **Mauser** en el portaequipaje, estuche con la llave. **Estallido 1:** al sacar la llave suben 3 infectados por el extremo este; un bolso deja balas. |
| 4 | Costado del convoy (`convoy_side`) | Infectados entre los vagones. Puerta del galpón con candado (llave del maquinista). La reja del paso bajo nivel se tranca por dentro: se abre desde abajo y queda como atajo. |
| 5 | Galpón de carga (`galpon_carga`) | Estiba con munición; sube a la pasarela. |
| 6 | Pasarela del convoy (`pasarela_convoy`) | Sobre el patio: se ve a Skull a lo lejos. **3 infectados sobre la pasarela.** Atajo de regreso al patio. |
| 7 | Cuarto de drenaje (`cuarto_drenaje`) | Pasillo del atajo; la escotilla baja al paso bajo nivel (una sola vía). |
| 8 | Caseta de combustible (`sala_locomotora`) | **Sala segura** (máquina de escribir), curas y balas. |
| 9 | Paso bajo nivel (`underpass`) | **Apagón** (linterna). Algo enorme camina sobre el techo. Infectados rápidos; al cruzar la mitad aparecen 2 más. Mochila con balas. |
| 10 | Casa de cambios (`switch_house`) | **Sala segura.** Jorge golpea tras la puerta del cuarto de relés; su **radio** (objeto de historia, opcional) sobre la cama. La salida a la vía termina el capítulo en suspenso. |

Historia: la planilla y el parte de Jorge concuerdan (choque ~6:47). Jorge se quedó dentro de la casa de cambios y golpea desde el cuarto de relés.


### Capítulo 3 — Buin (completo)
> **2026-12-08:** los puzzles de este capítulo se redujeron a una llave (y, en el cap. 1, el casillero de la metralleta). Manda la decisión 10 («Puzzles: diseño mínimo») y la sección «Ritmo y combate».
Se llega con CONTINUAR al terminar el capítulo 2. Sábado en la mañana: luz de día nublado
(contraste con la noche de los capítulos 1 y 2).

| # | Sala (`levels/buin/`) | Qué pasa |
| --- | --- | --- |
| 1 | Puente del Maipo (`bridge`) | Inicio. Puente de fierro sobre el río crecido. |
| 2 | Control militar (`checkpoint`) | Carpa, camión con camillas, **soldados infectados con casco** (10 balazos), fusil de asalto sobre caja de armamento. **Orden del día** y máquina de escribir. |
| 3 | Estación de Buin (`station`) | Hall convertido en espera del tren sanitario. **Lista del tren** (Raúl, el capitán, un niño). |
| 4 | Bodega agrícola (`warehouse`) | Apagón (linterna). Dos infectados rápidos. **Llave del galpón** en el tractor y la **carta de Ana**. |
| 4b | Potrero (`field`) | Sala de exploración con tres salidas y un **eco de Skull** (silueta alta y huella; nunca se ve completo). Se rehace en P17. *(La escena de Kiara y Nala se eliminó.)* |
| 5 | Viña Santa Rosa (`vineyard`) | Hileras de parras; el galpón se abre con la llave. |
| 6 | Galpón (`shed`) | Sala segura. Rifle Mauser de cacería sobre el escritorio. **Rosa**, mordida, habla a través de la puerta (credencial del Centro de Nos). La **radio** (la voz de Paz pregunta si hay **sobrevivientes**): Paz está en la Maestranza de San Bernardo → fin del capítulo. **Rosa es sospechosa:** estaba en Paine a las 23:00 y nadie explica cómo cruzó sola hasta Buin (**sin explicación a propósito**). Isabella empieza a sospechar y **Leo, más aún**: cree que Rosa es **un infectado distinto**, no como los demás. |

**Cadena de puzles del capítulo 3 (revisión de puzles, diciembre):** la radio del galpón pide tres cosas, en cualquier orden: **frecuencia**, **batería** y hablar con Rosa (`talked:rosa`).
- **Frecuencia / paso del control (`unlocked:buin_control_clear`):** la «carpeta» pasa a ser la **caja de mando** del control (barrera + radio). Clave **2100** = la hora de la orden del día (viernes 21:00): se deduce de la orden y del registro del control. Se quita el reloj de campaña (no más relojes detenidos). Adentro está la libreta «CANAL SANITARIO — 4». Al abrirla sube la barrera.
- **Llave del galpón:** la caja de herramientas del tractor está dibujada (no es un contenedor invisible) y la carta de Ana dice dónde. El portón de la viña dice «candado grande y cadena nueva».
- **Canal (única secuencia de palancas del capítulo):** el plano da el orden (cerrar COMPUERTA, luego abrir DESAGÜE) y la marca «NIVEL MÁX.» lo justifica; el agua **baja a la vista** (`flag_toggle` en `unlocked:buin_canal`).
- **Batería:** la secuencia de tres palancas de la caseta pasa a una **válvula de retorno** de una acción (`cistern_valve`, `puzzle:buin_pump:valve_closed`); la batería es la del arranque de la bomba, así que el gabinete no abre mientras la bomba trabaja.
- **Patio de cosecha:** se eliminan las palancas «marca» y «portón» (restos del carro con contrapeso). La caja de cosecha queda libre (opcional) y el patio es el atajo al galpón por el pestillo.
- **Historia:** la estación tiene una pizarra de salidas («TREN SANITARIO — 4:10 — SALIÓ»), no un reloj detenido. Ana escribe «esta madrugada» y en la lista del tren figura «NO SE PRESENTÓ». Munición sin arma: las granadas del control pasan a fusil (el fusil se encuentra ahí).

### Capítulo 4 — La Maestranza (8 salas propuestas; P3)
> **2026-12-08:** los puzzles de este capítulo se redujeron a una llave (y, en el cap. 1, el casillero de la metralleta). Manda la decisión 10 («Puzzles: diseño mínimo») y la sección «Ritmo y combate».

Cada sala se mantiene pequeña y cerrada, con 1–3 cámaras fijas como máximo. Los ángulos y rutas de Leo son propuestas, no escenas implementadas.

| ID lógico | Función y conexiones | Objetos / pistas | Enemigos y recompensas propuestas | Cámara y ruta de Leo |
|---|---|---|---|---|
| maestranza_acceso | Llegada desde la vía norte; conecta con guardia. | Barrera caída, señal luminosa, caseta exterior. | Un infectado común; munición 9 mm +10. | Plano general diagonal desde la vía; Leo pasa bajo la barrera y señala la puerta lateral. |
| maestranza_guardia | Punto de control; conecta con acceso, enfermería y taller. | Radio, libro de guardia, llaves de servicio. | Un infectado común; llave del pasillo y munición 9 mm +10. | Cámara alta desde la esquina de la caseta; Leo se mete bajo el escritorio y marca el cajón. |
| maestranza_enfermeria | Sala de curaciones; conecta con guardia y vestuario. | Camillas, cortinas, armario médico, registro de enfermería y declaración del paciente. | Un infectado detrás de una cortina; curación pequeña y escopeta +2. | Cámara oblicua media; Leo rodea las camillas y apunta al armario bajo. |
| maestranza_taller | Taller de mantenimiento; conecta con guardia, vestuario y patio. | Tablero eléctrico, fusibles, grúa, cadena y carro de mantenimiento. | Un infectado común; fusible y fusil +10. | Dos cámaras fijas: tablero y torno; Leo sigue el cable hasta el interruptor. |
| maestranza_vestuario | Vestuario de operarios; conecta con taller y pasillo de cuarentena. | Casilleros, duchas, espejo y carta sin enviar. | Un infectado dormido; curación grande y escopeta +2. | Cámara desde la entrada y contrapicado corto a casilleros; Leo se detiene ante el último. |
| maestranza_pasillo_cuarentena | Conecta vestuario, patio y puesto sanitario; el vagón del Centro de Nos queda a la vista, sellado. | Precinto intacto, altavoz, radio y orden de NO ABRIR. | Dos infectados comunes; granada +1. El vagón no se abre. | Plano largo de fuga; Leo evita la puerta sellada y conduce a la puerta de servicio. |
| maestranza_patio_maniobras | Arena del jefe; conecta con el pasillo de cuarentena. | Grúa, carro ferroviario, cadena, panel de freno y compuerta pesada. | Skull original, único jefe nuevo del capítulo; su muerte cierra el combate. | Tres encuadres: general del patio, lateral de la grúa y plano de la compuerta. Leo se refugia tras el carro; no recibe ataques ni se explica por qué. |
| maestranza_puesto_sanitario | Refugio y reencuentro propuesto con Paz; salida narrativa hacia Santiago. | Camilla, radio, mapa de vías y credencial de acceso. | Sin enemigos; una curación pequeña y fusil +0 (no regalar más munición tras el jefe). | Cámara tranquila a la altura de Isabella; Leo se acerca a Paz y vuelve junto a Isabella. |

**Balance del capítulo 4:** los recursos se reparten antes del patio; el pasillo entrega una sola granada y el taller/guardia dan munición moderada. No hay cohetes. La grúa abre una ventana táctica, pero no sustituye el daño final. El total propuesto de recompensas es 20 de 9 mm, 4 de escopeta, 10 de fusil, 1 granada y dos curaciones. Ajustar después de pruebas reales.

### Capítulo 5 — Santiago / Centro de Nos (8 salas propuestas; P3)
> **2026-12-08:** los puzzles de este capítulo se redujeron a una llave (y, en el cap. 1, el casillero de la metralleta). Manda la decisión 10 («Puzzles: diseño mínimo») y la sección «Ritmo y combate».

Cada sala se mantiene pequeña y cerrada, con 1–3 cámaras fijas como máximo. Los ángulos y rutas de Leo son propuestas, no escenas implementadas.

| ID lógico | Función y conexiones | Objetos / pistas | Enemigos y recompensas propuestas | Cámara y ruta de Leo |
|---|---|---|---|---|
| santiago_via_norte | Transición desde La Maestranza; conduce al acceso del Centro de Nos. | Señalética, barrera y mochila abandonada. | Sin jefe; munición 9 mm +5. | Plano largo de la vía; Leo sigue las flechas verdes hasta la entrada. |
| centro_nos_acceso | Patio exterior y control de entrada; conecta con recepción. | Garita, lector de credenciales y tablero de energía. | Un infectado común; tarjeta de acceso. | Cámara alta desde el estacionamiento; Leo rodea la garita y señala el lector. |
| centro_nos_recepcion | Recepción y sala de espera; conecta con archivo y enfermería. | Mostrador, libro de visitas y llaves. | Un infectado común; munición 9 mm +5. | Plano medio desde el mostrador; Leo rodea por la izquierda para recuperar el registro. |
| centro_nos_archivo | Archivo de traslados; conecta con recepción y preaislamiento. | Fichas y registro incompleto del asiento 15; el expediente de personal sin nombre visible se consulta después en preaislamiento. | Sin enemigo nuevo; munición de fusil +5. El asiento 15 no se identifica ni se resuelve. | Cámara cenital parcial sobre archivadores; Leo guía al cajón inferior. |
| centro_nos_enfermeria | Área sanitaria y punto seguro con Paz; conecta con recepción y transferencia. | Botiquín, radio, camillas y mapa del edificio. | Un infectado común; una curación pequeña y una grande. | Cámara estable, sin ángulo de susto; Leo conduce al monitor que sigue activo. |
| centro_nos_pasillo_transferencia | Corredor de traslado; el vagón del Centro de Nos queda al fondo con el precinto intacto. | Placa de traslado, orden de NO ABRIR y número de sello. | Un infectado común; escopeta +4. [CONFIRMAR si el vagón se abre en este capítulo; el borrador lo mantiene cerrado.] | Plano de fuga con dos cámaras; Leo se detiene ante el sello y señala la placa, no la puerta. |
| centro_nos_preaislamiento | Antesala del área restringida; contiene el registro del paso 6 de «La señora». | Grabadora, expediente de personal y panel de contención. | Un infectado común; sin munición adicional. | Cámara oblicua desde la puerta; Leo lleva a Isabella a la grabadora bajo el escritorio. |
| centro_nos_sala_aislamiento | Arena del jefe final Rosa-Skull; conecta con el corredor de salida. | Cristales de aislamiento, compuertas, luces de emergencia y panel de ventilación. | Rosa-Skull, jefe final; transformación visible en tres fases. | Tres encuadres fijos: plano general, lateral de compuertas y plano del pecho luminoso. Leo se mantiene junto a Isabella; la criatura no lo ataca. |

### Epílogo — amanecer (OMITIDO el 2026-11-30)

| ID lógico | Función y conexiones | Objetos / pistas | Enemigos y recompensas | Cámara y ruta de Leo |
|---|---|---|---|---|
| epilogo_amanecer | Escena segura posterior al jefe final; cierre emocional, sin combate. | Andén o vía tranquila, luz de amanecer y espacio abierto hacia el horizonte. | Sin enemigos ni objetos coleccionables. | Plano fijo amplio y cálido. Leo camina hacia la luz, se detiene, gira, maúlla una vez y se aleja. Isabella no la sigue. |

**Límites de implementación:** estos son nombres lógicos de diseño, no nombres de escenas ni carpetas ya creadas. No crear ni editar escenas, recursos de documento, scripts, generadores o recursos en el paquete P3. La implementación del capítulo 4 requiere el visto bueno explícito «APROBADO D» en el log.

## 9. Estilo visual

Ver `docs/ART_PIPELINE.md` (texturas, variación sin repetición visible, sin huecos negros).

**Solo gráficos modernos (decisión de Chris, diciembre):** el botón GRÁFICOS ya no aparece y un «retro» guardado se ignora; el modo Retro queda solo para pruebas internas. **Historia — dos modos gráficos (prototipo):** botón **GRÁFICOS: RETRO / MODERNO** en
el título y en la mochila; cambia al tiro y queda guardado. La jugabilidad es la misma.
- **Retro:** el look PS1 de siempre (texturas pixeladas, filtro de pantalla con tramado).
- **Moderno:** texturas 1K con relieve (mapa normal) y rugosidad, filtrado suave, brillos,
  sombras en tiempo real en la luz principal de cada sala, tonemap fílmico, resplandor en
  luces y MSAA 4x; sin filtro PS1. Pensado para un Redmi 13C (Mali-G52): una sola luz con
  sombra, texturas comprimidas (ETC2), normal y rugosidad con 2 muestras por píxel.
- En Moderno el infectado común y el rápido usan un modelo detallado (*Male City Zombie*,
  CC0, 7k triángulos, piel pálida y ropa oscura con sangre); el pálido y el obrero usan el
  *Zombie* de Pixelhouse (CC-BY 3.0, polera y jeans, 3,6k triángulos; crédito en el título
  y en `CREDITS.md`). El quemado y el guardia siguen con su modelo PSX. El cambio de modelo se nota al
  entrar a la siguiente sala.

**Brillo (pedido de Chris: "demasiado oscuro"):** botón **BRILLO 1/5…5/5** en el título y la
mochila (por defecto 3/5); se guarda en el teléfono. Las salas del capítulo 2 tienen más luz
base (ambiente y luna más fuertes, niebla azulada en vez de negra, linterna más ancha).
Meta: ninguna cámara con brillo medio bajo ~35/255 en el nivel 3.

**Fondos prerenderizados (decisión de Chris, opción 2):** en modo Moderno cada cámara fija
muestra una imagen renderizada con calidad de película (como RE3) y los personajes van en
3D encima. Prototipo: andén norte. Detalle técnico y pasos: `update grafica.txt`.

## 10. Técnico

- **Motor:** Godot 4.7.2 (renderer *Compatibility*, Android).
- **Presupuesto por sala:** ≤ 30k triángulos visibles, ≤ 4 luces dinámicas.
- Ver `docs/ARCHITECTURE.md` para la organización del código.
- **Cámaras planificadas:** `tools/plan_cameras.gd` reparte las cámaras fijas de cada sala
  (1 a 9) para que Isabella se vea entera y sin nada sólido delante en cualquier punto
  caminable; guarda `tools/level_gen/cameras.json`, que aplican solos los generadores.
  `tools/audit_cameras.gd` comprueba todas las salas (apariciones, alcance, cámaras
  pegadas). Si se cambia una sala: planificar, regenerar, auditar y re-renderizar fondos.
- **Túneles:** los andenes tienen túneles reales con arco (`tools/level_gen/tunnels.py`):
  oscuro al oeste/norte y con resplandor rojo al este del andén sur.
- **Gráficos:** Moderno es el modo por defecto (el botón GRÁFICOS alterna con Retro). Los
  fondos prerenderizados existen solo para el capítulo 1; los capítulos 2 y 3 se dibujan en
  vivo. Pruebas y conclusiones en `update grafica.txt` (sección 7).
- **Objetivo en pantalla:** línea bajo el estado de Isabella con lo último que Leo diría en la
  pista activa de la sala. La mochila muestra las notas en dos columnas, la más nueva primero.
- **Orientación (decisión de Chris: "no se sabe adónde ir"):** cada puerta de avance lleva una
  **▼ amarilla con el nombre del destino** flotando encima (roja con "CON LLAVE" si falta la
  llave; las puertas "VOLVER" no llevan). Se ve a través de muros y vagones. Al entrar a una sala
  aparece su **nombre arriba, al centro**. Las pistas de Leo dicen la acción concreta ("subirse al
  vagón", "la puerta de la flecha amarilla"). Toda puerta nueva necesita su nombre en `Door.LABELS`
  (la prueba de niveles lo exige).
- **Interacción táctil:** ACCIÓN guarda el toque unos instantes (no se pierde en cuadros
  lentos), prefiere notas/ítems sobre Leo y muestra un aviso gris con el último uso.

## Monetización y anuncios

- **Proveedor actual:** `Ads` usa la interfaz `AdProvider`; `DebugAdProvider` muestra un anuncio simulado de tres segundos con botón SALTAR. No hay SDK publicitario real integrado en esta fase.
- **Reglas antiabuso:** enfriamiento de 300 segundos entre anuncios, máximo 3 anuncios por capítulo y al menos 60 segundos de juego entre recompensas. No se muestran anuncios durante combate, diálogos ni cinemáticas.
- **Recompensas:** un Sushi (curación de 30 puntos) cuando Isabella está en Peligro y no lleva curativos; CONTINUAR desde el último guardado seguro con 50 % de salud, una vez por muerte. (2026-12-25) El juego se guarda solo al entrar a cada sala, con 60 de vida como mínimo si vuelve de una muerte; CONTINUAR, en la muerte y en el título, vuelve a esa entrada. La máquina de escribir sigue guardando aparte. (2026-12-29) Ningún anuncio da munición: que falten balas es parte del miedo.
- **Configuración:** el recurso `data/ads_config.tres` concentra los límites y el recurso de curación.
- **Quitar anuncios:** `Ads.removed` se guarda en `user://ajustes.cfg`; si está activo, las recompensas se entregan sin mostrar anuncios.
- **Privacidad:** la URL pública de la política sigue pendiente de confirmación. No se debe activar un SDK ni recopilar datos publicitarios hasta definir proveedor y política.

## 12. Fuera de alcance (por ahora)

- Cuerpo a cuerpo, cambio rápido de armas, salto, mundo abierto, multijugador.
- Cinemática del choque del tren (el tren ya está destruido cuando llegan).


## Decisiones del 2026-11-26 (prioridades de Chris)
1. **No lineal es lo más importante:** cada capítulo es un hub con tres alas (contrato en `docs/GUION_FINAL.md` §2).
2. **Guion de lo que falta** rediseñado: `docs/GUION_FINAL.md` (Skull como «puesto», asiento 15 como persona, Paz con culpa, Tomás opcional, jefe final en tres fases, epílogo «Para Leo»).
3. **Mismo detalle que el andén norte** en todo el juego: `docs/ESTANDAR_DETALLE.md` y `tools/audit_detail.py` (CI).
4. **Se eliminan Kiara y Nala.**

5. **Skull jugable como jefe (prototipo, Claude):** `data/enemies/skull.tres` (120 de vida) + `actors/enemies/infected_skull_kit.gd` (≈2,5 m, brazos largos, garras, cráneo, púas) + `skull_charge.gd`: **embestida** (rugido de 0,9 s, carrera de 1,1 s a 6,5 m/s; se esquiva apartándose); si choca con una pared o un vagón **queda aturdido 3 s y recibe doble daño**; si alcanza a Isabella pega 45. Falta la arena (P18 deja los vagones y coberturas del patio) y el aspecto final. Revisión: `tools/capture_infected_closeup.gd … skull`.

6. **Encuentro con jefe como componente (Claude):** `levels/kit/boss_encounter.gd` (aparece el jefe al acercarse Isabella, barra de vida sin nombre, bandera al caer; reutilizable en el patio de maniobras del capítulo 4 y la sala final). Arena de prueba `levels/test/skull_arena.tscn` (`tools/level_gen/skull_arena.py`: vagones como cobertura; las embestidas contra un vagón aturden). El botón «JEFE · PRUEBA» del título se quitó el 29-12-2026 (Chris: «Jefe prueba sácalo»); la arena queda solo para `tests/enemies_test.gd`.

7. *(Puzzles reemplazados por la decisión 10.)* **Capítulo 4 no lineal (Claude, 2026-11-29):** `docs/zonas/cap4_maestranza.md`. Hub = patio de herramientas; sellos azul (guardia/oficina: llave → archivador → código 0427 → validar el parte), rojo (enfermería/vestuario/pasillo: llave del control → palancas ventilación→rejas→cierre; Tomás da el orden) y verde (taller/cuarto/fosa: fusibles A y B, manivela+eje, luz, panel con desvío y bloqueo). Dos sellos (`unlocked:maestranza_dos_sellos`, contador en `GameState`) abren el puesto sanitario; tres, el portón del patio de maniobras. Motor: `required_flag` opcional en `Lever` y `FuseBox`; `flag_light.gd` (luces que se encienden con la energía); `applause_scene.gd` (la mujer de chaqueta verde aplaude; sin rostro). Ítems propios `maestranza_*`. La salida del capítulo exige `unlocked:maestranza_jefe` y `talked:paz`.
   *(Reemplazado por la decisión 10.)* **Revisión de puzles (2026-12-02):** el código 0427 sale de una suma (el tren salió de Buin a las 4:10 + trayecto de 17 min de la pizarra de la garita), sin reloj. La llave administrativa abre el archivador de la oficina y los dos gabinetes de la garita (sin sello). Se eliminan las llaves del taller y del panel de la fosa (el panel solo exige la energía del taller); el casillero 07 lleva cinta amarilla; el orden de las palancas del cierre sale del diagrama y el del desvío, del diario de Jorge (jueves 13:35). El puesto sanitario es sala segura real: máquina de escribir + baúl.

8. **Se omite el epílogo «Para Leo» (decisión de Chris, 2026-11-30).** El juego termina con la pantalla de fin del capítulo 5 («Terminó. O eso dijeron.») y los créditos. Se elimina de los textos de fase 2 la escena, sus variantes y la dedicatoria; el arco de Leo queda solo sembrado.

9. *(Puzzles reemplazados por la decisión 10.)* **Capítulo 5 implementado (Claude, 2026-11-30):** `docs/zonas/cap5_centro_nos.md` y `cap5_centro_nos_textos.md`. Hub = atrio; tres alas (Investigación, Atención, Contención) con su llave de paso; un solo panel exige las tres (`unlocked:nos_tres_llaves`) y abre el preaislamiento y la sala de aislamiento. Jefe final Rosa-Skull en tres fases (`final_boss.gd`), con respiro de Leo, decisión de cortar el gas y ventaja de Paz si se ayudó a Tomás. El juego termina con la pantalla de fin del capítulo 5.

10. **Puzzles: diseño mínimo (pedido de Chris, 2026-12-08).** «Solo deja una llave que hay que encontrar y unas pistas para sacar la metralleta de un locker y la escopeta en una mesa al lado de un muerto.» El capítulo 1 es la plantilla de todos:
   - **Una llave por capítulo**, con un portón claro y una pista legible: cap. 1 llave del portón (cajón de la mesa de Raúl, bodega) → reja de la rampa; cap. 2 llave del maquinista (estuche del vagón) → puerta del galpón de carga; cap. 3 llave del galpón (tractor de la bodega agrícola) → galpón de la viña; cap. 4 llave del portón de maniobras (tablero de la garita) → patio del jefe; cap. 5 llave del preaislamiento (armario de módulos del control de contención) → preaislamiento.
   - **Un solo candado con clave en todo el juego:** el casillero de don Héctor («H. SOTO», pasillo de servicio) con la metralleta. Clave 0712 = la hora en que volvieron los pasajeros (papel de Rosa sobre la caja fuerte + libro de la boletería + reloj detenido de la sala de espera).
   - **Arma por hallazgo, sin puzle:** la escopeta en la mesa de Raúl del cabo Fuentes moribundo (cap. 1); en los capítulos siguientes, cada arma nueva junto a un muerto (ver §5).
   - **Fuera:** códigos 2100/0427/1708/16008, la caja fuerte con clave, fusibles (estación y taller), válvulas del fuego, palancas del canal y del vagón, batería de la radio, sellos azul/rojo/verde, suero de Tomás, llaves de oficina/rejilla/armero/frío/celda/archivo y las tres llaves de paso. Sus premios quedaron sueltos en los mismos muebles (ver `docs/ECONOMIA.md`). El resto de las puertas están abiertas (los atajos de un solo lado siguen igual).
   - Tomás ya no pide suero: hablar con él (opcional) marca `unlocked:maestranza_tomas_ayudado`, la ventaja de Paz en el jefe final. El fuego del tren y el agua del canal son escenografía. La radio de Buin solo espera que Isabella hable con Rosa.
   - Rótulos horneados en los fondos que nombran puzles viejos (p. ej. «SELLOS · AZUL · ROJO · VERDE», «AUTORIZACIÓN · A · B · C», «CAJÓN DE CUSTODIA · DÍA Y MES») quedan como ambientación hasta el próximo re-render; los textos en vivo ya no los mencionan.
   - `tests/levels_test.gd` comprueba que cada capítulo tenga una sola llave de puerta y que el único candado con clave sea el del cap. 1; `tools/audit_progression.py` avisa de contenedores con un puzzle del tipo equivocado y de pistas de Leo con banderas que nadie da.

11. **Ritmo y combate (pedido de Chris, 2026-12-08: «que el juego avance rápido y matar muchos zombis»).** Objetivo: 15–25 min por capítulo, textos cortos, muchos infectados y munición a la vista.
   - **Hordas:** `tools/plan_hordes.gd` busca huecos caminables (lejos de puertas ≥2,4 m, de interactuables y de otros enemigos) y escribe `tools/level_gen/horde_spots.json`; `tools/level_gen/hordes.py` decide cuántos y de qué tipo por sala y `Scene.save` los agrega (`Horde<n>` en «Enemies», `Supply<n>` en «Interactables»). Todo se dibuja en vivo: no toca los fondos. Tipos según el lugar: policías en la estación, bomberos y obreros en las vías y la maestranza, soldados en Buin y Nos.
   - **Límites Android:** máximo 6 enemigos vivos por sala; grupos de 1 a 4 nuevos por sala. Salas angostas (vagón, pasillo de servicio, tren descarrilado, cuarto de herramientas) llevan pocos o ninguno. `tools/audit_reach.gd` comprueba que ningún enemigo quede atascado fuera del área caminable.
   - **Armas:** cap. 1 pistola + escopeta (mesa de Raúl) + metralleta (casillero H. SOTO); cap. 2 Mauser (vagón, del sargento Rojas moribundo); cap. 3 rifle de francotirador (casillero del control de Buin, junto al soldado); cap. 4 lanzagranadas (taller, junto al soldado); cap. 5 bazuca (vagón del andén, junto al escolta).
   - **Cifras (jefes aparte; antes → después):**

     | Cap. | Enemigos | 9mm | Cartuchos | Fusil | Granadas | Cohetes | Curas |
     |---|---|---|---|---|---|---|---|
     | 1 Estación | 7 → 18 | 108 → 164 | 0 → 20 | 0 → 75 | – | – | 3 → 5 |
     | 2 Las vías | 15 → 36 | 55 → 108 | 38 → 56 | – | – | – | 6 → 8 |
     | 3 Buin | 16 → 33 | 73 → 93 | 20 → 40 | 115 → 165 | – | – | 7 → 10 |
     | 4 Maestranza | 27 → 49 | 101 → 152 | 34 → 60 | 75 → 105 | 0 → 26 | – | 9 → 13 |
     | 5 Centro de Nos | 14 → 27 | 77 → 121 | 24 → 50 | 28 → 73 | – | 3 → 7 | 6 → 10 |

   - Detalle y lectura en `docs/ECONOMIA.md` (`python3 tools/audit_economy.py`).

## Guardado y reanudación (2026-12-08)
- **Cambiar de app en el teléfono:** al pausar (`NOTIFICATION_APPLICATION_PAUSED`) se guarda una sesión temporal (`user://session_resume.json`, `systems/session_resume.gd`) con sala, posición, salud, enemigos y estado de la mochila. Si Android mata el proceso, al abrir el juego se reanuda ahí; si el proceso sigue vivo, el snapshot se descarta. No toca la ranura de las máquinas de escribir (trabajo de ChatGPT, rama P21, revisado y fusionado).
- **Máquinas de escribir:** 11 en total, al menos 2 por capítulo (inicio o cruce del capítulo y antes de la salida): cap.1 sala de espera y andén sur; cap.2 casilla de cambios y caseta de combustible; cap.3 control militar, cobertizo y estación de Buin; cap.4 acceso ferroviario y puesto sanitario; cap.5 atrio y preaislamiento. Las nuevas traen su mesita dibujada en vivo (`with_table`), así que no dependen del fondo prerenderizado.

## Cooperativo en pausa (2026-12-08)

Decisión de Chris: el modo cooperativo con Ignacia queda **fuera de la primera entrega**. Se oculta el botón «COOPERATIVO (PRUEBA)» del título (`COOP_VISIBLE` en `ui/title/title_screen.gd`) y el selector de personaje de Opciones. Código, escenas, datos y pruebas se conservan; para reactivarlo basta poner `COOP_VISIBLE := true` y mostrar de nuevo `Panel/Layout/Character`.

## Ajustes tras la prueba en el teléfono (2026-12-09)
- **Muerte:** el reintento vuelve al último punto de *esta* partida (inicio o máquina de escribir), nunca a un guardado viejo de otra partida (antes «Nueva partida» no borraba el guardado y morir te mandaba al capítulo 2). «VER ANUNCIO: SEGUIR AQUÍ» deja a Isabella en la misma sala, por su entrada, con vida llena y el mismo inventario.
- **Dificultad:** ~~la metralleta (con 30 balas de rifle) está junto a la pistola en la boletería, sin código~~ (cambiado el 2026-12-22: vuelve al casillero de don Héctor, ver «Sustos con sonido y fusil al casillero»). Cada capítulo (2, 4 y 5) deja 20 balas de rifle cerca de la entrada.
- **Letreros:** se quitaron los carteles blancos con el destino sobre los dinteles de las puertas (`door_frame` ignora `sign`). Los carteles de pared del escenario se mantienen. Las flechas de puertas siguen apagadas por defecto.
- **Objetos del suelo:** ya no brillan todo el rato; destellan ~0,5 s cada 4,5 s (`Pickup.FLASH_PERIOD`).

## Pisos, puntos de examinar y vías (2.ª ronda de prueba, 2026-12-09)
- **Pisos:** un infectado no puede morder ni embestir a Isabella si ella está a más de 1,3 m de altura (pasarela, entrepiso): se queda abajo gruñendo (`Infected.LEVEL_TOLERANCE`). La caseta de combustible tenía techo a 3,4 m y la pasarela a 2,1 m: Isabella no cabía arriba y la cámara la perdía en la escalera. Ahora el techo mide 4,8 m, hay cámara de nivel alto y `tests/vertical_test.gd` exige 1,85 m libres sobre cada pasarela de todas las salas.
- **Puntos de examinar sin objeto:** se quitaron los que apuntaban a cosas que ya no existen (válvulas del estanque, huella gigante, calendario, rejilla del canal, palancas de la fosa, cañería del paso). El parte del maquinista pasó a ser una nota visible sobre la pasarela. Regla: todo punto de examinar debe tener un objeto dibujado al lado.
- **Tren descarrilado:** la vía sale por un túnel al oeste (antes terminaba en una puerta); la puerta de servicio está al suroeste, fuera del eje de la vía; la vía es continua hasta el vagón y solo quedan dos rieles arrancados a un lado. Los trenes de los fondos son los modelos reales (`fetch_trains.py`), no cajas de colores.
- **Salas seguras (máquina de escribir):** toda sala con máquina de escribir queda sin infectados ni hordas, como en Resident Evil: entrar ahí es respirar. Lo hace `Scene.save` (tools/level_gen/tscn.py): si la sala tiene `typewriter`, borra los infectados vivos (los cadáveres de decorado se quedan) y `hordes.py` no agrega hordas. Salas seguras hoy: andén sur, sala de espera, caseta de combustible, casa de cambios, control militar, galpón de Buin, estación de Buin, acceso y puesto sanitario de la maestranza, atrio y preaislamiento de Nos.

## Coherencia visual: ventanas y exteriores
- Las ventanas del decorado automático (`detail.dress`) son vidrio nocturno oscuro con marco y barrotes
  (`window_night.tres`), no tarjetas naranjas. No se ponen sobre escaleras/balcones ni a la intemperie.
- El potrero (Buin) no tiene macetas: un campo abierto no lleva muebles de interior.
- Cada vez que cambia un generador de sala hay que re-renderizar su fondo (ver `tools/prerender/run_all.sh`).

## Muerte, escopeta y coherencia (ronda de pruebas en el celular)
- Pantalla de muerte: «VOLVER A GUARDADO», «EMPEZAR DE NUEVO» (partida nueva desde el inicio) y «VOLVER AL TÍTULO».
  Opciones también tiene «VOLVER AL TÍTULO» (pide confirmación: se pierde el avance sin guardar).
- La escopeta dispara en cono (`spread_degrees`, 20°): además del blanco alcanza a los infectados agrupados, con el daño según su distancia.
- Un cajón ya vaciado pierde el foco frente a ítems y puertas; «examinar» pierde contra los ítems (penalización 1,1).
- Locomotora volcada: no lleva marcos de puerta en el vientre; se entra por una escotilla de mantención y se sube por una escalera fija.
- Desmembrar a un infectado reparte las partes en cuadros distintos y ya no busca huesos por nombre vértice a vértice (congelaba el celular).

## Infectados «realistas» y puerta del coche (ronda siguiente)
- Modo Moderno: civil, pálido, obrero, pesado y soldado usan los modelos de vinish.dev (Nurse, Office Worker, Woman, Prisoner, Soldier; CC BY 4.0, en CREDITS.md; el Brute se quitó el 2026-12-21). El pack «caricatura» se borró: policía, quemado, rápido y bombero también usan estos modelos.
- El desmembramiento funciona con modelos de varias superficies (piel, ropa, ojos…).
- Tren descarrilado: la puerta del coche de pasajeros ya está donde el modelo tiene su puerta (extremo oeste, junto al túnel); antes el botón de entrar estaba en un punto sin puerta a la vista.
- Combate más ágil: un golpe ya no cancela la recarga ni el apuntado (solo frena a Isabella 0,3 s si no está en combate; antes 0,55 s y bloqueaba apuntar, disparar y recargar, así que acorralada no podía defenderse). Recarga más corta (pistola 1,1 s, mauser 1,5 s, rifle 1,8 s, escopeta 1,9 s), giro al apuntar más rápido (16), el blanco se busca en cuanto se apunta, bajar el arma corta la pose de disparo y las transiciones de animación son más cortas.
- Escopeta: ya no está sobre la mesa; sigue en el cuerpo del carabinero (rincón sureste de la bodega). Al «REGISTRAR» la cámara hace un acercamiento en plano directo al arma sobre el cadáver y aparece «MANTÉN PARA COGER» (barra de ~1,8 s; si se suelta, retrocede) o «DEJAR». Al terminar, la cámara vuelve a la sala y la escopeta pasa a la mochila. Es el tipo `corpse_loot.gd` (reutilizable para otros hallazgos en cuerpos).
- Marcha de Isabella: en la caminata los brazos cuelgan a los costados con balanceo suave y en el trote los codos van doblados pero separados del cuerpo (ya no los puños juntos al pecho); cada brazo se balancea al contrario de la pierna del mismo lado. Se aplica con `tools/fix_arm_gait.gd` sobre `cony_animations.res` (las piernas no se tocan).
- El carabinero de la bodega está sentado contra la pared oeste, bajo el grafiti «KM 42»: casco, cabeza caída, un brazo muerto en el suelo y el otro sobre el regazo con la escopeta, sangre en la ropa, mordidas, charco y manchón en la pared (`corpse_pose = sit_wall`, `actors/enemies/corpse_pose.gd`). Durante el acercamiento los infectados vivos se congelan y los cercanos se esconden. Las texturas de los infectados son de 512 px (optimizadas para el celular).
- Reintentar tras morir («VOLVER A GUARDADO») no repite el video de apertura ni las cinemáticas/intros ya vistas (antes dejaba ~10 s de pantalla negra con controles bloqueados, parecía un cuelgue).

- **Escena del carabinero (acercamiento) y escopeta de caza:** el acercamiento ahora es una pequeña escena de cine: barras negras, viñeta y grano, foco frío de ventana con sombra sobre el ladrillo, brasa cálida que parpadea, polvo en el aire, latidos que se aceleran mientras Isabella mantiene COGER (la cámara baja hacia el arma con pulso de mano) y destello rojo al tomarla. La sangre del cuerpo (rostro de infectado, mordidas con carne desgarrada y chorreras, salpicaduras) se proyecta con un shader propio (`actors/enemies/corpse_blood.gdshader`) porque el renderizador Compatibility no dibuja `Decal`; charco y manchón en la pared son planos. Texturas procedurales: `tools/make_corpse_gore.py`. La escopeta pasó a ser una escopeta de caza de dos cañones superpuestos, culata de nogal y caja grabada (`tools/build_shotgun_model.gd`), por pedido de Chris (referencia: dibujo de escopeta superpuesta con cartuchos rojos). Segunda pasada ("que se vea real"): bordes biselados y curvas suaves en culata, caja y antebrazo, bocas con orificio y corona, pasadores y palanca, y materiales PBR reales de ambientCG (CC0): nogal Wood026 (color, normales, rugosidad) y acero Metal041A (normales/rugosidad a 256 px) más el grabado procedural de la caja; fuentes en `tools/shotgun_src/`, vista previa con `tools/capture_shotgun_model.gd`.
- **Carabinero realista:** el cadáver sentado de la bodega dejó el modelo de vinish y usa un soldado de rostro y equipo reales (*Soldier* de grab3d.com, CC0, 24 huesos) reducido de 279k a ~36k triángulos con `tools/make_carabinero_model.py` (cabeza y cuerpo se simplifican por separado para conservar el rostro; albedo de 2048 px teñido «muerto»: piel cerosa y uniforme verde oscuro). Datos propios en `data/enemies/corpse_carabinero.tres`, mapa de huesos `soldier_bone_map.tres`; la pose, la sangre proyectada y el equipo (`corpse_gear.gd`) funcionan igual. Si se quiere un enemigo vivo con este modelo hay que re-teñir el albedo (aquí ya viene «muerto») y retargetear animaciones (el esqueleto no tiene dedos).
- **Correcciones (sala de espera y trote):** el generador de la sala de espera y el de la sala de aislamiento creaban dos veces los grupos `Props` y `Lights`; Godot se quedaba con el segundo y se perdían la máquina de escribir, la expendedora, sillas y luces (también en el fondo prerenderizado). `legacy_detail_adapter.py` ya no duplica grupos y se re-renderizaron esas salas. Además `tools/fix_arm_gait.gd` no movía el esqueleto al medir las piernas (faltaba una animación activa) y el trote dejaba ambos antebrazos adelantados como esposada: ahora cada brazo oscila con la fase de su pierna.
- **El carabinero en detalle:** uniforme verde oliva con trama y suciedad (`tools/make_carabinero_uniform.py`), piel verdosa, ojos lechosos, cinturón blanco, pistolera, tolete, radio con antena, parche «CARABINEROS», chapa dorada y cartuchos rojos en el suelo (`actors/enemies/corpse_gear.gd`). La cabeza cae menos para que se vea el rostro (necrosis, ojeras, ojos inyectados, lágrimas de sangre, herida en la mejilla, labios rotos). El acercamiento tiene tres planos: general, rostro (se acerca solo 3,5 s) y arma (al sostener COGER).

## Mapa de zona como plano (2026-12-10, pedido de Chris: «más decente, más tipo mapa»)
- **Qué es:** el mapa de la mochila ya no es un grafo de cajas. Es un **plano visto desde arriba**, estilo Resident Evil 2: cada sala con su forma real a escala y las salas pegadas por sus puertas (separadas 0,6 m). Papel azul oscuro con cuadrícula de 1 m y de 5 m.
- **Colores:** gris con contorno punteado = sin explorar; **azul** = visitada y despejada; **rojo** = visitada con algo pendiente (objeto, nota, puzle). Las puertas son rectángulos azul claro; cerradas con llave, rojas con candado dibujado (sin emojis). Flecha amarilla parpadeante = posición y dirección reales de Isabella. Leyenda con muestras de color abajo.
- **Escala:** el plano entero cabe en el área del mapa; si una zona es enorme se desplaza con el dedo.
- **Datos generados, no a mano:** `tools/build_zone_maps.gd` recorre cada sala con el cuerpo real de Isabella (relleno de celdas de 0,25 m), saca el contorno (cierre morfológico + Douglas-Peucker 0,2 m), toma las puertas y acomoda las salas (BFS desde la primera, sin rotar; si se encima con otra, se aleja por la puerta). Guarda en cada sala de `data/zones/*.tres`: `outline`, `map_offset`, `map_doors`, y conserva `map_offset_fix` (ajuste manual en metros que se suma al desplazamiento).
- **Regenerar** (cuando cambie la planta de una sala): `godot --headless --path . -s res://tools/build_zone_maps.gd -- [zona ...]` (sin argumentos hace todas). Ver el resultado: `xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_map.gd -- <carpeta> <zona>`.
- **Si una sala sale mal ubicada:** ponerle un `map_offset_fix` en su `.tres`. Si una sala no trae `outline`, se dibuja como rectángulo en su `grid_position`.
- Código: `ui/inventory/zone_map_view.gd` (escala, estado, parpadeo solo con el mapa visible) y `zone_map_draw.gd` (dibujo). Nada se calcula en el teléfono salvo escalar.

## Audio: cinemáticas, pasos por piso e impactos (2026-12-11, queja de Chris tras probar en el teléfono)
- **Cinemáticas (todas):** `systems/cinematic_guard.gd` (`CinematicGuard.begin/end`, lo llama `SceneLoader` en la apertura y en cada cinemática de sala): Isabella no recibe daño (`Player.cinematic_immune`) ni se controla, y los nodos del grupo `enemies` quedan en `PROCESS_MODE_DISABLED` (no avanzan ni golpean). Al terminar vuelven con su modo anterior. Prueba en `systems_test.gd` (infectado pegado a Isabella, 3 s sin perder vida).
- **Skull (cinemática de la vía norte):** pasos pesados (`creature_step_far`, 3 variantes, cada uno más fuerte), respiración grave (`creature_breath`, 3), rugido (`creature_roar_far`) y chillido distorsionado (`creature_scream_far`), sincronizados con el tiempo de `levels/kit/cinematic.gd`.
- **Pasos por piso:** `actors/player/footsteps.gd` (Isabella -9 dB; infectados no pesados -17 dB). Detecta el contacto del pie con los huesos `foot` del esqueleto, lanza un rayo hacia abajo y lee el metadato **`surface`** del StaticBody del piso: `concrete`, `tiles`, `wood`, `gravel`, `metal`, `dirt` (sin metadato = concreto). Suena `step_<piso>_1..4` con tono al azar ±5 %. `tools/level_gen/roomkit.py` escribe `metadata/surface` en cada bloque según su material (concrete_floor/paving_floor/asphalt→concrete, tiles_wall→tiles, planks/wood→wood, gravel→gravel, metal/rust/iron_green→metal, dirt→dirt); salas se regeneran con su `.py`, nunca a mano.
- **Impactos de bala:** sobre infectados suenan capas de carne sintetizadas (`tools/audio/build_impacts.py`): `hit_<clase>_1..5` al cuerpo y `head_<clase>_1..5` a la cabeza (suma el chasquido de hueso). La clase sale del arma (`WeaponData.impact`): `pistol` (seca y corta), `light` (subfusil/fusil, rápida y ligera) y `heavy` (escopeta y explosivos, grave y pesada). Tono ±8 %, volumen ±1,5 dB (`Sfx.play_varied`) y nunca la misma muestra dos veces seguidas. Si el disparo no tiene blanco, `Footsteps.shot_impact` lanza un rayo al frente y suena `impact_wall_1..3`, `impact_wood_1..3` o `impact_metal_1..3` según `surface`.
- **Culatazo (2026-12-15, pedido de Chris: «el culatazo no se refleja en el personaje»):** `actors/player/recoil_kick.gd` (SkeletonModifier3D hijo del esqueleto de Isabella) empuja hacia atrás y arriba cadera, columna, pecho, cuello, cabeza, hombros y brazos en cada bala, con resorte amortiguado (pico rápido y retorno suave). Valores por arma en `data/weapons/*.tres` (`recoil`, `recoil_time`, `recoil_step`): pistola 0,8 / 0,18 s; Mauser 1,1 / 0,22 s; fusil 0,55 / 0,15 s (las ráfagas suman con tope 1,6×); escopeta 2,2 / 0,34 s con paso de 5 cm; francotirador 1,7 / 0,28 s; lanzagranadas 1,5 / 0,28 s; bazuca 2,4 / 0,34 s. Sin efecto en cinemáticas ni al morir. No añade sacudida de cámara, luz ni pausa de impacto (eso es G4).
- **Isabella:** `hurt_1..4` más suaves; `isabella_death_1..2` al morir. **Pistola:** `shot_1..4` (crujido seco + cuerpo grave). Fusil y escopeta sin cambios.
- **Fuentes (todas CC0, OpenGameArt; detalle en CREDITS.md):** `tools/audio/build_foley.py` (mono, 22,05 kHz, Vorbis; ~0,4 MB en total). Hay que aprobarlos por oído en el teléfono.

## Notas y documentos con papel propio (2026-12-15, queja de Chris: «las notas tienen el mismo diseño»)
- Cada documento (`data/documents/*.tres`) declara su **tipo de papel** (`style`): hoja lisa, libreta de espiral, agenda, cuaderno cuadriculado,
  libro o manual, carta con membrete, formulario a máquina (y escrito a mano), papel arrugado, boleto (frente y reverso), nota adhesiva,
  mensaje de celular y libro de registro con columnas. Cada uno trae su fondo dibujado por código, su color de papel, bordes, sombra, ángulo leve y su letra
  (manuscrita según quien escribe, de imprenta en libros, de máquina en boletos y formularios). Catálogo: `ui/reader/document_styles.gd`.
- **Regla de escritura:** la fecha y la hora NO encabezan una nota por obligación; solo llevan hora el boleto, la agenda, los libros de registro y
  lo que sea un parte oficial. Un apunte apurado no lleva fecha. Los textos suenan a persona: tachones `[s]..[/s]`, abreviaturas, frases cortadas, letra que se
  achica al apurarse, garabatos entre corchetes y alguna postdata. Nunca cambian los hechos, las llaves ni las pistas.
- Cada documento relevante es **un objeto distinto en la sala** (agenda en el estante del jefe, libreta del cabo, boleto en la vía, nota adhesiva de Rosa, libro de
  turnos y manual en la cabina de señales...), con su texto de botón (LEER LIBRO, LEER AGENDA...).
- Rendimiento: la letra se precarga una vez; abrir un documento solo asigna recursos que ya existen. Texto largo con scroll táctil.
- Se regenera con `tools/level_gen/data_documents.py` (caps. 1 a 3; presentación en `doc_presentation.py`), `data_maestranza.py` y `data_nos.py`; los objetos 3D con `doc_props.py`.

## Escenas de encuentro con franjas (2026-12-15, EN0–EN2)
- Las conversaciones con gente viva (Arturo, la muchacha) son **escenas con franjas negras** (12 % arriba y abajo, 0,25 s): el subtítulo va dentro de la franja inferior, sin tapar caras. El juego **no se pausa**; controles, HUD y stick quedan bloqueados y todo se restaura al terminar o abortar.
- **No se pueden saltar** (decisión de Chris): el texto avanza por tiempo. Solo se aborta por seguridad (cambio de sala, muerte, carga).
- Isabella camina sola a su marca (0,85 m/s) y la persona entra (~1 m/s) y sale por una puerta **fuera de cámara**: solo se oye abrir y cerrar. La cámara fija de la sala no cambia.
- No empieza con un infectado vivo en la sala. La marca de «ya visto» se pone al **empezar la salida** y se guarda en la partida.
- **La muchacha** (hija de Arturo, casa de cambios): al llegar del paso bajo nivel entra por la puerta de la vía (fuera de cámara, solo suena), habla 5 líneas con mochila y sigue a Paine. **Corregido el 23-12-2026:** viene de Buin, así que sale por el paso bajo nivel, el camino por el que llegó Isabella (la reja del patio se abre desde abajo); en la escena viva de respaldo todavía se va por donde vino, porque la puerta del paso está a la vista y una persona no la puede abrir en cámara. Una sola vez (`met:muchacha`). El ferroviario del convoy es otra persona (modelo preso, overol naranja) para no repetir su cara. En la escena nueva del 23-12 sí se ve: se va por el paso bajo nivel, hacia Paine.
- **Video generado por IA como FMV (16-12-2026, primer caso):** la escena de la muchacha en la casa de cambios se muestra como un video de 10 s hecho en Nano Banana (`assets/video/muchacha_descubrimiento.ogv`), entre las franjas de cine, sin poder saltarse y con el audio del video en silencio (suenan el ambiente y los sonidos del juego); reemplaza a la escena viva, que queda de respaldo (interruptor `EncounterDirector.video_enabled`; si el archivo falla corre la viva). **Es una prueba:** depende de cómo corra la decodificación Theora en el teléfono (hay versión baja 640×360, `LOW_RES`) y de que Chris apruebe el resultado; si funciona se podría repetir con Arturo y Hernán. Detalle en `docs/PLAN_ENCUENTROS.md` («Video muchacha»).
- **Reabierto (16-12, tras dev-16):** Chris dice que estas escenas «no son funcionales» y que los tres vivos se ven muy raros; pide una escena tipo Dario Rosso de RE3 (cortes, primeros planos, presencia). Se reabre «sin plano extra de cámara». Análisis y propuesta (subtítulos legibles, cortes entre las cámaras ya pintadas, «descubrir» a la persona en vez de hacerla entrar, modelos humanos nuevos, primeros planos con placa desenfocada) en `docs/ANALISIS_ESCENAS_CINE.md`; encargo P24 en `docs/CHATGPT_P24_ESCENAS_CINE_PROMPT.md`. **Decisiones de Chris (16-12-2026):** (1) se reabre «sin plano extra»: cortes secos entre las cámaras ya pintadas de la sala; (2) la persona **ya está en la sala** al llegar Isabella (se la «descubre», como Dario Rosso; la muchacha agachada); (3) **tocar la pantalla pasa a la línea siguiente** (solo tras 1,0 s de línea, nunca salta la escena); (4) modelos humanos nuevos sobre base Quaternius CC0 (los arma Claude); (5) Arturo no aparece apenas empieza el juego (queda de pie, empieza tras 6 s de juego libre y con la cámara del andén); (6) ChatGPT programa **solo T2 y T3**, Claude hace T4 (primeros planos) y los modelos, las imágenes las genera Chris en Nano Banana. Todo en `docs/CHATGPT_P24_ESCENAS_CINE_PROMPT.md` y `docs/NANOBANANA_PERSONAJES_PROMPTS.md`; capturas de hoy en `docs/capturas_escenas/`.
- **Video de Arturo en el andén (20-12-2026):** segunda escena como FMV (`assets/video/arturo_anden.ogv`, 10 s): mismas condiciones de disparo que la escena viva (una vez, `met:arturo`), sin saltar, audio del video en silencio (suenan noche, pasos sobre adoquín y puerta lejana), con la escena viva de respaldo e interruptor `video_enabled`. Detalle en `docs/PLAN_ENCUENTROS.md` («Video Arturo»).

## Cada sala dice qué es (2026-12-22, pedido de Chris: «no veo televisiones o nada con respecto a que corresponde a cada sala»)
- **Regla:** cada sala lleva a la vista, en al menos una de sus cámaras, objetos que solo tendrían sentido en ella. Los muebles de relleno (escritorio, estante, archivador, cajón de madera al azar)
  no cuentan. `detail.dress(..., furniture=False)` deja el zócalo y las luces y la sala pone sus muebles a mano; así nada tapa una pista ni queda atravesado.
- **Primeras tres (rama de prueba):**
  - *Sala de espera:* televisor encendido con el aviso del tren de evacuación, pizarra de salidas (todo suspendido y el tren especial atrasado), fila de asientos y equipaje abandonado.
    El reloj de las 7:12 queda despejado y con el balazo dibujado que ya contaba su texto. Fuera el estante que lo tapaba, la ventana nocturna encima de la boletería y los cajones de madera.
  - *Boletería:* puesto de venta con silla, computador, impresora de boletos y teléfono; computador en el escritorio del guardia; archivadores, calendario y avisos. Ventanillas, estantes y caja fuerte van pegados a su muro.
  - *Cabina de señales:* tablero con el diagrama de la vía y lámparas de vía ocupada, palancas sobre un bastidor que llega al piso, silla mirando a la consola, teléfono y radio sobre ella,
    computador de partes, banco de trabajo con la caja de herramientas encima y la ventana a la vía que el texto ya mencionaba.
- **Televisor:** el mueble va en el fondo prerenderizado y la imagen (`tv_screen.tscn`, `shaders/tv_screen.gdshader`) dentro de `Interactables`, para que parpadee en vivo sin costo de luces ni script.
- **Piezas nuevas** en `tools/level_gen/office_props.py`, hechas por código (sin modelos de terceros).

## Sustos con sonido y fusil al casillero (2026-12-22, pedido de Chris)
- **Los sustos se oyen, no se narran.** `levels/kit/sound_cues.gd` reproduce una secuencia de sonidos con lugar y tiempo; la usan los `StoryBeat` (hijo `Sounds`) o la intro de la sala (`with_intro`). Sala de espera: cinco pasos pesados cruzan el techo, paran encima de Isabella y recién ahí hablan. Paso bajo nivel: siete pasos más graves van de la entrada a la salida mientras se lee la intro. Bodega: la puerta revienta. Vagón: manotazos en cuatro ventanas y un vidrio que se quiebra.
- **Las emboscadas no pausan el juego.** `StoryBeat.shout_only` dice las líneas como gritos (`Dialogue.shout`), sin cuadro y sin quitar el control. Regla: un susto en plena acción nunca abre un cuadro de diálogo.
- **Silencio antes del golpe:** `AudioDirector.hush(segundos)` corta la música mientras está abierto el mensaje «Encontré…» y durante la secuencia; después vuelve de a poco.
- **Los infectados oyen los disparos** (pendiente desde el 2026-11-24): `actors/enemies/infected_hearing.gd` y `noise_range` en cada arma: pistola 9 m, Mauser 10, fusil 12, escopeta 14, rifle con mira 16, lanzagranadas 18, bazuca 20. Reaccionan a destiempo (más tarde los más lejanos), solo en el mismo piso; los que se hacen los muertos oyen a la mitad de esa distancia.
- **El fusil de asalto vuelve al casillero H. SOTO** (código 0712) con 75 balas: el total del capítulo no cambia (30 que estaban en la boletería + 45). Chris lo confirmó sabiendo que el comienzo queda más difícil. El libro de la boletería, el papel de Rosa y la pista de Leo dicen dónde está.
- **Isabella cambia de aspecto** (decisión de Chris, 2026-12-22, tarde; reemplaza el «Déjala como está» de la mañana): cara 1 de pelo largo suelto, pelo rojizo, chaqueta de mezclilla, polerón mostaza, jeans, zapatillas y mochila chica. Ficha: `docs/ISABELLA.md`. Hay que rehacer los videos de Arturo y de la muchacha. En el juego desde el 23-12-2026 («Une las tres»); los dos videos siguen con la anterior hasta que entren sus escenas nuevas.
- Pruebas: `tests/scares_test.gd`.

## Escenas en vivo con personas descargadas: el teniente Salinas (2026-12-22, pedido de Chris: «movimientos reales, no inventarlos»)
- **Estado: en el juego** (24-12-2026), en `levels/tracks/galpon_carga.tscn`. La sala de prueba y su botón del título ya no existen.
- **«La lista» (23,6 s):** el teniente cuenta gente apoyado en el tope de la vía y arranca la hoja con el nombre de Isabella. **«El tope» (26,5 s, once planos):** se suelta el vagón, lo aprieta contra el tope y lo parte por la cintura, a la vista. Él no se da cuenta; Isabella sí: grita, retrocede, se tapa la boca, no puede mirar y le miente. Se tiene que entender sin leer (pedido de Chris: «la muerte no se entiende»). Entre las dos, TOMAR LA HOJA (o esperar 8 s).
- **Cuerpo y movimiento:** Microsoft Rocketbox (MIT), captura de movimiento real; encima se calculan mirada, ojos, boca según el texto y manos apoyadas. Isabella usa su modelo nuevo (`docs/ISABELLA.md`), que mueve la boca y la cara.
- **Reglas:** 18 a 27 s; cámaras propias; franjas y subtítulos de siempre; no se salta, un toque tras 1 s pasa a la línea siguiente; solo milicia; todo se restaura al terminar o cortar. Motor en `levels/kit/live/`, tubería en `tools/cinematics/README.md`.
- Pruebas: `tests/live_scene_test.gd`.

## Escenas en vivo del capítulo 1 (2026-12-23, Chris aprobó las fotos fijas: «Graba las escenas»)
- **Estado: grabadas en su sala de verdad, en rama aparte. Todavía no parten solas al jugar:** falta el visto bueno de los videos y conectarlas (abajo).
- **«¿Quién está contigo?» (boletería, 27 s):** no hay señal, entra Paz, pregunta por un vagón cerrado y oye respirar a alguien. La manilla baja sola y hay dos pies bajo la puerta de JEFATURA.
- **«Cumplí» (bodega, 30 s):** el cabo Fuentes la frena («No me toque»), muestra la mordida, deja el recado para su teniente, entrega la escopeta y deja de respirar. Ella se queda un momento agachada antes de pararse.
- **«Las manos» (andén sur, 31,4 s):** un infectado se le viene por detrás y lo bota un disparo ajeno; Salinas la encandila y pregunta por los suyos. Con `talked:fuentes` ella le dice dónde quedaron el cabo y el sargento; sin esa bandera, que hay uno mordido en la bodega. Él calla un segundo, le pide el nombre, lo anota en el 211 y se separan: él por la vía, ella por la reja.
- **Regla del teléfono (Chris):** si hay que leer la pantalla, primera persona y de frente; visto desde afuera, mano cerrada y teléfono al oído.
- **Cómo están hechas:** `tools/cinematics/escenas/<id>.py` escribe planos, actuación, objetos, luces, textos y sonidos en `data/live/<id>/`; las corre `levels/kit/live/live_reel.gd` con su elenco propio y al final la sala queda como estaba. Las manos con más forma solo se usan en primeros planos.
- **Falta para conectarlas:** boletería después de tomar la pistola (reemplaza StoryPaz1) y el botón de aguantar la respiración; bodega al HABLAR con Fuentes, con el cuerpo nuevo también cuando se levanta; andén sur después de StoryPaz2, que cambia a «NO vengas a Alameda» y «Ya voy caminando, tonta», y el infectado caído queda tendido.
- **Dedos (Chris, 2026-12-23: «doblados hacia atrás»):** la media falange de Isabella recibía mal el movimiento. Corregido en las cinco escenas; `tests/finger_bend_test.gd` falla si una articulación se dobla más que una mano real.
- Pruebas: `tests/reel_scene_test.gd`.

## Encuentros rehechos con la Isabella definitiva (2026-12-23, Chris: «Haz las tres cosas»)
- **Estado: en rama aparte, sin conectar.** Mismo lugar y banderas (`met:arturo`, `met:muchacha`, `met:hernan`).
- **Don Arturo (andén norte, 18,4 s)** y **la muchacha (casa de cambios, 24,4 s; 20 s si no se vio el cuerpo):** aprobadas para grabar. Al conectarlas reemplazan `arturo_anden.ogv` y `muchacha_descubrimiento.ogv`, y hay que ajustar `tests/encounters_test.gd`.
- **La muchacha se va por el paso bajo nivel**, por donde entró Isabella: viene de Buin y va a Paine. Con `seen:arturo_dead` Isabella recuerda el cuerpo, calla y al quedar sola dice «Va a pasar al lado de él. No supe decírselo.»; solo con `met:arturo` le cuenta que su papá la anda buscando por la vía; sin nada, que no ha visto a nadie así.
- **Hernán (oficina del jefe, 25,8 s):** antes salía de espaldas; ahora se le ve la cara y muestra la foto de su señora de abrigo rojo. En fotos fijas; grabarla espera el sí de Chris. Al conectarla, su cadáver del tren descarrilado tiene que usar este mismo cuerpo.

## Primer encuentro con Skull, tren descarrilado (2026-12-23, Chris: «Sí, ármala así»)
- **Estado: grabada, sin conectar.** `skull_tren`, 19,4 s (2026-12-25: sin el plano final en que ella giraba lento; dos líneas de lo que piensa); sigue el video que mandó Chris (2026-12-23: caída con peso, polvo, grito de frente con los brazos abiertos).
- **Qué pasa:** Skull anda arriba del coche volcado rayando la lata con el gancho; Isabella levanta la vista; él le cae al frente, se agacha con el golpe, se endereza despacio entre el polvo, abre los brazos y ruge sin avanzar. Siempre lento (0,6 m/s): «no da miedo, es como si llegara volando». Archivo previsto: `skull_tren.ogv`, bandera `cinematic:skull_tren`.
- **Parte** al recoger el fierro en (-3,4; 2,0), de vuelta de la caseta, para que no quede pegada a «Contesta». **Termina** en la puerta del vagón (2026-12-25), con Isabella en (-3,4; 1) mirando al oeste y Skull de pie en (4,8; 1): los dos entre los rieles, que van enterrados y solo asoman 4 cm. Correr y trabar la puerta lo hace el jugador.
- En el túnel sigue apareciendo solo la sombra: aquí se le ve entero por primera vez. Nadie explica quién es.
- **Trenes:** pintura remachada con óxido y fierro de bogie (`tools/make_train_textures.py`, a partir de las texturas CC0 del juego); cambia `train_blue`, `train_red` y suma `train_iron`. La forma y los recorridos no cambian.
- **Capucha de Isabella:** `tools/isabella/capucha.py` quita del modelo las correas y el pelo que la atravesaban por atrás.
- Skull actúa con sus propios movimientos (`levels/kit/live/live_beast.gd`), no se hornea como las personas.

## «Contesta», tren descarrilado (2026-12-24)
- **Estado: en ocho fotos fijas, sin grabar.** `contesta`, 20 s, siete planos. A las 00:20 Hernán escribió que la encontró helada y que le dejó su teléfono en el abrigo. Isabella lo llama para ubicarlos: «A ver si suena.» La luz late dentro del abrigo rojo; él está muerto a su lado, con la foto. Ella corta, la luz se apaga, y la mano de la señora se cierra sobre el bolsillo. El control vuelve mientras se levanta.
- **Al conectarla:** los dos cuerpos pasan al rincón entre el túnel y la locomotora, ella en (-10,5; -0,24) y él en (-10,27; 0,34); se saca el celular botado; la infectada que se levanta tiene que usar este cuerpo (`assets/characters/senora`). Hoy la `Esposa` está en (-8,1; 3,9), dentro del volumen del coche: hay que revisar si se alcanza a ver.

## Muñecas, caminatas y la muerte nueva de Salinas (2026-12-23, comentarios de Chris a los siete videos)
- **Aprobadas, no se tocan:** «Cumplí» y don Arturo.
- **Muñecas y codos «quebrados»:** todo el giro de la mano caía en la muñeca. Ahora se reparte con el antebrazo y el codo acompaña (`tools/cinematics/articulaciones.py`). `tests/joint_range_test.gd` mide muñeca, codo, hombro, pie, tronco y cabeza en cada cuadro, y falla con ángulos que una persona no hace o con saltos.
- **Nadie gira con la cadera quieta ni aparece parado:** se dan pasos para darse vuelta (`girar`), se camina con un ciclo completo (`camina`) y la muchacha se levanta con una captura real.
- **«El tope», idea de Chris:** una mano de vieja tira la palanca del freno, afuera del portón. No se le ve la cara, Isabella no la ve y nadie explica quién es. El tope es de acero, con dos postes y una viga a la cintura; Salinas intenta salirse y el corte va justo en la viga. **En catorce fotos fijas: no se graba sin el sí de Chris.**
- **La herramienta avisa sola** (`Reel.revisar()` en `tools/cinematics/reel.py`): persona que aparece o desaparece en cámara, objeto en la mano a más de 2 cm de los dedos, cuerpos que se atraviesan.

## Segunda revisión de las escenas (2026-12-23, Chris: «Decide tú los arreglos de lo que encuentres»)
- **Textos según la partida:** en `escena.json` una línea puede traer `segun` (bandera → texto) y un plano o línea `si`/`no` (solo con, o sin, esa bandera). `banderas` dice con cuáles se graba el video. «La lista»: «Rojas habló con usted» solo con `talked:rojas`.
- **Cuerpos y objetos:** el fusil de Salinas va terciado con correa (`tools/cinematics/correa.py`); Isabella guarda el teléfono antes de levantar las manos; al oído la pantalla va contra la mejilla y apagada; el infectado del andén sur es un obrero y cae con los brazos apoyados; las botas de Salinas se ven en «El tope»; la libreta es la misma en las dos escenas y tiene una persona por línea.
- **Caras:** Isabella tiene gestos distintos para duda, miedo, pena, mentira y firmeza (`cast.her_face`); «La lista» y «El tope» conservan la cara que Chris aprobó (`her_face_salinas`). Fuentes tiene ojos café oscuro y cara de dolor. La muchacha se ve joven, de edad de estudiante.
- **Largo:** hasta 32 s por escena.

## Lógica de los capítulos 1 y 2 (2026-12-22, revisión pedida por Chris: «arregla todo»)
- **Fin del capítulo 1:** la partida se guarda al llegar a la pantalla final, apuntando al capítulo 2. Cerrar el juego ahí ya no hace perder el capítulo.
- **No se sale sin pistola:** la barra de la bodega solo se retira después de encontrar la pistola; Leo manda a la boletería. Vale también para partidas ya empezadas.
- **Patio (cap. 2):** el candado de EFE pasó de la reja del paso a la puerta del galpón. La reja se tranca por dentro y se abre desde abajo. Orden único: vagón, llave, galpón, pasarela, drenaje, paso. Las partidas con la reja ya abierta quedan con ambas abiertas.
- **Volver a una sala con infectados** (`actors/enemies/reentry_guard.gd`): nadie de pie espera a menos de 3 m de la puerta; pasa al punto de llegada más lejano. La primera visita no cambia.
- **Los infectados conservan su estado al volver:** el muerto queda donde cayó y el herido sigue herido.
- **Nada se pierde por mochila llena:** un moribundo espera a que haya espacio antes de hablar; un estuche entrega siempre la llave y guarda el resto. El mapa marca la sala pendiente mientras falte recibir el arma.
- **Los textos respetan lo que Isabella vio:** Hernán, Arturo, Rojas y Raúl tienen una versión para quien no los conoció (`known_flag`, `known_item`). Paz 2 no llega sin Paz 1.
- **Por qué hace falta la llave de la rampa:** otros saltaron a la vía; Isabella no, porque con un pie torcido no podría correr.
- Prueba automática: `tests/logic_test.gd`.

## Diálogos, gestos y cuerpos de los capítulos 1 y 2 (2026-12-23, segunda revisión: «qué cosas no tienen sentido, diálogos, personajes, actitudes, movimientos»)
- **Isabella baja la pistola para conversar** (`Player.begin_talk()` / `end_talk()`): con un moribundo se agacha, salvo que esté en un asiento; en la puerta de Raúl queda de pie. Le mira la cara al herido (`actors/shared/face_look.gd`; el clip de agacharse mira al suelo). Al terminar recupera el arma.
- **Nadie se congela al hablar:** el cuadro de diálogo pausa el juego, pero Isabella y el moribundo siguen respirando y él la mira. Muere a la vista: baja la cabeza mientras se leen las últimas líneas.
- **Un moribundo vivo parece persona:** `civil=True` en `k.dying` le deja piel y ropa limpias hasta que se levanta. Don Lucho se sienta y se aprieta la pierna (`sit_leg`).
- **Isabella le contesta a la muchacha según lo que sabe de don Arturo** (`line_variants` en `k.encounter`, primera bandera que calce): lo vio muerto (calla, y después lo piensa), habló con él o no lo conoció.
- **`seen:arturo_dead`** se marca al mirar el cuerpo (`sets_flag` en `k.examine`); `also_requires` en `k.story_beat` pide una segunda bandera. Las líneas de sala esperan a que termine una escena en curso. Una escena que ya trae la línea final de la muchacha marca `beat:muchacha_gone`.
- **Los cadáveres quedan enteros sobre el suelo** (`CORPSE_POSE.prone`): antes se daba vuelta la muerte de espaldas y la cabeza quedaba enterrada. El maletín de don Arturo es el mismo que lleva vivo.
- **La sangre de la ropa son manchas, no lunares** (`TILED_CLOTH` en `infected_gore.gd`): los modelos de civil repiten su tela 20 veces por metro y la mancha salía cada 5 cm.
- **Nadie nombra a quien no conoció**, y Paz pide siempre lo mismo: «No vengas a Alameda».
- Prueba automática: `tests/people_test.gd`. También revisa que cada frase de `tests/bot/text_rules.gd` siga existiendo en el juego.

## Reja de la rampa, salida del capítulo 1 (2026-12-22, pedido de Chris: «parece un pedazo de lata parado»)
- La plancha lisa del andén sur es ahora un portón de fierro de dos hojas: pilares apernados al piso, barrotes con punta, argollas, bisagras, chapa «PROHIBIDO BAJAR A LA VÍA»,
  cadena nueva y candado (los que ya contaba el texto). Antes desaparecía al usar la llave; ahora la cadena cae, suena y las hojas se abren hacia la vía mientras se lee el mensaje.
- Es solo la imagen (`levels/kit/ramp_gate.gd`, pieza y mallas de `tools/level_gen/ramp_gate.py`): llave, textos, pregunta y paso siguen en `chapter_exit.gd`. Se dibuja en vivo dentro de
  `Interactables`: los fondos prerenderizados del andén sur no cambian. Mallas propias, con las texturas CC0 del juego.

## Objetos con sentido en los capítulos 1 y 2 (2026-12-23, pedido de Chris: «asientos azules chiquititos… que no tienen ningún sentido»)
- La causa era el relleno: `METRO_ROOMS` ponía sillas de un paquete a menos de la mitad de su tamaño, `detail.dress` arrimaba muebles a un muro imaginario a 30 cm del real y varias salas
  usaban piezas a escala 0,45. El mínimo de 40 objetos por sala empujaba a eso: se eliminó (`docs/ESTANDAR_DETALLE.md`, «Objetos con sentido»).
- Cada sala lleva solo lo que es: **baños** con inodoros, lavamanos con su espejo, el espejo roto de Rosa y los zapatos del cubículo; **sala de máquinas** con tablero, canaleta y taller contra el
  muro; **oficina** con un solo escritorio y la sangre de Raúl hasta el baño personal; **bodega** con sacos, el abrigo y la botella que nombra el texto (la mesa ya no tapa la puerta al andén);
  **caseta de combustible** con el estanque y sus válvulas; **cuarto de drenaje** con canaleta, bomba y cañerías; **casa de cambios** con palancas de fierro y cama de campaña; **pasarela** con
  ventanales al patio; **vagón** con el asiento del conductor y el estuche en el piso; **galpón** con carga y la planilla sobre un cajón; **andén sur** con carro de equipaje.
- Los bolsos y mochilas con balas eran cajas azules: ahora tienen malla propia (`tools/level_gen/cloth_props.py`, con los sacos, el abrigo y la maleta del mapa del tren descarrilado). Se dibujan en vivo.
- `tests/placement_test.gd` abre las 20 salas antes de cada APK y falla si algo flota, no mide lo real, está al revés, se mete en otra cosa, tapa una puerta o no va en esa sala.
- Pendiente: el video de la muchacha en la casa de cambios muestra un sillón verde donde hay palancas; se corrige al rehacer esa cinemática.

## Jugador automático (2026-12-23, pedido de Chris: «no puedo estar jugándolo cada rato»)
- En cada versión la máquina juega sola los capítulos 1 y 2 completos, con los controles del teléfono y sin saberse el camino, de cuatro maneras: **completa** (lo recoge, lee y
  conversa todo), **apurada** (directo a la salida, sin hablar con nadie y sin pistola mientras se pueda), **mochila** (siempre llena, y cerrando la app en cada sala nueva) y **porfiada**
  (arranca y vuelve, muere una vez por capítulo y reintenta). Prueba: `tests/playthrough_test.gd`; piezas en `tests/bot/`.
- Falla, y no sale el APK, si se queda pegada, si pierde avance, balas, llaves o notas, si un infectado la espera pegado a la puerta, o si un texto o una pista de Leo no calza con lo que
  Isabella tiene, hizo o vio.
- **Al escribir un texto que afirme algo sobre lo que Isabella tiene, hizo o vio, agrega su regla en `tests/bot/text_rules.gd`.** Sin regla, la máquina no sabe que el texto miente.
- No mide si algo se ve bien, si asusta, ni la dificultad: pelea mal, y cuando le queda poca vida se la repone y lo cuenta.
- **Rendijas trampa** (`tests/traps_test.gd`): un hueco de 0,56 m, el ancho justo de Isabella, la deja entrar y no salir. Pasaba entre los asientos del vagón; quedaron cerrados con una colisión
  invisible. Todo hueco nuevo tiene que ser claramente más angosto o más ancho.
- El botón AYUDA lee la primera pista activa que tenga explicación, aunque Leo esté mirando otra cosa.

## La persecución de Skull, capítulo 2 (2026-12-23, diseño aprobado por Chris: «Estoy de acuerdo en todo» y «Sí, ármala así»)
En los capítulos 1 y 2 nadie dice su nombre ni explica quién es. No es Jorge. Reglas:
- **Primer encuentro (tren descarrilado), según el video de Chris (23-12).** Parte solo cuando ella vuelve de la caseta, camino al coche (o al tocar la puerta por segunda vez), con punto de
  reintento (60 de vida como mínimo). Skull **cae de arriba con todo el peso**, levanta polvo y piedras, se endereza, abre los brazos y grita de frente. Cae **a su espalda**, al este,
  y ella arranca hacia el vagón: nunca se cruzan. Los dos quedan donde los deja la cinemática (`ISABELLA_MARK` y `SKULL_MARK` en `tools/level_gen/derailed_train.py`). La cámara tiene el control 3,4 s. Si existe `assets/video/skull_tren.ogv` corre ese video en vez de la escena, sin tocar nada más
  (`levels/kit/interact/stalker_train.gd`).
- **Asedio del vagón** (`stalker_siege.gd`). Se la ve entrar, darse vuelta, cerrar la puerta y, con el botón, tomar el fierro apoyado al lado y calzarlo en los soportes: una sola hoja con bisagra y
  un solo fierro de principio a fin (`wagon_door_scene.gd`), una sola cámara, y él afuera por la ventanilla. Hay 6 s para trabarla; si no, la hoja cede y el gancho pega un golpe si ella está cerca; no
  entra. Trabada, la embiste mientras Rojas habla y se calla de golpe (al terminar la charla, al sacar la llave o a los 15 s). El fierro se saca desde adentro: nadie queda encerrado.
- **Patio (costado del convoy).** Con la llave ya en la mano, un ferroviario llega corriendo por la reja del este y se cae; Skull **sale caminando** de lo oscuro de la misma reja, se planta, abre los brazos y grita, y se lo lleva
  enganchado del pie. La cámara lo toma de frente y se le acerca; el control vuelve cuando grita.
- **Persigue por** convoy, galpón, pasarela, drenaje y paso bajo nivel. **No entra** a la caseta, el vagón, la vía norte ni la casa de cambios.
- **Entra por la misma puerta que ella**, entre 2,8 y 9 s después según lo lejos que estaba, y se oye antes. Si ella sigue pegada a la puerta, golpea cuatro segundos y la bota sin quitarle vida.
- **No corre, salvo en la embestida** (Chris: «debe ser más lento y pausado»). Camina a 1,45 m/s, y a 2,5 cuando ella no lo ve y está lejos; la velocidad sale de la pisada, así no patina. Gira a 70° por segundo. Da miedo
  porque no se cansa y entra detrás: ella trota a 3,8, así que lo que la mata es quedarse encerrada o parada.
- **Se da vuelta con pasos:** parado, cada bota queda clavada en el piso hasta que le toca y el peso se carga sobre la otra (`stalker_feet.gd`). Lo mide `tests/skull_feet_test.gd`, en el juego
  y en todas las escenas donde sale.
- **Se lo pierde** cruzando una segunda puerta antes de que él entre, o saliendo mientras está en el suelo. Vuelve entre 35 y 55 s después, por la última puerta que ella usó, nunca por la de adelante.
- **La embestida** (convoy y galpón): abre los brazos y grita 2 s antes, y se tira a 3,5 m/s, derecho; si se estrella queda aturdido 2,8 s. Es lo que avisa la libreta de Jorge.
- **Es un cuerpo que choca:** ocupa 0,62 m de radio y ella no lo atraviesa. Para que nunca quede encerrada, después de pegarle (y al caer de rodillas) **retrocede**
  de frente a ella hasta donde le deja libre el camino a una puerta (`stalker_way_out.gd`). `tests/pursuit_escape_test.gd` lo prueba partiendo arrinconada en las cinco salas.
- **No muere.** Un escopetazo a menos de cinco metros, o varios tiros seguidos de pistola, lo dejan de rodillas 5,5 s. Al pararse no vuelve a caer durante 4 s.
- **Pega** un tercio de la vida y la bota; en el suelo no le vuelve a pegar. Con 34 de vida o menos la agarra: la engancha del tobillo y se la lleva arrastrando, con una cámara baja propia. Cae hacia donde haya piso libre y Leo se aparta.
- **Nunca la tapa en pantalla:** donde las cámaras están bajas (patio y paso bajo nivel), si se pega al lente la vista pasa al lado de Isabella y se lo ve venir por detrás (`stalker_lens.gd`). El stick va siempre con la cámara que se ve, también al terminar una escena (`player.gd` `_use_seen_camera`).
- **Con él cabe un infectado más, no tres:** los otros no aparecen en esa visita (no cuentan como muertos). Mientras la persigue se apagan la silueta de la pasarela y los pasos del techo.
- **Se entiende por dónde arrancar** (30-12, Chris: «skull te persigue no supe que hacer»). La primera vez en cada sala, Leo corre adelante por el camino, la espera
  mirándola y grita por dónde es: al llegar o al volver el control, y mientras ella no avance (`levels/kit/way_out.gd`, `k.way_out(...)`). Las cámaras de la pasarela, del drenaje y del paso bajo nivel miran hacia la salida, que
  se ve desde que se entra. Después de «El tope» ella recupera el control al pie de la escalera y él se demora siempre 16 s (`Pursuit.give_time`). En la pasarela, la puerta del medio (VOLVER AL TREN) tiene
  el cerrojo pegado hasta conocer el drenaje, y nunca se abre con él detrás. Las puertas que devuelven dicen VOLVER. Lo mide `tests/way_out_test.gd`: una sala nueva con persecución se agrega ahí.
- **Letreros:** todo nombre de un lugar (SALA DE ESPERA, BODEGA, ANDÉN 1…) va en una placa con marco y pernos (`levels/kit/wall_sign.gd`, `k.wall_sign(...)`),
  nunca escrito en el muro. Cuelga de `Interactables` para dibujarse sobre la foto de la sala. Lo mide `tests/signs_test.gd`.
- **Peso por cuadro:** con la foto de la sala, la pantalla completa se dibuja una sola vez: sin lienzo de fondo, sin ajuste de color y sin resplandor (el brillo elegido va
  como exposición, `systems/prerendered_background.gd`). En el galpón, pasada la escena, queda una sola luz con sombra. MOCHILA → DIAG dice a cuántos cuadros por segundo
  anda cada sala en ese teléfono. Lo que se agrega a una sala después de sacarle la foto va en `Interactables` o hay que rehacer la foto.
- **Para otras escenas:** `Pursuit.hold("quien")` y `Pursuit.release("quien")` lo sacan mientras dure una conversación o una cinemática.
- La libreta de Fuentes y la nota de Jorge calzan con él: camina lento y no se cansa, y cuando abre los brazos y grita hay que hacerse a un lado.
- Números en `data/enemies/stalker.tres`; quién entra y cuándo, `systems/pursuit.gd`; cómo se mueve y pega, `actors/enemies/stalker/`; qué salas y con qué infectado, `k.stalker_room(...)`.
- Pruebas: `tests/pursuit_test.gd` (reglas) y `tests/pursuit_escape_test.gd` (arrancar sin disparar desde puntos al azar). El jugador automático también le arranca (`tests/bot/bot_evade.gd`).

## Escenas en vivo del capítulo 2 (2026-12-24, Chris: «Dale no más, tienes mi aprobación»)
| Escena | Sala | Cuándo parte |
|---|---|---|
| Contesta | `derailed_train` | Al entrar, si conoció a Hernán en la oficina. Después su señora se levanta |
| Café | `sala_locomotora` | Al acercarse a Salinas, que queda sentado y conversa (`live_person.gd`) |
| Skull en el tren | `derailed_train` | Volviendo de la caseta hacia el vagón (`stalker_train.gd`); al terminar hay que correr |
| Bórrese | `wagon_interior` | Al hablarle a Rojas; muere en la escena y se levanta |
| La lista y El tope | `galpon_carga` | A 3 m de Salinas o al subir la escalera; entre las dos se toma la hoja (o sigue sola a los 8 s) |
| No mires | `pasarela_convoy` | Al entrar, muerto Salinas |
| El vagón | `vagon_reventado` | Al TOMAR LA LISTA. Termina en negro (`negro` en la escena) y pasa al fin del capítulo |

- **Persecución:** durante una escena Skull no aparece (`Pursuit.hold`). En el galpón no entra mientras Salinas está vivo; con el vagón contra el tope se
  recalcula por dónde camina (`Pursuit.room_changed_shape`).
- **Galpón:** es la misma sala de la escena. Queda con el vagón cerrando el piso del este; las cámaras miran al este y se planifican así. Los infectados llegan con el choque.
- **Cuerpos de las escenas como infectados:** `infected_rise.gd` les apoya los pies y la cadera en el piso.
- **Salida de capítulo con escena** (`chapter_exit.gd`, `scene`): sin `question` no pregunta. Después del capítulo 2 van los créditos.
- **Fin del capítulo 2 y créditos (2026-12-29, Chris: «Quiero ver cómo quedará»).** `ui/chapter_end/chapter_finale.gd`: tras el negro de El vagón, 1,2 s de
  silencio; con el primer golpe de «A Lurking Evil» (la música del tráiler) sale FIN DEL CAPÍTULO 2, al compás siguiente CONTINUARÁ…, después tiempo, notas y
  botones, y al tercer compás los créditos. `credits_roll.tscn`: suben solos 53 s a la derecha mientras al fondo pasan las salas vacías de vuelta hasta el andén,
  y cierran con PAINE QUEST y «Gracias por jugar»; de ahí al título. SALTAR o «atrás» los corta. El texto es `credits_text.gd` (corto, con las atribuciones
  obligatorias); la lista completa sigue siendo CREDITS.md, en CRÉDITOS del título. No se cuenta nada más de la historia. El fin del capítulo 1 no cambia.
- La mano de vieja de «El tope», quién estuvo en el vagón y qué es Skull **no se explican**.

## Presión de Skull, avisos de Leo y zombies armados (2026-12-30, Chris: «Sí, los tres»)
Pidió «una cuota de presión con Skull» y que Leo «grite corre, ya nos alcanza», «pero que le dé tiempo también al jugador… no queremos que tire el teléfono lejos y le dé una crisis de pánico». Regla de todo este bloque: **cada cosa que aprieta trae su descanso**.
- **Skull apura si ella se queda parada** (`actors/enemies/stalker/stalker_pressure.gd`, números en `stalker.tres`): a los 3 s quieta alarga el paso, sin correr, de 1,45 a 2,1 m/s (ella trota a 3,8) con un resoplido; a lo más 4,5 s, y no se repite antes de 10 s. Afloja apenas ella se mueve y a 2,3 m ya va al paso de siempre, para que el aviso del gancho se alcance a ver. No apura si está en Peligro, apuntando, recargando o recién golpeada.
- **Latidos**: con él a menos de 7 m de camino suena el corazón de Isabella, más rápido mientras más cerca; 9 s a lo más y 9 s de silencio.
- **Leo avisa** (`systems/pursuit_leo.gd`): maullido de una gata de verdad, vibración corta (130 ms) y, escrito, «¡Corre, ya nos alcanza!». Solo si él está a menos de 5,5 m y ganando camino; las palabras, una vez por sala; entre avisos, 15 a 22 s. Espera 5 s desde que él entra para no hablar encima de la guía del camino.
- **Vibración apagable**: Opciones, «VIBRACIÓN: SÍ/NO». Todo pasa por `Sfx.vibrate`.
- **Hacha y tijera de podar** (`actors/enemies/infected_tool.gd`, datos en `data/enemies/tools/`): en pocos infectados (parámetro `tool` de `k.infected` o tercer dato en `hordes.py`). El hacha, en la estación: 45 de daño y la bota al piso (`tool_blow.gd`: sangre, la imagen se detiene un instante y el teléfono vibra; el filo termina enterrado en el piso, y ahí es el momento de dispararle). Pedido de Chris el 31-12-2026: «debe causar aún más daño, debe ser más exagerado»; antes eran 30 y no la botaba. La tijera, en las vías: estocada corta, más rápida, 16 de daño. Los golpes son capturas de personas (CMU 02_07, un corte de arriba abajo a dos manos, y 86_06, una embestida con paso): el mango va de un puño al otro como lo llevaba la persona y el cuerpo avanza lo que ella avanzó. El hachazo junta los brazos de 02_07 con el paso largo de 86_06 y encima exagera como un animador: se arquea más hacia atrás, se queda un respiro arriba (el aviso para correrse) y baja en un tercio de segundo con todo el peso. El primer hachazo (79_01) traía las rodillas dobladas al revés en la captura misma (Chris: «cómo dobla las rodillas hacia atrás»); `tests/infected_legs_test.gd` mide todas las rodillas de todos los movimientos para que no vuelva a pasar. Una vez que el golpe viene bajando ya no corrige: correrse a un lado lo hace fallar. Lo que lo bota se la quita y sigue a mordidas.
- El infectado pegado a ella que espera para volver a golpear se queda parado (antes daba pasos en el mismo lugar).
- Prueba: `tests/tension_test.gd`.
