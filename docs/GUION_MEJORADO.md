# Paine — Guion mejorado, capítulos 1 y 2 (propuesta)

Autor: dirección narrativa (Claude). Fecha: 14-12-2026. **Propuesta: no se editó el repo.**
Base leída: `CLAUDE.md`, `docs/GDD.md`, `docs/REVISION_CAP1_2_OPUS.md`, `docs/GUION.md`, `docs/GUION_FINAL.md`,
`docs/PROPUESTA_SUSPENSO.md`, `docs/PLAN_ENCUENTROS_CINEMATICOS.md`, `docs/PLAN_MOVIMIENTO_GRAFICA.md` §3b, los 20 generadores
de sala de los capítulos 1 y 2 (`tools/level_gen/*.py`), `data/documents/*.tres`, `data/items/*.tres`,
`ui/chapter_end/chapter_end.gd`, `ui/dialogue/dialogue.gd`, `levels/kit/leo_hint.gd`.

**Inventario medido:** 250 textos únicos en pantalla en las 20 salas (sin contar 12 documentos ni 14 ítems). Están en
`/tmp/claude-0/s/182397790207/scratchpad/cap1.txt` y `/tmp/claude-0/s/182397790207/scratchpad/cap2.txt` (formato
`archivo:línea <TAB> texto`), sacados con `/tmp/claude-0/s/182397790207/scratchpad/scripts/extract.py`. Las tablas de §D
citan esas posiciones. Si una línea se movió desde hoy, basta con buscar el texto original.

**Cómo leer las tablas:** `<br>` separa líneas de la caja de diálogo. Cada línea propuesta tiene ≤ 70 caracteres.
«(sin cambios)» = el texto actual funciona y se queda. **Canon que no cambia:** llaves, puzles, orden de objetos,
banderas, nombres de nodos e ids. Solo cambia el TEXTO. Lo que suma un hecho nuevo va marcado **[PROPUESTA DE CANON]**.

### Límites técnicos que respeta este guion (medidos en el código)
- Caja de diálogo: fuente de 28 px, ancho de pantalla − 220 px, unas 3 líneas visibles (`tools/level_gen/dialogue.py:14-21`).
  Con ≤ 70 caracteres por línea, nunca se pasa de 2 renglones.
- `Dialogue.say` **pausa el juego**. `Dialogue.shout` no pausa: 2,2 s por línea, abajo (`ui/dialogue/dialogue.gd:107`).
  Todo lo que ocurre en plena acción (estallidos, gritos, ecos) se propone como `shout`.
- Pistas de Leo (`levels/kit/leo_hint.gd:2-4`): **la línea 1 no se muestra nunca**, la 2 es la vaga (después de 40 s) y
  la 3 es la explícita (AYUDA). Las tablas reescriben la 2 y la 3. La 1 puede quedar igual o vacía.
- Solo `Leo`, `Rosa` y `Paz` tienen nombre y color en la caja (`dialogue.gd:97-101`). «Raúl:», «Fuentes:», «Isabella:» salen
  como texto blanco con el prefijo pegado. Ver decisión G8.

---

## A. Diagnóstico: por qué hoy es fome

**1. Exposición plana: los personajes hablan como un manual de instrucciones.**
- Raúl, mordido, a punto de morir, dicta un plano: «La llave del candado está en el cajón de mi mesa, en la bodega. Con don
  Héctor adentro. Si lo ve, no lo mire a la cara. Dispárele.» (`oficina_jefe.py:99`, 141 caracteres en una sola caja).
- Rojas, desangrándose, explica el calibre: «Usa las mismas balas que su pistola.» (`wagon_interior.py:65`). Leo lo repite
  tal cual dos líneas después (`wagon_interior.py:79`).
- Leo funciona como GPS: «Sigue por la puerta de servicio del muro sur hacia TREN DESCARRILADO.» (`track_north.py:112`),
  «Avanza por el andén hasta el túnel del extremo este, donde brilla el resplandor rojo, y toca SEGUIR…»
  (`south_platform.py:108`, 128 caracteres).

**2. Todas las voces son la misma voz.** Raúl, Fuentes, Rojas y Lucho dicen lo mismo con la misma forma: usted, dato,
instrucción, despedida. «Váyase por la vía, mija» (`oficina_jefe.py:99`) · «Tome la escopeta» (`storeroom.py:56`) ·
«Lléveselo» (`wagon_interior.py:65`) · «Lléveselas. Yo ya no las voy a ocupar» (`cuarto_drenaje.py:27`). Si se tapan los
nombres, no se sabe quién habla. Fuera de Raúl («mijita»), no hay ni un giro chileno en dos capítulos.

**3. Isabella no existe como personaje.** En dos capítulos habla **6 veces** (`waiting_room.py:139`, `service_corridor.py:69`,
`105`, `cabina_senales.py:72`, `storeroom.py:58`, `wagon_interior.py:64`). Leo tiene **86** textos (incluidas las líneas 1 de pista que no se muestran). Isabella no tiene miedo,
humor ni opinión. La protagonista es una cámara.

**4. La narración explica la emoción en vez de provocarla.** «Leo no se despega de mis pies. Ella también lo siente.»
(`platform.py:35`) · «Desde aquí todo parece más tranquilo.» (`ticket_office.py:60`) · «Las maletas siguen ahí. Nadie
volvió por ellas.» (`south_platform.py:86`) es la excepción buena: muestra y no explica.

**5. Las cosas no dan miedo.** Los examinadores de objetos describen inventario técnico: «Un transformador de señales. / La
carcasa está caliente, pero el circuito está muerto.» (`sala_maquinas.py:42`) · «Las palancas están soldadas. Nadie mueve esto
desde los 70.» (`cabina_senales.py:44`) · «Una caja de empalmes. Los cables están arrancados a tirones.» (`service_corridor.py:49`).
Ninguno tiene una persona detrás, una pregunta o un detalle que incomode.

**6. Sin ganchos ni subtexto.** El fin del capítulo 1 resume lo que el jugador ya hizo: «No va a pasar ningún tren. Isabella y
Leo bajan a la vía y caminan hacia el norte…» (`ui/chapter_end/chapter_end.gd:24`). Nadie miente, nadie calla, nadie quiere
algo distinto de lo que dice. Los moribundos aceptan su muerte con calma de funcionario.

**7. Sin ritmo.** 63 de los 250 textos pasan de 70 caracteres. El mensaje de Paz 1 se repite idéntico en 4 salas
(`waiting_room.py:171`, `service_corridor.py:104`, `oficina_jefe.py:109`, `cabina_senales.py:70`; suena una sola vez, pero
es largo: 113 caracteres en una línea). Los estallidos usan `say` y pausan el juego justo en el susto (`storeroom.py:72`,
`wagon_interior.py:55`).

**8. Contradicciones que rompen la confianza (solo texto):**
- `gate_key.tres:11` dice «PORTÓN ANDÉN SUR», pero abre la **reja de la rampa** (`south_platform.py:72`). El «portón al
  andén sur» es otra puerta, trancada (`platform.py:178`). El jugador cree que la llave abre el portón.
- El diario de Raúl se corta («Yo no alcan», `stationmaster_diary.tres:9`) como si lo hubieran atacado en la bodega, pero Raúl
  está vivo tras su puerta (N7 de `PROPUESTA_SUSPENSO.md`).
- `track_north.py:105`: Arturo «corrió hacia el lado equivocado», pero corrió hacia el norte, que es justo adonde va Isabella.
- El Leo de `storeroom.py:97` y de `south_platform.py:107` dice dos veces «Raúl escribió dónde dejó la llave».
- Isabella cambia de formato: a veces `Isabella: «…»` y a veces `Isabella: …` sin comillas (`storeroom.py:58`, `wagon_interior.py:64`).

---

## B. Biblia de voz

Regla general: **una idea por línea, el verbo primero, cero adjetivos de relleno.** El chileno se nota en el ritmo y en una
palabra por escena, no en una lluvia de modismos. Nada de «cachai» en cada frase.

| Personaje | Rasgos | Muletillas (moderadas) | Evita |
|---|---|---|---|
| **Isabella** | Cansada, asustada, ingeniosa. El humor es su escudo: ironía seca cuando tiene miedo. Habla consigo misma y con Leo. Frases de 2–7 palabras. Cuando algo le duele, calla («…»). | «Ya.», «Ya, Leo.», «Tonta» (cariñoso, a Paz), «po» solo con Paz. | Discursos, explicar lo que siente, frases heroicas («¡Voy a salvarte!»), garabatos fuertes. |
| **Leo** | Bajito y sensorial: huele, oye, ve en lo oscuro. Sabe más de lo que dice. Ternura seca y algo de humor felino. Dice «Isabella» solo cuando hay peligro o cariño. Siembra sin explicar («Siempre te he llevado yo»). | «Huele a…», «Escucha.», «Yo voy adelante.» | Indicaciones tipo GPS (eso solo en la línea de AYUDA), nombrar paredes y puntos cardinales, decir que es inmune o que murió. |
| **Paz** (mensajes) | Hermana mayor, mandona, cariñosa, escribe apurada. Esconde el miedo dando órdenes. | «hermanita», mayúsculas para mandar («NO vengas»), un mensaje sin puntuación cuando se quiebra. | Explicar la trama. Párrafos. |
| **Raúl** | Jefe de estación de toda la vida. Formal y paternal; orgullo ferroviario y vergüenza. Ya se resignó. | «mijita», «no más», «usted». | Pánico. Dar más de un dato por línea. |
| **Cabo Fuentes** | Miliciano joven. Se aferra al reglamento para no llorar. Quiere que alguien sepa que cumplió. | «señorita», «mi sargento», «¿cachó?» (una vez). | Hablar como sargento. Heroísmo. |
| **Sargento Rojas** | Mayor, seco, de pocas palabras. Da órdenes. Ternura escondida por su cabo. | «el cabro» (por Fuentes), órdenes de 3 palabras. | Explicar armas o calibres. |
| **Don Lucho** | Guardavías de campo. Campechano, humor negro rural, cuenta las cosas como chiste para no asustar. | «niña», «oiga», «pa' arriba». | Lenguaje técnico. Solemnidad. |
| **Jorge** (nota y golpes) | Maquinista. Oficio y culpa. Tomó una decisión por 212 personas. | «el D-16008», «mi máquina». | Justificarse demasiado. |
| **Arturo** | Oficinista, terno, educado hasta el absurdo. La cortesía es su negación: sale a caminar por la vía de noche como quien va a la oficina. | «señorita», «perdone». | Gritar. Llorar. |
| **Hernán** | Obrero, chaqueta de trabajo. Urgente, obstinado; habla en frases de trabajo. Se aferra a una foto. | «mi señora», «al tiro». | Escuchar a nadie. |
| **La muchacha** | Escolar, rápida, rabia y miedo mezclados, tutea y vosea. | «¿estái…?», «o sea». | Usted. Frases largas. |
| **Rosa** (solo notas) | Boletera, práctica y maternal. Letra de cuaderno, horas exactas, un detalle doméstico. | «don Héctor», «por si se le olvida». | Dramatismo. Nunca insinuar todavía lo de Skull. |
| **Milicia** (textos oficiales) | Burocracia fría. El contraste con lo que pasa es el chiste negro. | «Se ruega», «sin novedad». | — |

