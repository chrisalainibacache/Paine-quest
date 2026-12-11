# Paine — Guion completo (estado a noviembre 2026)

> Compilado desde el GDD, los generadores de salas (`tools/level_gen/*.py`), `data/documents/*.tres`, la escena de
> rescate y las pantallas de fin de capítulo. Es lo que **existe hoy en el juego**; lo planeado va marcado.
> Los textos entre «» son literales del juego. **Origen de la infección: reservado para la parte 2** (no se explica).

---

## 1. Premisa y personajes

**Paine** (Chile). Una noche de viernes, la gente de la comuna se convierte en infectados. **Isabella** (la protagonista) y su
gata **Leo** viajan a pie por la vía del tren desde Paine hacia Santiago, a buscar a su hermana **Paz**.

| Personaje | Quién es |
| --- | --- |
| **Isabella** | Protagonista. Calla, observa, habla poco y para sí misma. Busca a Paz. |
| **Leo** | Su gata. **Guía** (se sienta junto a la pista y maúlla), **avisa** (bufa a los infectados, incluso a los que se hacen los muertos) y **habla** bajito, tierna y segura. Pistas sembradas, sin decirlas: nadie la ataca, nunca se cansa, le brillan los ojos en la oscuridad, dice «siempre te he llevado yo». **Secreto de diseño: es la gata real de Isabella, que murió; este juego es su última aventura.** |
| **Paz** | Hermana de Isabella (Santiago). Le escribe el viernes 22:10. Más adelante se la oye por radio: trabaja en La Maestranza (San Bernardo). |
| **Rosa** | Boletería de Paine. Deja la pistola y las balas; luego aparece mordida, encerrada en el galpón de Buin. |
| **Raúl** | Jefe de estación de Paine. Cierra el portón sur; luego sube mordido al tren sanitario. |
| **don Héctor** | Guardia de Paine. Baleado/mordido, se encierra en la bodega y se convierte (infectado pesado). |
| **Jorge Muñoz** | Maquinista del tren D-16008. Mete el tren al desvío a propósito. Muere mordido en la casa de cambios. |
| **Ana Pizarro** | Temporera de Buin. Su hijo **Tomás (7)** se lo llevan en el tren sanitario. |
| **Capitán R. Soto** | Ejército. Firma la orden del control de Buin; terminó él mismo en el tren sanitario. |
| **Skull** | Criatura que **busca a Isabella**; **nunca se ve**. (Nombre de diseño; nadie lo dice en el juego.) |
| **Ignacia** | **Segunda protagonista (jugadora 2), solo en el modo cooperativo.** Técnica en enfermería, colega de Paz; llega a Paine a buscar a Isabella. Ver **§10**. *(Aprobada por Chris: solo «Ignacia», sin apellido.)* |
| **Pasajero del asiento 15** | Hombre con la mano vendada, con credencial del «Centro de Investigación Sanitaria — Nos». Misterio abierto. |

## 2. Línea de tiempo (la que deben respetar todas las notas)

| Hora | Qué pasó |
| --- | --- |
| Vie 6:30 | Sale el tren D-16008 Paine–Alameda (212 pasajeros). Sube el hombre de la mano vendada (coche 3, asiento 15). |
| 6:41–6:48 | Mordidas en el coche 3; el conductor lo cierra. Jorge mete el tren al desvío, antes de Linderos. |
| 7:05 | Llaman de Buin: el tren nunca pasó. |
| 7:12 | Pasajeros mordidos vuelven caminando por la vía; uno muerde a otro en el andén; Héctor dispara (el reloj queda parado a las 7:12). |
| 7:20–7:40 | Héctor, herido, se encierra en la bodega y se convierte. Rosa deja su pistola y balas. |
| 7:50 | Un pasajero escribe la nota arrugada. |
| 13:00 | Raúl cierra el portón sur; la llave queda en la bodega. |
| Tarde | Aviso oficial: «un tren de evacuación pasará esta noche». |
| 21:00 | Orden del Ejército en Buin: los mordidos van a La Maestranza. |
| 22:10 | Paz le escribe a Isabella. |
| 22:40 | *(Solo cooperativo)* Paz no logra comunicarse con Isabella y le pide a **Ignacia** (colega) que vaya a buscarla en auto. |
| 23:20 | *(Solo cooperativo)* Ignacia cruza el control de Buin: el Ejército deja pasar hacia el sur y no pregunta nada. |
| 23:00 | Rosa escribe en el aviso: el tren no vendrá, cerraron la línea en Buin. |
| **23:40** | **Llega Isabella.** *(Solo cooperativo: casi al mismo tiempo llega Ignacia; deja el auto en la entrada, había infectados.)* |
| Sáb 4:10 | Sale el tren sanitario de Buin (con Raúl, Ana, Tomás, el capitán…). |
| Sáb 6:50 | Isabella y Leo cruzan el puente del Maipo (cap. 3). |

---

## 3. Cinemática de apertura (solo en partida nueva)
~7,5 s de video, sin personajes. La estación de Paine de noche, vacía; luz de sodio que titila; cámara entre los pilares hasta la única
ventana encendida de la sala de espera; fundido a negro. Título: **«PAINE — Viernes · 23:40»**.

