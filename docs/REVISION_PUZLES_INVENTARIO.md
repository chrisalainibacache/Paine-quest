# Inventario de puzzles (generado con tools/puzzle_inventory.py)

Cada fila: sala · nodo · tipo · solución · qué desbloquea · textos que ve el jugador. Úsalo para revisar si cada puzzle tiene sentido, si la pista llega ANTES de necesitarla y si la recompensa es coherente con el lugar.

## Capítulo 1 — Estación Paine

### cabina_senales

- **SignalToolbox** — CONTENEDOR/REGISTRO · puzzle `station_signal_toolbox` · contiene ("ammo_9mm")

### oficina_jefe

- **StaffWardrobe** — CONTENEDOR/REGISTRO · puzzle `station_office_coat` · contiene ("handroll")
- **Archive** — CONTENEDOR/REGISTRO · puzzle `station_office_shelf` · contiene ("map_station")
- **ChiefDeskDrawer** — CONTENEDOR/REGISTRO · puzzle `station_office_archive` · contiene ("ammo_9mm", "ammo_shells")

### sala_maquinas

- **MachineCache** — CONTENEDOR/REGISTRO · puzzle `station_machine_cache` · contiene ("ammo_9mm", "ammo_rifle")

### service_corridor

- **LockerCode** — CERRADURA DE CÓDIGO · código "0712" · puzzle `station_locker_code`
    - solved_text: "Clic. El candado del casillero de don Héctor se abre."
- **HectorLocker** — CONTENEDOR/REGISTRO · puzzle `station_locker` · requiere "puzzle:station_locker_code:code_solved" · contiene ("assault_rifle", "ammo_rifle")
    - locked_text: "El casillero de don Héctor tiene un candado de cuatro números."

### south_platform

- **TrackExit** — cerrojo/ítem · llave gate_key
    - locked_text: "Una reja con cadena nueva y un candado cierra la rampa a la vía. Raúl escribió dónde dejó la llave."

### storeroom

- **TableDrawer** — CONTENEDOR/REGISTRO · puzzle `station_gate_locker` · contiene ("gate_key")

### ticket_office

- **SafeContents** — CONTENEDOR/REGISTRO · puzzle `station_safe` · contiene ("ammo_9mm", "handroll")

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

- **ToolCompartment** — CONTENEDOR/REGISTRO · puzzle `cap2_loco_cache` · contiene ("ammo_9mm", "handroll")

### wagon_interior

- **ToolCase** — CONTENEDOR/REGISTRO · puzzle `cap2_tool_case` · contiene ("engineer_key", "ammo_shells", "handroll")

## Capítulo 3 — Buin

### caseta_bomba

- **BatteryCabinet** — CONTENEDOR/REGISTRO · puzzle `buin_pump_cabinet` · contiene ("ammo_rifle", "ammo_shells", "handroll")

### checkpoint

- **SupplyLocker** — CONTENEDOR/REGISTRO · puzzle `buin_control_cache` · contiene ("sniper_rifle", "ammo_rifle")

### patio_cosecha

- **HarvestCrate** — CONTENEDOR/REGISTRO · puzzle `buin_patio_cache` · contiene ("ammo_shells", "handroll", "ammo_9mm")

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

### maestranza_cuarentena_tomas

- **TomasGift** — CONTENEDOR/REGISTRO · puzzle `maestranza_b8_tomas_premio` · contiene ("handroll", "ammo_grenades")

### maestranza_cuarto_herramientas

- **ToolChest** — CONTENEDOR/REGISTRO · puzzle `maestranza_c3_herramientas` · contiene ("ammo_shells")
- **AtticBox** — CONTENEDOR/REGISTRO · puzzle `maestranza_c8_altillo` · contiene ("handroll", "ammo_rifle")

### maestranza_enfermeria

- **MedCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_b2_armario` · contiene ("sushi", "handroll")
- **MarkedLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_b1_casillero` · contiene ("ammo_shells")

