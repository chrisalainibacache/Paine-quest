# Revisión de puzles v2 (Opus): menos puzles, con sentido y a la vista

Encargo: `docs/PROMPT_OPUS_PUZLES_V2.md`. Este documento lo ejecuta otro ingeniero. Aquí no se cambió nada más.

---

## 0. Resumen para Chris

| Cap. | Puzle obligatorio (el único que frena) | Puzle opcional (premio grande) | Arma del capítulo |
|---|---|---|---|
| 1 Estación | **Tablero de 2 fusibles** (sala de máquinas) | **Caja fuerte 0712** (boletería) | Pistola en el mesón; **Mauser C96 en la caja fuerte** |
| 2 Las vías | **Válvulas de combustible 2·3·1** (locomotora) | **Estuche 16008** (vagón) → llave del maquinista + cartuchos | **Escopeta** en el portaequipaje del carabinero |
| 3 Buin | **Palancas del canal** (compuerta → desagüe) | — (la caja de mando 2100 es simple: la orden del día está al lado) | **Metralleta en el ARMERO del control militar** |
| 4 Maestranza | **Código 0427** (4:10 + 17 min) | **Rescate de Tomás** → llave del armero de la garita | **Rifle de francotirador en el ARMERO de la garita** |
| 5 Centro de Nos | **Panel de las 3 llaves de paso** (atrio) | **Palancas aislar → liberar → confirmar** → precinto del vagón | **Bazuca en el vagón de la escolta** |

Hoy hay 90 archivos en `data/puzzles/` (incluidos 4 `test_*`). Con este plan se borran **unos 26** (2 del cap. 1, 4 del cap. 2, 8 del cap. 4 y ~12 del cap. 5) y se agrega 1 (`maestranza_a7_armero`). Casi todos los que quedan son contenedores simples, como un casillero o un cajón con algo adentro.

**Por qué la metralleta NO va en la caja fuerte del cap. 1.** Una boletería rural de 1987 no guarda un fusil de asalto. Guarda la plata y, como mucho, el arma vieja del jefe de estación. En la caja fuerte va su **Mauser C96**, la pistola de herencia de Raúl, con balas 9 mm. Es la «cosa con sentido» de Chris. La **metralleta va donde corresponde: el armero de los milicos en el control de Buin (cap. 3).**

**Lanzagranadas** (`grenade_launcher`): sale de la campaña, porque ya hay una arma grande por capítulo. Se queda solo en `JEFE·PRUEBA`. Es decisión de Chris (ver §7). Si lo quiere de vuelta, reemplaza a la bazuca del cap. 5, no se suma.

Reglas que siguen todos los cambios:
- No se agrega ningún mueble a menos de 1.8 m de una puerta. Dos cambios incluso **liberan** puertas: `SupplyCabinet` de la garita y `Bench` de la garita.
- Ningún ítem importante queda en el piso.
- Todas las posiciones nuevas se probaron con `audit_visibility.gd` en una copia de trabajo, no en el repo.

Notación en las tablas:
- **[R]**: la sala necesita re-renderizar el fondo, porque el cambio toca `Props`/`Furniture`/`Details`.
- **[T]**: se debe actualizar un test.
- Lo que va en `Interactables` se ve en vivo y no necesita re-render.

---

## 1. Capítulo 1 — Estación

### 1.1 Qué se elimina
| Qué | Dónde | Queda en su lugar |
|---|---|---|
| `data/puzzles/station_cistern.tres` | `banos.py`: nodos `Valve`, `BathFuseBox`, `BathFuseBoxBody` (bloque metálico de 0.12 m que nadie ve) y el `leo_hint` con `hide_if="puzzle:station_cistern:valve_closed"` | El baño queda como sala de paso y de susto: espejo, inodoros, infectado. **El fusible se fue del baño.** |
| `data/puzzles/station_levers.tres` | `cabina_senales.py`: `SignalSequence`, `LeverFree/Diversion/Lock`, el examine `Diagram` del tablero y el Leo que lo explica | La cabina es la sala del **depósito de herramientas** (`SignalToolbox`, sin candado) y del atajo al andén sur. |
| `data/puzzles/station_office_coat.tres` **no se borra**; solo cambia su contenido | `oficina_jefe.py` `StaffWardrobe` | Da `handroll` en vez de `office_key`. |
| Ítem `office_key` + cerrojo `station_cabina_puerta` + cerrojo `office_desk` | `ticket_office.py:42` (puerta a la cabina), `cabina_senales.py:38`, `oficina_jefe.py:81` (`ChiefDeskDrawer`), `data/zones/station.tres` (puerta «Cabina de señales» de la boletería), `data/items/office_key.tres` | Puerta boletería→cabina **sin llave**. El cajón del jefe se abre libre. Antes de borrar `data/items/office_key.tres`, comprobar con `grep -rn office_key` que no queda nadie que lo use. |
| Nota `SignalDiagram` (boletería) | `ticket_office.py` | Se reemplaza por la nota de Rosa con la pista de la caja fuerte (§1.5). |
| Bandera `unlocked:station_cabina` | `south_platform.py:73` (`TrackExit`), `:86` (`RampBarrierLift`), `LeoTracks` (`show_if`) | Todo pasa a `unlocked:station_power`. |

### 1.2 Cadena final
```
OBJETIVO: salir al sur por la vía (TrackExit, andén sur)
 Boletería ── se ve la PISTOLA en el mesón (GuardPistol) ── se toma, sin candado
    │  (opcional) Caja fuerte negra al fondo + nota de Rosa encima ─► 0712 ─► MAUSER C96 + 9 mm
 Oficina del jefe ── cajón del escritorio (ChiefDeskDrawer) ─► FUSIBLE B
 Pasillo de servicio ── tranca caída (FallenBar) ─► Bodega
 Bodega ── cajón de la mesa de Raúl (TableDrawer) + su diario ─► FUSIBLE A + LLAVE DEL PORTÓN
 Sala de máquinas ── TABLERO de 2 fusibles (FuseBoard) ─► ENERGÍA (unlocked:station_power)
    ├─ se prenden los focos, se abre la caja de herramientas (MachineCache)
    ├─ cabina de señales accesible desde el andén sur ─► SignalToolbox (munición, libre)
    └─ andén sur: la pluma sube sola (RampBarrierLift)
 Andén sur ── portón (TrackExit: gate_key + station_power) ─► Capítulo 2
```
Puzles reales: **1 obligatorio** (tablero de fusibles) y **1 opcional** (caja fuerte).

### 1.3 Recompensas
- `pistol`: mesón de la boletería, como hoy.
- `mauser` + `ammo_9mm` 10: dentro de la caja fuerte (`SafeContents`).
- La munición 9 mm de la cabina y de la sala de máquinas no cambia.
- `handroll`: ropero del personal (`StaffWardrobe`), en vez de la llave.