---

## 4. Capítulo 1 — La estación (Paine, viernes 23:40)

**Líneas de entrada (andén norte):**
- «Viernes, 23:40. Estación de Paine.»
- «Mensaje de Paz, 22:10: «Dicen en la tele que esta noche pasa un tren de evacuación por Paine. Súbete con Leo. Te espero en Alameda.»»
- «No hay nadie. Ni guardia, ni pasajeros. Ni un solo tren en la vía.»
- «Leo no se despega de mis pies. Está alerta, mirando hacia la vía.»
- «Leo: El tren ya tendría que haber pasado, Isabella. Algo no está bien.»

**Escena breve al acercarse al túnel ferroviario (con franjas negras):**
- (Leo se detiene y mira hacia la boca del túnel. Isabella sigue su mirada.)
- Isabella: «¿Qué es eso?»
- Leo: «Una telaraña… Es enorme.»
- Isabella: «Cubre casi toda la entrada.»
- Leo: «No sé qué pasó aquí. No es seguro quedarnos. Sigamos.»
La telaraña se ve claramente en el encuadre; no aparece ninguna araña ni se revela qué la produjo.

**Encuentros con supervivientes (escenas nuevas; pendientes de implementación):**

**Arturo — andén norte.** Entra corriendo desde el extremo del andén, se detiene y levanta una mano para pedir ayuda. Mira repetidamente hacia la vía.
- Arturo: «¿Vio a una niña con una chaqueta amarilla? Es mi hija.»
- Isabella: «No he visto a nadie.»
- Arturo: «Me llamó desde el tren de las 6:30. Después escuché gritos y se cortó. No aparece entre los que volvieron.»
- Isabella: «El tren está volcado más adelante.»
- Arturo: «Entonces voy a buscarla.»
Arturo sale hacia las vías. Su cadáver posterior en track_north se conserva.

**Hernán — oficina del jefe.** Aparece agitado, se sujeta el brazo y señala hacia el norte.
- Hernán: «¿Vio a una mujer de abrigo rojo? Es mi esposa. Viajaba en el 6:30.»
- Isabella: «No la vi.»
- Hernán: «En Buin cerraron el control militar. Están reuniendo heridos para un tren sanitario, pero nadie me confirma si ella está ahí.»
- Isabella: «El tren está volcado antes de Linderos.»
- Hernán: «Entonces tengo que ir a buscarla.»
Hernán sale hacia las vías. Se conserva su rastro posterior en derailed_train.

**Recorrido (6 salas):**
1. **Andén norte.** Nota arrugada en la banca (7:50). Balas junto a los cajones. El portón al andén sur tiene candado. Al volver con la pistola llegan dos infectados desde la vía.
2. **Sala de espera.** Máquina de escribir (guardado). Un infectado come junto a la máquina de bebidas (se puede pasar sin despertarlo). Aviso de la estación. Reloj parado a las 7:12 con un balazo: «Un reloj de pared. Se detuvo a las 7:12. / Tiene un agujero de bala en el vidrio.»
3. **Boletería (sala segura).** **Pistola cargada** + 15 balas en el escritorio del guardia; libro de la boletería. Caja fuerte: «No tengo idea de la combinación.»
4. **Pasillo de servicio.** Luz que parpadea; un cadáver de verdad (Leo no le bufa), uno que se hace el muerto (Leo sí), uno de espaldas. Casilleros: «…adentro solo hay un uniforme con sangre.» Fusibles: «Alguien arrancó los cables a tirones.»
5. **Bodega.** El guardia convertido (don Héctor, infectado pesado). **Llave del portón** y diario del jefe de estación sobre la mesa. «Alguien se escondió detrás [de los sacos]: hay un abrigo y una botella vacía.»
6. **Andén sur.** Infectados, carro de equipaje («Las maletas siguen ahí. Nadie volvió por ellas.»), túnel con resplandor rojo. Bajar a la vía cierra el capítulo.

**Pantalla de fin:** «FIN DEL CAPÍTULO 1 — La estación. No va a pasar ningún tren. Isabella y Leo bajan a la vía y caminan hacia el norte, hacia Santiago, hacia Paz. Detrás queda la estación de Paine, en silencio.»

### Documentos del capítulo 1 (texto íntegro)
**Nota arrugada** — «Viernes, 7:50. El tren de las 6:30 nunca llegó a Santiago. Mi hermano lo está esperando en Alameda y nadie le sabe decir nada. El jefe de estación dice que hubo un accidente al norte, antes de Linderos, y que esperemos adentro.» / «Hay un hombre tirado en el andén. Alguien dijo que estaba borracho. No se mueve, pero cuando pasé a su lado juro que me siguió con los ojos. Me voy a la sala de espera. Si alguien lee esto: no se acerquen a él.»

**Aviso de la estación** — «AVISO A LOS PASAJEROS. Por una emergencia sanitaria en la comuna, los servicios a Santiago quedan suspendidos. Se ruega no abandonar la estación. Un tren de evacuación pasará a buscarlos esta noche. — Jefatura de Estación Paine» / (a mano, abajo) «Son las once. El tren no va a venir: lo dijeron por la radio, cerraron la línea en Buin. La pistola del guardia y sus balas quedaron en la boletería. El portón del andén sur tiene candado; la llave está en la bodega, al fondo del pasillo de servicio. — Rosa»

