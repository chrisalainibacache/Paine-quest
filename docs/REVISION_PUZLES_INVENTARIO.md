# Inventario de puzzles (generado con tools/puzzle_inventory.py)

Cada fila: sala · nodo · tipo · solución · qué desbloquea · textos que ve el jugador. Úsalo para revisar si cada puzzle tiene sentido, si la pista llega ANTES de necesitarla y si la recompensa es coherente con el lugar.

## Capítulo 1 — Estación Paine

### banos

- **Cistern** — CONTENEDOR/REGISTRO · puzzle `station_cistern` · requiere "puzzle:station_cistern:valve_closed" · contiene ("fuse_station_a")

### cabina_senales

- **door_cabina_boleteria** — cerrojo/ítem · llave office_key
    - locked_text: "La puerta de la cabina necesita la llave de servicio o que el panel de señales libere el cierre."
- **SignalSequence** — SECUENCIA DE PALANCAS · orden ("diversion", "free", "lock") · puzzle `station_levers`
- **LeverFree** — SECUENCIA DE PALANCAS · orden ("diversion", "free", "lock") · puzzle `station_levers` · da "station_cabina"
- **LeverDiversion** — SECUENCIA DE PALANCAS · orden ("diversion", "free", "lock") · puzzle `station_levers` · da "station_cabina"
- **LeverLock** — SECUENCIA DE PALANCAS · orden ("diversion", "free", "lock") · puzzle `station_levers` · da "station_cabina"
- **SignalToolbox** — CONTENEDOR/REGISTRO · puzzle `station_signal_toolbox` · requiere "puzzle:station_levers:lever_solved" · contiene ("signal_key")

### oficina_jefe

- **StaffWardrobe** — CONTENEDOR/REGISTRO · puzzle `station_office_coat` · contiene ("office_key")
- **Archive** — CONTENEDOR/REGISTRO · puzzle `station_office_archive` · contiene ("map_station", "fuse_station_b") · llave office_key

### sala_maquinas

- **FuseBoard** — CAJA DE FUSIBLES · pide ("fuse_station_a", "fuse_station_b") · puzzle `station_fuses` · da "station_power"
- **MachineCache** — CONTENEDOR/REGISTRO · puzzle `station_machine_cache` · requiere "unlocked:station_power" · contiene ("ammo_9mm")

### service_corridor

- **Locker04** — CONTENEDOR/REGISTRO · puzzle `station_gate_locker` · contiene ("gate_key")

### south_platform

- **door_sur_bodega** — cerrojo/ítem · llave gate_key
    - prompt: "VOLVER"

### storeroom

- **door_bodega_sur** — cerrojo/ítem · llave gate_key
    - locked_text: "El portón del andén sur tiene un candado. Necesito la llave del casillero 04."

### ticket_office

- **door_boleteria_cabina** — cerrojo/ítem · llave office_key
    - locked_text: "La cabina está cerrada con llave de servicio. El panel de señales también puede liberar el cierre."
- **SignalDiagram** — cerrojo/ítem · requiere "puzzle:station_safe:code_solved"
    - locked_text: "La caja fuerte todavía está cerrada."
- **SafeCode** — CERRADURA DE CÓDIGO · código "0712" · puzzle `station_safe` · da "station_safe"
- **SafeContents** — CERRADURA DE CÓDIGO · código "0712" · puzzle `station_safe` · requiere "puzzle:station_safe:code_solved" · contiene ("ammo_9mm")

## Capítulo 2 — Las vías

### convoy_side

- **ToUnderpass** — cerrojo/ítem · llave engineer_key
    - locked_text: "La reja del paso bajo nivel. Tiene un candado de EFE."

### cuarto_drenaje

- **DrainSequence** — SECUENCIA DE PALANCAS · orden ("bomba", "compuerta") · puzzle `cap2_drain_valves`
- **PumpLever** — SECUENCIA DE PALANCAS · orden ("bomba", "compuerta") · puzzle `cap2_drain_valves` · da "tracks_drain"
- **GateLever** — SECUENCIA DE PALANCAS · orden ("bomba", "compuerta") · puzzle `cap2_drain_valves` · da "tracks_drain"
- **DrainCabinet** — CONTENEDOR/REGISTRO · puzzle `cap2_drain_cabinet` · requiere "unlocked:tracks_drain" · contiene ("signal_pin")

### derailed_train

- **LostLuggage** — CONTENEDOR/REGISTRO · puzzle `cap2_hub_locker` · contiene ("map_tracks")

### galpon_carga

- **CargoStock** — CONTENEDOR/REGISTRO · puzzle `cap2_cargo_stock` · contiene ("fuse_10a")
- **CargoPanel** — CAJA DE FUSIBLES · pide ("fuse_10a") · puzzle `cap2_cargo_panel` · da "tracks_power"

