# P18 — Capítulo 4 «La Maestranza»
**Diseño narrativo y de niveles.** Documento para revisión e implementación de Claude.  
**Canon:** `docs/GUION_FINAL.md` §1, §2 y §4; `docs/GUION.md` §7; documentos de `cap4_notas.md` y `cap4_dialogos.md`.  
**Referencia de formato:** `docs/zonas/cap3_buin.md`, aprobado con notas de implementación.

> **Estado del archivo (2026-11-29):** PARTE 1 (secciones 1–5), escrita por ChatGPT y **corregida por Claude** (ítems propios del capítulo,
> atajos válidos, alturas, banderas derivadas). La PARTE 2 es de ChatGPT, revisada por Claude (ver «Revisión de Claude»).

## 1. Resumen de la zona

Sábado por la tarde. Isabella y Leo llegan desde Buin a los talleres ferroviarios de San Bernardo. La Maestranza funciona como punto de recepción y cuarentena del tren sanitario. Paz está en el recinto, transmitiendo por radio y ayudando a los sobrevivientes.

La zona deja de ser una fila de siete salas y se convierte en un **hub con tres alas independientes**. El jugador puede resolverlas en cualquier orden:

- **A — Administración y guardia:** sello azul.
- **B — Enfermería y cuarentena:** sello rojo.
- **C — Talleres y tablero eléctrico:** sello verde.

Cada ala tiene sus propios objetos, pistas y solución. Ningún sello exige objetos de otra ala.

Al reunir **dos sellos cualesquiera**, se abre el acceso al puesto sanitario, donde Isabella se reúne con Paz. Paz entrega la credencial del Centro de Nos y, si se encuentra, su cinta opcional. El tercer sello abre el portón al patio de maniobras y a la arena del jefe.

El capítulo termina tras la muerte del jefe del patio y la escena del aplauso. La mujer de pelo gris y chaqueta verde oliva aparece a distancia, sin rostro ni identidad. Los infectados se apartan. Leo dice: «Eso no debió pasar.»

**Límites:** el vagón del Centro de Nos permanece sellado; el origen de la infección no se explica; no se identifica a la mujer; Leo no es atacada.

## 2. Grafo de salas, mapa ASCII y puertas

### Salas jugables

| ID | Nombre visible | Estado / función |
|---|---|---|
| `maestranza_acceso` | Acceso ferroviario | Existente; entrada |
| `maestranza_guardia` | Garita de guardia | Existente; radio de Paz y acceso a Ala A |
| `patio_herramientas` | Patio de herramientas | Nueva; hub central y mapa |
| `maestranza_oficina` | Administración | Nueva; Ala A, sello azul |
| `maestranza_enfermeria` | Enfermería | Existente; Ala B |
| `maestranza_vestuario` | Vestuario | Existente; Ala B |
| `maestranza_pasillo_cuarentena` | Pasillo de cuarentena | Existente; vagón sellado |
| `maestranza_cuarentena_tomas` | Cuarentena de Tomás | Nueva; opcional, Ala B |
| `maestranza_taller` | Taller principal | Existente; Ala C |
| `maestranza_cuarto_herramientas` | Cuarto de herramientas | Nueva; Ala C |
| `maestranza_fosa` | Fosa de mantenimiento | Nueva; Ala C, sello verde |
| `maestranza_puesto_sanitario` | Puesto sanitario | Existente; sala segura y reencuentro con Paz |
| `patio_maniobras` | Patio de maniobras | Nueva; arena del jefe, separada de las 12 salas principales |

### Mapa ASCII

```text
   [maestranza_acceso] --- [maestranza_guardia] ---+
                                  |                |
                                  |        [maestranza_oficina]  (Ala A)
                                  |                |
                          [patio_herramientas] ----+      <- HUB / MAPA DE ZONA
        _________________/        |          \_________________
       |                          |                            |
 [maestranza_enfermeria]   [maestranza_taller]      (tras 2 sellos) [puesto_sanitario]
       |       \                  |                            (tras 3 sellos) [patio_maniobras]
 [vestuario]    \        [cuarto_herramientas]
       |         \                |
 [pasillo_cuarentena]       [maestranza_fosa] ==atajo (un solo lado)==> hub
       |
 [cuarentena_tomas] ==atajo (un solo lado)==> hub
```

El diagrama es esquemático: no representa distancias ni cámaras. Las conexiones y bucles se detallan en la tabla siguiente.

### Tabla de puertas y conexiones

Las puertas se listan por par de salas (cada fila es una puerta con su contraparte salvo que se indique lo contrario).

| ID de puerta (origen → destino) | Estado inicial / condición |
|---|---|
| `door_maestranza_acceso_maestranza_guardia` (y su vuelta) | Abierta por ambos lados; conservar la puerta existente |
| `door_maestranza_guardia_patio_herramientas` (y su vuelta) | Abierta por ambos lados |
| `door_patio_herramientas_maestranza_oficina` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_oficina_maestranza_guardia` (y su vuelta) | Abierta por ambos lados; cierra el bucle A |
| `door_patio_herramientas_maestranza_enfermeria` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_enfermeria_maestranza_vestuario` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_vestuario_maestranza_pasillo_cuarentena` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_pasillo_cuarentena_maestranza_enfermeria` (y su vuelta) | Abierta por ambos lados; cierra el bucle B |
| `door_maestranza_pasillo_cuarentena_maestranza_cuarentena_tomas` (y su vuelta) | Cerrada por la rejilla: exige `maestranza_llave_rejilla` |
| `door_maestranza_cuarentena_tomas_patio_herramientas` | **ATAJO 1, un solo lado.** Se abre desde la sala de Tomás; desde el hub solo se ve cerrada («solo desde el otro lado») |
| `door_patio_herramientas_maestranza_taller` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_taller_maestranza_cuarto_herramientas` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_cuarto_herramientas_maestranza_fosa` (y su vuelta) | Abierta por ambos lados |
| `door_maestranza_fosa_maestranza_taller` (y su vuelta) | Abierta por ambos lados; cierra el bucle C |
| `door_maestranza_fosa_patio_herramientas` | **ATAJO 2, un solo lado.** Se abre desde la fosa (compuerta de servicio hacia el hub); desde el hub solo se ve cerrada |
| `door_patio_herramientas_maestranza_puesto_sanitario` | Cerrada hasta `unlocked:maestranza_dos_sellos` |
| `door_maestranza_puesto_sanitario_patio_herramientas` | Abierta desde dentro; regreso seguro |
| `door_patio_herramientas_patio_maniobras` | Cerrada hasta `unlocked:maestranza_tres_sellos` |
| `door_patio_maniobras_patio_herramientas` | Se habilita tras vencer al jefe |

