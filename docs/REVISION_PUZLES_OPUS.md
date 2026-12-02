# Revisión de puzles y escenarios de «Paine»: diagnóstico y cambios ejecutables

> Revisión de diseño del 2026-12-02, hecha sobre el repositorio tal como está: los generadores `tools/level_gen/*.py`, `data/**/*.tres`,
> `levels/kit/interact/*.gd`, el inventario `docs/REVISION_PUZLES_INVENTARIO.md`, `GUION.md`, `GUION_FINAL.md` y `GDD.md`.
> No ejecuté Godot ni cambié nada fuera de este documento. Lo ejecuta Claude Code.
>
> **Convenciones de las tablas de cambios.** `[R]`: toca geometría que está dentro del fondo prerenderizado. Hay que borrar
> `assets/backgrounds/<sala>/` en el mismo commit y volver a renderizar con `tools/prerender/render_queue.sh` (ver «Restricciones»).
> `[T]`: obliga a actualizar una prueba (`tests/…`). Si no lleva marca, es un cambio de datos, texto o interactuable y no necesita render.
> Los nodos se nombran como en el generador. **No renombres nodos que ya existen** (las banderas guardadas usan la ruta del nodo, ver
> `ARCHITECTURE.md`): quitar un nodo o crear uno nuevo es seguro, renombrarlo no.

---

## 0. Lo que Chris ve en el teléfono, explicado

Chris tiene razón en las cuatro quejas, y casi todo viene de cinco causas que se repiten en todos los capítulos:

1. **Los puzles se armaron para cumplir un contrato** («tres sellos por capítulo», «≥ 3 retrocesos premiados»), no por lo que haría
   alguien en ese lugar. Por eso hay casilleros que «necesitan electricidad», armarios que se abren al estampar un sello, una batería
   bloqueada por la presión de una bomba y una salida a pie que exige «alinear el cambio de vías».
2. **Hay pistas que contradicen al candado o que lo resuelven en la misma sala.** Ejemplos: el diario de Raúl dice que la llave está en la
   mesa de la bodega, pero está en el casillero 04. La cabina de señales muestra el orden «2, 1, 3» junto a las mismas palancas. La nota
   del drenaje pide el orden contrario al que acepta el juego.
3. **Cuatro códigos salen de «un reloj detenido»** (0712, 0648, 2100 y 0427). Uno incluso dice «alguien lo detuvo a propósito».
   Además, `detail.dress` cuelga un reloj de pared en **todas** las salas, así que la única pista buena del juego (el reloj de las 7:12)
   se pierde entre otros 30 relojes.
4. **Los muebles no parecen lo que son.** Hay 22 contenedores sin mueble dibujado (`container(...)` sin `kind`) y en los capítulos 4 y 5
   todos los muebles son el mismo bloque verde de `mz.fix()` con un rótulo (un «CAJÓN DE SEGURIDAD» de 1,9 m de alto). A la vez, el
   relleno automático llena las salas de archivadores, casilleros y cajas **que no se registran**, y en el capítulo 1 hay muebles
   **a escala 0,42–0,48**: máquinas de bebidas, bancas y archivadores en miniatura.
5. **No se ve nada al resolver.** El fuego del tren sigue ardiendo después de cortar el combustible, la «energía» del capítulo 2 no
   enciende nada y las palancas no se mueven. Muchas banderas solo existen en la lógica.

Además encontré dos fallas que **rompen el juego**:

- **Los capítulos 4 y 5 (28 salas) no tienen ninguna máquina de escribir para guardar ni baúl.** Hay nueve `typewriter_desk` de adorno
  que parecen puntos de guardado y no lo son, uno de ellos en la «sala segura» del puesto sanitario.
- **En el capítulo 1 el tercer sello se salta.** La llave de servicio abre la puerta boletería→cabina con `lock_id="station_cabina"`, que es
  la misma bandera que exige la salida. Con abrir esa puerta, las palancas y la caja fuerte quedan sin uso.

---

## 1. Hallazgos que cruzan todos los capítulos

### 1.1 Variedad de puzles: antes y después

| Tipo | Cap. 1 | Cap. 2 | Cap. 3 | Cap. 4 | Cap. 5 | Problema |
|---|---|---|---|---|---|---|
| Código | 0712 (reloj) | 0648 (reloj) | 2100 (reloj detenido) | 0427 (reloj detenido «a propósito») | 1708 (fecha) | Cuatro veces el mismo truco. |
| Palancas en secuencia | 1 | **3** | **3** | 2 | 1 | Diez en total; en 6 el orden está escrito en la misma sala. |
| Tablero de objetos | 1 | 2 | 1 | 5 | 4 | Bien, pero en el cap. 5 se consumen piezas que no se entienden (pinza quirúrgica). |
| Contenedores | 6 | 4 | 4 | 14 | 16 | 22 son invisibles o un bloque sin forma. |

**Después de esta revisión.** Cada capítulo tiene un código con una deducción distinta: 0712 sale del reloj, 16008 del número del tren,
2100 de la hora de la orden, 0427 de una suma (4:10 + 17 min) y 1708 de comparar fechas. Las palancas bajan de 10 a 7 y siempre tienen la
pista en otra sala o en un texto que se razona. Hay dos puzles nuevos de válvula de una sola acción (con `cistern_valve.gd`, que ya existe)
y uno de candado en la salida.

### 1.2 Cambios mínimos de motor (justificados, cinco scripts y dos ayudantes)

No se inventa tecnología. Son *exports* que faltan para que cada puzle tenga su propio texto y su efecto visible.

| Archivo | Cambio | Por qué |
|---|---|---|
| `levels/kit/flag_toggle.gd` (nuevo, ~25 líneas) | `extends Node3D`; `@export var flag: String`; `@export var visible_when_set := true`. En `_ready` y con un `Timer` de 0,4 s (igual que `flag_lift.gd`) pone `visible = GameState.has_flag(flag) == visible_when_set`. | Es la causa y efecto visible: apagar el fuego, encender focos, bajar el agua o ver la palanca en su nueva posición. Hoy solo existen `flag_light.gd` (luz) y `flag_lift.gd` (barrera). |
| `levels/kit/interact/container.gd` | `@export_multiline var locked_text := ""`. Si falta `required_flag`, dice `locked_text` (o el texto actual si está vacío). | Hoy todos los contenedores bloqueados dicen «falta resolver el mecanismo que lo protege». El jugador no sabe qué falta. |
| `levels/kit/interact/lever.gd` | `@export_multiline var solved_text := "Las palancas quedaron en el orden correcto. El mecanismo se abrió."` y usarlo en `RESULT_SOLVED`. | Cada secuencia tiene que contar qué cambió («afuera sube la pluma», «el fuego baja»). |
| `levels/kit/interact/cistern_valve.gd` | `@export_multiline var done_text := "Cerré la llave de paso. El agua dejó de correr."`. El `prompt` ya es *export* (`interactable.gd:8`). | Se reutiliza como válvula de una acción en los cap. 1, 2 y 3. Hoy el texto dice «cisterna» siempre. |
| `levels/kit/interact/chapter_exit.gd` | `@export var key_item: ItemData`, `@export var lock_id := ""` y `@export_multiline var locked_text := ""`. Si hay llave y falta `unlocked:<lock_id>`: con la llave, pone la bandera, consume la llave y dice «Usé: …». Sin la llave, dice `locked_text` y retorna. Después revisa `required_flags` como ahora. | En el cap. 1 la salida **es** una reja con candado. Hoy no se puede expresar sin un truco que dé texto equivocado. |
| `tools/level_gen/roomkit.py` | `container(..., locked_text=None, prompt=None)`, `lever(..., required_flag="", blocked_text="", solved_text="")` y `interact(...)` sin cambios. | Para pasar los *exports* nuevos desde los generadores del cap. 1–3. |
| `tools/level_gen/mz.py` | `lever(..., solved="")`. `fix(..., kind=None, face=None)`: con `kind`, llama a `k.furniture(kind, name, (o[0], 0, o[2]) adelantado al muro, face=…)` en vez del bloque verde. La cara se elige así: N→`+z`, S→`-z`, W→`+x`, E→`-x`. `link(...)` pasa `sign=marker or Door.LABELS` del destino a `door_frame`. | Muebles reconocibles y un cartel sobre cada puerta de los cap. 4 y 5. |

### 1.3 Relleno automático: de dónde salen los accesorios sin sentido

`tools/level_gen/detail.py` (`dress`) se llama en **casi todas** las salas, y `mz.fill_walls()` le suma más. Cambios en `detail.py`:

| Línea actual | Cambio exacto | Efecto |
|---|---|---|
| `k.prop("Clock", "Detail", "wall_clock", …)` | **Quitar.** Los relojes se ponen a mano, solo donde cuentan la historia. | El reloj de 7:12 vuelve a ser **el** reloj. |
| `# --- Ventanas con reja…` (3 ventanas luminosas en el muro norte) | Nuevo parámetro `windows=True`. Pasar `windows=False` en salas interiores o subterráneas: `cuarto_drenaje`, `banos`, `sala_maquinas`, `storeroom`, `maestranza_fosa`, `maestranza_pasillo_cuarentena`, `nos_*` salvo `nos_atrio`. | Se acaban las ventanas iluminadas que dan a la tierra. |
| `WallLantern%d` (farol de exterior) | Solo si `theme in ("corridor", "storage")` **y** la sala es exterior (nuevo parámetro `outdoor=False`). | Se acaban los faroles de andén dentro de un quirófano. |
| `pool = [... "cot", "office_desk", "park_bench", "sandbags", "wine_barrel", …]` (relleno `extra`) | Cambiar `pool` por `THEMES[theme]["items"]`, el mismo tema de la sala, y limitar `extra = min(extra, 12)`. | Se acaban las camas, bancas de plaza y barriles de vino al azar. Hoy `cuarto_drenaje` tiene `extra=66` en 8×6 m y `maestranza_cuarto_herramientas` tiene `extra=70` + `fill=16` en 7×5 m. |
| `THEMES["bathroom"]["items"]` | Quitar `filing_cabinet`, `locker_row` y `plant_pot`; dejar `shelf_unit`, `notice_board` y `extinguisher`. | Un baño no tiene archivadores. |

En `mz.py`, `FILL` queda en `["crate", "shelf_unit", "extinguisher", "cable_drum", "oil_barrel"]` (se van `park_bench`, `plant_pot`,
`sandbags`, `tire` y `ladder`). Para el capítulo 5 se pasa `fill=0` en todas las salas: es un laboratorio, no una bodega.

**Regla de legibilidad (anotarla en `docs/GDD.md`):** *en una sala, ningún mueble decorativo puede ser del mismo tipo que un mueble
registrable de esa sala.* Si el registrable es un casillero, no se ponen `locker_row` de relleno. Si es un archivador, no van
`filing_cabinet`. Lo mismo vale para el detalle solo de render (`tools/prerender/room_details.py`): no usar `drawer_cabinet`,
`metal_tool_chest`, `vintage_cabinet_01` ni `old_military_crate` a menos de 3 m de un contenedor real.

### 1.4 Restricciones de ejecución

- **55 salas tienen fondo prerenderizado** (`ls assets/backgrounds/`). Lo que se dibuja dentro del grupo `Interactables` se ve en vivo y
  no exige render (`ESTANDAR_DETALLE.md`). Todo lo demás exige borrar `assets/backgrounds/<sala>/` y volver a renderizar. Por eso
  el orden de ejecución (§7) hace primero lo que no necesita render y junta todo el render en un solo paso, **después del render
  que está corriendo ahora**.
- Un efecto visible en una sala prerenderizada (fuego, agua, foco) **solo** funciona si el objeto está en `Interactables`. Si hoy está
  en `Props` o `Details`, hay que moverlo `[R]`.
- **Dónde se edita cada texto:** los documentos y puzles de los cap. 1–3 se editan a mano en `data/documents/*.tres` y
  `data/puzzles/*.tres`. Los del cap. 4 salen de `tools/level_gen/data_maestranza.py` y los del cap. 5 de `tools/level_gen/data_nos.py`.
  Si se editan los `.tres` del 4 o el 5, `regenerar_todo.sh` borra el cambio.
- Las banderas nuevas o cambiadas pueden dejar raras las partidas guardadas en el capítulo 1. Después de ejecutar, pedirle a Chris una
  **NUEVA PARTIDA** de prueba.

### 1.5 Coherencia de la historia (contradicciones encontradas)

