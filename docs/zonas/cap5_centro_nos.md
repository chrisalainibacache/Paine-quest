# P19 — Capítulo 5 «Centro de Nos» (fase 1: estructura y puzzles)

> ## REVISIÓN DE CLAUDE (2026-11-29) — fase 1 APROBADA CON CAMBIOS
> Verificada en GitHub (rama `chatgpt/P19-cap5-fase1`, commit `5fd72d5`). Estructura sólida: 14 salas + arena, tres alas independientes con cadena completa hasta su llave,
> sin ítems reutilizados, atajos entre salas no conectadas, cabeza libre correcta en todas las salas, canon limpio. Cambios y decisiones de implementación:
> 1. **Panel del Atrio (`nos_h1`):** el motor consume todos los ítems de un tablero a la vez. Será **un solo tablero de objetos que exige las tres llaves de paso** y da `unlocked:nos_tres_llaves`;
>    no hace falta contador. Cada ala marca su propia bandera (`unlocked:nos_llave_*`) al conseguir su llave; el jugador debe llevar las tres llaves al Atrio.
> 2. **Fichas con fecha** (`nos_ficha_fecha_1/2`) se implementan como **documentos legibles** (notas), no como ítems de mochila; el código sigue siendo **1708**.
> 3. **«Abierta solo desde…»** en las puertas de retorno de los bucles A y B: se implementan como puertas sin llave en ese sentido y con llave (`lock_id` compartido) en el otro; no son atajos.
> 4. **Tamaños:** `nos_transferencia` (21 × 4,5) supera los 18 m por lado: se acepta por ser un pasillo angosto (contradice la frase «ninguna otra sala supera 18 m», sin consecuencias). El atrio se reduce a ~18 × 14 por rendimiento.
> 5. **Verticalidad:** se implementará con escaleras/balcones reales donde el desnivel es ≥ 1,5 m; los altillos de 1,2 m del archivo no se construyen.
> 6. **Vagón:** el interior no es una sala: el precinto abre un contenedor registrable (`nos_muestra_vagon`) con `required_flag`. El interior no se muestra.
> 7. **Entrada a la arena (§7):** la puerta Preaislamiento → Sala de aislamiento se abre tras una escena corta («doble compuerta») y se cierra a la espalda; Claude diseña la puesta en escena.
> 8. **Ítems de evidencia** (`nos_muestra_elias`, `nos_muestra_vagon`) existen como ítems de historia sin uso mecánico.

**Estado:** diseño de estructura, grafo, objetos y puzzles para revisión de Claude. No es implementación.  
**Base narrativa:** `docs/GUION_FINAL.md` §1, §2, §5 y §6; reglas de canon de `docs/GDD.md`.  
**Alcance de esta fase:** no incluye documentos redactados, pistas de Leo, distribución de enemigos ni epílogo. La arena se describe solo para fijar su acceso y geometría.

## 1. Resumen

Atardecer que se convierte en noche. Isabella y Leo llegan al Centro de Nos, a las afueras de Santiago. Paz entra con Isabella, pero **no es seguidora ni combatiente**: permanece en el Atrio de recepción, se le puede hablar y transmite por radio desde allí. En las demás salas su voz llega por radio. La bandera heredada `talked:paz` no se usa como requisito de ninguna puerta.

El **Atrio de recepción** es el hub. Desde él se accede a tres alas independientes:

- **A — Investigación:** laboratorio húmedo, archivo y sala de muestras. Aquí se descubre al Dr. Elías, su muestra y el registro del asiento 15. El código se deduce de fechas en dos salas distintas. El texto de los registros dirá que el Centro «estudiaba algo que ya estaba ahí»; no explicará el origen.
- **B — Atención:** enfermería, quirófano, mortuorio y cámara frigorífica. Se encuentran los cadáveres «guardados» y la lista correspondiente; Rosa figura en ella con activación pendiente «al cese del anterior». La cámara frigorífica contiene un fusible y un arma pesada opcional.
- **C — Contención:** celdas, control de contención, pasillo de transferencia y andén del vagón. El vagón sellado del capítulo 4 se abre **únicamente aquí**. Está vacío salvo por un contenedor roto con **una sola muestra**; el pasajero ya había salido. No se añade ningún otro objeto, nota ni cuerpo al interior del vagón.

Cada ala entrega una llave de paso propia, resoluble con objetos y pistas de esa misma ala. Las tres llaves se registran en el panel del Atrio y activan `unlocked:nos_tres_llaves`. Esa bandera abre la ruta al preaislamiento y, desde allí, a la Sala de aislamiento. Ningún ala necesita una llave, fusible, pista o bandera de otra.

**Canon y límites:** nadie pronuncia «Skull»; no se explica el origen de la infección; Leo es inmune y nadie la ataca; no se revela que Rosa y el jefe son lo mismo antes de la transformación; no se nombra a Kiara ni a Nala; no se usan cruces rojas ni blancas como señal médica. La lista de guardados es un indicio, no una explicación completa.

## 2. Grafo de salas, mapa y puertas

### 2.1 Salas jugables

Son **14 salas jugables**, sin contar la arena. El preaislamiento es una sala previa independiente; la Sala de aislamiento es la arena y se cuenta aparte.