**Humor negro:** solo en Isabella, Raúl, Lucho y en los papeles oficiales. Nunca en Leo ni en un momento de muerte.
Uno por sala como máximo.

---

## C. Estructura emocional

### Capítulo 1 — La estación (15–25 min)

| Acto | Salas | Qué siente el jugador | Pico / alivio |
|---|---|---|---|
| **I. Nadie** | Andén norte, encuentro con Arturo, sala de espera, boletería | Extrañeza. Un tren que no llega, un padre que se va a pie, una pistola que alguien dejó «para ti». | **Pico:** pasos en el techo (sala de espera). **Alivio:** Isabella le hace un chiste a Leo. |
| **II. La estación habla** | Andén con horda, Hernán en la oficina, Raúl tras la puerta, pasillo, salas opcionales | Hay gente, y todos van a morir. La estación se llena de voces que no abren. | **Pico:** horda del andén; la puerta trancada que arrastra pies. **Alivio humano:** Raúl («No abra, mijita»). |
| **III. La bodega** | Bodega (Fuentes, Héctor, cajón), andén sur | Culpa y estallido. Hablar con Fuentes es verlo morir. El cajón abre la puerta. | **Pico máximo:** apagón y emboscada. **Alivio:** Paz 2 («ya estoy en la estación, tonta»). **Gancho:** las siluetas de la vía se dan vuelta hacia la rampa. |

### Capítulo 2 — Las vías (15–25 min)

| Acto | Salas | Qué siente el jugador | Pico / alivio |
|---|---|---|---|
| **I. Los que se fueron** | Vía norte, tren descarrilado, caseta | Pagos del capítulo 1: Arturo muerto con su maletín y Hernán, que «la encontró». La vía cobra. | **Pico:** el Skull en video y el primer rápido. **Alivio:** caseta (sala segura). |
| **II. El tren** | Coche (Rojas), convoy, galpón, pasarela | Lealtad entre milicianos («Era bueno el cabro»). Algo alto mira desde el patio. | **Pico:** estallido del coche; Skull desde la pasarela. **Alivio:** Lucho y su humor negro. |
| **III. Abajo y BUIN** | Drenaje, paso bajo nivel, casa de cambios | Huida a ciegas y después silencio. La muchacha pregunta por su papá, y el jugador sabe. | **Pico:** paso bajo nivel. **Alivio frágil:** Jorge golpea; Isabella le da las gracias. **Gancho final:** la muchacha («No bajes en Buin») + la radio («No bajen en Buin») + cartel BUIN. Dos voces distintas avisan lo mismo: el jugador llega al capítulo 3 con miedo de la ciudad que viene. |

**Curva** (se alinea con `PROPUESTA_SUSPENSO.md` §B, sin duplicarla: esta propuesta pone la palabra sobre su puesta en escena):
```
Cap. 1: 0 Andén → 1 Arturo → 3 techo → 4 horda → 2 Hernán → 2 Raúl → 3 pasillo → 4 Fuentes/Héctor → 5 APAGÓN → 1 Paz 2 → 2 siluetas
Cap. 2: 3 vía/Skull → 3 Hernán muerto → 0 caseta → 3 Rojas → 5 coche → 4 convoy → 4 pasarela/Skull → 2 Lucho → 5 paso → 1 Jorge → 2 muchacha → BUIN
```

---

## D. Textos reescritos (listos para pegar)

### D1. Capítulo 1

#### Andén norte — `tools/level_gen/platform.py`

| ID | Original (archivo:línea) | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T01 | `:35` intro (6 líneas): «Viernes, 23:40. Estación de Paine.» / «Mensaje de Paz, 22:10: «Dicen en la tele que esta noche pasa un tren de evacuación por Paine. Súbete con Leo. Te espero en Alameda.»» / «No hay nadie. Ni guardia, ni pasajeros. Ni un solo tren en la vía.» / «Leo no se despega de mis pies. Ella también lo siente.» / «Leo: Tranquila, Isabella. Si no sabes por dónde seguir, quédate quieta un momento y mírame.» / «Leo: Yo te llevo. Siempre te he llevado yo.» | Viernes, 23:40. Estación de Paine.<br>Paz, 22:10: «Pasa un tren de evacuación por Paine. Súbete con Leo.»<br>Paz: «Te espero en Alameda. No te quedes dormida.»<br>Ni guardia, ni pasajeros, ni tren. Solo zumban las luces.<br>Isabella: «Un tren de evacuación. A la hora. En Chile.»<br>Leo: El tren ya tendría que haber pasado. Algo no está bien. | Intro · partida nueva | Dos voces en 6 líneas: Paz mandona y Isabella irónica. La línea de Leo es la de `PLAN_ENCUENTROS_CINEMATICOS.md` §4. «Siempre te he llevado yo» **no se pierde**: pasa a la intro del capítulo 2 (T50), donde pesa más. El tutorial de «quédate quieta y mírame» se va: ya lo enseña la pista de Leo con el botón LEO. |
| T02 | `:178` «El portón al andén sur. Está trancado con una barra por el otro lado.» | El portón al andén sur. Trancado por el otro lado.<br>Alguien no quería que nada entrara desde allá. | Puerta trancada | Lo mismo, con una pregunta inquietante. |
| T03 | `:185-186` runner Arturo: «¡Sal de aquí, niña! ¡Vienen por la vía, son un montón!» / «Leo: No lo sigas, Isabella. Ese grito ya no era de él.» | **Lo reemplaza la escena E1** (encuentro). Si el corredor se queda como respaldo: «¡Váyase de aquí, señorita! ¡Vienen por la vía!» / after_lines: «Leo: No lo sigas. Ese grito ya no era de él.» | Gente que huye | Coherencia con el Arturo cortés de E1 (no tutea). |
| T04 | `:198` LeoWaitingRoom L2: «Leo: Huele a pólvora... Alguien disparó en la estación. Busquemos de dónde salieron esas balas.» | Leo: Huele a pólvora. Aquí disparó alguien, y no hace tanto. | Pista vaga | 61 caracteres; da miedo y da dirección. |
| T05 | `:198` L3: «Leo: Entra a la sala de espera; allí empezamos a buscar de dónde salieron las balas.» | Leo: Entra a la sala de espera. Ahí hay luz. | AYUDA | Corto y concreto. |
| T06 | `:199` LeoGateKey L2: «Leo: Ese portón se traba del otro lado.» | Leo: Ese portón se abre desde el andén sur. No desde aquí. | Pista vaga | — |
| T07 | `:199` L3: «Leo: Al andén sur se llega por la bodega o por la sala de máquinas. Este portón se abre desde allá.» | Leo: Al andén sur se llega por la bodega o por la sala de máquinas. | AYUDA | 67 caracteres. |

#### Sala de espera — `waiting_room.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T08 | `:139` Clock: «Un reloj de pared. Se detuvo: la aguja corta en el 7 y la larga en el 12.» / «Siete y doce. Una bala le rompió el vidrio justo a esa hora.» / «Isabella: «7:12... eso debe estar anotado en otra parte.»» | Un reloj de pared, parado. Las siete y doce.<br>Tiene un balazo en el vidrio. Alguien le disparó a la hora.<br>Isabella: «7:12. Me lo voy a tener que acordar.» | Examinar | Mantiene la pista 0712. Isabella habla como persona («me lo voy a tener que acordar» = sabe que es clave). |
| T09 | `:141` VendingLook: «La máquina de bebidas zumba sola.» / «Hay sangre en el vidrio, a la altura de la boca.» | La máquina de bebidas zumba sola.<br>Sangre en el vidrio, a la altura de una boca. Por dentro. | Examinar | «Por dentro»: lo imposible da miedo. **Si el fondo no lo admite, quitar «Por dentro».** |
| T10 | `:143` Ticket: «Las ventanillas tienen rejas.» / «Adentro hay una lámpara encendida. Se entra por la puerta de SOLO PERSONAL.» | Las ventanillas tienen reja. Adentro hay una lámpara prendida.<br>Isabella: «SOLO PERSONAL. Hoy soy personal.» | Examinar | Guía + humor seco de Isabella. |
| T11 | `:169` LeoTicketOffice L2: «Leo: Aquí no hay nadie, Isabella. Todavía.» | (sin cambios) | Pista vaga | Es buena. |
| T12 | `:169` L3: «Leo: Entra por la puerta SOLO PERSONAL hacia la boletería.» | (sin cambios) | AYUDA | — |
| T13 | `:170` StoryTecho: «Arriba, en el techo de la estación, algo pesado camina. Se detiene justo encima de mí.» / «Leo: No es un pájaro, Isabella.» | Arriba, en el techo, algo pesado camina.<br>Se detiene. Justo encima de mí.<br>Leo: No es un pájaro.<br>Isabella: «Gracias, Leo. Muy útil.» | Story beat (`found:pistol`) | Miedo y alivio en la misma escena. Tres pausas cortas en vez de una frase larga: el ritmo del susto. |
| T14 | `:171` StoryPaz1 (y sus copias en `service_corridor.py:104`, `oficina_jefe.py:109`, `cabina_senales.py:70`) | El teléfono vibra. Paz, 23:52.<br>Paz: «¿Ya estás arriba del tren? En Alameda se cortó la luz.»<br>Paz: «Hay militares en la puerta. No dejan salir a nadie.»<br>Le escribo: «No hay ningún tren.» Una raya de señal. No sale.<br>Leo: Va a llegar. Lo que importa siempre encuentra el camino. | Story beat (`beat:paz_1`) | Con el prefijo `Paz: ` sale con su nombre y su color. Las líneas pasan de 113 a menos de 70 caracteres. **Las 4 copias se cambian igual.** |
| T15 | `:172` LeoTypewriter L2: «Leo: Úsala cuando puedas. Yo no sé escribir, pero sé esperar.» | (sin cambios) | Pista vaga | La mejor línea de Leo del juego. |
| T16 | `:172` L3: «Leo: Acércate a la máquina y elige GUARDAR cuando te pregunte. Así no perderemos lo que avanzamos.» | Leo: Toca la máquina y elige GUARDAR. Así no perdemos nada. | AYUDA | 59 caracteres. |

