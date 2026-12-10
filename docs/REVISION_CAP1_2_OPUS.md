# Revisión de los capítulos 1 y 2 (Opus, diciembre)

Alcance: lo que va a Google Play (capítulos 1 y 2). Tres frentes: **límites del personaje con el entorno**,
**lógica de los objetos** y **guion** («están fomes»).

Este documento es para que **Sonnet lo ejecute tal cual**. Los textos nuevos ya están escritos (sección 3).
Se pegan como están, sin reescribirlos ni inventar diálogos nuevos. Las decisiones de diseño ya están tomadas.
Si algo no encaja con el código, Sonnet lo anota al final de este archivo y sigue con el resto.

---

## 0. Resumen

| Frente | Estado | Gravedad |
|---|---|---|
| Colisiones y límites | Bien en general: 15 de las 20 salas pasan limpias con el cuerpo real de Isabella; las otras 5 tienen errores puntuales. | Baja–media |
| Lógica de objetos | 7 contradicciones entre lo que dicen las notas o Leo y lo que hay en el juego. Hay 2 baúles que Chris pidió quitar y munición tirada sin motivo. | **Media–alta**: el jugador deja de creerle al juego |
| Guion | Todo lo importante ya pasó y se lee en notas. En el presente no ocurre nada, Paz desaparece después de la intro y no hay ningún humano vivo. | **Alta**: es lo que hace que se sienta fome |

**¿Lo puede hacer Sonnet?** Sí. Todo usa piezas que ya existen (generadores de salas, `voice_door`, notas,
`examine`, intros de sala, `requires_flag`). Lo único nuevo es un componente pequeño (`story_beat.gd`, unas 40 líneas).
Condición: Sonnet **no** escribe guion ni rediseña. Copia los textos de la sección 3 y sigue el orden de la sección 4.

---

## 1. Límites del personaje (medidos, no supuestos)

Herramienta nueva: `tools/audit_bounds.gd`. Recorre cada sala con el **CharacterBody3D real de Isabella**
(`test_move` en celdas de 0,3 m, subiendo rampas y escaleras, con los enemigos apagados porque se pueden matar). Avisa de:
apariciones dentro de un sólido, zonas sin cámara, objetos visibles que se atraviesan, sólidos sin nada dibujado,
interactuables fuera de alcance y enemigos fuera del área caminable.
Uso: `godot --headless --path . -s res://tools/audit_bounds.gd -- [sala ...]` (sin argumentos revisa las 20 salas de los capítulos 1 y 2).

Resultado: **ninguna zona caminable queda sin cámara**, ninguna aparición queda encerrada y no hay salidas
al vacío. Problemas reales:

| # | Sala | Problema | Arreglo |
|---|---|---|---|
| L1 | `track_north` | El **bogie suelto** (`LooseBogie`, 2,2 × 0,8 m) se atraviesa caminando. | En `tools/level_gen/track_north.py`, `LooseBogie` con `solid=True`. No cambia el fondo: no hace falta re-render. |
| L2 | `pasarela_convoy` | `Supply0` y `Supply1` (munición de hordas) están en el **suelo, 2,6 m bajo la pasarela**: no se pueden recoger. Los 3 infectados de horda (`Horde0–2`) también están abajo: no pueden subir (`LEVEL_TOLERANCE`) y solo gruñen. | Que `hordes.py` y `plan_hordes.gd` tomen la altura de la pasarela en salas elevadas (o mover a mano estos 5 a y = 2,6, sobre la pasarela). Tres infectados en una pasarela angosta dan tensión de verdad. |
| L3 | `platform` (y toda sala con `requires_flag`) | **SCRIPT ERROR** en `Infected._play` (`_anim` nulo). `_ready()` hace `queue_free()` si falta la bandera, pero `_physics_process` alcanza a correr un cuadro. Pasa al entrar al andén **antes** de tener la pistola. Las pruebas no lo ven porque empiezan armadas. | `actors/enemies/infected.gd`: antes del `queue_free()` agregar `set_physics_process(false)` y `set_process(false)`. |
| L4 | `track_north`, `derailed_train` | Boca del túnel de regreso: pared invisible (`TunnelMouthBlock`, `WestMouthBlock`). Se ve un túnel abierto, pero no se puede entrar. | Poner algo **visible** que explique el bloqueo: escombros o una reja caída en vivo (en `Interactables`, como los marcos de puertas). El texto «No hay vuelta atrás» ya existe. |
| L5 | `cabina_senales` | El estante (`ShelfAutoCollision`) tiene colisión sin malla visible encima (0,6 × 1,0 × 0,2). | Revisar en captura (`tools/capture_rooms.gd`). Si la caja quedó corrida respecto del mueble, ajustar la posición del estante. |
| L6 | Visibilidad (`tools/audit_visibility.gd`) | Objetos tapados por un mueble desde la cámara que los encuadra: `storeroom/TableShells` (tras el estante, Cam2), `waiting_room/Ammo` (tras la banca, Cam1), `wagon_interior/MauserAmmo` (tras los asientos, Cam1). | Mover cada uno 0,4–0,6 m hacia el pasillo, o sobre el mueble que lo tapa. |

Falsos positivos que **no** hay que tocar: los zócalos (`Wainscot*`, `Tiles*`) en `audit_solids` y la «aparición
dentro de un sólido» de `derailed_train` en el `audit_reach` antiguo (con el cuerpo real se camina bien).
`audit_doors` marca puertas sin hoja en las salas de vías; ahí la hoja está en el fondo prerenderizado. Basta revisar las capturas.

---