### sala_locomotora

- **FuelSequence** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves`
- **Valve1** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves` · da "tracks_fire_out"
- **Valve2** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves` · da "tracks_fire_out"
- **Valve3** — SECUENCIA DE PALANCAS · orden ("2", "3", "1") · puzzle `cap2_fire_valves` · da "tracks_fire_out"
- **ToolCompartment** — CONTENEDOR/REGISTRO · puzzle `cap2_loco_cache` · requiere "unlocked:tracks_fire_out" · contiene ("ammo_9mm", "handroll")

### switch_house

- **SwitchSequence** — SECUENCIA DE PALANCAS · orden ("desvio", "freno", "norte") · puzzle `cap2_signal_levers`
- **SwitchDesvio** — SECUENCIA DE PALANCAS · orden ("desvio", "freno", "norte") · puzzle `cap2_signal_levers` · da "tracks_line"
- **SwitchFreno** — SECUENCIA DE PALANCAS · orden ("desvio", "freno", "norte") · puzzle `cap2_signal_levers` · da "tracks_line"
- **SwitchNorte** — SECUENCIA DE PALANCAS · orden ("desvio", "freno", "norte") · puzzle `cap2_signal_levers` · da "tracks_line"
- **SignalSocket** — CAJA DE FUSIBLES · pide ("signal_pin") · puzzle `cap2_signal_socket` · da "tracks_pin"

### wagon_interior

- **ToolCaseCode** — CERRADURA DE CÓDIGO · código "0648" · puzzle `cap2_code_0648` · da "tool_case"
- **ToolCase** — CONTENEDOR/REGISTRO · puzzle `cap2_tool_case` · requiere "puzzle:cap2_code_0648:code_solved" · contiene ("engineer_key")

## Capítulo 3 — Buin

### canal_riego

- **CanalSequence** — SECUENCIA DE PALANCAS · orden ("compuerta", "desague") · puzzle `buin_canal_levers`
- **GateLever** — SECUENCIA DE PALANCAS · orden ("compuerta", "desague") · puzzle `buin_canal_levers` · da "buin_canal"
- **DrainLever** — SECUENCIA DE PALANCAS · orden ("compuerta", "desague") · puzzle `buin_canal_levers` · da "buin_canal"

### caseta_bomba

- **PumpSequence** — SECUENCIA DE PALANCAS · orden ("retorno", "canal", "bomba") · puzzle `buin_pump_levers`
- **ReturnLever** — SECUENCIA DE PALANCAS · orden ("retorno", "canal", "bomba") · puzzle `buin_pump_levers` · da "buin_pump"
- **CanalLever** — SECUENCIA DE PALANCAS · orden ("retorno", "canal", "bomba") · puzzle `buin_pump_levers` · da "buin_pump"
- **PumpLever** — SECUENCIA DE PALANCAS · orden ("retorno", "canal", "bomba") · puzzle `buin_pump_levers` · da "buin_pump"
- **BatteryCabinet** — CONTENEDOR/REGISTRO · puzzle `buin_pump_cabinet` · requiere "unlocked:buin_pump" · contiene ("radio_cell")

### checkpoint

- **ControlFolder** — CERRADURA DE CÓDIGO · código "2100" · puzzle `buin_control_code` · da "buin_control_clear"
    - solved_text: "Se registra el parte. Afuera, el motor de la barrera zumba y el brazo sube."
- **SupplyLocker** — CONTENEDOR/REGISTRO · puzzle `buin_control_cache` · requiere "unlocked:buin_control_clear" · contiene ("handroll", "ammo_9mm")

### patio_cosecha

- **YardSequence** — SECUENCIA DE PALANCAS · orden ("marca", "portón") · puzzle `buin_patio_levers`
- **MarkLever** — SECUENCIA DE PALANCAS · orden ("marca", "portón") · puzzle `buin_patio_levers` · da "buin_patio"
- **GateLever** — SECUENCIA DE PALANCAS · orden ("marca", "portón") · puzzle `buin_patio_levers` · da "buin_patio"
- **HarvestCrate** — CONTENEDOR/REGISTRO · puzzle `buin_patio_cache` · requiere "unlocked:buin_patio" · contiene ("ammo_shells", "handroll")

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
    - locked_text: "El portón del galpón. Tiene un candado grande y alguien lo trancó por dentro también."

### warehouse

- **TractorCompartment** — CONTENEDOR/REGISTRO · puzzle `buin_tractor_cache` · contiene ("shed_key")

## Capítulo 4 — Maestranza

### maestranza_cuarentena_tomas

- **TomasCare** — CAJA DE FUSIBLES · pide ("maestranza_suero") · puzzle `maestranza_b6_tomas` · da "maestranza_tomas_ayudado"
    - prompt: "AYUDAR A TOMÁS"
    - solved_text: "Le pones el suero. Tomás abre los ojos.\nTomás: Gracias... los de azul cerraban el pasillo así: primero el aire, luego las rejas, y al final el cierre.\nTomás: La gata se quedó conmigo toda la noche."
    - missing_text: "Tomás tiembla de fiebre en la camilla. Necesita suero y aquí no hay."
- **TomasGift** — CONTENEDOR/REGISTRO · puzzle `maestranza_b8_tomas_premio` · requiere "unlocked:maestranza_tomas_ayudado" · contiene ("handroll", "ammo_9mm")

### maestranza_cuarto_herramientas

- **ToolChest** — CONTENEDOR/REGISTRO · puzzle `maestranza_c3_herramientas` · contiene ("manivela", "maestranza_llave_panel")
- **AtticBox** — CONTENEDOR/REGISTRO · puzzle `maestranza_c8_altillo` · contiene ("fuse_10a", "ammo_rifle")

### maestranza_enfermeria

- **MedCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_b2_armario` · contiene ("maestranza_suero")
- **MarkedLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_b1_casillero` · contiene ("maestranza_llave_cuarentena")

### maestranza_fosa

- **InspectionLog** — CONTENEDOR/REGISTRO · puzzle `maestranza_c4_registro` · contiene ("eje_oxidado")
- **ServiceGrate** — CAJA DE FUSIBLES · pide ("manija_reja") · puzzle `maestranza_c5_reja` · da "maestranza_reja_fosa"
    - prompt: "USAR MANIJA"
    - solved_text: "La manija gira. La reja de mantenimiento se abre con un chirrido."
    - missing_text: "Una reja de mantenimiento con un eje cuadrado sin manija. Hace falta una manija."
- **GridBox** — CONTENEDOR/REGISTRO · puzzle `maestranza_c5_caja_b` · requiere "unlocked:maestranza_reja_fosa" · contiene ("maestranza_fusible_b")
- **ServicePanel** — CAJA DE FUSIBLES · pide ("maestranza_llave_panel") · puzzle `maestranza_c7_panel` · requiere "unlocked:maestranza_energia" · da "maestranza_panel_fosa"
    - prompt: "ABRIR PANEL"
    - solved_text: "La llave gira y el panel se abre: dos palancas, DESVÍO y BLOQUEO."
    - missing_text: "El panel de mantenimiento tiene una cerradura con la placa «PANEL FOSA». Falta la llave."
    - blocked_text: "El panel está muerto. Sin energía en el taller no responde."
- **DiversionSequence** — SECUENCIA DE PALANCAS · orden ("desvio", "bloqueo") · puzzle `maestranza_c7_desvio`
- **LeverDesvio** — SECUENCIA DE PALANCAS · orden ("desvio", "bloqueo") · puzzle `maestranza_c7_desvio` · requiere "unlocked:maestranza_panel_fosa" · da "maestranza_sello_verde"
    - blocked_text: "Las palancas están tras la tapa del panel. Falta abrirla."
- **LeverBloqueo** — SECUENCIA DE PALANCAS · orden ("desvio", "bloqueo") · puzzle `maestranza_c7_desvio` · requiere "unlocked:maestranza_panel_fosa" · da "maestranza_sello_verde"
    - blocked_text: "Las palancas están tras la tapa del panel. Falta abrirla."

### maestranza_guardia

- **KeyBoard** — CONTENEDOR/REGISTRO · puzzle `maestranza_a1_llaves` · contiene ("maestranza_llave_oficina")
- **RadioInstall** — CAJA DE FUSIBLES · pide ("maestranza_bateria_radio") · puzzle `maestranza_a5_radio` · da "maestranza_radio"
    - prompt: "INSTALAR BATERÍA"
    - solved_text: "La batería encaja. La radio cobra vida y se oye una grabación guardada."
    - missing_text: "La radio tiene una etiqueta: 12 V. Le falta la batería."
- **PazTape1** — cerrojo/ítem · requiere "unlocked:maestranza_radio"
    - locked_text: "La radio no tiene energía: no hay nada que escuchar."
- **RadioCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_a5_gabinete` · requiere "unlocked:maestranza_sello_azul" · contiene ("maestranza_bateria_radio")
- **SupplyCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_a6_armario` · requiere "unlocked:maestranza_sello_azul" · contiene ("handroll", "ammo_9mm")

### maestranza_oficina

- **OfficeCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_a2_archivador` · contiene ("maestranza_sello_goma") · llave maestranza_llave_oficina
- **AdminControl** — CERRADURA DE CÓDIGO · código "0427" · puzzle `maestranza_a3_control` · da "maestranza_parte_habilitado"
    - solved_text: "El control emite un pitido: el parte de cierre queda habilitado para validarse."
