# Escenas de encuentro «tipo película»: análisis honesto y plan (Opus, 16-12-2026)

**Encargo:** Chris probó dev-16. La entrada de personas (Arturo, Hernán, la muchacha: franjas, cámara fija, la persona entra
caminando y conversa) **«no es funcional»**, y los tres vivos **«se ven muy raros»** (`docs/PENDIENTES_PRUEBA_CHRIS.md` §12 y §7).
Pide algo como la escena de Dario Rosso («el gordito») de Resident Evil 3 de PS1: escena propia, con cortes de cámara, primeros
planos y un personaje con presencia. Esto **reabre la decisión «sin plano extra de cámara»** (F5 de `docs/PLAN_ENCUENTROS.md`).

**Qué es este documento:** diagnóstico con archivo:línea, qué haría falta en nuestro motor, qué modelos humanos se necesitan, qué
puede y qué no puede hacer ChatGPT, riesgos y etapas con criterios verificables. **No se modificó código del juego.**
Rama leída: `desarrollo` (4583939). **No hay Godot en esta sesión:** los encuadres son cálculos (proyección con posición, objetivo y
FOV reales de `tools/level_gen/cameras.json`) y quedan **«a verificar con captura»**.

El encargo para ChatGPT está en `docs/CHATGPT_P24_ESCENAS_CINE_PROMPT.md`.

---

## 0. Resumen en 10 líneas

1. **Las escenas no fallan por la lógica de estados (hay 220+ comprobaciones verdes), fallan como cine:** caras de 22 a 37 píxeles de
   alto, subtítulos que corren al doble de lo que se puede leer, una entrada que ocurre «detrás de la cámara» y modelos de zombi pintados de liso.
2. **Los subtítulos no se pueden leer:** van a 22–29 caracteres por segundo, sin poder adelantar ni repetir (el guion pedía ~14).
3. **Los tres vivos son zombis «lavados»:** se carga `zombie_<tipo>.glb` y se le borra la textura de la piel y de la ropa. Queda una cara
   sin rasgos, color plástico, la ropa rota que trae la malla, la muchacha descalza y un Hernán con cuerpo de «bruto».
4. **Sí se puede hacer una escena con cortes sin re-renderizar:** las salas ya tienen **varias cámaras prerenderizadas** (el andén tiene 6;
   la oficina tiene 2, una de ellas es el contraplano; la casa de cambios tiene 4). Cortar entre ellas es barato y se ve como RE.
5. **Primeros planos de verdad (cámara nueva, cerca de la cara)** no tienen fondo pintado: hay que inventar el fondo (placa desenfocada sacada
   del fondo actual) y evitar que el sistema de fondos vuelva la sala al render en vivo en cada corte.
6. **Los primeros planos solo valen la pena con caras nuevas.** Con los modelos actuales, un primer plano empeora todo.
7. **ChatGPT no puede hacer modelos 3D ni ver el juego.** Puede programar (si el CI o Claude corre las pruebas), y puede generar
   **imágenes 2D**: storyboard, hojas de personaje para que Chris apruebe el aspecto y la foto de la señora de Hernán.
8. **Los modelos humanos los arma Claude** (ruta recomendada: «Universal Base Characters» de Quaternius, CC0, el mismo esqueleto UAL que
   Ignacia, ropa generada como en `tools/build_ignacia.gd`). Chris aprueba el aspecto.
9. **Recomiendo «descubrir» a la persona en vez de hacerla entrar** (como Dario, que ya está en el almacén cuando llega Jill) y sacarla de cuadro
   con un **corte a Isabella** mientras se oye la puerta. Así se acaba el problema de «entra por una puerta que no se ve».
10. Orden: **C0** (subtítulos legibles) → **C1** (cortes entre cámaras ya pintadas + descubrimiento) → **M1** (modelos humanos) → **C2**
    (primeros planos en vivo) → opcional **D** (ángulos de cine en el re-render ya planificado).

---

## 1. Qué ocurre en la escena de Dario Rosso (RE3, PS1, 1999): lo confirmado y lo no confirmado

**Confirmado (fuentes abajo):**
- Ocurre en el **almacén de Uptown**, al comienzo del juego. Jill entra huyendo de los zombis. Al entrar hay un monólogo de Jill e
  **inmediatamente una cinemática** (la wiki de RE la llama *The Great Novelist*).
- **Dario ya está dentro** (no entra después que Jill). Es un sobreviviente asustado y terco. Perdió a su hija (según el memo, también a su
  esposa y a su madre). Jill le dice que nadie va a venir a rescatarlos. Él **se niega a ir con ella** y **se encierra en un contenedor**
  (otras fuentes dicen «la parte de atrás de un tráiler»). La wiki cita una frase suya del estilo «quieres robarme mi refugio».
- Si Jill intenta usar el contenedor cerrado, hay una línea opcional. En la versión de PS1 es «Just get away from me».
- **Después**, si Jill vuelve al almacén (tras la comisaría y el primer Nemesis), el contenedor está abierto y Dario **murió fuera de cámara,
  comido por zombis**. Dentro del tráiler está su memo: quería ser novelista, perdió a su familia, solo le importa sobrevivir.