### maestranza_guardia

- **KeyBoard** — CONTENEDOR/REGISTRO · puzzle `maestranza_a1_llaves` · contiene ("maestranza_llave_porton")
- **RadioCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_a5_gabinete` · contiene ("handroll", "ammo_9mm")
- **GuardArmory** — CONTENEDOR/REGISTRO · puzzle `maestranza_a7_armero` · contiene ("ammo_rifle", "ammo_grenades")

### maestranza_pasillo_cuarentena

- **SecurityCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_b7_gabinete` · contiene ("ammo_rifle", "handroll")

### maestranza_taller

- **IncidentDrawer** — CONTENEDOR/REGISTRO · puzzle `maestranza_c1_incidencias` · contiene ("ammo_9mm")
- **ComponentDrawer** — CONTENEDOR/REGISTRO · puzzle `maestranza_c2_componentes` · contiene ("ammo_grenades")

### maestranza_vestuario

- **RejillaLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_b3_rejilla` · contiene ("ammo_9mm")
- **LightLocker** — CONTENEDOR/REGISTRO · puzzle `maestranza_v1_casillero_luz` · contiene ("ammo_shells", "handroll")

### patio_herramientas

- **Doorpatio_maniobras** — cerrojo/ítem · llave maestranza_llave_porton
    - prompt: "SEGUIR"
    - locked_text: "El portón del patio de maniobras tiene candado. La llave debe colgar del tablero de llaves de la garita."
- **MapCabinet** — CONTENEDOR/REGISTRO · puzzle `maestranza_h0_archivador` · contiene ("map_maestranza")

## Capítulo 5 — Centro de Nos

### nos_anden_vagon

- **Seal** — CONTENEDOR/REGISTRO · puzzle `nos_c4_vagon` · contiene ("nos_muestra_vagon", "bazooka", "ammo_rockets")
    - prompt: "ABRIR EL VAGÓN"

### nos_archivo

- **CustodyDrawer** — CONTENEDOR/REGISTRO · puzzle `nos_a2_cajon_custodia` · contiene ("ammo_rifle", "handroll")

### nos_atrio

- **Doornos_preaislamiento** — cerrojo/ítem · llave nos_llave_preaislamiento
    - prompt: "SEGUIR"
    - locked_text: "La puerta del preaislamiento tiene cerradura. Paz dice que la llave quedó en el control de contención."
- **MapCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_h0_mapa` · contiene ("map_nos")

### nos_camara_fria

- **ThermalCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_b3_armario_termico` · contiene ("ammo_rockets", "handroll")

### nos_celdas

- **ControlConsole** — CONTENEDOR/REGISTRO · puzzle `nos_c1_celda` · contiene ("ammo_9mm", "ammo_shells")
- **ObservationBox** — CONTENEDOR/REGISTRO · puzzle `nos_c_retroceso` · contiene ("ammo_rifle")

### nos_control_contencion

- **ModuleCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_c2_armario_modulos` · contiene ("nos_llave_preaislamiento", "ammo_rifle")

### nos_enfermeria

- **ColdLocker** — CONTENEDOR/REGISTRO · puzzle `nos_b1_casillero` · contiene ("ammo_shells", "sushi")
- **ReceptionDesk** — CONTENEDOR/REGISTRO · puzzle `nos_b_retroceso` · contiene ("ammo_shells")

### nos_laboratorio_humedo