- **ValidateParte** — CAJA DE FUSIBLES · pide ("maestranza_sello_goma") · puzzle `maestranza_a4_validar` · requiere "unlocked:maestranza_parte_habilitado" · da "maestranza_sello_azul"
    - prompt: "VALIDAR PARTE"
    - solved_text: "Estampas el sello azul sobre el parte. Queda validado: sello azul registrado."
    - missing_text: "El parte de cierre está sobre el escritorio. Falta el sello de goma para validarlo."
    - blocked_text: "El parte no se puede validar todavía: el control administrativo sigue bloqueado."

### maestranza_pasillo_cuarentena

- **Doormaestranza_cuarentena_tomas** — cerrojo/ítem · llave maestranza_llave_rejilla
    - prompt: "ABRIR"
    - locked_text: "La rejilla de servicio está cerrada con llave."
- **QuarantineControl** — CAJA DE FUSIBLES · pide ("maestranza_llave_cuarentena") · puzzle `maestranza_b4_control` · da "maestranza_control_cuarentena"
    - prompt: "ABRIR CONTROL"
    - solved_text: "La llave gira. El panel del cierre de cuarentena se enciende."
    - missing_text: "El control de cuarentena tiene un cerrojo con una cinta amarilla. Falta la llave."
- **ClosureSequence** — SECUENCIA DE PALANCAS · orden ("ventilacion", "rejas", "cierre") · puzzle `maestranza_b5_cierre`
- **LeverRejas** — SECUENCIA DE PALANCAS · orden ("ventilacion", "rejas", "cierre") · puzzle `maestranza_b5_cierre` · requiere "unlocked:maestranza_control_cuarentena" · da "maestranza_sello_rojo"
    - blocked_text: "El panel del cierre está apagado. Hay que abrir el control."