## 2. Lógica de los objetos (lo que el juego dice y no se cumple)

Cada caso rompe la confianza del jugador: sigue una pista y no encuentra lo prometido.

| # | Dónde | Contradicción | Arreglo |
|---|---|---|---|
| O1 | `waiting_room.py`, pista `LeoTicketOffice` | Leo dice «el que come junto a la máquina… no lo despiertes». **Ese infectado no existe**: la sala es segura (tiene máquina de escribir) y `Scene.save` borra los vivos. | Reemplazar la pista por el texto de §3.1-E. Quitar del generador el `Feeding` muerto y corregir la fila 2 del GDD §8. |
| O2 | `station_safe_note.tres` (papel de Rosa) | Dice que el **fusil** quedó en el casillero de Héctor. La metralleta está en el escritorio de la boletería y el casillero solo tiene balas. | Texto nuevo en §3.1-C. |
| O3 | `ticket_log.tres` | Rosa dice que dejó «su pistola y sus balas»; no menciona el arma larga, que está ahí. | Texto nuevo en §3.1-C. |
| O4 | `stationmaster_diary.tres`, pág. 3 | Dice que el carabinero dejó la escopeta **sobre la mesa**. Hoy la tiene él en el cuerpo. Además Raúl escribe «lo dejé encerrado aquí» desde dentro de la sala del monstruo. | Diario reescrito en §3.1-D. |
| O5 | `storeroom.py`, pista `LeoKey` | «La escopeta está sobre la mesa.» | «La escopeta la tiene el carabinero, en el rincón.» (§3.1-E) |
| O6 | `engineer_note.tres` + `switch_house.py` | Jorge escribe «me quedo aquí adentro, si me oyen golpear no abran», pero su cadáver está tirado a la vista en la sala. | Jorge pasa a estar **detrás de una puerta que golpea** (`voice_door`). Se quita el cadáver `Engineer`. §3.2-D. |
| O7 | `chapter_end.gd`, final del capítulo 2 | «La radio **de Leo**». Leo es una gata: no tiene radio (error de Sonnet en el commit anterior). | Isabella toma la **radio portátil de Jorge** en la casa de cambios y el final usa esa radio. §3.2-D y §3.2-F. |
| O8 | `waiting_room.py` y `switch_house.py` | Hay **dos baúles** (`StorageChest`). Chris pidió el juego **sin baúl**. | Quitar los dos `StorageChest` de los capítulos 1 y 2. El código del baúl se queda, sin usarse. |
| O9 | Munición de hordas (`Supply<n>`, unas 13 cajas en los capítulos 1 y 2) | Cajas de balas tiradas en medio del piso, sin motivo. | Cada `Supply` pasa a ser un **contenedor visible con dueño**: «REGISTRAR BOLSO» (bolso de pasajero) en la estación, «REGISTRAR MOCHILA» (de obrero) en las vías. Mismas cantidades, junto a un muro o mueble. Usar el patrón de `LostLuggage` en `derailed_train.py` (maleta en `Interactables` + `container`). |
| O10 | `docs/GDD.md` §2 y §8 | Las tablas de los capítulos 1 y 2 describen 6 salas (hay 10 en cada uno) y puzles que ya no existen (fusibles, palancas, válvulas, código 16008). | Reescribir esas secciones según lo que hay hoy. Una sola versión, sin capas de «reemplazado por». |

---

## 3. Guion

### Diagnóstico: por qué se siente fome
1. **Todo pasó antes.** Rosa, Raúl, Héctor, Jorge y el carabinero existen solo en papeles. Isabella lee, no vive nada.
2. **Paz desaparece** después del mensaje de la intro. Sin ella no hay reloj ni nada en juego.
3. **No hay nadie vivo.** En dos capítulos no se escucha una sola voz humana.
4. **Salas de relleno.** Baños, sala de máquinas, cabina de señales y cuarto de drenaje solo dicen «aquí no hay nada».
5. **Los cabos no se atan.** El carabinero muerto del capítulo 1 y el del vagón no tienen relación. Skull aparece una vez en video y nunca más.

### Qué cambia (poco código, mucho efecto)
- **Hilo de Paz:** dos mensajes más que llegan en momentos clave y cambian el objetivo. Paz ya no espera en Alameda: a ella también la están sacando.
- **Un humano vivo:** Raúl, el jefe de estación, mordido, habla con Isabella **a través de una puerta**. No abre. Es la primera voz humana del juego, y en el capítulo 3 aparece en la lista del tren sanitario.
- **Dos carabineros con nombre:** el cabo Fuentes (bodega, capítulo 1) y el sargento Rojas (vagón, capítulo 2). Salieron juntos de Buin cuando el conductor pidió apoyo. Su libreta une los dos capítulos y anuncia a Skull («algo alto me siguió por la vía»).
- **Skull se deja ver** desde la pasarela del capítulo 2, sin combate, solo en texto.
- **Jorge golpea** tras una puerta de la casa de cambios, y su radio da paso al final en suspenso.
- Cada sala de relleno recibe **una** razón para entrar (una línea, sin puzle).

Las líneas que empiezan con `Leo: ` salen en verde. Las de Isabella van con `Isabella: «…»`. Los paréntesis son acotaciones.

### 3.1 Capítulo 1 — La estación