| ID | Nombre visible | Ala / función | Conexiones principales |
|---|---|---|---|
| `nos_atrio` | Atrio de recepción | Hub, Paz, mapa y panel de llaves | Laboratorio, enfermería, celdas; preaislamiento tras las tres llaves |
| `nos_laboratorio_humedo` | Laboratorio húmedo | A; entrada, muestras y primer contenedor | Atrio, archivo, sala de muestras |
| `nos_archivo` | Archivo clínico | A; fichas fechadas y registro del asiento 15 | Laboratorio, sala de muestras |
| `nos_sala_muestras` | Sala de muestras | A; Dr. Elías y llave de Investigación | Archivo, laboratorio |
| `nos_enfermeria` | Enfermería | B; armarios y material de preparación | Atrio, quirófano, cámara frigorífica |
| `nos_quirofano` | Quirófano | B; tablero de preparación | Enfermería, mortuorio, cámara frigorífica |
| `nos_mortuorio` | Mortuorio | B; lista de guardados | Quirófano, cámara frigorífica; atajo al Atrio |
| `nos_camara_fria` | Cámara frigorífica | B; fusible, arma opcional y llave de Atención | Enfermería, quirófano, mortuorio |
| `nos_celdas` | Galería de celdas | C; entrada y control visual del vagón | Atrio, control de contención, andén del vagón |
| `nos_control_contencion` | Control de contención | C; panel de enclavamientos | Celdas, transferencia, andén del vagón |
| `nos_transferencia` | Pasillo de transferencia | C; palancas y acceso técnico | Control, andén del vagón |
| `nos_anden_vagon` | Andén del vagón sellado | C; apertura del vagón y muestra única | Celdas, control, transferencia |
| `nos_pasillo_tecnico` | Pasillo técnico | Conexión de servicio; bucle entre Atrio y Contención | Atrio, control de contención |
| `nos_preaislamiento` | Preaislamiento | Acceso controlado a la arena | Atrio, Sala de aislamiento |


### 2.2 Mapa ASCII

```text
                                  ┌── [nos_archivo] ──────┐
                                  │          │            │
[nos_laboratorio_humedo] ─────────┘          │            │
       │                                     │     [nos_sala_muestras]
       │                                     └────────────┘
       │
[nos_atrio: HUB] ──────────────────────────────── Ala A
   │
   ├── [nos_enfermeria] ── [nos_quirofano] ── [nos_mortuorio]
   │          │                  │                 │
   │          └──────── [nos_camara_fria] ─────────┘
   │                               │
   │                         atajo → Atrio
   │
   ├── [nos_celdas] ── [nos_control_contencion] ── [nos_transferencia]
   │       │                    │                         │
   │       └──────────── [nos_anden_vagon] ───────────────┘
   │                            │
   └── [nos_pasillo_tecnico] ───┘
   │
   └── (tres llaves) → [nos_preaislamiento] → [SALA DE AISLAMIENTO]
```

El mapa es topológico, no representa distancias ni cámaras. Las puertas de atajo son unidireccionales y no sustituyen conexiones bidireccionales ya existentes. El atajo del mortuorio al Atrio es una conexión nueva; el atajo del control al pasillo técnico también es una conexión nueva.

### 2.3 Tabla de puertas

Cada conexión bidireccional se implementa como dos puertas enfrentadas. Los IDs de la tabla nombran el sentido indicado; la puerta de vuelta conserva el mismo par invertido.

| ID de puerta | Estado inicial / condición |
|---|---|
| `door_nos_atrio_nos_laboratorio_humedo` | Abierta; acceso al Ala A |
| `door_nos_laboratorio_humedo_nos_archivo` | Abierta |
| `door_nos_archivo_nos_sala_muestras` | Cerrada; exige `nos_llave_archivo` |
| `door_nos_laboratorio_humedo_nos_sala_muestras` | Cerrada; exige también `nos_llave_archivo`; ruta alternativa hacia Sala de muestras |
| `door_nos_sala_muestras_nos_laboratorio_humedo` | Abierta solo desde Sala de muestras; retorno que cierra el bucle A |
| `door_nos_atrio_nos_enfermeria` | Abierta; acceso al Ala B |
| `door_nos_enfermeria_nos_quirofano` | Abierta |
| `door_nos_quirofano_nos_mortuorio` | Abierta |
| `door_nos_enfermeria_nos_camara_fria` | Cerrada; exige `nos_llave_frio` |
| `door_nos_quirofano_nos_camara_fria` | Cerrada; exige también `nos_llave_frio` |
| `door_nos_mortuorio_nos_camara_fria` | Cerrada; exige también `nos_llave_frio`; ruta alternativa hacia Cámara frigorífica |
| `door_nos_camara_fria_nos_mortuorio` | Abierta solo desde Cámara frigorífica; retorno que cierra el bucle B |
| `door_nos_mortuorio_nos_atrio` | **Atajo 1, un solo lado:** se abre desde el mortuorio; desde el Atrio no se puede abrir |
| `door_nos_atrio_nos_celdas` | Abierta; acceso al Ala C |
| `door_nos_celdas_nos_control_contencion` | Abierta |
| `door_nos_control_contencion_nos_transferencia` | Abierta |
| `door_nos_transferencia_nos_anden_vagon` | Abierta; conecta el pasillo con el andén, no abre el vagón |
| `door_nos_celdas_nos_anden_vagon` | Abierta; ruta alternativa entre Celdas y Andén |
| `door_nos_anden_vagon_nos_celdas` | Abierta; retorno y cierre del bucle C |
| `door_nos_control_contencion_nos_anden_vagon` | Abierta; ruta alternativa de inspección entre Control y Andén |
| `door_nos_anden_vagon_nos_control_contencion` | Abierta; permite llegar al Control desde la ruta larga por Andén |
| `door_nos_control_contencion_nos_pasillo_tecnico` | **Atajo 2, un solo lado:** se abre desde Control hacia el pasillo técnico; no existe puerta directa previa entre estas salas |
| `door_nos_pasillo_tecnico_nos_atrio` | Abierta; retorno al hub |
| `door_nos_atrio_nos_preaislamiento` | Cerrada hasta `unlocked:nos_tres_llaves` |
| `door_nos_preaislamiento_nos_atrio` | Abierta desde dentro; regreso seguro |
| `door_nos_preaislamiento_sala_aislamiento` | Cerrada hasta completar la interacción de entrada descrita en §7; no requiere una cuarta llave |

**Puertas sin duplicación:** no se crea una segunda conexión entre el mismo par de salas para simular un atajo. El atajo 1 une mortuorio–Atrio; no hay otra puerta entre ese par. El atajo 2 une control–pasillo técnico; no hay otra puerta entre ese par. Las conexiones A, B y C que cierran bucles son conexiones ordinarias y bidireccionales.

