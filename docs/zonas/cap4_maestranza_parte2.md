# P18 — Capítulo 4 «La Maestranza» (parte 2 de 2)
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