| # | Contradicción | Dónde | Arreglo |
|---|---|---|---|
| H1 | Raúl escribe que la llave «queda en esta mesa» y Rosa que está «en la bodega», pero está en el casillero 04 del pasillo. | `stationmaster_diary`, `station_notice`, `service_corridor.py` | Llave de vuelta a la bodega, en el cajón de la mesa (cap. 1). |
| H2 | El «Diario de Jorge — Parte II» tiene fecha **sábado 13:35** en la Maestranza, pero Jorge murió el viernes por la mañana en la casa de cambios. | `data_maestranza.py` | Fecha «Jueves, 13:35» (escrito en un turno anterior). |
| H3 | El Dr. Elías se muerde el **viernes 06:12** en Nos y sube al tren de las **6:30 en Paine** (25 km al sur). | `nos_asiento15_registro` (`data_nos.py`) | «Jueves, 22:40». Vuelve a Paine esa noche y toma el primer tren. |
| H4 | Ana escribe «**anoche** se llevaron a mi Tomás», pero el tren salió el sábado a las 4:10. Además ella aparece en la lista del tren («fiebre») y dice que no le contó a nadie. | `worker_letter`, `evacuee_list` | «Esta madrugada…» y en la lista: «Pizarro, Ana — Buin — fiebre — NO SE PRESENTÓ». |
| H5 | La planilla dice que el choque fue a las 6:47–6:48 y el parte del maquinista en la locomotora dice «6:46: tras el choque». | `sala_locomotora.py` (`MaintenanceNote`) | 6:52. |
| H6 | El estuche se cerró con la clave **0648**, la hora del choque, a las 6:45, antes de que ocurriera. | `wagon_interior.py`, `cap2_code_0648.tres` | Clave = número del tren (16008). |
| H7 | Jorge escribe «Voy a cerrar la puerta por fuera», pero su cadáver está adentro de la casa de cambios. | `engineer_note`, `switch_house.py` | «Me quedo aquí adentro. Si me oyen golpear, no abran.» |
| H8 | La cinta final de Paz (sábado 19:32) está en el mesón del atrio **al llegar**, con Paz parada al lado. | `nos_atrio.py` | Que aparezca recién con las tres llaves (`required_flag`). |
| H9 | La lista de guardados ya dice «Rosa, boletería de Paine» en el ala B, y el GDD reserva el nombre para el peldaño 6 (registro de audio en preaislamiento). Ese peldaño **no existe** en el juego. | `nos_lista_guardados`, `nos_preaislamiento.py` | La lista describe sin nombrar. El registro «Rosa C.» va en preaislamiento. |
| H10 | El vagón sellado está en la Maestranza (cap. 4) y aparece en el Centro de Nos (cap. 5) sin explicación. | `nos_atrio.py` (pista de Paz) | Una línea de Paz (§6, textos). |
| H11 | Tomás **Muñoz** y Jorge **Muñoz**. Si es casualidad, confunde. Si es a propósito (Jorge sería el papá de Tomás), es un gran golpe que nadie usa. | — | **Decisión de Chris.** Propongo dejarlo como semilla, sin cambiar textos. |
| H12 | Geografía: viniendo de Paine, el Maipo se cruza **después** de Buin (entre Buin y Nos/San Bernardo), no antes. | `buin_bridge.py` (intro), `military_order` | **Decisión de Chris.** No toca puzles; lo anoto para que no se arrastre. |
| H13 | El GDD dice que el asiento 15 queda sin resolver en esta parte, pero el capítulo 5 implementado lo resuelve (Dr. Elías). | `GDD.md` («Decisiones tras P3» (3)) | **Decisión de Chris.** Que el GDD diga cuál de las dos versiones vale. |

---

## 2. Capítulo 1 — Estación de Paine

### 2.1 Diagnóstico por puzle

| Puzle / nodo | Veredicto | Razón |
|---|---|---|
| `SafeCode` 0712 (`ticket_office`) | **MANTENER** (código) / **AJUSTAR** (contexto) | Es la mejor pista del juego (reloj de la sala de espera + libro de Rosa), pero hoy no sirve: el orden de las palancas ya está escrito en la cabina, y hay relojes en todas las salas. |
| `SafeContents` + `SignalDiagram` | **AJUSTAR** | La copia del diagrama pasa a ser **necesaria**. Hoy hay 4 interactuables apilados en el mismo punto (2.8, 0, −2.5). |
| `Cistern` (`banos`) | **REEMPLAZAR** | Un fusible dentro del estanque de un WC no tiene sentido. Pasa a la caja de fusibles del baño, mojada por la filtración de la cisterna, y la válvula se queda. |
| `StaffWardrobe` → `office_key` | **MANTENER** | El abrigo del jefe en su armario, con la llave en el bolsillo, es creíble. |
| `Archive` (estante abierto **con llave**) | **AJUSTAR** | Un estante abierto no tiene cerradura. El mapa va en el estante, sin llave, y el fusible B va al **cajón inferior del escritorio**, donde lo ubican la nota de inventario y la descripción del ítem. |
| `FuseBoard` (`sala_maquinas`) | **MANTENER** + efecto | Bien planteado, pero hoy no enciende nada visible. |
| `MachineCache` | **MANTENER** | Retroceso razonable (con luz se ve el escondite). Hay que darle mueble. |
| Palancas `station_levers` (`cabina_senales`) | **AJUSTAR** | 1) El orden está en la misma sala (`examine Diagram`: «2, 1 y 3»). 2) La llave de servicio abre `station_cabina` y salta el puzle. 3) No mueven nada. Ahora: el diagrama original no está, piden energía y levantan la **pluma** de la rampa. |
| `SignalToolbox` → `signal_key` | **ELIMINAR** la llave | Es una «llave de la caja de herramientas» que sale de esa misma caja y no abre nada (`lock_ids` vacío). La caja queda con balas. |
| `Locker04` → `gate_key` | **REEMPLAZAR** | Contradice el diario y el aviso (H1), y ningún texto del juego lleva al «casillero 04» antes de ese candado. La llave vuelve al cajón de la mesa de Raúl, en la bodega, donde la cuida don Héctor. |
| `door_bodega_sur` / `door_sur_bodega` con `gate_key` | **AJUSTAR** | El candado de Raúl está en la **reja de la rampa a la vía** («para que no entren más desde la vía»). La puerta bodega↔andén sur pasa a tener pestillo interior (atajo de un solo lado). |
| `TrackExit` (3 banderas) | **AJUSTAR** | Hoy pide «llave del portón + energía + señales» sin razón visible. Ahora pide **candado** (`gate_key`) + **pluma arriba** (`station_cabina`, que necesita energía). |
| `Gate` andén norte (atajo) | **MANTENER** + texto | El texto «es un atajo de regreso» es lenguaje de diseñador. Y dos pistas de Leo llevan a usar ahí una llave que no sirve. |
| `FallenBar` | **MANTENER** + texto | Que sea la tranca de Raúl para encerrar a Héctor (le da historia). |
| `Vending` (`vending_noise`) | **ELIMINAR** la interacción | La bandera no la usa ningún sistema (`attenuate_footstep_radius` no tiene quien la llame). Encender una máquina ruidosa junto a un infectado dormido va contra la intuición. |

### 2.2 Cadena de progresión nueva

```
OBJETIVO: bajar a la vía por la rampa del ANDÉN SUR (H). Lo impiden un candado y la pluma del paso.

A Andén norte ─ ve el portón trancado (atajo desde H) ─► B Sala de espera
   pista: reloj 7:12 + aviso de Rosa («llave en la bodega»)
B ─► C Boletería: pistola, libro (7:12), caja fuerte ─(0712)─► balas + COPIA DEL DIAGRAMA (2→1→3)
C ─► D Oficina del jefe: abrigo ─► llave de servicio ─► cajón del escritorio ─► FUSIBLE B
                         estante ─► MAPA · nota de inventario ─► «el otro fusible está en la caja del baño»
B ─► E Baños: oye el goteo sobre la caja de fusibles ─► cierra la llave de paso ─► registra la caja ─► FUSIBLE A
D ─► I Sala de máquinas: 2 fusibles ─► ENERGÍA (focos de I, J y H se encienden; compuerta I→F se libera)
D ─► J Cabina: marco del diagrama vacío ─► con energía + copia ─► 2→1→3 ─► «afuera sube la pluma»
A ─► F Pasillo: aparta la tranca de Raúl ─► G Bodega: don Héctor ─► cajón de la mesa ─► LLAVE DEL CANDADO + diario
G ─► H (pestillo interior) ─► reja de la rampa: candado (llave) + pluma arriba ─► FIN DEL CAPÍTULO
```

### 2.3 Tabla de cambios ejecutables

| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Andén sur | `south_platform.py` → `TrackExit` | Con el motor nuevo (§1.2): `key_item=gate_key`, `lock_id="gate_south"`, `locked_text` = texto 2.4-a y `required_flags=PackedStringArray("unlocked:station_cabina")`. `blocked_text` = 2.4-b. `[T]` `systems_test.gd` `_p15_station_puzzles`: la salida ahora usa esas dos condiciones. |
| Andén sur | `south_platform.py` (nuevo, en `Interactables`) | Reja de la rampa: `k.block("RampGate","Interactables",(5.0,0.9,-0.95),(1.6,1.8,0.06),"metal",solid=False)` + 5 barrotes `(0.04,1.8,0.04)`, envueltos en un `Node3D` con `flag_toggle.gd` (`flag="unlocked:gate_south"`, `visible_when_set=false`). |
| Andén sur | `south_platform.py` (nuevo) | Pluma: `k.prop("RampBarrier","Interactables","barrier",(5.6,0,-0.4))` + `k.interact("RampBarrierLift","flag_lift",(5.6,0,-0.4), flag='"unlocked:station_cabina"', target_name='"RampBarrier"')` (mismo patrón que `buin_checkpoint.py`). Examinar `RampBarrierLook` = 2.4-c. |
| Andén sur | `south_platform.py` → `door_sur_bodega` | Quitar `key="gate_key"`. `lock_id="station_bodega_sur"`, `one_way=True`, `one_way_origin=False`, `one_way_locked_text` = «La puerta de la bodega. El pestillo está por dentro.» |
| Bodega | `storeroom.py` → `door_bodega_sur` | Quitar `key`. `lock_id="station_bodega_sur"`, `one_way=True`, `one_way_origin=True`. Borrar el `locked_text` del casillero 04. |
| Bodega | `storeroom.py` (nuevo) | `k.container("TableDrawer",(2.55,0,1.6),"station_gate_locker",item_ids=("gate_key",),counts=(1,),reach=1.2)` (reutiliza el puzle; el id no cambia) + frente de cajón en `Interactables`: `k.block("TableDrawerFront","Interactables",(2.72,0.6,1.6),(0.04,0.16,0.5),"planks",solid=False)` y tirador `(2.70,0.6,1.6),(0.03,0.04,0.18),"rust"`. |
| Bodega | `storeroom.py` → `LeoKey` | Líneas de Leo 2.5-a. |
| Bodega | `data/documents/stationmaster_diary.tres` | Página 2 = texto 2.4-d. |
| Pasillo | `service_corridor.py` → `Locker04`, `Locker04Clue`, `LeoLocker04` | **Quitar** los tres nodos. |
| Pasillo | `service_corridor.py` → `Lockers` | Texto: «Casilleros del personal. Todos con candado.» / «De uno se asoma la manga de un uniforme con sangre.» |
| Pasillo | `service_corridor.py` → `DoorToStoreroom.locked_text` | «Alguien trancó esta puerta con una barra, desde este lado. Para encerrar a alguien adentro.» |
| Pasillo | `service_corridor.py` → `LeoBack` | Líneas 2.5-b. `show_item="gate_key"`, `hide_if="unlocked:gate_south"`. |
| Pasillo | `service_corridor.py` → `FuseBox` (examinar) | «Una caja de empalmes. Los cables están arrancados a tirones.» / «Aquí no hay fusibles.» (para no confundirla con el tablero de I). |
| Pasillo | `service_corridor.py` | `[R]` Quitar `WingFloor`, `WingNorthWall`, `WingWestWall`, `WingEastWall`, `WingCeiling` y la cámara `Wing`: es un ala tapiada por el muro sur del shell, a la que no se llega. Quitar de `own_props` todo lo que esté en `z=3.8` (queda fuera de la sala) y `LockerRow` (se monta sobre los casilleros dibujados). `detail.dress(..., z0=-0.5, z1=0.5)`. |
| Andén norte | `platform.py` → `Gate.locked_text` | «El portón al andén sur. Está trancado con una barra por el otro lado.» |
| Andén norte | `platform.py` → `LeoGateKey`, `LeoGateOpen` | Quitar `LeoGateOpen`. `LeoGateKey` = líneas 2.5-c, con `show_if='found:pistol'` y `hide_if='one_way_open:station_shortcut_1'`. |
| Sala de espera | `waiting_room.py` → `Vending` | Quitar el `interact("Vending","vending_noise",…)`. Poner `examine("VendingLook",(-3.6,0,-2.6),["La máquina de bebidas zumba sola.","Hay sangre en el vidrio, a la altura de la boca."])`. Anotar en el GDD que el PZ-07 se elimina. |
| Boletería | `ticket_office.py` → `Safe` (examinar) | **Quitar** (se apila con el teclado). En `SafeCode`: `failed_text` = «No. La perilla vuelve a cero.» y `solved_text` = «La caja fuerte se abre. Adentro hay balas y una hoja doblada.» |
| Boletería | `ticket_office.py` → `SignalDiagram` | Mover a `(2.8, 0.5, -2.35)` con `reach=0.9`. Revisar en el teléfono que antes de abrir el botón diga INTRODUCIR CÓDIGO, no LEER. |
| Boletería | `data/documents/station_signal_diagram.tres` | Páginas = texto 2.4-e. |
| Boletería | `ticket_office.py` → `DoorToCorridor`, `CorridorSign` | `marker="JEFATURA"`. `[R]` La etiqueta `CorridorSign` pasa de «SERVICIO» a «JEFATURA» (lleva a la oficina, no al pasillo). |
| Boletería | `ticket_office.py` → `door_boleteria_cabina`, `FrameCabin`, `from_signal_cabin` | `lock_id="station_cabina_puerta"`, `locked_text` = «La puerta de la cabina tiene chapa. Se abre con la llave de servicio del jefe.» `[R]` Mover la puerta y el marco a `z=-2.2` (hoy el escritorio del guardia tapa la mitad) y el *spawn* a `(-2.9,0.05,-2.2)`. Quitar `Filing`. |
| Boletería | `ticket_office.py` → `LeoCorridor`, `LeoGuardDesk` | Líneas 2.5-d. |
| Cabina | `cabina_senales.py` → `door_cabina_boleteria` | `lock_id="station_cabina_puerta"` y el mismo `locked_text` que la boletería. |
| Cabina | `data/items/office_key.tres` | `lock_ids = PackedStringArray("office_desk", "station_cabina_puerta")`. Descripción: «Llave del jefe de estación. Abre el cajón de su escritorio y la puerta de la cabina.» |
| Cabina | `cabina_senales.py` → 3 `Lever*` | `required_flag="unlocked:station_power"`, `blocked_text` = «Las palancas están trabadas. El panel no tiene energía.» y `solved_text` = 2.4-f. |
| Cabina | `cabina_senales.py` → `LeverLabel0..2` | Textos «1 · LIBRE», «2 · DESVÍO», «3 · BLOQUEO» (los números unen la copia con la palanca). `[R]` porque `SignalControls` está en el fondo. |
| Cabina | `cabina_senales.py` → `Diagram` (examinar) | «El marco del diagrama está vacío. Quedan cuatro chinches.» / «Alguien sacó la hoja. Tiene que haber una copia guardada.» `[R]` Quitar `DiagramPaper` (deja el marco vacío). |
| Cabina | `cabina_senales.py` → `SignalToolbox` | `item_ids=("ammo_9mm",)`, `counts=(6,)`. Borrar `data/items/signal_key.tres` (ningún archivo lo usa aparte de este). |
| Cabina | `cabina_senales.py` → `LeoSignals` | Líneas 2.5-e. |
| Cabina | `cabina_senales.py` → `door_cabina_sur.locked_text` | «La puerta al andén no abre: la chapa es eléctrica y no hay energía.» |
| Oficina | `oficina_jefe.py` → `Archive` | Quitar `key_item` y `lock_id`. `item_ids=("map_station",)`, `counts=(1,)`. |
| Oficina | `oficina_jefe.py` (nuevo) | `k.container("ChiefDeskDrawer",(-1.5,0,0.1),"station_office_archive",item_ids=("fuse_station_b",),counts=(1,),key_item="office_key",lock_id="office_desk",reach=1.2)` (reutiliza el puzle `station_office_archive`; el `Archive` pasa a usar uno nuevo `station_office_shelf.tres` de tipo 3). Quitar el examinar `ChiefDesk`. |
| Oficina | `data/puzzles/station_office_shelf.tres` (nuevo) | `id="station_office_shelf"`, `puzzle_type=3`. |
| Oficina | `oficina_jefe.py` → `LeoOfficeMap` | Posición `(-3.8,0,-1.4)`. Líneas 2.5-f. |
| Oficina | `data/documents/station_fuse_inventory.tres` | Texto 2.4-g. |
| Oficina | `data/items/fuse_station_b.tres` | Descripción: «Fusible de repuesto, envuelto en papel, del cajón del escritorio del jefe.» |
| Baños | `banos.py` → `Cistern` | **Quitar.** Nuevo `k.container("BathFuseBox",(-3.95,0,-1.3),"station_cistern",item_ids=("fuse_station_a",),counts=(1,),required_flag="puzzle:station_cistern:valve_closed",locked_text=<2.4-h>,reach=1.2)` + caja dibujada en `Interactables`: `k.block("BathFuseBoxBody","Interactables",(-4.42,1.5,-1.3),(0.12,0.55,0.42),"metal",solid=False)` y una gota (`decal` `damp_stain` vertical debajo). |
| Baños | `banos.py` → `Valve` | `prompt='"CERRAR LLAVE DE PASO"'` y `done_text` = «Cerré la llave de paso. La cisterna deja de gotear sobre la caja de fusibles.» |
| Baños | `banos.py` → `LeoFuseBathroom` | Líneas 2.5-g. |
| Baños | `data/items/fuse_station_a.tres` | `display_name` = «Fusible de 10 A (baños)». Descripción: «Fusible cerámico de la caja del baño. Está húmedo, pero sirve.» |
| Máquinas | `sala_maquinas.py` → `FuseBoard` | `solved_text` = «Los dos fusibles encajan. Bajo el interruptor: el tablero zumba y se encienden los focos de servicio.» `missing_text` = «Dos portafusibles vacíos. Placa: “Señales — 2 × 10 A”.» |
| Máquinas | `sala_maquinas.py` → `MainSwitch` (examinar) | **Quitar** (repite lo del tablero a 0,35 m). |
| Máquinas | `sala_maquinas.py` → `MachineCache` | `kind="toolbox"`, `face="+z"`, `locked_text` = «La caja del transformador tiene chapa eléctrica. Sin energía no suelta.» |
| Máquinas | `sala_maquinas.py` → `LeoFuses` | Líneas 2.5-h. |
| I, J, H | `sala_maquinas.py`, `cabina_senales.py`, `south_platform.py` (nuevo) | En cada sala, un foco emisivo en `Interactables` dentro de un `Node3D` con `flag_toggle.gd` (`flag="unlocked:station_power"`) + `OmniLight3D` con `flag_light.gd` (mismo flag). Es la luz que vuelve. |
| Todas | `docs/GDD.md` §«Capítulo 1» | Reescribir PZ-01 a PZ-08 y «Tres objetos de paso» con esta cadena. |

### 2.4 Textos listos para pegar

- **a · Reja de la rampa, sin llave:** «Una reja con cadena nueva y un candado cierra la rampa a la vía. Raúl escribió dónde dejó la llave.»
- **b · Salida con la pluma abajo:** «La pluma del paso está abajo y trabada. Se maneja desde la cabina de señales.»
- **c · Examinar la pluma:** «La pluma del paso de la rampa. Tiene un motor y un cable que va hacia la cabina de señales.» / «Sin luz, no se mueve.»
- **d · Diario de Raúl, página 2:** «Don Héctor se levantó. No fui capaz de dispararle: lo dejé encerrado aquí y tranqué la puerta del
  pasillo con una barra. Le puse candado a la reja de la rampa para que no suban más desde la vía. La llave quedó en el cajón de esta
  mesa. Si alguien quiere llegar a Santiago, hay que caminar por la vía hacia el norte. Que Dios los acompañe. — Raúl, jefe de estación»
- **e · Copia del diagrama (dos páginas):** «COPIA — PANEL DE LA CABINA. Pluma del paso de la rampa: con el tablero energizado, accionar en
  orden 2 → 1 → 3. Si se equivoca el orden, la pluma vuelve abajo.» / «(A lápiz) El original se mojó con la gotera y lo saqué del marco.
  Esta copia queda en la caja fuerte. — R.»
- **f · Palancas resueltas:** «Clac, clac, clac. Afuera, en el andén sur, algo metálico sube con un chirrido largo.»
- **g · Inventario de fusibles:** «Tablero de señales: dos fusibles de 10 A. Uno es el de la caja del baño; lo dejamos ahí porque la
  cisterna gotea encima. Cerrar la llave de paso antes de tocarlo. El repuesto está en el cajón inferior del escritorio del jefe (llave
  de servicio). — Mantenimiento»
- **h · Caja de fusibles del baño, bloqueada:** «La caja de fusibles del baño está empapada. La cisterna gotea justo encima: así no la abro.»
- **Aviso de la estación, página 2** (`station_notice.tres`): «Son las once. El tren no va a venir: lo dijeron por la radio, cerraron la
  línea en Buin. La pistola del guardia y sus balas quedaron en la boletería. La reja de la rampa, en el andén sur, tiene candado; Raúl
  dejó la llave en la bodega, al fondo del pasillo de servicio. — Rosa»

### 2.5 Líneas de Leo (N1 = lo que hace, no se muestra · N2 = frase vaga · N3 = AYUDA)

| Id | N1 (conducta) | N2 | N3 |
|---|---|---|---|
| a `LeoKey` (bodega) | Leo mira la mesa del rincón, detrás de don Héctor. | «Leo: Raúl escribió dónde dejó la llave.» | «Leo: Registra el cajón de la mesa de la bodega. Ahí está la llave del candado.» |
| b `LeoBack` (pasillo) | Leo camina hacia la bodega y mira atrás. | «Leo: El candado no está aquí. Está donde termina el andén.» | «Leo: Desde la bodega sal al andén sur y usa la llave en la reja de la rampa.» |
| c `LeoGateKey` (andén norte) | Leo mira el portón y luego la puerta de la sala de espera. | «Leo: Ese portón se traba del otro lado.» | «Leo: Al andén sur se llega por la bodega o por la sala de máquinas. Este portón se abre desde allá.» |
| d `LeoCorridor` (boletería) | Leo se sienta frente a la puerta de JEFATURA. | «Leo: El jefe tenía las llaves de todo.» | «Leo: Por JEFATURA llegas a la oficina. La bodega está al fondo del pasillo de servicio, desde el andén norte.» |
| d `LeoGuardDesk` (boletería) | Leo salta junto a la pistola. | «Leo: Rosa la dejó para alguien. Para ti.» | «Leo: Recoge la pistola y las balas del escritorio del guardia.» |
| e `LeoSignals` (cabina) | Leo mira el marco vacío del diagrama. | «Leo: Falta el dibujo. Alguien guardó una copia bajo llave.» | «Leo: La copia está en la caja fuerte de la boletería (0712). Con energía: palancas 2, 1 y 3.» |
| f `LeoOfficeMap` (oficina) | Leo olfatea el abrigo del armario. | «Leo: El jefe colgaba aquí su abrigo. Revisa los bolsillos.» | «Leo: En el abrigo está la llave de servicio. Abre el cajón del escritorio: ahí está el fusible.» |
| g `LeoFuseBathroom` (baños) | Leo mira el goteo sobre la caja de la pared. | «Leo: Mientras gotee, esa caja no se toca.» | «Leo: Cierra la llave de paso de la cisterna y después registra la caja de fusibles.» |
| h `LeoFuses` (máquinas) | Leo olfatea las dos ranuras vacías. | «Leo: Una pieza está mojada; la otra, guardada.» | «Leo: Un fusible está en la caja del baño y el otro en el cajón del escritorio del jefe.» |
| `LeoExitRamp` (nuevo, andén sur, `(4.3,0,-0.6)`, `hide_if="unlocked:gate_south"`) | Leo se sienta frente a la reja y levanta la vista hacia la pluma. | «Leo: Un candado y una pluma, Isabella. Dos cosas.» | «Leo: La llave del candado está en la bodega. La pluma sube desde la cabina, con energía.» |

### 2.6 Decoración sin sentido que se elimina (cap. 1, todo `[R]`)

| Sala | Quitar |
|---|---|
| `oficina_jefe` | `VendingMachine`, `WaitingSeat`, `ChiefTypewriter` (parece un punto de guardado), `ArchiveCrate2` y `WallClock`. El resto de `own_props` vuelve a escala **1,0** o se quita. |
| `banos` | `Desk` (máquina de escribir), `Vending`, `Bench` (banca de plaza), `Sign` (letrero de estación), `Plant`, `Clock`, `CrateA`, `CrateB`, `TowelRack` y `SoapShelf`. Se queda `CleaningLocker` (escala 1,0) y `Extinguisher`. |
| `cabina_senales` | `Typewriter`, `Bench`, `Plant`, `Sign`, `Poster`, `Crate`, `Clock` y `Filing` (archivador a escala 0,48). |
| `sala_maquinas` | `OfficeDesk`, `Filing`, `Radio` y `WallClock`. Los demás a escala 1,0. |
| `ticket_office` | `StationSign`, `Bench`, `Plant`, `NoticeBoard`, `WallClock` (segundo reloj a 3 m del de la sala de espera), `CrateA` y `CrateB` (junto a la caja fuerte) y `Filing`. |
| `storeroom` | `StationSign`, `Plant`, `WallClock`, `TravelPoster`, `Radio` y `LockerRow`. Los demás a escala 1,0. |
| `south_platform` | `WallClock`. En el detalle de render (`room_details.py`): `metal_tool_chest` ×2, `vintage_cabinet_01`, `steel_frame_shelves_01` ×2, `wine_barrel_01` y `tree_stump_01` (un tocón sobre un andén). |
| `platform` (render) | `korean_public_payphone_01` y `korean_fire_extinguisher_01` (rotulados en coreano: no es Chile), `dirty_football` y `WetFloorSign_01`. |
| `service_corridor` (render) | `WetFloorSign_01`. |