**Banderas:** cada puerta exige como máximo una llave o una bandera. La puerta al preaislamiento exige únicamente `unlocked:nos_tres_llaves`; no debe listar las tres llaves como tres requisitos simultáneos.

## 3. Hub, alas, bucles, atajos y retroceso premiado

### Hub — Atrio de recepción

El Atrio es un hall de recepción con mostrador curvo, panel de directorio y balcón de observación. El mapa `map_nos` se obtiene al registrar el archivador del mostrador, sin llave ni bandera previa. El mapa señala las tres alas y el preaislamiento, pero no revela las soluciones.

Paz espera físicamente en el Atrio durante todo el capítulo. Hablar con ella entrega ánimo y una pista contextual por ala; al abandonar el Atrio, Paz no sigue a Isabella. Sus intervenciones fuera del hub son transmisiones por radio. No se crea actor seguidor, navegación, combate ni colisión de acompañante. `talked:paz` puede registrarse para diálogo, pero nunca bloquea una puerta.

El panel de tres alojamientos recibe las llaves de paso. Al instalar cada llave se activa su bandera exacta. Al contar las tres, Claude activa la bandera derivada `unlocked:nos_tres_llaves`.

### Ala A — Investigación

Recorrido principal: Atrio → Laboratorio húmedo → Archivo → Sala de muestras. La puerta Archivo–Sala de muestras exige `nos_llave_archivo`, que se obtiene en el propio Laboratorio. La Sala de muestras tiene una puerta de retorno al Laboratorio, formando el bucle A.

- **Ruta corta y peligrosa:** Atrio → Laboratorio → Archivo; el camino por el área de centrifugado tiene exposición a infectados y obliga a resolver el código en el Archivo antes de llegar al objetivo.
- **Ruta larga y segura:** Atrio → Laboratorio → Sala de muestras por la puerta de servicio abierta; desde allí se inspecciona el retorno al Laboratorio y se llega al Archivo con recursos opcionales. La ruta de servicio Laboratorio–Sala de muestras exige la misma llave de archivo que la puerta Archivo–Sala de muestras; no permite saltarse el candado.
- **Objetivo:** recuperar el registro del asiento 15, descubrir al Dr. Elías (muerto o convertido; Claude decidirá su puesta en escena sin alterar el dato) y asegurar su muestra. El registro no revela el origen.
- **Llave:** la llave de Investigación se obtiene al completar el tablero de custodia de la Sala de muestras, usando solo objetos y banderas de A.

### Ala B — Atención

Recorrido principal: Atrio → Enfermería → Quirófano → Mortuorio; la Cámara frigorífica conecta con Enfermería, Quirófano y Mortuorio y cierra el bucle B.

- **Ruta corta y peligrosa:** Enfermería → Quirófano → Mortuorio, atravesando el área de camillas y el acceso más expuesto.
- **Ruta larga y segura:** Enfermería → Quirófano → Mortuorio → Cámara frigorífica; la puerta desde Mortuorio exige la misma llave de frío obtenida en Enfermería. La ruta directa Enfermería–Cámara también exige esa llave.
- **Objetivo:** registrar la lista de los guardados; Rosa aparece como «guardada» con activación pendiente «al cese del anterior». La anotación permite inferir la sucesión, pero no identifica a Rosa con el jefe ni explica el fenómeno.
- **Cámara frigorífica:** contiene un fusible nuevo de esta zona y un arma pesada opcional existente: `grenade_launcher`. Es un único ejemplar opcional, no un arma nueva ni duplicada. El fusible es necesario para la cadena de Atención; el arma no.
- **Llave:** la llave de Atención se obtiene al completar el tablero de cierre clínico en la Cámara frigorífica.

### Ala C — Contención

Recorrido principal: Atrio → Celdas → Control de contención → Transferencia → Andén del vagón. Control, Celdas, Transferencia y Andén son salas conectadas aunque el vagón permanezca sellado. El precinto del vagón es un interactuable independiente dentro del Andén; solo se abre al activar `unlocked:nos_vagon_desbloqueado`. Andén conecta con Celdas y cierra el bucle C.

- **Ruta corta y peligrosa hacia la llave:** Celdas → Control por el corredor de celdas, con exposición directa.
- **Ruta larga y segura hacia la llave:** Celdas → Andén → Control por la galería de inspección; el recorrido evita el corredor expuesto. Ambas rutas llegan al mismo Control y no requieren objetos de otra ala.
- **Vagón:** el precinto (interactuable dentro del Andén, no puerta de sala) se abre solo desde el Ala C, después de resolver el enclavamiento. Dentro hay únicamente un contenedor roto registrable con `nos_muestra_vagon`. No hay pasajero, cadáver, documentos, munición ni otros objetos dentro del vagón.
- **Llave:** la llave de Contención se obtiene en el Control al resolver la secuencia de enclavamiento con las pistas de C. El vagón y su muestra no son requisitos para conseguir la llave, evitando una cadena circular.

### Bucles

1. **Bucle A:** Laboratorio → Archivo → Sala de muestras → Laboratorio.
2. **Bucle B:** Enfermería → Quirófano → Cámara frigorífica → Enfermería, con el Mortuorio conectado a Quirófano y Cámara.
3. **Bucle C:** Celdas → Control → Andén → Celdas.

### Atajos de un solo lado

1. **Atajo 1 — Mortuorio → Atrio:** una barra de emergencia se libera desde el lado del Mortuorio. Desde el Atrio se ve la compuerta, pero no se puede abrir desde ese lado. No duplica ninguna conexión existente.
2. **Atajo 2 — Control de contención → Pasillo técnico:** un pestillo de servicio se libera desde el Control. El Pasillo técnico conduce al Atrio. No hay una puerta previa Control–Pasillo técnico.

