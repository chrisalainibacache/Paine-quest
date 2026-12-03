# Inventario de puzzles (generado con tools/puzzle_inventory.py)

Cada fila: sala · nodo · tipo · solución · qué desbloquea · textos que ve el jugador. Úsalo para revisar si cada puzzle tiene sentido, si la pista llega ANTES de necesitarla y si la recompensa es coherente con el lugar.

## Capítulo 1 — Estación Paine

### cabina_senales

- **SignalToolbox** — CONTENEDOR/REGISTRO · puzzle `station_signal_toolbox` · contiene ("ammo_9mm")
- **ServiceBulbLight** — cerrojo/ítem · requiere "unlocked:station_power"

### oficina_jefe

- **StaffWardrobe** — CONTENEDOR/REGISTRO · puzzle `station_office_coat` · contiene ("handroll")
- **Archive** — CONTENEDOR/REGISTRO · puzzle `station_office_shelf` · contiene ("map_station")
- **ChiefDeskDrawer** — CONTENEDOR/REGISTRO · puzzle `station_office_archive` · contiene ("fuse_station_b")

### sala_maquinas

- **FuseBoard** — CAJA DE FUSIBLES · pide ("fuse_station_a", "fuse_station_b") · puzzle `station_fuses` · da "station_power"
    - solved_text: "Los dos fusibles encajan. Bajo el interruptor: el tablero zumba y se encienden los focos de servicio."
    - missing_text: "Dos portafusibles vacíos. Placa: “Señales — 2 × 10 A”."
- **MachineCache** — CONTENEDOR/REGISTRO · puzzle `station_machine_cache` · requiere "unlocked:station_power" · contiene ("ammo_9mm")
    - locked_text: "La caja del transformador tiene chapa eléctrica. Sin energía no suelta."
- **ServiceBulbLight** — cerrojo/ítem · requiere "unlocked:station_power"

### south_platform

- **TrackExit** — cerrojo/ítem · requiere ("unlocked:station_power") · llave gate_key
    - locked_text: "Una reja con cadena nueva y un candado cierra la rampa a la vía. Raúl escribió dónde dejó la llave."
    - blocked_text: "La pluma del paso está abajo y trabada: sin energía, el motor no responde."
- **ServiceBulbLight** — cerrojo/ítem · requiere "unlocked:station_power"

### storeroom

- **TableDrawer** — CONTENEDOR/REGISTRO · puzzle `station_gate_locker` · contiene ("gate_key", "fuse_station_a")

### ticket_office

- **SafeCode** — CERRADURA DE CÓDIGO · código "0712" · puzzle `station_safe` · da "station_safe"
    - solved_text: "La caja fuerte se abre. Adentro hay una pistola vieja y balas."
- **SafeContents** — CERRADURA DE CÓDIGO · código "0712" · puzzle `station_safe` · requiere "puzzle:station_safe:code_solved" · contiene ("mauser", "ammo_9mm")
    - locked_text: "La caja fuerte está cerrada con clave."

## Capítulo 2 — Las vías

### convoy_side

- **ToUnderpass** — cerrojo/ítem · llave engineer_key
    - locked_text: "La reja del paso bajo nivel. Tiene un candado de EFE."

### derailed_train

- **LostLuggage** — CONTENEDOR/REGISTRO · puzzle `cap2_hub_locker` · contiene ("map_tracks")
    - prompt: "ABRIR MALETA"

### galpon_carga

- **CargoStock** — CONTENEDOR/REGISTRO · puzzle `cap2_cargo_stock` · contiene ("ammo_shells", "ammo_9mm")

### sala_locomotora

- **FuelSequence** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves`
- **Valve1** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves` · da "tracks_fire_out"
    - solved_text: "La última válvula cierra. Afuera, el rugido del fuego baja hasta un crepitar."
- **Valve2** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves` · da "tracks_fire_out"
    - solved_text: "La última válvula cierra. Afuera, el rugido del fuego baja hasta un crepitar."
- **Valve3** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves` · da "tracks_fire_out"
    - solved_text: "La última válvula cierra. Afuera, el rugido del fuego baja hasta un crepitar."