---

## 3. Capítulo 2 — Las vías

### 3.1 Diagnóstico por puzle

| Puzle / nodo | Veredicto | Razón |
|---|---|---|
| `LostLuggage` → mapa (`derailed_train`) | **MANTENER** + mueble | Bien ubicado al principio, pero en (−2.0, 2.15) **no hay maleta**: es un contenedor invisible. |
| `ToolCaseCode` 0648 + `ToolCase` | **AJUSTAR** | El conductor no podía cerrar el estuche a las 6:45 con la hora del choque (H6). Además es el segundo «reloj → código». Nueva clave: el número del tren, **16008**. |
| `ToUnderpass` (`engineer_key`) | **MANTENER** | Ruta alternativa con sentido (reja de EFE). |
| `FuelSequence` 2·3·1 (`sala_locomotora`) | **AJUSTAR** | Una «sala de ladrillo con pasarela» alrededor de una locomotora volcada en el campo no tiene sentido. Pasa a ser la **caseta de combustible** del desvío, cuyo estanque alimenta el fuego. La placa queda (puzle fácil al principio), pero el fuego **tiene que apagarse a la vista**. |
| `ToolCompartment` | **MANTENER** | Retroceso premiado lógico (no se toca un compartimento junto al petróleo encendido). |
| `CargoStock` → `fuse_10a` + `CargoPanel` | **AJUSTAR** | Hoy la energía no hace nada visible y la casa de cambios no la usa. Ahora alimenta el motor de las agujas. |
| `DrainSequence` bomba→compuerta | **REEMPLAZAR** | La nota pide lo contrario («vacíe primero el registro»). Habla de «manguera y abrazadera», que no existen. Y es la tercera secuencia de palancas del capítulo. Pasa a una **válvula de desagüe** de una acción. |
| `DrainCabinet` → `signal_pin` | **AJUSTAR** | Gabinete sumergido: se abre cuando baja el agua. Eso explica el bloqueo. |
| `SignalSocket` + `SwitchSequence` | **AJUSTAR** | Las palancas no piden la clavija ni la energía. El orden es el título del plano. Y no se dice por qué una persona a pie necesita el cambio de vías. |
| `TrackExit` (4 banderas) | **AJUSTAR** | Razón diegética: la reja de la vía está **enclavada al cambio** y el túnel norte arde hasta cortar el combustible. |
| Pickups `Rocket` (casa de cambios), `Grenades` (costado del convoy), `RifleAmmo` (tren descarrilado) | **ELIMINAR / cambiar** | Hay cohetes en el cap. 2, aunque la bazuca es del cap. 5, y granadas aunque el lanzagranadas es del cap. 4. Munición sin arma confunde al jugador. |

### 3.2 Cadena de progresión nueva

```
OBJETIVO: salir de la CASA DE CAMBIOS hacia el norte. La reja está enclavada al cambio y el túnel está en llamas.

Hub TREN DESCARRILADO: maleta ─► MAPA · costado de la locomotora: «D-16008» · fuego en la locomotora
 ├ A CASETA DE COMBUSTIBLE: placa 2·3·1 ─► válvulas ─► el fuego del hub y del túnel se apaga ─► tracks_fire_out
 │   └ retroceso: compartimento de herramientas (balas + handroll)
 ├ B INTERIOR DEL VAGÓN: planilla («Tren D-16008», «estuche bajo mi asiento») ─► 16008 ─► llave del maquinista (opcional)
 │   COSTADO ─► GALPÓN DE CARGA: estiba alta ─► fusible 10 A ─► tablero ─► ENERGÍA (focos de la casa de cambios) ─► tracks_power
 └ C PASARELA ─► CUARTO DE DRENAJE: gabinete bajo el agua ─► abrir desagüe ─► CLAVIJA
     PASO BAJO NIVEL (o reja con la llave del maquinista) ─► CASA DE CAMBIOS:
     clavija (necesita energía) ─► palancas DESVÍO→FRENO→NORTE ─► «la reja de la vía se destraba» ─► FIN (si el fuego está apagado)
```

### 3.3 Tabla de cambios ejecutables

| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Tren descarrilado | `derailed_train.py` → `LostLuggage` | Maleta en `Interactables`: `k.block("LostLuggageCase","Interactables",(-2.0,0.22,2.15),(0.75,0.44,0.45),"seat_fabric",solid=False)` + manilla `(0.25,0.05,0.05)`. `prompt` del contenedor: «ABRIR MALETA». |
| Tren descarrilado | `derailed_train.py` → `Cab` (examinar) | Añadir una tercera línea: «En el costado de la locomotora, pintado en blanco: D-16008.» |
| Tren descarrilado | `derailed_train.py` → `FireCab`, `FireMid` | `[R]` Mover a `Interactables` dentro de un `Node3D` con `flag_toggle.gd` (`flag="unlocked:tracks_fire_out"`, `visible_when_set=false`). Hacer lo mismo con su luz de fuego. Al volver se ve el humo sin llamas. |
| Tren descarrilado | `derailed_train.py` → `RifleAmmo` | Cambiar a `ammo_9mm`, 10. |
| Vía norte | `track_north.py` → `EastTunnel` | `[R]` El resplandor y el fuego del túnel van a `flag_toggle` igual que arriba. Texto: «La vía principal sigue por ese túnel. Adentro hay fuego: viene del petróleo del estanque del desvío.» / «Mientras arda, por ahí no se puede.» |
| Interior del vagón | `data/puzzles/cap2_code_0648.tres` | `code = "16008"` (no se renombra el archivo ni el `id`). |
| Interior del vagón | `wagon_interior.py` → `ToolCaseCode` | `failed_text` = «El candado no cede. Son cinco números.» y `solved_text` = «Clic. El estuche del conductor se abre.» |
| Interior del vagón | `wagon_interior.py` (nuevo examinar `ToolCaseLook` en `(-3.3,0,-0.5)`) | «Un estuche metálico bajo el asiento del conductor. Candado de cinco números.» / «En la tapa, con plumón: “clave = n.º del tren”.» |
| Interior del vagón | `wagon_interior.py` → `BrokenClock` | **Quitar** (otro reloj detenido que ahora despista). |
| Interior del vagón | `data/documents/conductor_log.tres` | Línea 6:45 = «6:45 — Guardo la llave del maquinista en el estuche, bajo mi asiento. Abre las rejas de EFE de la vía.» |
| Interior del vagón | `wagon_interior.py` → `LeoKey` | Líneas 3.5-a. |
| Caseta de combustible | `sala_locomotora.py` → `Kit(..., "Sala de la locomotora")` | `room_name` = «Caseta de combustible». Lo mismo en `Door.LABELS["sala_locomotora"]` («CASETA DE COMBUSTIBLE»), en `data/zones/tracks.tres` (`name` y `label`) y en `derailed_train.py` → `ToLocomotive.marker` («COMBUSTIBLE»). |
| Caseta de combustible | `sala_locomotora.py` → `MaintenanceNote` | Texto 3.4-a. |
| Caseta de combustible | `data/documents/loco_fuel_plate.tres` | Título «Placa del estanque del desvío». Texto 3.4-b. |
| Caseta de combustible | `sala_locomotora.py` → `Valve1..3` | `solved_text` = «La última válvula cierra. Afuera, el rugido del fuego baja hasta un crepitar.» |
| Caseta de combustible | `sala_locomotora.py` → `LeoValves` | Líneas 3.5-b. |
| Galpón de carga | `data/items/fuse_10a.tres` | Descripción: «Fusible de 10 A de repuesto, del material de servicio del D-16008.» |
| Galpón de carga | `galpon_carga.py` → `CargoPanel` | `solved_text` = «El fusible entra. Se oye un relé, lejos: la casa de cambios vuelve a tener corriente.» y `missing_text` = «Tablero de la carga: una ranura de 10 A vacía.» |
| Galpón de carga | `data/documents/cargo_manifest.tres` | Página 2: «Revisión pendiente: el fusible de repuesto va en la estiba alta. Este tablero alimenta el motor de agujas de la casa de cambios.» (se va «el carro sobre la marca»: no existe). |
| Cuarto de drenaje | `cuarto_drenaje.py` → `DrainSequence`, `PumpLever`, `GateLever` | **Quitar.** Nuevo `k.interact("DrainValve","cistern_valve",(-0.6,0,-2.5),puzzle_id='"cap2_drain"',prompt='"ABRIR DESAGÜE"',done_text='"Abrí la compuerta de desagüe. El agua baja con un gorgoteo y deja a la vista el gabinete."',reach="1.4")`. |
| Cuarto de drenaje | `cuarto_drenaje.py` → `DrainCabinet` | `required_flag="puzzle:cap2_drain:valve_closed"`, `locked_text` = «El agua tapa el gabinete hasta la cerradura. Hay que vaciar el canal.» `[T]` `chapter2_test.gd:43`: cambiar la bandera esperada. |
| Cuarto de drenaje | `cuarto_drenaje.py` → `Canal` | `[R]` Bloque `Canal` a `Interactables` con `flag_toggle` (`flag="puzzle:cap2_drain:valve_closed"`, `visible_when_set=false`). |
| Cuarto de drenaje | `data/documents/crossing_drain_note.tres` y `signal_cabinet_label.tres` | Textos 3.4-c y 3.4-d. |
| Cuarto de drenaje | `cuarto_drenaje.py` → `LeoDrain` | Líneas 3.5-c. |
| Casa de cambios | `switch_house.py` → `SignalSocket` | `required_flag="unlocked:tracks_power"`. `blocked_text` = «El bastidor no tiene energía. El motor de las agujas está muerto.» `missing_text` = «A la palanca NORTE le falta su clavija.» `solved_text` = «La clavija entra hasta el fondo. La palanca NORTE ya tiene de dónde agarrar.» |
| Casa de cambios | `switch_house.py` → `SwitchDesvio`, `SwitchFreno`, `SwitchNorte` | `required_flag="unlocked:tracks_pin"`, `blocked_text` = «Sin la clavija, el bastidor gira en falso.» y `solved_text` = «Las agujas se mueven afuera con un golpe seco. La reja de la vía se destraba.» |
| Casa de cambios | `data/documents/switch_plan.tres` | Página 2 = texto 3.4-e. |
| Casa de cambios | `switch_house.py` → `TrackExit.blocked_text` | Texto 3.4-f. |
| Casa de cambios | `switch_house.py` → `Rocket` | **Quitar.** |
| Casa de cambios | `switch_house.py` (nuevo) | Foco emisivo + `flag_light` con `flag="unlocked:tracks_power"` (la energía del ala B se ve aquí). |
| Casa de cambios | `data/documents/engineer_note.tres` | Página 2: «Yo no puedo seguir. Me mordieron en la mano y ya siento el frío del que hablaba Héctor. Me quedo aquí adentro. Si me oyen golpear, no abran. — Jorge Muñoz, maquinista del D-16008» |
| Casa de cambios | `switch_house.py` → `LeoDawn` | Agregar N3: «Leo: Guarda en la máquina de escribir antes de salir.» |
| Casa de cambios | `switch_house.py` (nueva pista `LeoSwitch` en `(0,0,-1.2)`, `hide_if="unlocked:tracks_line"`) | Líneas 3.5-d. |
| Costado del convoy | `convoy_side.py` → `Grenades` | Cambiar a `ammo_shells`, 4. |

### 3.4 Textos listos para pegar

- **a · Parte del maquinista (examinar):** «Parte del maquinista, 6:52: la cañería del estanque se cortó con el choque y el petróleo prende la
  locomotora.» / «“Primero aislar, después cortar, al final confirmar.” — J. Muñoz»
- **b · Placa del estanque:** «ESTANQUE DEL DESVÍO — CORTE DE EMERGENCIA: 2 · 3 · 1. 2: aislar estanque. 3: cerrar retorno.
  1: confirmar corte. Con el testigo rojo encendido, el combustible sigue llegando a la vía.»
- **c · Nota del encargado del paso:** «El canal se llena cuando la bomba pierde energía. El gabinete de señales queda bajo el agua: abrir la
  compuerta de desagüe antes de tocarlo. No arrancar la bomba con el canal lleno.»