#### Boletería — `ticket_office.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T17 | `:57` LeoSafe L2: «Leo: Habla del casillero de Héctor, en el pasillo de servicio. La clave es una hora.» | Leo: Rosa le dejó la clave a Héctor. Es una hora. | Pista vaga | — |
| T18 | `:58` L3: «Leo: La hora en que volvieron los pasajeros: está en el libro y en el reloj de la sala de espera.» | Leo: La hora del reloj de la sala de espera. Está en el libro. | AYUDA | — |
| T19 | `:60` Windows: «Por la ventanilla se ve la sala de espera.» / «Desde aquí todo parece más tranquilo.» | Por la ventanilla se ve la sala de espera.<br>Rosa vendía boletos aquí. Veía llegar a todo el pueblo. | Examinar | Rosa existe antes de su nota. |
| T20 | `:72` LeoGuardDesk L2: «Leo: Rosa la dejó para alguien. Para ti.» | (sin cambios) | Pista vaga | Buena. |
| T21 | `:72` L3: «Leo: Recoge la pistola y las balas del escritorio del guardia.» | (sin cambios) | AYUDA | — |
| T22 | `:73` LeoCorridor L2: «Leo: El jefe de estación dejó cosas escondidas por todo el lugar.» | Leo: Detrás de JEFATURA respira alguien. Despacio. | Pista vaga | Anuncia a Raúl (y a Hernán) en vez de prometer «cosas escondidas» que no existen. |
| T23 | `:73` L3: «Leo: Por JEFATURA llegas a la oficina. La bodega está al fondo del pasillo de servicio, desde el andén norte.» | Leo: JEFATURA da a la oficina. La bodega está al fondo del pasillo. | AYUDA | 67 caracteres. |

#### Baños — `banos.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T24 | `:42` BrokenMirror: «El espejo está roto desde dentro.» / «Entre las grietas hay marcas de dedos húmedos.» / «En una esquina del espejo, con lápiz labial: «ME FUI A BUIN POR LA VÍA. NO ME ESPEREN. — ROSA»» | El espejo está roto desde adentro. Marcas de dedos húmedos.<br>Con lápiz labial: «ME FUI A BUIN POR LA VÍA. — ROSA»<br>Y abajo, más chico: «NO ME ESPEREN.» | Examinar | Mismo canon. «Más chico» hace pensar: lo escribió después, ¿más débil?, ¿sabiendo algo? Siembra sin decir. |

#### Pasillo de servicio — `service_corridor.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T25 | `:35` locked DoorToStoreroom: «Alguien trancó esta puerta con una barra, desde este lado. Al otro lado, algo arrastra los pies. Despacio. Como si no tuviera apuro.» | Trancada con una barra. Desde este lado.<br>Al otro lado, algo arrastra los pies. Sin apuro. | Puerta | Mismo efecto en 2 líneas cortas. |
| T26 | `:39` «La compuerta está trabada desde el otro lado, en la sala de máquinas.» | Trabada desde la sala de máquinas. | Puerta de un sentido | — |
| T27 | `:49` FuseBox: «Una caja de empalmes. Los cables están arrancados a tirones.» | Una caja de empalmes. Los cables, arrancados a tirones.<br>Hay pelos enredados en el cobre. | Examinar | Lo arrancó alguien, no algo. |
| T28 | `:53-54` code_lock: «El candado no cede. Son cuatro números: una hora.» / «Clic. El candado del casillero de don Héctor se abre.» | (sin cambios) / Clic. El casillero de don Héctor se abre. | Casillero | — |
| T29 | `:58` «El casillero de don Héctor tiene un candado de cuatro números.» | Casillero «H. SOTO». Candado de cuatro números. | Casillero | El nombre conecta con el papelito de Rosa. |
| T30 | `:62` LeoLocker L2: «Leo: Rosa le dejó un papel sobre la caja fuerte de la boletería. Ahí dice cuál es la clave.» | Leo: Rosa dejó la clave en un papel, en la boletería. | Pista vaga | — |
| T31 | `:63` L3: «Leo: Es la hora en que volvieron los pasajeros: 7:12. Prueba 0712.» | (sin cambios) | AYUDA | — |
| T32 | `:69` runner Hernán | **Lo reemplaza la escena E2** (oficina del jefe). Si se queda el corredor: «¿Vio a una mujer de abrigo rojo? ¡Es mi señora!» / «¡Venía en el de las 6:30!» / «Isabella: ¡Espere! ¡Por ahí no!» | Gente que huye | — |
| T33 | `:92` LeoStoreroom L2: «Leo: Yo los huelo. Si les bufo, es que se van a levantar.» | Leo: No todos los del suelo están muertos. Yo los huelo. | Pista vaga | La L1 (que no se muestra) tenía la idea buena: se pasa a L2. |
| T34 | `:92` L3: «Leo: Aparta la barra caída y avanza hacia la BODEGA; si bufo, alguno se levantará.» | Leo: Aparta la barra y entra a la BODEGA. Si bufo, dispara. | AYUDA | — |
| T35 | `:93` LeoBack L2: «Leo: El candado no está aquí. Está donde termina el andén.» | (sin cambios) | Pista vaga | — |
| T36 | `:93` L3: «Leo: Desde la bodega sal al andén sur y usa la llave en la reja de la rampa.» | (sin cambios, 70 caracteres justos) | AYUDA | — |
| T37 | `:105` StoryPaz2 (y su copia en `south_platform.py:120`) | Otro mensaje. Paz, 00:31. Llega a pedazos.<br>Paz: «Nos sacan de Alameda en buses. No dicen adónde.»<br>Paz: «NO vengas a la estación. Prométemelo.»<br>Paz: «te quiero hermanita»<br>Isabella: «Ya estoy en la estación, tonta. Voy caminando.» | Story beat (`beat:paz_2`) | La minúscula sin puntos es Paz quebrándose. La respuesta de Isabella es el corazón del capítulo: humor y amor en una línea. Se mantiene «No vengas a la estación» (lo cita `track_north.py:8`). |

#### Oficina del jefe — `oficina_jefe.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T38 | `:99` RAUL_LINES (6) | (Una respiración al otro lado. Una frente se apoya en la puerta.)<br>Raúl: No abra, mijita. Me mordieron en el andén. Ya tengo el frío.<br>Raúl: No viene ningún tren. Cerraron la línea en Buin.<br>Raúl: La llave de la reja está en el cajón de mi mesa. En la bodega.<br>Raúl: Con don Héctor adentro. No le mire la cara. Dispárele no más.<br>Raúl: A las cuatro pasa un tren militar por los mordidos. Lo espero.<br>Raúl: Usted váyase por la vía. Y no se dé vuelta. | Voice door (LLAMAR) | Los mismos datos (llave, Héctor, tren de las 4 que lo conecta con el capítulo 3), uno por línea. «Dispárele no más» suena a jefe de estación chileno. Son 6 líneas de Raúl, como hoy, más la acotación. «Reja» en vez de «candado» corrige la confusión con el portón. |
| T39 | `:100` RAUL_REPEAT: «(Raúl no contesta. Solo se oye su respiración, cada vez más lenta.)» | (Nadie contesta. La respiración ya no lleva el ritmo.) | Segunda visita | Peor señal, menos palabras. |
| T40 | *(nuevo, si se hace K4/`turned_lines` de PROPUESTA_SUSPENSO idea 6)* | (Un golpe seco contra la puerta. Después, uñas.)<br>Leo: Ya no es Raúl, Isabella. No llames. | Al volver tras el estallido | Cierra el arco de Raúl. |
| T41 | `:108` LeoRaul L2: «Leo: Toca la puerta, Isabella. Despacio.» | Leo: Ahí adentro hay alguien vivo. Toca despacio. | Pista vaga | La L1 no se muestra: su idea («Vivo. Todavía.») se perdía. |

#### Sala de máquinas — `sala_maquinas.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T42 | `:41` FuseBoard: «El tablero de señales. Los portafusibles están negros, derretidos.» / «Esto no vuelve a funcionar. Mejor así: nadie va a mandar trenes.» | El tablero de señales. Fusibles negros, derretidos.<br>Isabella: «Ya nadie va a mandar trenes. Ni a recogernos.» | Examinar | Isabella dice en voz alta lo que el jugador teme. |
| T43 | `:42` Transformer: «Un transformador de señales.» / «La carcasa está caliente, pero el circuito está muerto.» | Un transformador. La carcasa está tibia.<br>Alguien se apoyó aquí hace poco. Hay una mano de sangre. | Examinar | De inventario a amenaza. |

#### Cabina de señales — `cabina_senales.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T44 | `:44` Levers: «Las palancas están soldadas. Nadie mueve esto desde los 70.» / «El panel lleva años muerto: el cable se pierde en la pared.» | Palancas soldadas. Nadie mueve esto desde los setenta.<br>Isabella: «Igual que el resto de EFE.» | Examinar | Humor negro chileno de una línea. Si se veta (G3), dejar solo la 1.ª. |
| T45 | `:72` TrackWindow: «Desde aquí se ve la vía sur, hacia el norte.» / «Muy lejos, una linterna se mueve entre los durmientes. Alguien camina hacia Buin.» / «Isabella: «Rosa…»» | Desde aquí se ve la vía, hacia el norte.<br>Muy lejos, una linterna entre los durmientes. Va hacia Buin.<br>La luz se detiene. Como si alguien se diera vuelta a mirar.<br>Isabella: «¿Rosa?» | Examinar | Mismo canon (Rosa camina a Buin). La luz que «mira» siembra lo que viene con Rosa sin decirlo (regla GDD: solo indicios). |

#### Bodega — `storeroom.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T46 | `:52-57` Fuentes `lines` (acotación + 5) | (Un miliciano joven, sentado contra la pared. Trapo rojo al cuello.)<br>Fuentes: No se acerque tanto, señorita. Me mordieron en el andén.<br>Fuentes: Ya ni me miran, ¿cachó? Saben que soy de ellos.<br>Fuentes: Mi sargento, Rojas, quedó en el tren volcado.<br>Fuentes: Si lo ve, dígale que llegué a Paine. Que cumplí.<br>Fuentes: Tome la escopeta. Le quedan cinco. A la cabeza, si me paro. | Moribundo (HABLAR) | Joven que se aferra al deber («que cumplí»). «Ya ni me miran» siembra la regla de los mordidos. La orden de dispararle va junto con la entrega del arma: más frío. Cinco cartuchos = `gives_clip=5` (ya hecho en E0). |
| T47 | `:58` death_lines: «Isabella: ¿Cabo?» / «No contesta. El pecho ya no se mueve.» / «Leo: Aléjate de él, Isabella. Ahora.» | Isabella: «¿Cabo? ¿Fuentes?»<br>No contesta. El pecho ya no sube.<br>Leo: Aléjate de él. Ahora. | Al morir | Que diga su nombre lo vuelve persona. |
| T48 | `:61` LeoFuentes L2: «Leo: Háblale. Y cuando se calle, aléjate.» | (sin cambios) | Pista vaga | Muy buena. |
| T49 | `:68` Sacks: «Sacos de ripio para la vía.» / «Alguien se escondió detrás: hay un abrigo y una botella vacía.» | Sacos de ripio. Detrás, un abrigo y una botella de pisco vacía.<br>Isabella: «Buena idea. Mala noche.» | Examinar | Detalle chileno + humor seco. |
| T50s | `:72` StoryEstallido: «Un golpe contra la puerta del pasillo. Se abre de un empujón.» / «Leo: ¡Vienen por la puerta, Isabella!» | Un golpe. La puerta del pasillo se abre de un empujón.<br>Leo: ¡Por la puerta, Isabella! ¡Muchos! | Estallido (`play_now`) | **Recomendado como `shout`** (no pausa el susto; ver `PROPUESTA_SUSPENSO.md` §A6). |
| T51 | `:97` LeoKey L2: «Leo: Raúl escribió dónde dejó la llave.» | Leo: La llave está en la mesa de Raúl. Huele a su tabaco. | Pista vaga | Deja de repetir «Raúl escribió» (también en `south_platform.py:107`). |
| T52 | `:97` L3: «Leo: Registra el cajón de la mesa: ahí está la llave del candado. Y el hombre del rincón todavía respira.» | Leo: El cajón de la mesa. Y habla con el del rincón: respira. | AYUDA | 61 caracteres. Mantiene el aviso de Fuentes (escopeta). |