**A. Mensaje de Paz 1** (componente nuevo `story_beat`, §4 paso 2). Requiere `found:pistol`; bandera única `beat:paz_1`.
Se pone en `waiting_room`, `oficina_jefe`, `service_corridor` y `cabina_senales`: suena en la primera de esas salas a la que entre Isabella después de la pistola.
```
El teléfono vibra. Un mensaje de Paz, 23:52.
«¿Ya estás arriba del tren? En Alameda cortaron la luz. Hay militares en la puerta y no dejan salir a nadie.»
Le escribo que no hay ningún tren. El mensaje no sale. Una sola raya de señal.
Leo: Va a llegar, Isabella. Las cosas que importan siempre encuentran el camino.
```

**B. Raúl detrás de la puerta** (`voice_door`, `oficina_jefe.py`). Puerta nueva «BAÑO PERSONAL» en un muro libre de la oficina, con marco dibujado en `Interactables` (mismo patrón que `BanosPanel` en `waiting_room.py`). Prompt `LLAMAR`. `sets_flag="talked:raul"`.
`lines` (cortas: el juego tiene que ser rápido):
```
(Alguien respira al otro lado. Una voz de hombre, cansada.)
Raúl: No abra. Soy Raúl, el jefe de estación. Me mordió uno en el andén. Ya tengo el frío.
Raúl: No hay tren, mijita. Cerraron la línea en Buin.
Raúl: La llave del candado está en el cajón de mi mesa, en la bodega. Con don Héctor adentro. Si lo ve, no lo mire a la cara. Dispárele.
Raúl: A las cuatro pasa un tren militar recogiendo a los mordidos. Yo lo voy a esperar aquí.
Raúl: Váyase por la vía, mija. Y no se detenga.
```
`repeat_lines`:
```
(Raúl no contesta. Solo se oye su respiración, cada vez más lenta.)
```
Pista de Leo junto a la puerta (`hide_if="talked:raul"`):
```
Leo: Ahí adentro hay alguien. Vivo. Todavía.
Leo: Toca la puerta, Isabella. Despacio.
```

**C. Rosa** (corrige O2 y O3).
`station_safe_note.tres`, página única:
```
Raúl: la pistola y el arma larga de don Héctor quedaron en el escritorio de la boletería. Las balas que sobraron se las guardé en su casillero del pasillo de servicio, el que dice H. SOTO.

Le puse el candado de números con la clave que usted dijo: la hora en que volvieron los pasajeros del 6:30. La anoté en el libro, por si se le olvida. El reloj de la sala de espera se paró a esa misma hora.

— Rosa
```
`ticket_log.tres`, página 2:
```
7:20 — Don Héctor está herido en el brazo. Lo llevamos a la bodega para que descanse. Dice que tiene frío.

7:40 — Ya no contesta cuando le hablamos por la puerta.

Dejé su pistola, su arma larga y las balas aquí, en el escritorio. Yo no sé disparar.

— Rosa, boletería
```

**D. Diario de Raúl** (`stationmaster_diary.tres`, corrige O4). Sigue sobre la mesa de la bodega.
Página 1 (sin cambios):
```
Viernes, 13:00.

El 6:30 quedó volcado en el desvío, antes de Linderos. Jorge, el maquinista, lo metió ahí a propósito: había mordidos en el coche 3.

Los que alcanzaron a bajar volvieron caminando por la vía. Llegaron mordidos. Al rato ya no eran ellos.
```
Página 2:
```
En la mañana llegó un carabinero desde la vía, mordido en el cuello. Se sentó en el suelo de la bodega, abrazado a su escopeta, y no quiso que lo tocáramos.

A las diez se oyó un disparo. No he sido capaz de entrar a quitarle el arma.

Le puse candado a la reja de la rampa para que no suban más desde la vía. La llave está en el cajón de esta mesa.
```
Página 3:
```
Don Héctor se está moviendo debajo de la frazada.

Le hablo y no contesta. Se le oyen los dientes.

Si alguien lee esto: la escopeta del carabinero sirve más que rezar. La llave está en el cajón. Yo no alcan

(La letra se corta. Una raya de lápiz cruza la hoja hasta el borde.)
```

**E. Pistas de Leo corregidas.**
`waiting_room.py`, `LeoTicketOffice` (corrige O1):
```
Leo: La puerta de SOLO PERSONAL. Por ahí se llega a la boletería.
Leo: Aquí no hay nadie, Isabella. Todavía.
Leo: Entra por la puerta SOLO PERSONAL hacia la boletería.
```
`storeroom.py`, `LeoKey` (corrige O5):
```
Leo: Don Héctor cuidaba esta bodega. Ya no es él, Isabella.
Leo: Raúl escribió dónde dejó la llave.
Leo: Registra el cajón de la mesa: ahí está la llave del candado. La escopeta la tiene el carabinero, en el rincón.
```

**F. Libreta del cabo** (documento nuevo `data/documents/carabinero_notebook.tres`, título «Libreta del cabo Fuentes»).
Nota en el suelo junto al carabinero de la bodega (`k.note`, `paper_scale=0.6`, sin tapar el `CorpseShotgun`).
```
Viernes, 6:50. Llamado del tren 6:30: incidente en el coche 3. Salimos de Buin a pie por la vía, el sargento Rojas y yo.

8:20. El tren está volcado en el desvío, antes de Linderos. Rojas se quedó adentro con los heridos. Me mandó a Paine a pedir ayuda.
```
```
Algo me siguió por la vía. Alto. Mucho más alto que un hombre. No corría. Cada vez que me daba vuelta estaba un poco más cerca.

Uno me mordió subiendo al andén. Llegué a la bodega. Aquí hay un guardia tapado con una frazada. No se mueve.
```
```
Me quedan cinco cartuchos. Ya sé para qué es el último.

A quien encuentre la escopeta: sirve. Úsela mejor que yo.

— Cabo Fuentes, Tenencia Buin
```