### 1.4 Cambios ejecutables
| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Boletería | `ticket_office.py` `SafeContents` | `item_ids=("mauser", "ammo_9mm"), counts=(1, 10)`. El `required_flag="puzzle:station_safe:code_solved"` se mantiene. |
| Boletería | `ticket_office.py` puerta a la cabina (l. 42) | Quitar `key="office_key", lock_id="station_cabina_puerta"`. |
| Boletería | `ticket_office.py` `SignalDiagram` | Cambiar `doc_id` a `station_safe_note` (nuevo `data/documents/station_safe_note.tres`, texto §1.5). Misma posición `(3.05, 0.5, -2.35)`, sobre la caja fuerte. No se renombra el nodo. |
| Boletería | `data/zones/station.tres` | En la puerta «Cabina de señales» de `ticket_office`: `"key_item_id":""`, `"lock_id":""`. |
| Oficina | `oficina_jefe.py` `StaffWardrobe` | `item_ids=("handroll",)`. |
| Oficina | `oficina_jefe.py` `ChiefDeskDrawer` | Quitar `key_item="office_key", lock_id="office_desk"`. Contenido: `fuse_station_b`, sin cambios. Quitar el Leo con `hide_if="unlocked:office_desk"` (l. 87) o pasarle `hide_if="found:fuse_station_b"` si existe esa bandera; si no, borrarlo. |
| Bodega | `storeroom.py` `TableDrawer` | `item_ids=("gate_key", "fuse_station_a"), counts=(1, 1)`. Posición sin cambio: `audit_visibility` no la marca. |
| Baños | `banos.py` | Borrar `Valve`, `BathFuseBox`, `BathFuseBoxBody` y el `leo_hint` del estanque. **[R]** solo si `BathFuseBoxBody` estaba en el fondo; hoy está en `Interactables`, así que no hace falta. |
| Cabina | `cabina_senales.py` | Borrar `SignalSequence`, las 3 `Lever*`, el examine `Diagram` y su Leo (`hide_if="unlocked:station_cabina"`). `SignalToolbox`: quitar `required_flag`. Puerta l. 38: quitar `key`/`lock_id`. Las palancas se ven como palancas en el fondo: **[R]**, o dejarlas en el fondo como decorado oxidado (examine: «Las palancas están soldadas. Nadie mueve esto desde los 70.»). |
| Andén sur | `south_platform.py` | `TrackExit.required_flags = PackedStringArray("unlocked:station_power")`. `RampBarrierLift flag='"unlocked:station_power"'`. `LeoTracks show_if="unlocked:station_power"`. Cambiar el comentario de la l. 81. |
| Datos | `data/puzzles/station_cistern.tres`, `station_levers.tres` | Borrar. |
| Tests | `tests/systems_test.gd` `_p15_station_puzzles` (~l. 1191–1250) **[T]** | Quitar las comprobaciones de `station_cistern` y `station_levers`. Exigir: `TrackExit` con `station_power`; `SafeContents` con `mauser`; `TableDrawer` con `fuse_station_a`; `ChiefDeskDrawer` sin `key_item`. La receta `manivela_eje` se queda (es del cap. 4, ver §4). |
| Docs | `ui/options/solucion_texto.gd` | Regenerar con `python3 tools/make_solucion.py`. |

### 1.5 Textos
**Nota `station_safe_note` (sobre la caja fuerte), título «Papelito de Rosa»:**
> Raúl: la caja quedó con la clave nueva, la que usted dijo, la hora en que volvieron los pasajeros del de las 6:30. Yo la anoté en el libro, por si se le olvida. Adentro dejé su pistola vieja, la del abuelo. Ojalá no la necesite. — Rosa

Esto conecta con dos pistas que ya existen en la misma sala y en la anterior: el libro `ticket_log` («7:12 — Volvieron unos pasajeros…») y el reloj de la sala de espera parado en 7:12. Resultado: 0712.

**Diario de Raúl (`stationmaster_diary`), agregar al final:**
> Saqué un fusible del tablero y lo guardé en el cajón de la mesa, con la llave del portón. Mientras no haya luz, la pluma no sube y nadie sale a la vía. El otro quedó en mi escritorio. Que nadie me venga a decir que no hice nada.

**Leo en la sala de máquinas (`LeoFuses`, nuevo o reemplazo del actual), `hide_if="unlocked:station_power"`:**
1. «Leo: Ese tablero está muerto, Isabella. Le faltan dos piezas.»
2. «Leo: Raúl escribió que escondió fusibles. Uno en su escritorio y otro en la bodega.»
3. «Leo: El cajón del escritorio del jefe y el cajón de la mesa de la bodega. Pon los dos aquí.»

**Leo en la boletería (`LeoSafe`, nuevo, en `(2.2, 0, -1.6)`), `hide_if="puzzle:station_safe:code_solved"`:**
1. «Leo: Una caja fuerte. Rosa le dejó un papelito encima.»
2. «Leo: Habla de la hora en que volvieron los pasajeros. Está en el libro… y en el reloj.»
3. «Leo: 7:12. Prueba 0712.»

### 1.6 Orden de ejecución, cap. 1
1. `storeroom.py`, `oficina_jefe.py`, `south_platform.py`: el fusible pasa a la bodega y la salida pasa a `station_power`. 3 archivos.
2. `banos.py`, `cabina_senales.py` y borrar los 2 `.tres`. 4 archivos.
3. `ticket_office.py` + nuevo documento + `station.tres`: caja fuerte con Mauser y sin `office_key`. 3–4 archivos.
4. `systems_test.gd` + `make_solucion.py`. 2 archivos.

---

## 2. Capítulo 2 — Las vías

### 2.1 Qué se elimina
| Qué | Dónde | Queda en su lugar |
|---|---|---|
| `data/puzzles/cap2_cargo_panel.tres` | `galpon_carga.py` `CargoPanel` | El galpón es sala de recursos: `CargoStock` (cofre del altillo) con munición. |
| `data/puzzles/cap2_drain_cabinet.tres` + puzle de válvula `cap2_drain` | `cuarto_drenaje.py` `DrainValve`, `DrainCabinet`, `Water` (flag_toggle), `DrainNote`, `CabinetLabel` | El cuarto de drenaje queda como pasillo del atajo (escotilla de una vía), sin puzle. El agua queda en el fondo como charco. |
| `data/puzzles/cap2_signal_socket.tres`, `cap2_signal_levers.tres` | `switch_house.py` `SignalSocket`, `Switch*` (3 palancas), `SwitchSequence`, `SwitchPlan`, `LeoSwitch` | La caseta de cambios es la salida. El bastidor queda de fondo (examine). |
| Ítem `signal_pin` | `data/items/signal_pin.tres` y `chapter2_test.gd:56` | Se borra; solo lo usaban el cap. 2 y su test. **`fuse_10a` NO se borra**: lo usan `test_fuse_box.tres`, `puzzle_lab.py` y `levels_test.gd:181`. Solo sale del galpón. |
| Banderas `unlocked:tracks_power`, `tracks_pin`, `tracks_line`, `puzzle:cap2_drain:valve_closed` | `switch_house.py:49–55` (`PowerLamp`, luz, `TrackExit`) | `TrackExit` exige solo `unlocked:tracks_fire_out`. `PowerLamp` y la luz pasan a `unlocked:tracks_fire_out`: «al cortar el fuego, la línea vuelve». |