**Libro de la boletería** — «6:55 — Se cortó la luz dos minutos. Volvió sola. / 7:05 — Llamaron de Buin: el 6:30 no ha pasado por allá. Nadie contesta en la locomotora. / 7:12 — Volvieron unos pasajeros del 6:30 caminando por la vía. Uno mordió a otro en el andén. Don Héctor, el guardia, le disparó seis veces y seguía caminando.» / «7:20 — Don Héctor está herido en el brazo. Lo llevamos a la bodega para que descanse. Dice que tiene frío. / 7:40 — Ya no contesta cuando le hablamos por la puerta. Dejé su pistola y sus balas aquí, en el escritorio. Yo no sé disparar. — Rosa, boletería»

**Diario del jefe de estación** — «Viernes, 13:00. El 6:30 quedó volcado en el desvío, antes de Linderos. Jorge, el maquinista, lo metió ahí a propósito: había mordidos en el coche 3. Los que alcanzaron a bajar volvieron caminando por la vía. Llegaron mordidos. Al rato ya no eran ellos.» / «Don Héctor se levantó. No fui capaz de dispararle: lo dejé encerrado aquí, en la bodega. Cerré el portón del andén sur con candado para que no entren más desde la vía. La llave queda en esta mesa. Si alguien quiere llegar a Santiago, la única forma es caminar por la vía hacia el norte. Que Dios los acompañe. — Raúl, jefe de estación»

---

## 5. Capítulo 2 — Las vías (pasada la medianoche → amanecer)

**Líneas de entrada (vía norte):**
- «Pasada la medianoche. La vía hacia el norte.»
- «Allá adelante se ve un resplandor rojo y humo. Tiene que ser el tren de las 6:30, el que nunca llegó a Santiago.»
- «Paz, aguanta. Vamos caminando.»
- «Leo: Yo voy adelante, como siempre.»

**Recorrido (6 salas):**
1. **Vía norte.** Vagón volcado de través, fuego al fondo. Primer **infectado rápido**. Túnel: «Detrás quedó Paine. No hay vuelta atrás.» Señal: «Una señal en rojo. Nadie la cambió desde la mañana.» *(Planeada: cinemática de Skull rompiendo una puerta, una sola vez.)*
2. **Tren descarrilado.** Locomotora volcada; el guardia pesado comiendo. Cabina: «El asiento del maquinista está vacío. Hay sangre en la palanca de freno.» Otro vagón atravesado: «Tendré que cruzar por dentro del vagón.»
3. **Interior del vagón.** 3 cámaras. **Llave del maquinista** (sello de EFE) y planilla del conductor. «Afuera, algo se mueve entre los vagones.»
4. **Costado del convoy.** Infectados entre los vagones. Reja del paso bajo nivel (se abre con la llave).
5. **Paso bajo nivel.** **Apagón**: Isabella usa la linterna. «Se cortó la luz en todo el paso. / Escucho algo correr al fondo.» Dos infectados rápidos.
6. **Casa de cambios (sala segura).** Máquina de escribir y nota del maquinista. «El bastidor de cambios. Todas las palancas apuntan al desvío. / Así fue como el maquinista frenó el tren.» Leo: «Ya casi amanece, Isabella… Guarda en la máquina antes de salir. Lo que viene es largo, y quiero que llegues.»

**Encuentro con la muchacha — casa de cambios (sala segura; escena nueva, pendiente de implementación).**
La muchacha está refugiada junto a la pared. Se incorpora al oír a Isabella y levanta una mano para pedirle que no se acerque demasiado.
- Muchacha: «No sigas hacia Buin confiando en el control militar.»
- Isabella: «¿Qué pasó ahí?»
- Muchacha: «Me marcaron como expuesta, aunque no estaba mordida. Ayudé a un hombre herido y quisieron llevarme con los infectados.»
- Isabella: «¿Te escapaste?»
- Muchacha: «Sí. Vi gente sana retenida junto a los enfermos. Eso no era una evacuación.»
- Isabella: «¿Adónde vas a ir?»
- Muchacha: «Lejos de Buin. No voy a volver.»
La muchacha sale por la puerta de servicio hacia el paso bajo nivel. Si la puerta está en el encuadre, se muestra abrir y cerrar; si no, se oyen ambos sonidos. Su destino queda abierto.

**Actuación de los moribundos:** Fuentes (cabo, escopeta) y Rojas (sargento, Mauser) levantan la cabeza para mirar a Isabella y hacen un gesto corto con la mano durante su diálogo. No deben parecer cadáveres inmóviles.

**Pantalla de fin:** «FIN DEL CAPÍTULO 2 — Las vías. El tren de las 6:30 quedó atrás, volcado en el desvío. Isabella y Leo siguen por la vía hacia el norte. Empieza a amanecer. Más allá del río está Buin.»