- **ToolCompartment** — CONTENEDOR/REGISTRO · puzzle `cap2_loco_cache` · requiere "unlocked:tracks_fire_out" · contiene ("ammo_9mm", "handroll")
    - locked_text: "El compartimento está pegado a la cañería. Con el combustible ardiendo, no lo toco."

### switch_house

- **PowerLight** — cerrojo/ítem · requiere "unlocked:tracks_fire_out"

### wagon_interior

- **ToolCaseCode** — CERRADURA DE CÓDIGO · código "16008" · puzzle `cap2_code_0648` · da "tool_case"
    - solved_text: "Clic. El estuche del conductor se abre."
- **ToolCase** — CONTENEDOR/REGISTRO · puzzle `cap2_tool_case` · requiere "puzzle:cap2_code_0648:code_solved" · contiene ("engineer_key", "ammo_shells", "handroll")

## Capítulo 3 — Buin

### canal_riego

- **CanalSequence** — SECUENCIA DE PALANCAS · orden ("compuerta", "desague") · puzzle `buin_canal_levers`
- **GateLever** — SECUENCIA DE PALANCAS · orden ("compuerta", "desague") · puzzle `buin_canal_levers` · da "buin_canal"
    - solved_text: "El agua baja con un gorgoteo. La puerta de la caseta queda a la vista."
- **DrainLever** — SECUENCIA DE PALANCAS · orden ("compuerta", "desague") · puzzle `buin_canal_levers` · da "buin_canal"
    - solved_text: "El agua baja con un gorgoteo. La puerta de la caseta queda a la vista."

### caseta_bomba

- **BatteryCabinet** — CONTENEDOR/REGISTRO · puzzle `buin_pump_cabinet` · contiene ("radio_cell")

### checkpoint

- **ControlFolder** — CERRADURA DE CÓDIGO · código "2100" · puzzle `buin_control_code` · da "buin_control_clear"
    - solved_text: "La caja de mando se abre. Afuera, el motor de la barrera zumba y el brazo sube. Adentro hay una libreta: “CANAL SANITARIO — 4”. Al fondo de la carpa, el candado del ARMERO hace clic."
- **SupplyLocker** — CONTENEDOR/REGISTRO · puzzle `buin_control_cache` · requiere "unlocked:buin_control_clear" · contiene ("assault_rifle", "ammo_rifle")
    - locked_text: "El candado del armero sigue cerrado. La orden del día debe decir con qué se abre."

### patio_cosecha

- **HarvestCrate** — CONTENEDOR/REGISTRO · puzzle `buin_patio_cache` · contiene ("ammo_shells", "handroll", "ammo_9mm")

### shed

- **RadioSocket** — CAJA DE FUSIBLES · pide ("radio_cell") · puzzle `buin_radio_socket` · da "buin_radio_power"
    - prompt: "INSTALAR BATERÍA"
    - solved_text: "La batería encaja. El indicador de la radio se enciende, verde y estable."
    - missing_text: "La tapa de la radio tiene dos contactos vacíos y una etiqueta: 12 V. Falta la batería."

### station

- **AttendanceCabinet** — CONTENEDOR/REGISTRO · puzzle `buin_station_map` · contiene ("map_buin")

### vineyard

- **ToShed** — cerrojo/ítem · llave shed_key
    - prompt: "ABRIR"
    - locked_text: "El portón del galpón. Candado grande y cadena nueva."

### warehouse

- **TractorCompartment** — CONTENEDOR/REGISTRO · puzzle `buin_tractor_cache` · contiene ("shed_key")
    - prompt: "ABRIR CAJA DEL TRACTOR"

## Capítulo 4 — Maestranza

### maestranza_acceso

- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_cuarentena_tomas

- **TomasCare** — CAJA DE FUSIBLES · pide ("maestranza_suero") · puzzle `maestranza_b6_tomas` · da "maestranza_tomas_ayudado"
    - prompt: "AYUDAR A TOMÁS"
    - solved_text: "Le pones el suero. Tomás abre los ojos.\nTomás respira mejor. «Gracias… Mi papá cuidaba la garita y me dejó su llave del armero. Toma. Hay un rifle con mira. No dejes que esas cosas se te acerquen.»\nTomás: La gata se quedó conmigo toda la noche."
    - missing_text: "Tomás tiembla de fiebre en la camilla. Necesita suero y aquí no hay."