- **LeverCierre** — SECUENCIA DE PALANCAS · orden ("ventilacion", "rejas", "cierre") · puzzle `maestranza_b5_cierre` · requiere "unlocked:maestranza_control_cuarentena" · da "maestranza_sello_rojo"
    - blocked_text: "El panel del cierre está apagado. Hay que abrir el control."
- **LeverVentilacion** — SECUENCIA DE PALANCAS · orden ("ventilacion", "rejas", "cierre") · puzzle `maestranza_b5_cierre` · requiere "unlocked:maestranza_control_cuarentena" · da "maestranza_sello_rojo"
    - blocked_text: "El panel del cierre está apagado. Hay que abrir el control."
- **SecurityCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_b7_gabinete` · requiere "unlocked:maestranza_dos_sellos" · contiene ("ammo_rifle", "handroll")

### maestranza_taller

- **MainBoard** — CAJA DE FUSIBLES · pide ("maestranza_fusible_a", "maestranza_fusible_b") · puzzle `maestranza_c6_tablero` · da "maestranza_energia"
    - prompt: "INSTALAR FUSIBLES"
    - solved_text: "Los dos fusibles encajan. El tablero zumba y las luces de toda la Maestranza se encienden."
    - missing_text: "El tablero tiene dos portafusibles vacíos: circuito A y circuito B. Faltan los dos fusibles."
- **IncidentDrawer** — CONTENEDOR/REGISTRO · puzzle `maestranza_c1_incidencias` · contiene ("maestranza_llave_taller")
- **ComponentDrawer** — CONTENEDOR/REGISTRO · puzzle `maestranza_c2_componentes` · contiene ("maestranza_fusible_a") · llave maestranza_llave_taller

### maestranza_vestuario

- **RejillaLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_b3_rejilla` · contiene ("maestranza_llave_rejilla")
- **LightLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_v1_casillero_luz` · requiere "unlocked:maestranza_energia" · contiene ("ammo_shells", "handroll")

### patio_herramientas

- **MapCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_h0_archivador` · contiene ("map_maestranza")

## Capítulo 5 — Centro de Nos

### nos_anden_vagon

- **Seal** — CONTENEDOR/REGISTRO · puzzle `nos_c4_vagon` · requiere "unlocked:nos_llave_contencion" · contiene ("nos_muestra_vagon")

### nos_archivo

- **Doornos_sala_muestras** — cerrojo/ítem · llave nos_llave_archivo
    - prompt: "ENTRAR"
    - locked_text: "La puerta del archivo está cerrada con llave."
- **DrawerLock** — CERRADURA DE CÓDIGO · código "1708" · puzzle `nos_a2_codigo_fechas` · da "nos_archivo_cajon"
    - solved_text: "El pestillo se retrae. El cajón de custodia está abierto."