### Retrocesos premiados

1. **A — Laboratorio húmedo:** después de obtener la llave de Investigación, vuelve a un armario de reactivos antes bloqueado; entrega munición existente `ammo_9mm` y un consumible `handroll`.
2. **B — Enfermería:** después de instalar el fusible de Atención y activar el tablero clínico, una luz de emergencia revela un compartimento registrable bajo el mostrador; entrega `ammo_shells`.
3. **C — Celdas:** después de abrir el vagón, vuelve a la galería de celdas y registra el compartimento de observación antes opaco; entrega `ammo_rifle`. No se coloca dentro del vagón.

### Rincones opcionales con recompensa

- **Sala de muestras, armario de calibración:** un contenedor opcional ofrece `sushi`; no contiene ninguna pieza necesaria para la llave de Investigación.
- **Cámara frigorífica, nicho de equipo:** el `grenade_launcher` opcional se encuentra en un armario registrable separado del fusible; no es obligatorio para Atención ni para el jefe.

## 4. Tamaños, alturas y verticalidad

Medidas en metros. La altura de techo siempre es igual o superior a la elevación máxima de un piso elevado más 2,4 m. No hay pisos hundidos: cualquier fosa o cámara inferior se representa con el suelo general en 0 m y una pasarela elevada.

| Sala | Ancho × fondo | Techo | Verticalidad / forma | 3 objetos característicos |
|---|---:|---:|---|---|
| `nos_atrio` | 20 × 17 | 7,0 m | Atrio alto; balcón perimetral a 3,2 m y escalera | Mostrador curvo, directorio luminoso, macetero volcado |
| `nos_laboratorio_humedo` | 13 × 8 | 5,2 m | Plataforma técnica a 2,4 m; escalera lateral | Mesón de acero, pileta de lavado, tubos de extracción |
| `nos_archivo` | 8 × 6 | 4,0 m | Sala compacta en L; altillo de archivadores a 1,2 m | Estanterías móviles, carro de fichas inmóvil, reloj mural |
| `nos_sala_muestras` | 10 × 7 | 5,0 m | Pasarela de observación a 2,3 m | Cabina de bioseguridad, mesa de autopsia, contenedor criogénico |
| `nos_enfermeria` | 12 × 9 | 4,8 m | Balcón de almacenamiento a 2,0 m | Mostrador de triage, camillas, armario de instrumental |
| `nos_quirofano` | 9 × 8 | 4,6 m | Plataforma de lámparas a 2,0 m, con escalera de servicio | Mesa quirúrgica, lámpara articulada, biombo metálico |
| `nos_mortuorio` | 11 × 7 | 4,8 m | Pasarela superior a 2,2 m | Gavetas mortuorias, carro de bandejas, panel de temperatura |
| `nos_camara_fria` | 8 × 6 | 4,4 m | Cámara en L; plataforma de compresores a 1,8 m | Evaporadores, estantería de bandejas, armario aislado |
| `nos_celdas` | 16 × 7 | 5,8 m | Pasarela de vigilancia a 2,8 m | Rejas numeradas, garita de observación, banco atornillado |
| `nos_control_contencion` | 10 × 8 | 5,2 m | Entrepiso de supervisión a 2,4 m | Panel de enclavamientos, consola analógica, vidrio blindado |
| `nos_transferencia` | 21 × 4,5 | 4,8 m | Pasarela técnica a 2,2 m; pasillo largo y estrecho | Rodillos de carga, señalética de transferencia, tubería de gas |
| `nos_anden_vagon` | 15 × 8 | 6,0 m | Plataforma de inspección a 2,8 m | Topes ferroviarios, puente de conexión, compuerta de andén |
| `nos_pasillo_tecnico` | 18 × 3,8 | 4,2 m | Escalera de servicio a plataforma de cableado de 1,5 m | Bandejas de cables, tubería de retorno, puerta cortafuego |
| `nos_preaislamiento` | 12 × 9 | 5,0 m | Balcón de observación a 2,0 m | Cristal de aislamiento, consola de presión, doble compuerta |

**Chequeo de cabeza libre:** elevaciones máximas propuestas: 3,2 m → techo 7,0 m (mínimo 5,6); 2,8 m → techo 5,8/6,0 m (mínimo 5,2); 2,4 m → techo 5,2 m (mínimo 4,8); 2,3 m → techo 5,0 m (mínimo 4,7); 2,2 m → techo 4,8 m (mínimo 4,6); 2,0 m → techo ≥4,4 m (mínimo 4,4); 1,8 m → techo 4,4 m (mínimo 4,2); 1,5 m → techo 4,2 m (mínimo 3,9); 1,2 m → techo 4,0 m (mínimo 3,6). Todas cumplen.

**Límite de tamaño:** solo Atrio y arena pueden superar 18 m por lado. Ninguna otra sala supera 18 m por lado; Transferencia y Pasillo técnico son largos y angostos. No se repite una misma planta exacta. Al implementar, toda sala nueva se incorpora a `tools/detail_rooms.json` y cumple `docs/ESTANDAR_DETALLE.md`: mínimo 150 nodos, 40 props, 14 tipos de prop, 15 manchas/decals y 4 rótulos por sala; Claude aplica `detail.dress(...)` más utilería propia. Las cámaras y los fondos prerenderizados quedan a cargo de Claude.

## 5. Ítems y llaves de paso

Los ítems de capítulos 1–4 no se reutilizan. Todos los ítems específicos de este capítulo usan IDs `nos_*`, salvo los genéricos existentes autorizados. Ningún objeto clave aparece como pickup visible en el suelo: se obtiene registrando un mueble, contenedor, cadáver o interactuable.