**Banderas derivadas (decisión de Claude):** una puerta solo puede exigir una bandera. `unlocked:maestranza_dos_sellos` se activa sola cuando
existen dos cualesquiera de los tres sellos; `unlocked:maestranza_tres_sellos` cuando existen los tres. Claude implementa el contador; las puertas
usan estas dos banderas.

**Conservación de IDs:** no se renombran las siete salas existentes ni los ocho documentos existentes. Claude enlaza las puertas conservadas con el nuevo grafo sin borrar sus identificadores de escena, spawns o interactuables.

## 3. Hub, alas, bucles, atajos y retroceso

### Hub

`patio_herramientas` es un galpón cubierto central. Tiene tres portones rotulados A, B y C, un tablero de rutas y el mapa de zona dentro de un archivador cerrado. Desde el centro se distinguen los tres accesos; el jugador no necesita adivinar dónde comienza cada ala.

El mapa se obtiene al registrar el archivador (sin requisitos): `map_maestranza` conserva su ID. En el plano aparecen los tres sellos como objetivos sin indicar su solución.

### Ala A — Administración y guardia: sello azul

Recorrido: acceso → guardia → oficina. El acceso y la guardia conservan sus contenidos existentes. La oficina nueva contiene el control administrativo y la solución del sello azul.

- **Ruta corta y peligrosa:** guardia → oficina por la puerta interior; hay infectados en el área de escritorios.
- **Ruta larga y segura:** acceso → guardia → hub → oficina, revisando el armario de suministros.
- **Sello azul:** se obtiene al registrar y validar el parte de cierre en el control de la oficina. Los objetos necesarios están todos en Ala A.
- **Radio:** Paz transmite desde la guardia. Su primera pregunta es general: «¿Hay sobrevivientes en el sector?».

### Ala B — Enfermería y cuarentena: sello rojo

Recorrido: enfermería → vestuario → pasillo de cuarentena. La sala opcional de Tomás se abre desde el pasillo mediante la llave de rejilla.

- **Ruta corta y peligrosa:** enfermería → pasillo de cuarentena por la puerta de servicio; infectados en el corredor.
- **Ruta larga y segura:** enfermería → vestuario → pasillo, con casilleros y una ruta de regreso que evita el corredor más expuesto.
- **Sello rojo:** se obtiene al completar el registro de cuarentena y activar el cierre de seguridad. La solución usa objetos y pistas de Ala B.
- **Tomás:** ayudarlo requiere `maestranza_suero` y `maestranza_llave_rejilla`. Leo se sienta junto a él. Tomás ofrece una pista que evita un paso de la secuencia del sello, pero no es obligatorio para conseguirlo.
- **Vagón:** el precinto permanece intacto. No se abre, no se inspecciona el interior y no se ve lo que contiene.

### Ala C — Talleres y tablero: sello verde

Recorrido: taller → cuarto de herramientas → fosa de mantenimiento.

- **Ruta corta y peligrosa:** taller → fosa por la escalera de servicio; hay un infectado pesado cerca del tablero.
- **Ruta larga y segura:** taller → cuarto de herramientas → fosa, con acceso a munición y una ruta de retorno.
- **Sello verde:** se obtiene al restaurar el circuito del tablero eléctrico y completar la comprobación del desvío. Todos los fusibles, piezas y pistas se encuentran en Ala C.
- **Energía:** el tablero del taller alimenta la iluminación de la Maestranza. El cambio de luz debe ser visible en las salas conectadas, no solo en el interactuable.

### Bucles y atajos

**Bucles (3):**
1. Ala A: guardia → hub → oficina → guardia.
2. Ala B: enfermería → vestuario → pasillo de cuarentena → enfermería.
3. Ala C: taller → cuarto de herramientas → fosa → taller.

**Atajos de un solo lado (2, entre salas que no estaban conectadas):**
1. `maestranza_cuarentena_tomas` → `patio_herramientas`: se abre desde la sala de Tomás; recompensa el desvío opcional y facilita volver al hub.
2. `maestranza_fosa` → `patio_herramientas`: compuerta de servicio que se abre desde la fosa; devuelve rápido al hub tras el sello verde.

### Retroceso premiado

1. **Guardia:** tras obtener el sello azul, se libera un armario de suministros en la guardia.
2. **Vestuario:** tras activar la energía del sello verde, una luz revela el compartimento marcado de un casillero opcional.
3. **Pasillo de cuarentena:** después de reunir dos sellos, se puede volver a registrar el gabinete de seguridad y obtener una recompensa opcional.

**Rincones/salas opcionales con recompensa:**
- Cuarentena de Tomás: historia, pista que ahorra un paso del puzzle y una variante de diálogo posterior.
- Compartimento alto del cuarto de herramientas: munición de rifle o curación; se alcanza desde la pasarela.

## 4. Tamaños, altura y verticalidad por sala

Medidas de diseño en metros. La geometría, escaleras, barandas y cámaras las define Claude. Las alturas de pisos elevados cumplen techo ≥ elevación + 2,4 m.

| Sala | Ancho × fondo | Techo | Verticalidad / forma |
|---|---:|---:|---|
| `maestranza_acceso` | 17 × 8 | 5,2 m | Pasarela de vigilancia a 2,6 m; escalera lateral |
| `maestranza_guardia` | 10 × 7 | 4,2 m | Plataforma de observación a 1,5 m |
| `patio_herramientas` | 24 × 18 | 7,2 m | Galpón alto; balcón de mantenimiento a 3,0 m |
| `maestranza_oficina` | 8 × 6 | 3,6 m | Sala pequeña en L; mezzanine de archivo a 1,0 m |
| `maestranza_enfermeria` | 14 × 10 | 4,6 m | Plataforma de almacenamiento a 1,8 m |
| `maestranza_vestuario` | 9 × 7 | 3,8 m | Escalón de servicio y pasarela a 1,2 m |
| `maestranza_pasillo_cuarentena` | 22 × 5 | 4,6 m | Pasillo largo y angosto; pasarela técnica a 1,6 m |
| `maestranza_cuarentena_tomas` | 8 × 7 | 3,8 m | Sala compacta en L; plataforma de observación a 1,0 m |
| `maestranza_taller` | 15 × 10 | 6,4 m | Entrepiso a 2,8 m; acceso por escalera |
| `maestranza_cuarto_herramientas` | 7 × 5 | 4,2 m | Altillo a 1,5 m |
| `maestranza_fosa` | 18 × 9 | 6,2 m | Suelo de la fosa a 0 m; pasarela elevada de servicio a 2,2 m (no hay pisos hundidos) |
| `maestranza_puesto_sanitario` | 14 × 10 | 4,8 m | Sala segura; balcón de almacenamiento a 1,8 m |
| `patio_maniobras` | 32 × 26 (Claude lo reduce a ~22 × 16 por rendimiento) | Exterior | Arena abierta; vagones completos y coberturas |