- **TomasGift** — CONTENEDOR/REGISTRO · puzzle `maestranza_b8_tomas_premio` · requiere "unlocked:maestranza_tomas_ayudado" · contiene ("maestranza_llave_armero", "handroll")
    - locked_text: "Es la mesita de Tomás. Antes de revolver sus cosas, hay que ayudarlo."
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_cuarto_herramientas

- **ToolChest** — CONTENEDOR/REGISTRO · puzzle `maestranza_c3_herramientas` · contiene ("ammo_shells")
- **AtticBox** — CONTENEDOR/REGISTRO · puzzle `maestranza_c8_altillo` · contiene ("handroll", "ammo_rifle")
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_enfermeria

- **MedCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_b2_armario` · contiene ("maestranza_suero")
- **MarkedLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_b1_casillero` · contiene ("maestranza_llave_cuarentena")
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_fosa

- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_guardia

- **Doormaestranza_oficina** — cerrojo/ítem · llave maestranza_llave_oficina
    - prompt: "ENTRAR"
    - locked_text: "La puerta de Administración está cerrada con llave. La de la oficina debe colgar del tablero de llaves de esta garita."
- **KeyBoard** — CONTENEDOR/REGISTRO · puzzle `maestranza_a1_llaves` · contiene ("maestranza_llave_oficina")
- **RadioInstall** — CAJA DE FUSIBLES · pide ("maestranza_bateria_radio") · puzzle `maestranza_a5_radio` · da "maestranza_radio"
    - prompt: "INSTALAR BATERÍA"
    - solved_text: "La batería encaja. La radio cobra vida y se oye una grabación guardada."
    - missing_text: "La radio tiene una etiqueta: 12 V. Le falta la batería."
- **PazTape1** — cerrojo/ítem · requiere "unlocked:maestranza_radio"
    - locked_text: "La radio no tiene energía: no hay nada que escuchar."
- **RadioCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_a5_gabinete` · contiene ("maestranza_bateria_radio", "handroll", "ammo_9mm") · llave maestranza_llave_oficina
- **GuardArmory** — CONTENEDOR/REGISTRO · puzzle `maestranza_a7_armero` · contiene ("sniper_rifle", "ammo_rifle") · llave maestranza_llave_armero
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_oficina

- **AdminControl** — CERRADURA DE CÓDIGO · código "0427" · puzzle `maestranza_a3_control` · da "maestranza_sello_azul"
    - solved_text: "El control acepta la hora: 04:27. Se abre una gaveta. Adentro está el timbre de la administración y una hoja que ya trae el SELLO AZUL estampado. La guardas."
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_pasillo_cuarentena

- **Doormaestranza_cuarentena_tomas** — cerrojo/ítem · llave maestranza_llave_rejilla
    - prompt: "ABRIR"
    - locked_text: "La rejilla de servicio está cerrada con llave."
- **QuarantineControl** — CAJA DE FUSIBLES · pide ("maestranza_llave_cuarentena") · puzzle `maestranza_b4_control` · da "maestranza_sello_rojo"
    - prompt: "ABRIR CONTROL"
    - solved_text: "La llave de cinta amarilla gira. El panel de cuarentena se enciende en rojo y escupe una ficha de liberación: SELLO ROJO. Detrás del vidrio, alguien golpea despacio."
    - missing_text: "El control de cuarentena tiene un cerrojo con una cinta amarilla. Falta la llave."
- **SecurityCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_b7_gabinete` · requiere "unlocked:maestranza_dos_sellos" · contiene ("ammo_rifle", "handroll")
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_puesto_sanitario

- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_taller

- **MainBoard** — CAJA DE FUSIBLES · pide ("maestranza_fusible_a") · puzzle `maestranza_c6_tablero` · da "maestranza_sello_verde"
    - prompt: "INSTALAR FUSIBLE"
    - solved_text: "El fusible entra con un chasquido. Las luces del taller parpadean y la impresora del tablero saca la autorización de patio: SELLO VERDE."
    - missing_text: "El tablero tiene un portafusible vacío. Falta el fusible: debe estar en el cajón de componentes del taller."