### 2.2 Cadena final
```
OBJETIVO: llegar a la caseta de cambios y seguir por la vía
 Tren descarrilado ── cabina con la placa "D-16008" (Cab, examine) + mapa (LostLuggage)
 Vagón ── ESCOPETA en el portaequipaje sobre el asiento del carabinero (CarabinerosShotgun)
    │  (opcional) estuche bajo el asiento del conductor: "clave = n.º del tren" ─► 16008
    │      ─► LLAVE DEL MAQUINISTA + 12 cartuchos + handroll ─► atajo al paso bajo nivel (convoy_side)
 Locomotora (sala de combustible) ── 3 VÁLVULAS en el muro este + placa de servicio "2 · 3 · 1"
    ─► se corta el fuego (unlocked:tracks_fire_out) ─► compartimento de herramientas (ToolCompartment)
 Caseta de cambios ── la lámpara ya está prendida ─► TrackExit ─► Capítulo 3
```
Puzles reales: **1 obligatorio** (válvulas) y **1 opcional** (estuche 16008). El galpón y el drenaje quedan como exploración con recursos.

### 2.3 Recompensas
- `shotgun`: portaequipaje del vagón. Hoy está en un asiento al 0% de visibilidad.
- `ammo_shells` 12 + `handroll`: dentro del estuche 16008, la recompensa del opcional.
- `CargoStock`: `ammo_shells` 6 + `ammo_9mm` 10, en vez de `fuse_10a`.

### 2.4 Cambios ejecutables
| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Vagón | `wagon_interior.py` `CarabinerosShotgun` | Posición `(-4.5, 2.05, 1.45)`: sobre el portaequipaje norte (y=2.0, z=±1.45), encima del asiento. **Verificado visible** (cámara que cubre el oeste). Mismo `rot`. |
| Vagón | `wagon_interior.py` `Handroll` | Borrar el nodo (estaba al 0%). El handroll entra al estuche. |
| Vagón | `wagon_interior.py` `ToolCaseCode` | Posición `(-3.3, 0.45, -1.1)`, a la altura del cojín y delante del estuche. **Verificado visible**. Hoy está en `(-3.3, 0, -0.85)` al 0%. |
| Vagón | `wagon_interior.py` `ToolCase` | `item_ids=("engineer_key", "ammo_shells", "handroll"), counts=(1, 12, 1)`. |
| Locomotora | `sala_locomotora.py` `Valve1..3` + `FuelSequence` | Mover a la pared este: `Valve1 (3.6, 0, -0.9)`, `Valve2 (3.6, 0, 0.0)`, `Valve3 (3.6, 0, 0.9)`. `FuelSequence` a `(3.0, 0, 0.0)`. **Las 3 verificadas visibles**. Hoy `Valve1` y `Valve3` quedan fuera de cuadro en el muro sur. |
| Locomotora | `sala_locomotora.py` (nuevo, en `Interactables`) | Dibujar las válvulas en vivo, porque `lever.gd` no tiene malla. Por cada `i` en 1..3 con `z ∈ (-0.9, 0, 0.9)`: `k.block("ValveWheel%d" % i, "Interactables", (3.85, 1.1, z), (0.08, 0.45, 0.45), "paint_red", solid=False)` y `k.label("ValveNum%d" % i, "Interactables", (3.8, 1.55, z), str(i), 26, (0.95, 0.9, 0.75), rot=(0, -math.pi/2, 0))`, más un caño `k.block("FuelPipe", "Interactables", (3.9, 1.1, 0.0), (0.06, 0.12, 2.4), "rust", solid=False)`. |
| Locomotora | `sala_locomotora.py` `ServicePlate` | Mover a `(3.75, 1.35, -1.5)`, en la pared este junto a las válvulas, para que la pista esté donde está el candado. Si `audit_visibility` la marca, dejarla en `(-0.8, 0.9, 2.9)`, que hoy se ve. |
| Locomotora | `sala_locomotora.py` `LeoValves` | Posición `(2.6, 0, 0.0)`. Textos en §2.5. |
| Galpón | `galpon_carga.py` | Borrar `CargoPanel`. `CargoStock`: `item_ids=("ammo_shells", "ammo_9mm"), counts=(6, 10)`. |
| Drenaje | `cuarto_drenaje.py` | Borrar `DrainValve`, `DrainCabinet`, `Water`, `DrainNote`, `CabinetLabel` y la luz o malla de agua que dependa de `Water`. **[R]** si el gabinete está en el fondo. |
| Caseta | `switch_house.py` | Borrar `SwitchSequence`, `Switch*`, `SignalSocket`, `SwitchPlan`, `LeoSwitch`. `PowerLamp`: `"unlocked:tracks_fire_out"`; su luz `required_flag='"unlocked:tracks_fire_out"'`. `TrackExit.required_flags = PackedStringArray("unlocked:tracks_fire_out")`. Agregar un examine `Switchframe` en el centro: texto en §2.5. |
| Datos | `data/puzzles/cap2_cargo_panel.tres`, `cap2_drain_cabinet.tres`, `cap2_signal_socket.tres`, `cap2_signal_levers.tres`, `data/items/signal_pin.tres` | Borrar. |
| Tests | `tests/chapter2_test.gd` **[T]** | Quitar las comprobaciones de las alas B y C (l. ~52 y ~56: fusible, clavija, palancas). Exigir: `TrackExit` con 1 bandera; `CarabinerosShotgun.position.y > 1.9`; `ToolCase` con `engineer_key` y `ammo_shells`. |

### 2.5 Textos
**`ServicePlate` (`loco_fuel_plate`):**
> PLACA DE SERVICIO — CORTE DE COMBUSTIBLE. En caso de incendio, cerrar en este orden: 2 (alimentación), 3 (retorno), 1 (purga). Cerrar la purga antes provoca contrafuego. — FF.CC. del Estado.

**`LeoValves`, `hide_if="unlocked:tracks_fire_out"`:**
1. «Leo: Huele a petróleo quemado. Esas tres ruedas rojas cortan el combustible.»
2. «Leo: La placa de al lado dice el orden. No es uno-dos-tres.»
3. «Leo: Dos, tres, uno. Gira la del medio, la de la derecha y la de la izquierda.»

**`ToolCaseLook` (examine, sin cambio de posición):**
> Un estuche metálico bajo el asiento del conductor. Candado de cinco números. En la tapa, con plumón: «clave = n.º del tren». La locomotora tenía su número pintado en la cabina.

**`Switchframe` (examine nuevo en `switch_house.py`, posición `(0.0, 0, -1.6)`):**
> El bastidor de los cambios está trabado en «vía libre al norte». Alguien lo dejó así antes de irse. La lámpara volvió cuando se apagó el fuego.

