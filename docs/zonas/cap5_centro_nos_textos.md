# P19 — Capítulo 5 «Centro de Nos»: textos

> ## REVISIÓN DE CLAUDE (2026-11-29) — fase 2 APROBADA CON 3 CORRECCIONES (ya aplicadas en este archivo)
> Verificada en GitHub (rama `chatgpt/P19-cap5-fase2`, commit `b33d5b5`). Canon limpio (nadie dice «Skull», origen sin explicar, vagón solo con la muestra), IDs de la fase 1 respetados, N1/N2/N3 bien definidos, 25 enemigos con variedad.
> 1. **Lista de los guardados:** solo decía «R-15»; Rosa tenía que figurar con nombre. Ahora: «R-15 | Rosa, boletería de Paine | guardada | Activación al cese del anterior.»
> 2. **Paz y Rosa:** Paz decía «Esa voz… Rosa. La escuché en la Maestranza» (Paz nunca conoció a Rosa y en la Maestranza no se la nombra). Ahora reconoce **la melodía** («la oí en la Maestranza, desde la reja») y no dice el nombre.
> 3. **Los 20 ítems** de la tabla incluyen `nos_ficha_fecha_1/2`, que son **documentos** (notas), no ítems de mochila: se implementan como notas.
> Notas de implementación: la variante B del epílogo se comprueba con los documentos de las tres cintas de Paz leídos (`GameState.documents`); la ventaja de Paz exige `unlocked:maestranza_tomas_ayudado`;
> la opción «cortar el gas» exige haber leído `nos_lista_guardados`; los textos del jefe los pone en escena Claude (el epílogo se omitió).


**Alcance:** textos y datos narrativos para integrar por Claude. No modifica salas, puzzles, puertas, banderas ni mecánicas de la fase 1.  
**Canon base:** `docs/GUION_FINAL.md` §§1, 5 y 6; `docs/GUION.md`; `docs/zonas/cap5_centro_nos.md`.  
**Tono:** español de Chile, sobrio, frases breves. Nadie explica el origen de la infección.

## 1. Documentos

Los documentos son legibles; las fichas fechadas son notas y no ítems de mochila. Los horarios son registros internos del Centro. La historia de Elías se mantiene dentro de la cronología: subió al tren D-16008 del viernes a las 6:30, coche 3, asiento 15.

### `nos_asiento15_registro` — Registro del asiento 15

- **Autor:** Dr. Elías Nos-Vidal, técnico del Centro de Nos.
- **Fecha/hora:** viernes, 06:12.
- **Sala/ubicación:** `nos_archivo`, cajón de custodia (tras código 1708).
- **Uso:** documento narrativo; identifica al pasajero del asiento 15 y explica por qué abandonó el Centro.

**Página 1**

> **REGISTRO DE INCIDENTE — PERSONAL**
>
> Técnico responsable: Dr. Elías Nos-Vidal.  
> Incidente en laboratorio: mordedura en la mano derecha durante manipulación de una muestra.  
> La lesión fue lavada y cubierta. Rechacé el traslado a observación.  
> La muestra quedó sellada. No abrir fuera de una cabina autorizada.  
> El Centro estudiaba algo que ya estaba ahí. Eso es todo lo que puedo dejar escrito.

**Página 2 — carta**

> Hija:
>
> No sé si voy a alcanzar a llegar. Tomé el tren de las seis y media.  
> Voy en el coche tres, asiento quince. Llevo la muestra sellada conmigo.  
> No quiero que me recuerdes por lo que pasó en el laboratorio.  
> Quería verte una vez más, aunque fuera desde la puerta.  
> Perdóname por no haberte contado antes que tenía miedo.  
> Papá.

### `nos_lista_guardados` — Lista de los guardados

- **Autor:** Unidad de observación clínica, Centro de Nos.
- **Fecha/hora:** sábado, 18:42.
- **Sala/ubicación:** `nos_mortuorio`, cajón de registro clínico.
- **Uso:** indicio narrativo; no es llave ni revela la identidad del jefe.

> **REGISTRO DE OBSERVACIÓN — ESTADO: GUARDADO**
>
> Identificador | Nombre / procedencia | Estado | Observación  
> R-04 | — | guardado | Sin respuesta a estímulos verbales.  
> R-07 | — | guardado | Permanece estable mientras continúa el ciclo anterior.  
> R-11 | — | guardado | No trasladar sin autorización de supervisión.  
> R-15 | Rosa, boletería de Paine | guardada | Activación al cese del anterior.  
>
> **Nota:** no interpretar «guardado» como alta clínica. Mantener las unidades separadas.

### `nos_orden_traslado_vagon` — Orden de traslado