### Documentos del capítulo 2
**Boleto con un mensaje** — «Boleto Paine – Alameda, 6:30. Coche 3, asiento 14. Atrás, escrito con lápiz: «El caballero del asiento 15 subió en Paine con la mano vendada. Al rato empezó a toser sangre. Le avisé al conductor y se rió. Ahora ya nadie se ríe.»»

**Planilla del conductor** — «Servicio 6:30 Paine – Alameda. Tren D-16008, maquinista Jorge Muñoz. Pasajeros a bordo: 212. / 6:41 — Incidente en el coche 3: un pasajero muerde a otro. Pido apoyo de carabineros en Buin. / 6:44 — Ya son cuatro. Cierro el coche 3 con llave.» / «6:45 — Dejo en mi asiento la llave del maquinista. Abre las rejas de EFE de la vía. / 6:46 — Golpean la puerta del coche 3. / 6:47 — Jorge me dice por radio que va a meter el tren al desvío. Que nos afirmemos. / 6:48 — (La letra se corta aquí.)»

**Nota del maquinista** — «Si alguien llega hasta la casa de cambios: no vuelvan al tren. Metí el tren al desvío a propósito. Si llegaba a Alameda con el coche 3 así, ya no lo paraba nadie. Por la vía hacia el norte se llega a Santiago caminando. De noche están más despiertos; avancen con la luz del día.» / «Yo no puedo seguir. Me mordieron en la mano y ya siento el frío del que hablaba Héctor. Voy a cerrar la puerta por fuera. Que nadie me abra. — Jorge Muñoz, maquinista del D-16008»

---

## 6. Capítulo 3 — Buin (sábado por la mañana, luz de día nublado)

**Líneas de entrada (puente del Maipo):**
- «Sábado, 6:50. Puente del Maipo.»
- «El río viene crecido y café. Al otro lado está Buin.»
- «Leo: Huele a motor, a humo y a mucha gente junta. Ya no están... pero estuvieron.»
- «Leo: Camina por el medio, Isabella. Las barandas están sueltas.»

**Recorrido (7 salas):**
1. **Puente del Maipo.** «El Maipo viene crecido y café. / Arrastra ramas, un colchón... y otras cosas que prefiero no mirar.» Hacia atrás: «Por ahí quedó Paine.» Leo: «No mires para atrás, Isabella. Ya no hay nada que buscar allá.»
2. **Control militar.** Carpa, camión con camillas («Todas tienen correas. Para los brazos y para las piernas.»). **Soldados infectados con casco** (10 balazos). Orden del día. Máquina de escribir.
3. **Estación de Buin.** Hall convertido en espera del tren sanitario. Reloj: «marca las 4:10. / La hora en que salió el tren sanitario.» **Lista del tren.**
4. **Bodega agrícola.** Apagón (linterna). Dos infectados rápidos. **Llave del galpón** en el tractor y la **carta de Ana**. Calendario: «Viernes marcado con lápiz rojo: «Vendimia. Llegan los temporeros de Paine.»»
5. **Potrero.** Despejado… demasiado. *(La escena de Kiara y Nala se **eliminó** el 2026-11-26; el potrero es ahora una sala de exploración con un eco de Skull: ver `docs/GUION_FINAL.md` §3.)*
6. **Viña.** «Racimos maduros que nadie cosechó. / Ayer era la vendimia.» Leo: «El galpón. Rosa está ahí adentro, Isabella. Respira despacio.»
7. **Galpón de la viña (sala segura).** Habla con **Rosa** a través de la puerta; luego la **radio** con la voz de Paz.

**Rosa (puerta cerrada):**
- «La puerta de la oficina tiene llave. Adentro alguien respira.»
- «Rosa: ¿Quién está ahí? ...No abras. Por favor, no abras.»
- «Rosa: Soy Rosa, de la boletería de Paine. Me mordieron en el puente, anoche. Ya tengo el frío del que hablaba don Héctor.»
- «Rosa: Algo enorme me agarró en el puente. No me terminó de matar... me miró, y se fue. Como si me hubiera dejado guardada.»
- «Rosa: Escúchame bien, niña. Al hombre de la mano vendada yo le vendí el boleto del 6:30.»
- «Rosa: Llevaba una credencial colgando: «Centro de Investigación Sanitaria — Nos». Venía de ahí.»
- «Rosa: Y la radio de los militares... no para de sonar. Es una mujer. Pregunta si hay sobrevivientes.»
- «Algo no cuadra. Rosa estaba en Paine a las once de la noche. ¿Cómo cruzó sola hasta aquí, con ellos por todos lados?»
- «Leo: Isabella... no le creas. Ese olor no es de persona, y tampoco es de los otros. Es distinto. Ella no es como los demás.»
- «Leo: No abras esa puerta. La radio está en la mesa.»
- (Si vuelve) «Rosa: Ándate, niña. Llévate al gato. Y escucha esa radio... antes de que yo cambie de idea.»