**Revisión de cabeza libre:** todas las salas cumplen techo ≥ elevación + 2,4 m (el hub: 7,2 ≥ 5,4; el acceso: 5,2 ≥ 5,0).

**Regla de detalle:** todas las salas nuevas se agregan a `tools/detail_rooms.json` y se visten con `detail.dress(...)` más props propios. Meta de auditoría: ≥150 nodos, ≥40 props, ≥14 tipos, ≥15 manchas/decals. Ninguna sala nueva debe parecer una caja vacía.

## 5. Objetos, llaves y tres sellos

Los objetos clave se encuentran en muebles, contenedores o puzzles; nunca como pickups visibles en el suelo.
Los ítems de los capítulos 1 y 2 (`office_key`, `gate_key`, `engineer_key`, `signal_pin`, `signal_key`, `fuse_station_a/b`, `radio_cell`) **no se reutilizan**:
su nombre y descripción ya dicen otra cosa. Los ítems «NUEVO» los crea Claude con el ID y nombre de esta tabla (la parte 2 da su descripción exacta).

| ID | Estado | Objeto / ubicación | Función |
|---|---|---|---|
| `map_maestranza` | existente | Archivador registrable del hub | Mapa de zona |
| `maestranza_llave_oficina` | NUEVO · «Llave de la oficina» | Compartimento registrable de la guardia (Ala A) | Abre la puerta del control administrativo |
| `maestranza_sello_goma` | NUEVO · «Sello de goma del parte» | Caja registrable de la oficina (Ala A) | Permite validar el parte de cierre (sello azul) |
| `maestranza_bateria_radio` | NUEVO · «Batería de la radio de guardia» | Gabinete de la guardia (Ala A) | Alimenta la radio desde la que transmite Paz |
| `maestranza_llave_cuarentena` | NUEVO · «Llave del control de cuarentena» | Casillero registrable de la enfermería (Ala B) | Abre el control de cuarentena (sello rojo) |
| `maestranza_suero` | NUEVO · «Suero» | Armario de la enfermería (Ala B) | Para ayudar a Tomás |
| `maestranza_llave_rejilla` | NUEVO · «Llave de la rejilla» | Casillero marcado del vestuario (Ala B) | Abre la rejilla hacia la sala de Tomás |
| `maestranza_llave_taller` | NUEVO · «Llave del cajón del taller» | Cajón cerrado del taller (Ala C) | Abre el portón de servicio de Ala C |
| `maestranza_llave_panel` | NUEVO · «Llave del panel de mantenimiento» | Contenedor del cuarto de herramientas (Ala C) | Abre el panel de la fosa |
| `maestranza_fusible_a` | NUEVO · «Fusible de circuito A» | Cajón de componentes del taller (Ala C) | Tablero eléctrico (sello verde) |
| `maestranza_fusible_b` | NUEVO · «Fusible de circuito B» | Caja de componentes de la fosa (Ala C) | Tablero eléctrico (sello verde) |
| `fuse_10a` | existente (genérico) | Armario de fusibles de Ala C | Repuesto opcional / señuelo |
| `manivela` + `eje_oxidado` → `manija_reja` | existentes (genéricos) | Manivela: contenedor del cuarto de herramientas; eje: registro de la fosa | Se combinan en la manija que abre la reja de mantenimiento de la fosa |
| `handroll`, `sushi` | existentes | Contenedores de salas seguras y opcionales | Curación |
| `ammo_9mm`, `ammo_shells`, `ammo_rifle`, `ammo_grenades`, `ammo_rockets` | existentes | Contenedores y recompensas de combate | Munición |

### Sellos

| Sello | Bandera exacta | Solución / alcance |
|---|---|---|
| Azul | `unlocked:maestranza_sello_azul` | Parte administrativo validado; solo Ala A |
| Rojo | `unlocked:maestranza_sello_rojo` | Cierre de cuarentena; solo Ala B |
| Verde | `unlocked:maestranza_sello_verde` | Tablero y comprobación de mantenimiento; solo Ala C |

No se exige un sello para obtener otro. Las dos órdenes válidas son:

- **A → B → C:** sello azul, sello rojo, sello verde.
- **C → B → A:** sello verde, sello rojo, sello azul.

Con dos sellos se activa `unlocked:maestranza_dos_sellos` y se abre el puesto sanitario. Con los tres se activa `unlocked:maestranza_tres_sellos` y se abre el portón del patio de maniobras.

---

---

# PARTE 2

## REVISIÓN DE CLAUDE (2026-11-29) — la parte 2 de ChatGPT se acepta con cambios

Veredicto: **aprobada con cambios.** Canon limpio (sin Rosa/Kiara/Nala/«Skull», vagón sellado), ocho documentos copiados bien, conteos y alturas correctos.
**Lo que se sustituye** (la versión de ChatGPT queda más abajo como referencia, pero **manda esta revisión**): §6 Puzzles, §7 Leo, §9 Enemigos y los pasos de §14.
Motivos: (1) los puzzles PZ-01…PZ-12 no definían cómo se obtiene el **sello rojo** ni el **verde**, y PZ-09…PZ-12 no son puzzles sino puertas; (2) hay ítems sin uso (`maestranza_llave_taller`,
`maestranza_bateria_radio`, `fuse_10a`) y PZ-01 («ordenar el parte») no existe como mecánica del motor; (3) las pistas de Leo usaban otra definición de N1/N2/N3
(deben ser: N1 conducta no verbal, N2 ≤12 palabras, N3 solución solo con AYUDA); (4) 41 infectados, todos «comunes», sin variedad ni equilibrio con la munición.
**Falta y se pide a ChatGPT aparte:** los documentos nuevos (`maestranza_jorge_diary_2`, `maestranza_tomas_file`, `maestranza_paz_tape_1/2/3`, `maestranza_yard_plan`, `maestranza_gate_order`) y el diálogo del reencuentro con Paz.

**Cambios de motor que hace Claude:** `required_flag` opcional en `Lever` y `FuseBox` (hoy solo lo tiene `Container`); contador de sellos que activa `unlocked:maestranza_dos_sellos` y `unlocked:maestranza_tres_sellos`.

### 6-R. Puzzles definitivos (13, tipos: contenedor con llave, código, tablero de objetos, secuencia de palancas, combinar, puerta con llave, atajos de un solo lado)