---

## 3. Capítulo 3 — Buin

### 3.1 Qué se elimina
| Qué | Dónde | Queda en su lugar |
|---|---|---|
| Válvula `buin_pump` (`ReturnValve`, `cistern_valve` a 2 m de altura) | `caseta_bomba.py:28` | `BatteryCabinet` se abre libre: llegar a la caseta ya cuesta el puzle del canal. |
| `MilitaryAssaultRifle` (pickup suelto en la caja de armas) | `buin_checkpoint.py` | La metralleta pasa al **ARMERO**, que es el `SupplyLocker` actual con su etiqueta. |
| `HuntingMauser` | `buin_shed.py` | El Mauser se va al cap. 1. En su lugar: `ammo_rifle` 15 sobre la misma mesa `(3.9, 0.82, 0.6)`. |
| Bandera `puzzle:buin_pump:valve_closed` | `caseta_bomba.py:33` | Se borra el `required_flag` de `BatteryCabinet`. |

No se borra ningún `.tres` de puzle (la válvula usa `puzzle_id` en línea), salvo el **cambio de contenido** de `buin_control_cache.tres` vía el generador.

### 3.2 Cadena final
```
OBJETIVO: hablar con Paz por la radio del galpón
 Control militar ── orden del día en la carpa ("21:00") + CAJA DE MANDO al lado ─► 2100 (simple, misma sala)
    ─► sube la barrera + libreta "CANAL SANITARIO — 4"
    ─► se abre el ARMERO ─► METRALLETA + 30 balas de fusil
 Galpón ── Rosa tras la puerta (RosaDoor) ─► talked:rosa
 Canal de riego ── plano del canal en la misma sala ─► PALANCAS compuerta → desagüe ─► se vacía
 Caseta de la bomba ── gabinete de baterías (libre) ─► CELDA DE RADIO
 Galpón ── instalar batería (RadioSocket) ─► Radio ─► Capítulo 4
```
Puzles reales: **1 obligatorio** (canal). El 2100 cuenta como «simple»: la pista está en la misma carpa y Leo lo dice en el nivel 3.

### 3.3 Recompensas
- **`assault_rifle` (la metralleta) + `ammo_rifle` 30: ARMERO del control militar.** Un armario de armas de un puesto del Ejército es el lugar más lógico de todo el juego para un fusil de asalto, y se abre con la clave del mando.
- `handroll` + `ammo_9mm` 8 (el contenido actual del `SupplyLocker`) pasan al `HarvestCrate` del patio de cosecha (ya libre), sumados a lo que tiene. La `StorageChest` no se toca: es el baúl de guardado.
- `ammo_rifle` 15 en la mesa del galpón, donde estaba el Mauser.

### 3.4 Cambios ejecutables
| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Control | `buin_checkpoint.py` `SupplyLocker` | `item_ids=("assault_rifle", "ammo_rifle"), counts=(1, 30)`. Se mantienen posición `(-7.8, 0, -1.6)` (**hoy visible**), `required_flag="unlocked:buin_control_clear"` y `kind="locker"`. Agregar encima, en `Interactables`: `k.label("ArmoryLabel", "Interactables", (-7.8, 2.1, -1.6), "ARMERO", 22, (0.9, 0.85, 0.6), rot=(0, math.pi/2, 0))`. Ajustar `rot` según el muro; el casillero da al este. |
| Control | `buin_checkpoint.py` `MilitaryAssaultRifle` | Borrar el pickup. La `WeaponCrate` (mueble) queda vacía como decorado: «Cajas de fusiles vacías. Se llevaron todo menos lo que quedó bajo llave.» (examine `WeaponCrateLook` en `(-3.6, 0, -2.4)`). |
| Control | `buin_checkpoint.py` `ControlFolder` | `solved_text`: ver §3.5 (menciona el armero). |
| Galpón | `buin_shed.py` `HuntingMauser` | Cambiar a `k.pickup("HuntingMauser", (3.9, 0.82, 0.6), "ammo_rifle", 15, …)`. Se mantiene el nombre del nodo para no romper partidas. |
| Galpón | `buin_shed.py` `Radio` | `required_flags` sin cambio (`talked:rosa`, `buin_control_clear`, `buin_radio_power`). La libreta del mando da la frecuencia, así que tiene sentido. |
| Bomba | `caseta_bomba.py` | Borrar `ReturnValve`. `BatteryCabinet`: quitar `required_flag`. Si `PumpLog` hablaba de cerrar el retorno, cambiar su texto (§3.5). |
| Patio | `patio_cosecha.py` `HarvestCrate` | Sumar `handroll` 1 + `ammo_9mm` 8 a su contenido. |
| Zona | `zone_buin.py` | Sin cambio: `canal_riego → caseta_bomba` sigue con `buin_canal`. |
| Tests | `tests/chapter3_test.gd` **[T]** | Donde se compruebe `MilitaryAssaultRifle`, `HuntingMauser` como `mauser` o la válvula `buin_pump`: exigir `SupplyLocker` con `assault_rifle` y `BatteryCabinet` sin `required_flag`. |

### 3.5 Textos
**`ControlFolder.solved_text`:**
> La caja de mando se abre. Afuera, el motor de la barrera zumba y el brazo sube. Adentro hay una libreta: «CANAL SANITARIO — 4». Al fondo de la carpa, el candado del ARMERO hace clic.

**`LeoControlBox` (3 niveles):**
1. «Leo: Esa cajita metálica tiene un teclado, Isabella. Y abre más que la barrera.»
2. «Leo: Los soldados anotaban todo con su hora. Mira la orden del día.»
3. «Leo: La orden es de las 21:00. Escribe 2100. Después revisa el ARMERO.»

**`PumpLog` (`buin_pump_log`):**
> Bitácora de la bomba. 3 de abril: retorno cerrado, bomba detenida. Saqué la batería de la radio del fundo y la guardé en el gabinete, para que no la roben. Si el canal se llena, la caseta no se puede pisar. — Don Iván.

---

## 4. Capítulo 4 — Maestranza

Se mantienen los **3 sellos** del guion (`maestranza_sello_azul/rojo/verde`, contados en `game_state.gd`) y las puertas `dos_sellos`/`tres_sellos`. Lo que cambia es que **cada sello cuesta un paso**, no cinco.