**No confirmado (no lo invento):**
- La **lista exacta de planos** (cuántos cortes, qué primeros planos, en qué orden, cuánto dura cada uno). No encontré un guion técnico ni
  una descripción plano a plano. Las páginas con la transcripción (wiki de RE, GameFAQs) no se pudieron abrir desde esta sesión (402/403).
- Su **físico y su ropa**: las fuentes que pude leer no lo describen. «El gordito» es el recuerdo de Chris.
- Si esas cinemáticas usaban **fondos pintados aparte** para los ángulos de la escena, o los mismos modelos del juego. Creo que en la saga de
  PS1 las cinemáticas en motor cortaban a ángulos que no se usaban al jugar, pero **no lo confirmé**.

**Lo que sí podemos tomar como lección de dirección (es nuestra lectura, no una cita):**
1. El personaje **ya está** cuando llegas: lo descubres. No hay que fabricarle una entrada.
2. La escena gira en torno a **una decisión** (él se queda, no la sigue) y termina con **una acción física que cierra el espacio** (se encierra).
3. La consecuencia llega **después**, fuera de cámara, y el jugador la descubre solo (su cuerpo y su memo). Paine ya lo hace: Arturo muerto en
   `track_north` (T67), Hernán en `derailed_train` (T72), y la muchacha que se va hacia la oscuridad.
4. La presencia sale del **ritmo de cortes** (plano general, plano de él, reacción de ella), no de la animación de la boca.