**Ala A — sello azul** (`unlocked:maestranza_sello_azul`)
| ID | Sala | Mecánica | Pistas (dos lugares) | Resultado / fallo |
|---|---|---|---|---|
| `maestranza_a1_llaves` | guardia | Contenedor (tablero de llaves) → `maestranza_llave_oficina` | Etiqueta de llave en el tablero; registro de entrega en el escritorio | Llave. Sin fallo |
| `maestranza_a2_archivador` | oficina | Contenedor con llave (`maestranza_llave_oficina`) → `maestranza_sello_goma` | Marca en el archivador; nota de turno en la guardia | Sello de goma. Sin la llave: «Está cerrado con llave» |
| `maestranza_a3_control` | oficina | Código **0427** | Reloj detenido en la oficina (04:27); nota de turno en la guardia: «cierre administrativo: la hora del reloj de la oficina» | `unlocked:maestranza_parte_habilitado`. Código errado: «El control no responde», reintento libre |
| `maestranza_a4_validar` | oficina | Tablero de objetos (requiere `maestranza_sello_goma`) con `required_flag=unlocked:maestranza_parte_habilitado` | El parte sobre el escritorio; «sello y firma» en la nota de turno | **Sello azul.** Sin el sello: «Falta el sello del parte» |
| `maestranza_a5_radio` (opcional, retroceso) | guardia | Contenedor (gabinete) con `required_flag=sello_azul` → `maestranza_bateria_radio`; luego se instala en la radio (tablero de objetos) | Etiqueta «12 V» en la radio; gabinete con candado verde | Radio operativa: Paz emite (DOC-06) y `maestranza_paz_tape_1`; premio de munición |

**Ala B — sello rojo** (`unlocked:maestranza_sello_rojo`)
| ID | Sala | Mecánica | Pistas | Resultado / fallo |
|---|---|---|---|---|
| `maestranza_b1_casillero` | enfermería | Contenedor (casillero marcado) → `maestranza_llave_cuarentena` | Inventario del armario; nota de cierre en el pasillo | Llave |
| `maestranza_b2_armario` | enfermería | Contenedor (armario de medicina) → `maestranza_suero` | Ficha médica (`maestranza_tomas_file`) en la enfermería; DOC-02 | Suero |
| `maestranza_b3_rejilla` | vestuario | Contenedor (casillero con etiqueta «REJILLA») → `maestranza_llave_rejilla` | Etiqueta física en el casillero; mención en la ficha | Llave. Abre `door_maestranza_pasillo_cuarentena_maestranza_cuarentena_tomas` |
| `maestranza_b4_control` | pasillo | Tablero de objetos (requiere `maestranza_llave_cuarentena`) → `unlocked:maestranza_control_cuarentena` | DOC-07 (orden de cierre); etiqueta del tablero | Control abierto |
| `maestranza_b5_cierre` | pasillo | **Secuencia de 3 palancas:** `ventilacion` → `rejas` → `cierre` (`required_flag=control_cuarentena`) | Diagrama rasgado en la pared («el cierre va al final»); Tomás confirma el orden completo | **Sello rojo.** Orden errado: vuelve a empezar, sin daño |
| `maestranza_b6_tomas` (opcional) | Tomás | Tablero de objetos (requiere `maestranza_suero`) | Ficha de Tomás; Leo junto a la camilla | Tomás dice el orden de las palancas (ahorra el tanteo), recompensa (`handroll`) y se abre el **atajo 1** (Tomás → hub, desde esta sala) |

**Ala C — sello verde** (`unlocked:maestranza_sello_verde`)
| ID | Sala | Mecánica | Pistas | Resultado / fallo |
|---|---|---|---|---|
| `maestranza_c1_incidencias` | taller | Contenedor (cajón de incidencias) → `maestranza_llave_taller` | DOC-04 (carpeta de incidencias); etiqueta del cajón | Llave |
| `maestranza_c2_componentes` | taller | Contenedor con llave (`maestranza_llave_taller`) → `maestranza_fusible_a` | Diagrama del tablero (circuito A); marca del cajón | Fusible A |
| `maestranza_c3_herramientas` | cuarto de herramientas | Contenedor → `manivela` + `maestranza_llave_panel` | Dibujo del mecanismo; etiqueta de mantenimiento | Piezas |
| `maestranza_c4_registro` | fosa | Contenedor (registro) → `eje_oxidado`; **combinar** `manivela`+`eje_oxidado` = `manija_reja` | Dibujo del mecanismo (cuarto); eje visible en el registro | Manija. Combinación inválida no consume |
| `maestranza_c5_reja` | fosa | Tablero de objetos (requiere `manija_reja`) → `unlocked:maestranza_reja_fosa`; contenedor `required_flag=reja_fosa` → `maestranza_fusible_b` | Marcas de circuito B en la fosa; DOC-04 | Fusible B |
| `maestranza_c6_tablero` | taller | Tablero de objetos (requiere fusible A **y** B) → `unlocked:maestranza_energia` | Diagrama del taller; marcas de circuito en la fosa | **Luz en toda la Maestranza** (efecto visible) |
| `maestranza_c7_panel` | fosa | Tablero de objetos (requiere `maestranza_llave_panel`, `required_flag=energia`) → `unlocked:maestranza_panel_fosa`; **secuencia de 2 palancas** `desvio` → `bloqueo` (`required_flag=panel_fosa`) | Señal del panel en el taller; etiqueta de la fosa | **Sello verde.** Sin energía: «El panel está muerto» |

**Hub y atajos**
- `maestranza_h1_fosa_atajo`: puerta de un solo lado fosa → hub (se abre desde la fosa; pistas: señal de salida en la fosa, compuerta vista desde el hub). `maestranza_h2_tomas_atajo`: Tomás → hub (se abre desde la sala de Tomás; no requiere ayudarlo, solo entrar).
- `maestranza_h3_sellos`: panel de sellos del hub (examinable, informa de cuántos sellos hay). Puesto sanitario abre con `unlocked:maestranza_dos_sellos`; portón de maniobras con `unlocked:maestranza_tres_sellos`.
- Ítem sin uso crítico: `fuse_10a` queda como recompensa opcional en el cuarto de herramientas (altillo); `maestranza_bateria_radio` es la recompensa de `a5`.