- **Autor:** Coordinación de Contención.
- **Fecha/hora:** viernes, 05:58.
- **Sala/ubicación:** `nos_anden_vagon`, carpeta del puesto de inspección.
- **Uso:** contextualiza el vagón sellado; no agrega pasajeros ni objetos al interior.

> **ORDEN DE TRASLADO — COCHE DE SERVICIO**
>
> El contenedor de muestra viaja bajo sello independiente.  
> No abrir el vagón en andén ni durante el trayecto.  
> El receptor autorizado debe abandonar el coche antes de la inspección final.  
> Si el precinto aparece roto, registrar el contenedor y avisar a Control.  
> No intentar recuperar material derramado sin protección.

### `nos_notas_turno` — Notas de turno

- **Autor:** personal de guardia (tres anotaciones sin firma).
- **Fecha/hora:** sábado, 17:55–19:10.
- **Sala/ubicación:** `nos_laboratorio_humedo`, pizarra de turno.
- **Uso:** ambientación y contexto; no explica el origen.

> **17:55 —** La cámara volvió a marcar presión aunque nadie abrió la compuerta.  
> **18:26 —** La instrucción sigue siendo la misma: estudiar algo que ya estaba aquí. No buscar una explicación fuera del recinto.  
> **19:10 —** Se solicita otro recipiente sellado. No usar los tubos del turno anterior.

### `nos_cinta_final_paz` — Cinta final de Paz (opcional)

- **Autor:** Paz.
- **Fecha/hora:** sábado, 19:32.
- **Sala/ubicación:** `nos_atrio`, grabadora del mostrador.
- **Uso:** documento opcional de voz; no cambia puertas ni combate.

> «Isabella, si llegaste hasta aquí, ya viste lo que yo no quise mirar.  
> Sabía que existía el tren. Sabía que había un vagón cerrado. No sabía qué llevaba.  
> Te dije que subieras con Leo porque creí el aviso. Pensé que era una salida.  
> No te voy a pedir que me perdones ahora. Primero salgamos de aquí. Después vemos qué hacemos con la verdad.»

### `nos_plano_centro` — Plano del Centro de Nos