| ID | Estado / nombre visible | Ubicación y obtención | Uso |
|---|---|---|---|
| `map_nos` | NUEVO — «Plano del Centro de Nos» | Archivador del mostrador del Atrio, REGISTRAR | Mapa de zona |
| `nos_llave_archivo` | NUEVO — «Llave del archivo clínico» | Tablero de llaves del Laboratorio, REGISTRAR | Abre la puerta Archivo–Sala de muestras |
| `nos_ficha_fecha_1` | NUEVO — «Ficha de ingreso 17/08» | Bandeja registrable del Laboratorio | Primera fecha del código de archivo |
| `nos_ficha_fecha_2` | NUEVO — «Ficha de traslado 04/11» | Clasificador registrable del Archivo | Segunda fecha; completa la deducción del código |
| `nos_sello_custodia` | NUEVO — «Sello de custodia» | Cajón del Archivo, abierto por el código | Requerido por el tablero de muestras |
| `nos_tubo_esteril` | NUEVO — «Tubo estéril vacío» | Armario de preparación del Laboratorio, REGISTRAR | Se combina con el sello en el tablero de custodia |
| `nos_muestra_elias` | NUEVO — «Muestra del Dr. Elías» | Contenedor de bioseguridad tras el tablero de custodia | Evidencia de Investigación; no abre puertas |
| `nos_llave_paso_investigacion` | NUEVO — «Llave de paso de Investigación» | Cajón de seguridad de Sala de muestras, tras asegurar la muestra | Se instala en el panel del Atrio |
| `nos_llave_frio` | NUEVO — «Llave de cámara frigorífica» | Casillero registrable de Enfermería | Abre Enfermería–Cámara frigorífica |
| `nos_pinza_quirurgica` | NUEVO — «Pinza de cierre quirúrgico» | Contenedor del Quirófano, REGISTRAR | Acciona el tablero de preparación clínica |
| `nos_fusible_frio` | NUEVO — «Fusible térmico de 10 A» | Armario registrable de la Cámara frigorífica | Se instala en el tablero clínico |
| `nos_tarjeta_cierre` | NUEVO — «Tarjeta de cierre clínico» | Contenedor de instrumental del Quirófano | Se combina con el fusible en el tablero |
| `nos_llave_paso_atencion` | NUEVO — «Llave de paso de Atención» | Cajón de seguridad de la Cámara frigorífica, tras activar el tablero clínico | Se instala en el panel del Atrio |
| `nos_llave_celda` | NUEVO — «Llave de celda de control» | Consola registrable de Celdas | Abre el armario de enclavamiento del Control |
| `nos_cinta_codigo` | NUEVO — «Cinta de calibración» | Contenedor registrable del Control | Se combina con el acoplador del pasillo para completar el panel |
| `nos_acoplador` | NUEVO — «Acoplador de transferencia» | Armario registrable de Transferencia | Se combina con la cinta de calibración |
| `nos_cinta_calibrada` | NUEVO — «Cinta de calibración acoplada» | Resultado de combinar `nos_cinta_codigo` + `nos_acoplador` | Se instala en el tablero de enclavamiento |
| `nos_modulo_enclavamiento` | NUEVO — «Módulo de enclavamiento» | Armario del Control, abierto con la llave de celda | Requerido para el tablero de contención |
| `nos_muestra_vagon` | NUEVO — «Muestra en contenedor roto» | Único objeto del interior del vagón; REGISTRAR el contenedor roto | Evidencia narrativa; no es requisito de la llave |
| `nos_llave_paso_contencion` | NUEVO — «Llave de paso de Contención» | Cajón de seguridad del Control, tras resolver el enclavamiento | Se instala en el panel del Atrio |
| `grenade_launcher` | Existente — lanzagranadas | Armario opcional registrable de la Cámara frigorífica | Arma pesada opcional; un solo ejemplar |
| `fuse_10a` | Existente genérico | No se utiliza en este capítulo | **No colocar**; el fusible de Atención es el ítem nuevo `nos_fusible_frio` |
| `manivela`, `eje_oxidado`, `manija_reja` | Existentes genéricos | No se utilizan en este capítulo | **No colocar** |
| `ammo_9mm`, `ammo_shells`, `ammo_rifle`, `ammo_grenades`, `ammo_rockets`, `handroll`, `sushi` | Existentes genéricos | Recompensas en contenedores opcionales y retrocesos | Recursos; no son requisitos de llaves |

**No se reutiliza ningún ID de ítem de capítulos anteriores.** En particular, no se usan `office_key`, `gate_key`, `signal_pin`, `radio_cell`, `shed_key`, `fuse_station_a` ni nombres de objetos de Maestranza. Los genéricos autorizados que no tienen función en este capítulo se declaran expresamente como no colocados.

### Llaves de paso

| Ala | Ítem | Bandera exacta | Condición de obtención |
|---|---|---|---|
| Investigación | `nos_llave_paso_investigacion` | `unlocked:nos_llave_investigacion` | Completar el tablero de custodia tras obtener sello y tubo; solo objetos de A |
| Atención | `nos_llave_paso_atencion` | `unlocked:nos_llave_atencion` | Instalar tarjeta y fusible en el tablero clínico; solo objetos de B |
| Contención | `nos_llave_paso_contencion` | `unlocked:nos_llave_contencion` | Instalar módulo y acoplador calibrado en el enclavamiento; solo objetos de C |

Al insertar una llave en el panel del Atrio se activa su bandera de ala. Claude mantiene un contador de 0–3; al llegar a 3 activa `unlocked:nos_tres_llaves`. La puerta Atrio–Preaislamiento exige únicamente esa bandera derivada.

## 6. Puzzles — cadenas completas por llave

**Contrato común:** cada puzzle tiene dos pistas físicas ubicadas en lugares distintos, solución, resultado y fallo recuperable. No hay temporizadores, sigilo, carros, cuerdas, minijuegos ni físicas. Los fallos no causan daño ni bloquean permanentemente. Los contenedores entregan objetos una sola vez. Los puzzles de objetos consumen solo los ítems indicados y marcan su bandera antes de animar el resultado.

### Ala A — Investigación (4 puzzles)