- **IncidentDrawer** — CONTENEDOR/REGISTRO · puzzle `maestranza_c1_incidencias` · contiene ("ammo_9mm")
- **ComponentDrawer** — CONTENEDOR/REGISTRO · puzzle `maestranza_c2_componentes` · contiene ("maestranza_fusible_a")
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### maestranza_vestuario

- **RejillaLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_b3_rejilla` · contiene ("maestranza_llave_rejilla")
- **LightLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_v1_casillero_luz` · contiene ("ammo_shells", "handroll")
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### patio_herramientas

- **Doormaestranza_oficina** — cerrojo/ítem · llave maestranza_llave_oficina
    - prompt: "ENTRAR"
    - locked_text: "Administración está cerrada con llave. La de la oficina debe colgar del tablero de llaves de la garita."
- **MapCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_h0_archivador` · contiene ("map_maestranza")
- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

### patio_maniobras

- **PowerLamp** — cerrojo/ítem · requiere "unlocked:maestranza_sello_verde"

## Capítulo 5 — Centro de Nos

### nos_anden_vagon

- **Seal** — CONTENEDOR/REGISTRO · puzzle `nos_c4_vagon` · requiere "unlocked:nos_precinto_vagon" · contiene ("nos_muestra_vagon", "bazooka", "ammo_rockets")
    - prompt: "ROMPER PRECINTO"
    - locked_text: "El precinto está enclavado. Desde el control se libera."

### nos_archivo

- **DrawerLock** — CERRADURA DE CÓDIGO · código "1708" · puzzle `nos_a2_codigo_fechas` · da "nos_archivo_cajon"
    - solved_text: "El pestillo se retrae. El cajón de custodia está abierto."
- **CustodyDrawer** — CONTENEDOR/REGISTRO · puzzle `nos_a2_cajon_custodia` · requiere "unlocked:nos_archivo_cajon" · contiene ("nos_llave_paso_investigacion")
    - locked_text: "El cajón de custodia tiene cerradura numérica."
- **Seat15** — cerrojo/ítem · requiere "unlocked:nos_archivo_cajon"
    - locked_text: "El cajón de custodia está cerrado con código."

### nos_atrio

- **CintaFinalPaz** — cerrojo/ítem · requiere "unlocked:nos_tres_llaves"
    - locked_text: "Paz tiene una grabadora en la mano. La guarda cuando me ve."
- **MapCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_h0_mapa` · contiene ("map_nos")
- **KeysPanel** — CAJA DE FUSIBLES · pide ("nos_llave_paso_investigacion", "nos_llave_paso_atencion", "nos_llave_paso_contencion") · puzzle `nos_h1_panel_tres_llaves` · da "nos_tres_llaves"
    - prompt: "INSTALAR LLAVES"
    - solved_text: "Los tres circuitos están autorizados. Preaislamiento queda habilitado."
    - missing_text: "Tres alojamientos: INVESTIGACIÓN, ATENCIÓN y CONTENCIÓN. Faltan llaves de paso."

### nos_camara_fria

- **ThermalCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_b3_armario_termico` · contiene ("nos_llave_paso_atencion") · llave nos_llave_frio

### nos_celdas

- **ControlConsole** — CONTENEDOR/REGISTRO · puzzle `nos_c1_celda` · contiene ("nos_llave_celda")
- **ObservationBox** — CONTENEDOR/REGISTRO · puzzle `nos_c_retroceso` · contiene ("ammo_rifle")

### nos_control_contencion

- **ModuleCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_c2_armario_modulos` · contiene ("nos_llave_paso_contencion") · llave nos_llave_celda
- **InterlockSequence** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento`
- **LeverLiberar** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento` · da "nos_precinto_vagon"
    - solved_text: "Un golpe sordo recorre el edificio. En el andén, el precinto del vagón se suelta."
    - blocked_text: "La palanca no se mueve. Falta algo antes."