- **KeyBoard** — CONTENEDOR/REGISTRO · puzzle `nos_a1_tablero_llaves` · contiene ("ammo_9mm")
- **ReagentCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a_reactivos` · contiene ("ammo_9mm", "handroll")

### nos_preaislamiento

- **EmergencyCart** — CONTENEDOR/REGISTRO · puzzle `nos_p_carro` · contiene ("ammo_9mm", "ammo_shells", "ammo_rifle", "ammo_rockets", "handroll", "sushi")
    - prompt: "REGISTRAR CARRO"

### nos_quirofano

- **InstrumentTray** — CONTENEDOR/REGISTRO · puzzle `nos_b2_instrumental` · contiene ("handroll")

### nos_sala_muestras

- **CalibrationCabinet** — CONTENEDOR/REGISTRO · puzzle `nos_a_sushi` · contiene ("sushi")

## Documentos y notas que dan pistas (título → inicio del texto)

- `buin_control_register` — Registro del control: CONTROL SANITARIO BUIN. Armero abierto por orden del capitán: el rifle con mira queda para quien cubra el puente. La radio del galpón de la viña sigue en el canal sanitario. — Control militar
- `buin_harvest_manifest` — Manifiesto de cosecha: VIÑA SANTA ROSA — Carga de vendimia. Las cajas de cosecha quedan en la plataforma. La puerta chica del galpón tiene pestillo por este lado: no trancarla, que es la salida de los temporeros.
- `buin_pump_log` — Bitácora de bomba: Bitácora de la bomba. 3 de abril: retorno cerrado, bomba detenida. Dejé balas y cartuchos en el gabinete, por si vuelven los de anoche. — Don Iván.
- `buin_vineyard_shift_note` — Nota del turno de viña: Sábado, 6:35. La puerta chica del galpón se abre desde el patio de cosecha. La pasarela baja al canal por una trampilla que solo se abre desde arriba.
- `cargo_manifest` — Manifiesto de carga: D-16008 / CARGA DE SERVICIO. Munición de servicio para el destacamento de Buin y cartuchos de caza decomisados.
- `conductor_log` — Planilla del conductor: Servicio 6:30 Paine – Alameda. Tren D-16008, maquinista Jorge Muñoz. Pasajeros a bordo: 212.  6:41 — Incidente en el coche 3: un pasajero muerde a otro. Pido apoyo de carabineros en Buin.  6:44 — Ya son cuatro. Cierr
- `engineer_note` — Nota del maquinista: Si alguien llega hasta la casa de cambios: no vuelvan al tren.  Metí el tren al desvío a propósito. Si llegaba a Alameda con el coche 3 así, ya no lo paraba nadie.  Por la vía hacia el norte se llega a Santiago camin
- `evacuee_list` — Lista del tren sanitario: TREN SANITARIO — SALIDA 4:10 (sábado)  Cifuentes, Raúl — Paine — mordido (brazo) Pizarro, Ana — Buin — fiebre — NO SE PRESENTÓ Muñoz, Tomás (7 años) — Buin — mordido Soto, Rodrigo — EJÉRCITO — mordido (mano)
- `maestranza_closure_order` — Orden de cierre — Vagón del Centro de Nos: SÁBADO — 15:48  Precinto de puerta: intacto. Orden escrita: NO ABRIR. No se autoriza inspección del interior. La revisión exterior no registra golpes recientes ni daños en el sello. No se adjuntó autorización de ape
- `maestranza_gate_order` — Orden de bloqueo — Portón de maniobras: ORDEN DE BLOQUEO — PORTÓN DEL PATIO DE MANIOBRAS Sábado, 16:35.  El portón del patio de maniobras queda con candado. Algo grande anda entre los vagones y ya cayeron dos guardias.  La llave queda colgada en el tabler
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
- `nos_ficha_fecha_1` — Ficha de ingreso 17/08: FICHA DE INGRESO  Fecha de ingreso: 17/08. Recepción: unidad de observación. Derivación: laboratorio húmedo. Observación: el sujeto no responde a estímulos, pero sigue con la mirada a quien entra.
- `nos_ficha_fecha_2` — Ficha de traslado 04/11: FICHA DE TRASLADO  Fecha de traslado: 04/11. Destino: observación interna. Motivo: «guardado». Mantener separado de los demás.
- `nos_lista_guardados` — Lista de los guardados: REGISTRO DE OBSERVACIÓN — ESTADO: GUARDADO Sábado, 18:42.  R-04 | guardado | Sin respuesta a estímulos verbales. R-07 | guardado | Permanece estable mientras continúa el ciclo anterior. R-11 | guardado | No traslada
- `nos_notas_turno` — Notas de turno: Pizarra de turno — sábado.  17:55 — La cámara volvió a marcar presión aunque nadie abrió la compuerta. 18:26 — La instrucción sigue siendo la misma: estudiar algo que ya estaba aquí. No buscar una explicación fuera de
- `nos_orden_traslado_vagon` — Orden de traslado: ORDEN DE TRASLADO — COCHE DE SERVICIO Viernes, 05:58.  El contenedor de muestra viaja bajo sello independiente. No abrir el vagón en andén ni durante el trayecto. El receptor autorizado debe abandonar el coche antes 
- `nos_plano_centro` — Plano del Centro de Nos: CENTRO DE NOS — PLANO DE EVACUACIÓN  A — Investigación: Laboratorio húmedo / Archivo clínico / Sala de muestras. B — Atención: Enfermería / Quirófano / Mortuorio / Cámara frigorífica. C — Contención: Celdas / Control
- `nos_registro_rosa` — Registro de personal (audio): Registro de personal: Rosa C. — Boletería de Paine. Último turno confirmado: viernes, 23:00. El archivo la clasifica como «sujeto con vínculo directo». La infección no avanzó. Esperó.
- `passenger_ticket` — Boleto con un mensaje: Boleto Paine – Alameda, 6:30. Coche 3, asiento 14.  Atrás, escrito con lápiz:  «El caballero del asiento 15 subió en Paine con la mano vendada. Al rato empezó a toser sangre. Le avisé al conductor y se rió.  Ahora 
- `platform_note` — Nota arrugada: Viernes, 7:50.  El tren de las 6:30 nunca llegó a Santiago. Mi hermano lo está esperando en Alameda y nadie le sabe decir nada.  El jefe de estación dice que hubo un accidente al norte, antes de Linderos, y que esper
- `station_notice` — Aviso de la estación: AVISO A LOS PASAJEROS  Por una emergencia sanitaria en la comuna, los servicios a Santiago quedan suspendidos.  Se ruega no abandonar la estación. Un tren de evacuación pasará a buscarlos esta noche.  — Jefatura de
- `station_safe_note` — Papelito de Rosa: Raúl: el fusil de don Héctor quedó en su casillero, el del pasillo de servicio que dice H. SOTO. Le puse el candado de números con la clave que usted dijo: la hora en que volvieron los pasajeros del de las 6:30. La anoté
- `stationmaster_diary` — Diario del jefe de estación: Viernes, 13:00.  El 6:30 quedó volcado en el desvío, antes de Linderos. Jorge, el maquinista, lo metió ahí a propósito: había mordidos en el coche 3.  Los que alcanzaron a bajar volvieron caminando por la vía. Llegar
- `ticket_log` — Libro de la boletería: 6:55 — Se cortó la luz dos minutos. Volvió sola.  7:05 — Llamaron de Buin: el 6:30 no ha pasado por allá. Nadie contesta en la locomotora.  7:12 — Volvieron unos pasajeros del 6:30 caminando por la vía. Uno mordió a 
- `walkway_note` — Nota en la pasarela: Desde esta altura se ve el patio entero.  Jorge dijo que si alguien encontraba el tren, no intentara arreglarlo: solo había que dejar la vía norte libre.
- `worker_letter` — Carta de una temporera: A quien encuentre esto:  Me llamo Ana. Trabajo en la viña Santa Rosa. Esta madrugada se llevaron a mi Tomás en el tren de los militares. Tiene siete años. Dijeron que lo iban a curar en San Bernardo.