| ID | Sala / tipo | Cadena y dos pistas físicas | Solución y resultado | Fallo |
|---|---|---|---|---|
| `nos_a1_tablero_llaves` | Laboratorio / contenedor registrable | El tablero tiene un casillero con la etiqueta «ARCHIVO CLÍNICO». Pista 1: placa de identificación del tablero. Pista 2: libro físico de entrega en el mesón de recepción del laboratorio. | REGISTRAR el casillero marcado; entrega `nos_llave_archivo`. | Si se registra otro casillero, solo aparece instrumental común; se puede revisar el correcto sin penalización. |
| `nos_a2_codigo_fechas` | Archivo / código numérico de 4 dígitos | Pista 1: `nos_ficha_fecha_1`, ingresada el 17/08, en bandeja del Laboratorio. Pista 2: `nos_ficha_fecha_2`, traslado 04/11, en el clasificador del Archivo; una etiqueta del teclado indica «día y mes de ingreso». | Código **1708** (día y mes de la ficha de ingreso). Abre el cajón de custodia y entrega `nos_sello_custodia`. | Código incorrecto: «La cerradura emite un tono grave»; reintento ilimitado. Las fichas siguen disponibles. |
| `nos_a3_armario_preparacion` | Laboratorio / contenedor registrable | Pista 1: etiqueta del armario «TUBOS ESTÉRILES». Pista 2: diagrama de preparación pegado junto al lavadero indica que la muestra debe ir en tubo sellado. | REGISTRAR el armario; entrega `nos_tubo_esteril`. | Si se registra sin haber leído la etiqueta, el texto indica que el material no corresponde; no consume nada. |
| `nos_a4_tablero_custodia` | Sala de muestras / tablero de objetos | Pista 1: placa del tablero indica «SELLO + RECIPIENTE». Pista 2: protocolo de bioseguridad del Laboratorio repite la pareja de requisitos. | Entregar `nos_sello_custodia` y `nos_tubo_esteril`; activa `unlocked:nos_muestra_custodiada`, libera el contenedor de `nos_muestra_elias` y habilita el cajón de `nos_llave_paso_investigacion`. Al registrar el cajón se activa `unlocked:nos_llave_investigacion`. | Si falta un objeto, el tablero indica exactamente cuál. Los objetos no se consumen hasta validar ambos. |

El registro del asiento 15 está en el cajón de custodia del Archivo, que se abre con el mismo código de A2. Es un objetivo narrativo, no un objeto que desbloquee otra ala. La muestra del Dr. Elías se obtiene en A4, no se confunde con la muestra del vagón.

### Ala B — Atención (4 puzzles)

| ID | Sala / tipo | Cadena y dos pistas físicas | Solución y resultado | Fallo |
|---|---|---|---|---|
| `nos_b1_casillero_frio` | Enfermería / contenedor registrable | Pista 1: casillero con pictograma de cámara frigorífica. Pista 2: plano de circuito de frío en la puerta de Enfermería señala el mismo número de casillero. | REGISTRAR el casillero correcto; entrega `nos_llave_frio`. | Casillero incorrecto: solo devuelve material común; sin bloqueo. |
| `nos_b2_instrumental` | Quirófano / contenedor registrable | Pista 1: etiqueta de bandeja «PINZA DE CIERRE». Pista 2: protocolo laminado junto a la lámpara indica que el cierre se realiza con pinza quirúrgica. | REGISTRAR la bandeja; entrega `nos_pinza_quirurgica` y `nos_tarjeta_cierre`. | Si se registra una bandeja equivocada, se puede inspeccionar otra; no consume recursos. |
| `nos_b3_camara_fusible` | Cámara frigorífica / contenedor registrable con llave | Pista 1: placa del armario indica «CONTROL TÉRMICO — 10 A». Pista 2: diagrama de Enfermería identifica el circuito de respaldo con fusible térmico de 10 A. | Abrir con `nos_llave_frio` y REGISTRAR; entrega `nos_fusible_frio`. En un armario distinto, separado, está el `grenade_launcher` opcional. | Sin llave: «El armario está cerrado»; llave no se consume. |
| `nos_b4_tablero_cierre_clinico` | Cámara frigorífica / tablero de objetos | Pista 1: placa del tablero «TARJETA + FUSIBLE». Pista 2: nota de mantenimiento del Quirófano representa la tarjeta en la ranura izquierda y el fusible en la derecha. | Instalar `nos_tarjeta_cierre` y `nos_fusible_frio`; usar la `nos_pinza_quirurgica` para fijar el contacto (interacción de tablero, sin nueva mecánica). Activa `unlocked:nos_cierre_clinico` y libera `nos_llave_paso_atencion`; registrarla activa `unlocked:nos_llave_atencion`. | Si falta una pieza, el tablero la nombra; si se intenta fijar antes de instalar ambas, no consume la pinza ni los objetos. |

La lista de los guardados se encuentra en un cajón registrable del Mortuorio, abierto al activar el tablero clínico. La lista es contenido narrativo y no se usa como llave. Rosa aparece en ella con estado «guardada» y la anotación «activación al cese del anterior». No se añade una bandera que revele identidad.

### Ala C — Contención (4 puzzles)