#### Andén sur — `south_platform.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T53 | `:61` «La puerta de la bodega. El pestillo está por dentro.» | (sin cambios) | Puerta | — |
| T54 | `:72` locked GateSouth: «Una reja con cadena nueva y un candado cierra la rampa a la vía. Raúl escribió dónde dejó la llave.» | La reja de la rampa. Cadena nueva, candado nuevo.<br>Raúl la cerró hoy. Para que no subieran. | Reja cerrada | Quién y por qué en vez de «escribió». |
| T55 | `:73` question: «Al fondo del túnel se ve un resplandor rojo, sobre la vía.\n¿Bajar a la vía y seguir hacia el norte? No podré volver a la estación.» | Al fondo del túnel, un resplandor rojo sobre la vía.\n¿Bajar a la vía? No hay vuelta a la estación. | Salida del capítulo | — |
| T56 | `:85` RampBarrierLook: «La pluma del paso quedó levantada.» / «Lo que cierra la rampa es la reja con candado.» / «Abajo, en la vía, hay siluetas quietas. Todas miran hacia la estación.» | La pluma del paso quedó arriba. Lo que cierra es la reja.<br>Abajo, en la vía, siluetas quietas. Todas miran la estación.<br>Isabella: «¿Me están esperando… o esperan el tren?» | Examinar | Humor negro con miedo, sin bromear del todo. |
| T57 | `:86` Cart: «Un carro de equipaje volcado a medias.» / «Las maletas siguen ahí. Nadie volvió por ellas.» | (sin cambios) | Examinar | Ya es bueno. |
| T58 | `:107` LeoExitRamp L2: «Leo: Raúl escribió en su diario dónde dejó la llave.» | Leo: Esa cadena es nueva. La llave también tiene que estar cerca. | Pista vaga | — |
| T59 | `:107` L3: «Leo: La llave del candado está en el cajón de la mesa de la bodega.» | (sin cambios) | AYUDA | — |
| T60 | `:108` LeoTracks L2: «Leo: No va a venir ningún tren.» | Leo: No va a venir ningún tren. Vamos nosotras. | Pista vaga | «Nosotras»: Leo y Isabella como equipo. |
| T61 | `:108` L3: «Leo: Avanza por el andén hasta el túnel del extremo este, donde brilla el resplandor rojo, y toca SEGUIR para bajar a la vía.» | Leo: Ve al túnel del resplandor rojo y toca SEGUIR. | AYUDA | De 128 a 49 caracteres. |

#### Fin del capítulo 1 — `ui/chapter_end/chapter_end.gd:23-25`
(El generador `tools/level_gen/chapter_end.py:14-18` tiene otra versión del texto. Hay que dejar las dos iguales o confirmar cuál se ve.)

| ID | Original | Propuesta | Por qué |
|---|---|---|---|
| T62 | «No va a pasar ningún tren. Isabella y Leo bajan a la vía y caminan hacia el norte, hacia Santiago, hacia Paz.\nDetrás queda la estación de Paine, en silencio.» | Isabella baja a la vía. Leo va adelante, como si conociera el camino.\nArriba, las siluetas del andén se dan vuelta. Ya no miran la estación. | Gancho en vez de resumen: algo las sigue. |

### D2. Capítulo 2

#### Vía norte — `track_north.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T63 | `:8` INTRO (6 líneas) | Detrás, el túnel se vino abajo.<br>Pasada la medianoche. La vía, hacia el norte.<br>Adelante, humo y un resplandor rojo. El tren de las 6:30.<br>Sin señal. Lo último de Paz: «No vengas a la estación.»<br>Isabella: «Aguanta, Paz. Ya vamos.»<br>Leo: Yo voy adelante. Siempre te he llevado yo. | Intro | La línea sembrada de Leo se mueve aquí: al bajar a la oscuridad, cuando más se necesita. La primera línea va tras el retumbo del derrumbe (golpe grave y polvo por la boca del túnel oeste, dic. 2026). |
| T64 | `:87` Tunnel: «El túnel de vuelta a la estación.» / «Detrás quedó Paine. No hay vuelta atrás.» | El túnel por donde vinimos. Se vino abajo apenas salimos.<br>Mejor así. Allá no queda nadie que me espere. | Examinar | La frase gastada «No hay vuelta atrás» se repite en `switch_house.py:53`: se deja solo allá. |
| T65 | `:88` EastTunnel: «La vía principal sigue por ese túnel. Adentro hay fuego: viene del petróleo del estanque del desvío.» / «Mientras arda, por ahí no se puede.» | La vía principal sigue por ese túnel. Adentro, fuego.<br>Petróleo del desvío. Va a arder hasta mañana. | Examinar | — |
| T66 | `:89` Signal: «Una señal en rojo. Nadie la cambió desde la mañana.» | Una señal en rojo. Lleva así todo el día.<br>Isabella: «Pare. Sí, ya entendí.» | Examinar | Isabella le contesta a un semáforo: humor nervioso. |
| T67 | `:104-105` ArturoLook: «Un hombre de terno, boca abajo entre los durmientes. Todavía aprieta un maletín.» / «Es el que gritó en el andén. Corrió hacia el lado equivocado.» | El caballero del andén. Boca abajo entre los durmientes.<br>Todavía aprieta el maletín. Iba a Buin, a buscar a su hija.<br>Leo: No lo mires mucho, Isabella. Ya no está aquí. | Examinar | Pago de E1. Corrige el error del «lado equivocado» (iba al norte, igual que Isabella: eso es lo que asusta). |
| T68 | `:112` LeoFire L2: «Leo: Por ahí se sigue. Pégate a mí.» | Leo: Huele a fierro quemado. Y a ellos. Pégate a mí. | Pista vaga | Recupera la L1, que no se muestra. |
| T69 | `:112` L3: «Leo: Sigue por la puerta de servicio del muro sur hacia TREN DESCARRILADO.» | Leo: La puerta de servicio lleva al tren descarrilado. | AYUDA | Sin «muro sur». |

#### Tren descarrilado — `derailed_train.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T70 | `:57` Cab: «La cabina de la locomotora está aplastada contra el suelo.» / «El asiento del maquinista está vacío. Hay sangre en la palanca de freno.» / «En el costado de la locomotora, pintado en blanco: D-16008.» | La cabina, aplastada contra el suelo. D-16008.<br>El asiento del maquinista, vacío. Sangre en el freno.<br>Alguien tiró ese freno con todas sus fuerzas. | Examinar | Prepara a Jorge como héroe sin nombrarlo. |
| T71 | `:58` Jackknife: «Un vagón de carga se metió a la fuerza en el túnel. Por aquí no se puede pasar.» / «Tendré que cruzar por dentro del coche de pasajeros: su puerta está en el otro extremo, junto al túnel oeste.» | Un vagón de carga quedó clavado en el túnel. No se pasa.<br>Tendré que cruzar por dentro del coche. La puerta está al oeste. | Examinar | 112 → 2 líneas de ≤ 70. |
| T72 | `:78-79` HernanLook: «El hombre del pasillo de servicio. Tiene una mordida en el cuello y una foto en la mano: él y una mujer de abrigo rojo.» / «Leo: La encontró, Isabella.» | El hombre de la oficina de Raúl. Mordido en el cuello.<br>En la mano, la foto: él y una mujer de abrigo rojo.<br>Leo: La encontró, Isabella. | Examinar | Pago de E2. «La encontró» se queda: es perfecta. Si Hernán sigue siendo corredor, decir «del pasillo de servicio». |
| T73 | `:81` PhoneLook: «Un celular con la pantalla trizada. 37 llamadas perdidas: HERNÁN.» | (sin cambios) | Examinar | La mejor pieza de los dos capítulos. Se lee y el terror lo pone el jugador. |
| T74 | `:92` LeoWagon L2: «Leo: La puerta del coche de pasajeros está aquí, en el extremo oeste. Hay que entrar y cruzarlo por dentro.» | Leo: Se cruza por dentro del coche. La puerta está aquí. | Pista vaga | — |

#### Caseta de combustible — `sala_locomotora.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T75 | `:21` FuelValves: «Las válvulas del estanque ya están cerradas.» / «El petróleo que se derramó con el choque va a arder hasta acabarse.» | Las válvulas del estanque, cerradas. Alguien alcanzó a hacerlo.<br>Lo que se derramó va a arder hasta acabarse. | Examinar | Hay una persona detrás (Jorge, parte de las 6:52). |
| T76 | `:31` LeoCatwalk L2: «Leo: Sube la escalera y registra el compartimento: hay balas.» | Leo: Arriba hay un compartimento. Huele a grasa y a pólvora. | Pista vaga | — |

#### Interior del vagón — `wagon_interior.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T77 | `:42` ToolCaseLook: «Un estuche metálico bajo el asiento del conductor. El candado está roto.» / «En la tapa, con plumón: «llave reja paso bajo nivel».» | (sin cambios) | Examinar | Funcional y claro; es la única llave del capítulo. |
| T78 | `:49` Window: «Por la ventana rota se ve la locomotora volcada.» / «Afuera, algo se mueve entre los vagones.» | Por la ventana rota se ve la locomotora volcada.<br>Afuera, algo se mueve entre los vagones. Se agacha cuando miro. | Examinar | Algo que se esconde = algo que piensa. |
| T79 | `:55` StoryEstallido: «Golpes en las ventanas. Están subiendo al coche.» | Golpes en todas las ventanas. Muchas manos.<br>Isabella: «No, no, no…» | Estallido (`play_now`) | **Como `shout`**. El miedo dicho por ella, no por el narrador. |
| T80 | `:62-66` Rojas `lines` | (Un sargento de la milicia, sentado. La mano negra hasta el codo.)<br>Rojas: ¿Viene de Paine? ¿Llegó el cabro Fuentes?<br>Isabella: «Llegó, sargento. Llegó.»<br>Rojas: Bien. Era bueno el cabro.<br>Rojas: Mi Mauser está arriba. Lléveselo.<br>Rojas: Lo alto anda por el patio. No le dispare. Corra. | Moribundo (HABLAR) | «Era bueno el cabro» es el momento humano del capítulo 2. Se quita el calibre (ya está en la ficha del ítem). Se mantiene «Llegó, sargento. Llegó». |
| T81 | `:67` death_lines: «Rojas cierra los ojos. Por un momento parece dormido.» / «Leo: Toma el arma, Isabella. Rápido.» | Rojas cierra los ojos. Parece que duerme. No duerme.<br>Leo: Toma el arma. Rápido. | Al morir | — |
| T82 | `:78` LeoKey L2: «Leo: Ahí está la llave de la reja del paso bajo nivel.» | (sin cambios) | Pista vaga | — |
| T83 | `:79` LeoMauser L2: «Leo: Es un Mauser. Pega fuerte y usa las mismas balas que tu pistola.» | Leo: El sargento dejó su arma arriba. Pega fuerte. | Pista vaga | El calibre queda en la descripción del ítem. |
| T84 | `:80` LeoExit L2: «Leo: Sal por la puerta del extremo este hacia el costado del convoy.» | Leo: Ya la tienes. Salgamos por el otro extremo. | Pista vaga | La L1 era la buena. |