### 4.1 Qué se elimina
| Qué | Dónde | Queda en su lugar |
|---|---|---|
| `maestranza_a2_archivador`, `maestranza_a4_validar` + ítem `maestranza_sello_goma` | `maestranza_oficina.py` `OfficeCabinet`, `ValidateParte` | **`AdminControl` (0427) da directo `maestranza_sello_azul`**. El sello sale del cajón del control: «el timbre azul está adentro». |
| `maestranza_b5_cierre` (palancas V→R→C) | `maestranza_pasillo_cuarentena.py` `LeverRejas/Cierre/Ventilacion` | **`QuarantineControl` (llave de cuarentena) da directo `maestranza_sello_rojo`**. |
| `maestranza_c4_registro`, `maestranza_c5_reja`, `maestranza_c5_caja_b`, `maestranza_c7_desvio` + ítems `eje_oxidado`, `manija_reja`, `maestranza_fusible_b` | `maestranza_fosa.py` `InspectionLog`, `ServiceGrate`, `GridBox`, `LeverDesvio`, `LeverBloqueo`; `maestranza_cuarto_herramientas.py` `ToolChest` (manivela) | **`MainBoard` pide 1 fusible (`maestranza_fusible_a`, cajón de componentes) y da `maestranza_sello_verde`**. La fosa queda como sala de combate con munición. |
| `maestranza_a6_armario` (`SupplyCabinet`, a 1 m de la puerta E) | `maestranza_guardia.py` | Se borra y **libera la puerta este**. Su contenido pasa al gabinete de la radio. |
| `Bench` + `GuardSniperRifle` | `maestranza_guardia.py` | Lo reemplaza el **ARMERO** de la garita (opcional, llave de Tomás). |
| `WorkshopGrenadeLauncher` + pickup `Grenades` | `maestranza_taller.py` | Lanzagranadas fuera de la campaña (ver §7). Las granadas se cambian por `ammo_rifle` 10. |
| Banderas `maestranza_parte_habilitado`, `maestranza_control_cuarentena`, `maestranza_energia`, `maestranza_reja_fosa` | todos los consumidores (ver la tabla) | Desaparecen. |

Ojo con la **receta `manivela_eje`**, que `systems_test.gd` usa en `_p15`. Si el ingeniero borra `manivela`/`eje_oxidado`, debe borrar también la receta (`data/recipes/…manivela…`) y su comprobación. Si no, que la deje como dato sin uso. **Recomiendo borrarla**: así `audit_progression.py` no muestra ítems huérfanos.

### 4.2 Cadena final
```
OBJETIVO: juntar 3 sellos y abrir el patio de maniobras
 Garita ── pizarra de recepción: "tren de Buin salió 4:10 · trayecto 17 min" ─► tablero de llaves ─► LLAVE DE LA OFICINA
 Oficina ── CONTROL con teclado ─► 0427 ─► SELLO AZUL                          (PUZLE OBLIGATORIO)
 Enfermería ── casillero marcado con cinta amarilla ─► LLAVE DE CUARENTENA (+ suero en el botiquín)
 Pasillo de cuarentena ── CONTROL DE CUARENTENA (cinta amarilla) ─► SELLO ROJO
 Taller ── cajón de componentes ─► FUSIBLE ─► TABLERO PRINCIPAL ─► SELLO VERDE
    (2 sellos: puesto sanitario · 3 sellos: patio de maniobras ─► jefe ─► Capítulo 5)

 (OPCIONAL) Vestuario ── casillero ─► llave de la rejilla ─► Tomás
           ─► darle el SUERO (TomasCare) ─► Tomás te da la LLAVE DEL ARMERO
           ─► Garita ── ARMERO ─► RIFLE DE FRANCOTIRADOR + 15 balas de fusil
```
Puzles reales: **1 obligatorio** (0427: suma la hora de la pizarra y el trayecto) y **1 opcional** (Tomás → armero). Los sellos rojo y verde son «llave a la vista → mueble obvio».

### 4.3 Recompensas
- **`sniper_rifle` + `ammo_rifle` 15: ARMERO de la garita**, cerrado con llave. La llave la tiene Tomás: él era el guardia de la garita y la lleva colgada. Ayudar a Tomás es lo que la entrega.
- Gabinete de la radio: `maestranza_bateria_radio` + `handroll` + `ammo_9mm` 10 (lo que tenía `SupplyCabinet`).
- `TomasGift`: `maestranza_llave_armero` + `handroll`. La 9 mm pasa al armero o se queda; da lo mismo.

### 4.4 Cambios ejecutables (`data_maestranza.py` regenera los `.tres`; no se editan a mano)
| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Datos | `data_maestranza.py` `ITEMS` | Borrar `maestranza_sello_goma`, `eje_oxidado`, `manija_reja`, `maestranza_fusible_b`, `manivela` (si está ahí). Agregar `("maestranza_llave_armero", "Llave del armero", "Llave chica con un cordón verde. «ARMERO — GARITA».", <kind llave>, True, ("maestranza_armero",))`. Copiar `kind` y la forma de la tupla de `maestranza_llave_oficina`. |
| Datos | `data_maestranza.py` `puzzle(...)` | Borrar `a4_validar`, `b5_cierre`, `c5_reja`, `c7_desvio`. `c6_tablero`: `items=["maestranza_fusible_a"]`. Borrar en `CONTAINERS` las entradas `a2_archivador`, `a6_armario`, `c4_registro`, `c5_caja_b`. `c3_herramientas` se queda (cambia su contenido). Agregar el contenedor `maestranza_a7_armero`. Borrar a mano los `.tres` viejos de `data/puzzles/maestranza_*`, porque el generador no borra. |
| Garita | `maestranza_guardia.py` `Bench`, `GuardSniperRifle` | Borrar. **[R]** (el banco está en `Props`). |
| Garita | `maestranza_guardia.py` (nuevo) | `p = fix(k, "S", 3.2, "GuardArmory", "ARMERO", w=1.0, kind="locker", mat="metal")` y `k.container("GuardArmory", p, "maestranza_a7_armero", item_ids=("sniper_rifle", "ammo_rifle"), counts=(1, 15), key_item="maestranza_llave_armero", lock_id="maestranza_armero", reach=1.3)`. **Verificado visible**. A 5.2 m de la puerta S y a 2.8 m de la puerta E. **[R]** |
| Garita | `maestranza_guardia.py` `RadioCabinet` | Hoy está en `(4.4, 0, -2.2)` al 0%, tapado por el balcón. Pasarlo a `p = fix(k, "S", 0.6, "RadioCabinet", "RADIO", kind="cabinet", mat="metal")`, **verificado visible** y a 2.6 m de la puerta S (x=-2.0). Alternativa verificada: `fix(k, "W", -2.2, …)`. Contenido: `("maestranza_bateria_radio", "handroll", "ammo_9mm"), (1, 1, 10)`. **[R]** |
| Garita | `maestranza_guardia.py` `SupplyCabinet` | Borrar. Libera la puerta E. **[R]** |
| Garita | `maestranza_guardia.py` `ReceptionBoard` (texto) | Ver §4.5: debe decir 4:10 **y** 17 min. |
| Oficina | `maestranza_oficina.py` | Borrar `OfficeCabinet` y `ValidateParte`. `AdminControl`: `unlock_id='"maestranza_sello_azul"'`, `solved_text` en §4.5. Cambiar el comentario l. 4 y la pista de l. 27 (quitar «después valida el parte con el sello»). **[R]** por el archivador. Si el archivador queda en el fondo como mueble, sin nodo, no hace falta: el nodo es `Interactables`. |
| Pasillo cuarentena | `maestranza_pasillo_cuarentena.py` | `QuarantineControl`: `unlock_id="maestranza_sello_rojo"`. Borrar `LeverRejas`, `LeverCierre`, `LeverVentilacion` (y la secuencia, si existe nodo). `SecurityCabinet`: sin cambio (`dos_sellos`). |
| Tomás | `maestranza_cuarentena_tomas.py` `TomasGift` | `item_ids=("maestranza_llave_armero", "handroll"), counts=(1, 1)`. `TomasCare.solved_text`: §4.5. Ya no da el orden de palancas. |
| Taller | `maestranza_taller.py` `MainBoard` | `unlock_id="maestranza_sello_verde"`, `prompt="INSTALAR FUSIBLE"`. Borrar `WorkshopGrenadeLauncher`. `Grenades` → `item "ammo_rifle", 10` (se mantiene el nombre del nodo). |
| Herramientas | `maestranza_cuarto_herramientas.py` `ToolChest` | Contenido `ammo_shells` 8, en vez de la manivela. Se mantiene el nodo. |
| Fosa | `maestranza_fosa.py` | Borrar `InspectionLog`, `ServiceGrate`, `GridBox`, `LeverDesvio`, `LeverBloqueo` y su secuencia. Agregar en `Interactables` `k.examine("PitLevers", (3.8, 0, 3.4), [texto §4.5])` donde estaban las palancas. |
| Docs del cap. | `data_maestranza.py` `DOCS` | Reescribir las notas que piden manija, eje o validar el parte. Textos en §4.5. |
| Tests | `tests/chapter4_test.gd` **[T]** | l. 52 (validar) → `AdminControl.unlock_id == "maestranza_sello_azul"`. l. 55/57 (palancas) → `QuarantineControl.unlock_id == "maestranza_sello_rojo"`. l. 68 → `MainBoard` con 1 ítem y `sello_verde`. l. 71/73/74 (fosa) → borrar. l. 93/96 → `GuardArmory` con `sniper_rifle` y `lock_id maestranza_armero`; `TomasGift` con la llave. Revisar también la lista `WINGS`. |
| Tests | `tests/systems_test.gd` **[T]** | Quitar la receta `manivela_eje` si se borra (ver §4.1). |