- **Autor:** Mantención e infraestructura.
- **Fecha/hora:** revisión del sábado, 16:00.
- **Sala/ubicación:** `nos_atrio`, archivador del mostrador.
- **Uso:** entrega `map_nos); identifica Atrio, tres alas y Preaislamiento.

> **CENTRO DE NOS — PLANO DE EVACUACIÓN**
>
> A — Investigación: Laboratorio húmedo / Archivo clínico / Sala de muestras.  
> B — Atención: Enfermería / Quirófano / Mortuorio / Cámara frigorífica.  
> C — Contención: Celdas / Control / Transferencia / Andén.  
> Servicios: Pasillo técnico.  
> Acceso restringido: Preaislamiento.  
> Las rutas de servicio pueden permanecer cerradas por presión diferencial.

### `nos_ficha_fecha_1` — Ficha de ingreso 17/08

- **Autor:** Admisión clínica.
- **Fecha/hora:** 17/08, 08:14.
- **Sala/ubicación:** `nos_laboratorio_humedo`, bandeja de ingresos.
- **Uso:** pista documental del código 1708.

> **FICHA DE INGRESO**  
> Fecha de ingreso: **17/08**.  
> Recepción: unidad de observación.  
> Derivación: laboratorio húmedo.  
> Registrar día y mes para localizar el expediente.

### `nos_ficha_fecha_2` — Ficha de traslado 04/11

- **Autor:** Archivo clínico.
- **Fecha/hora:** 04/11, 11:06.
- **Sala/ubicación:** `nos_archivo`, clasificador de traslados.
- **Uso:** confirma que las fichas usan fechas; no cambia el código 1708.

> **FICHA DE TRASLADO**  
> Fecha de traslado: **04/11**.  
> Destino: observación interna.  
> El número de traslado no reemplaza la fecha de ingreso.  
> Para el cajón de custodia se solicita día y mes de ingreso.

### `nos_protocolo_bioseguridad` — Protocolo de bioseguridad

- **Autor:** Jefatura de Laboratorio.
- **Fecha/hora:** sábado, 16:48.
- **Sala/ubicación:** `nos_laboratorio_humedo`, junto al lavadero.
- **Uso:** pista física del puzzle `nos_a4_tablero_custodia`.

> **CUSTODIA DE MUESTRAS**  
> Verificar sello de custodia antes de manipular.  
> Depositar únicamente en recipiente estéril.  
> **SELLO + RECIPIENTE.**  
> Si falta uno de los dos, no iniciar el cierre.

### `nos_nota_mantenimiento_quirofano` — Nota de mantenimiento del quirófano

- **Autor:** Mantención clínica.
- **Fecha/hora:** sábado, 17:20.
- **Sala/ubicación:** `nos_quirofano`, tablero de servicio.
- **Uso:** pista física del puzzle `nos_b4_tablero_cierre_clinico`.

> **TABLERO DE CIERRE — DISTRIBUCIÓN**
>
> Ranura izquierda: TARJETA DE CIERRE.  
> Ranura derecha: FUSIBLE TÉRMICO 10 A.  
> Fijar el contacto al final con la pinza de cierre.  
> No forzar el soporte con las dos ranuras vacías.

### `nos_diagrama_transferencia` — Diagrama de transferencia

- **Autor:** Ingeniería de Contención.
- **Fecha/hora:** sábado, 17:46.
- **Sala/ubicación:** `nos_transferencia`, panel de servicio.
- **Uso:** pista física del puzzle `nos_c4_secuencia_enclavamiento`.

> **SECUENCIA DE ENCLAVAMIENTO**
>
> 1. AISLAR.  
> 2. LIBERAR.  
> 3. CONFIRMAR.  
>
> No invertir el orden. Si la secuencia falla, volver al primer paso.

## 2. Textos de interacción de los 13 puzzles

Los IDs y las soluciones son los de la fase 1. Los textos siguientes son literales para placas, etiquetas, estados y mensajes. No se agregan objetos ni pasos.

| Puzzle | Texto físico / interacción |
|---|---|
| `nos_a1_tablero_llaves` | Placa: «TABLERO DE LLAVES — ARCHIVO CLÍNICO». Libro de entrega: «La llave del archivo se devuelve en este tablero». Éxito: «El casillero cede. Dentro hay una llave». Error: «Ese casillero contiene instrumental común». |
| `nos_a2_codigo_fechas` | Teclado: «DÍA Y MES DE INGRESO». Ficha 1: «INGRESO: 17/08». Ficha 2: «TRASLADO: 04/11». Error existente: «La cerradura emite un tono grave». Éxito: «El pestillo se retrae. El cajón de custodia está abierto». |
| `nos_a3_armario_preparacion` | Etiqueta: «TUBOS ESTÉRILES». Diagrama: «La muestra debe permanecer en un tubo sellado». Error: «El material no corresponde». Éxito: «El armario contiene un tubo estéril vacío». |
| `nos_a4_tablero_custodia` | Placa: «SELLO + RECIPIENTE». Protocolo: «Verificar sello. Usar recipiente estéril». Falta sello: «Falta el sello de custodia». Falta tubo: «Falta el recipiente estéril». Éxito: «La muestra queda bajo custodia. El cajón de seguridad se libera». |
| `nos_b1_casillero_frio` | Pictograma y rótulo: «CÁMARA FRIGORÍFICA — CASILLERO 03». Plano: «Circuito de frío / 03». Error: «Aquí solo hay material de uso diario». Éxito: «La llave de la cámara frigorífica está dentro». |
| `nos_b2_instrumental` | Bandeja: «PINZA DE CIERRE». Protocolo: «El contacto se fija con pinza quirúrgica». Error: «Esta bandeja no corresponde al cierre». Éxito: «Encuentras una pinza de cierre y una tarjeta clínica». |
| `nos_b3_camara_fusible` | Armario: «CONTROL TÉRMICO — 10 A». Diagrama: «Respaldo de frío: fusible térmico 10 A». Sin llave: «El armario está cerrado». Éxito: «El fusible térmico está intacto». |
| `nos_b4_tablero_cierre_clinico` | Placa: «TARJETA + FUSIBLE». Nota: «Tarjeta a la izquierda. Fusible a la derecha. Fijar con pinza». Falta tarjeta: «Falta la tarjeta de cierre». Falta fusible: «Falta el fusible térmico». Éxito: «El circuito clínico queda cerrado. Se libera la llave de paso». |
| `nos_c1_llave_celda` | Consola: «CASILLERO DE CONTROL». Plano: «CONTROL — CONSOLA DE SERVICIO». Error: «Este compartimento no contiene la llave de control». Éxito: «La llave de la celda de control está dentro». |
| `nos_c2_modulo_control` | Armario: «MÓDULO DE ENCLAVAMIENTO». Esquema: «Retirar módulo solo para mantenimiento autorizado». Sin llave: «El armario requiere la llave del control». Éxito: «Encuentras el módulo y una cinta de calibración». |
| `nos_c3_acoplador_transferencia` | Repuesto: «ACOPLADOR». Diagrama: «Conectar el acoplador al extremo libre del cable de calibración». Combinación incorrecta: «Las piezas no corresponden». Éxito de combinación: «La cinta queda calibrada y encaja en el panel». |
| `nos_c4_secuencia_enclavamiento` | Diagrama: «AISLAR → LIBERAR → CONFIRMAR». Pilotos: «AISLAR», «LIBERAR», «CONFIRMAR». Orden erróneo: «La secuencia se reinicia». Falta módulo: «Falta el módulo de enclavamiento». Falta cinta: «Falta la cinta calibrada». Éxito: «El enclavamiento se libera. La llave de paso queda disponible». |
| `nos_h1_panel_tres_llaves` | Rótulos: «INVESTIGACIÓN», «ATENCIÓN», «CONTENCIÓN». Directorio: «Tres circuitos autorizan el acceso a Preaislamiento». Falta Investigación: «Falta la llave de Investigación». Falta Atención: «Falta la llave de Atención». Falta Contención: «Falta la llave de Contención». Éxito: «Los tres circuitos están autorizados. Preaislamiento queda habilitado». |

## 3. Pistas de Leo

N1 es conducta no verbal; N2 tiene máximo 12 palabras; N3 es solución explícita y aparece únicamente al pulsar AYUDA. Leo no habla en estas pistas, no señala flechas y nunca nombra al jefe.

| Sala | N1 | N2 | N3 |
|---|---|---|---|
| `nos_atrio` | Se sienta junto al archivador del mostrador y mira el plano. | «Este lugar tiene más de una salida.» | «Registra el archivador para obtener el plano. Reúne las tres llaves en el panel». |
| `nos_laboratorio_humedo` | Olfatea la bandeja y luego el armario de tubos. | «Lo que se guarda necesita un recipiente.» | «Registra la bandeja para leer la ficha 17/08 y abre el armario de tubos estériles». |
| `nos_archivo` | Se encarama al carro de fichas y mira el cajón inferior. | «Una fecha no es lo mismo que la otra.» | «Ingresa 1708: día y mes de la ficha de ingreso 17/08». |
| `nos_sala_muestras` | Se sienta frente al tablero y toca con una pata el borde. | «Primero hay que dejarlo bien cerrado.» | «Instala el sello de custodia y el tubo estéril en el tablero». |
| `nos_enfermeria` | Olfatea los casilleros y se detiene ante el pictograma de frío. | «Busca donde guardaban lo que debía mantenerse frío.» | «Registra el casillero 03 para obtener la llave de la cámara frigorífica». |
| `nos_quirofano` | Rodea la mesa y se sienta junto a la bandeja rotulada. | «No todas las herramientas sirven para lo mismo.» | «Registra la bandeja PINZA DE CIERRE para obtener la pinza y la tarjeta». |
| `nos_mortuorio` | Se queda inmóvil ante el cajón de registros y maúlla bajo. | «Hay nombres que siguen esperando.» | «Después de activar el tablero clínico, registra el cajón del Mortuorio y lee la lista». |
| `nos_camara_fria` | Se acurruca lejos del evaporador y mira el armario de 10 A. | «El frío también necesita energía.» | «Abre el armario con la llave de frío y toma el fusible térmico de 10 A». |
| `nos_celdas` | Se asoma a la consola y olfatea el casillero CONTROL. | «La llave está donde se vigila el paso.» | «Registra la consola/casillero CONTROL para obtener la llave de celda». |
| `nos_control_contencion` | Mira el panel, después la ranura vacía del módulo. | «Sin las piezas, no va a responder.» | «Abre el armario con la llave de celda; instala módulo y cinta calibrada; acciona las palancas en orden». |
| `nos_transferencia` | Camina junto al cable y se detiene ante el repuesto. | «A este cable le falta una pieza.» | «Registra el armario de repuestos y combina el acoplador con la cinta de calibración». |
| `nos_anden_vagon` | Se acerca al precinto, lo olfatea y retrocede. | «Lo que buscaban ya no está aquí.» | «Tras liberar el enclavamiento, abre el precinto y registra el único contenedor roto». |
| `nos_pasillo_tecnico` | Se sienta junto a la puerta cortafuego y mira hacia el Atrio. | «Por aquí se vuelve sin cruzar todo otra vez.» | «Abre el pestillo desde Control y usa el pasillo técnico para volver al Atrio». |
| `nos_preaislamiento` | Se pega a Isabella y mira alternadamente las dos compuertas. | «No abras hasta saber qué hay al otro lado.» | «Acércate al panel y completa la apertura narrativa de la doble compuerta». |
| `nos_sala_aislamiento` | Se mantiene junto a Isabella; eriza el lomo cuando oye el tarareo. | «Todavía queda algo de ella ahí.» | «Mantén distancia durante la primera fase. Si leíste la lista, elige no abrir y corta el gas». |

## 4. Paz en el Atrio y por radio

Paz permanece en `nos_atrio`; no sigue a Isabella ni combate. Estas líneas se activan al hablar con ella.

### Diálogo del Atrio

- **Al llegar:** «No pensé que ibas a encontrar este lugar. Yo tampoco sabía lo que había detrás de esas puertas.»
- **Con 1 llave instalada:** «Una parte está autorizada. Las otras dos siguen cerradas. No te apures; revisa bien cada ala.»
- **Con 2 llaves instaladas:** «Ya casi está. Ojalá pudiera decirte que al otro lado termina todo.»
- **Con 3 llaves instaladas:** «Las tres. La puerta de Preaislamiento está habilitada. Isabella… ten cuidado.»

### Pistas vagas por ala

- **Investigación:** «En el laboratorio guardaban cada muestra como si el recipiente fuera tan importante como lo que llevaba dentro.»
- **Atención:** «En el área clínica vi registros que no parecían altas ni defunciones. No supe qué significaban.»
- **Contención:** «El tren llegó sellado. Yo nunca vi quién iba dentro, ni quién salió.»

### Transmisiones de radio

1. **Laboratorio húmedo:** «Isabella, no abras nada que tenga un sello intacto. En este lugar los sellos significaban algo.»
2. **Archivo:** «Encontré referencias al asiento quince en los registros antiguos. No sé quién llegó a salir del tren.»
3. **Sala de muestras:** «Si el registro habla de una muestra, no la confundas con la del vagón. Son dos cosas distintas.»
4. **Quirófano:** «La tarjeta y el fusible tienen posiciones marcadas. No fuerces el tablero.»
5. **Mortuorio:** «Vi la lista. No me gusta esa palabra: guardados. No parece una forma de decir que están muertos.»
6. **Control de contención:** «La secuencia está escrita en el panel de servicio. Hazla en ese orden. Yo no puedo llegar hasta allá.»

## 5. Preaislamiento y jefe final

### Entrada a la Sala de aislamiento

1. La primera compuerta se cierra detrás de Isabella.
2. Una luz ámbar recorre el marco. La presión cae.
3. **Paz (radio):** «La segunda compuerta está liberada. Cuando cruces, no voy a poder abrirla desde aquí».
4. Leo se pega a la pierna de Isabella.
5. La compuerta interior se abre unos centímetros.
6. Al otro lado, una mujer tararea una melodía casi inaudible.
7. **Paz (radio):** «Isabella… escuché eso. No estás sola».
8. Isabella cruza. La compuerta se cierra.

### Fase 1 — Rosa «humana»

Rosa camina despacio entre las celdas. No ataca. Isabella no quiere dispararle.

- **Rosa:** «¿Isabella?»
- **Rosa:** «Pensé que no iba a venir nadie.»
- **Rosa:** «Hace frío aquí.»
- **Rosa:** «¿Me puedes abrir?»
- **Rosa:** «No recuerdo cuánto tiempo llevo esperando.»
- **Rosa:** «No te acerques a la puerta grande.»
- **Rosa:** «Por favor… abre.»
- **Rosa:** «Yo todavía sé quién soy.»

### Opción condicional — si leyó `nos_lista_guardados`

**Texto de decisión**

> La lista vuelve a tu memoria.  
> Rosa figura como «guardada». La anotación dice: «activación al cese del anterior».  
> Si abres, puede que no estés liberándola.

Opciones:
- **NO ABRIR — CORTAR EL GAS**
- **ABRIR LA CELDA**

Si elige **NO ABRIR — CORTAR EL GAS**:

> Isabella retrocede y acciona el corte de gas.  
> La ventilación se detiene. Rosa deja de tararear.  
> «No… no hagas eso», alcanza a decir.  
> El gas cae, pero la compuerta interior empieza a ceder.  
> No has evitado el enfrentamiento. Solo has debilitado lo que viene.

La opción reduce la vida inicial del jefe; no cancela la transformación ni el combate. Si no leyó la lista, no se muestra esta decisión.

### Fase 2 — Transformación

- **Rosa:** «Yo… conozco tu cara.»
- El tarareo se quiebra. La luz de emergencia enciende los cristales desde dentro.
- **Rosa:** «No quería que me dejaran aquí.»
- Su cuerpo se arquea; algo golpea la compuerta desde el otro lado de su piel.
- **Rosa, todavía lúcida:** «Isabella… corre.»

### Fase 3 — La criatura

Tres líneas breves de Rosa que aparecen de manera intermitente; no son un diálogo continuo:

- **Rosa:** «La puerta…»
- **Rosa:** «No me dejes…»
- **Rosa:** «Tengo frío…»

### Ventaja opcional — si existe `unlocked:maestranza_tomas_ayudado`

Paz reconoce la voz de Rosa y logra activar la descarga de sedación del sistema clínico. No combate ni entra a la arena.

- **Paz (radio):** «Esa melodía… la oí en la Maestranza, desde la reja».
- **Paz:** «Con esa melodía se calmaba hasta el más inquieto. Voy a usar la sedación».
- **Paz:** «Voy a intentarlo. ¡Aléjate del cristal!»
- El sistema libera una descarga breve.
- **Paz:** «¡Ahora, Isabella! No va a durar».
- La criatura queda inmóvil un instante; después vuelve a moverse.

### Leo cuando gana respiro

Variantes cortas; Leo no habla:

1. Leo maúlla una vez, seco y firme.
2. Leo lanza dos maullidos breves, casi pegados.
3. Leo suelta un maullido ronco y se queda junto a Isabella.

## 6. Pantalla de fin del capítulo 5

> **FIN DEL CAPÍTULO 5 — CENTRO DE NOS**  
> Terminó. O eso dijeron.

## 7. Epílogo — «Para Leo» — OMITIDO

> **OMITIDO por decisión de Chris (2026-11-30): el epílogo «Para Leo» ya no va en el juego.** El texto queda solo como registro histórico; no se implementa.


Escena al amanecer, sin combate. La salida del Centro da a una vía tranquila. La luz del día cae sobre los rieles húmedos. Isabella lleva el collar de Leo y una caja pequeña; no hay una gata en sus brazos. Paz camina a su lado y no intenta llenar el silencio. Leo aparece unos pasos más adelante. Camina hacia la luz, se detiene, gira, maúlla una vez y se aleja. Isabella no la sigue.

### Diálogo

- **Paz:** «¿Quieres que nos quedemos un momento?»
- **Isabella:** «Sí.»
- **Paz:** «No tienes que decir nada.»
- **Isabella:** «Lo sé.»
- Paz le toma la mano.
- Isabella mira la vía. No vuelve a llamar a Leo.

### Variante A — ayudó a Tomás en el capítulo 4

**Condición:** `unlocked:maestranza_tomas_ayudado`.

- **Paz:** «Hay alguien a quien le vamos a escribir.»

### Variante B — recogió las tres cintas de Paz del capítulo 4

**Condición:** las tres cintas opcionales de Paz están registradas.

- **Voz de Paz (grabación, de fondo):** «Isabella, si me escuchas…»

Las variantes no alteran la escena de Leo ni agregan combate. Si ambas condiciones están activas, se reproducen ambas de forma breve, sin superponer voces.

### Dedicatoria final

> **Para Leo**

## 8. Enemigos por sala y recursos

Máximo 28 enemigos en el capítulo. Ninguno aparece a menos de 3 m de una puerta de entrada. Atrio y Pasillo técnico tienen como máximo cuatro. El vagón no contiene enemigos. Los recursos se limitan a los ya definidos en la fase 1; no se agregan pickups ni munición al vagón.

| Sala | Enemigos (tipo y estado) | Recursos que aparecen |
|---|---|---|
| `nos_atrio` | 1 `infected_pale` (tumbado), 1 `infected` (comiendo) | Mapa `map_nos` en archivador; sin munición suelta |
| `nos_laboratorio_humedo` | 1 `infected_worker` (de pie), 1 `infected_pale` (tumbado) | Ficha 17/08; tubo estéril en armario; retroceso tras llave: `ammo_9mm` y `handroll` |
| `nos_archivo` | 1 `infected` (comiendo) | Ficha 04/11; registro asiento 15 y sello de custodia; sin recursos de combate |
| `nos_sala_muestras` | 1 `infected_pale` (tumbado), 1 `infected_worker` (de pie) | Muestra del Dr. Elías; llave de Investigación; contenedor opcional `sushi` |
| `nos_enfermeria` | 1 `infected` (de pie), 1 `infected_fast` (de pie) | Llave de cámara frigorífica; retroceso tras activar tablero: `ammo_shells` |
| `nos_quirofano` | 1 `infected_soldier` (cadáver) | Pinza quirúrgica y tarjeta de cierre en bandeja |
| `nos_mortuorio` | 1 `infected_pale` (tumbado), 1 `infected` (comiendo) | Lista de los guardados en cajón; atajo de retorno |
| `nos_camara_fria` | 1 `infected_burnt` (de pie), 1 `infected_heavy` (tumbado) | Fusible térmico; `grenade_launcher` opcional en armario separado |
| `nos_celdas` | 1 `infected_soldier` (de pie), 1 `infected_pale` (tumbado) | Llave de celda; retroceso tras abrir vagón: `ammo_rifle` |
| `nos_control_contencion` | 1 `infected_worker` (de pie), 1 `infected_fast` (de pie) | Módulo de enclavamiento y cinta de calibración; llave de Contención |
| `nos_transferencia` | 1 `infected` (de pie), 1 `infected_burnt` (cadáver) | Acoplador; diagrama de transferencia |
| `nos_anden_vagon` | 1 `infected_pale` (tumbado), 1 `infected` (comiendo) | Únicamente `nos_muestra_vagon` en el contenedor roto del vagón; sin munición |
| `nos_pasillo_tecnico` | 1 `infected_fast` (de pie), 1 `infected_pale` (tumbado) | Sin recursos nuevos; conexión de retorno |
| `nos_preaislamiento` | 1 `infected_worker` (cadáver) | Sin recursos; transición a arena |
| `nos_sala_aislamiento` | Rosa transformada (jefe; no cuenta dentro del límite de infectados comunes) | Sin pickups durante el combate; las tres palancas de compuerta son parte de la arena |

**Balance:** 25 enemigos comunes/variantes distribuidos en salas previas, más el jefe final. No colocar enemigos en el umbral de entrada; los cadáveres son inertes. Ningún enemigo dentro del vagón.

## 9. Descripción de todos los ítems nuevos

Se incluyen todos los ítems `nos_*` de la fase 1 y `map_nos`. Los documentos `nos_ficha_fecha_1/2` son notas legibles, no pickups de inventario.

| ID | Nombre | Descripción de 1 frase |
|---|---|---|
| `map_nos` | Plano del Centro de Nos | Plano doblado de las tres alas y las rutas de servicio, con el Preaislamiento marcado como acceso restringido. |
| `nos_llave_archivo` | Llave del archivo clínico | Llave metálica pequeña con una etiqueta azul gastada que dice «Archivo». |
| `nos_ficha_fecha_1` | Ficha de ingreso 17/08 | Ficha clínica con fecha de ingreso 17/08, conservada en una funda transparente. |
| `nos_ficha_fecha_2` | Ficha de traslado 04/11 | Ficha de traslado fechada 04/11, con una anotación que distingue ingreso de traslado. |
| `nos_sello_custodia` | Sello de custodia | Sello numerado de seguridad, usado para cerrar el registro de una muestra. |
| `nos_tubo_esteril` | Tubo estéril vacío | Recipiente transparente con tapa roscada y una banda de esterilidad intacta. |
| `nos_muestra_elias` | Muestra del Dr. Elías | Pequeño contenedor sellado que conserva la muestra que Elías intentó llevar consigo. |
| `nos_llave_paso_investigacion` | Llave de paso de Investigación | Llave industrial marcada con la letra A y el nombre del ala. |
| `nos_llave_frio` | Llave de cámara frigorífica | Llave de servicio con un pictograma de copo de nieve grabado en la cabeza. |
| `nos_pinza_quirurgica` | Pinza de cierre quirúrgico | Pinza metálica de puntas planas, diseñada para fijar el contacto del tablero clínico. |
| `nos_fusible_frio` | Fusible térmico de 10 A | Fusible cerámico de diez amperios, guardado en una caja aislante. |
| `nos_tarjeta_cierre` | Tarjeta de cierre clínico | Tarjeta rígida de circuito con dos contactos y la inscripción «Cierre». |
| `nos_llave_paso_atencion` | Llave de paso de Atención | Llave industrial marcada con la letra B y el nombre del ala. |
| `nos_llave_celda` | Llave de celda de control | Llave de seguridad con una etiqueta de metal que dice «Control». |
| `nos_cinta_codigo` | Cinta de calibración | Cinta de datos protegida en un cartucho plástico, con el extremo de conexión gastado. |
| `nos_acoplador` | Acoplador de transferencia | Pieza de conexión metálica que permite unir la cinta al cable de calibración. |
| `nos_cinta_calibrada` | Cinta de calibración acoplada | Cinta reparada con el acoplador, lista para insertarse en el panel de enclavamiento. |
| `nos_modulo_enclavamiento` | Módulo de enclavamiento | Módulo electrónico extraíble que coordina el cierre de los circuitos de contención. |
| `nos_muestra_vagon` | Muestra en contenedor roto | Contenedor quebrado con restos de una única muestra y el precinto desprendido. |
| `nos_llave_paso_contencion` | Llave de paso de Contención | Llave industrial marcada con la letra C y el nombre del ala. |

No se agregan IDs de inventario para la lista, la carta, las notas de turno, la orden, la cinta final, el plano ni las placas: son documentos o textos de entorno. Los recursos genéricos (`ammo_9mm`, `ammo_shells`, `ammo_rifle`, `ammo_grenades`, `ammo_rockets`, `handroll`, `sushi`) y `grenade_launcher` conservan sus IDs existentes.

## 10. Variante cooperativa

Solo para cooperativo: Isabella e Ignacia recorren caminos distintos dentro de cada ala y se comunican por radio; no se convierten en dos acompañantes dentro de una misma cámara. Paz sigue en el Atrio o por radio, nunca combate.

- **Ala A — Investigación:** Isabella revisa el Archivo y el código mientras Ignacia inspecciona el Laboratorio; «Ignacia: Tengo la ficha de ingreso. Dice 17/08». / «Isabella: Entonces el cajón pide esa fecha, no la del traslado».
- **Ala B — Atención:** Isabella entra al Quirófano mientras Ignacia revisa Enfermería y el circuito de frío; «Ignacia: La tarjeta va a la izquierda. Lo tengo anotado». / «Isabella: Encontré la pinza. Nos falta el fusible».
- **Ala C — Contención:** Isabella avanza por Transferencia mientras Ignacia llega al Control por la galería de inspección; «Ignacia: El diagrama dice aislar, liberar y confirmar». / «Isabella: Hazlo en ese orden. Yo voy por el otro lado».

En la arena, Ignacia no reemplaza a Paz en la ventaja opcional. Su línea al reconocer la voz de Rosa, solo en cooperativo, es: «Isabella… esa es la voz de la señora del galpón». No conoce el nombre de la criatura ni explica su transformación.

## 11. Verificación final

### Canon y continuidad

- [x] No se pronuncia «Skull» en documentos, diálogos, pistas ni textos de entorno.
- [x] No se explica el origen de la infección; se conserva «el Centro estudiaba algo que ya estaba ahí».
- [x] No se nombra a Kiara ni a Nala.
- [x] No se usan cruces rojas o blancas como símbolos médicos.
- [x] Leo nunca habla en estas pistas; no es atacada ni se explica su inmunidad.
- [x] Paz no combate ni sigue al jugador; permanece en Atrio o transmite por radio.
- [x] Rosa figura como «guardada» y «activación al cese del anterior»; no se identifica con la criatura hasta la transformación.
- [x] Isabella no quiere disparar a Rosa durante la primera fase; Rosa conserva momentos de lucidez.
- [x] La opción de cortar el gas requiere haber leído `nos_lista_guardados`; debilita al jefe, no evita el combate.
- [x] El vagón contiene únicamente el contenedor roto con `nos_muestra_vagon`; no hay pasajero, cuerpo, nota, munición ni otros objetos.
- [x] El Dr. Elías subió al tren del viernes a las 6:30, coche 3, asiento 15, con la muestra sellada; su mordedura ocurrió en el laboratorio.
- [x] Las fichas 17/08 y 04/11 sostienen el código 1708 sin convertir la fecha de traslado en la solución.
- [ ] ~~El epílogo conserva las dos variantes aprobadas~~: **omitido por decisión de Chris (2026-11-30)**.

### IDs y estructura

- [x] Se usan exactamente los 13 puzzles de la fase 1: 4 de Investigación, 4 de Atención, 4 de Contención y el panel del Atrio.
- [x] Se mantienen los 14 IDs de salas jugables de fase 1 y la arena `nos_sala_aislamiento`; la tabla de Leo incluye Preaislamiento y arena.
- [x] Las tres llaves y banderas conservan sus nombres de fase 1; el panel requiere las tres llaves a la vez.
- [x] Los ítems nuevos se limitan a los 20 IDs `nos_*` enumerados en fase 1 y `map_nos`; las fichas se tratan como documentos legibles.
- [x] No se inventan puertas, banderas, combinaciones ni mecánicas nuevas.
- [x] Enemigos limitados a los siete tipos autorizados; máximo cinco por sala, máximo cuatro en Atrio y Pasillo técnico, ninguno dentro del vagón.
- [x] Los enemigos se colocan a más de 3 m de las puertas de entrada; el total común propuesto es 25.
- [x] Recursos y armas conservan IDs genéricos existentes y sus ubicaciones de contenedor definidas en fase 1.

### Conteo

| Elemento | Cantidad |
|---|---:|
| Documentos redactados | 11 (incluida la cinta final opcional) |
| Puzzles con textos de interacción | 13 |
| Salas con pistas de Leo | 15 |
| Líneas de ánimo de Paz en Atrio | 4 |
| Pistas vagas de Paz por ala | 3 |
| Transmisiones de radio de Paz | 6 |
| Líneas de Rosa en fase 1 | 8 |
| Líneas de transformación en fase 2 | 5 |
| Líneas de Rosa-Sujeto en fase 3 | 3 |
| Líneas de ventaja opcional de Paz | 6 |
| Variantes de respiro de Leo | 3 |
| Ítems nuevos descritos | 20 |
| Enemigos comunes/variantes propuestos | 25 |
| Líneas cooperativas por alas | 6 |

**Estado:** textos propuestos para revisión e integración. Este archivo no afirma que el capítulo esté implementado ni probado.