#### Costado del convoy — `convoy_side.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T85 | `:42` «La reja del paso bajo nivel. Tiene un candado de EFE.» | (sin cambios) | Reja | — |
| T86 | `:50-51` runner Muchacha: «¡No vayas a Buin! ¡Allá los juntan a todos en el andén!» / «¡No dejes que te muerdan! ¡No dejes que te—!» / «Leo: Venía de Buin. Corría como si algo la siguiera.» | Si la muchacha pasa a la escena E3, este corredor se vuelve **un ferroviario en overol**:<br>«¡Corra, señorita! ¡Ese no camina, ese corre!»<br>after_lines: «Leo: Detrás de él viene uno rápido. Prepárate.» | Gente que huye + rápido | Enseña al infectado rápido justo antes de que aparezca (el `chaser_flag` sigue igual). Ver G7. |
| T87 | `:66` hint L2: «Leo: Abajo está oscuro. No importa: yo veo en la oscuridad.» | (sin cambios) | Pista vaga | Siembra los ojos de Leo. |
| T88 | `:66` L3: «Leo: Acércate a la reja del paso bajo nivel y usa la llave del maquinista.» | Leo: Usa la llave del maquinista en la reja del paso bajo nivel. | AYUDA | — |

#### Galpón de carga — `galpon_carga.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T89 | `:28` LeoCargo L2: «Leo: Sube por la escalera y registra la estiba: puede haber munición.» | Leo: Lo pesado se guarda alto. Y lo que no quieres que roben. | Pista vaga | Recupera la L1 con un giro. |

#### Pasarela — `pasarela_convoy.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T90 | `:8` INTRO (Skull) | Desde la pasarela se ve todo el patio del desvío.<br>Al fondo, entre los durmientes, alguien parado. Muy alto.<br>Demasiado alto.<br>Parpadeo. Ya no está.<br>Leo: No lo mires, Isabella. Está esperando que lo mires. | Intro | «Demasiado alto» sola es un golpe. «Espera» enlaza con la nota de Jorge («No corre. Espera.»). |
| T91 | `:28` LeoWalkway L2: «Leo: Hay otra manera de volver abajo, si sabes dónde mirar.» | (sin cambios) | Pista vaga | — |
| T92 | `:29` L3: «Leo: Sigue la pasarela hasta el cuarto de drenaje; la puerta del medio te devuelve al patio.» | Leo: La puerta del medio baja al patio. El drenaje está al fondo. | AYUDA | — |

#### Cuarto de drenaje — `cuarto_drenaje.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T93 | `:24-27` Lucho `lines` | (Un guardavías de chaleco naranjo, tendido. Se aprieta una pierna.)<br>Lucho: No baje todavía, niña. Escúcheme.<br>Lucho: Cuarenta años en la vía y me muerde un pasajero. Fíjese.<br>Lucho: Abajo se cortó la luz. Arriba camina algo grande.<br>Lucho: Usted corra derecho y no mire pa' arriba.<br>Lucho: En el bolso hay balas. Lléveselas, yo ya no cazo. | Moribundo (HABLAR) | Humor negro rural: el viejo se ríe de su muerte para no asustar a la niña. Mismo dato (paso, luz, algo grande, balas). |
| T94 | `:28` death_lines: «Don Lucho suelta la pierna. Se queda mirando el techo.» / «Leo: Isabella… se está moviendo de nuevo.» | Don Lucho suelta la pierna. Se queda mirando el techo.<br>Leo: Isabella… se está moviendo. | Al morir | — |
| T95 | `:34` LeoDrain L2: «Leo: La escotilla del fondo baja al paso bajo nivel. Es de una sola vía: no se puede volver por ahí.» | Leo: La escotilla baja al paso. Es de ida, no de vuelta. | Pista vaga | — |

#### Paso bajo nivel — `underpass.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T96 | `:7` INTRO: «Arriba, sobre el techo del paso, algo enorme camina. Con cada paso cae polvo.» / «Leo: Corre, Isabella. No es para pelear.» | Arriba, sobre el techo, algo enorme camina.<br>Cada paso suelta polvo. Va en la misma dirección que yo.<br>Leo: Corre. Esto no es para pelear. | Intro | «Va en la misma dirección»: persecución, no paisaje. Eco del techo del capítulo 1. |
| T97 | `:55` LeoExit L2: «Leo: Al final hay una puerta. Arriba está la casa de cambios.» | Leo: No mires el fondo. Mira mis ojos. Hay una puerta al final. | Pista vaga | Recupera la L1 (los ojos de Leo en la oscuridad = pista sembrada). |
| T98 | `:55` L3: «Leo: Sigue por el túnel hasta la salida; al otro lado está la casa de cambios.» | (sin cambios) | AYUDA | — |

#### Casa de cambios — `switch_house.py`

| ID | Original | Propuesta | Quién · cuándo | Por qué |
|---|---|---|---|---|
| T99 | `:34` Switchframe: «El bastidor de los cambios está trabado en «vía libre al norte». Alguien lo dejó así antes de irse.» | El bastidor de cambios, trabado en «vía libre al norte».<br>Alguien dejó abierto el camino. Para quien viniera. | Examinar | — |
| T100 | `:36` question: «Afuera, la vía sigue hacia el norte, hacia Santiago. Empieza a aclarar.\n¿Seguir caminando con Leo?» | Afuera aclara. La vía sigue al norte.\n¿Seguir caminando con Leo? | Salida del capítulo | El cartel BUIN se reserva para la pantalla final. |
| T101 | `:38` JORGE_LINES | (Tres golpes desde adentro. Lentos. Después, uñas contra la lata.)<br>En la puerta, con tiza: «JORGE MUÑOZ. NO ABRIR.»<br>Leo: Es el maquinista. El que no dejó llegar al tren.<br>Isabella: «Gracias, Jorge.»<br>Leo: Déjalo descansar. | Voice door (ESCUCHAR) | Isabella le habla al monstruo como a una persona: es el corazón del cierre. |
| T102 | `:39` JORGE_REPEAT: «(Silencio. Después, un solo golpe.)» | (Silencio. Después, un solo golpe. Como si contestara.) | Segunda visita | — |
| T103 | `:53` LeoDawn L2: «Leo: Después de esa reja no hay vuelta atrás.» | (sin cambios) | Pista vaga | Aquí sí corresponde la frase. |
| T104 | `:53` L3: «Leo: Guarda en la máquina de escribir antes de salir.» | (sin cambios) | AYUDA | — |

#### Fin del capítulo 2 — `ui/chapter_end/chapter_end.gd:26-28` (cartel «BUIN», `:12`)

| ID | Original | Propuesta | Por qué |
|---|---|---|---|
| T105 | «Amanece sobre el río. Al otro lado, la estación de Buin está en silencio.\nLa radio de Jorge se enciende sola. Entre la estática, una voz que no es la de Paz:\n«No bajen en Buin.»» | **A (canon seguro):** Amanece. Al otro lado del río, el letrero dice BUIN. Nada se mueve.\nLa radio de Jorge se enciende sola. Una voz de hombre, muy cerca:\n«No bajen en Buin.»<br>**B (+1 línea, [PROPUESTA DE CANON]):** … «No bajen en Buin.»\n(Estática.) «…Ya los vimos.» | Tercera advertencia sobre Buin (Hernán, la muchacha, la radio). B convierte la advertencia en amenaza: alguien observa. Ver G6. `Next` sigue diciendo «CONTINUARÁ…». |

### D3. Documentos (`data/documents/*.tres`, campo `pages`)
Regla: ≤ 4 frases por página. Hechos, horas y pistas iguales (0712, cajón, casillero H. SOTO, 212, asiento 15, «No corre. Espera.»).

**Nota arrugada** (`platform_note.tres:9`)
> p1: Viernes, 7:50. El de las 6:30 nunca llegó a Alameda; mi hermano lo espera allá y nadie le contesta. Dicen que hubo un accidente antes de Linderos. El jefe dice que esperemos adentro.
> p2: Hay un hombre tirado en el andén. Dicen que está curado. No se mueve, pero cuando pasé me siguió con los ojos. No se le acerquen.

*Por qué:* «curado» (borracho) es chileno y deja la duda.

**Aviso de la estación** (`station_notice.tres:9`)
> p1: AVISO A LOS PASAJEROS. Por emergencia sanitaria se suspenden los servicios a Santiago. Se ruega no abandonar la estación. Esta noche pasará un tren de evacuación. — Jefatura de Estación Paine
> p2: (A mano, abajo:) Son las once. No viene ningún tren: cerraron la línea en Buin, lo dijo la radio. La pistola del guardia quedó en la boletería, y la llave de la reja de la rampa, en la bodega, al fondo del pasillo de servicio. Cuídense. — Rosa

*Por qué:* el aviso oficial frío contra la letra de Rosa: ese contraste es el humor negro.

**Libro de la boletería** (`ticket_log.tres:9`)
> p1: 6:55 — Se cortó la luz dos minutos. Volvió sola. 7:05 — Llamaron de Buin: el 6:30 no ha pasado. 7:12 — Volvieron pasajeros del 6:30 por la vía; uno mordió a otro en el andén. Don Héctor le disparó seis veces y seguía caminando.
> p2: 7:20 — Don Héctor tiene el brazo herido. Lo llevamos a la bodega; dice que tiene frío, le hice un té. 7:40 — Ya no contesta por la puerta. Dejé su pistola, su arma larga y las balas aquí, en el escritorio: yo no sé disparar. — Rosa, boletería

*Por qué:* «le hice un té» es Rosa en tres palabras. Cada página cuenta 4 frases.

**Papelito de Rosa** (`station_safe_note.tres:9`)
> Raúl: la pistola y el arma larga de don Héctor quedaron en el escritorio. Las balas que sobraron, en su casillero del pasillo, el H. SOTO. El candado tiene la hora que usted dijo, la de los pasajeros del 6:30: está en el libro, y el reloj de la sala se paró ahí mismo. No se le olvide, que lo conozco. — Rosa

**Diario del jefe de estación** (`stationmaster_diary.tres:9`): corrige N7 (Raúl vivo).
> p1: (sin cambios)
> p2: En la noche llegó un miliciano por la vía, mordido en el cuello. Se sentó en la bodega abrazado a su escopeta y no dejó que lo tocáramos. Le puse candado a la reja de la rampa, para que no suban más desde la vía. La llave queda en el cajón de esta mesa.
> p3: Don Héctor se mueve debajo de la frazada. Le hablo y no contesta; se le oyen los dientes. El miliciano tiene una escopeta: pídasela mientras pueda hablar. Se está levantando. Me voy a la of
> (La letra se tuerce y se corta. Una raya de lápiz cruza la hoja.)