Fuentes: [Resident Evil Wiki: Dario Rosso](https://residentevil.fandom.com/wiki/Dario_Rosso) ·
[RE Wiki: The Great Novelist](https://residentevil.fandom.com/wiki/The_Great_Novelist_(cutscene)) ·
[RE Wiki: Uptown/Warehouse](https://residentevil.fandom.com/wiki/Uptown/Warehouse) ·
[RE Wiki: Talk with Dario](https://residentevil.fandom.com/wiki/Talk_with_Dario_(Warehouse)) ·
[Evil Resource: Dario Rosso](https://evilresource.com/resident-evil-3-nemesis/characters/dario-rosso) ·
[Evil Resource: Dario's Memo](https://www.evilresource.com/resident-evil-3-nemesis/files/darios-memo) ·
[Ludo.guide, parte 18](https://www.ludo.guide/guide/resident-evil-3-nemesis/resident-evil-3-nemesis-part-18) ·
[GameFAQs: guion de RE3 (Saiyuki12)](https://gamefaqs.gamespot.com/ps/198459-resident-evil-3-nemesis/faqs/60207) ·
[VGFacts: trivia de Dario](https://vgfacts.com/game/residentevil3nemesis/trivia-5277).
(Las de la wiki se leyeron en resúmenes de búsqueda; de Evil Resource y Ludo.guide, la página completa.)

---

## 2. Qué falla hoy (con archivo:línea)

### 2.1 Legibilidad: los subtítulos no alcanzan a leerse

- El director muestra cada línea `seconds[i]` segundos y solo agrega 0,5 s a la **última** (`levels/kit/encounter/encounter_director.gd:224`,
  `LINE_PAD` en `:24`). No se puede adelantar ni repetir: la escena no se salta (decisión de Chris, `docs/GDD.md` §«Escenas de encuentro con franjas»).
- Los tiempos (`tools/level_gen/platform.py:193`, `oficina_jefe.py:123`, `switch_house.py:60`) dan **22 a 29 caracteres por segundo** en las
  líneas largas. `GUION_MEJORADO.md` §E decía «unos 14 caracteres por segundo + 0,3 s», pero sus números no cumplen esa regla:

| Línea (texto sin el nombre) | car. | hoy | car/s | con 14 car/s + 0,6 s (mín. 1,4 s) |
|---|---|---|---|---|
| ¿Hija? | 6 | 0,8 | 7,5 | 1,4 |
| No… Perdone. Con esta luz, se parecen. | 38 | 1,6 | **23,8** | 3,3 |
| Estudia en Buin. Ningún tren la trajo de vuelta. | 48 | 1,8 | **26,7** | 4,0 |
| Voy a pie. Usted también busca a alguien, ¿no? | 46 | 1,8 | **25,6** | 3,9 |
| «…A mi hermana.» | 16 | 0,9 | 17,8 | 1,7 |
| ¡No dispare! Estoy vivo. | 24 | 1,1 | **21,8** | 2,3 |
| Busco a mi señora. Abrigo rojo. Venía en el 6:30. | 49 | 1,9 | **25,8** | 4,1 |
| En Buin juntan a la gente en el andén. Ella no estaba. | 54 | 2,0 | **27,0** | 4,5 |
| Así que está en la vía. | 23 | 1,0 | **23,0** | 2,2 |
| Viva. | 5 | 0,6 | 8,3 | 1,4 |
| ¡Ay! ¿Estái mordida? ¿Estái viva? | 33 | 1,3 | **25,4** | 3,0 |
| Vengo de Buin. No bajes allá. Los cuentan. | 42 | 1,7 | **24,7** | 3,6 |
| ¿Viste a un caballero de terno gris? Con maletín. | 49 | 1,7 | **28,8** | 4,1 |
| «…» | 3 | 0,6 | — | 1,4 (sin texto: pausa) |
| Es mi papá. Me debe estar esperando en Paine. | 45 | 1,6 | **28,1** | 3,8 |

Conclusión: en el teléfono el texto se cambia antes de terminar de leerlo. Esto **solo** ya hace sentir la escena «no funcional».
El diálogo pasa de ~7 s a ~14–16 s por escena.

### 2.2 Encuadre: las caras miden 22 a 37 píxeles

La cámara es la fija de la sala, sin cortes (`encounter_director.gd:2`; `camera_at_start` en `:164` solo se guarda para las pruebas).
Altura de una cabeza de 0,24 m en una pantalla de 720 px lógicos de alto (`stretch/aspect=expand`: el alto es fijo):

| Escena | Cámara que se ve | Distancia a la cabeza | Alto de cabeza |
|---|---|---|---|
| Arturo / Isabella (andén) | Cam4, FOV 56 | 4,6 m / 4,4 m | **35 px / 37 px** |
| Hernán / Isabella (oficina) | Cam1, FOV 56 | 5,8 m / 7,4 m | **28 px / 22 px** |
| Muchacha / Isabella (casa de cambios) | Cam1 o Cam3, FOV 68/62 | 2,2–2,7 m / 4,0–4,3 m | 48–64 px / 30–36 px |

En el teléfono de Chris eso es una cabeza de pocos milímetros. Los gestos del `GestureRig` (cabeza, brazos) existen, pero **no se ven**.
El riesgo ya estaba anotado («caras pequeñas a ~5 m», notas EN3/EN4/EN5 de `PLAN_ENCUENTROS.md`) y la decisión F5 quedó en «no».

### 2.3 Entrada y salida sin intención

- La persona aparece **detrás de la cámara** y cruza junto a ella (`encounter_director.gd:175-183`; recorridos en `platform.py:188`,
  `oficina_jefe.py:118`, `switch_house.py:55`). Lo primero que se ve es medio cuerpo grande en el borde de la pantalla (anotado como
  riesgo en las notas EN4 y EN5). En el andén, a 20:9 la puerta asoma en el borde izquierdo (nota EN3).
- Camina por posición, sin colisión, a velocidad constante, y gira en el sitio (`encounter_actor.gd:162-186`). Se detiene, gira hacia
  Isabella y habla. No hay pausa ni reacción ni mirada de descubrimiento: el «encuentro» no tiene un momento.
- Al salir, cuando sale de pantalla se apura ×1,8 (`encounter_director.gd:249`, `encounter_actor.gd:96-100`) para no hacer esperar.
  Es correcto como técnica, pero confirma que la salida es «tiempo muerto» con los controles bloqueados.

### 2.4 Por qué los tres vivos «se ven muy raros»

- **Son modelos de zombi:** `civilian_look.gd:23` carga `assets/characters/infected/vinish/zombie_<tipo>.glb`.
- **Se les borra la cara:** a la piel se le quita la textura y el mapa de normales y queda un color liso (`civilian_look.gd:49-52`). La textura
  de la piel es la que pinta los rasgos, así que la cara queda **sin cejas, labios ni sombras**, como un maniquí. Los ojos pasan a un color
  oscuro liso (`:53-54`).
- **Ropa de plástico:** a la ropa también se le quita la textura (`:58-64`). Las arrugas y costuras desaparecen. La **forma** de la malla
  sigue siendo la del zombi: ropa rota, la muchacha **descalza** con el borde de la falda roto (nota EN5) y Hernán con el cuerpo del
  **«bruto»** (`oficina_jefe.py:117`, con una polera sin mangas: `cloth={"Tank_Grey": ...}`, `:129`). El «pulpo» de §7 de Pendientes es
  probablemente uno de estos cuerpos (sin captura no sé cuál).
- **Animación prestada:** los clips UAL se reasignan al esqueleto Mixamo de los vinish (`civilian_look.gd:137-165`, con
  `infected_retarget.gd`). Ese retarget nació para zombis, que ya tienen correcciones de brazos y de encorvado (`infected_retarget.gd`,
  constantes `ARM_FIX_ANIMS`, `STOOP_KEEP`). No confirmé si alguna se aplica a los clips de los vivos. **A verificar con captura**.
- **Texturas de 512 px para todo el cuerpo** (vinish, Cony e Ignacia). De cerca (primer plano) la cara tendría ~60–100 px de textura: borrosa,
  también la de **Isabella**.

### 2.5 Otros hallazgos que afectan a esta decisión

- **E1 ocurre al comenzar el juego:** empieza al terminar la intro del andén (`platform.py:199`, `trigger_flag = intro:...`). El jugador
  recién aparece, lee la intro y pierde ~18 s más de control. **Hipótesis (sin medir)** para el punto 11 de Pendientes («el personaje
  principal aparece raro: el juego se detiene mucho rato»): el director arma a Arturo al cargar la sala (`encounter_director.gd:63` →
  `_build_actor`), y eso carga un GLB vinish, **instancia `ual_humanoid.glb` entero** y reasigna clips (`civilian_look.gd:142-163`) en
  el mismo cuadro, justo en la primera sala. Medir con el Redmi antes de culpar a nadie.
- `actors/shared/gesture_rig.gd` tiene **406 líneas** (la regla del proyecto es ~300). No es urgente, pero la etapa C2 no debe hacerlo crecer.
- `CLAUDE.md` dice que ChatGPT hace «solo textos de tienda y revisión del habla, **nunca código**». El encargo P24 le pide programar.
  **Chris decide** (ver §7). Si se mantiene la regla, las etapas C0–C2 van a un agente Sonnet y ChatGPT solo hace las imágenes 2D.

---

## 3. Qué haría falta en nuestro motor para cortes y primeros planos

### 3.1 Cómo funcionan hoy los fondos (lo que manda en todo lo demás)

- `systems/prerendered_background.gd` instala, por sala, una «foto» por cámara: `assets/backgrounds/<sala>/<Zona>.png`
  (`:51-55`). Cada cuadro mira cuál es la cámara activa y **usa el nombre del nodo padre de la cámara** para buscar su imagen (`:80-92`).
- Si la cámara activa **no tiene imagen** (por ejemplo una cámara de cine nueva), la sala **vuelve al render en vivo**
  (`_set_projecting(false)`, `:86-89`, `:95-100`): devuelve los materiales a toda la geometría, **vuelve a encender las sombras** de las
  luces (`:144-146`) y restaura el ambiente. Al volver a una cámara con imagen, recorre otra vez toda la geometría (`:101-104`, `:155-167`).
- **Consecuencias:**
  1. Un primer plano con una cámara nueva muestra la sala **en vivo**: sin el detalle que solo existe en el fondo pintado (sillas, máquinas,
     cajas: `room.gd:95-119` lo usa solo para choques) y con otro color e iluminación. Se nota el cambio.
  2. **Cada corte** a una cámara sin imagen y de vuelta hace ese recorrido completo y prende y apaga sombras. Costo **no medido** en el
     teléfono; en una escena con 8–10 cortes es un riesgo claro de tirones (Chris ya reporta tirones, Pendientes §1).
  3. **Cortar entre cámaras que sí tienen imagen solo cambia la textura** (`:90-92`): barato.
- Esto pasa en el modo «Moderno». En «Retro» la sala siempre está en vivo y los primeros planos no tienen ese problema.
- El acercamiento al cadáver (`levels/kit/interact/corpse_loot.gd:74-101`) **ya hace esto**: crea una `Camera3D`, se acerca, y la sala pasa al
  render en vivo durante el plano. Es el único antecedente en el juego. Funciona porque es un objeto quieto, con efectos, viñeta y polvo
  que tapan el cambio (`corpse_closeup_fx.gd`).

### 3.2 Tres maneras de tener «cortes de cámara», de menor a mayor costo

**A. Cortar entre las cámaras que ya existen en la sala (sin re-render, sin assets).** Cada sala tiene varias `CameraZone` con su imagen.
El director puede hacer `make_current()` sobre la cámara de otra zona aunque Isabella no esté en esa zona, y el fondo cambia solo.
Cálculo de encuadre (cabeza a 1,6 m; x e y de −1 a 1; las franjas tapan |y| > 0,76; **a verificar con captura**):

| Sala | Cámara | Persona (cabeza) | Isabella (cabeza) | Sirve como |
|---|---|---|---|---|
| andén | **Cam4** (la de hoy) | (−0,45; 0,28) a 4,6 m | (0,02; 0,31) a 4,4 m | plano general de dos |
| andén | **Cam1** | (0,83; 0,13) a 3,7 m (borde; a 20:9 0,66) | (0,40; −0,17) a 2,1 m | plano más cerrado, Isabella en primer término |
| oficina | Cam1 (la de hoy) | (−0,35; 0,24) a 5,8 m | (−0,49; 0,29) a 7,4 m | plano general |
| oficina | **Cam2** (desde el oeste) | **(0,24; 0,04) a 2,4 m**, pies fuera de cuadro | fuera de cuadro, detrás | **contraplano: plano medio de Hernán** |
| casa de cambios | Cam1 | (0,01; 0,16) a 2,7 m | (−0,19; 0,32) a 4,3 m | plano de dos, ella al centro |
| casa de cambios | Cam3 | (0,25; 0,20) a 2,2 m | (0,17; 0,50) a 4,0 m | plano medio de ella |
| casa de cambios | **Cam4** (desde el oeste) | (−0,01; 0,27) a 2,6 m | fuera de cuadro (1,5 m, abajo a la derecha) | **contraplano de ella** |

Con A ya hay **cortes reales con fondo pintado**, estilo RE, y costo casi cero. Lo que **no** da: primeros planos de cara (lo más cerca es
~2,2 m, cabeza de ~60 px) ni un contraplano de Isabella en las tres salas.

**B. Primeros planos en vivo con «placa» de fondo (sin re-render).** Una `Camera3D` de cine propia (una sola por escena, se reutiliza en cada
corte), lente larga (FOV vertical 14–30°), y:
- Los personajes (persona, Isabella, Leo) se pasan a una **capa visual propia** durante la escena, y la cámara de cine dibuja **solo esa capa**
  (`cull_mask`). Hoy no se usa ninguna capa visual en el proyecto (búsqueda de `layers`/`cull_mask` sin resultados), así que no choca con nada.
- Detrás va una **placa 2D**: un recorte del PNG de la cámara de la sala, centrado donde cae la cabeza del personaje en esa cámara, ampliado
  y **desenfocado** (como el fondo de una lente larga), oscurecido y con viñeta. Los PNG se importan sin compresión de VRAM
  (`Cam4.png.import`: `compress/mode=1`, `vram_texture=false`, sin mipmaps), así que `get_image()` sirve y el desenfoque se puede hacer
  **una vez en la CPU al armar la escena** (achicar y volver a agrandar), sin costo por cuadro. Tiempo de preparación: **a medir** (objetivo < 30 ms en el Redmi).
- **Cambio mínimo en `systems/prerendered_background.gd`** (no está en la lista prohibida): que una cámara del grupo `cine_camera` **no** dispare
  `_set_projecting(false)` (unas 3 líneas al comienzo de `_check_camera`). Así el corte no recorre la geometría ni prende sombras.
- **Una luz de relleno** (`OmniLight3D` sin sombra) del lado de la cámara, solo durante los planos cerrados. En Compatibility, una luz más
  por objeto es aceptable; se borra al terminar.
- **Regla de encuadre:** los planos de cine nunca muestran el piso (plano medio, plano medio corto, primer plano, detalle). Los planos con pies
  van siempre en una cámara de la sala (A). Así nadie «flota» sobre la placa.
- **No se depende del desenfoque de profundidad del motor:** no confirmé que Compatibility lo tenga en 4.7. El desenfoque va hecho en la placa.

**C. Ángulos de cine prerenderizados (re-render).** Agregar a `tools/prerender` cámaras extra por escena (p. ej. `Cine_Arturo_A`) con su PNG,
como RE. Es la mejor calidad, pero **re-renderiza fondos**: hoy está fuera del alcance (regla del encargo) y lo tendría que hacer Claude con el
pipeline de prerender. `CLAUDE.md` ya prevé un re-render después de S3; **se podría sumar ahí** si Chris lo aprueba (decisión D).

**Recomendación:** **A ahora** (C1), **B después de tener caras** (C2), **C solo si Chris lo pide** cuando llegue el re-render.

### 3.3 Escenificación: descubrir en vez de hacer entrar, y salir con un corte

Con cortes se acaban dos problemas de la versión actual:
- **Descubrimiento (como Dario):** la persona **ya está** en la sala cuando Isabella llega, de espaldas y haciendo algo con sentido. Arturo, de
  pie mirando hacia el túnel de la vía norte con su maletín. Hernán, de espaldas junto al escritorio mirando la foto. La muchacha, **agachada**
  y escondida (el clip `Crouch_Idle` ya está en `ual_humanoid.glb`). Al sentir a Isabella se da vuelta: ese es «el momento».
  Ya no hace falta ninguna puerta fuera de cámara para entrar.
- **Salida con corte:** la persona termina su gesto y se da vuelta. **Corte a Isabella** (plano cerrado). Se oyen sus pasos alejarse y la
  puerta. Mientras dura ese plano, la persona se oculta y se libera. **Corte a la cámara de la sala:** ya no está. Es el truco de montaje más
  viejo del cine, y no necesita recorridos de salida fuera de cámara.
- En C1 (sin primeros planos) no siempre hay un plano de Isabella sin la persona; ahí la salida queda **como hoy** (recorrido validado por
  las pruebas). En C2 la salida usa el corte.
- **Es una decisión de dirección** (cambia la puesta en escena, no los textos): la decide Chris (§7, decisión 2).

### 3.4 Lo que se restaura siempre (al terminar o al abortar)

Lo de hoy (`scene_lock.gd`: controles, inmunidad, enemigos, HUD, stick, «diálogo abierto»; franjas; títere y rig de Isabella) **más**:
la cámara activa vuelve a la de la sala (`Room.get_active_camera()`, o `camera_at_start` si no hay); la cámara de cine, la placa y la luz se
borran; las capas visuales de los modelos vuelven a su valor; el gancho de `prerendered_background.gd` se suelta (contador, idempotente);
la persona se oculta y se libera; la sala no emitió `camera_changed` durante la escena.

### 3.5 Límites de rendimiento (Android, Compatibility)

| Cosa | Costo | Regla |
|---|---|---|
| Corte entre cámaras con imagen (A) | cambia un parámetro de shader | libre |
| Corte a cámara de cine sin gancho | recorre toda la geometría y prende sombras | **prohibido**: siempre con el gancho |
| Cámara de cine | una sola por escena, se mueve en cada corte | no crear una por corte |
| Placa desenfocada | una vez por plano al armar la escena (CPU) | nada por cuadro; medir en el teléfono |
| Luz de relleno | 1 `OmniLight3D` sin sombra | solo en planos cerrados |
| Modelos humanos nuevos | ≤ 15 000 triángulos, textura de cara ≥ 512 px | solo 2–3 personajes en pantalla |
| Carga del modelo | hoy en `_ready` de la sala | **medir**; hornear la biblioteca a `.res` si pasa de 100 ms |

---

## 4. Modelos humanos: qué hace falta, de dónde y quién

### 4.1 Requisitos (verificables)

1. **Licencia:** CC0, CC BY (con crédito en `CREDITS.md`) o términos de Mixamo para juegos (como Cony). **Nada** con «no comercial»,
   «editorial» ni «solo personal». Cada modelo con su `LICENSE.txt` en su carpeta (`docs/ASSETS.md`).
2. **Esqueleto compatible con `GestureRig`:** humanoide de Godot mediante un `BoneMap`, con al menos `Hips, Spine, Chest, Neck, Head,
   Left/RightShoulder, Left/RightUpperArm, Left/RightLowerArm, Left/RightHand` (`actors/shared/gesture_rig.gd:14-16`). Ya tenemos
   `assets/characters/bone_maps/ual_bone_map.tres` (Ignacia) y `mixamo_bone_map.tres` (Cony, vinish). **Preferido: esqueleto UAL** (el de
   Unreal, 65 huesos, el mismo de `ual_humanoid.glb`): los clips sirven sin retarget de zombi. Pose de reposo en T (el rig lo supone,
   comentario de `gesture_rig.gd:7-8`); si es en A, verificar con captura.
3. **Cara de persona viva:** textura con rasgos pintados (cejas, labios, sombras), ojos con iris, **≥ 512 px solo para la cabeza** (o un atlas de
   1024). Pelo con *alpha scissor* (el *alpha blend* da problemas de orden en Compatibility).
4. **Sin rostro animado no pasa nada:** el esqueleto UAL no tiene mandíbula, párpados ni formas de expresión. No se pide sincronía de labios
   (RE de PS1 tampoco la necesitaba para funcionar). Opcional y barato: **parpadeo** cambiando la textura de los ojos durante 0,12 s.
5. **Ropa en la malla, con zapatos**, sin simulación de tela. Materiales `StandardMaterial3D`.
6. **Peso:** ≤ 15 000 triángulos (vinish 12–16 k vértices; UBC ~13 k triángulos según Quaternius). GLB de ~2 MB como Ignacia.
7. **Aspecto, según el guion:** **Arturo**, ~55 años, terno gris, camisa blanca, corbata, zapatos, maletín (ya existe la utilería).
   **Hernán**, ~45 años, chaqueta de trabajo gris verdosa (`oficina_jefe.py:111`), la foto en la mano. **La muchacha**, ~17 años,
   uniforme del Liceo de Buin (blusa blanca, falda azul marino, calcetas y zapatos escolares), mochila.

### 4.2 Fuentes posibles

| Fuente | Licencia | Esqueleto | Cara | Quién la convierte | Comentario |
|---|---|---|---|---|---|
| **Quaternius «Universal Base Characters»** (6 cuerpos: superhéroe, normal, adolescente; hombre y mujer; 20 peinados) | CC0 | humanoide «UAL», compatible con la Universal Animation Library | estilizada; **a ver de cerca** | **Claude**, con un `tools/build_civilians.gd` copiado del método de `tools/build_ignacia.gd` (ropa generada sobre el cuerpo, mismos huesos y pesos) | **Recomendada.** Es la base de Ignacia: mismo esqueleto, mismas animaciones. El cuerpo «adolescente» sirve para la muchacha. Las fuentes no están en el repo (`render_src/ignacia_src/`, fuera de git): hay que bajarlas otra vez. |
| Quaternius «Modular Character Outfits – Fantasy» | CC0 | el mismo | — | Claude | Ropa de fantasía: **no sirve** para un terno o un uniforme escolar. Solo como referencia. |
| **MakeHuman / MPFB2** (Blender) | modelos exportados CC0 (el programa es AGPL/GPL) | esqueleto «game engine» u otros; rig facial con huesos | más realista; expresiones posibles | Claude (Blender sin pantalla) | **Plan B** si las caras de Quaternius se ven de muñeco en primer plano. Más trabajo: mapa de huesos nuevo y prueba del rig. |
| Personajes de Mixamo | términos de Adobe para juegos | Mixamo (`mixamo_bone_map.tres`) | realistas | Chris tendría que bajarlos con **su cuenta de Adobe** | Chris no tiene PC. **No confirmé** que Mixamo se pueda usar bien desde un teléfono. Último recurso. |
| Los vinish actuales | CC BY 4.0 | Mixamo | de zombi | — | **No sirven** para vivos (ver §2.4). Quedan para los infectados. |

Fuentes: [Quaternius: Universal Base Characters](https://quaternius.com/packs/universalbasecharacters.html) ·
[itch.io](https://quaternius.itch.io/universal-base-characters) ·
[Quaternius: Modular Character Outfits – Fantasy](https://quaternius.com/packs/modularcharacteroutfitsfantasy.html) ·
[Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) ·
[MakeHuman: licencia](https://static.makehumancommunity.org/about/license.html) ·
[MPFB en extensions.blender.org](https://extensions.blender.org/add-ons/mpfb/).

**Nota:** `ual_humanoid.glb` del repo trae **17 clips** (medido en el GLB): Idle, Walk, Jog_Fwd, Sprint, Interact, PickUp_Table, Crouch_Idle,
Hit_Chest, Hit_Head, Death01, Pistol_* y A_TPose. **No trae clips de sentarse.** La UAL completa tiene más (sentarse, por ejemplo), pero
habría que bajarla e importarla de nuevo (trabajo de Claude, **a verificar** qué clips trae).

### 4.3 Qué puede y qué no puede hacer ChatGPT (sin rodeos)

| Puede | No puede |
|---|---|
| Programar en GDScript y Python **siguiendo el código real** y escribir pruebas | **Generar, riggear, pesar ni convertir modelos 3D** |
| Generar **imágenes 2D**: storyboard de cada escena, **hojas de personaje** (frente, perfil, ¾) para que Chris apruebe el aspecto, la **foto de la señora de Hernán** (abrigo rojo) como textura plana | **Ver el juego**: no puede juzgar encuadres, caras, brazos torcidos ni colores |
| Revisar el habla chilena de las acotaciones (no los textos, que van tal cual) | Garantizar que una imagen 2D calce con el UV de un modelo (una textura de cara pintada por ChatGPT **no** se puede aplicar sin la plantilla UV, y aun así es riesgoso) |
| Ejecutar las pruebas **solo si su entorno tiene Godot 4.7.2 y el repo**; si no, lanzar el CI a mano en su rama | Afirmar que algo «se ve bien» o «pasa las pruebas» sin haberlo ejecutado (ya pasó: ver §6 del encargo) |

**Requiere a Chris:** aprobar el aspecto de los tres (con las hojas de personaje de ChatGPT o capturas de Claude), las decisiones de §7, y la
prueba en el teléfono. **Requiere a Claude:** bajar y armar los modelos, capturas con xvfb (`tools/capture_encounter.gd`), mediciones y,
si se aprueba, el re-render (C).

---

## 5. Riesgos

| Riesgo | Prob. | Mitigación |
|---|---|---|
| Primeros planos con los modelos de hoy se ven peor que el plano general | **Alta** | C2 queda **apagado** (dato por escena) hasta que M1 esté aprobado por Chris. |
| La placa desenfocada se nota «falsa» (el recorte no calza con la dirección de la cámara) | Media | Lente larga + desenfoque fuerte + oscurecer; planos ≤ 2,5 s; captura obligatoria; plan C si no convence. |
| Cortes que prenden y apagan el render en vivo (tirones) | Media | Gancho en `prerendered_background.gd` + prueba de que el estado de proyección no cambia durante la escena. |
| La sala corta de cámara sola (zonas) durante un plano de cine | Baja | Isabella solo camina en planos de la sala; prueba: `Room.camera_changed` no se emite durante la escena. |
| La escena se hace larga (subtítulos legibles + planos): ~25 s | Media | Decisión 3 (tocar para adelantar la línea). Dirección de Chris: juego rápido. |
| Isabella sin pistola en «¡No dispare!» (el arma se oculta al bloquear: `PLAN_ENCUENTROS.md` §B4) | Media | Investigar sin tocar `player.gd` ni combate; si no se puede, encuadrar a Isabella de pecho arriba y anotarlo. |
| Quaternius de cerca parece maniquí | Media | Hoja de personaje y captura antes de integrar; plan B MakeHuman. |
| Modelos nuevos rompen el `GestureRig` (ejes, pose A) | Media | Hoja de contacto con `tools/capture_gestures.gd` en cada modelo. |
| ChatGPT afirma cosas sin ejecutar | Alta (histórico) | El encargo exige la salida literal de `run_tests.sh` o del CI y la regla «no afirmo lo que no corrí». Claude vuelve a correr todo antes de fusionar. |
| Contradicción con `CLAUDE.md` (ChatGPT nunca código) | Segura | Decisión 6 de Chris. |

---

## 6. Etapas, con criterios de aceptación verificables

Regla común: `GODOT=<ruta> ./tools/run_tests.sh` termina en **EXIT 0** y **sin «SCRIPT ERROR»**; salas solo por `tools/level_gen/*.py` y
regenerar; nada en `.godot/`; no se toca `actors/player/player.gd`, `assets/backgrounds/`, `tools/prerender/`; nada en `main`.

| Etapa | Qué | Quién | Aceptación (todo comprobable) |
|---|---|---|---|
| **C0 — Subtítulos legibles** | Tiempos por regla (14 car/s + 0,6 s, mín. 1,4 s) en los 3 `.py`; pausa sin texto para «…»; opcional «tocar = siguiente línea» (dato `tap_advance`, apagado hasta que Chris decida) | ChatGPT o Sonnet | Prueba de datos: en **todo** `EncounterDirector` de todas las salas, `seconds[i] ≥ max(1,4; car/14 + 0,6)`; con `tap_advance = true` un toque adelanta solo tras 1,0 s de línea y nunca salta la escena; suites verdes. |
| **C1 — Cortes entre cámaras pintadas + descubrimiento** | Lista de planos por línea (`shots`), cámaras de la sala por nombre, cortes secos, la persona ya presente (`start_mode = "discovered"`), salida como hoy | ChatGPT o Sonnet; capturas de Claude | Cada plano usa una cámara que **existe** y tiene PNG; cabeza del que habla dentro de |x| < 0,8 y |y| < 0,7 a 16:9 **y** 20:9; número de cortes = lista; no se crea ninguna `Camera3D`; al terminar y al abortar en cada estado, la cámara activa = la de la sala y el estado de proyección = el previo; `Room.camera_changed` no se emite; capturas xvfb cada 0,5 s revisadas por Claude. |
| **M1 — Tres modelos humanos** | Hojas de personaje (ChatGPT, 2D) → aprobación de Chris → `tools/build_civilians.gd` (Claude) → `assets/characters/civilians/*.glb` + `LICENSE.txt` + `CREDITS.md` | Claude (modelos), ChatGPT (imágenes), Chris (aprueba) | Licencia CC0/CC BY registrada; ≤ 15 k triángulos; `GestureRig` encuentra los 13 huesos; hoja de contacto de gestos sin brazos torcidos; captura de cara a 1 m legible; Chris dice «sí» por escrito. |
| **C2 — Primeros planos en vivo** | Cámara de cine única, placa desenfocada, capa visual de personajes, luz de relleno, gancho en `prerendered_background.gd`, salida con corte | ChatGPT o Sonnet; capturas de Claude | Con `closeups = false` todo igual que C1 (prueba); con `true`: una sola `Camera3D` de cine; estado de proyección sin cambios durante toda la escena; placas preparadas solo en ARMING; capas, luz, placa y cámara restauradas al terminar y al abortar en cada estado; prueba de 20 escenas seguidas sin nodos sobrantes; tiempo de armado medido en el Redmi < 30 ms (Claude/Chris). |
| **D — Ángulos de cine prerenderizados** (opcional) | Cámaras `Cine_*` en el re-render ya planificado | Claude | Solo si Chris lo pide. |

---

## 7. Lo que decide Chris (con mi recomendación)

1. **¿Se reabre «sin plano extra de cámara»?** Recomiendo **sí**: cortes entre las cámaras ya pintadas (C1) ahora, y primeros planos (C2)
   cuando haya caras nuevas.
2. **¿La persona ya está en la sala (la «descubres», como Dario) o entra por una puerta?** Recomiendo **descubrir**: Arturo mirando la
   vía, Hernán de espaldas con la foto, la muchacha escondida y agachada. Sale con un corte a Isabella mientras suena la puerta.
3. **Subtítulos:** con tiempos legibles cada escena dura ~25 s. ¿Se puede **tocar para pasar a la línea siguiente** (sin saltar la escena)?
   Recomiendo **sí** (juego rápido; nunca se pierde una línea porque cada una dura al menos 1 s).
4. **Modelos:** ¿base Quaternius (como Ignacia) o se busca algo más realista (MakeHuman)? Recomiendo **Quaternius** primero, con una hoja de
   personaje para aprobar. **Pregunta útil:** ¿Ignacia se ve bien en tu teléfono? Arturo, Hernán y la muchacha quedarían con ese nivel.
5. **Arturo al empezar el juego:** hoy aparece apenas termina la intro (pierdes ~20 s de control al empezar). ¿Lo dejamos ahí o lo movemos a
   cuando Isabella se acerque al andén, tras unos segundos de juego (sigue antes de la pistola)? Recomiendo **moverlo**.
6. **¿ChatGPT programa?** `CLAUDE.md` dice que no. Si dices que sí, P24 va tal cual y Claude revisa y corre todo antes de fusionar. Si dices
   que no, ChatGPT solo hace las imágenes 2D (tarea T1 del encargo) y el código lo hace un agente Sonnet con el mismo documento.
7. **Ángulos de cine prerenderizados (D)** cuando se re-rendericen los fondos: ¿sí o no? Recomiendo decidirlo después de ver C1 y C2 en el teléfono.

---

## 8. Notas de avance

(Los agentes que trabajen en C0–C2 o M1 anotan aquí: qué hicieron, valores medidos, desvíos y qué falta.)