### 4.5 Textos
**`ReceptionBoard` (pizarra de la garita):**
> RECEPCIÓN DE CARGA. Tren especial desde Buin: salió 4:10. Trayecto hasta la maestranza: 17 min. Al llegar, anotar la HORA DE LLEGADA en el control de la oficina. — Turno noche.

**`AdminControl.solved_text`:**
> El control acepta la hora: 04:27. Se abre una gaveta. Adentro está el timbre de la administración y una hoja que ya trae el SELLO AZUL estampado. La guardas.

**`QuarantineControl.solved_text`:**
> La llave de cinta amarilla gira. El panel de cuarentena se enciende en rojo y escupe una ficha de liberación: SELLO ROJO. Detrás del vidrio, alguien golpea despacio.

**`MainBoard.solved_text`:**
> El fusible entra con un chasquido. Las luces del taller parpadean y la impresora del tablero saca la autorización de patio: SELLO VERDE.

**`TomasCare.solved_text`:**
> Tomás respira mejor. «Gracias, niña… Yo cuidaba la garita. Toma: la llave del armero. Hay un rifle con mira. No dejes que esas cosas se te acerquen.»

**`PitLevers` (examine en la fosa):**
> Las palancas del desvío están cortadas con esmeril. Alguien quiso asegurarse de que ningún tren saliera de aquí.

**Leo en la oficina (`LeoAdmin`), `hide_if="unlocked:maestranza_sello_azul"`:**
1. «Leo: El control pide una hora, Isabella.»
2. «Leo: En la pizarra de la garita: a qué hora salió el tren y cuánto tardó.»
3. «Leo: 4:10 más 17 minutos. 0427.»

**Leo en la garita, junto al armero (`LeoArmory`), en `(3.2, 0, 1.6)`, `hide_if="found:sniper_rifle"`:**
1. «Leo: Un armero con candado. Los guardias guardaban algo grande ahí.»
2. «Leo: La llave no está en el tablero. La tenía el guardia de turno.»
3. «Leo: El guardia era Tomás. Si lo ayudas, quizás te la dé.»

---

## 5. Capítulo 5 — Centro de Nos

Se mantiene el **panel de las 3 llaves de paso** (A·B·C) del atrio: es el puzle obligatorio y el que cierra el guion. Cambia que **cada llave de paso sale de un solo mueble**, sin tableros intermedios.

### 5.1 Qué se elimina
| Qué | Dónde | Queda en su lugar |
|---|---|---|
| `nos_a4_tablero_custodia`, `nos_a4_llave_paso`, `nos_a4_muestra`, `nos_a3_armario` (si solo daba tubo o muestra) + ítems `nos_muestra_elias`, `nos_tubo_esteril`, `nos_sello_custodia` | `nos_sala_muestras.py` `CustodyBoard`, `SafeDrawer`, `BioCabinet`; `nos_laboratorio_humedo.py` `TubeCabinet` | **`CustodyDrawer` (archivo, código 1708) da directo `nos_llave_paso_investigacion`** (llave A). |
| `nos_b3_fusible`, `nos_b2_repuesto`, `nos_b4_tablero_cierre_clinico`, `nos_b4_llave_paso` + ítems `nos_fusible_frio`, `nos_tarjeta_cierre` | `nos_camara_fria.py` `ClinicBoard`, `SafeDrawer`; `nos_quirofano.py` `ServiceSpare` | **`ThermalCabinet` (llave del frío) da directo `nos_llave_paso_atencion`** (llave B). |
| `nos_b_arma` (`IsolatedCabinet` + `IsolatedLabel`) | `nos_camara_fria.py` | La bazuca se va al vagón (opcional). |
| `nos_c3_acoplador`, `nos_c4_enclavamiento_tablero`, `nos_c4_llave_paso` + ítems `nos_acoplador`, `nos_cinta_codigo`, `nos_cinta_calibrada`, `nos_modulo_enclavamiento` + receta `nos_cinta` | `nos_control_contencion.py` `InterlockBoard`, `SafeDrawer`; `nos_transferencia.py` `SpareCabinet`, `TransferDiagram`, `CalibrationNote` | **`ModuleCabinet` (llave de celda) da directo `nos_llave_paso_contencion`** (llave C). |
| Banderas `nos_llave_investigacion`, `nos_llave_atencion`, `nos_llave_contencion`, `nos_enclavamiento_listo` | `nos_atrio.py` (Paz), `nos_laboratorio_humedo.py` `ReagentCabinet`, `nos_enfermeria.py` `ReceptionDesk`, `nos_mortuorio.py` `GuardedList`, `nos_celdas.py` `ObservationBox`, `nos_anden_vagon.py` `Seal` | Los «retrocesos» (`ReagentCabinet`, `ReceptionDesk`, `GuardedList`, `ObservationBox`) quedan **libres**. Paz cuenta las llaves de paso por los contenedores que las dan (§5.4). El precinto usa una bandera nueva de las palancas. |