**La radio de Paz (cierra el capítulo):**
- «Paz: ...¿Hay sobrevivientes? Si alguien me escucha... Isabella, si me escuchas... soy yo, Paz.»
- «Paz: No vayas a Alameda. Allá ya no queda nadie.»
- «Paz: Me trajeron a la Maestranza de San Bernardo a atender a los enfermos. Llegan en tren, de noche, amarrados.»
- «Paz: Hay un vagón al fondo que nadie abre. Los militares dicen que es del Centro de Nos...»
- «Paz: Ven por la vía. Te espero en la entrada de...»
- «La señal se corta.»
- «Leo: San Bernardo. Yo sé el camino, Isabella. Vamos.»

**Pantalla de fin:** «FIN DEL CAPÍTULO 3 — Buin. Rosa se quedó en la oficina del galpón, del otro lado de la puerta. Isabella ya no está segura de lo que había detrás. Por la radio, la voz de Paz: está en la Maestranza de San Bernardo. Isabella y Leo vuelven a la vía. Continuará en el Capítulo 4: La Maestranza.»

### Documentos del capítulo 3
**Orden del día — Control Buin** — «EJÉRCITO DE CHILE — CONTROL SANITARIO BUIN. Viernes, 21:00. Toda persona que venga de Paine se considera EXPUESTA. Los mordidos se suben al tren sanitario y se trasladan a la Maestranza de San Bernardo. No se informa a la población del destino.» / «A la población se le dice: «tren de evacuación». Si un trasladado se vuelve agresivo durante el viaje, el personal está autorizado a cerrar el vagón. — Capitán R. Soto»

**Lista del tren sanitario** — «TREN SANITARIO — SALIDA 4:10 (sábado). Cifuentes, Raúl — Paine — mordido (brazo). Pizarro, Ana — Buin — fiebre. Muñoz, Tomás (7 años) — Buin — mordido. Soto, Rodrigo — EJÉRCITO — mordido (mano).» / (al reverso, otra letra) «El capitán también iba en la lista. Lo subieron igual. Dijeron que en la Maestranza hay médicos. Nadie volvió para contarlo.»

**Carta de una temporera** — «A quien encuentre esto: Me llamo Ana. Trabajo en la viña Santa Rosa. Anoche se llevaron a mi Tomás en el tren de los militares. Tiene siete años. Dijeron que lo iban a curar en San Bernardo.» / «Yo tengo fiebre. No le dije a nadie. Dejé la llave del galpón en el gancho del tractor. Adentro está la Rosa, la de la boletería de Paine. Llegó caminando de noche. Ella sabe algo del primer enfermo. No la dejen sola.»

---

## 7. Capítulo 4 — La Maestranza (San Bernardo, sábado por la tarde; diseño aprobado, implementación P6 en curso)

**Continuidad:** Isabella y Leo llegan desde Buin siguiendo la vía. Paz trabaja en el recinto como sanitaria de apoyo. La Maestranza fue convertida en punto de recepción y cuarentena del tren sanitario. No se explica el origen de la infección. El vagón del Centro de Nos permanece sellado: no se abre ni se muestra su interior.

**Recorrido (7 salas jugables):**
1. **Acceso.** Barrera de entrada, caseta y puerta lateral visible. Leo indica rodear la barrera y entrar por esa puerta. En la caseta se encuentra el parte de guardia del patio norte (sábado, 13:55): una figura quieta entre las vías resistió tres disparos y desapareció de la vista. Es el primer indicio de una amenaza de mayor tamaño; no se le da nombre ni se describe por completo.
2. **Puesto de guardia.** Escritorio, radio y control de acceso. Paz transmite una pregunta general por sobrevivientes del sector; no pregunta por Isabella. Leo guía a recoger la llave bajo la mesa.
3. **Enfermería.** Camillas, armario y área de curaciones. Se encuentran la declaración del paciente de la camilla 4 (14:25), que describe a una mujer que camina por la vía de servicio y ante la que los infectados se apartan, y el registro del turno anterior (14:10), donde una mujer tarareaba frente a la reja mientras los perros dejaron de ladrar y la gata permaneció tranquila. Son testimonios independientes; no explican qué es la mujer.
4. **Taller.** Tablero eléctrico, herramientas y cableado. El parte de mantenimiento (14:40, hora de recepción) describe un portón de galpón cedido desde dentro; no se identifica quién salió ni cuándo. Leo sigue el cable hasta el tablero azul y guía a restablecer la energía. Paz confirma por radio que la luz del pasillo depende de ese tablero.
5. **Vestuario.** Casilleros y pertenencias del personal. Una carta sin enviar (14:55) describe una puerta de madera caída lejos del marco, con tornillos arrancados hacia el pasillo; es un segundo indicio separado del parte de mantenimiento. Un operario puede describir a una mujer de pelo gris y chaqueta verde oliva detrás del vidrio, sin verle el rostro ni decir su nombre. Leo indica probar la llave pequeña en el casillero marcado.
6. **Pasillo de cuarentena.** Franja amarilla, rejas y vagón del Centro de Nos con precinto intacto. La orden de cierre (15:48) prohíbe abrirlo y no registra daños recientes. El informe de vigilancia (16:12) habla de una sombra alta al fondo del corredor, tres golpes en el audio y ninguna identificación. Paz repite por radio que el vagón debe permanecer sellado. Leo ordena no tocar el precinto y seguir la franja amarilla hasta la puerta de servicio. La escena del aplauso y el patio de maniobras no forman parte de este paquete de implementación: los prepara Claude.
7. **Puesto sanitario.** Área segura con camillas, radio y personal. La transcripción del canal sanitario (15:20) contiene a Paz preguntando por sobrevivientes, cuántos pueden caminar y quién necesita ayuda. Isabella finalmente se reúne con ella. Paz confirma que tiene una credencial de acceso al Centro de Nos; ambas se preparan para continuar. Leo les pide cerrar la puerta y descansar junto a la camilla.