- **CustodyDrawer** — CONTENEDOR/REGISTRO · puzzle `nos_a2_cajon_custodia` · requiere "unlocked:nos_archivo_cajon" · contiene ("nos_sello_custodia")
- **Seat15** — cerrojo/ítem · requiere "unlocked:nos_archivo_cajon"
    - locked_text: "El cajón de custodia está cerrado con código."

### nos_atrio

- **MapCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_h0_mapa` · contiene ("map_nos")
- **KeysPanel** — CAJA DE FUSIBLES · pide ("nos_llave_paso_investigacion", "nos_llave_paso_atencion", "nos_llave_paso_contencion") · puzzle `nos_h1_panel_tres_llaves` · da "nos_tres_llaves"
    - prompt: "INSTALAR LLAVES"
    - solved_text: "Los tres circuitos están autorizados. Preaislamiento queda habilitado."
    - missing_text: "Tres alojamientos: INVESTIGACIÓN, ATENCIÓN y CONTENCIÓN. Faltan llaves de paso."

### nos_camara_fria

- **ThermalCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_b3_fusible` · contiene ("nos_fusible_frio") · llave nos_llave_frio
- **ClinicBoard** — CAJA DE FUSIBLES · pide ("nos_tarjeta_cierre", "nos_fusible_frio", "nos_pinza_quirurgica") · puzzle `nos_b4_tablero_cierre_clinico` · da "nos_llave_atencion"
    - prompt: "CERRAR CIRCUITO"
    - solved_text: "El circuito clínico queda cerrado. Se libera la llave de paso."
    - missing_text: "Placa: «TARJETA + FUSIBLE». Falta la tarjeta de cierre, el fusible térmico o la pinza para fijar el contacto."
- **SafeDrawer** — CONTENEDOR/REGISTRO · puzzle `nos_b4_llave_paso` · requiere "unlocked:nos_llave_atencion" · contiene ("nos_llave_paso_atencion")
- **IsolatedCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_b_arma` · contiene ("bazooka", "ammo_rockets")

### nos_celdas

- **ControlConsole** — CONTENEDOR/REGISTRO · puzzle `nos_c1_celda` · contiene ("nos_llave_celda")
- **ObservationBox** — CONTENEDOR/REGISTRO · puzzle `nos_c_retroceso` · requiere "unlocked:nos_llave_contencion" · contiene ("ammo_rifle")

### nos_control_contencion

- **ModuleCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_c2_modulo` · contiene ("nos_modulo_enclavamiento", "nos_cinta_codigo") · llave nos_llave_celda
- **InterlockBoard** — CAJA DE FUSIBLES · pide ("nos_modulo_enclavamiento", "nos_cinta_calibrada") · puzzle `nos_c4_enclavamiento_tablero` · da "nos_enclavamiento_listo"
    - prompt: "INSTALAR PIEZAS"
    - solved_text: "Las piezas encajan. Los tres pilotos del panel se encienden: AISLAR, LIBERAR, CONFIRMAR."
    - missing_text: "El tablero tiene dos ranuras vacías: MÓDULO y CINTA CALIBRADA. Faltan piezas."
- **InterlockSequence** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento`
- **LeverLiberar** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento` · requiere "unlocked:nos_enclavamiento_listo" · da "nos_llave_contencion"
    - blocked_text: "Los pilotos están apagados. Faltan piezas en el tablero de enclavamiento."