**G. Mensaje de Paz 2** (`story_beat`). Requiere tener `gate_key`; bandera única `beat:paz_2`. En `south_platform` y `service_corridor`.
```
Otro mensaje. Paz, 00:31. Llega de a pedazos.
«Nos van a sacar de Alameda en buses. No sé adónde. No vengas a la estación.»
«Te quiero, hermanita.»
Isabella: «Voy igual, Paz. Voy caminando.»
```

**H. Una razón para cada sala de relleno.**
- `banos.py`: el examen `BrokenMirror` agrega al final: `En una esquina del espejo, con lápiz labial: «ME FUI A BUIN POR LA VÍA. NO ME ESPEREN. — ROSA»`
- `cabina_senales.py`: examen nuevo `TrackWindow` junto a la ventana hacia la vía:
  `Desde aquí se ve la vía sur, hacia el norte.` / `Muy lejos, una linterna se mueve entre los durmientes. Alguien camina hacia Buin.` / `Isabella: «Rosa…»`
- `service_corridor.py`: el `locked_text` de `DoorToStoreroom` pasa a ser:
  `Alguien trancó esta puerta con una barra, desde este lado. Al otro lado, algo arrastra los pies. Despacio. Como si no tuviera apuro.`
- `south_platform.py`: el examen de la reja de la rampa (o `RampBarrierLook`) agrega:
  `Abajo, en la vía, hay siluetas quietas. Todas miran hacia la estación.`

### 3.2 Capítulo 2 — Las vías

**A. Intro de la vía norte** (`track_north.py`, `INTRO`). Se agrega la tercera línea:
```
Pasada la medianoche. La vía hacia el norte.
Allá adelante se ve un resplandor rojo y humo. Tiene que ser el tren de las 6:30, el que nunca llegó a Santiago.
El teléfono ya no tiene señal. El último mensaje de Paz dice: «No vengas a la estación.»
Paz, aguanta. Vamos caminando.
Leo: Yo voy adelante, como siempre.
```

**B. El sargento Rojas** (`wagon_interior.py`). Examen nuevo `RojasLook` junto al cadáver `Seated`:
```
Un sargento de carabineros, sentado como si esperara su estación. En la placa: ROJAS.
Cuidó a los heridos de este coche hasta el final. Su arma sigue arriba, en el portaequipaje.
Isabella: «El cabo Fuentes llegó a Paine, sargento. Llegó.»
```
(La última línea se dice aunque no se haya leído la libreta: funciona igual como homenaje.)

**C. Skull desde la pasarela** (`pasarela_convoy.py`, `intro` de la sala):
```
Desde la pasarela se ve todo el patio del desvío.
Allá, al fondo, entre los durmientes, hay alguien parado. Muy alto. Demasiado alto.
Parpadeo, y ya no está.
Leo: No lo mires, Isabella. Él espera que lo mires.
```

**D. Jorge y su radio** (`switch_house.py`, corrige O6 y O7).
1. Quitar el cadáver `Engineer`.
2. Puerta nueva «CUARTO DE RELÉS» (marco dibujado en `Interactables`), `voice_door` con prompt `ESCUCHAR`, `sets_flag="heard:jorge"`.
   `lines`:
   ```
   (Tres golpes desde adentro. Lentos. Después, uñas contra la lata.)
   En la puerta, con tiza: «JORGE MUÑOZ. NO ABRIR.»
   Leo: Es él, Isabella. El que detuvo el tren para que no llegara a la ciudad.
   Leo: Déjalo descansar.
   ```
   `repeat_lines`:
   ```
   (Silencio. Después, un solo golpe.)
   ```
3. Ítem nuevo `data/items/radio_jorge.tres` («Radio del maquinista», objeto de historia, **no** es llave de puerta; si `levels_test` cuenta llaves, esta no debe contar). Sobre la mesa, junto a la nota:
   pickup con `sets_flag="found:radio_jorge"`. Texto de examen o descripción del ítem:
   `La radio portátil de Jorge. Todavía tiene batería. Solo se oye estática.`
   Modelo: reutilizar uno que ya exista (radio de Buin o un bloque pequeño); no hace falta arte nuevo.

**E. Cuarto de drenaje** (`cuarto_drenaje.py`). La pista de Leo deja de decir «nada que hacer aquí»:
```
Leo: Huele a agua estancada… y a alguien que no alcanzó a salir.
Leo: La escotilla del fondo baja al paso bajo nivel. Es de una sola vía: no se puede volver por ahí.
```

**F. Final del capítulo 2** (`ui/chapter_end/chapter_end.gd`, `TEXTS[2]`, corrige O7):
```
Amanece sobre el río. Al otro lado, la estación de Buin está en silencio.
La radio de Jorge se enciende sola. Entre la estática, una voz que no es la de Paz:
«No bajen en Buin.»
```
`Next` sigue siendo `CONTINUARÁ…`.

### 3.3 Coherencia con los capítulos 3–5 (no se tocan ahora)
- Raúl aparece en la lista del tren sanitario del capítulo 3 («Cifuentes, Raúl — mordido (brazo)»): calza con lo que dice tras la puerta.
- Rosa camina a Buin de noche (carta de la temporera, capítulo 3): calza con el espejo y la linterna.
- Paz «no sé adónde» deja para el capítulo 3 la revelación de la Maestranza de San Bernardo.
- Skull: el maquinista (nota), el cabo (libreta) y la pasarela lo anuncian. Sigue sin pelea en los capítulos 1 y 2.

---

## 4. Plan para Sonnet (en este orden, un commit por paso)