### 5.2 Cadena final
```
OBJETIVO: instalar las 3 llaves de paso en el panel del atrio y escuchar la cinta de Paz
 Atrio ── PANEL "AUTORIZACIÓN · A · B · C" a la vista en el muro norte ─► Paz explica las 3 alas
 Ala A: Laboratorio húmedo ── tablero de llaves ─► LLAVE DEL ARCHIVO
        Archivo ── asiento 15 con la nota de fechas (Seat15) ─► CAJÓN 1708 ─► LLAVE DE PASO A
 Ala B: Enfermería ── casillero frío ─► LLAVE DEL FRÍO
        Cámara fría ── ARMARIO TÉRMICO ─► LLAVE DE PASO B
 Ala C: Celdas ── consola de control ─► LLAVE DE CELDA
        Control de contención ── ARMARIO DE MÓDULOS ─► LLAVE DE PASO C
 Atrio ── PANEL (3 llaves) ─► nos_tres_llaves ─► cinta final de Paz ─► jefe ─► final

 (OPCIONAL) Control de contención ── diagrama en la pared + 3 PALANCAS aislar → liberar → confirmar
           ─► se suelta el precinto del vagón ─► Andén del vagón ─► MUESTRA + BAZUCA + 2 cohetes
```
Puzles reales: **1 obligatorio** (panel de 3 llaves, con el 1708 como código simple en la misma sala) y **1 opcional** (palancas → vagón).

### 5.3 Recompensas
- **`bazooka` + `ammo_rockets` 2: en el vagón precintado, junto a la muestra.** Era la escolta militar del traslado. Tiene sentido que el arma más grande del juego esté con lo que el Ejército vino a custodiar, y queda como premio del opcional justo antes del jefe.
- `nos_p_carro` (`EmergencyCart` del preaislamiento): cambiar `ammo_grenades` 2 por `ammo_rockets` 1.
- Retrocesos libres: `ReagentCabinet`, `ReceptionDesk`, `GuardedList`, `ObservationBox` (`ammo_rifle` 10) se mantienen con su contenido.

### 5.4 Cambios ejecutables (`data_nos.py` regenera; borrar a mano los `.tres` sobrantes)
| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Datos | `data_nos.py` `ITEMS` | Borrar `nos_muestra_elias`, `nos_tubo_esteril`, `nos_sello_custodia`, `nos_fusible_frio`, `nos_tarjeta_cierre`, `nos_acoplador`, `nos_cinta_codigo`, `nos_cinta_calibrada`, `nos_modulo_enclavamiento`. Borrar la receta `nos_cinta`. |
| Datos | `data_nos.py` `puzzle(...)` | Borrar `nos_a4_tablero_custodia`, `nos_b4_tablero_cierre_clinico`, `nos_c4_enclavamiento_tablero`. Se mantienen `nos_a2_codigo_fechas` (1708), `nos_c4_secuencia_enclavamiento` (aislar, liberar, confirmar) y `nos_h1_panel_tres_llaves`. |
| Atrio | `nos_atrio.py` `KeysPanel` | `fix(k, "N", 4.0, …)` en vez de `-4.0`. Hoy queda 0% visible, tapado por la escalera de la galería. **Verificado visible** en N 4.0 (también en N 3.0). A 4 m de la puerta N (x=0). **[R]** |
| Atrio | `nos_atrio.py` Paz (l. 34 y 39) | `count_flags` y `hint_flags` = `PackedStringArray("puzzle:nos_a2_cajon_custodia:taken", …)`. **Antes, comprobar en `container.gd` qué bandera deja un contenedor vaciado.** Si no deja ninguna, agregar `unlock_id` a los 3 contenedores (`nos_llave_a`, `nos_llave_b`, `nos_llave_c`) y usar `unlocked:nos_llave_a/b/c`. Esa es la opción recomendada. |
| Archivo | `nos_archivo.py` `CustodyDrawer` | `item_ids=("nos_llave_paso_investigacion",)`; `unlock_id="nos_llave_a"` si se elige esa opción. |
| Muestras | `nos_sala_muestras.py` | Borrar `CustodyBoard`, `SafeDrawer`, `BioCabinet`. `CalibrationCabinet` (sushi) se queda. **[R]** si los muebles de `fix()` están en `Props`. |
| Lab. húmedo | `nos_laboratorio_humedo.py` | Borrar `TubeCabinet`. `ReagentCabinet`: quitar `required_flag`. |
| Enfermería | `nos_enfermeria.py` `ReceptionDesk` | Quitar `required_flag`. |
| Quirófano | `nos_quirofano.py` | Borrar `ServiceSpare` y `MaintenanceNote` (hablaba de la tarjeta). `InstrumentTray` se queda. |
| Cámara fría | `nos_camara_fria.py` | `ThermalCabinet`: `item_ids=("nos_llave_paso_atencion",)` (+ `unlock_id="nos_llave_b"`). Borrar `ClinicBoard`, `SafeDrawer`, `IsolatedCabinet`, `IsolatedLabel`. **[R]** |
| Mortuorio | `nos_mortuorio.py` `GuardedList` | Quitar `required_flag`. |
| Celdas | `nos_celdas.py` `ObservationBox` | Quitar `required_flag`. |
| Control | `nos_control_contencion.py` | `ModuleCabinet`: `item_ids=("nos_llave_paso_contencion",)` (+ `unlock_id="nos_llave_c"`). Borrar `InterlockBoard` y `SafeDrawer`. Palancas (`LeverLiberar/Aislar/Confirmar`): `unlock_id="nos_precinto_vagon"` y **sin** `required_flag`. Agregar al lado `k.note("InterlockDiagram", (q[0], 1.3, q[2]), "nos_diagrama_transferencia", paper_scale=0.65, reach=1.3)`, en el mismo muro de las palancas, para que la pista quede donde está el candado. **[R]** si `InterlockBoard` usaba `fix()`. |
| Transferencia | `nos_transferencia.py` | Borrar `SpareCabinet`, `TransferDiagram` y `CalibrationNote`. La sala queda de paso. |
| Vagón | `nos_anden_vagon.py` `Seal` | `item_ids=("nos_muestra_vagon", "bazooka", "ammo_rockets"), counts=(1, 1, 2)`, `required_flag="unlocked:nos_precinto_vagon"`. Correr `audit_visibility -- nos_anden_vagon` para confirmar `(-1.0, 0, 1.2)`. No lo verifiqué. |
| Preaislamiento | `data_nos.py` contenedor `nos_p_carro` | `ammo_grenades` → `ammo_rockets` 1. |
| Tests | `tests/chapter5_test.gd` **[T]** | l. 57/62/64 (custodia), l. 68/71 (cierre clínico), l. 177/179 (enclavamiento), l. 183/187 (bazuca en cámara fría): reemplazar por «cada armario da su llave de paso», «palancas sin `required_flag` y con `nos_precinto_vagon`» y «`Seal` con `bazooka`». |