- **LeverAislar** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento` · requiere "unlocked:nos_enclavamiento_listo" · da "nos_llave_contencion"
    - blocked_text: "Los pilotos están apagados. Faltan piezas en el tablero de enclavamiento."
- **LeverConfirmar** — SECUENCIA DE PALANCAS · orden ("aislar", "liberar", "confirmar") · puzzle `nos_c4_secuencia_enclavamiento` · requiere "unlocked:nos_enclavamiento_listo" · da "nos_llave_contencion"
    - blocked_text: "Los pilotos están apagados. Faltan piezas en el tablero de enclavamiento."
- **SafeDrawer** — CONTENEDOR/REGISTRO · puzzle `nos_c4_llave_paso` · requiere "unlocked:nos_llave_contencion" · contiene ("nos_llave_paso_contencion")

### nos_enfermeria

- **Doornos_camara_fria** — cerrojo/ítem · llave nos_llave_frio
    - prompt: "ENTRAR"
    - locked_text: "La puerta de la cámara frigorífica está cerrada con llave."
- **ColdLocker** — CONTENEDOR/REGISTRO · puzzle `nos_b1_casillero` · contiene ("nos_llave_frio")
- **ReceptionDesk** — CONTENEDOR/REGISTRO · puzzle `nos_b_retroceso` · requiere "unlocked:nos_llave_atencion" · contiene ("ammo_shells")

### nos_laboratorio_humedo

- **Doornos_sala_muestras** — cerrojo/ítem · llave nos_llave_archivo
    - prompt: "ENTRAR"
    - locked_text: "La puerta de servicio está cerrada con llave."
- **KeyBoard** — CONTENEDOR/REGISTRO · puzzle `nos_a1_tablero_llaves` · contiene ("nos_llave_archivo")
- **TubeCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a3_armario` · contiene ("nos_tubo_esteril")
- **ReagentCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a_reactivos` · requiere "unlocked:nos_llave_investigacion" · contiene ("ammo_9mm", "handroll")

### nos_mortuorio

- **Doornos_camara_fria** — cerrojo/ítem · llave nos_llave_frio
    - prompt: "ENTRAR"
    - locked_text: "La puerta de la cámara frigorífica está cerrada con llave."
- **GuardedList** — cerrojo/ítem · requiere "unlocked:nos_llave_atencion"
    - locked_text: "El cajón del registro clínico no cede. El circuito clínico sigue sin cerrar."

### nos_quirofano

- **Doornos_camara_fria** — cerrojo/ítem · llave nos_llave_frio
    - prompt: "ENTRAR"
    - locked_text: "La puerta de la cámara frigorífica está cerrada con llave."
- **InstrumentTray** — CONTENEDOR/REGISTRO · puzzle `nos_b2_instrumental` · contiene ("nos_pinza_quirurgica", "nos_tarjeta_cierre")

### nos_sala_muestras

- **CustodyBoard** — CAJA DE FUSIBLES · pide ("nos_sello_custodia", "nos_tubo_esteril") · puzzle `nos_a4_tablero_custodia` · da "nos_llave_investigacion"
    - prompt: "DEPOSITAR MUESTRA"
    - solved_text: "La muestra queda bajo custodia. El cajón de seguridad se libera."
    - missing_text: "Placa: «SELLO + RECIPIENTE». Falta el sello de custodia o el recipiente estéril."
- **BioCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a4_muestra` · requiere "unlocked:nos_llave_investigacion" · contiene ("nos_muestra_elias")
- **SafeDrawer** — CONTENEDOR/REGISTRO · puzzle `nos_a4_llave_paso` · requiere "unlocked:nos_llave_investigacion" · contiene ("nos_llave_paso_investigacion")
- **CalibrationCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a_sushi` · contiene ("sushi")

### nos_transferencia

- **SpareCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_c3_acoplador` · contiene ("nos_acoplador")

## Documentos y notas que dan pistas (título → inicio del texto)