- **LeverAislar** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento` · da "nos_precinto_vagon"
    - solved_text: "Un golpe sordo recorre el edificio. En el andén, el precinto del vagón se suelta."
    - blocked_text: "La palanca no se mueve. Falta algo antes."
- **LeverConfirmar** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento` · da "nos_precinto_vagon"
    - solved_text: "Un golpe sordo recorre el edificio. En el andén, el precinto del vagón se suelta."
    - blocked_text: "La palanca no se mueve. Falta algo antes."

### nos_enfermeria

- **Doornos_camara_fria** — cerrojo/ítem · llave nos_llave_frio
    - prompt: "ENTRAR"
    - locked_text: "La puerta de la cámara frigorífica está cerrada con llave."
- **ColdLocker** — CONTENEDOR/REGISTRO · puzzle `nos_b1_casillero` · contiene ("nos_llave_frio")
- **ReceptionDesk** — CONTENEDOR/REGISTRO · puzzle `nos_b_retroceso` · contiene ("ammo_shells")

### nos_laboratorio_humedo

- **Doornos_archivo** — cerrojo/ítem · llave nos_llave_archivo
    - prompt: "ENTRAR"
    - locked_text: "La puerta del archivo clínico está cerrada con llave."
- **KeyBoard** — CONTENEDOR/REGISTRO · puzzle `nos_a1_tablero_llaves` · contiene ("nos_llave_archivo")
- **ReagentCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a_reactivos` · contiene ("ammo_9mm", "handroll")

### nos_mortuorio

- **Doornos_camara_fria** — cerrojo/ítem · llave nos_llave_frio
    - prompt: "ENTRAR"
    - locked_text: "La puerta de la cámara frigorífica está cerrada con llave."

### nos_preaislamiento

- **EmergencyCart** — CONTENEDOR/REGISTRO · puzzle `nos_p_carro` · contiene ("ammo_9mm", "ammo_shells", "ammo_rifle", "ammo_rockets", "handroll", "sushi")
    - prompt: "REGISTRAR CARRO"

### nos_quirofano

- **Doornos_camara_fria** — cerrojo/ítem · llave nos_llave_frio
    - prompt: "ENTRAR"
    - locked_text: "La puerta de la cámara frigorífica está cerrada con llave."
- **InstrumentTray** — CONTENEDOR/REGISTRO · puzzle `nos_b2_instrumental` · contiene ("handroll")

### nos_sala_muestras

- **CalibrationCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a_sushi` · contiene ("sushi")

## Documentos y notas que dan pistas (título → inicio del texto)