1. **L3:** `infected.gd`, apagar los procesos antes del `queue_free()`. Correr `tools/audit_bounds.gd -- platform` y confirmar que ya no hay SCRIPT ERROR.
2. **Componente `story_beat`:** `levels/kit/story_beat.gd` (`class_name StoryBeat`, `extends Node3D`) con
   `@export var requires_flag := ""`, `@export var requires_item := ""`, `@export var once_flag := ""`, `@export var lines: PackedStringArray`.
   En `SceneLoader._play_intro()`, después de la intro: recorrer los `StoryBeat` de la sala y reproducir **el primero** que
   cumpla las condiciones y no tenga `once_flag`. Marcar la bandera **antes** de `Dialogue.say`. Uno por entrada a sala.
   Con `@export var play_now := false`, el `StoryBeat` no espera a entrar a la sala: revisa su bandera cada 0,25 s y suena en cuanto se cumple (emboscadas de §6).
   Respetar `intros_enabled` (las pruebas lo apagan). Agregar `k.story_beat(...)` en `roomkit.py`. Agregar una prueba en
   `systems_test.gd`: suena una vez y no se repite al volver a entrar.
3. **Textos del capítulo 1** (§3.1 A–H, O1–O5) y libreta del cabo. Regenerar las salas tocadas con su `.py`.
4. **Raúl** (§3.1-B): puerta, `voice_door` y pista de Leo en `oficina_jefe.py`. La puerta va en `Interactables`: **no**
   cambia el fondo, así que no hay re-render.
5. **Capítulo 2** (§3.2 A–F, O6–O7): Rojas, pasarela, Jorge, radio, drenaje y final. Actualizar `tests/systems_test.gd` si mira el texto del final.
6. **Baúles fuera** (O8) en `waiting_room.py` y `switch_house.py`.
7. **Física** (L1, L2, L4, L6) y **bolsos de munición** (O9). Si se mueve algo que el fondo prerenderizado dibuja,
   re-renderizar esa sala con `tools/prerender/run_all.sh` (lo que vive en `Interactables` no lo necesita).
8. **GDD** (O10): reescribir §2 (capítulos 1 y 2) y §8 (tablas de salas) según el juego real, y anotar este cambio de guion.
9. Verificación final: `GODOT=… ./tools/run_tests.sh` (13 pruebas), `tools/audit_bounds.gd` sin problemas en las 20 salas,
   `python3 tools/audit_progression.py` y `tools/audit_economy.py` sin avisos nuevos, más capturas de `oficina_jefe`,
   `switch_house` y `pasarela_convoy` con `tools/capture_rooms.gd`.

**Qué no hacer:** no escribir diálogos que no estén aquí, no agregar puzles, no tocar los capítulos 3–5, no meter
infectados en salas seguras (cualquier sala con máquina de escribir), no editar `.tscn` a mano.

**Tamaño:** pasos 1–6 son texto y datos (unas 2–3 horas de trabajo de Sonnet). El paso 7 es lo más delicado (hordas en salas elevadas).

---

## 6. Pase de suspenso y acción (pedido de Chris: pocos puzles, harto disparo, juego rápido)

Esta sección **manda sobre las anteriores** si chocan.

### Reglas
- **Puzles:** capítulo 1 = una llave (cajón de Raúl) + el casillero 0712 **opcional** (solo munición). Capítulo 2 = una llave (estuche del conductor). Nada más.
- **Textos cortos:** máximo 3 líneas por examen o pista; Raúl tiene 6 y es la excepción. Las notas son opcionales: nunca hace falta leerlas para avanzar.
- **Escalada de tres tiempos por capítulo:** *señal* (algo se oye o se ve) → *amenaza* (se acerca) → *estallido* (emboscada a tiros). Después del estallido, una sala segura para respirar.
- **Ninguna sala vacía:** en cada sala hay disparos o una pieza de historia. En las salas seguras (con máquina de escribir) nunca hay infectados.

### Motor: emboscadas en vivo (`appear_flag`)
`requires_flag` solo se mira al cargar la sala. Para emboscadas **dentro** de la sala, `infected.gd` recibe `@export var appear_flag := ""`:
si no está vacío, el infectado empieza oculto, sin colisión y sin procesos. Revisa la bandera cada 0,25 s y, cuando se activa,
aparece en su sitio en estado `chase`, con un gruñido. Además `k.infected(..., appear_flag=...)` en `roomkit.py`. Una prueba en `enemies_test.gd`.
Para el texto del estallido sirve un `story_beat` con `play_now=true`: se dispara al activarse la bandera, sin esperar a cambiar de sala.

### Capítulo 1 — escalada
| Tiempo | Dónde | Qué pasa |
|---|---|---|
| Señal | Andén norte (intro) | Calma. Isabella sin arma. (Intro actual.) |
| Señal | Sala de espera, al volver con la pistola | `story_beat` (requiere `found:pistol`, va antes del de Paz 1): «Arriba, en el techo de la estación, algo pesado camina. Se detiene justo encima de mí.» / «Leo: No es un pájaro, Isabella.» |
| Amenaza | Pasillo y bodega | Raúl tras la puerta (§3.1-B) y la puerta trancada que arrastra los pies (§3.1-H). |
| **Estallido** | Bodega, al sacar la llave del cajón | Bandera del cajón → `story_beat` inmediato: «Un crujido. La barra del pasillo cede.» / «Leo: ¡Vienen por la puerta, Isabella!». **4 infectados** con `appear_flag` en la puerta del pasillo, más don Héctor (pesado) que ya estaba. Salida rápida por el pestillo al andén sur (sala segura). |
| Cierre | Andén sur → reja | Mensaje de Paz 2 (§3.1-G) y siluetas en la vía (§3.1-H). Fin del capítulo. |