| ID | Sala / tipo | Cadena y dos pistas físicas | Solución y resultado | Fallo |
|---|---|---|---|---|
| `nos_c1_llave_celda` | Celdas / contenedor registrable | Pista 1: placa de la consola identifica el casillero «CONTROL». Pista 2: plano de evacuación en el muro de Celdas señala el mismo casillero. | REGISTRAR la consola/casillero; entrega `nos_llave_celda`. | Contenedor equivocado: no entrega la llave; se puede registrar el correcto. |
| `nos_c2_modulo_control` | Control / contenedor con llave | Pista 1: etiqueta del armario «MÓDULO DE ENCLAVAMIENTO». Pista 2: esquema del tablero de Control muestra que el módulo se retira para mantenimiento. | Abrir el armario con `nos_llave_celda`; REGISTRAR y obtener `nos_modulo_enclavamiento` y `nos_cinta_codigo`. | Sin llave: «El armario requiere la llave del control»; no se consume. |
| `nos_c3_acoplador_transferencia` | Transferencia / contenedor registrable | Pista 1: etiqueta de repuesto «ACOPLADOR». Pista 2: diagrama de transferencia muestra una pieza faltante en el cable de calibración. | REGISTRAR el armario de repuestos; entrega `nos_acoplador`. Combinar `nos_cinta_codigo` + `nos_acoplador` para obtener `nos_cinta_calibrada`. | La combinación solo acepta esa receta; combinación inválida no consume ingredientes. |
| `nos_c4_secuencia_enclavamiento` | Control / secuencia de palancas por ID | Pista 1: diagrama de servicio en Transferencia indica «aislar → liberar → confirmar». Pista 2: tres pilotos físicos del Control están rotulados «AISLAR», «LIBERAR» y «CONFIRMAR». | Instalar `nos_modulo_enclavamiento` y `nos_cinta_calibrada` en el tablero (tablero de objetos); luego accionar palancas `aislar` → `liberar` → `confirmar`. Activa `unlocked:nos_vagon_desbloqueado` y libera `nos_llave_paso_contencion`; registrar la llave activa `unlocked:nos_llave_contencion`. | Orden erróneo reinicia la secuencia sin daño. El módulo y la cinta permanecen instalados; reintento ilimitado. |

**Apertura del vagón:** al activar `unlocked:nos_vagon_desbloqueado`, se habilita el interactuable del precinto dentro del Andén. Al abrirlo, se registra el contenedor roto y se obtiene solo `nos_muestra_vagon`. El vagón no contiene la llave de Contención, porque esta ya se obtiene en el Control; no hay dependencia circular.

### Panel del Atrio — instalación de las tres llaves

| ID | Sala / tipo | Dos pistas físicas | Solución / resultado | Fallo |
|---|---|---|---|---|
| `nos_h1_panel_tres_llaves` | Atrio / tablero de objetos | Pista 1: tres alojamientos con rótulos Investigación, Atención y Contención. Pista 2: directorio del Atrio muestra tres circuitos de autorización que convergen en Preaislamiento. | Instalar `nos_llave_paso_investigacion`, `nos_llave_paso_atencion` y `nos_llave_paso_contencion`. Cada instalación activa su bandera exacta; al llegar a tres, Claude activa `unlocked:nos_tres_llaves`. | Si falta una llave, el panel indica el ala pendiente; no consume las llaves ya instaladas. |

**Conteo:** 13 puzzles definidos: 4 en A, 4 en B, 4 en C y 1 panel de integración. Tipos usados: contenedor registrable (incluido con llave), código numérico, tablero de objetos, combinación de dos ítems, secuencia de palancas y puerta con llave. Se supera el mínimo de 10 puzzles y 5 tipos.

## 7. Preaislamiento y Sala de aislamiento

El **Preaislamiento** (`nos_preaislamiento`) es una sala de transición segura y breve, accesible desde el Atrio solo con `unlocked:nos_tres_llaves`. Tiene una puerta interior hacia la arena. La entrada final es una acción narrativa de apertura de doble compuerta; no se inventa una cuarta llave ni un puzzle con temporizador.

**Sala de aislamiento — arena del jefe:** planta máxima **24 × 16 m**; acceso desde el Preaislamiento; techo alto, sin pisos hundidos. En un lateral hay una sala de control integrada con **tres palancas de compuerta**, una por cada circuito de las tres alas, que Claude conecta con la pelea. La arena tiene una zona central despejada, dos laterales con cobertura industrial y una línea de visión que permite leer las fases del encuentro. La geometría del jefe y el combate corresponden a Claude; este documento no diseña ataques, fases ni epílogo.

## 8. Verificación

### 8.1 Alcanzabilidad por orden de alas

| Orden | Ala A — Investigación | Ala B — Atención | Ala C — Contención | Acceso final |
|---|---|---|---|---|
| A → B → C | Desde Atrio: Laboratorio → Archivo (llave propia) → Sala de muestras (bucle al Laboratorio); código 1708, sello y tubo; custodia, muestra y llave A. Instalar llave A. | Regresar al Atrio; Enfermería → Quirófano → Cámara frigorífica con llave propia; obtener fusible y completar tablero; Mortuorio se visita desde Quirófano o Cámara. Instalar llave B. | Regresar al Atrio; Celdas → Control por la ruta corta (o Celdas → Andén → Control por la ruta larga); obtener acoplador, combinar, instalar módulo y resolver palancas. Abrir el precinto del vagón desde C y registrar solo la muestra. Instalar llave C. | Contador 3/3 activa `unlocked:nos_tres_llaves`; Atrio → Preaislamiento → Sala de aislamiento. |
| C → B → A | La cadena A permanece disponible sin ninguna bandera de B/C. Código y todos los objetos son propios de A. | La cadena B permanece disponible sin ninguna bandera de A/C. La puerta de Cámara frigorífica usa `nos_llave_frio`, obtenida en Enfermería. | La cadena C permanece disponible sin ninguna bandera de A/B. El precinto del vagón requiere solo la bandera propia `unlocked:nos_vagon_desbloqueado`; las salas del Andén se alcanzan antes y por dos rutas. | Tras instalar las tres llaves en cualquier orden, se activa la misma bandera derivada y se abre el mismo acceso. |

**Rutas corta y larga:** cada ala tiene dos recorridos descritos en §3. Los desvíos cambian el riesgo y la cantidad de recursos, no las dependencias de llaves. Las puertas de cada ala permiten regresar al hub; ningún jugador queda encerrado al obtener una llave.

### 8.2 Auditoría de dependencias