- **d · Etiqueta del gabinete:** «GABINETE DE SEÑALES — PASO BAJO NIVEL. Clavija de repuesto del bastidor de cambios (palanca NORTE). No
  abrir con agua sobre la cerradura.»
- **e · Plano de cambios, página 2:** «Para dejar libre la línea norte: primero se deshace el DESVÍO, después se suelta el FRENO de aguja y
  al final se fija NORTE. La reja de la vía está enclavada al cambio: no abre si las agujas no están en N.»
- **f · Salida bloqueada:** «La reja de la vía no se mueve: está enclavada al cambio. Y allá al fondo, el túnel sigue ardiendo.»

### 3.5 Líneas de Leo

| Id | N1 | N2 | N3 |
|---|---|---|---|
| a `LeoKey` (vagón) | Leo se mete bajo el asiento y toca el estuche con la pata. | «Leo: El conductor eligió un número que no se le iba a olvidar.» | «Leo: La clave es el número del tren: 16008. Está en la planilla y en la locomotora.» |
| b `LeoValves` (combustible) | Leo mira la placa y retrocede del olor. | «Leo: Jorge dejó el orden escrito.» | «Leo: Lee la placa y mueve las válvulas en el orden 2, 3 y 1.» |
| c `LeoDrain` (drenaje) | Leo mira el agua hasta la cerradura del gabinete. | «Leo: Con tanta agua, esa puerta no se abre.» | «Leo: Abre la compuerta de desagüe y después registra el gabinete: ahí está la clavija.» |
| d `LeoSwitch` (casa de cambios) | Leo mira la ranura vacía del bastidor. | «Leo: La palanca del norte está coja. Y el motor, dormido.» | «Leo: Hace falta energía del galpón y la clavija del drenaje. Después: desvío, freno, norte.» |

### 3.6 Decoración sin sentido que se elimina (cap. 2)

| Sala | Quitar / cambiar |
|---|---|
| `cuarto_drenaje` | `[R]` `extra=66` → `extra=6`, con `windows=False` (está bajo la vía). |
| `pasarela_convoy` | `[R]` `extra=26` → `0`. Es una pasarela de 3,2 m a 2,6 m de altura: barriles, bancas y cajas no van ahí. |
| `galpon_carga` | `[R]` `extra=26` → `10`. |
| `sala_locomotora` | `[R]` `extra=34` → `8`. Tema `storage` en vez de `workshop` (bidones y tambores, no bancos de taller). |
| `switch_house` | `[R]` `extra=10` → `0`. Es una sala segura de 6×5 m y ya tiene catre, bastidor y escritorio. |

---

## 4. Capítulo 3 — Buin

### 4.1 Diagnóstico por puzle

| Puzle / nodo | Veredicto | Razón |
|---|---|---|
| `ControlFolder` 2100 + `CampClock` | **AJUSTAR** | Una «carpeta» con teclado no existe, y el reloj de campaña es el tercer reloj detenido. Pasa a ser la **caja de mando** del control (barrera + radio). La clave sale de la orden del día, y adentro está la frecuencia del canal sanitario, que es lo que la radio necesita. |
| `SupplyLocker` | **MANTENER** | Está dentro del control y abre con el mismo despeje. Coherente. |
| `AttendanceCabinet` → mapa | **MANTENER** | Bien ubicado. |
| `TractorCompartment` → `shed_key` | **AJUSTAR** | Contenedor invisible. Ana dice «gancho», Leo dice «cuelga» y el juego dice REGISTRAR. Pasa a ser la caja de herramientas del tractor, a la vista. |
| `ToShed` (llave del galpón) | **MANTENER** + texto | El texto «alguien lo trancó por dentro también» contradice que la llave abra la puerta. |
| `CanalSequence` compuerta→desagüe | **AJUSTAR** | Es la única secuencia de palancas que queda en el capítulo, pero el plano no da el orden (habla de una manguera que no existe). |
| `PumpSequence` + `BatteryCabinet` | **REEMPLAZAR** | Es la segunda secuencia de palancas seguida en la misma ala, y no explica por qué la batería está bloqueada. Pasa a una **válvula de retorno** de una acción: la batería es el arranque de la bomba. |
| `YardSequence` «marca / portón» + `HarvestCrate` | **ELIMINAR** las palancas | Una palanca llamada «marca» no mueve ningún carro: es un resto del carro con contrapeso descartado. La caja queda libre (opcional). |
| `RadioSocket` | **MANTENER** | Claro y con texto propio. |
| `Radio` (salida) | **AJUSTAR** | Hoy pide «el paso del control» sin razón. Ahora pide **frecuencia** (caja de mando), **batería** y hablar con Rosa. |
| `Clock` de la estación (4:10) | **AJUSTAR** (sin puzle) | Cuarto reloj «detenido». Pasa a ser una pizarra de salidas. |

### 4.2 Cadena de progresión nueva

```
OBJETIVO: hacer hablar a la radio del galpón (frecuencia + batería) después de encontrar a quien está encerrado.

PUENTE ─► CONTROL: orden del día (viernes 21:00) + registro («la caja pide la hora de la orden») ─► caja de mando 2100
          ─► la barrera sube + libreta «CANAL SANITARIO — 4» (buin_control_clear) ─► armario de suministros
ESTACIÓN (hub): mapa · lista del tren · pizarra «4:10 — SALIÓ»
 ├ BODEGA (oscura): carta de Ana ─► caja del tractor ─► LLAVE DEL GALPÓN ─► VIÑA ─► GALPÓN: Rosa (talked:rosa)
 └ POTRERO ─► CANAL: plano «cerrar compuerta, abrir desagüe» ─► baja el agua ─► CASETA: bitácora
          ─► cerrar el retorno ─► la bomba se detiene ─► gabinete ─► BATERÍA ─► radio del galpón ─► PAZ ─► FIN
```

### 4.3 Tabla de cambios ejecutables

| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Control | `buin_checkpoint.py` → `ControlFolder` | `solved_text` = «La caja de mando se abre. Afuera, el motor de la barrera zumba y el brazo sube. Adentro hay una libreta: “CANAL SANITARIO — 4”.» `failed_text` = «La caja pita dos veces. No es esa hora.» Rótulo en `Interactables`: `k.label("ControlBoxLabel","Interactables",(-5.4,1.3,-3.9),"CAJA DE MANDO",18,(0.9,0.85,0.6))` y una caja metálica `(0.5,0.4,0.2)` en `Interactables`. |
| Control | `buin_checkpoint.py` → `CampClock` | **Quitar.** |
| Control | `data/documents/buin_control_register.tres` | Texto 4.4-a. |
| Control | `buin_checkpoint.py` → `Grenades` | Cambiar a `ammo_rifle`, 10 (el fusil se encuentra aquí). |
| Control | `buin_checkpoint.py` (nueva pista `LeoControlBox` en `(-5.0,0,-2.8)`, `hide_if="unlocked:buin_control_clear"`) | Líneas 4.5-a. |
| Estación | `buin_station.py` → `Clock` | Texto: «Una pizarra de salidas, escrita con tiza: “TREN SANITARIO — 4:10 — SALIÓ”.» / «Debajo alguien agregó: “sin vuelta”.» |
| Estación | `data/documents/evacuee_list.tres` | Línea de Ana = «Pizarro, Ana — Buin — fiebre — NO SE PRESENTÓ». |
| Bodega | `buin_warehouse.py` → `TractorCompartment` | `kind="toolbox"`, `face="+x"` y posición `(2.3,0.9,-0.6)` (sobre el guardabarros). `[R]` Si el mueble queda fuera de `Interactables`, ponerlo en ese grupo para no re-renderizar. `prompt` = «ABRIR CAJA DEL TRACTOR». |
| Bodega | `data/documents/worker_letter.tres` | Página 1: «Anoche» → «Esta madrugada». Página 2: «Dejé la llave del galpón en el gancho del tractor» → «Dejé la llave del galpón en la caja de herramientas del tractor». |
| Bodega | `buin_warehouse.py` → `LeoTractor` | Líneas 4.5-b. |
| Viña | `buin_vineyard.py` → `ToShed.locked_text` | «El portón del galpón. Candado grande y cadena nueva.» |
| Viña | `buin_vineyard.py` → `LeoShed` | N2 = «Leo: Ana dejó la llave donde dijo.» |
| Canal | `data/documents/buin_irrigation_plan.tres` | Texto 4.4-b. |
| Canal | `canal_riego.py` → `Grate` | Línea 2: «Una marca en el muro: “NIVEL MÁX.”. Hoy el agua está justo ahí.» |
| Canal | `canal_riego.py` → `GateLever`, `DrainLever` | `solved_text` = «El agua baja con un gorgoteo. La puerta de la caseta queda a la vista.» (necesita `roomkit.lever(solved_text=…)`). |
| Canal | `canal_riego.py` → `Water` | `[R]` A `Interactables` con `flag_toggle` (`flag="unlocked:buin_canal"`, `visible_when_set=false`). |
| Canal | `canal_riego.py` → `LeoCanal` | Líneas 4.5-c. |
| Caseta | `caseta_bomba.py` → `PumpSequence`, `ReturnLever`, `CanalLever`, `PumpLever`, `ValveMarks` | **Quitar.** Nuevo `k.interact("ReturnValve","cistern_valve",(-2.1,2.0,-2.5),puzzle_id='"buin_pump"',prompt='"CERRAR RETORNO"',done_text='"Cerré el retorno. La bomba se ahoga y se detiene; el manómetro baja a cero."',reach="1.3")` (sobre la plataforma). |
| Caseta | `caseta_bomba.py` → `BatteryCabinet` | `required_flag="puzzle:buin_pump:valve_closed"`, `locked_text` = «El gabinete está trabado mientras la bomba trabaja: la batería es la de su arranque.» `[T]` `chapter3_test.gd:52`: cambiar la bandera esperada. |
| Caseta | `data/documents/buin_pump_log.tres` y `buin_radio_battery_note.tres` | Textos 4.4-c y 4.4-d. |
| Caseta | `caseta_bomba.py` → `LeoPump` | Líneas 4.5-d. |
| Patio de cosecha | `patio_cosecha.py` → `YardSequence`, `MarkLever`, `GateLever` | **Quitar.** `HarvestCrate`: quitar `required_flag`. |
| Patio de cosecha | `data/documents/buin_harvest_manifest.tres` | «VIÑA SANTA ROSA — Carga de vendimia. Las cajas de cosecha quedan en la plataforma. La puerta chica del galpón tiene pestillo por este lado: no trancarla, que es la salida de los temporeros.» |
| Patio de cosecha | `patio_cosecha.py` → `LeoYard` | N2 «Leo: Esa puerta chica lleva al galpón.» · N3 «Leo: Levanta el pestillo de la puerta chica: queda un atajo al galpón.» |
| Pasarela de la viña | `data/documents/buin_vineyard_shift_note.tres` | «Sábado, 6:35. La puerta chica del galpón se abre desde el patio de cosecha. La pasarela baja al canal por una trampilla que solo se abre desde arriba.» |
| Galpón | `buin_shed.py` → `Radio.blocked_text` | Texto 4.4-e. |
| Galpón | `buin_shed.py` → `LeoRadio` | Agregar una pista nueva `LeoRadioParts` (`show_if="talked:rosa"`, `hide_if="unlocked:buin_radio_power"`) con las líneas 4.5-e. |

### 4.4 Textos listos para pegar

- **a · Registro del control:** «CONTROL SANITARIO BUIN. Caja de mando (barrera y radio): la clave es la hora de la orden del día vigente,
  en cuatro cifras. La libreta de frecuencias queda adentro. No dejar la radio del galpón sin batería. — Control militar»
- **b · Plano del riego:** «CANAL DE RIEGO — Para bajar el nivel: primero se cierra la COMPUERTA de entrada y después se abre el
  DESAGÜE. Al revés, el canal se rebalsa sobre la caseta de bombas. — Mantención»
- **c · Bitácora de bomba:** «Sábado, 6:20. Saqué la batería de la radio para el arranque de la bomba. Para recuperarla: cerrar el
  retorno y esperar que el manómetro marque cero. Con la bomba andando, el gabinete no abre. — Mantención»
- **d · Etiqueta de batería:** «RADIO DE ENLACE — Batería de servicio 12 V. Prestada al arranque de la bomba. Devolver a la radio del
  galpón de la viña. Revisar polaridad. — Comunicaciones»
- **e · Radio bloqueada:** «La radio solo suelta estática. Le falta la batería y no sé en qué canal buscar. Y antes quiero saber quién
  respira detrás de esa puerta.»

### 4.5 Líneas de Leo