- `buin_control_register` — Registro del control: CONTROL SANITARIO BUIN — Viernes, 21:00. El acceso al patio queda habilitado cuando el parte de traslado está registrado y la barrera vuelve a posición de cierre. La carpeta de servicio se abre con la hora del aviso. — C
- `buin_harvest_manifest` — Manifiesto de cosecha: VIÑA SANTA ROSA — Carga de vendimia. El carro debe quedar sobre la marca doble para liberar el portón de retorno. Las cajas del fondo se registran después de despejar la plataforma. No bloquear el paso al galpón.
- `buin_irrigation_plan` — Plano del riego: CANAL DE RIEGO — El registro bajo queda junto a la compuerta norte. Para vaciarlo, conecte manguera y abrazadera antes de abrir el desagüe. La pasarela alta conduce a la caseta de bombas. — Mantención
- `buin_pump_log` — Bitácora de bomba: Sábado, 6:20. La presión no baja si se acciona primero la bomba. Orden de servicio: retorno, canal, bomba. Cuando el manómetro quede estable, registrar la batería de radio del gabinete. — Mantención
- `buin_radio_battery_note` — Etiqueta de batería: RADIO PORTÁTIL — Batería de servicio: 12 V. Revisar polaridad antes de instalar. No forzar los contactos. La radio de enlace quedó en el galpón de la viña; la batería no debe retirarse hasta estabilizar la bomba. — Comun
- `buin_vineyard_shift_note` — Nota del turno de viña: Sábado, 6:35. El pestillo de retorno se traba desde el lado del galpón. La barra solo se alcanza desde la pasarela de mantenimiento. La llave del galpón está en la bodega, dentro del compartimento del tractor.
- `cargo_manifest` — Manifiesto de carga: D-16008 / CARGA DE SERVICIO. Fusible 10 A, cable aislado, abrazadera y manguera de drenaje. Material para el circuito auxiliar y el canal del paso bajo nivel.
- `conductor_log` — Planilla del conductor: Servicio 6:30 Paine – Alameda. Tren D-16008, maquinista Jorge Muñoz. Pasajeros a bordo: 212.  6:41 — Incidente en el coche 3: un pasajero muerde a otro. Pido apoyo de carabineros en Buin.  6:44 — Ya son cuatro. Cierr
- `crossing_drain_note` — Nota del encargado del paso: El canal se llena cuando la bomba pierde energía. Si vuelve la corriente, no arranque la bomba con el canal lleno. Use manguera y abrazadera; vacíe primero el registro.
- `engineer_note` — Nota del maquinista: Si alguien llega hasta la casa de cambios: no vuelvan al tren.  Metí el tren al desvío a propósito. Si llegaba a Alameda con el coche 3 así, ya no lo paraba nadie.  Por la vía hacia el norte se llega a Santiago camin
- `evacuee_list` — Lista del tren sanitario: TREN SANITARIO — SALIDA 4:10 (sábado)  Cifuentes, Raúl — Paine — mordido (brazo) Pizarro, Ana — Buin — fiebre Muñoz, Tomás (7 años) — Buin — mordido Soto, Rodrigo — EJÉRCITO — mordido (mano)
- `loco_fuel_plate` — Placa de servicio — locomotora: CORTE DE COMBUSTIBLE: 2 · 3 · 1. 2: aislar suministro. 3: cerrar retorno. 1: confirmar corte. Si el testigo rojo sigue encendido, no accione el arranque.
- `maestranza_closure_order` — Orden de cierre — Vagón del Centro de Nos: SÁBADO — 15:48  Precinto de puerta: intacto. Orden escrita: NO ABRIR. No se autoriza inspección del interior. La revisión exterior no registra golpes recientes ni daños en el sello. No se adjuntó autorización de ape
- `maestranza_gate_order` — Orden de bloqueo — Portón de maniobras: ORDEN DE BLOQUEO — PORTÓN DEL PATIO DE MANIOBRAS Sábado, 16:35.  Por razones de seguridad, el acceso al patio de maniobras permanecerá bloqueado hasta completar la validación de los tres sellos de la Maestranza:  • 
- `maestranza_guard_part` — Parte de guardia — Patio norte: SÁBADO — 13:55  La figura apareció entre las vías del patio norte. No corrió. Se quedó quieto, mirando hacia la caseta. Le disparé tres veces con el fusil; no cayó, solo giró la cabeza. Cuando retrocedí, ya no estab
- `maestranza_jorge_diary_2` — Diario de Jorge — Parte II: Sábado, 13:35.  El desvío de la vía no quedó como lo dejamos en el último turno. La palanca principal estaba dura y el mecanismo no terminaba de encajar. Tuvimos que revisar las uniones antes de mover cualquier vagón. 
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
- `maestranza_yard_plan` — Plano del patio de la Maestranza: PLANO GENERAL — PATIO DE LA MAESTRANZA  • Acceso norte: entrada desde la vía principal y caseta de guardia. • Sector administrativo: oficina y dependencias de registro. • Sector sanitario: enfermería, vestuario y pas
- `military_order` — Orden del día — Control Buin: EJÉRCITO DE CHILE — CONTROL SANITARIO BUIN Viernes, 21:00.  Toda persona que venga de Paine se considera EXPUESTA.  Los mordidos se suben al tren sanitario y se trasladan a la Maestranza de San Bernardo. No se infor
- `nos_asiento15_registro` — Registro del asiento 15: REGISTRO DE INCIDENTE — PERSONAL Viernes, 06:12.  Técnico responsable: Dr. Elías Nos-Vidal. Incidente en laboratorio: mordedura en la mano derecha durante manipulación de una muestra. La lesión fue lavada y cubierta.
- `nos_cinta_final_paz` — Cinta final de Paz: Sábado, 19:32. Grabación.  Isabella, si llegaste hasta aquí, ya viste lo que yo no quise mirar. Sabía que existía el tren. Sabía que había un vagón cerrado. No sabía qué llevaba. Te dije que subieras con Leo porque cr
- `nos_diagrama_transferencia` — Diagrama de transferencia: SECUENCIA DE ENCLAVAMIENTO  1. AISLAR. 2. LIBERAR. 3. CONFIRMAR.  No invertir el orden. Si la secuencia falla, volver al primer paso.
- `nos_ficha_fecha_1` — Ficha de ingreso 17/08: FICHA DE INGRESO  Fecha de ingreso: 17/08. Recepción: unidad de observación. Derivación: laboratorio húmedo. Registrar día y mes para localizar el expediente.
- `nos_ficha_fecha_2` — Ficha de traslado 04/11: FICHA DE TRASLADO  Fecha de traslado: 04/11. Destino: observación interna. El número de traslado no reemplaza la fecha de ingreso. Para el cajón de custodia se solicita día y mes de ingreso.
- `nos_lista_guardados` — Lista de los guardados: REGISTRO DE OBSERVACIÓN — ESTADO: GUARDADO Sábado, 18:42.  R-04 | guardado | Sin respuesta a estímulos verbales. R-07 | guardado | Permanece estable mientras continúa el ciclo anterior. R-11 | guardado | No traslada
- `nos_nota_mantenimiento_quirofano` — Nota de mantenimiento del quirófano: TABLERO DE CIERRE — DISTRIBUCIÓN  Ranura izquierda: TARJETA DE CIERRE. Ranura derecha: FUSIBLE TÉRMICO 10 A. Fijar el contacto al final con la pinza de cierre. No forzar el soporte con las dos ranuras vacías.
- `nos_notas_turno` — Notas de turno: Pizarra de turno — sábado.  17:55 — La cámara volvió a marcar presión aunque nadie abrió la compuerta. 18:26 — La instrucción sigue siendo la misma: estudiar algo que ya estaba aquí. No buscar una explicación fuera de
- `nos_orden_traslado_vagon` — Orden de traslado: ORDEN DE TRASLADO — COCHE DE SERVICIO Viernes, 05:58.  El contenedor de muestra viaja bajo sello independiente. No abrir el vagón en andén ni durante el trayecto. El receptor autorizado debe abandonar el coche antes 
- `nos_plano_centro` — Plano del Centro de Nos: CENTRO DE NOS — PLANO DE EVACUACIÓN  A — Investigación: Laboratorio húmedo / Archivo clínico / Sala de muestras. B — Atención: Enfermería / Quirófano / Mortuorio / Cámara frigorífica. C — Contención: Celdas / Control
- `nos_protocolo_bioseguridad` — Protocolo de bioseguridad: CUSTODIA DE MUESTRAS  Verificar sello de custodia antes de manipular. Depositar únicamente en recipiente estéril. SELLO + RECIPIENTE. Si falta uno de los dos, no iniciar el cierre.
- `passenger_ticket` — Boleto con un mensaje: Boleto Paine – Alameda, 6:30. Coche 3, asiento 14.  Atrás, escrito con lápiz:  «El caballero del asiento 15 subió en Paine con la mano vendada. Al rato empezó a toser sangre. Le avisé al conductor y se rió.  Ahora 
- `platform_note` — Nota arrugada: Viernes, 7:50.  El tren de las 6:30 nunca llegó a Santiago. Mi hermano lo está esperando en Alameda y nadie le sabe decir nada.  El jefe de estación dice que hubo un accidente al norte, antes de Linderos, y que esper
- `signal_cabinet_label` — Etiqueta del gabinete de señales: CIRCUITO DE SERVICIO: 10 A. Cable cortado: puente temporal solo con alicate aislado. No conecte con las manos mojadas. Mantenga cerrada la tapa antes de energizar.
- `station_fuse_inventory` — Inventario de fusibles: Tablero de señales: dos fusibles de 10 A. Uno se retiró para revisar la humedad de los baños. El repuesto quedó guardado en el cajón inferior de esta oficina. No instalar piezas de otro amperaje.  — Mantenimiento
- `station_notice` — Aviso de la estación: AVISO A LOS PASAJEROS  Por una emergencia sanitaria en la comuna, los servicios a Santiago quedan suspendidos.  Se ruega no abandonar la estación. Un tren de evacuación pasará a buscarlos esta noche.  — Jefatura de
- `station_signal_diagram` — Copia del diagrama de señales: Copia de la hoja del panel: LIBRE ocupa la posición 1, DESVÍO la 2 y BLOQUEO la 3. Para liberar la cabina, accionarlas en el orden 2 → 1 → 3: DESVÍO, LIBRE, BLOQUEO.
- `stationmaster_diary` — Diario del jefe de estación: Viernes, 13:00.  El 6:30 quedó volcado en el desvío, antes de Linderos. Jorge, el maquinista, lo metió ahí a propósito: había mordidos en el coche 3.  Los que alcanzaron a bajar volvieron caminando por la vía. Llegar
- `switch_plan` — Plano de cambios: DESVÍO / FRENO / NORTE. El tren fue enviado al ramal para que el coche 3 no llegara a Alameda.
- `ticket_log` — Libro de la boletería: 6:55 — Se cortó la luz dos minutos. Volvió sola.  7:05 — Llamaron de Buin: el 6:30 no ha pasado por allá. Nadie contesta en la locomotora.  7:12 — Volvieron unos pasajeros del 6:30 caminando por la vía. Uno mordió a 
- `walkway_note` — Nota en la pasarela: Desde esta altura se ve el patio entero.  Jorge dijo que si alguien encontraba el tren, no intentara arreglarlo: solo había que dejar la vía norte libre.
- `worker_letter` — Carta de una temporera: A quien encuentre esto:  Me llamo Ana. Trabajo en la viña Santa Rosa. Anoche se llevaron a mi Tomás en el tren de los militares. Tiene siete años. Dijeron que lo iban a curar en San Bernardo.
