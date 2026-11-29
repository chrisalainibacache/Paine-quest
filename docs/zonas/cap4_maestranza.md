# P18 — Capítulo 4 «La Maestranza»
**Diseño narrativo y de niveles.** Documento para revisión e implementación de Claude.  
**Canon:** `docs/GUION_FINAL.md` §1, §2 y §4; `docs/GUION.md` §7; documentos de `cap4_notas.md` y `cap4_dialogos.md`.  
**Referencia de formato:** `docs/zonas/cap3_buin.md`, aprobado con notas de implementación.

> **Estado del archivo (2026-11-29):** PARTE 1 (secciones 1–5), escrita por ChatGPT y **corregida por Claude** (ítems propios del capítulo,
> atajos válidos, alturas, banderas derivadas). La PARTE 2 (secciones 6 en adelante) la escribe ChatGPT y se añade a continuación.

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
<!-- PARTE 2 (secciones 6 en adelante) la añade ChatGPT: puzzles, pistas de Leo, mapa de zona, enemigos y recursos, documentos, cámaras/aspecto, variante cooperativa, descripción de ítems nuevos, checklist y verificación. -->