### 7-R. Pistas de Leo (N1 conducta no verbal, N2 ≤12 palabras, N3 solución solo con AYUDA)
| Sala | N1 | N2 | N3 (AYUDA) |
|---|---|---|---|
| `maestranza_acceso` | Mira la puerta lateral de la caseta y maúlla una vez. | «Rodea la barrera; la caseta tiene otra entrada.» | «Entra por la puerta lateral de la caseta y sigue hasta la garita de guardia.» |
| `maestranza_guardia` | Se sienta frente al tablero de llaves. | «Las llaves cuelgan donde se anotan las entregas.» | «Registra el tablero de llaves de la garita para obtener la llave de la oficina.» |
| `patio_herramientas` | Mira el archivador y luego los tres portones. | «Antes de elegir un portón, registra el archivador.» | «Registra el archivador para el mapa. Los portones A, B y C llevan a un sello cada uno; el orden da igual.» |
| `maestranza_oficina` | Mira el reloj detenido y luego el archivador. | «La hora del reloj sirve para la cerradura.» | «Abre el archivador con la llave de la oficina, introduce 0427 en el control y valida el parte con el sello.» |
| `maestranza_enfermeria` | Olfatea un casillero marcado y la puerta del armario. | «Dos muebles guardan lo útil: llaves y medicina.» | «Registra el casillero marcado (llave del control) y el armario (suero).» |
| `maestranza_vestuario` | Araña un casillero con una etiqueta. | «Busca el casillero con la etiqueta de rejilla.» | «Registra el casillero «REJILLA» para obtener la llave de la rejilla.» |
| `maestranza_pasillo_cuarentena` | Mira el panel de cierre y se aleja del vagón. | «El cierre se hace en el orden del diagrama.» | «Abre el control con la llave del control; acciona ventilación, rejas y cierre, en ese orden.» |
| `maestranza_cuarentena_tomas` | Se sienta junto a la camilla. | «Primero ayudémoslo; él sabe cómo se cierra el pasillo.» | «Usa el suero con Tomás; él te dirá el orden de las palancas del pasillo.» |
| `maestranza_taller` | Mira el tablero y el cajón cerrado. | «El tablero necesita dos fusibles, de dos circuitos.» | «Registra el cajón de incidencias (llave del taller); esa llave abre el cajón de componentes (fusible A).» |
| `maestranza_cuarto_herramientas` | Mira la caja del altillo. | «La manivela está incompleta; la pieza que falta está en la fosa.» | «Registra el contenedor para la manivela y la llave del panel; el eje oxidado está en la fosa.» |
| `maestranza_fosa` | Mira la reja y el panel de la pared. | «El eje oxidado completa la manivela.» | «Combina manivela y eje; úsala en la reja (fusible B); con la luz puesta, abre el panel y acciona desvío y bloqueo.» |
| `maestranza_puesto_sanitario` | Se echa junto a la camilla. | «Aquí podemos respirar un momento.» | «Habla con Paz para recibir la credencial; vuelve al hub cuando tengas el tercer sello.» |
| `patio_maniobras` | Se eriza y mira entre los vagones. | «Los vagones sirven de cobertura; no te quedes quieta.» | «Hiere al jefe con balas y con el entorno: palanca de desvío, vagón en pendiente y barril de combustible.» |

### 9-R. Enemigos (≈28 + jefe) — variedad y equilibrio
| Sala | Enemigos |
|---|---|
| Acceso | 1 `infected`, 1 `infected_soldier` tumbado |
| Guardia | 1 `infected_worker`, 1 `infected_pale` tumbado |
| Hub | 2 `infected` de pie, 1 `infected_worker` (despiertan por ruido) |
| Oficina | 1 `infected_worker`, 1 `infected_pale` tumbado |
| Enfermería | 1 `infected` , 1 `infected_pale` fingiendo, 1 cadáver |
| Vestuario | 1 `infected_fast`, 1 `infected_worker` |
| Pasillo de cuarentena | 1 `infected_heavy`, 2 `infected` (ninguno junto al vagón) |
| Cuarentena de Tomás | 1 cadáver (ninguno vivo) |
| Taller | 1 `infected_heavy` (resistente), 1 `infected_soldier`, 1 `infected_worker` |
| Cuarto de herramientas | 2 `infected` |
| Fosa | 2 `infected`, 1 `infected_fast`, 1 `infected_burnt` |
| Puesto sanitario | 0 (sala segura) |
| Patio de maniobras | el jefe + hasta 4 comunes que llegan en oleadas (máx. 6 vivos a la vez) |
La munición y las curaciones salen de los contenedores de las alas (Claude equilibra con los recursos que ya traen las siete salas existentes; no se duplica el total por más de +30 %).

### 14-R. Alcanzabilidad (A→B→C y C→B→A)
Entrada común: acceso → guardia → hub (sin objetos).
- **A (solo necesita lo de su ala):** `a1` (guardia) → `a2`/`a3` (oficina) → `a4` = azul. **B:** `b1`,`b2` (enfermería), `b3` (vestuario) → `b4`,`b5` (pasillo) = rojo; `b6` opcional. **C:** `c1`,`c2` (taller) → `c3` (cuarto) → `c4`,`c5` (fosa) → `c6` (taller, luz) → `c7` (fosa) = verde.
- Ningún paso de un ala usa objetos o banderas de otra; `a5` y los retrocesos (vestuario tras la luz, gabinete del pasillo con 2 sellos) son opcionales.
- Cualquier orden vale; con dos sellos cualesquiera se abre el puesto sanitario; con tres, el portón.
Las pruebas `tests/chapter4_test.gd` lo comprueban sin objetos previos.

---

## PARTE 2 ORIGINAL DE CHATGPT (referencia; donde contradice la revisión de arriba, manda la revisión)
**Diseño narrativo y de niveles.** Complemento de `docs/zonas/cap4_maestranza.md`, cuya parte 1 (secciones 1–5) se conserva sin cambios.
**Rama:** `chatgpt/P18-cap4-parte2`

## 6. Puzzles

Reglas comunes: dos pistas físicas por puzzle en ubicaciones distintas; no depender únicamente de diálogos. Las pistas deben ser legibles y el fallo debe dar feedback sin bloquear permanentemente la partida. Las alas A, B y C son independientes. No crear ítems que no estén en la sección 5 del documento base.