### 5.5 Textos
**`nos_diagrama_transferencia` (reescrito, se pega junto a las palancas):**
> PROTOCOLO DE LIBERACIÓN DEL VAGÓN DE TRASLADO. 1) AISLAR la línea de contención. 2) LIBERAR el precinto magnético. 3) CONFIRMAR en consola. Fuera de este orden, el precinto vuelve a cerrarse. Material de escolta a bordo: no retirar sin orden.

**Paz (`state_talk`, línea de pista):**
> «Isabella, el panel pide tres llaves de paso: A, B y C. Cada jefe de ala guardaba la suya en su propio mueble: el archivo, la cámara fría y el control de contención. Tráelas y yo te hablo desde la cinta.»

**`ThermalCabinet` (examine o `locked_text`):**
> Armario térmico. «LLAVE B — ATENCIÓN CLÍNICA». La cerradura tiene escarcha. Necesita la llave del frío de la enfermería.

**Leo en el control (`LeoInterlock`), `hide_if="unlocked:nos_precinto_vagon"`:**
1. «Leo: Esas palancas no son para el panel, Isabella. Son para el vagón de afuera.»
2. «Leo: El papel de la pared dice el orden. Y dice "material de escolta".»
3. «Leo: Aislar, liberar, confirmar. Después anda al vagón.»

---

## 6. Armas, munición y curación por capítulo

| Arma | Capítulo | Dónde | Por qué ahí | Candado |
|---|---|---|---|---|
| `pistol` | 1 | Mesón de la boletería | Arma de partida, a la vista | Ninguno |
| `mauser` | 1 | Caja fuerte de la boletería | Herencia del jefe de estación: lo único valioso que guardaría | Código 0712 (opcional) |
| `shotgun` | 2 | Portaequipaje del vagón, sobre el asiento del carabinero | El carabinero muerto la dejó arriba | Ninguno |
| `assault_rifle` | 3 | ARMERO del control militar | Armario de armas del Ejército | Código 2100 (simple) |
| `sniper_rifle` | 4 | ARMERO de la garita | Arma del guardia; la llave la tiene Tomás | Llave (opcional) |
| `bazooka` | 5 | Vagón precintado de la escolta | Material de la escolta del traslado | Palancas (opcional) |
| `grenade_launcher` | — | Solo en `JEFE·PRUEBA` | Sobra: ya hay un arma grande por capítulo | — |

Arma grande por capítulo: escopeta (2), metralleta (3), rifle (4), bazuca (5). El cap. 1 solo tiene pistolas. **Se cumple el máximo de 1.**

Munición: `data/ads_config.gd` da munición por tipo, así que sacar el lanzagranadas no rompe nada. Revisar que `ammo_grenades` no quede en ninguna sala de campaña: `grep -rn ammo_grenades tools/level_gen/`. Solo puede quedar en `puzzle_lab.py` o en las salas de prueba.

Curación: cada handroll que se mueve está indicado en su capítulo. No se pierde ninguno. El total por capítulo queda igual o +1 en el cap. 1 (ropero).

Actualizar `docs/GDD.md` §5 (distribución de armas) con la tabla de arriba.

---

## 7. Decisiones para Chris (antes de ejecutar)
1. **Lanzagranadas fuera de la campaña.** Alternativa: que reemplace a la bazuca en el vagón del cap. 5.
2. **Tomás pasa a ser opcional.** El sello rojo ya no necesita su orden de palancas. Si el guion exige verlo sí o sí: la `QuarantineControl` se abre con una llave que da Tomás en `TomasGift` (cambiar `MarkedLocker` a `handroll`). Así Tomás vuelve a ser obligatorio y el francotirador queda como premio por el suero.
3. **GUION_FINAL dice «sin llave a la vista»** en algunas alas. Este plan pone llaves en muebles visibles por pedido de Chris («una llave que se ve sobre un mueble reconocible»). Manda el pedido de Chris.
4. **Se mantienen los 3 sellos (cap. 4) y las 3 llaves de paso (cap. 5)** porque son estructura del guion. Cada uno cuesta un mueble.

---

## 8. Orden de ejecución global (prioridad → archivos)
| # | Paso | Archivos |
|---|---|---|
| 1 | **Cap. 1**: fusible fuera del baño, salida con `station_power`, Mauser en la caja fuerte, sin `office_key` (§1.6) | ~10 (`storeroom.py`, `oficina_jefe.py`, `south_platform.py`, `banos.py`, `cabina_senales.py`, `ticket_office.py`, `station.tres`, 1 doc nuevo, 2 `.tres` borrados) |
| 2 | **Cap. 2**: escopeta y candado visibles, válvulas al muro este, sin galpón/drenaje/clavija | 8 (`wagon_interior.py`, `sala_locomotora.py`, `galpon_carga.py`, `cuarto_drenaje.py`, `switch_house.py`, 4 `.tres` + 1 ítem borrados) |
| 3 | **Cap. 4**: sellos directos, armero de la garita, radio visible, puerta E libre | 8 generadores + `data_maestranza.py` + 8 `.tres` borrados |
| 4 | **Cap. 5**: una llave de paso por mueble, panel visible, bazuca al vagón | 12 generadores + `data_nos.py` + ~12 `.tres` borrados |
| 5 | **Cap. 3**: metralleta al armero, sin válvula de bomba | 4 (`buin_checkpoint.py`, `buin_shed.py`, `caseta_bomba.py`, `patio_cosecha.py`) |
| 6 | Tests: `systems_test.gd`, `chapter2/3/4/5_test.gd` | 5 |
| 7 | Re-render de fondos **[R]**: `cabina_senales`, `cuarto_drenaje` (si aplica), `maestranza_guardia`, `maestranza_oficina`, `nos_atrio`, `nos_sala_muestras`, `nos_camara_fria`, `nos_control_contencion` | 8 PNG |
| 8 | `python3 tools/make_solucion.py`, `python3 tools/puzzle_inventory.py`, `docs/GDD.md` §5 | 3 |

Verificación al final de cada paso:
1. `python3 tools/audit_progression.py`. No debe aparecer ningún `unlocked:*` nuevo sin productor. Los falsos positivos conocidos (`talked:*`, `code_solved`, `nos_jefe_derrotado`) quedan.
2. `$GODOT --headless --path . -s res://tools/audit_visibility.gd -- <sala tocada>`
3. `GODOT=… ./tools/run_tests.sh` (11 pruebas).

Antes de regenerar, avisar a Chris: hay cambios suyos en curso en `roomkit.py` (`_open_door_gaps`) y en varios `.tscn`. Primero hay que mezclar eso para no pisarlo.