**Límites narrativos del capítulo:** no nombrar a Rosa en los documentos de La Maestranza; no explicar el origen de la infección; no abrir el vagón del Centro de Nos; no mostrar el rostro de la mujer ni identificarla en los testimonios; mantener separadas las dos evidencias de puertas forzadas. Las pistas de «La señora» avanzan por testimonios y reacciones, pero su escena de aplauso queda reservada a Claude.

### Documentos de La Maestranza (propuestos en docs/cap4_notas.md)
- Parte de guardia — Patio norte (13:55).
- Registro de enfermería — Turno anterior (14:10).
- Declaración de paciente — Camilla 4 (14:25).
- Parte de mantenimiento — Galpón de Buin (14:40, hora de recepción).
- Carta sin enviar — Operario de vía (14:55).
- Transcripción de radio — Canal sanitario (15:20).
- Orden de cierre — Vagón del Centro de Nos (15:48).
- Informe de vigilancia — Pasillo de servicio (16:12).

---

## 8. Lo que viene — Capítulo 5 y epílogo «Para Leo» (diseño P3; implementación posterior a P6)

> **OMITIDO por decisión de Chris (2026-11-30): el epílogo «Para Leo» ya no va en el juego.** El texto queda solo como registro histórico; no se implementa.


- **Capítulo 5 — Santiago / Centro de Nos:** Isabella y Paz avanzan juntas. Se investigan los registros incompletos del asiento 15, la recepción, los archivos, la enfermería, el pasillo de transferencia y el preaislamiento. El vagón sigue cerrado hasta que la historia autorice otra cosa. El misterio del pasajero se resuelve en el capítulo, sin revelar el origen general de la infección.
- **Encuentro final:** la identidad y transformación de Rosa se aborda según las decisiones de continuidad aprobadas en el GDD. La sala del jefe final y sus escenas están reservadas para Claude; no forman parte de P6.
- **Epílogo — «Para Leo»:** al amanecer, ya a salvo, Leo camina unos pasos hacia la luz por la vía, se detiene, gira, maúlla una última vez y se aleja. Isabella entiende. No hay explicación verbal de Leo. Dedicatoria final: «Para Leo».
- **Parte 2:** el origen de la infección permanece sin explicar en este juego.

---

## 9. Decisiones recientes y puntos abiertos
**Resueltos por Chris (noviembre):**
1. **«Constanza»** se eliminó: la radio **pregunta si hay sobrevivientes**.
2. **Rosa:** cómo cruzó de Paine a Buin **no tiene explicación, a propósito**. Isabella sospecha; **Leo sospecha más** y cree que es **un infectado distinto**.
3. **El capítulo 2 no es el final** (GDD corregido).
4. **Skull aparece en las notas** del camino como un infectado más grande y aterrador (ya en la nota del maquinista, la orden del día de Buin y la carta de Ana), sin nombrarlo ni verlo.

5. **Los gatos son inmunes a los infectados** (regla del mundo; incluye a Skull). No se explica el porqué.

**Siguen abiertos:**
- **Skull en el juego:** las notas ya lo anuncian; faltan los ecos (golpes lejanos, Leo erizándose) y la cinemática (paquete P4).
- **El hombre del asiento 15:** hoy sabemos que tenía la mano vendada, tosía sangre y venía del Centro de Nos. Se mantiene abierto.
- **Rosa = Skull (aprobado):** el **Skull original** (jefe del capítulo 4) la mordió en el puente; Rosa los sigue y se transforma en **Skull en la batalla final** (capítulo 5). Eco previsto: la puerta del galpón arrancada desde dentro.
- **Por qué los gatos son inmunes:** sin explicación en este juego (parte 2).

---

## 10. Adaptación para dos jugadores — **Ignacia** (aprobada por Chris el 2026-11-21: modo cooperativo por Wi‑Fi)

> **Guion aprobado por Chris** (decisiones en §10.7); **no está implementado**. Diseño visual y jugable de Ignacia: es el siguiente paso.

### 10.1 Dos modos, dos versiones del mismo guion
- **Modo un jugador:** es **el guion de las secciones 1–9, sin cambios**. Isabella y Leo, solos. **Ignacia no existe** en esa partida y no hay compañera controlada por el juego.
- **Modo cooperativo (Wi‑Fi):** el anfitrión juega **Isabella** y el invitado juega **Ignacia**; **avanzan juntas durante toda la partida**, siempre en la **misma sala**. Es el mismo guion con las **escenas y frases extra** de esta sección (marcadas «solo cooperativo»); las cinemáticas y los diálogos los ven los dos.
- **Leo:** solo **Isabella** la oye hablar. **Ignacia la ve como una gata normal** que maúlla. En el juego, las pistas de Leo se **muestran a los dos jugadores** (para que el invitado no se pierda); en la historia, Isabella **traduce** en voz alta de vez en cuando (§10.4).
- **Cómo se implementa:** las líneas de Ignacia se cargan **solo si la partida es cooperativa** (una bandera de la partida); el resto del guion no se toca.