*Por qué:* «Me voy a la of…» explica que huyó a su oficina, donde está tras la puerta.

**Libreta del cabo Fuentes** (`carabinero_notebook.tres:9`)
> p1: Viernes, 6:50. Llamado del tren 6:30: incidente en el coche 3. Salimos de Buin a pie por la vía, mi sargento Rojas y yo. 8:20. Tren volcado en el desvío, antes de Linderos. Nos quedamos con los heridos todo el día y no llegó nadie.
> p2: 22:30. Mi sargento me manda a Paine a pedir ayuda. Algo me sigue por la vía: alto, mucho más alto que un hombre. No corre. Cada vez que me doy vuelta está un poco más cerca.
> p3: En la vía vi un gato durmiendo al lado de uno de ellos, y el otro no lo tocaba. Me mordieron subiendo al andén. Llegué a la bodega: hay un guardia tapado con una frazada. Me quedan cinco cartuchos. — Cabo Fuentes, Milicia de Buin

*Por qué:* el presente («me sigue», «está más cerca») da más miedo que el pasado. El gato es una siembra autorizada por el GDD («alguien que vio un gato durmiendo junto a un infectado»). La p3 tiene 5 frases: si hay que cumplir el límite al pie, sacar «Llegué a la bodega…».

**Boleto con un mensaje** (`passenger_ticket.tres:9`): **sin cambios.** «Ahora ya nadie se ríe» es la mejor nota del juego.

**Planilla del conductor** (`conductor_log.tres:9`)
> p1: (sin cambios)
> p2: 6:45 — Guardo la llave del maquinista en el estuche, bajo mi asiento. Abre las rejas de EFE de la vía. 6:46 — Golpean la puerta del coche 3. Ya no golpean con las manos. 6:47 — Jorge me dice por radio que va a meter el tren al desvío. Que nos afirmemos. 6:48 — (La letra se corta aquí.)

**Nota del maquinista** (`engineer_note.tres:9`)
> p1: Si alguien llega a la casa de cambios: no vuelvan al tren. Lo metí al desvío a propósito; con el coche 3 así, en Alameda no lo paraba nadie. Por la vía al norte se llega a Santiago: caminen de día. Y hay algo en la vía, más alto que un hombre y con la cara pelada como calavera. No corre. Espera.
> p2: Eran 212 y yo elegí por todos. Me mordieron en la mano y ya tengo el frío que decía Héctor. Me encierro en el cuarto de relés. Si golpeo, no abran. — Jorge Muñoz, maquinista del D-16008

*Por qué:* «Eran 212 y yo elegí por todos» es la culpa de Jorge. Se cambia «Me quedo aquí adentro» por el lugar exacto: calza con la puerta «CUARTO DE RELÉS».

**Nota en la pasarela** (`walkway_note.tres:9`): resuelve N6 (sin autor).
> Desde aquí arriba se ve el patio entero. Jorge pasó corriendo y me gritó que dejara la vía norte libre, y así la dejé. Hace un rato algo muy alto se quedó parado en el patio, mirando para acá. Me voy a esconder al drenaje. — L.

*Por qué:* la firma «L.» y «me voy al drenaje» anuncian a don Lucho en la sala siguiente: el jugador lo encuentra y conecta. **[PROPUESTA DE CANON menor: el autor es Lucho.]**

**Parte del maquinista** (`loco_driver_report.tres:9`)
> Parte, 6:52: la cañería del estanque se cortó con el choque y el petróleo prendió la locomotora. Cerré las válvulas antes de bajar. Llamé por radio tres veces. Nadie respondió. — J. M.

**Manifiesto de carga** (`cargo_manifest.tres:9`)
> p1: (sin cambios)
> p2: Revisión pendiente: la carga va en la estiba alta del galpón, junto a la pasarela. Retirar antes del próximo servicio. (A lápiz:) Pendiente desde marzo.

*Por qué:* humor negro burocrático, una línea.

### D4. Ítems (`data/items/*.tres`, campo `description`; `display_name` solo donde se indica)

| ID | Archivo:línea | Original | Propuesta |
|---|---|---|---|
| T106 | `pistol.tres:11` | Pistola semiautomática de 9 mm. Cargador de 10 balas. | La pistola de don Héctor. 9 mm, cargador de 10. Rosa la dejó cargada. |
| T107 | `shotgun.tres:11` | Escopeta de caza de dos cañones… | La escopeta del cabo Fuentes. Dos cañones. De cerca no perdona; de lejos, poco. |
| T108 | `gate_key.tres:10-11` | «Llave del portón» / «…«PORTÓN ANDÉN SUR».» | `display_name` «Llave de la reja» / Llave de candado. Etiqueta a mano: «REJA RAMPA – ANDÉN SUR». *(Corrige la confusión con el portón trancado. El id no cambia. Revisar que ninguna prueba busque el nombre visible: `grep` no encontró ninguna.)* |
| T109 | `mauser.tres:11` | Pistola Mauser de culata de madera, calibre 9 mm. Más lenta que la pistola, pero pega el doble. | El Mauser del sargento Rojas. Usa 9 mm. Lento, pero pega el doble. |
| T110 | `radio_jorge.tres:10` | La radio portátil de Jorge. Todavía tiene batería. Solo se oye estática. | La radio de Jorge. Tiene batería. Estática y, a ratos, algo que parece una voz. |
| T111 | `ammo_9mm.tres:10` | Balas para la pistola. Cada una cuenta. | (sin cambios) |
| T112 | `engineer_key.tres:11` | (sin cambios) | — |

---

## E. Las 3 escenas de encuentro con supervivientes vivos

Formato común (de `PLAN_ENCUENTROS_CINEMATICOS.md` §1–3): sala sin infectados, franjas negras, controles bloqueados, el
personaje habla unos 6–7 s con gestos pequeños, sale por una puerta **fuera de cámara** y solo se oye abrir y cerrar.
Las duraciones suponen unos 14 caracteres por segundo de lectura más 0,3 s de aire. Si `say_cinematic` avanza solo,
usar estas duraciones. Si avanza con toque, sirven como guía de actuación. Los nombres (`Arturo:`, `Hernán:`,
`Muchacha:`) requieren G8 para salir con color; si no, salen como prefijo.

### E1. Arturo — andén norte (`platform`), capítulo 1
**Cuándo:** primera vez que Isabella se mueve cerca del inicio (zona `zone:arturo_platform` que ya existe), antes de la
pistola: la sala no tiene infectados. Reemplaza al corredor (T03). Sale de la sala de espera y se va por la puerta de servicio
del muro oeste (`door_anden_pasillo`), la que ya usa S7.

| # | Línea | s | Gesto |
|---|---|---|---|
| 1 | Arturo: ¿Hija? | 0,8 | Da un paso rápido, levanta la mano abierta. |
| 2 | Arturo: No… Perdone. Con esta luz, se parecen. | 1,6 | Baja la mano despacio y niega con la cabeza. |
| 3 | Arturo: Estudia en Buin. Ningún tren la trajo de vuelta. | 1,8 | Mano a la altura del hombro: «así de alta». |
| 4 | Arturo: Voy a pie. Usted también busca a alguien, ¿no? | 1,8 | Levanta el maletín hacia el norte y luego la mira. |
| 5 | Isabella: «…A mi hermana.» | 0,9 | Isabella baja la vista. Arturo asiente una vez y se arregla la corbata. |
| | **Total** | **6,9** | |

**Salida:** se arregla la corbata, se da vuelta y camina (no corre) hacia la puerta de servicio. Se oye la puerta abrirse y
cerrarse. Silencio. *(Opcional, `shout` a los 3 s: «Leo: Camina como los que no vuelven.»)*
**Subtexto:** un padre que sale de noche por la vía con su maletín, como si fuera a la oficina. Es el espejo de Isabella: los
dos caminan de noche buscando a alguien. La corbata es la negación.
**Qué deja:** la primera voz humana, la idea de que caminar por la vía es posible (y mortal), y la pregunta que el capítulo 2
contesta: su cadáver en `track_north` (T67) y su hija en E3.

### E2. Hernán — oficina del jefe (`oficina_jefe`), capítulo 1
**Cuándo:** al entrar por primera vez a la oficina con `found:pistol` (Isabella va armada: por eso «¡No dispare!»). La sala no
tiene infectados. Raúl respira tras la puerta del BAÑO PERSONAL, y Hernán no lo sabe. Sale por la puerta de la oficina que no
usó Isabella. Reemplaza al corredor del pasillo (T32).

| # | Línea | s | Gesto |
|---|---|---|---|
| 1 | Hernán: ¡No dispare! Estoy vivo. | 1,1 | Manos arriba; en la derecha, una foto. |
| 2 | Hernán: Busco a mi señora. Abrigo rojo. Venía en el 6:30. | 1,9 | Gira la foto hacia Isabella y la sostiene firme. |
| 3 | Hernán: En Buin juntan a la gente en el andén. Ella no estaba. | 2,0 | Niega con la cabeza; la mano libre se cierra en un puño. |
| 4 | Hernán: Así que está en la vía. | 1,0 | Se guarda la foto en el bolsillo del pecho y le da una palmada. |
| 5 | Hernán: Viva. | 0,6 | Ya se está dando vuelta. |
| 6 | Hernán: Le anoté mi número ahí, en la mesa. Si la ve, me llama. | 1,9 | Yéndose, de espaldas. Por esto Isabella lo puede llamar en «Contesta». |
| | **Total** | **6,6** | |

**Salida:** sale al trote y la puerta se cierra fuerte. Al otro lado de la puerta del baño, Raúl tose (una vez, sin texto). Con eso
el jugador se acuerda de que hay alguien ahí.
**Subtexto:** «Viva» no es información: es un rezo. Hernán ya sabe y no se deja saber.
**Qué deja:** conecta con Buin (allá «juntan a la gente en el andén», primera de tres advertencias sobre Buin) y prepara el
golpe de `derailed_train`: la foto, el abrigo rojo, «La encontró» (T72) y las 37 llamadas (T73).

### E3. La muchacha — casa de cambios (`switch_house`), capítulo 2  ★ la que más me gusta
**Cuándo:** al entrar a la casa de cambios desde el paso bajo nivel (sala segura, sin infectados), antes de la puerta de Jorge.
Ella viene del norte (de Buin) y se va **por donde llegó Isabella**, hacia el paso bajo nivel, donde «arriba camina algo grande».
**[PROPUESTA DE CANON]: la muchacha es la hija de Arturo** (ver G1). Si se veta, usar la variante.

| # | Línea | s | Gesto |
|---|---|---|---|
| 1 | Muchacha: ¡Ay! ¿Estái mordida? ¿Estái viva? | 1,3 | Retrocede un paso, con las manos al frente. |
| 2 | Muchacha: Vengo de Buin. No bajes allá. Los cuentan. | 1,7 | Con el índice cuenta en el aire: uno, dos, tres. |
| 3 | Muchacha: ¿Viste a un caballero de terno gris? Con maletín. | 1,9 | Las manos dibujan el maletín. |
| 4 | Isabella: «…» | 0,8 | Isabella no contesta. Mira a Leo. Leo baja la cabeza. |
| 5 | Muchacha: Es mi papá. Me debe estar esperando en Paine. | 1,6 | Sonríe nerviosa y se acomoda la mochila. |
| | **Total** | **7,3** | |