### Capítulo 2 — escalada
| Tiempo | Dónde | Qué pasa |
|---|---|---|
| Señal | Vía norte | Intro (§3.2-A) + video de Skull (existe) + primer infectado rápido (existe). |
| Amenaza | Coche de pasajeros | Rojas (§3.2-B). |
| **Estallido 1** | Coche de pasajeros, al sacar la llave del estuche | `story_beat` inmediato: «Golpes en las ventanas. Están subiendo al coche.». **3 infectados** con `appear_flag` en el extremo este (no más: el coche es angosto). |
| Amenaza | Pasarela | Skull a lo lejos (§3.2-C) + **3 infectados sobre la pasarela** (corrige L2). |
| **Estallido 2** | Paso bajo nivel (apagón) | Intro de la sala: «Arriba, sobre el techo del paso, algo enorme camina. Con cada paso cae polvo.» / «Leo: Corre, Isabella. No es para pelear.». Los infectados rápidos que ya hay + **2 más** con `appear_flag` al cruzar la mitad (bandera de un `story_beat` de zona, o `visited` de la cámara del medio si es más simple). |
| Cierre | Casa de cambios | Jorge golpea, la radio, guardar, salir. Final en suspenso (§3.2-F). |

Munición: cada estallido deja cerca un bolso (O9) con balas para lo que se gastó. Revisar con `tools/audit_economy.py` que el capítulo 1 siga entre 15 y 25 minutos de juego.

---

## 7. Plan para mejorar la gráfica (cap. 1–2, para Google Play)

Límite: Redmi 13C, renderer Compatibility, 30 fps estables. Cada punto se puede apagar en GRÁFICOS si baja los fps.

| # | Mejora | Por qué | Costo |
|---|---|---|---|
| G1 | **Re-render de fondos desactualizados:** `banos`, `storeroom`, `track_north` y `wagon_interior` (el generador es más nuevo que el fondo). **Primer fondo** para `galpon_carga`. `underpass` queda en vivo (la linterna lo ilumina). Se hace **al final**, después de los cambios de §4 y §6. | Hoy se notan saltos de calidad entre salas, y objetos que están en vivo pero no en el fondo. | Tiempo de máquina (`tools/prerender/run_all.sh`), poco trabajo. |
| G2 | **Look de cine en vivo:** una capa a pantalla completa (un `ColorRect` con shader, un solo pase): grano fino, viñeta y tinte por capítulo (cap. 1 sodio y azul frío, cap. 2 naranjo del fuego que pasa a gris de amanecer en la casa de cambios). Se activa con `GraphicsSettings`. | Une fondos y personajes en una sola imagen; es lo más barato que más se nota. | 1 shader + 1 escena; medir fps. |
| G3 | **Integrar a Isabella con el fondo:** una luz de recorte (rim) suave en Isabella y los infectados, con la dirección de la luz principal de cada cámara. Las sombras de contacto ya existen. | En salas oscuras Isabella se pierde o parece «pegada» encima. | Poco: luz direccional por zona de cámara. |
| G4 | **Sensación de disparo:** destello con luz breve en la boca del arma, sacudida pequeña de cámara (escopeta más fuerte), 40 ms de pausa al impacto y casquillos. Revisar primero qué ya hace `player_combat.gd` y sumar solo lo que falte. | «Harto disparo» tiene que sentirse bien en el teléfono. | Poco; sin arte nuevo. |
| G5 | **Lenguaje visual de los objetos:** bolsos de munición (O9) con un brillo leve; marcos de puertas legibles en todas las salas (revisar las capturas que marca `audit_doors`). | Que el jugador sepa qué se puede tomar y por dónde se sale sin leer. | Poco. |
| G6 | **Imágenes para la tienda:** capturas a 2× con `tools/capture_rooms.gd` y gráfico de 1024×500 armado en Canva. Se le muestran 2–3 opciones a Chris y él elige. | Requisito de Google Play. | Bajo. |
| G7 | **Inventario con el estilo de las referencias de Chris:** marcos por color, contador de casillas, pestañas. **Espera** a que Chris reenvíe sus dos imágenes. | Pedido pendiente. | Medio. |

Orden: G4 y G2 primero (los siente quien juega), después G3, G1 al final de todo, G6 antes de publicar y G7 cuando lleguen las imágenes.

---

## 8. Quién hace qué (decisión de Opus para ahorrar tokens)

| Quién | Hace | No hace |
|---|---|---|
| **Opus** | Guion, decisiones y revisión final con capturas y diffs. Poco volumen. | Implementación larga. |
| **Sonnet (agentes)** | Toda la implementación, **en serie y en el mismo checkout**. Comparten generadores, pruebas de 6 min y Godot: dos agentes a la vez se pisan. **S1** = §4 pasos 1–4, más `appear_flag` y el capítulo 1 de §6. **S2** = §4 pasos 5–7 y el capítulo 2 de §6. **S3** = gráfica G4, G2, G3, G5 y al final G1. Cada uno corre las 13 pruebas, hace un commit por paso y sube a `main`. | Escribir textos nuevos o cambiar decisiones. |
| **Haiku (agente)** | Verificación mecánica después de cada agente Sonnet: comprobar que cada texto del documento esté **tal cual** en los archivos, correr `audit_bounds`, `audit_progression` y `audit_economy`, y anotar diferencias al final de este archivo. Es barato y no necesita criterio. | GDScript nuevo, diseño, commits de código. |
| **ChatGPT** | Solo textos **fuera del código** (`docs/CHATGPT_P22_PROMPT.md`): ficha de Google Play y política de privacidad para la versión de los capítulos 1 y 2, y una revisión del habla chilena de los diálogos de §3 y §6, devuelta como sugerencias en un `.md`. | Tocar generadores, escenas o scripts. En P15 dejó generadores rotos y apariciones dentro de muros, y en P16 no subió la implementación. En diseño y textos rindió bien. |