### 10.2 Quién es Ignacia
**Ignacia, 26 años.** Técnica en enfermería; trabaja con Paz. Práctica, bromista cuando tiene miedo, habla de más cuando se pone nerviosa: es el **contrapunto** de Isabella, que calla. Escéptica con lo raro (la gata, Rosa), pero **honesta**: cuando algo no cuadra, lo dice. Lleva mochila de paramédico y una linterna frontal.
- **Por qué está en Paine:** Paz no pudo hablar con Isabella (22:40) y le pidió que la fuera a buscar; Ignacia tenía auto. Pasó el control de Buin hacia el sur sin problema (el Ejército solo retiene a los que vienen de Paine). En Paine dejó el auto en la entrada, rodeado de infectados, y entró corriendo.
- **Por qué siguen a pie por la vía:** hacia el norte el Ejército no deja pasar a nadie y la carretera está cortada en Buin. La vía es lo único abierto.
- **Qué NO sabe:** el secreto de Leo; que Rosa se transformará en Skull; el origen de la infección (parte 2). Tampoco nombra a Skull.
- **Presencia:** solo en el modo cooperativo (§10.1).
- **Su arco:** de «esto tiene explicación» a creer en lo que Isabella siente. En el final entiende, en silencio.

### 10.3 Capítulo 1 — el encuentro (solo cooperativo; cinemática corta tras la entrada, ~20 s)
Después de «Leo: Yo te llevo. Siempre te he llevado yo.», un haz de luz recorre el andén y alguien llega corriendo desde la entrada:
- «Ignacia: ¡Oye, oye, tranquila! Estoy viva. Estoy bien viva.»
- «Ignacia: ¿Eres Isabella? ¿La hermana de Paz? Tienes los mismos ojos de la foto.»
- «Ignacia: Soy Ignacia, trabajo con tu hermana. Me pidió que viniera a buscarte. Era un viaje de cuarenta minutos.»
- «Ignacia: Dejé el auto en la entrada. Había gente… gente que no estaba bien. Corrí.»
- «Isabella: ¿Paz está bien?»
- «Ignacia: Estaba bien cuando salí. Después no pude llamarla.»
- «Ignacia: El Ejército no deja pasar a nadie hacia el norte. Por carretera, no. Pero la vía sigue ahí.»
- «Ignacia: ¿Y esa gata? Qué linda. Y qué tranquila, con todo esto.»
- «Isabella asiente. Habla poco.»

**Frases por sala (1–2 por sala, se disparan una sola vez):**
1. **Andén norte** (nota arrugada): «Ignacia: “No se acerquen a él”. Mejor le hacemos caso.»
2. **Sala de espera** (máquina de escribir): «Ignacia: ¿Una máquina de escribir? Bueno… guardar es guardar.»
3. **Boletería** (pistola): «Ignacia: Yo con eso me disparo en un pie. La llevas tú.»
4. **Pasillo de servicio**: «Ignacia: Ese de allá se hace el muerto. Le vi mover un dedo.» *(Leo bufa. Ignacia, a Isabella: «Tu gata y yo pensamos igual».)*
5. **Bodega** (don Héctor): «Ignacia: Pobre hombre… Cuando todo esto pase, alguien tiene que avisarle a su familia.»
6. **Andén sur**: «Ignacia: Entonces es por la vía. Vamos.»

**Pantalla de fin del capítulo 1 (versión cooperativa):** «Isabella, Ignacia y Leo bajan a la vía y caminan hacia el norte, hacia Santiago, hacia Paz.»

### 10.4 La gata «que sabe el camino» (se repite, sin exagerar)
- **Primera vez (capítulo 2, vía norte):** Isabella, en voz baja, señala y dice «Por allá». «Ignacia: ¿Y tú cómo sabes?» «Isabella: Leo.» «Ignacia: Tu gata es mejor que un GPS.»
- **Cuando Leo da una pista importante**, Isabella la repite en una frase corta; Ignacia la acepta con humor («está bien, no pregunto»).
- **Capítulo 3 (Rosa):** Isabella dice en voz alta, por primera vez, lo que le dice Leo: «Leo dice que no le creamos.» «Ignacia: ¿Leo dice?… Está bien. Yo también tengo un mal presentimiento.» (Ignacia ahora **cree** a Isabella).

### 10.5 Capítulos 2 a 5 y epílogo — escenas y frases con Ignacia

> **OMITIDO por decisión de Chris (2026-11-30): el epílogo «Para Leo» ya no va en el juego.** El texto queda solo como registro histórico; no se implementa.