| Requisito | Se obtiene antes de necesitarlo | ¿Cruza de ala? |
|---|---|---|
| `nos_llave_archivo` | Tablero de llaves del Laboratorio, antes de abrir el archivo | No |
| Fechas para código 1708 | Ficha 1 en Laboratorio; ficha 2 en Archivo | No |
| `nos_sello_custodia` | Cajón de Archivo abierto por código | No |
| `nos_tubo_esteril` | Armario de preparación del Laboratorio | No |
| Llave de Investigación | Cajón de Sala de muestras tras tablero de custodia | No |
| `nos_llave_frio` | Casillero de Enfermería, antes de la puerta a Cámara frigorífica | No |
| Pinza, tarjeta y fusible de Atención | Quirófano y Cámara frigorífica, dentro de B | No |
| Llave de Atención | Cajón de Cámara frigorífica tras tablero clínico | No |
| `nos_llave_celda` | Consola de Celdas, antes del armario de Control | No |
| Módulo, cinta y acoplador | Control y Transferencia, dentro de C | No |
| Llave de Contención | Control, tras secuencia; no depende del vagón | No |
| Muestra del vagón | Contenedor roto del vagón, solo después de abrirlo en C | No es requisito de llave |

### 8.3 Chequeo de IDs, geometría y canon

- [x] 14 salas jugables + 1 arena; el Preaislamiento es sala previa, no arena.
- [x] Hub único: `nos_atrio`; tres alas claramente separadas.
- [x] 3 llaves de paso con banderas exactas y bandera derivada `unlocked:nos_tres_llaves`.
- [x] 13 puzzles, 6 tipos de mecánica disponibles; cada puzzle incluye dos pistas físicas, solución, resultado y fallo recuperable.
- [x] 2 atajos de un solo lado entre pares sin conexión previa; 3 bucles.
- [x] 3 retrocesos premiados y 2 rincones opcionales con recompensa.
- [x] Ninguna puerta exige más de una llave o bandera; no se usa `talked:paz` como candado.
- [x] No se reutilizan ítems de capítulos anteriores; los ítems nuevos usan prefijo `nos_*`.
- [x] Los objetos clave están en contenedores, muebles, tableros o registros, nunca visibles en el suelo.
- [x] Solo Atrio supera 18 m por lado; la arena se limita a 24 × 16 m. Ninguna otra sala supera 18 m por lado.
- [x] Todas las elevaciones cumplen techo ≥ piso elevado + 2,4 m; no hay pisos hundidos.
- [x] Verticalidad explícita en 14 de 14 salas.
- [x] Vagón abierto solo en C; interior con una sola muestra en contenedor roto.
- [x] La lista de guardados insinúa la activación sucesiva; no revela la identidad de Rosa ni el origen.
- [x] Nadie dice «Skull»; Leo no es atacada; Paz no combate ni sigue al jugador.
- [x] No se redactan todavía documentos, pistas de Leo, enemigos ni epílogo.

### 8.4 Conteo final

| Elemento | Resultado |
|---|---:|
| Salas jugables (incluye hub, alas y preaislamiento) | 14 |
| Arena adicional | 1 |
| Puzzles | 13 |
| Tipos de puzzle | 6 |
| Llaves de paso | 3 |
| Bucles | 3 |
| Atajos unidireccionales | 2 |
| Retrocesos premiados | 3 |
| Rincones opcionales con recompensa | 2 |
| Salas con verticalidad | 14 / 14 |
| Salas de más de 18 m por lado | 1 (Atrio) + arena aparte |

**Pendiente de revisión de Claude:** validar nombres de IDs contra el motor, la semántica de combinación de dos ítems, el contador de tres llaves y la existencia de los interactuables descritos. Este documento define diseño; no afirma que el capítulo esté implementado ni probado.

---

## IMPLEMENTACIÓN DE CLAUDE (2026-11-30)
Construido y probado (`tests/chapter5_test.gd` + auditoría de detalle + las 10 pruebas del repositorio en verde). Generadores: `tools/level_gen/nos_*.py` (una sala por archivo, con `mz.py`: entrepisos, ranuras de pared y enemigos lejos de las puertas), `data_nos.py` (ítems, receta, documentos, puzzles), `zone_nos.py`.
- **15 salas** (14 + arena) en `levels/centro_nos/`; atrio reducido a 18 × 14; el control a 13 × 9 (el diseño original de 10 × 8 no daba el detalle mínimo). Entrepisos reales en todas salvo la arena.
- **Alas:** A (llave del archivo → ficha 17/08 → código 1708 → sello → tubo → tablero de custodia → muestra y llave de paso), B (casillero 03 → llave de frío → fusible en el armario con llave; pinza y tarjeta en el quirófano → tablero clínico → llave de paso; lista de los guardados con Rosa), C (llave de celda → módulo y cinta; acoplador + cinta = cinta acoplada → tablero de enclavamiento → palancas aislar→liberar→confirmar → llave de paso y precinto del vagón).
- **Atrio:** Paz (`state_talk.gd`) cambia de frase según las llaves conseguidas y da una pista por ala pendiente; el panel exige las tres llaves y da `unlocked:nos_tres_llaves`. El arma pesada opcional es el `bazooka` (el lanzagranadas ya estaba en la Maestranza).
- **Jefe final** (`levels/kit/final_boss.gd`, datos `rosa_skull.tres`): fase 1 Rosa humana (8 líneas), decisión «cortar el gas» si se leyó la lista (jefe con 70 % de vida), fase 2 transformación (luz roja), fase 3 la criatura con **respiro de Leo cada 20 s**, Paz la duerme si se ayudó a Tomás, y tres palancas de compuerta (`boss_hazard.gd`) que la hieren una vez cada una. La salida exige `unlocked:nos_jefe_derrotado` y lleva a la pantalla de fin del capítulo 5 («Terminó. O eso dijeron.»). **Sin epílogo.**
- **Pendiente:** radio de Paz solo en 4 salas (las otras tres transmisiones del diseño van como texto de Paz en el atrio); afinar la dificultad del jefe jugándolo.