| ID | Sala / ala | Objetivo y solución | Pistas físicas (dos lugares) | Resultado / fallo |
|---|---|---|---|
| PZ-01 | `maestranza_oficina`, A | Ordenar el parte por hora y validarlo con `maestranza_sello_goma`. | Reloj detenido en la oficina; nota de turno en la guardia. | Sello azul; error: mensaje «orden incorrecto», se puede reintentar. |
| PZ-02 | `maestranza_guardia`, A | Abrir compartimento y obtener `maestranza_llave_oficina`. | Etiqueta de llave en el tablero de guardia; registro de entrega en escritorio. | Llave de oficina; error: compartimento no se abre. |
| PZ-03 | `maestranza_oficina`, A | Introducir código 0427 en el control administrativo. | Calendario de guardia; anotación de inventario en el archivador. | Habilita validar el parte; código incorrecto reinicia la entrada. |
| PZ-04 | `maestranza_enfermeria`, B | Ayudar a Tomás con `maestranza_suero` y `maestranza_llave_rejilla`. | Ficha médica en enfermería; etiqueta de rejilla en vestuario. | Tomás entrega pista opcional que ahorra un paso; uso incorrecto no consume el suero. |
| PZ-05 | `maestranza_taller`, C | Instalar `maestranza_fusible_a` y `maestranza_fusible_b` en sus circuitos. | Diagrama del tablero en taller; marcas de circuito en la fosa. | Energía restaurada; fusible mal colocado puede retirarse y reintentarse. |
| PZ-06 | `maestranza_fosa`, C | Combinar `manivela` + `eje_oxidado` para obtener `manija_reja`. | Dibujo de mecanismo en cuarto de herramientas; eje visible en registro de fosa. | Abre rejilla de mantenimiento; combinación inválida no consume piezas. |
| PZ-07 | `maestranza_enfermeria`, B | Encontrar `maestranza_llave_cuarentena`. | Inventario de armario; nota de cierre en pasillo de cuarentena. | Abre control de cuarentena; contenedor indica si falta registrar algo. |
| PZ-08 | `maestranza_cuarto_herramientas`, C | Encontrar `maestranza_llave_panel`. | Señal del panel en taller; etiqueta de mantenimiento en el contenedor. | Abre panel de fosa; llave no se consume. |
| PZ-09 | `maestranza_fosa` → hub | Accionar el pestillo del atajo desde la fosa. | Señal de salida en fosa; vista de la compuerta desde el patio. | Atajo unidireccional abierto; desde hub permanece cerrado. |
| PZ-10 | `maestranza_cuarentena_tomas` → hub | Abrir el atajo desde la sala de Tomás. | Marca de salida en la sala; aviso «pestillo interior» en el pasillo. | Atajo unidireccional abierto; no se puede abrir desde el hub. |
| PZ-11 | `patio_herramientas` | Abrir puesto sanitario con dos sellos cualesquiera. | Panel de sellos del hub; placa de acceso del puesto sanitario. | Activa `unlocked:maestranza_dos_sellos`; con menos de dos no abre. |
| PZ-12 | `patio_herramientas` | Abrir portón de maniobras con los tres sellos. | Panel de rutas del hub; señal del portón de maniobras. | Activa `unlocked:maestranza_tres_sellos`; sin los tres, portón cerrado. |

## 7. Comentarios de Leo N1 / N2 / N3

N1: primer registro de la sala. N2: tras inspeccionar o resolver algo. N3: cuando el jugador está en peligro o necesita orientación.

| Sala | N1 | N2 | N3 |
|---|---|---|---|
| `maestranza_acceso` | «La vía sigue hacia los talleres.» | «La garita puede servirnos de refugio.» | «No te quedes en medio de las vías.» |
| `maestranza_guardia` | «La radio está aquí. Alguien intenta comunicarse.» | «Paz está transmitiendo desde este sector.» | «Escóndete detrás del mostrador si se acercan.» |
| `patio_herramientas` | «Este patio conecta las tres alas.» | «El mapa marca los objetivos, no sus soluciones.» | «Retrocede al hub si necesitas reorganizarte.» |
| `maestranza_oficina` | «Aquí llevaban los registros administrativos.» | «El parte parece importante para el cierre.» | «Revisa el escritorio antes de salir.» |
| `maestranza_enfermeria` | «Todavía hay material médico.» | «Tomás necesita ayuda, si podemos encontrar lo necesario.» | «No dejes que te acorralen entre las camillas.» |
| `maestranza_vestuario` | «Los casilleros están cerrados o marcados.» | «Busca el casillero que tiene la etiqueta de rejilla.» | «Mantén libre la salida al pasillo.» |
| `maestranza_pasillo_cuarentena` | «El vagón tiene un precinto intacto.» | «La orden dice que no se abra.» | «No te detengas junto al vagón si vienen infectados.» |
| `maestranza_cuarentena_tomas` | «Aquí está Tomás.» | «Primero ayudémoslo; después vemos la salida.» | «Quédate cerca de él y mantén despejada la puerta.» |
| `maestranza_taller` | «El tablero controla la energía del recinto.» | «El esquema indica dos circuitos.» | «Ese infectado es resistente; no gastes munición a ciegas.» |
| `maestranza_cuarto_herramientas` | «Hay piezas y herramientas guardadas.» | «La manivela parece incompleta.» | «Mira el acceso al altillo antes de abandonar la sala.» |
| `maestranza_fosa` | «La pasarela está elevada, pero el suelo sigue a nivel cero.» | «El eje podría completar el mecanismo de la rejilla.» | «No te quedes entre los infectados y la escalera.» |
| `maestranza_puesto_sanitario` | «Aquí podemos respirar un momento.» | «Paz tiene información que necesitamos.» | «Esta sala es segura; recupera fuerzas antes de volver.» |
| `patio_maniobras` | «El portón nos lleva al patio de maniobras.» | «El jefe se mueve entre los vagones.» | «Usa la cobertura y espera una apertura para atacar.» |

## 8. Mapa de zona

Mapa conceptual, no coordenadas de construcción ni de cámara. La topología y los IDs de puertas son los de la sección 2 del documento base.

```text
maestranza_acceso — maestranza_guardia — patio_herramientas — maestranza_taller
                           |                     |                    |
                    maestranza_oficina    maestranza_enfermeria  cuarto_herramientas
                           |                     |                    |
                     (bucle Ala A)         vestuario — pasillo       maestranza_fosa
                                                 |                    |
                                       cuarentena_tomas —> HUB <——— atajo
                                                                  |
                                        tras 2 sellos: puesto_sanitario
                                        tras 3 sellos: patio_maniobras
```

Conexiones y condiciones:
- `maestranza_acceso` ↔ `maestranza_guardia`
- `maestranza_guardia` ↔ `patio_herramientas`
- `patio_herramientas` ↔ `maestranza_oficina`
- `maestranza_oficina` ↔ `maestranza_guardia`
- `patio_herramientas` ↔ `maestranza_enfermeria`
- `maestranza_enfermeria` ↔ `maestranza_vestuario`
- `maestranza_vestuario` ↔ `maestranza_pasillo_cuarentena`
- `maestranza_pasillo_cuarentena` ↔ `maestranza_enfermeria`
- Pasillo → `maestranza_cuarentena_tomas`: requiere `maestranza_llave_rejilla`
- `maestranza_cuarentena_tomas` → `patio_herramientas`: atajo unidireccional abierto desde Tomás
- `patio_herramientas` ↔ `maestranza_taller`
- `maestranza_taller` ↔ `maestranza_cuarto_herramientas`
- `maestranza_cuarto_herramientas` ↔ `maestranza_fosa`
- `maestranza_fosa` ↔ `maestranza_taller`
- `maestranza_fosa` → `patio_herramientas`: atajo unidireccional abierto desde la fosa
- Hub → puesto sanitario: `unlocked:maestranza_dos_sellos`
- Hub → patio de maniobras: `unlocked:maestranza_tres_sellos`

## 9. Enemigos y recursos

Máximo 5 infectados activos por sala principal; patio de maniobras máximo 6. No colocar enemigos dentro del vagón ni atacar a Leo.