## 5. Notas de ejecución (Sonnet anota aquí lo que no calzó)

- S1 (motor + cap. 1): L3 hecho (`infected.gd` apaga procesos antes del `queue_free()`); además `appear_flag` con prueba en `enemies_test.gd`.
- S1: `story_beat.gd` suena en `SceneLoader._play_intro` solo si `intros_enabled`; `play_now` también respeta `intros_enabled` (en pruebas no suena, pero los infectados aparecen igual porque dependen de la bandera). El beat `play_now` espera a que se cierre el diálogo «Encontré: …» antes de hablar.
- S1: `appear_flag` con la bandera ya puesta al cargar la sala (volver a la bodega después del estallido): el infectado vivo empieza directo en `chase`.
- S1: bandera del cajón verificada: `puzzle:station_gate_locker:container_searched` (container.gd la marca antes del mensaje «Encontré»).
- S1: pista `LeoRaul` (§3.1-B) trae solo 2 líneas en el documento; se copiaron tal cual (la 1.ª no se muestra y la 2.ª sale como línea vaga; no hay línea explícita de AYUDA).
- S1: la libreta del cabo (§3.1-F) tiene 3 bloques en el documento: quedó como 3 páginas. Posición: suelo en (-2.7, 0.02, -0.05) de la bodega, a 0,8 m de `CorpseShotgun`.
- S1: Raúl: puerta «BAÑO PERSONAL» en el muro oeste de `oficina_jefe` (z = 2,3), marco y cartel en `Interactables`. Sin re-render.
- S1: `TrackWindow` (cabina) va en (3.3, 0, -0.6), junto al muro este (hacia la vía): la cabina no tiene ventana dibujada y no se agregó una (habría que re-renderizar).
- S1: O1: se quitó el `Feeding` de `waiting_room.py` (el `.tscn` ya no lo traía porque `Scene.save` borra infectados en salas seguras). `docs/GDD.md` §8 fila 2 sigue pendiente (no era mío).
- S1: estallido de la bodega: 4 infectados `Ambush0-3` (infected, worker, police, pale) junto a la puerta del pasillo, en x -3,0 a -2,4. `audit_bounds` sin problemas en storeroom, oficina_jefe, waiting_room, platform.
- S1: munición del estallido (cap. 1) no revisada con `audit_economy.py`; queda para la verificación final.
- S1: beats de Paz 2 (`requires_item="gate_key"`): en `service_corridor` y `south_platform`; el de Paz 1 también está en `service_corridor`, así que ahí suena primero Paz 1 y Paz 2 en la entrada siguiente.

### H2 (verificación de S1)

Verificado sobre HEAD 71df6a9 (entregas 14ff967 y 826d050). Sin cambios de código, salas ni datos.

**Textos (§3.1 A–H y tabla «Capítulo 1 — escalada» de §6):** OK en todas las líneas. Ninguna FALTA ni DISTINTA. Cada línea aparece literal en su archivo: A y E en `tools/level_gen/*.py`, B en `oficina_jefe.py`, C/D/F/G en `data/documents/*.tres`, H en `banos.py`, `cabina_senales.py`, `service_corridor.py` y `south_platform.py`.

**Lógica:**
- a) `StorageChest` no aparece en `waiting_room.py` ni en `waiting_room.tscn`. OK.
- b) `storeroom.tscn` tiene 4 nodos `Ambush0-3` con `appear_flag = "puzzle:station_gate_locker:container_searched"`. OK.
- c) `waiting_room.tscn` no tiene nodos bajo `Enemies`. `south_platform.tscn` tiene solo `Body` con `start_state = "corpse"`. OK.
- d) `data/documents/carabinero_notebook.tres` existe con 3 páginas, y `storeroom.tscn` y `storeroom.py` lo referencian. OK.

**Auditorías:**
- `audit_bounds` (9 salas): 0 «SCRIPT ERROR». Sin líneas «se atraviesa». Avisos: (1) 9438 líneas «AABB size is negative» en `tools/audit_bounds.gd:131`, causadas por `get_aabb().grow(-0.15)` sobre cajas pequeñas. Es un fallo de la herramienta, no de las salas. (2) Una «pared invisible»: `cabina_senales` `ShelfAutoCollision` (0.6 x 1.0 x 0.2) en (-3.0, 0.5, 2.6). No está en el `.tscn`, así que se genera en ejecución. No sé si es nueva. (3) `leo.gd:120` «!is_inside_tree», error del motor no de script.
- `audit_progression`: PROBLEMAS: 0. `talked:raul` figura como «bandera que nadie pide», pero la consume `hide_if` de la pista de Leo, que el auditor no cuenta como petición.
- `audit_economy`, capítulo 1: 18 → 15 enemigos. Munición: 9mm 164 → 184, fusil 75 → 105, escopetas 20 igual, curas 5 igual, armas igual.