| Id | N1 | N2 | N3 |
|---|---|---|---|
| a `LeoControlBox` | Leo mira la caja de mando y luego la carpa. | «Leo: Los soldados anotaban todo con su hora.» | «Leo: La orden del día es de las 21:00. Escribe 2100 en la caja de mando.» |
| b `LeoTractor` | Leo se para en el guardabarros del tractor. | «Leo: Ana dejó la llave donde dijo.» | «Leo: Abre la caja de herramientas del tractor y lee la carta que dejaron.» |
| c `LeoCanal` | Leo mira la marca de NIVEL MÁX. | «Leo: Primero que no entre más agua.» | «Leo: Cierra la compuerta y después abre el desagüe.» |
| d `LeoPump` | Leo pega la oreja a la tubería que golpea. | «Leo: Mientras la bomba ande, no te va a soltar nada.» | «Leo: Sube a la plataforma, cierra el retorno y registra el gabinete de la batería.» |
| e `LeoRadioParts` | Leo mira la tapa vacía de la radio. | «Leo: Le falta corazón y le falta oído.» | «Leo: La batería está en la caseta de bombas. La frecuencia, en la caja de mando del control.» |

### 4.6 Decoración sin sentido (cap. 3)

| Sala | Quitar |
|---|---|
| `caseta_bomba` | `[R]` `extra=28` → `6`. Una caseta de 7×5 m. |
| `pasarela_vina` | `[R]` `extra=26` → `0` (pasarela elevada). |
| `canal_riego` | `[R]` `extra=18` → `6`. |
| `buin_station` | `[R]` `extra=22` → `8`. |
| `checkpoint` | Revisar `Grenades` (arriba). Nada más: es la sala mejor resuelta del capítulo. |

---

## 5. Capítulo 4 — La Maestranza

### 5.1 Diagnóstico por puzle

| Puzle / nodo | Veredicto | Razón |
|---|---|---|
| **No hay guardado** en las 13 salas | **AJUSTAR (urgente)** | El puesto sanitario es «sala segura», pero su máquina de escribir es un adorno y no hay baúl. |
| `KeyBoard` → llave de la oficina | **MANTENER** | Tablero de llaves con registro de entrega: creíble. |
| `OfficeCabinet` → sello de goma | **MANTENER** | — |
| `AdminControl` 0427 + `StoppedClock` | **AJUSTAR** | «Alguien detuvo el reloj a propósito» para guardar un código no tiene sentido. El código queda y sale de una **suma**: el tren salió de Buin a las 4:10 (cap. 3, en NOTAS) y el trayecto dura 17 min (pizarra de la garita). |
| `ValidateParte` | **MANTENER** | Buena causa y efecto. |
| `RadioCabinet` / `SupplyCabinet` (con `sello_azul`) | **AJUSTAR** | Un sello de goma no abre armarios. Ahora los abre la misma llave administrativa. |
| `RadioInstall` + cinta 1 | **MANTENER** | Opcional y claro. |
| `MarkedLocker` 07 → llave del control | **AJUSTAR** | Nada lleva al «07». La llave tiene cinta amarilla, así que el casillero también tiene que tenerla. |
| `MedCabinet` → suero | **MANTENER** | — |
| `RejillaLocker` | **MANTENER** | La nota en la ficha de Tomás sobre la llave de su propia sala es lógica. |
| `QuarantineControl` + palancas (ventilación, rejas, cierre) | **AJUSTAR** | Sin Tomás (opcional) el orden entre ventilación y rejas es **a la suerte** («hay que deducirlo» y no hay con qué). |
| `TomasCare` / `TomasGift` | **MANTENER** | Es el mejor momento del capítulo. |
| `LightLocker` (pide energía) | **AJUSTAR** | Un casillero de ropa no necesita electricidad. |
| `IncidentDrawer` → llave del taller → `ComponentDrawer` | **ELIMINAR** el paso intermedio | La cadena del ala C tiene 9 pasos con dos idas y vueltas taller↔fosa. Esta llave solo alarga. |
| `ToolChest` (manivela + llave del panel) | **AJUSTAR** | Contenedor invisible (sin `kind`). La llave del panel sobra (ver abajo). |
| `AtticBox` (`fuse_10a`) | **AJUSTAR** | Entrega un fusible del cap. 2 que aquí no sirve para nada y queda como basura en la mochila. |
| `InspectionLog` → eje | **AJUSTAR** | Un «REGISTRO DE FOSA» (libro) no guarda un eje. Cambia el rótulo. |
| `ServiceGrate` (manija) → `GridBox` (fusible B) | **MANTENER** | Combinar y usar: claro. |
| `MainBoard` | **MANTENER** | Ya enciende `flag_light`. |
| `ServicePanel` (llave) + palancas desvío / bloqueo | **AJUSTAR** | La llave sobra (basta con la energía) y el orden de dos palancas es 50 % de suerte. La pista pasa al diario de Jorge. |
| Puerta del puesto sanitario (2 sellos) | **AJUSTAR** texto | Que lo explique Paz por el citófono. |
| `SealedNosWagon` (prompt «NO ABRIR») | **AJUSTAR** | Un botón que dice «NO ABRIR» invita a apretarlo. |
| `WorkerTestimony` («Operario:» en el aire) | **REEMPLAZAR** | Habla un operario que no está en la sala. Pasa a ser un documento. |

### 5.2 Cadena de progresión nueva

```
OBJETIVO: 2 sellos → puesto sanitario (Paz, GUARDADO). 3 sellos → portón del patio de maniobras (jefe).

ACCESO ─► GARITA: pizarra «convoy desde Buin — 17 min» · tablero de llaves ─► LLAVE ADMINISTRATIVA (armarios de la garita)
 A ADMINISTRACIÓN: archivador (llave) ─► sello de goma · control: 4:10 + 17 = 0427 ─► parte habilitado ─► sello ─► AZUL
 B ENFERMERÍA: declaración, registro · armario ─► SUERO · casillero 07 «CONTROL – cinta amarilla» ─► LLAVE DEL CONTROL
   VESTUARIO: casillero REJILLA ─► llave ─► (opcional) TOMÁS: suero ─► confirma el orden + atajo al hub
   PASILLO: control (llave) ─► diagrama: «nunca cerrar rejas con el aire viciado; el cierre al final» ─► V→R→C ─► ROJO
 C TALLER: cajón de componentes ─► FUSIBLE A · CUARTO: caja de herramientas ─► MANIVELA · diario de Jorge (orden del desvío)
   FOSA: piezas ─► EJE ─► manivela + eje ─► reja ─► FUSIBLE B ─► TALLER: tablero ─► ENERGÍA (luces)
   FOSA: el panel se enciende con la energía ─► DESVÍO→BLOQUEO ─► VERDE
 HUB: 2 sellos ─► PUESTO SANITARIO (Paz, máquina de escribir, baúl) · 3 sellos ─► PATIO DE MANIOBRAS ─► jefe ─► aplauso ─► FIN
```

### 5.3 Tabla de cambios ejecutables (textos del capítulo en `data_maestranza.py`)

| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Puesto sanitario | `maestranza_puesto_sanitario.py` | Agregar `k.interact("Typewriter","typewriter",(-2.85,0.8,-2.0),reach="1.4")` sobre el `MedicalDesk` que ya existe y `k.storage_chest("StorageChest",(2.0,0.45,-1.0))`. |
| Puesto sanitario | `patio_herramientas.py` → `link(... "maestranza_puesto_sanitario" ...)` | `locked_text` = «Paz (por el citófono): No puedo abrirte desde adentro, Isabella. La esclusa obedece al tablero de sellos: con dos validados se destraba sola.» |
| Garita | `maestranza_guardia.py` (nuevo examinar `ReceptionBoard`, en un `fix(k,"N",2.5,"ReceptionBoard","RECEPCIÓN",w=1.6,h=1.2,mat="wood")`) | Texto 5.4-a. |
| Garita | `maestranza_guardia.py` → `DeliveryLog` | Línea 2: «Debajo, a lápiz: “Cierre administrativo: el control pide la hora en que llegó el convoy sanitario. Sello y firma al final.”» |
| Garita | `maestranza_guardia.py` → `RadioCabinet`, `SupplyCabinet` | Quitar `required_flag`. `key_item="maestranza_llave_oficina"` y `lock_id="maestranza_gabinete_garita"` en los dos (el mismo `lock_id`). |
| Garita | `data_maestranza.py` → `ITEMS` (`maestranza_llave_oficina`) | La llave abre dos cerraduras. Agregar `lock_ids = PackedStringArray("maestranza_archivador_oficina", "maestranza_gabinete_garita")` (sumar la columna `locks` al escritor, igual que en `data_nos.py`). Descripción: «Llave administrativa con etiqueta de cartón: “ARCHIVADOR — OFICINA / GABINETES GARITA”.» |
| Administración | `maestranza_oficina.py` → `StoppedClock` y `k.prop("Clock",…)` | **Quitar los dos.** |
| Administración | `maestranza_oficina.py` → `AdminControl` | `failed_text` = «El control rechaza la hora. Pitido largo.» |
| Administración | `maestranza_oficina.py` → `LeoOffice` | Líneas 5.5-a. `[T]` `chapter4_test.gd:48`: el texto del mensaje deja de decir «reloj detenido» (el código sigue siendo 0427). |
| Enfermería | `maestranza_enfermeria.py` → `LockerMarkedLabel` | `[R]` Texto «07 · CONTROL». Agregar una franja amarilla `k.block("LockerTape","Interactables",(-2.0,1.3,4.16),(1.0,0.08,0.02),"safety_yellow",solid=False)`. |
| Enfermería | `maestranza_enfermeria.py` → `MarkedLocker`, `MedCabinet` | `MarkedLocker`: `kind="locker"`, `face="-z"` (en lugar del bloque `LockerMarked`, `[R]`). `MedCabinet`: sin cambio de mueble (ya hay `MedicineCabinet`). |
| Enfermería | `maestranza_enfermeria.py` → `LeoClinic` | N2 «Leo: La llave del control tiene cinta amarilla. Busca la misma cinta.» · N3 «Leo: Registra el casillero 07, el de la cinta amarilla, y el armario de medicina (suero).» |
| Vestuario | `maestranza_vestuario.py` → `LightLocker` | Quitar `required_flag`. |
| Vestuario | `maestranza_vestuario.py` → `WorkerTestimony` | **Quitar.** Agregar `k.note("WorkerTestimony",(3.6,0.9,1.0),"maestranza_worker_testimony",paper_scale=0.7)` y en `data_maestranza.py` → `DOCS` el documento `("maestranza_worker_testimony","Testimonio de un operario",[texto 5.4-b])`. |
| Pasillo de cuarentena | `maestranza_pasillo_cuarentena.py` → `ClosureDiagram` | Texto 5.4-c. |
| Pasillo de cuarentena | `maestranza_pasillo_cuarentena.py` → `LeverRejas`, `LeverCierre`, `LeverVentilacion` | `solved=` «Las rejas bajan una tras otra. Al final del pasillo se enciende un piloto rojo: CIERRE VALIDADO.» |
| Pasillo de cuarentena | `maestranza_pasillo_cuarentena.py` → `LeoSeal` | Líneas 5.5-b. |
| Pasillo de cuarentena | `maestranza_pasillo_cuarentena.py` → `SealedNosWagon` | `prompt="EXAMINAR"`. |
| Taller | `maestranza_taller.py` → `IncidentDrawer` | `item_ids=("ammo_9mm",)`, `counts=(8,)` (queda como cajón con algo). |
| Taller | `maestranza_taller.py` → `ComponentDrawer` | Quitar `key_item` y `lock_id`. `[T]` `chapter4_test.gd:15`: sacar `maestranza_llave_taller` y `maestranza_llave_panel` de `WINGS["verde"]`. |
| Taller | `maestranza_taller.py` → `LeoPanel` | N2 «Leo: El tablero pide dos fusibles; uno está en este taller.» · N3 «Leo: Registra el cajón de COMPONENTES (fusible A). El B está en la fosa, detrás de la reja.» |
| Cuarto de herramientas | `maestranza_cuarto_herramientas.py` → `ToolChest` | `kind="toolbox"`, `face="+z"` y `item_ids=("manivela",)`, `counts=(1,)`. |
| Cuarto de herramientas | `maestranza_cuarto_herramientas.py` → `AtticBox` | `item_ids=("handroll","ammo_rifle")`, `counts=(1,10)`. |
| Cuarto de herramientas | `maestranza_cuarto_herramientas.py` → `LeoTools` | N3 «Leo: Registra la caja de herramientas (manivela) y lee el diario de Jorge. El eje está en la fosa.» |
| Cuarto de herramientas | `data_maestranza.py` → doc `maestranza_jorge_diary_2` | Página 1 = texto 5.4-d. |
| Fosa | `maestranza_fosa.py` → `ServicePanel` (fuse) | **Quitar.** Las dos palancas pasan a `required_flag="unlocked:maestranza_energia"` y `blocked="El panel de desvío está muerto. Sin energía en el taller no responde."`. `solved=` «El desvío encaja y el bloqueo cae con un golpe. En el muro se enciende la luz verde: MANTENIMIENTO VALIDADO.» |
| Fosa | `maestranza_fosa.py` → `PanelSign` | «Una placa: “PANEL DE DESVÍO — ENERGIZADO DESDE EL TALLER”.» / «Abajo, rayado con un clavo: “ojo con el orden, J.”» |
| Fosa | `maestranza_fosa.py` → `LogLabel` | `[R]` Texto «REPUESTOS DE FOSA». |
| Fosa | `maestranza_fosa.py` → `LeoPit` | Líneas 5.5-c. |
| Fosa | `data_maestranza.py` → `ITEMS` | Quitar `maestranza_llave_taller` y `maestranza_llave_panel` (y borrar sus `.tres`). Quitar `"maestranza_c7_panel"` y `"c1_incidencias"` si quedan sin uso. Revisar con `grep` que nada más los use. |
| Hub | `patio_herramientas.py` → `SealPanel` | Que tenga cuerpo: `p = fix(k,"N",6.0,"SealBoard","SELLOS · AZUL · ROJO · VERDE",w=2.0,h=1.4,mat="metal")` y el examinar en `p`. `[R]` |
| Hub | `mz.py` → `link` | Cartel sobre cada puerta (§1.2). Así se rotulan también los atajos que hoy no tienen nombre (`maestranza_cuarentena_tomas` en S −8 → «OBSERVACIÓN»; `maestranza_fosa` en E −2,5 → «FOSA»). `[R]` en las 13 salas. |
| Todas | `data_maestranza.py` → `puzzle(...)` | Sin cambios de códigos ni secuencias. |