**Salida:** se va por la puerta del paso bajo nivel. La puerta se abre y se cierra. Silencio largo. *(Opcional, `shout` a los
3 s: «Leo: No le dijiste.» / «Isabella: No.»)*
**Subtexto:** el jugador vio a Arturo muerto en la vía. Isabella decide no decírselo, y la muchacha camina de vuelta hacia la
oscuridad y hacia lo que camina sobre el techo. El silencio de Isabella es la decisión moral del capítulo y no se explica.
**Qué deja:** la segunda advertencia («No bajes allá. Los cuentan»), que prepara la radio del final y el cartel BUIN. Y una culpa
que el jugador se lleva al capítulo 3.
**Variante sin canon nuevo:** línea 3 → «Muchacha: ¿Hay alguien vivo allá atrás? ¿Alguien?» · línea 5 → «Muchacha: Voy a
Paine. Mi papá trabaja en la estación.» (Funciona sola, pero se pierde el pago de Arturo.)
**Continuidad:** `PLAN_MOVIMIENTO_GRAFICA.md` §3b la dejaba para la lista del tren sanitario del capítulo 3 («Muchacha sin
identificar, uniforme del Liceo de Buin»). Si va hacia Paine, sale de esa lista. Ver G1.

---

## F. Textos opcionales de ambiente (nuevos, priorizados)

Todos son `k.examine(...)` en `Interactables` (sin re-render) o `shout` con `SoundCue` (K2 de `PROPUESTA_SUSPENSO.md`).
Los que nombran un objeto visible llevan **«(verificar con captura)»**: si el objeto no está en el fondo, se agrega en vivo o se descarta.

| # | Sala | Tipo | Texto | Efecto |
|---|---|---|---|---|
| F1 | `ticket_office` | Examinar fono (idea 7 de PROPUESTA_SUSPENSO) | (Levanto el fono. Solo una respiración, cansada.)<br>(Cuelgan.)<br>Leo: Llaman desde adentro de la estación. | Lleva hacia Raúl, sin flecha. |
| F2 | `wagon_interior` | Examinar asiento | Asiento 15. En el suelo, una venda tiesa de sangre seca. | Siembra el misterio del asiento 15 (canon). |
| F3 | `oficina_jefe` | Examinar calendario (verificar con captura) | Un calendario de EFE. El viernes, en rojo: «ÚLTIMO TURNO».<br>Isabella: «Justo hoy, Raúl.» | **[PROPUESTA DE CANON]:** Raúl se jubilaba ese día. Humor negro triste. |
| F4 | `cabina_senales` | Examinar libro de turnos | Libro de turnos. Lo último, 6:32: «Pasó el 6:30. Sin novedad.» | Ironía helada, cero gore. |
| F5 | `banos` | Examinar cubículo | Un cubículo cerrado por dentro. Abajo se ven dos zapatos.<br>No se mueven.<br>Leo: Ese no. Sigue. | Susto sin combate. |
| F6 | `south_platform` | `shout` de megafonía, en bucle cada 40 s | (Altavoz, con estática:) «…tren de evacuación… andén sur…» | La grabación sigue prometiendo. |
| F7 | `oficina_jefe` | `shout` de radio (idea 13, requiere `talked:raul`) | (Radio:) «…Buin… no… bajen…» | Anuncia el final del capítulo 2. |
| F8 | `track_north` | Examinar zapato | Un zapato de mujer en el riel. Más allá, el otro. | Imagen, no explicación. |
| F9 | `underpass` | Examinar grafiti | En el muro, en spray: «NO TE DETENGAS».<br>La última letra se arrastra hasta el suelo. | Miedo en la letra. |
| F10 | `switch_house` | Examinar cama de campaña | Una cama de campaña. En la almohada, la forma de una cabeza.<br>Todavía tibia. | Jorge estuvo aquí hace poco. |
| F11 | `cuarto_drenaje` | Examinar bolso de Lucho (junto al contenedor) | Una radio a pilas, una marraqueta dura y un rosario.<br>Isabella: «Perdón, don Lucho.» | Humanidad antes de la pelea. |
| F12 | `waiting_room` | Examinar el horario (cartel de `:68`) | «Lunes a domingo · 6:00 a 22:00».<br>Isabella: «Llegué tarde hasta al fin del mundo.» | Humor negro de Isabella. |
| F13 | `service_corridor` | Examinar reloj control | El reloj control. Última tarjeta: «SOTO H. — 06:58».<br>Don Héctor llegó temprano a su último día. | Héctor deja de ser solo un monstruo. |
| F14 | `sala_maquinas` | Examinar overol colgado | Un overol colgado. En el bolsillo, dulces de menta.<br>Me como uno. Nadie lo va a reclamar. | Humor negro y hambre: Isabella es una persona. |
| F15 | `convoy_side` | Examinar ventana del vagón | En el polvo del vidrio, con el dedo: «MAMÁ ESTOY BIEN».<br>Escrito por dentro. | Miedo puro. |
| F16 | `galpon_carga` | Examinar estiba | «CARGA DE SERVICIO — NO ABRIR».<br>Isabella: «Lo siento, EFE.» | Humor, antes de la munición. |
| F17 | `pasarela_convoy` | Examinar binoculares | Unos binoculares en la baranda.<br>No los voy a usar. No quiero ver qué está mirando. | Skull sin mostrarlo. |
| F18 | `derailed_train` | Examinar maleta (después de abrirla) | Ropa de niño, doblada. Un chaleco con un gato bordado. | Ternura y siembra (gatos). |
| F19 | `platform` | Examinar banca (cerca de la nota) | Alguien durmió en esta banca. Dejó la chaqueta.<br>La chaqueta tiene sangre por dentro. | Prepara la nota del «curado». |
| F20 | `track_north` | Examinar muro del túnel | Pintado hace años: «PAINE TE AMO».<br>Abajo, fresco: «CORRAN». | Humor y miedo en la misma pared. |
| F21 | `sala_locomotora` | Examinar termo | El termo de Jorge. Café con azúcar, frío.<br>Isabella: «Gracias igual.» (Tomo un sorbo.) | Respiro en la sala segura. |
| F22 | `south_platform` | Examinar banca | Un ramo de flores envuelto en diario, en la banca.<br>Alguien venía a esperar a alguien. | Pena, en la sala segura. |
| F23 | `storeroom` | Examinar frazada (si se hace N1, idea 3) | Un bulto bajo una frazada. Sube. Baja. Sube.<br>Leo: No le levantes la frazada. | Héctor antes del susto. |
| F24 | `wagon_interior` | `shout` al entrar (una vez) | (Golpes en un vidrio, al fondo. Uno. Otro. Pausa.) | Anuncia el estallido (idea 10). |

Prioridad de implementación: F1, F2, F7, F4, F5, F13, F23, F3 (si se aprueba), F15, F9 y después el resto.

---

## G. Decisiones para Chris (8)

1. **¿La muchacha es la hija de Arturo?** [PROPUESTA DE CANON] Une los dos capítulos y le da a E3 su golpe. Ella vuelve a
   Paine y sale de la lista del tren sanitario del capítulo 3. **Recomiendo: sí.**
2. **Garabatos:** ¿ninguno, suaves («mierda», una vez por capítulo) o fuertes? Afecta la clasificación de Play (IARC) y la ficha
   de la tienda. **Recomiendo: ninguno.** Este guion no usa ninguno: el miedo y el humor funcionan sin ellos.
3. **Humor negro:** ¿leve (una línea por sala, solo Isabella, Raúl, Lucho y los papeles oficiales) o ninguno? **Recomiendo:
   leve.** Las líneas de humor están marcadas y se pueden sacar una por una (T10, T13, T44, T49, T66, T93, F12, F14, F16).
4. **Isabella habla más:** de 6 a unas 25 líneas en dos capítulos, siempre cortas, irónicas o calladas («…»). **Recomiendo: sí.**
5. **Paz escribe con estilo de chat:** el último mensaje en minúsculas y sin puntos («te quiero hermanita»). **Recomiendo: sí, solo
   ese.** Los demás van con puntuación normal, para que se lean rápido.
6. **Final del capítulo 2:** versión A (canon tal cual) o B (+ «…Ya los vimos.»: alguien las observa) [PROPUESTA DE CANON].
   **Recomiendo: B.** Es el mejor gancho para el capítulo 3 y no explica nada.
7. **Corredor del convoy:** si la muchacha pasa a E3, ¿el corredor del convoy pasa a ser un ferroviario anónimo (T86), o se quita
   y queda solo el rápido? **Recomiendo: el ferroviario.** Enseña al rápido justo antes de que aparezca.
8. **Nombres con color en la caja:** sumar `Isabella`, `Raúl`, `Fuentes`, `Rojas`, `Lucho`, `Arturo`, `Hernán` y `Muchacha` a
   `SPEAKERS` (`ui/dialogue/dialogue.gd:97-101`, unas 8 líneas). Si no, las voces se ven todas iguales. Isabella iría
   con un color claro y sus comillas «» quedarían solo para lo que piensa. **Recomiendo: sí** (es código, no texto: lo hace S1/S5).
   *(Canon menor incluido sin pregunta aparte: F3, Raúl se jubilaba, y la nota de la pasarela firmada «L.», de Lucho. Los dos
   se pueden sacar sin afectar nada.)*

---

## Notas para quien implemente
- Después de pegar, buscar con `grep -rn` cada texto original (columna 2) en `tools/level_gen/`, regenerar la sala con su `.py`
  (nunca editar el `.tscn`) y correr `GODOT=… ./tools/run_tests.sh`. Las pruebas no comparan estos textos: solo se encontró
  `tests/systems_test.gd:1440`, que nombra el cajón de Raúl en un mensaje de prueba.
- Las escenas E1–E3 dependen del sistema de encuentros de `PLAN_ENCUENTROS_CINEMATICOS.md` §2, que todavía no existe en este checkout
  (Arturo, Hernán y la muchacha hoy son `k.runner`). Mientras no exista, valen los corredores de respaldo T03, T32 y T86.
- T50s y T79 (estallidos) piden `StoryBeat.shout_only` (pieza menor de `PROPUESTA_SUSPENSO.md` §B). Con `say`, el texto sirve igual.
- No se encontró en el repo un texto de «telaraña» ni la escena del túnel de `PLAN_ENCUENTROS` §4. Si se hace, la línea de Leo es:
  «Leo: Eso no lo tejió una araña normal. Sigamos.»

---