- `buin_control_register` — Registro del control: CONTROL SANITARIO BUIN. Caja de mando (barrera y radio): la clave es la hora de la orden del día vigente, en cuatro cifras. La libreta de frecuencias queda adentro. No dejar la radio del galpón sin batería. — Control mil
- `buin_harvest_manifest` — Manifiesto de cosecha: VIÑA SANTA ROSA — Carga de vendimia. Las cajas de cosecha quedan en la plataforma. La puerta chica del galpón tiene pestillo por este lado: no trancarla, que es la salida de los temporeros.
- `buin_irrigation_plan` — Plano del riego: CANAL DE RIEGO — Para bajar el nivel: primero se cierra la COMPUERTA de entrada y después se abre el DESAGÜE. Al revés, el canal se rebalsa sobre la caseta de bombas. — Mantención
- `buin_pump_log` — Bitácora de bomba: Bitácora de la bomba. 3 de abril: retorno cerrado, bomba detenida. Saqué la batería de la radio del fundo y la guardé en el gabinete, para que no la roben. Si el canal se llena, la caseta no se puede pisar. — Don Iván.
- `buin_radio_battery_note` — Etiqueta de batería: RADIO DE ENLACE — Batería de servicio 12 V. Prestada al arranque de la bomba. Devolver a la radio del galpón de la viña. Revisar polaridad. — Comunicaciones
- `buin_vineyard_shift_note` — Nota del turno de viña: Sábado, 6:35. La puerta chica del galpón se abre desde el patio de cosecha. La pasarela baja al canal por una trampilla que solo se abre desde arriba.
- `cargo_manifest` — Manifiesto de carga: D-16008 / CARGA DE SERVICIO. Munición de servicio para el destacamento de Buin y cartuchos de caza decomisados.
- `conductor_log` — Planilla del conductor: Servicio 6:30 Paine – Alameda. Tren D-16008, maquinista Jorge Muñoz. Pasajeros a bordo: 212.  6:41 — Incidente en el coche 3: un pasajero muerde a otro. Pido apoyo de carabineros en Buin.  6:44 — Ya son cuatro. Cierr
- `engineer_note` — Nota del maquinista: Si alguien llega hasta la casa de cambios: no vuelvan al tren.  Metí el tren al desvío a propósito. Si llegaba a Alameda con el coche 3 así, ya no lo paraba nadie.  Por la vía hacia el norte se llega a Santiago camin
- `evacuee_list` — Lista del tren sanitario: TREN SANITARIO — SALIDA 4:10 (sábado)  Cifuentes, Raúl — Paine — mordido (brazo) Pizarro, Ana — Buin — fiebre — NO SE PRESENTÓ Muñoz, Tomás (7 años) — Buin — mordido Soto, Rodrigo — EJÉRCITO — mordido (mano)
- `loco_fuel_plate` — Placa de servicio: PLACA DE SERVICIO — CORTE DE COMBUSTIBLE. En caso de incendio, cerrar en este orden: 2 (alimentación), 3 (retorno), 1 (purga). Cerrar la purga antes provoca contrafuego. — FF.CC. del Estado.
- `maestranza_closure_order` — Orden de cierre — Vagón del Centro de Nos: SÁBADO — 15:48  Precinto de puerta: intacto. Orden escrita: NO ABRIR. No se autoriza inspección del interior. La revisión exterior no registra golpes recientes ni daños en el sello. No se adjuntó autorización de ape
- `maestranza_gate_order` — Orden de bloqueo — Portón de maniobras: ORDEN DE BLOQUEO — PORTÓN DEL PATIO DE MANIOBRAS Sábado, 16:35.  Por razones de seguridad, el acceso al patio de maniobras permanecerá bloqueado hasta completar la validación de los tres sellos de la Maestranza:  • 
- `maestranza_guard_part` — Parte de guardia — Patio norte: SÁBADO — 13:55  La figura apareció entre las vías del patio norte. No corrió. Se quedó quieto, mirando hacia la caseta. Le disparé tres veces con el fusil; no cayó, solo giró la cabeza. Cuando retrocedí, ya no estab
- `maestranza_jorge_diary_2` — Diario de Jorge — Parte II: Jueves, 13:35. El desvío del patio no quedó como lo dejamos. Las palancas de la fosa amanecieron cortadas con esmeril, a ras del fierro. Nadie de mantenimiento fue. Dejé el aviso en la caseta, pero dudo que lo lean: ahor
- `maestranza_maintenance_report` — Parte de mantenimiento — Galpón de Buin: SÁBADO — 14:40 (hora de recepción del informe)  Se recibió aviso de que el portón del galpón quedó fuera de las bisagras. Las astillas están orientadas hacia el patio; el marco cedió hacia afuera. El patrón de rotura
- `maestranza_nursing_log` — Registro de enfermería — Turno anterior: SÁBADO — 14:10 (copia de un registro del turno anterior)  En el turno anterior, una mujer se detuvo frente a la reja. No parpadeó; tarareaba una melodía que no reconocí. Los perros se echaron al suelo y dejaron de la
- `maestranza_patient_statement` — Declaración de paciente — Camilla 4: SÁBADO — 14:25  Por la vía de servicio camina una señora cuando cae la tarde. No corre. Los infectados se apartan antes de que llegue a la reja. Yo me quedé quieto hasta que dejó de tararear. No pienso volver a pasa
- `maestranza_paz_tape_1` — Grabación de Paz (1): Sábado, 14:30. Grabación de radio.  Estoy dejando este mensaje por si alguien consigue escuchar la frecuencia. Llevo horas intentando mantener contacto con los sectores cercanos. Si están heridos, busquen un lugar prot
- `maestranza_paz_tape_2` — Grabación de Paz (2): Sábado, 15:05. Grabación de radio.  La enfermería sigue en pie, aunque ya no queda mucho material. He tenido que atender a personas que llegaron sin poder explicar qué les pasó. Hay un niño bajo observación. Su estado 
- `maestranza_paz_tape_3` — Grabación de Paz (3): Sábado, 16:10. Grabación de radio.  No sé cuánto tiempo más va a durar esta batería. La gente dejó de responder y el ruido de fondo no me permite distinguir las señales. He preparado el puesto sanitario para recibir a 
- `maestranza_radio_transcript` — Transcripción de radio — Canal sanitario: SÁBADO — 15:20  Paz: ¿Hay sobrevivientes en el sector norte? Repito: ¿hay sobrevivientes? No respondan si no están en un lugar seguro. Necesito saber cuántos pueden caminar y cuántos necesitan ayuda. La señal se cor
- `maestranza_surveillance_report` — Informe de vigilancia — Pasillo de servicio: SÁBADO — 16:12  La cámara captó una sombra alta al fondo del corredor. La figura no corrió cuando se encendió la alarma; se quedó esperando junto a la puerta. El registro de audio tiene tres golpes y después nada. N
- `maestranza_tomas_file` — Ficha médica — Tomás Muñoz: FICHA CLÍNICA — Sábado, 14:05.  Paciente: Tomás Muñoz. Edad: 7 años. Procedencia: Buin. Ingreso: traslado desde el tren sanitario. Presenta mordedura. Evolución: sin transformación observada. Fiebre estable durante l
- `maestranza_worker_letter` — Carta sin enviar — Operario de vía: SÁBADO — 14:55  Encontré una puerta de madera en el suelo, lejos del marco. El pestillo seguía sujeto, pero los tornillos estaban arrancados hacia el pasillo. No hay marcas de entrada desde el patio. Los perros no q
- `maestranza_worker_testimony` — Testimonio de un operario: Testimonio de un operario (anotado por Paz, sábado 15:40). «La vi al fondo, detrás del vidrio. Pelo gris recogido, chaqueta verde oliva. No parecía perdida: miraba como si esperara a alguien. Cuando el infectado salió, s
- `maestranza_yard_plan` — Plano del patio de la Maestranza: PLANO GENERAL — PATIO DE LA MAESTRANZA  • Acceso norte: entrada desde la vía principal y caseta de guardia. • Sector administrativo: oficina y dependencias de registro. • Sector sanitario: enfermería, vestuario y pas
- `military_order` — Orden del día — Control Buin: EJÉRCITO DE CHILE — CONTROL SANITARIO BUIN Viernes, 21:00.  Toda persona que venga de Paine se considera EXPUESTA.  Los mordidos se suben al tren sanitario y se trasladan a la Maestranza de San Bernardo. No se infor
- `nos_asiento15_registro` — Registro del asiento 15: REGISTRO DE INCIDENTE — PERSONAL Jueves, 22:40.  Técnico responsable: Dr. Elías Nos-Vidal. Incidente en laboratorio: mordedura en la mano derecha durante manipulación de una muestra. La lesión fue lavada y cubierta. 
- `nos_cinta_final_paz` — Cinta final de Paz: Sábado, 19:32. Grabación.  Isabella, si llegaste hasta aquí, ya viste lo que yo no quise mirar. Sabía que existía el tren. Sabía que había un vagón cerrado. No sabía qué llevaba. Te dije que subieras con Leo porque cr
- `nos_diagrama_transferencia` — Protocolo de liberación del vagón: PROTOCOLO DE LIBERACIÓN DEL VAGÓN DE TRASLADO.  1) AISLAR la línea de contención. 2) LIBERAR el precinto magnético. 3) CONFIRMAR en consola.  Fuera de este orden, el precinto vuelve a cerrarse. Material de escolta 
- `nos_ficha_fecha_1` — Ficha de ingreso 17/08: FICHA DE INGRESO  Fecha de ingreso: 17/08. Recepción: unidad de observación. Derivación: laboratorio húmedo. Registrar día y mes para localizar el expediente.
- `nos_ficha_fecha_2` — Ficha de traslado 04/11: FICHA DE TRASLADO  Fecha de traslado: 04/11. Destino: observación interna. El número de traslado no reemplaza la fecha de ingreso. Para el cajón de custodia se solicita día y mes de ingreso.
- `nos_lista_guardados` — Lista de los guardados: REGISTRO DE OBSERVACIÓN — ESTADO: GUARDADO Sábado, 18:42.  R-04 | guardado | Sin respuesta a estímulos verbales. R-07 | guardado | Permanece estable mientras continúa el ciclo anterior. R-11 | guardado | No traslada
- `nos_notas_turno` — Notas de turno: Pizarra de turno — sábado.  17:55 — La cámara volvió a marcar presión aunque nadie abrió la compuerta. 18:26 — La instrucción sigue siendo la misma: estudiar algo que ya estaba aquí. No buscar una explicación fuera de
- `nos_orden_traslado_vagon` — Orden de traslado: ORDEN DE TRASLADO — COCHE DE SERVICIO Viernes, 05:58.  El contenedor de muestra viaja bajo sello independiente. No abrir el vagón en andén ni durante el trayecto. El receptor autorizado debe abandonar el coche antes 
- `nos_plano_centro` — Plano del Centro de Nos: CENTRO DE NOS — PLANO DE EVACUACIÓN  A — Investigación: Laboratorio húmedo / Archivo clínico / Sala de muestras. B — Atención: Enfermería / Quirófano / Mortuorio / Cámara frigorífica. C — Contención: Celdas / Control
- `nos_registro_rosa` — Registro de personal (audio): Registro de personal: Rosa C. — Boletería de Paine. Último turno confirmado: viernes, 23:00. El archivo la clasifica como «sujeto con vínculo directo». La infección no avanzó. Esperó.
- `passenger_ticket` — Boleto con un mensaje: Boleto Paine – Alameda, 6:30. Coche 3, asiento 14.  Atrás, escrito con lápiz:  «El caballero del asiento 15 subió en Paine con la mano vendada. Al rato empezó a toser sangre. Le avisé al conductor y se rió.  Ahora 
- `platform_note` — Nota arrugada: Viernes, 7:50.  El tren de las 6:30 nunca llegó a Santiago. Mi hermano lo está esperando en Alameda y nadie le sabe decir nada.  El jefe de estación dice que hubo un accidente al norte, antes de Linderos, y que esper
- `station_fuse_inventory` — Inventario de fusibles: Tablero de señales: dos fusibles de 10 A.  Retirados por el jefe de estación: uno en el cajón de su escritorio y otro en el cajón de la mesa de la bodega.  Sin los dos puestos, el tablero no da corriente.  — Manten
- `station_notice` — Aviso de la estación: AVISO A LOS PASAJEROS  Por una emergencia sanitaria en la comuna, los servicios a Santiago quedan suspendidos.  Se ruega no abandonar la estación. Un tren de evacuación pasará a buscarlos esta noche.  — Jefatura de
- `station_safe_note` — Papelito de Rosa: Raúl: la caja quedó con la clave nueva, la que usted dijo, la hora en que volvieron los pasajeros del de las 6:30. Yo la anoté en el libro, por si se le olvida. Adentro dejé su pistola vieja, la del abuelo. Ojalá no la n
- `stationmaster_diary` — Diario del jefe de estación: Viernes, 13:00.  El 6:30 quedó volcado en el desvío, antes de Linderos. Jorge, el maquinista, lo metió ahí a propósito: había mordidos en el coche 3.  Los que alcanzaron a bajar volvieron caminando por la vía. Llegar
- `ticket_log` — Libro de la boletería: 6:55 — Se cortó la luz dos minutos. Volvió sola.  7:05 — Llamaron de Buin: el 6:30 no ha pasado por allá. Nadie contesta en la locomotora.  7:12 — Volvieron unos pasajeros del 6:30 caminando por la vía. Uno mordió a 
- `walkway_note` — Nota en la pasarela: Desde esta altura se ve el patio entero.  Jorge dijo que si alguien encontraba el tren, no intentara arreglarlo: solo había que dejar la vía norte libre.
- `worker_letter` — Carta de una temporera: A quien encuentre esto:  Me llamo Ana. Trabajo en la viña Santa Rosa. Esta madrugada se llevaron a mi Tomás en el tren de los militares. Tiene siete años. Dijeron que lo iban a curar en San Bernardo.