**Problemas a decidir:**
1. Economía cap. 1: la emboscada suma 4 (infected +1, worker +1, police +1, pale +1). El total neto baja 3, así que se quitaron 7 enemigos: police −3, infected −2, worker −1, pale −1. Solo 2 están explicados: los infectados de `waiting_room` (sala segura, consistente con §6). Los otros 5 no están en §5. Hay que confirmar si fue intencional.
2. Munición del estallido (pendiente de S1): sube 9mm y fusil, pero no puedo confirmar que sea el bolso O9 junto al estallido sin revisar las escenas.

Textos y lógica: OK. Auditorías: sin errores de script. Queda el punto 1 de economía.

### S2 (capítulo 2, escalada, física, bolsos y GDD)

**Hecho (un commit por tema; los archivos compartidos fuerzan algunos agrupamientos):**
- Cap. 2 §3.2 A–F: intro de `track_north` (3.ª línea), `RojasLook` (wagon_interior), intro de la pasarela (Skull), Jorge tras la puerta «CUARTO DE RELÉS» (`voice_door`, `heard:jorge`), cadáver `Engineer` fuera, ítem `data/items/radio_jorge.tres` (KEY sin `lock_ids`, modelo `field_radio`, pickup `JorgeRadio` con `found:radio_jorge` sobre la cama), pista de Leo del drenaje y final «La radio de Jorge…» (`chapter_end.gd`). `systems_test` no mira ese texto: sin cambios.
- Estallido 1 (coche): 3 `Ambush` con `appear_flag = puzzle:cap2_tool_case:container_searched` + `StoryEstallido` `play_now`. Estallido 2 (paso bajo nivel): intro de la sala, componente nuevo `levels/kit/flag_zone.gd` (Area3D que marca `zone:underpass_mid` al cruzar x = 0; helper `k.flag_zone`) y 2 `Ambush` con esa bandera. `audit_progression.py` ahora cuenta `appear_flag` como bandera pedida. Prueba `_ambushes()` en `chapter2_test.gd`.
- O8: sin `StorageChest` en `switch_house` (el de `waiting_room` ya lo había quitado S1).
- L1 `LooseBogie` sólido. L4: `tracks_common.mouth_debris` (montón + reja caída, en Interactables) en la boca oeste de `track_north` y `derailed_train`, y también en la boca este de `track_north` (el audit la marcaba como pared invisible). L6: `TableShells` (3,1, 2,0), `waiting_room/Ammo` (-3,0, -2,3), `MauserAmmo` (-4,2, 0,55); `audit_visibility` sin problemas.
- L2: `hordes.py` con `ELEVATION` (pasarela 2,6): `Horde0–2` y `Supply0–1` quedan sobre la pasarela; los dos pálidos ya no están «lying» (3 infectados despiertos en la pasarela).
- O9: `tools/level_gen/bags.py` (`add_bag`, `k.bag`); los `Supply` de los capítulos 1 y 2 (tabla `BAGS` en hordes.py) son bolsos («REGISTRAR BOLSO», estación) o mochilas («REGISTRAR MOCHILA», vías) con las mismas cantidades; puzzles `data/puzzles/supply_*.tres`. Bolsos nuevos junto a cada estallido: bodega (9 mm 12 + cartuchos 4), vagón (9 mm 15), paso bajo nivel (9 mm 10 + cartuchos 4).
- Pedido de Opus: `infected.gd` (muerto con `collision_mask = 1`) y `rail_track.gd` (vía baja) ya venían modificados: commit aparte. Rieles de `derailed_train`: `TrackTorn1/2` fuera; 4 barras sueltas sólidas (`LooseRailA/B`, `BentRailA/B` doblado) contra el coche, z ≈ 2,3; `TrackBent` alineado con `TrackEast` (z = 1,0, giro 0,03).
- GDD §2 (caps. 1 y 2) y §8 reescritos según el juego real, con la nota «Cambio de guion».

**No calzó / decisiones:**
- Los bolsos de hordes van donde `plan_hordes` dejó el hueco, no pegados a un muro o mueble (el plan no conoce los muros). Los 3 bolsos de estallido sí están junto a un muro/hueco de asientos.
- Los rieles del norte (z ≈ -1,2) caen dentro del bloque de la locomotora: se pusieron solo al sur.
- El de la bodega y los demás bolsos se dibujan en vivo (Interactables); no tocan el fondo.
- `audit_economy` (munición): cap. 1 9 mm 196, cartuchos 24, fusil 105; cap. 2 cartuchos 60, 9 mm 133, fusil 20. Cap. 1 antes (H2): 9 mm 184, fusil 105.
- `levels/kit/flag_zone.gd.uid` no se generó (Godot headless no lo crea); el motor lo hará al abrir el proyecto.

**Salas que necesitan re-render (el generador cambió algo del fondo):** `track_north` (escombros en las bocas, bogie sólido), `derailed_train` (escombros, rieles sueltos, vías `TrackBent` y sin `TrackTorn`), `rail_track.gd` afecta a todas las salas con vía. Lo demás (bolsos, Jorge, radio, Rojas, bolsos de estallido) vive en Interactables y no necesita re-render. `waiting_room` y `storeroom` solo movieron pickups.

**Infectados cap. 2 (`grep -c 'parent="Enemies"' levels/tracks/*.tscn`):** antes 38, después 42 (+3 coche, +2 paso bajo nivel, −1 cadáver `Engineer` de la casa de cambios). Vivos no cuentan el cadáver: +5 netos.

**audit_bounds (cap. 2: las 10 salas):** sin «se atraviesa», sin «fuera de alcance», sin zonas separadas; solo el aviso conocido de `leo.gd:120` en el motor. Cap. 1 revisado además: `cabina_senales` mantiene la pared invisible `ShelfAutoCollision` (ya existía).
Pruebas: `run_tests.sh` EXIT 0.