### 5.4 Textos listos para pegar

- **a · Pizarra de recepción:** «Pizarra de recepción: “CONVOY SANITARIO DESDE BUIN — trayecto 17 min — 23 trasladados”.» / «La hora de
  llegada está borrada con el codo.»
- **b · Testimonio de un operario:** «Testimonio de un operario (anotado por Paz, sábado 15:40). “La vi al fondo, detrás del vidrio. Pelo
  gris recogido, chaqueta verde oliva. No parecía perdida: miraba como si esperara a alguien. Cuando el infectado salió, se apartó para
  dejarla pasar. Me escondí antes de verle la cara.”»
- **c · Diagrama del cierre (examinar):** «Un diagrama rasgado del cierre de cuarentena. Se alcanza a leer: “Nunca bajar las REJAS con el
  aire viciado adentro”.» / «Más abajo, subrayado: “El CIERRE va siempre al final”.»
- **d · Diario de Jorge, página 1:** «Jueves, 13:35. El desvío del patio no quedó como lo dejamos. La palanca principal estaba dura.
  Procedimiento, para que el próximo no improvise: primero se pasa el DESVÍO y recién después se pone el BLOQUEO. Si se bloquea antes, la
  aguja queda a medio camino y hay que desarmar todo.»

### 5.5 Líneas de Leo

| Id | N1 | N2 | N3 |
|---|---|---|---|
| a `LeoOffice` | Leo mira el control y después hacia la garita. | «Leo: Ese tren salió de Buin a una hora que ya conoces.» | «Leo: Salió a las 4:10 y tardó 17 minutos: 0427. Después valida el parte con el sello.» |
| b `LeoSeal` | Leo mira la rejilla de ventilación del techo y se aleja del vagón. | «Leo: Primero que salga el aire malo. Lo demás después.» | «Leo: Abre el control con la llave de cinta amarilla. Palancas: ventilación, rejas y cierre.» |
| c `LeoPit` | Leo mira la reja y luego el panel apagado. | «Leo: A la manivela le falta un pedazo, y al panel, luz.» | «Leo: Combina manivela y eje, abre la reja (fusible B) y, con la luz puesta, mueve desvío y después bloqueo.» |

### 5.6 Decoración sin sentido (cap. 4, todo `[R]`)

| Sala | Quitar / cambiar |
|---|---|
| `maestranza_acceso`, `maestranza_guardia`, `maestranza_taller` | `typewriter_desk` (`GuardDesk`, `Desk`, `ToolBench`) → cambiar por `office_desk` (en el taller, `workbench`). Parecen puntos de guardado. |
| `maestranza_cuarto_herramientas` | `StationSign`, `Poster`, `Poster2`, `Poster3`, `PlantPot`, `Locker2`, `Sandbags2` y `WallClock`. `finish(extra=70, fill=16)` → `extra=6, fill=0`. |
| `maestranza_oficina` | `extra=40, fill=10` → `8, 0` (8×6 m). |
| `maestranza_guardia` | `extra=40, fill=8` → `10, 0`. |
| `maestranza_vestuario` | `extra=40, fill=10` → `8, 2`. |
| `maestranza_cuarentena_tomas` | `Crib` (cuna: Tomás tiene 7 años y ya tiene camilla). `extra=40, fill=10` → `4, 0`. |
| `maestranza_puesto_sanitario` | `extra=14` → `6`. |

---

## 6. Capítulo 5 — Centro de Nos

### 6.1 Diagnóstico por puzle

| Puzle / nodo | Veredicto | Razón |
|---|---|---|
| **No hay guardado antes del jefe final** | **AJUSTAR (urgente)** | El preaislamiento es «transición segura» y tiene 7 objetos tirados en el piso, pero ninguna máquina de escribir. |
| Paz hecha de 3 bloques (`PazLegs`, `PazTorso`, `PazHead`) | **AJUSTAR** | Una figura de cajas no se lee como persona y le quita peso al reencuentro. Paz habla **desde la cabina vidriada de recepción**. |
| `CintaFinalPaz` en el mesón | **AJUSTAR** | Tiene hora 19:32 y está ahí al llegar (H8). Que aparezca con las tres llaves. |
| `MapCabinet`, `KeysPanel` | **MANTENER** | — |
| `KeyBoard` → `nos_llave_archivo` | **AJUSTAR** | La «Llave del archivo» abre la **sala de muestras**, y dentro del archivo la puerta dice «la puerta del archivo». Ahora la llave cierra laboratorio→archivo. |
| `DrawerLock` 1708 + `CustodyDrawer` + `Seat15` | **MANTENER** | Es el mejor código del juego (dos fechas, se elige por deducción). Hay que corregir la hora de Elías (H3). |
| `CustodyBoard` (sello + tubo) + `BioCabinet` | **AJUSTAR** | Hoy se deposita un **tubo vacío** y la placa dice «la muestra queda bajo custodia»: ¿qué muestra? Ahora se toma la muestra de Elías y se custodia con tubo y sello. |
| `CalibrationCabinet` → sushi | **AJUSTAR** | Sushi en un armario de calibración de laboratorio. Pasa a ser la taquilla del personal. |
| `ColdLocker`, `ThermalCabinet`, `SafeDrawer` B | **MANTENER** (+ mueble) | — |
| `InstrumentTray` (pinza + tarjeta) + `ClinicBoard` (3 piezas) | **AJUSTAR** | Una tarjeta de circuito en una bandeja quirúrgica, y una «pinza diseñada para fijar contactos eléctricos». La placa dice «TARJETA + FUSIBLE» y el juego pide tres piezas. Ahora son dos. |
| `IsolatedCabinet` (bazuca) | **AJUSTAR** texto | Una bazuca en una cámara frigorífica pide una explicación: un decomiso del Ejército. |
| `GuardedList` | **MANTENER** / texto | Ver H9. |
| `ControlConsole`, `ModuleCabinet`, `SpareCabinet` + combinar, `InterlockBoard` | **MANTENER** (+ muebles) | Cadena larga pero lógica. |
| Palancas del enclavamiento | **AJUSTAR** | El orden está pintado en el letrero sobre las palancas (`"AISLAR · LIBERAR · CONFIRMAR"`) y en el `solved_text` del tablero. Ahora queda solo en el diagrama del pasillo de transferencia, en otra sala. |
| `Seal` del vagón (`kind="toolbox"`) | **AJUSTAR** | El precinto del vagón se dibuja como una caja de herramientas. |
| `nos_pasillo_tecnico` → `Service2` «PUERTA CORTAFUEGO» | **ELIMINAR** el rótulo | Es un bloque con cartel de puerta que no es puerta: una puerta en medio de la nada. |

### 6.2 Cadena de progresión nueva

```
OBJETIVO: las tres llaves de paso en el panel del atrio ─► preaislamiento (GUARDADO + registro de Rosa) ─► jefe final.

ATRIO: Paz tras el vidrio de recepción · plano · panel A·B·C
 A LAB: tablero de llaves ─► LLAVE DEL ARCHIVO · ficha 17/08 · armario ─► TUBO · protocolo (MUESTRA + RECIPIENTE + SELLO)
   ARCHIVO (con llave): ficha 04/11 · cajón 1708 ─► SELLO DE CUSTODIA + registro del asiento 15
   SALA DE MUESTRAS: armario de bioseguridad ─► MUESTRA DE ELÍAS ─► tablero de custodia (3) ─► LLAVE DE PASO A
 B ENFERMERÍA: casillero 03 ─► LLAVE DE FRÍO · QUIRÓFANO: tablero de servicio ─► TARJETA · nota de distribución
   CÁMARA FRÍA: armario térmico (llave) ─► FUSIBLE ─► tablero TARJETA + FUSIBLE ─► LLAVE DE PASO B ─► MORTUORIO: lista
 C CELDAS: consola ─► LLAVE DE CELDA ─► CONTROL: armario ─► MÓDULO + CINTA · TRANSFERENCIA: acoplador + DIAGRAMA (orden)
   combinar ─► tablero ─► palancas A→L→C ─► LLAVE DE PASO C ─► ANDÉN: romper precinto ─► contenedor roto
 ATRIO: 3 llaves ─► aparece la cinta de Paz ─► PREAISLAMIENTO: máquina, baúl, carro de emergencia, registro «Rosa C.» ─► JEFE
```

### 6.3 Tabla de cambios ejecutables (textos y puzles del capítulo en `data_nos.py`)