## DECISIONES DE CHRIS (diciembre) — mandan sobre todo lo anterior
1. **La muchacha es la hija de Arturo: SÍ.** (Sale de la lista del tren sanitario del cap. 3.)
2. **Groserías: SÍ, moderadas.** Español de Chile natural («weón», «mierda», «chucha», «puta», «conchetumadre» solo en un pico de terror). **Nunca** insultos a grupos (raza, género, orientación, discapacidad), sexuales ni en Leo. Con el juego clasificado para mayores (violencia/terror) no choca con las reglas de Google Play, pero se declara en el cuestionario de clasificación.
3. **Humor negro: NO.** Quitar todas las líneas marcadas como humor negro; el tono es tenso, triste y cansado. Un chiste nervioso corto de Isabella como mucho, sin burlarse de muertos.
4. **Isabella habla más (≈25 líneas): SÍ.**
5. **Paz con estilo chat: SÍ, solo en su último mensaje.**
6. **Final del cap. 2: SÍ, se suma «…Ya los vimos.» a la radio** (canon nuevo aprobado).
7. **Corredor del costado del convoy → ferroviario anónimo que avisa del rápido: SÍ.**
8. **Nombre y color en la caja de diálogo: SÍ, lo elige el equipo:** colores apagados que no desentonen con la gráfica oscura (Isabella cálido arena, Leo el actual, Paz y Rosa los actuales, Raúl ocre, Fuentes y Rojas verde militar apagado, Jorge celeste frío, Lucho gris cálido, Arturo/Hernán/muchacha crema). Mismo tamaño y tipografía; solo cambia el color del nombre.

---

## Aplicado (agente Sonnet) — 14-12-2026

Se aplicaron los textos de la sección D, F y la caja de diálogo (decisión 8), respetando las **DECISIONES DE CHRIS**. Solo texto: ninguna llave, puzle, bandera, ruta, modelo, cámara ni geometría cambió (las salas se regeneraron con sus `.py`; el único `.tscn` fuera de las salas con cambio es `chapter_end.tscn`, regenerado).

**Reemplazos aplicados (cuenta):**
- **88 de las 112 filas T** (T01–T10, T13, T14, T16–T19, T22–T30, T32–T34, T37–T39, T41–T47, T49–T52, T54–T56, T58, T60–T72, T74–T76, T78–T81, T83, T84, T86, T88–T90, T92–T97, T99–T102, T105–T110). T14 y T37 se pegaron en todas sus copias (4 y 2 archivos). T105 va con la **versión B** («…Ya los vimos.»).
- **11 de 12 documentos** (el boleto del asiento 15 queda sin cambios, como pedía el doc): aviso, libro de la boletería, papelito de Rosa, diario (Raúl vivo: «me voy a la of»), libreta de Fuentes, planilla, nota del maquinista, nota de la pasarela (firmada «L.»), parte del maquinista, manifiesto de carga, nota arrugada. **6 ítems** (pistola, escopeta, llave —ahora «Llave de la reja»—, Mauser, radio; la bala 9 mm sin cambios).
- **Fin del cap. 1** igual en `chapter_end.py` y `chapter_end.gd` (lo comprueba la prueba nueva); **fin del cap. 2** con la radio de dos tiempos.
- **Textos de ambiente F: 4 de 24** (F2 asiento 15, F4 libro de turnos, F5 cubículo, F10 cama de campaña): son los que tienen objeto real en la sala.
- **Caja de diálogo:** `Dialogue.SPEAKERS` con 12 hablantes (+`speaker_of`); solo cambia el color del nombre (Leo, Paz y Rosa siguen tiñendo también el texto). Los gritos (`shout`) usan el mismo color.
- **Isabella:** 6 → 24 líneas con prefijo (16 del doc + 7 nuevas mías, abajo).
- Para respetar el límite de 70 caracteres (con prefijo «Leo: »), se acortaron 5 textos que el doc dejaba «sin cambios» o con otra versión: pistas de `service_corridor` (T36), `underpass` (T98 y L1), `track_north` (L1) y el estuche (T77).

**No aplicado, y por qué:**
- **T40** (Raúl «ya no es Raúl» al volver): requiere `turned_lines` en `voice_door`, que no existe.
- **E1, E2, E3** (escenas de encuentro): no existe el sistema. Se usaron los respaldos: Arturo («¡Váyase de aquí, señorita!…»), Hernán («¡Es mi señora!») y el corredor del convoy como **ferroviario anónimo** (nodo renombrado `Ferroviario`; banderas, ruta y modelo intactos). *Consecuencia:* hasta que exista E3 la muchacha no aparece en el cap. 2, así que la 2.ª advertencia sobre Buin («Los cuentan») no se oye; queda la radio. Además el modelo del corredor sigue siendo la muchacha de uniforme: por eso la línea de Leo dice «Detrás viene uno rápido» (sin «él»).
- **T67** se aplicó en variante: sin «iba a buscar a su hija» (sin E1 Isabella no lo sabe). Dice «Se fue caminando, como a la oficina».
- **T50s y T79 como `shout`**: no existe `StoryBeat.shout_only`; suenan con `say` (texto aplicado).
- **Humor negro (decisión 3):** T44 sin la línea de Isabella; T10, T13, T49 y T93 suavizados (T93: «Cuarenta años en la vía. Y me tocó a mí, oiga.»); F12, F14, F16 y F3 omitidos; «Pendiente desde marzo» del manifiesto omitido. Se dejó un solo chiste nervioso de Isabella (T66, al semáforo, sin burlarse de nadie).
- **F1, F3, F6, F7, F8, F9, F11, F13, F15, F17–F24 (excepto F2, F4, F5, F10):** no hay el objeto en la sala (fono, calendario, reloj control, zapato, binoculares, termo, ramo, frazada…), o piden un sistema nuevo (megáfono en bucle, radio con `SoundCue`). F9 y F20 nombran un grafiti que no se puede verificar con la imagen del decal.
- `ui/options/solucion_texto.gd`: se actualizó a mano el nombre «Llave de la reja» (ese archivo se genera con `tools/make_solucion.py`).

**Textos por aprobar (míos, no vienen del doc):**
- Isabella, 7 nuevas: «Gracias, don Raúl.» · «¡Chucha! ¡Atrás!» (bodega) · «Se lo digo, cabo.» · «Descanse, sargento.» · «Perdón, don Lucho.» · «No miro. No miro.» (pasarela) · «Ya, Leo. Ya.» (paso bajo nivel).
- Groserías: «mierda» (estallido del coche) y «chucha» (estallido de la bodega).
- Reescritos por la decisión 3: T10 «SOLO PERSONAL. Voy a entrar igual.» · T13 «Ya sé, Leo. Ya sé.» · T49 «Alguien se escondió aquí. No le sirvió.».
- Libreta de Fuentes, p3: «…gato durmiendo al lado de uno de ellos, y no lo tocaba.» (el doc decía «el otro no lo tocaba», ambiguo).
- Nota del maquinista p1 recortada a 4 frases; diario p3 funde «Se está levantando; me voy a la of».

---

## Notas y documentos (agente Sonnet) — 15-12-2026

Pedido de Chris: «las notas tienen el mismo diseño; no recoges libros, agendas, cuadernillos; todos tienen hora y fecha; ninguna parece escrito real». Solo cambia el **estilo** del texto y la **presentación**; ninguna llave, clave, orden de objetos, bandera, puzle ni posición cambió.

**Estilos de papel creados (13, `ui/reader/document_styles.gd`):** hoja lisa (el de siempre), libreta de espiral (renglones y margen), agenda (cuero, cinta, día y columna de margen), cuaderno cuadriculado (hoja arrancada), libro o manual (imprenta, encabezado y número de página), carta con membrete, formulario a máquina, formulario escrito a mano, papel arrugado (pliegues y manchas), boleto de tren (frente con talón y reverso a lápiz), nota adhesiva, mensaje de celular (burbujas) y libro de registro (tabla con columnas HORA | ANOTACIÓN). Cada uno con su fondo dibujado por código (sin texturas), color de papel, borde, sombra y ángulo leve (hasta ±2,2°).

**Fuentes (`assets/fonts/`, licencias en `assets/fonts/licencias/` y en `CREDITS.md`):** manuscritas **Caveat** (letra apurada), **Patrick Hand** (molde: Rosa, Fuentes, conductor), **Reenie Beanie** (temblorosa: Jorge mordido), **Dancing Script** (cursiva cuidada: Raúl) y **Shadows Into Light** (plumón de la nota adhesiva); de imprenta **Libre Baskerville**; de máquina **Courier Prime** (boleto) y **Special Elite** (formularios). Todas SIL OFL 1.1 salvo Special Elite (Apache 2.0, uso libre incluso comercial; avisar si Chris prefiere solo OFL: se cambia por Courier Prime). Todas cubren acentos, ñ, ¿ ¡ « ». Se precargan una vez (`preload`); abrir un documento no carga disco ni crea recursos.

**Documentos reescritos (cambio de texto): 12 de los capítulos 1 y 2**, sin fecha/hora de encabezado (la hora queda dentro de la frase cuando es un hecho: «a las 22:30», «6:52») y con tachones `[s]`, letra que se achica, garabato entre corchetes y firma: nota arrugada, aviso (impreso + a mano de Rosa), libro de la boletería (7:12 intacto: clave 0712), papelito de Rosa (nota adhesiva), diario del jefe (agenda), libreta del cabo Fuentes (espiral), boleto del asiento 15 (texto palabra por palabra, repartido en frente y reverso), planilla del conductor, nota del maquinista (hoja de cuaderno, letra temblorosa), nota de la pasarela, parte del maquinista y manifiesto de carga. **2 documentos nuevos** en la cabina de señales (sin pistas de puzle): el libro de turnos (antes era un «examinar» con la misma frase «6:32: Pasó el 6:30. Sin novedad») y un manual de enclavamientos. **Los otros 32 documentos (caps. 3 a 5) solo cambiaron de papel**, su texto es idéntico.

**Objetos de sala (cambia el modelo y el texto del botón, no la posición):** libro de la boletería = libro de registro (LEER LIBRO), papelito de Rosa = nota adhesiva (LEER NOTA), diario = agenda (LEER AGENDA), libreta de Fuentes = libreta (LEER LIBRETA), boleto = boleto (LEER BOLETO), planilla, parte y manifiesto = formulario en tablilla (LEER PARTE), nota arrugada y nota de la pasarela = papel arrugado (LEER PAPEL), aviso de la sala de espera (LEER AVISO), libro de turnos y manual de la cabina sobre la consola. Piezas 3D en `levels/kit/items/doc_*.tscn` (`tools/level_gen/doc_props.py`).

**Qué NO cambió:** llaves, claves (0712, casillero H. SOTO, cajón, estuche, cuarto de relés), orden de los objetos, banderas, ids, rutas, geometría, fondos, cámaras. La prueba `tests/documents_test.gd` comprueba que cada pista siga escrita igual (contra el texto de origin/desarrollo).

**Textos por aprobar (míos):** «[s]El tren va atrasado[/s]» tachado en el aviso de Rosa · «Cumplí.» al pie de la libreta de Fuentes (su biblia: quiere que sepan que cumplió) · «No se le acerquen» en cursiva y «curado» corregido de «[s]dormido[/s]» · libro de turnos («6:05 Carguero a Santiago», «6:18 Se cortó el teléfono») y manual de enclavamientos (nuevos, solo ambiente) · número del boleto «N° 004317» y membretes («EFE · Estación Paine», «EFE · Parte de novedades», etc.).