| Sala | Enemigos | Recursos / entorno |
|---|---:|---|
| Acceso | 2 comunes | `ammo_9mm`, barrera ferroviaria |
| Guardia | 3 comunes | Llave de oficina, batería de radio, radio de Paz |
| Hub | 3 comunes iniciales | `map_maestranza`, `handroll`, mapa de rutas |
| Oficina | 3 comunes | Sello de goma, parte administrativo |
| Enfermería | 4 comunes | Suero, llave de control, `sushi` |
| Vestuario | 3 comunes | Llave de rejilla, `ammo_9mm` |
| Pasillo de cuarentena | 4 comunes | Registros y panel; vagón sellado |
| Cuarentena de Tomás | 1 común fuera de la zona de Tomás | Interacción opcional, pista |
| Taller | 4 comunes, uno resistente | Llave de cajón, fusible A, `ammo_shells` |
| Cuarto de herramientas | 3 comunes | Llave de panel, `manivela`, `ammo_rifle` |
| Fosa | 5 comunes máximo | Fusible B, `eje_oxidado`, panel |
| Puesto sanitario | 0 | Paz, `handroll`, `sushi` |
| Patio de maniobras | Hasta 6 comunes | Coberturas ferroviarias, `ammo_rifle`, `ammo_shells`, `ammo_9mm` |

Arena: el jefe es el encuentro principal; los vagones y el desvío son coberturas legibles. Tras vencerlo se activa la escena del aplauso una sola vez y se habilita el regreso.

## 10. Documentos nuevos

Texto exacto, según `docs/cap4_notas.md`. Ubicaciones:

### DOC-01 — Parte de guardia — Patio norte
**Ubicación:** `maestranza_guardia`, escritorio. **Sábado 13:55. Autor:** guardia.

> La figura apareció entre las vías del patio norte.
> No corrió. Se quedó quieto, mirando hacia la caseta.
> Le disparé tres veces con el fusil; no cayó, solo giró la cabeza.
> Cuando retrocedí, ya no estaba donde lo había visto.

### DOC-02 — Registro de enfermería — Turno anterior
**Ubicación:** `maestranza_enfermeria`, armario. **Sábado 14:10. Autor:** enfermera.

> En el turno anterior, una mujer se detuvo frente a la reja.
> No parpadeó; tarareaba una melodía que no reconocí.
> Los perros se echaron al suelo y dejaron de ladrar.
> La gata de la sala siguió junto a la puerta.

### DOC-03 — Declaración de paciente — Camilla 4
**Ubicación:** `maestranza_enfermeria`, camilla 4. **Sábado 14:25. Autor:** paciente.

> Por la vía de servicio camina una señora cuando cae la tarde.
> No corre. Los infectados se apartan antes de que llegue a la reja.
> Yo me quedé quieto hasta que dejó de tararear.
> No pienso volver a pasar por ese pasillo.

### DOC-04 — Parte de mantenimiento — Galpón de Buin
**Ubicación:** `maestranza_taller`, carpeta de incidencias. **Sábado 14:40. Autor:** técnico.

> Se recibió aviso de que el portón del galpón quedó fuera de las bisagras.
> Las astillas están orientadas hacia el patio; el marco cedió hacia afuera.
> El patrón de rotura apunta desde el interior hacia el patio.
> No hay marcas de herramienta en el lado exterior.
> No se pudo determinar quién salió ni cuándo.

### DOC-05 — Carta sin enviar — Operario de vía
**Ubicación:** `maestranza_vestuario`, casillero. **Sábado 14:55. Autor:** operario.

> Encontré una puerta de madera en el suelo, lejos del marco.
> El pestillo seguía sujeto, pero los tornillos estaban arrancados hacia el pasillo.
> No hay marcas de entrada desde el patio.
> Los perros no quisieron acercarse; una gata cruzó por encima sin detenerse.
> No le conté esto al encargado.

### DOC-06 — Transcripción de radio — Canal sanitario
**Ubicación:** `maestranza_guardia`, radio. **Sábado 15:20. Voz:** Paz.

> Paz: ¿Hay sobrevivientes en el sector norte? Repito: ¿hay sobrevivientes?
> No respondan si no están en un lugar seguro.
> Necesito saber cuántos pueden caminar y cuántos necesitan ayuda.
> La señal se corta antes de que llegue una respuesta.

### DOC-07 — Orden de cierre — Vagón del Centro de Nos
**Ubicación:** `maestranza_pasillo_cuarentena`, tablero. **Sábado 15:48. Autor:** administrativo.

> Precinto de puerta: intacto.
> Orden escrita: NO ABRIR. No se autoriza inspección del interior.
> La revisión exterior no registra golpes recientes ni daños en el sello.
> No se adjuntó autorización de apertura.

### DOC-08 — Informe de vigilancia — Pasillo de servicio
**Ubicación:** `maestranza_pasillo_cuarentena`, consola. **Sábado 16:12. Autor:** operador.

> La cámara captó una sombra alta al fondo del corredor.
> La figura no corrió cuando se encendió la alarma; se quedó esperando junto a la puerta.
> El registro de audio tiene tres golpes y después nada.
> No escribí un nombre porque no pude verla de frente.

## 11. Cámaras y aspecto

Intención visual; Claude decide posiciones y parámetros técnicos.

- Acceso: escala ferroviaria, pasarela visible y sensación de exposición.
- Guardia: encuadres cerrados; radio y escritorio como foco.
- Hub: vista de orientación que permita leer las tres alas y el mapa.
- Oficina: espacio administrativo estrecho; parte y teclado legibles.
- Enfermería: camillas y armarios; zona de Tomás cálida y segura.
- Vestuario: casilleros repetidos; el casillero relevante se distingue por etiqueta física.
- Pasillo: perspectiva larga hacia el vagón, siempre cerrado y sin vista interior.
- Cuarentena de Tomás: composición íntima, sin encuadre de susto.
- Taller: tablero como foco; restaurar energía cambia la iluminación ambiental.
- Cuarto de herramientas: encuadre que permita identificar piezas y contenedor.
- Fosa: borde y pasarela +2,2 m legibles; suelo a 0 m.
- Puesto sanitario: encuadre tranquilo y despejado para el reencuentro con Paz.
- Patio de maniobras: arena legible, coberturas y ruta de escape visibles.

Estilo: survival horror 2.5D, cámaras fijas, estética PS1, metal oxidado, señalética ferroviaria y luz de emergencia. No ocultar pistas esenciales en oscuridad excesiva.

## 12. Variante cooperativa

Dos acciones coordinadas por puzzle, sin alterar la solución:

- PZ-01: jugador 1 lee el parte y deduce el orden; jugador 2 valida el registro.
- PZ-02: jugador 1 revisa el tablero de llaves; jugador 2 registra el compartimento.
- PZ-03: jugador 1 localiza la hora; jugador 2 introduce el código.
- PZ-04: jugador 1 ayuda a Tomás con el suero; jugador 2 abre la rejilla.
- PZ-05: jugador 1 coloca el fusible A; jugador 2 coloca el fusible B y activa el tablero.
- PZ-06: jugador 1 combina las piezas; jugador 2 instala y gira la manija.
- PZ-07: jugador 1 revisa el inventario médico; jugador 2 obtiene la llave.
- PZ-08: jugador 1 lee las marcas del panel; jugador 2 abre el contenedor de la llave.
- PZ-09: jugador 1 acciona el pestillo en la fosa; jugador 2 verifica desde el hub.
- PZ-10: jugador 1 abre el atajo desde Tomás; jugador 2 confirma que no abre desde el hub.
- PZ-11: jugador 1 comprueba los sellos; jugador 2 entra al puesto cuando se activa la bandera.
- PZ-12: jugador 1 confirma los tres sellos; jugador 2 se prepara en el portón de maniobras.

## 13. Descripción de ítems nuevos

| ID | Nombre | Descripción |
|---|---|---|
| `maestranza_llave_oficina` | Llave de la oficina | Llave administrativa que abre el control de cierre de Ala A. |
| `maestranza_sello_goma` | Sello de goma del parte | Sello manual utilizado para validar el parte administrativo. |
| `maestranza_bateria_radio` | Batería de la radio de guardia | Batería que alimenta la radio desde la que transmite Paz. |
| `maestranza_llave_cuarentena` | Llave del control de cuarentena | Llave que abre el control necesario para registrar el cierre de Ala B. |
| `maestranza_suero` | Suero | Suero médico utilizado para ayudar a Tomás. |
| `maestranza_llave_rejilla` | Llave de la rejilla | Llave que abre el acceso a la sala de Tomás. |
| `maestranza_llave_taller` | Llave del cajón del taller | Llave que abre el cajón de servicio del taller. |
| `maestranza_llave_panel` | Llave del panel de mantenimiento | Llave que permite abrir el panel de mantenimiento de la fosa. |
| `maestranza_fusible_a` | Fusible de circuito A | Fusible destinado al circuito A del tablero. |
| `maestranza_fusible_b` | Fusible de circuito B | Fusible destinado al circuito B del tablero. |

No duplicar los ítems genéricos `fuse_10a`, `manivela`, `eje_oxidado`, `manija_reja`, `handroll`, `sushi`, `map_maestranza` ni los IDs de munición. La credencial del Centro de Nos y la cinta de Paz son entregas narrativas; no crear IDs de inventario sin aprobación.

## 14. Verificación de diseño

### Alcanzabilidad A → B → C
1. Acceso → guardia → hub.
2. Ala A: llave de oficina, sello de goma, validación; activa sello azul.
3. Hub → Ala B: llave de control, registro de cuarentena; activa sello rojo.
4. Hub → Ala C: fusibles y panel de mantenimiento; activa sello verde.
5. Con los tres sellos se abre el patio de maniobras.

### Alcanzabilidad C → B → A
1. Acceso → guardia → hub.
2. Ala C completa sin depender de otro sello; activa sello verde.
3. Ala B completa sin depender del azul; activa sello rojo.
4. Ala A completa; activa sello azul.
5. Con los tres sellos se abre el patio de maniobras.

### IDs y condiciones
- Usar solo los diez ítems nuevos de la sección 5 y los genéricos autorizados.
- No reutilizar `office_key`, `gate_key`, `engineer_key`, `signal_pin`, `signal_key`, `fuse_station_a`, `fuse_station_b` ni `radio_cell`.
- No renombrar puertas ni salas existentes.
- `unlocked:maestranza_dos_sellos`: cualquier par de sellos.
- `unlocked:maestranza_tres_sellos`: los tres sellos.
- Máximo 5 infectados en salas principales; máximo 6 en patio de maniobras.
- Altura libre mínima 2,4 m; acceso techo 5,2 m / pasarela +2,6 m; fosa suelo 0 m / pasarela +2,2 m / techo 6,2 m.
- No hay pisos hundidos en la fosa.

### Canon
- No incluir Rosa, Kiara, Nala ni «Skull».
- La mujer de pelo gris y chaqueta verde oliva permanece sin identidad ni rostro.
- El vagón del Centro de Nos no se abre ni se describe por dentro.
- No se explica el origen de la infección.
- Paz pregunta por sobrevivientes en general.
- Leo no recibe daño ni es atacada.
- La escena del aplauso se reproduce una sola vez.

### Conteo
- 12 salas principales + 1 arena.
- 3 alas independientes y 3 sellos.
- 12 puzzles; 8 documentos; 10 ítems nuevos.
- 2 atajos unidireccionales.
- 2 órdenes de alcanzabilidad verificadas.

**Estado:** borrador de diseño para revisión e integración. No sustituye ni modifica las secciones 1–5 del documento principal.

---

## IMPLEMENTACIÓN DE CLAUDE (2026-11-29)
Construido y probado (`tests/chapter4_test.gd` + auditoría de detalle + 9 pruebas del repositorio en verde). Generadores: `tools/level_gen/mz.py` (piezas comunes), un `.py` por sala, `data_maestranza.py` (ítems, documentos, puzzles), `zone_maestranza.py` (mapa de zona).
- **13 salas** en metros reales (tamaños y alturas de la tabla de §4; el patio de maniobras quedó en 22 × 16 por rendimiento) con **verticalidad en 9 salas**: pasarela del acceso (2,6 m), plataforma de la garita (1,5), balcón del hub (3,0), plataforma de la enfermería (1,8), pasarela técnica del pasillo (1,6), entrepiso del taller (2,8), altillo del cuarto (1,5), pasarela de la fosa (2,2) y balcón del puesto sanitario (1,8). La oficina y la sala de Tomás son en L, sin piso elevado (un escalón de 1 m no aportaba).
- **Puzzles:** los de la «Revisión de Claude» (A1–A5, B1–B8, C1–C8, atajos y contador de sellos). Las cintas 2 y 3 de Paz están en la enfermería y el puesto sanitario; la 1 suena (se lee) al instalar la batería en la radio de la guardia (retroceso tras el sello azul).
- **Luz:** cada sala tiene una luz de emergencia tenue; `unlocked:maestranza_energia` (tablero del taller) enciende una luz de red en todas.
- **Cambios respecto al diseño:** la cabeza libre del acceso se resolvió con techo 5,2 m; la fosa tiene el suelo a 0 m (pasarela a 2,2 m); se quitaron las vallas del pasillo de cuarentena que cortaban el paso; el texto de fin de capítulo dice «El del patio cayó» (nadie dice «Skull»).
- **Hecho (2026-12-08):** palanca de desvío (`DesvioLever`, 28 de daño) y barril de combustible (`FuelBarrel`, 32), una vez cada uno, vía `boss_hazard.gd` y el grupo `cap4_boss`. **Pendiente:** figura de Tomás.