| Sala | Nodo/archivo | Cambio exacto |
|---|---|---|
| Preaislamiento | `nos_preaislamiento.py` | Agregar `k.prop("SaveDesk","Props","typewriter_desk",(3.6,0,-2.6))` `[R]` + `k.interact("Typewriter","typewriter",(3.25,0.8,-2.6),reach="1.4")` y `k.storage_chest("StorageChest",(-3.6,0.45,-2.6))`. |
| Preaislamiento | `nos_preaislamiento.py` → `LastAmmo`, `LastShells`, `LastHeal`, `LastHeal2`, `LastRifle`, `LastGrenades`, `LastHeal3` | **Quitar los 7.** Agregar `k.container("EmergencyCart",(0,0,3.0),"nos_p_carro",kind="chest",item_ids=("ammo_9mm","ammo_shells","ammo_rifle","ammo_grenades","handroll","sushi"),counts=(15,6,10,2,2,1),prompt="REGISTRAR CARRO",reach=1.4)` y `puzzle("nos_p_carro", 3)` en `data_nos.py`. |
| Preaislamiento | `nos_preaislamiento.py` (nueva nota `RosaRecord` en el `PressureConsole`) + `data_nos.py` → doc `nos_registro_rosa` | Título «Registro de personal (audio)». Texto 6.4-a (es el peldaño 6 del GDD). |
| Mortuorio | `data_nos.py` → doc `nos_lista_guardados` | Línea R-15 = «R-15 \| mujer, 55–60 años, chaqueta verde oliva \| guardada \| Activación al cese del anterior.» (el nombre se dice recién en el peldaño 6). |
| Atrio | `nos_atrio.py` → `PazLegs`, `PazTorso`, `PazHead` | **Quitar.** `[R]` Cabina vidriada: `k.mesh("ReceptionGlass","Props",(2.4,1.4,0.04),k.s.res(M("window_glow"),"Material"),(-3.5,1.6,1.0))` + mesón `(2.6,1.1,0.6)`. `Paz` (`state_talk`): `prompt='"HABLAR CON PAZ"'`. |
| Atrio | `nos_atrio.py` → `CintaFinalPaz` | `required_flag="unlocked:nos_tres_llaves"`, `locked_text` = «Paz tiene una grabadora en la mano. La guarda cuando me ve.» |
| Atrio | `nos_atrio.py` → `Paz.hints` (tercera) | Texto 6.4-b. |
| Laboratorio | `nos_laboratorio_humedo.py` → `link(..."S",3.0,"nos_sala_muestras"...)` | Quitar `key`, `lock_id` y `locked_text`. |
| Laboratorio | `nos_laboratorio_humedo.py` → `link(..."N",-3.0,"nos_archivo"...)` | `key="nos_llave_archivo"`, `lock_id="nos_archivo"`, `locked_text` = «La puerta del archivo clínico está cerrada con llave.» |
| Archivo | `nos_archivo.py` → `link(..."E",0.5,"nos_sala_muestras"...)` | Quitar `key`, `lock_id` y `locked_text`. La puerta de regreso al laboratorio (`link(..."S",-2.0,...)`) queda como está, sin llave: el candado solo se pone del lado del laboratorio. |
| Laboratorio | `nos_laboratorio_humedo.py` → `KeyBoard`, `TubeCabinet`, `ReagentCabinet` | Con `mz.fix(kind=…)`: `KeyBoard` sigue siendo un tablero de pared (`fix` normal, `h=1.0`, `y` a 1,2 m). `TubeCabinet` `kind="cabinet"` y `ReagentCabinet` `kind="cabinet"`. `[R]` |
| Archivo | `data_nos.py` → doc `nos_asiento15_registro` | Página 1: «Viernes, 06:12.» → «Jueves, 22:40.» y «Rechacé el traslado a observación.» → «Rechacé el traslado a observación. Me voy a casa, a Paine.» |
| Sala de muestras | `data_nos.py` → `puzzle("nos_a4_tablero_custodia", …)` | `items=["nos_muestra_elias", "nos_tubo_esteril", "nos_sello_custodia"]`. `[T]` `chapter5_test.gd:WINGS["investigacion"]`: agregar `nos_muestra_elias`. |
| Sala de muestras | `nos_sala_muestras.py` → `BioCabinet` | Quitar `required_flag`. `kind="cabinet"` (vía `fix`). Rótulo «BIOSEGURIDAD — MUESTRA E. N-V». |
| Sala de muestras | `nos_sala_muestras.py` → `CustodyBoard` | Rótulo «MUESTRA + RECIPIENTE + SELLO». `missing` = «Placa: “MUESTRA + RECIPIENTE + SELLO”. La muestra no sale del armario sin las tres cosas.» `solved` = «La muestra de Elías queda sellada en el tubo. El cajón de seguridad se libera con un clic.» |
| Sala de muestras | `data_nos.py` → doc `nos_protocolo_bioseguridad` | Texto 6.4-c. |
| Sala de muestras | `nos_sala_muestras.py` → `CalibrationCabinet` | Rótulo «TAQUILLA DEL PERSONAL» (`kind="locker"`). |
| Sala de muestras | `nos_sala_muestras.py` → `LeoSamples` | Líneas 6.5-a. |
| Quirófano | `nos_quirofano.py` → `InstrumentTray` | `item_ids=("handroll",)`, `counts=(1,)`. Rótulo «BANDEJA DE INSTRUMENTAL». |
| Quirófano | `nos_quirofano.py` (nuevo contenedor `ServiceSpare` en la posición de `ServicePanel`, `kind="drawers"`) | `item_ids=("nos_tarjeta_cierre",)` y `puzzle("nos_b2_repuesto", 3)` en `data_nos.py`. La nota `MaintenanceNote` se queda encima. |
| Cámara fría | `data_nos.py` → `puzzle("nos_b4_tablero_cierre_clinico", …)` | `items=["nos_tarjeta_cierre", "nos_fusible_frio"]`. Quitar `nos_pinza_quirurgica` de `ITEMS` y borrar su `.tres`. `[T]` `chapter5_test.gd:13`: sacar la pinza de `WINGS["atencion"]`. |
| Cámara fría | `nos_camara_fria.py` → `ClinicBoard` | `missing` = «Placa: “TARJETA + FUSIBLE”. Faltan piezas en las dos ranuras.» |
| Cámara fría | `data_nos.py` → doc `nos_nota_mantenimiento_quirofano` | Texto 6.4-d. |
| Cámara fría | `nos_camara_fria.py` → `IsolatedCabinet` | Rótulo «DECOMISO — EJÉRCITO DE CHILE». Agregar un examinar en el mismo punto: «Una etiqueta: “Material requisado en el control de Buin. No abrir sin orden”.» |
| Quirófano / cámara fría | `nos_quirofano.py` → `LeoSurgery` y `nos_camara_fria.py` → `LeoCold` | Líneas 6.5-b. |
| Control | `nos_control_contencion.py` → `Pilots` (rótulo) | «PILOTOS DE ENCLAVAMIENTO» (sin el orden). `[R]` |
| Control | `nos_control_contencion.py` → `InterlockBoard.solved` | «Las piezas encajan. Se encienden tres pilotos sobre las palancas.» |
| Control | `nos_control_contencion.py` → `PazRadio` | «Paz (radio): El orden de la secuencia estaba en un diagrama, en el pasillo de transferencia. Yo no puedo llegar hasta allá.» |
| Control | `nos_control_contencion.py` → `LeverLiberar`, `LeverAislar`, `LeverConfirmar` | `solved=` «Un golpe sordo recorre el edificio. En el andén, el precinto del vagón se suelta.» |
| Andén del vagón | `nos_anden_vagon.py` → `Seal` | Quitar `kind`. `prompt="ROMPER PRECINTO"` y `locked_text` = «El precinto está enclavado. Desde el control se libera.» Rótulo `PRECINTO` sobre `WagonDoor`. |
| Pasillo técnico | `nos_pasillo_tecnico.py` → `Service2` («PUERTA CORTAFUEGO») | **Quitar el rótulo** (o cambiarlo a «TABLERO DE PRESIÓN»). `[R]` |
| Todas | `mz.fix(kind=…)` en cada contenedor | Casilleros → `locker`. Armarios → `cabinet`. «CAJÓN DE SEGURIDAD» → `drawers` (`h=1.0`). Bandejas → `toolbox` sobre una mesa. Tableros → `fix` de pared (`h=1.2`, a 0,9 m del piso). `[R]` en 14 salas. |

### 6.4 Textos listos para pegar

- **a · Registro de personal (audio, preaislamiento):** «Registro de personal: Rosa C. — Boletería de Paine. Último turno
  confirmado: viernes, 23:00. El archivo la clasifica como “sujeto con vínculo directo”. La infección no avanzó. Esperó.»
- **b · Pista de Paz (ala C):** «Paz: El vagón lo trajeron desde la Maestranza esta tarde, enganchado a la de maniobras. Yo nunca vi
  quién iba dentro, ni quién salió.»
- **c · Protocolo de bioseguridad:** «CUSTODIA DE MUESTRAS. Para sacar una muestra del armario de bioseguridad: pasarla a un recipiente
  estéril y cerrarla con sello de custodia. MUESTRA + RECIPIENTE + SELLO. Recién entonces se libera el cajón de seguridad.»
- **d · Nota de mantenimiento:** «TABLERO DE CIERRE — DISTRIBUCIÓN. Ranura izquierda: TARJETA DE CIERRE (repuesto en el cajón del
  tablero de servicio del quirófano). Ranura derecha: FUSIBLE TÉRMICO 10 A (armario de control térmico, cámara frigorífica).»

### 6.5 Líneas de Leo

| Id | N1 | N2 | N3 |
|---|---|---|---|
| a `LeoSamples` | Leo se sienta frente al armario de bioseguridad. | «Leo: Lo que trajo Elías no se mueve sin cuidado.» | «Leo: Saca la muestra del armario y ponla en el tablero con el tubo estéril y el sello de custodia.» |
| b `LeoSurgery` / `LeoCold` | Leo mira el cajón del tablero de servicio. | «Leo: El tablero pide dos piezas, no tres.» | «Leo: La tarjeta está en el cajón del tablero de servicio del quirófano; el fusible, en el armario térmico.» |

### 6.6 Decoración sin sentido (cap. 5, todo `[R]`)

| Sala | Quitar |
|---|---|
| `nos_camara_fria` | `PlantPot`, `Tire`, `Ladder`, `Locker`, `Notice` y `Clock` (planta y neumático en una cámara frigorífica). `extra=40, fill=10` → `6, 0`. |
| `nos_control_contencion` | `Plant` y `Cabinet2` (`filing_cabinet` junto a un armario real). `extra=50, fill=16` → `10, 0`. |
| `nos_archivo` | `Clock`. `extra=40, fill=10` → `8, 0`. |
| `nos_*` (todas) | `fill=0` y `windows=False` salvo en el atrio (§1.3). |

---

## 7. Orden de ejecución (prioridad = lo que más mejora la experiencia)

Los pasos 1 a 5 **no necesitan render**: se pueden hacer mientras termina el render actual. El paso 6 los junta todos.

| Paso | Qué | Archivos (aprox.) | Render |
|---|---|---|---|
| 1 | **Guardado en los capítulos 4 y 5**: máquina de escribir y baúl en el puesto sanitario y en el preaislamiento; carro de emergencia. | 3 (`maestranza_puesto_sanitario.py`, `nos_preaislamiento.py`, `data_nos.py`) + sus `.tscn` regenerados | No (la máquina del preaislamiento sí: dejar el `prop` para el paso 6 y poner solo el interactuable). |
| 2 | **Motor mínimo** (§1.2): `flag_toggle.gd` nuevo; *exports* en `container.gd`, `lever.gd`, `cistern_valve.gd` y `chapter_exit.gd`; `roomkit.py` y `mz.py`. | 7 | No |
| 3 | **Capítulo 1 completo, salvo la decoración**: salida con candado y pluma; llave a la bodega; arreglo del salto con la llave de servicio; diagrama quitado de la cabina; fusible del baño; cajón del jefe; textos y Leo. Actualizar `systems_test.gd`. | 16 (9 generadores, 5 `.tres` de documentos o ítems, 1 puzle nuevo, 1 prueba) | Solo las marcas `[R]` puntuales (dejarlas para el paso 6). |
| 4 | **Textos de historia** (H1–H10) y **pistas deducibles** de los cap. 2–5: 16008; caja de mando 2100; suma 0427; diagrama del cierre; diario de Jorge; lista de guardados y registro de Rosa. | 20 (12 `.tres` de los cap. 1–3, `data_maestranza.py`, `data_nos.py`, 6 generadores) | No |
| 5 | **Puzles de los cap. 2–5**: válvulas en lugar de palancas (drenaje y bomba); patio sin palancas; ala C del cap. 4 más corta; custodia y tablero clínico del cap. 5; llave del archivo. Actualizar `chapter2_test.gd` a `chapter5_test.gd`. | 22 (14 generadores, 2 `data_*.py`, 2 `.tres`, 4 pruebas) | No (salvo los `[R]` de agua y fuego, en el paso 6). |
| 6 | **Render único**, después del render actual: `detail.py` (sin relojes ni ventanas, relleno del mismo tema y con tope), `own_props` a escala 1,0 y la decoración de §2.6, §3.6, §4.6, §5.6 y §6.6; muebles con `mz.fix(kind=…)`; carteles de puertas en `mz.link`; fuego, agua y focos a `Interactables`; quitar el ala tapiada del pasillo. Volver a renderizar las 55 salas con `render_queue.sh`. | ~45 generadores + `detail.py` + `room_details.py` | **Sí** (todas) |
| 7 | **Documentación**: `docs/GDD.md` (cap. 1 PZ-01 a PZ-08, PZ-07 eliminado, regla de muebles §1.3, tipos de puzle por capítulo); `docs/GUION.md` (cap. 1: la llave está en la bodega y el candado en la rampa); decisiones pendientes H11–H13 para Chris. | 3 | No |

Después de cada paso: `GODOT=... ./tools/run_tests.sh` (las tres pruebas + `chapter2_test.gd` a `chapter5_test.gd`) y
`regenerar_todo.sh`. Si `git diff` muestra un `.tscn` que no viene de su generador, falta regenerar.

---

## 8. Resumen: los 10 cambios de mayor impacto

1. Poner máquina de escribir y baúl en el puesto sanitario (cap. 4) y en el preaislamiento (cap. 5): hoy son 28 salas sin poder guardar.
2. Cerrar el atajo del cap. 1: la llave de servicio ya no abre la bandera `station_cabina`, que hoy deja sin uso la caja fuerte y las palancas.
3. Devolver la llave del candado a la bodega de don Héctor, donde la ponen el diario de Raúl y el aviso de Rosa, y hacer que la salida sea esa reja más la pluma de la vía.
4. Sacar el relleno automático sin sentido: relojes en todas las salas, ventanas en sótanos, muebles a escala 0,45, bancas de plaza y barriles de vino al azar (`detail.py`).
5. Dibujar cada contenedor como el mueble que es y no poner de adorno muebles iguales a los registrables (22 contenedores hoy son invisibles o un bloque verde).
6. Pasar de cuatro códigos de «reloj detenido» a cinco deducciones distintas: reloj, número del tren, hora de la orden, una suma y la comparación de fechas.
7. Hacer deducibles las palancas: diagrama fuera de la cabina, orden del cierre que se razona, diario de Jorge para el desvío y orden del enclavamiento en otra sala.
8. Que cada solución se vea en pantalla: fuego que se apaga, agua que baja, pluma que sube y focos que se encienden (`flag_toggle.gd` y textos propios).
9. Reemplazar los puzles sin lógica: fusible en una cisterna, batería tras una bomba, palanca «marca», casillero eléctrico, pinza que fija contactos y tubo vacío «bajo custodia».
10. Arreglar la historia: el diario de Jorge con fecha posterior a su muerte, el viaje imposible del Dr. Elías, el «anoche» de Ana, la cinta de Paz que aparece antes de tiempo y el peldaño 6 de Rosa que falta.