**Capítulo 2 — Las vías**
- Entrada: «Ignacia: Humo. Mucho humo. Eso no es una fogata.»
- Cruce por el vagón: «Ignacia: Cruzar por dentro. Claro. Siempre es por dentro.»
- Paso bajo nivel (apagón): «Ignacia: Tengo una frontal. Tú la tuya, yo la mía. No nos separemos.» *(Las dos luces: en cooperativo cada jugador tiene la suya.)*
- Nota del maquinista: «Ignacia: Jorge se quedó para que otros pasaran… Eso no lo hace cualquiera.»
- Casa de cambios (sala segura), tras el consejo de Leo: «Ignacia: Descansa un rato. Yo hago guardia. En el hospital aprendí a dormir sentada.»

**Capítulo 3 — Buin**
- Puente del Maipo: «Ignacia: Anoche pasé por este puente en auto. No había nada de esto.»
- Control militar: «Ignacia: Por aquí me dejaron pasar sin preguntar nada. Hacia el sur, todo bien. Hacia el norte, no.»
- **Kiara y Nala** (escena existente): cuando se traba la pistola, Ignacia agarra a Isabella del brazo. Al final: «Ignacia: ¿Eran perras de alguien? …Da igual. Gracias, chicas. Nos salvaron.» *(Se conservan las líneas actuales de Kiara, Nala y Leo.)*
- **Rosa (galpón):** tras «Algo no cuadra…», Ignacia: «Isabella, yo crucé ese puente a las once y media y no había nadie. ¿Cómo cruzó ella?» Isabella: «Leo dice que no le creamos.» (§10.4). Al final de la conversación, Ignacia, bajito: «No me gusta cómo respira.»
- **Radio de Paz:** al oír «soy yo, Paz», Ignacia: «¡Es ella! ¡Es Paz!» *(Línea nueva de Paz, solo cooperativo: «Paz: …Si Ignacia está con ella, por favor, no la sueltes.»)* Pantalla de fin: «**Isabella, Ignacia y Leo** vuelven a la vía.»

**Capítulo 4 — La Maestranza**
- Acceso: «Ignacia: Una puerta lateral. Tu gata ya la encontró.»
- Enfermería (testimonios): «Ignacia: Esto es una enfermería de verdad… y no hay un solo paciente vivo.»
- Vestuario / cuarentena (el tarareo, sin explicarlo): «Ignacia: ¿Tú también oyes eso? Alguien… tarareando.» *(Nadie responde.)*
- Cuarentena (vagón del Centro de Nos): «Ignacia: Precinto intacto. Eso no se toca.»
- **Puesto sanitario (reencuentro):** Paz abraza a las dos. «Paz: ¡Ignacia! ¡Isabella!» «Paz: Ignacia… te mandé a buscarla y volviste con ella. Gracias.» Paz tiene la credencial del Centro de Nos. Leo les pide cerrar la puerta y descansar. *(Pantalla de fin: «…Isabella, Ignacia, Paz y Leo»; Paz las acompañará como personaje no jugable: **ver §10.7 punto 3**.)*

**Capítulo 5 — Santiago / Centro de Nos**
- Las dos protagonistas investigan juntas; Ignacia, por su oficio, **lee los registros clínicos** (frases tipo: «Esto no es un paciente: es un seguimiento»; sin explicar el origen).
- **Jefe final (Rosa convertida en Skull):** al oír el rugido, Ignacia reconoce la voz: «Isabella… esa es la voz de la señora del galpón.» Es la confirmación de lo que Leo sospechaba. *(La escena y la sala son de Claude.)*
- Ignacia **no sabe** qué es Skull ni cómo se transformó; solo lo que oyó en Buin.

**Epílogo — «Para Leo»**
- Al amanecer, Leo camina hacia la luz, se detiene, gira, maúlla una vez y se va. Isabella entiende.
- Ignacia abre la boca para preguntar; Isabella mueve la cabeza con suavidad; Ignacia calla y le pone una mano en el hombro. **No hay explicación verbal.** Dedicatoria final: «Para Leo».

### 10.6 Reglas de voz
- **Isabella:** poco y para sí misma (no cambia). **Ignacia:** habla más, con humor nervioso y chilenismos suaves («oye», «bien viva», «tu gata y yo»). Nada de groserías.
- Los textos siguen la regla de siempre: **sin nombres internos** (nadie dice «Skull»), sin términos de programación, sin explicar el origen.
- Ignacia **nunca** oye a Leo hablar; solo reacciona a lo que Isabella repite.

### 10.7 Decisiones (resueltas por Chris el 2026-11-21)
1. **¿Ignacia en todas las partidas?** **No: solo en el cooperativo**, donde avanzan juntas durante toda la partida. En un jugador no existe (el guion original queda intacto).
2. **Identidad:** **«Ignacia»**, sin apellido; técnica en enfermería, colega de Paz (se mantiene).
3. **Leo:** Ignacia la ve como una **gata normal**.
4. **Paz en los capítulos 4 y 5:** sin cambios respecto al diseño ya aprobado (acompaña a Isabella). En cooperativo, Paz es personaje no jugable, así que los jugadores siguen siendo dos. *(Claude lo dejó así por defecto; Chris puede cambiarlo.)*
5. **Equipo/habilidad de Ignacia** (jugable): se define en el diseño del personaje.
