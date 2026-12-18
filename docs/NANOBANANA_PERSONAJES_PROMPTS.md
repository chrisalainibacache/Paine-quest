# Nano Banana: hojas de personaje (Isabella, Arturo, Hernán, la muchacha) y 1 video de 10 s

Preparado por Claude el 16-12-2026. Para **Chris**: aquí están los prompts listos para pegar en Nano Banana (imágenes) y en tu generador de video
(1 video de 10 s por día como máximo). Los prompts van **en inglés** (funcionan mejor); la guía va en español.
Qué hará Claude con esto: usar las hojas como **referencia de aspecto** para armar los modelos 3D nuevos (base Quaternius CC0, igual que Ignacia;
decisión 4 de `docs/ANALISIS_ESCENAS_CINE.md` §7). **Las imágenes no entran tal cual al juego** (una cara pintada no calza con un modelo sin su plantilla UV);
sirven para que tú apruebes el aspecto y para que Claude lo copie.

Todo lo físico sale de `docs/GUION_MEJORADO.md` (biblia de voz §B y escenas §E) y de los colores que ya usa el código
(`tools/level_gen/platform.py:180-200`, `oficina_jefe.py:110-131`, `switch_house.py:48-66`, `levels/kit/civilian_look.gd:13-17`). Lo que **no** está en el guion
ni en el código y lo puse yo (edad exacta, pelo, barba, contextura) lo marco con **[propuesta]**: si no te gusta, cámbialo en el prompt, pero cámbialo
**en las tres imágenes de ese personaje** para que no se pierda la consistencia.

---

## 1. Guía rápida en español

### 1.1 Qué pedir y en qué orden
Para **cada** personaje (Arturo → Hernán → la muchacha), 3 imágenes. Hazlas **en el mismo chat** y en este orden:

1. **Hoja de cuerpo entero** (frente, ¾, perfil, espalda en una sola imagen apaisada). Prompt A.
2. **Hoja de cara y manos** (frente, ¾, perfil, y las dos manos). **Adjunta la imagen 1** y pega el prompt B: así la cara es la misma.
3. **Ropa y accesorios** (detalle de cada prenda, zapatos, maletín/foto/mochila). **Adjunta la imagen 1** y pega el prompt C.

Después (opcional pero útil): **la foto de la señora de Hernán** (prompt D, adjunta la hoja de Hernán) y **el video** (§5).

### 1.2 Cómo conseguir consistencia (lo más difícil)
- **Siempre pega primero el bloque de estilo** (§2.1) y luego el prompt del personaje. Así los tres personajes se ven del mismo mundo.
- **Siempre adjunta la imagen anterior del mismo personaje** cuando pidas otra vista. Escribe: «Use the attached image as the identity reference: same face, same hair,
  same clothes, same colors.» No describas la cara otra vez con palabras distintas: copia y pega el mismo texto de identidad (§3.x «IDENTIDAD»).
- Si Nano Banana cambia algo, **no** empieces de cero: pídelo como edición («Keep everything the same, but make the tie dark red instead of black»).
- Si una hoja sale con 3 vistas en vez de 4, pide las que faltan por separado («Now only the back view, same character, same lighting») y júntalas tú.
- Revisa estos puntos antes de aprobar una imagen: ¿mismas proporciones en todas las vistas? ¿ropa idéntica? ¿manos con 5 dedos? ¿sin texto ni logos?
  ¿fondo gris liso sin sombras fuertes?

### 1.3 Qué NO debe aparecer (ya va en cada prompt, pero revísalo)
Texto, letras, logos, marcas de agua, números, escudos con letras en el uniforme, otras personas, armas, sangre o heridas, zombis, cadenas de ropa de marca,
parecidos con personas reales o famosas, poses de modelo/fotografía de moda, maquillaje glamoroso, fondos con escenario, sombras duras, colores brillantes saturados.

### 1.4 La muchacha es una menor
Es una estudiante de unos 17 años. El prompt la pide **sobria, con ropa completa, sin glamour y sin pose sugerente**. Si la herramienta la rechaza o la cambia
(por ejemplo, la hace parecer adulta), dímelo y la cambiamos a un estilo más ilustrado: **no intentes engañar a la herramienta**.

### 1.5 Para qué sirve cada vista
- **Frente y espalda**: Claude las usa para el modelo y la textura de la ropa.
- **¾ y perfil**: proporciones (cabeza, cuello, espalda, mochila).
- **Cara frente/¾/perfil**: aspecto de la cara que se parece a la cara base del modelo (cejas, nariz, boca, pelo).
- **Manos**: la foto de Hernán, el maletín de Arturo, la mochila de la muchacha.
- **Ropa**: colores exactos y qué lleva cada uno (se copian como colores del material).

---

## 2. Bloques comunes (pégalos tal cual al inicio de cada prompt)

### 2.1 Bloque de estilo (en inglés)

```
STYLE: realistic-but-stylized video game character concept art, grounded survival-horror tone, inspired by late-1990s PlayStation-era horror games but
rendered with modern clarity. Muted, desaturated, slightly gritty palette. Believable everyday Chilean clothing and faces (Paine, Chile, a rural
town south of Santiago). Soft even studio lighting, neutral mid-gray seamless background (#8a8a8a), no cast shadows on the background, no gradients.
Clean readable shapes and fabric folds, so a 3D artist can model from it. Natural proportions (about 7.5 heads tall), no exaggerated anatomy.
Full character sheet look: orthographic-style views, same scale and same ground line in every view. No text, no letters, no numbers, no logos,
no watermark, no captions, no UI, no extra people, no weapons, no blood, no wounds, no fantasy elements, no glamour makeup, no dramatic pose.
```

### 2.2 Bloque de pose para los modelos 3D (en inglés)

```
POSE: standing straight, relaxed A-pose (arms slightly away from the body, about 25 degrees, palms toward the thighs, fingers relaxed and slightly curved),
feet shoulder-width apart, head level, neutral calm expression (mouth closed), eyes open and looking straight ahead (front and back views) or horizontally (side views).
```

### 2.3 Qué NO debe aparecer (en inglés, para pegar al final de cualquier prompt)

```
AVOID: text of any kind, logos or brand names, watermark, signature, caption, numbers, school crests with letters, other characters, background scenery,
props that are not listed, hard shadows, motion blur, extreme close-up distortion, fisheye, fashion-photo posing, glamorous styling, plastic skin,
cartoon or anime style, chibi proportions, nudity, blood, injuries, weapons, zombies, any resemblance to a real or famous person.
```

---

## 2b. ISABELLA — la protagonista (identidad real del juego)

**Por qué existe esta sección:** el primer video de la muchacha (§5) mostró a una mujer genérica que **no era Isabella**, porque el prompt la describía solo como
«young woman, dark hair, dark tactical clothes». **Isabella del juego NO tiene pelo oscuro ni ropa táctica negra**: es una mujer joven de pelo **rojo oscuro** con
**capucha negra**, túnica verde oliva y faja roja. Los datos de abajo salen del modelo real (`actors/player/player.tscn` -> `assets/characters/cony/cony.glb`,
modelo Mixamo «Erika Archer» al que `tools/strip_quiver.gd` le quitó carcaj, flechas y correa, ver `docs/GDD.md`) y de las capturas
`docs/capturas_escenas/isabella_*.png` (hechas con `tools/capture_isabella.gd`, luz de estudio, 1280x720). Los colores hex son **aproximados**, medidos en esas capturas con luz neutra.
Lo que no está en el juego va marcado **[propuesta]**.

### 2b.1 Ficha (qué es real y qué no)
| Rasgo | Valor | Origen |
|---|---|---|
| Pelo | **rojo oscuro / borgoña** (~#5a0a0a), corto, flequillo largo **cayendo de lado sobre la frente**, un mechón más largo tras una oreja; casi todo queda bajo la capucha | modelo |
| Capucha | **siempre puesta**: negra (~#0d0a0e), con borde interior verde oliva/mostaza (~#7a6a20) en dentadura de hojas sobre la frente | modelo |
| Cara | piel clara cálida (~#e3b59c), ojos claros verdosos con párpados algo caídos, nariz recta, labios rosados cerrados, expresión seria y cansada; sin maquillaje llamativo | modelo |
| Cuello / hombros | alto cuello vuelto gris-verdoso (~#4a4a3e) con relieve de bandas; **esclavina/hombreras negras** con remaches grises y una pequeña hebilla a la izquierda | modelo |
| Torso | túnica corta de manga corta, **verde oliva apagado** (~#4a4636) con bordes gris-azulados; llega a media cadera | modelo |
| Cintura | **cinturón ancho negro** con **placa/peto dorado-mostaza** (~#7a6428) al frente y **faja roja oscura** (~#7a0f10) anudada, con una cola larga colgando por el lado izquierdo | modelo |
| Brazos | **muñequeras negras** con tela verde-gris debajo, largas (cubren antebrazo); manos desnudas | modelo |
| Piernas | pantalón **negro** holgado hasta las rodillas, **correa marrón con hebilla** en el muslo derecho; **vendas gris-beige** (~#8a8470) en las pantorrillas | modelo |
| Botas | negras, con borde superior mostaza, **tiras marrones cruzadas** y suela con puntera abierta tipo sandalia (~#3a2a14) | modelo |
| Mochila / carcaj / arco | **ninguno visible** (carcaj, flechas y correa se quitaron del modelo). El guion dice que la mochila de Isabella lleva el collar de Leo en el cap. 2: en el modelo no se ve mochila | modelo / `docs/GUION_FINAL.md` |
| Arma | en juego sostiene una **pistola** (y otras armas) en la mano derecha al apuntar; en reposo, manos vacías | `actors/player/held_weapon.tscn` |
| Edad aparente | mujer joven adulta, **~27 años** **[propuesta]** | no fijada |
| Complexión / altura | esbelta, atlética, hombros angostos, ~**1,68 m** **[propuesta]** | no fijada |
| Leo | **no la lleva en brazos**: Leo (gata gris pequeña) camina **a su lado / a sus pies** y la sigue; solo cuando Isabella se queda quieta guía a la pista | `docs/GDD.md` (Leo) |
| Postura | de pie, peso parejo, puños sueltos algo cerrados, mirada al frente con gesto serio | animación Idle |

### 2b.2 IDENTIDAD de Isabella (en inglés, pegar SIEMPRE igual)

```
IDENTITY ISABELLA: a slim, athletic young woman, about 27 years old, about 1.68 m tall, fair warm skin, light greenish eyes with slightly heavy lids, straight nose, closed pink lips,
a serious tired expression, no glamour makeup. Short dark-red (burgundy, about #5a0a0a) hair with a long side-swept fringe falling across her forehead, and one longer lock behind one ear.
She ALWAYS wears a black hood up (about #0d0a0e) with an olive-mustard leaf-shaped trim (about #7a6a20) over the forehead, a tall grey-green high collar (about #4a4a3e),
and a black shoulder cape with small grey rivets. A short-sleeved muted olive-green tunic (about #4a4636) with blue-grey hems, ending at mid-hip.
A wide black belt with a mustard-gold front plate (about #7a6428) and a dark-red sash (about #7a0f10) knotted at the front with one long tail hanging on her left side.
Long black fabric bracers with grey-green cloth under them on both forearms, bare hands. Loose black knee-length trousers, a brown strap with a small buckle on her right thigh,
grey-beige bandage wraps (about #8a8470) on both calves, and black ankle boots with a mustard top edge, crossed brown straps and open toes. No quiver, no bow, no arrows, no backpack, no jewelry.
```

### 2b.3 Prompt A de Isabella (hoja de personaje con las capturas del juego como referencia)

**Adjunta, en este orden:** (1) `isabella_frente.png`, (2) `isabella_tres_cuartos.png`, (3) `isabella_perfil.png`, (4) `isabella_espalda.png`, (5) `isabella_cara.png`
(todas en `docs/capturas_escenas/`; si la herramienta admite pocas imágenes, usa 1, 5 y 4). Pega: bloque de estilo §2.1 + pose §2.2 + esto
(las capturas son un modelo 3D del juego: la herramienta debe **copiar el diseño, no el aspecto de «render 3D»**):

```
[paste STYLE block 2.1 + POSE block 2.2]
The attached images are screenshots of the 3D game model of ISABELLA from five angles (front, three-quarter, profile, back, face close-up). Keep the exact face, hair, outfit and colors of the attached references:
same dark-red side-swept fringe, same black hood with olive-mustard trim, same olive tunic, same red sash and gold belt plate, same bracers, trousers, calf wraps and boots. Do not redesign anything, do not add or remove any item.
Draw her as a realistic-but-stylized concept art character (not a 3D render), keeping the same proportions.
Character turnaround sheet of ISABELLA, 4 full-body views side by side on one wide image (16:9): front, three-quarter front-left, left profile, back.
Same height and same ground line for all views, boots fully visible, whole body inside the frame with margin. Exactly one Isabella per view, hands empty. Equal lighting in all views.
[paste ISABELLA IDENTITY here]
[paste AVOID block here]
```

Guarda el resultado como **`isabella_A_cuerpo.png`**. (Cuando ya tengas la hoja A, pide la cara y las manos igual que en los otros personajes: adjunta la hoja A y pega el prompt B del §3.1 cambiando el nombre.)
**Nota:** el bloque de estilo 2.1 dice «no weapons» y «neutral mid-gray background»: correcto para la hoja. Isabella en la hoja va **sin arma**.

---

## 3. Los tres personajes

Cada uno tiene: ficha (de dónde sale cada dato), **IDENTIDAD** (un párrafo para copiar y pegar siempre igual) y tres prompts A, B y C.
Los colores en hexadecimal son la aproximación de los colores que ya usa el juego (el código los guarda en 0–1; entre paréntesis el valor).

### 3.1 ARTURO — el padre del andén

**Ficha.**
- Guion (`GUION_MEJORADO.md` §B y §E1): «Oficinista, terno, **educado hasta el absurdo**. La cortesía es su negación: sale a caminar por la vía de noche como quien va a la oficina.»
  Dice «señorita», «perdone». Se arregla la corbata. Lleva un **maletín** (también en su cadáver, `track_north.py:102-104`: «boca abajo entre los durmientes… aprieta un maletín»).
  Busca a su hija, que **estudia en Buin**.
- Código: terno gris `(0.40, 0.40, 0.43)` ≈ **#666870**; camisa blanca `(0.90, 0.90, 0.86)` ≈ **#E6E6DB**; corbata granate `(0.35, 0.08, 0.10)` ≈ **#591419**; solapas `(0.30, 0.30, 0.33)` ≈ #4D4D54;
  zapatos y cinturón de cuero oscuro `(0.16, 0.10, 0.07)` ≈ **#291A12**; maletín café `(0.22, 0.13, 0.08)` ≈ **#382114** (caja de ~0,42 × 0,30 m, se lleva en la **mano derecha**).
- **[propuesta]**: unos 55 años, algo robusto, pelo corto canoso, afeitado, lentes redondos delgados. Terno gastado y usado (brillo en los codos, un poco arrugado) pero **limpio y bien planchado**: es
  un hombre que se viste con dignidad. Maletín de cuero algo gastado, sin logos. Cara cansada, de no haber dormido; ojos amables.
- Es el **padre de la muchacha**: sus cejas y su nariz deberían parecerse a las de ella (parecido familiar sutil, ver §3.3).

**IDENTIDAD (copiar tal cual):**

```
ARTURO: a Chilean man of about 55, office worker, slightly heavy-set but upright, around 1.75 m tall. Short gray-white hair neatly combed to the side, clean-shaven,
tired kind eyes with dark circles, thin round metal-framed glasses, thick eyebrows, straight medium nose, soft jaw. Wears a worn but clean and well-pressed
medium-gray two-piece suit (#666870) with darker gray lapels (#4D4D54), an off-white dress shirt (#E6E6DB) buttoned to the collar, a dark red (burgundy) tie (#591419) correctly knotted,
a thin dark brown leather belt, dark gray dress socks and dark brown leather lace-up dress shoes (#291A12). Carries a plain scuffed brown leather briefcase (#382114,
about 42 cm wide, 30 cm tall, no logos, one handle) in his right hand. No coat, no hat. Polite, dignified, exhausted bearing.
```

**Prompt A (hoja de cuerpo entero).** Pega: bloque 2.1 + 2.2 + esto:

```
Character turnaround sheet of ARTURO (identity below), 4 full-body views side by side on one wide image (16:9): front, three-quarter front-left, left profile, back.
Same height and same ground line for all views, feet fully visible, whole body from head to shoes inside the frame with margin. In every view the briefcase is held in the
RIGHT hand, hanging down at his side (in the back view it is visible beyond the hand). Equal lighting in all views.
[paste ARTURO identity here]
[paste AVOID block here]
```

**Prompt B (cara y manos).** Adjunta la imagen A y pega:

```
Use the attached image as the strict identity reference: same man (Arturo), same face, same glasses, same hair, same clothes and colors.
Create a head-and-hands reference sheet on one wide image (16:9), neutral mid-gray background (#8a8a8a), soft even light:
LEFT: three head close-ups at the same scale, shoulders included: front, three-quarter, left profile. Neutral calm expression, mouth closed, slight tiredness.
RIGHT: a close-up of his two hands (backs and palms), one holding the brown leather briefcase handle, one empty and relaxed, with a thin plain metal wedding ring on the left hand.
Skin: natural, warm medium tone with visible pores and fine wrinkles at the eyes and forehead, no retouching, no plastic skin.
[paste AVOID block here]
```

**Prompt C (ropa y accesorios).** Adjunta la imagen A y pega:

```
Use the attached image as the strict identity reference (ARTURO). Create a clothing-and-accessories breakdown sheet on one wide image (16:9), neutral mid-gray background:
the jacket (front and back, lapel detail), the trousers (with a thin belt), the white shirt collar with the burgundy tie knot (close-up), the dress shoes (side and top view),
and the brown leather briefcase (front, side, and the handle/clasp close-up). Each item laid out cleanly, evenly lit, same colors as the reference. No text labels, no arrows.
[paste AVOID block here]
```

### 3.2 HERNÁN — el obrero de la foto

**Ficha.**
- Guion (`GUION_MEJORADO.md` §B y §E2): «Obrero, chaqueta de trabajo. **Urgente, obstinado**; habla en frases de trabajo. **Se aferra a una foto.**» Dice «mi señora», «al tiro».
  Busca a su señora: **abrigo rojo**, venía en el tren de las 6:30. Entra con las manos en alto («¡No dispare!») y la foto en la **mano derecha**; se la guarda en el **bolsillo del pecho**.
  Su cadáver (`derailed_train.py:77-79`): «Mordido en el cuello. En la mano, la foto: él y una mujer de abrigo rojo» (por eso en esta hoja **el cuello debe verse limpio y sin cuello alto**:
  después se le agrega la mordida en el juego).
- Código: chaqueta de trabajo gris verdosa `(0.28, 0.36, 0.25)` ≈ **#475C40**; pantalón de trabajo azul oscuro (denim) `(0.14, 0.18, 0.30)` ≈ **#242E4D**; botines o zapatos de seguridad oscuros.
  La foto: papel claro, `(0.82, 0.78, 0.68)` ≈ #D1C7AD, de unos 12 × 16 cm en el juego.
- **[propuesta]**: unos 45 años, delgado y fibroso (cuerpo de trabajo, no «bruto»: el modelo actual de zombi lo hacía enorme), barba de tres días, pelo oscuro corto algo despeinado con canas,
  manos curtidas. Chaqueta de trabajo cerrada con cierre, bolsillo en el pecho (a la izquierda del pecho), polera clara abajo. Un cinturón con hebilla simple. Mirada tensa, ojos de ojeras.

**IDENTIDAD (copiar tal cual):**

```
HERNAN: a Chilean working man of about 45, lean and wiry, around 1.72 m tall, weathered face with a three-day dark stubble beard, short dark messy hair with some gray at the temples,
deep-set tense eyes with dark circles, thick straight eyebrows, a slightly crooked nose, hard jaw, rough sun-worn skin. Wears a zip-up gray-green work jacket (#475C40) closed to
the collar, with a chest pocket on the wearer's left side and button cuffs, a light gray cotton T-shirt underneath (only visible at the neck), dark blue work trousers/denim (#242E4D)
with a plain dark leather belt, and worn dark brown work boots. His neck is clean and fully visible, no scarf. In his right hand he holds a small old color photograph (about 12 x 16 cm,
cream-white paper, white border, the picture side facing out). Strong calloused hands. Urgent, stubborn, tense bearing.
```

**Prompt A (hoja de cuerpo entero).**

```
[paste STYLE block 2.1 + POSE block 2.2]
Character turnaround sheet of HERNAN (identity below), 4 full-body views side by side on one wide image (16:9): front, three-quarter front-left, left profile, back.
Same height and same ground line for all views, boots fully visible, whole body inside the frame with margin. In every view the small photograph is held in the RIGHT hand at hip height
(in the back view it is hidden by the hand). Equal lighting in all views.
[paste HERNAN identity here]
[paste AVOID block here]
```

**Prompt B (cara y manos).** Adjunta la imagen A:

```
Use the attached image as the strict identity reference: same man (Hernan), same face, same stubble, same hair, same clothes and colors.
Create a head-and-hands reference sheet on one wide image (16:9), neutral mid-gray background (#8a8a8a), soft even light:
LEFT: three head close-ups at the same scale, shoulders and collar included: front, three-quarter, left profile. Tense, tired, determined expression, mouth closed, neck clean and visible.
RIGHT: a close-up of both hands: the right hand holding the small old photograph (picture side visible but blurred and unreadable, no identifiable faces), the left hand open and calloused, a plain wedding ring on the left hand.
Natural skin with pores, scars on the knuckles, no retouching, no plastic skin.
[paste AVOID block here]
```

**Prompt C (ropa y accesorios).** Adjunta la imagen A:

```
Use the attached image as the strict identity reference (HERNAN). Create a clothing breakdown sheet on one wide image (16:9), neutral mid-gray background:
the gray-green zip work jacket (front and back, chest pocket close-up, cuff detail), the light gray T-shirt, the dark blue work trousers with belt, the worn work boots (side and top),
and the small photograph (front and back, cream paper, white border, nothing readable). Each item clean, evenly lit, same colors as the reference. No text labels, no arrows.
[paste AVOID block here]
```

**Prompt D (la foto de su señora; opcional, va al juego como una imagen plana).** Adjunta la hoja A de Hernán:

```
A small old color photograph on cream-white paper with a white border, slightly faded and creased, flat, seen straight on, about 4:5 portrait ratio (like 256 x 320 px), on a plain neutral gray background.
The picture shows HERNAN (use the attached reference sheet: same man, same face) standing next to his wife, both smiling tiredly, on a train platform in daylight, medium shot from the chest up.
His wife: a Chilean woman of about 40, shoulder-length dark hair, warm brown eyes, a bright red wool coat (the only strong color in the picture), natural unglamorous look. Soft faded colors like a 2000s print.
No text, no date stamp, no logos, no other people, not resembling any real or famous person.
```

### 3.3 LA MUCHACHA — hija de Arturo

**Ficha.**
- Guion (`GUION_MEJORADO.md` §E3 y decisión de Chris nº 1): es **la hija de Arturo** (SÍ), viene de **Buin** (estudiante: «uniforme del Liceo de Buin»), asustada pero entera, habla con
  chilenismos («¿Estái mordida?»). Lleva **mochila**; se la acomoda al final («adjust_strap»). Se la espera «agachada y escondida» en la escena nueva (`Crouch_Idle`). Arturo, al ver a Isabella,
  dice «¿Hija? No… Perdone. **Con esta luz, se parecen**»: la muchacha y **Isabella se parecen en silueta** (joven, pelo oscuro, misma talla), pero **no son iguales**.
- Código: blusa blanca `(0.88, 0.88, 0.90)` ≈ **#E0E0E6**; falda azul marino `(0.10, 0.12, 0.30)` ≈ **#1A1F4D**; mochila azul `(0.20, 0.26, 0.40)` ≈ **#334266** (caja de ~28 × 34 × 14 cm).
  En el modelo de hoy va **descalza** y con la falda rota: la hoja nueva debe llevar **calcetas y zapatos escolares** (no hay descalza).
- **[propuesta]**: unos 17 años, 1,62 m, delgada, pelo oscuro largo hasta los hombros, amarrado en cola de caballo baja (algo suelto por la huida), cejas gruesas y nariz como las de Arturo,
  ojos grandes, cara sin maquillaje, piel con cansancio y mugre leve en la cara. Uniforme: blusa blanca de manga larga con cuello simple, **corbata azul marino** suelta [propuesta], **falda azul marino
  plisada hasta la rodilla**, calcetas azul marino hasta la rodilla, zapatos negros escolares; un **polerón azul marino** liso amarrado a la cintura [propuesta]. Mochila azul grande con **dos correas**, sin logos.
  Muñequeras o relojes: no. Sin sangre ni mordidas.

**IDENTIDAD (copiar tal cual):**

```
MUCHACHA: a Chilean high-school girl of about 17, slim, around 1.62 m tall, plain unmade-up face with tired wide dark-brown eyes, thick straight eyebrows, a straight medium nose, soft jaw,
a little dirt on her cheek, dark brown shoulder-length hair tied in a loose low ponytail with some strands falling free. Wears a white long-sleeve school blouse (#E0E0E6) with a simple collar and a
loosened navy-blue school tie, a knee-length navy-blue pleated skirt (#1A1F4D), navy-blue knee-high socks, plain black school shoes, and a plain navy-blue sweatshirt tied around her waist.
She wears a large plain blue school backpack (#334266, about 28 x 34 x 14 cm, two shoulder straps, no logos). No jewelry, no makeup, nothing sexualized: modest, complete, practical clothing.
Scared but composed, alert posture, protective of her bag straps.
```

**Prompt A (hoja de cuerpo entero).**

```
[paste STYLE block 2.1 + POSE block 2.2]
Character turnaround sheet of MUCHACHA (identity below), 4 full-body views side by side on one wide image (16:9): front, three-quarter front-left, left profile, back.
Same height and same ground line for all views, shoes fully visible, whole body inside the frame with margin. In the front, three-quarter and side views she wears the backpack on both shoulders;
in the back view the backpack is fully visible with both straps. Equal lighting in all views.
[paste MUCHACHA identity here]
[paste AVOID block here]
```

**Prompt B (cara y manos).** Adjunta la imagen A:

```
Use the attached image as the strict identity reference: same girl (Muchacha), same face, same hair, same clothes and colors.
Create a head-and-hands reference sheet on one wide image (16:9), neutral mid-gray background (#8a8a8a), soft even light:
LEFT: three head close-ups at the same scale, shoulders and tie included: front, three-quarter, left profile. Scared but composed expression, mouth closed, slightly tense brow.
RIGHT: close-ups of both hands: one hand holding a backpack strap, one open hand with the index finger raised (counting gesture). Natural skin, small scratches, short clean nails, no nail polish.
She looks her age (17), natural and unglamorous.
[paste AVOID block here]
```

**Prompt C (ropa y accesorios).** Adjunta la imagen A:

```
Use the attached image as the strict identity reference (MUCHACHA). Create a clothing-and-accessories breakdown sheet on one wide image (16:9), neutral mid-gray background:
the white school blouse (front and back, collar detail), the navy tie, the navy pleated knee-length skirt, the navy knee socks, the black school shoes (side and top),
the navy sweatshirt, and the blue backpack (front, back, side, strap detail, no logos). Each item laid out cleanly, evenly lit, same colors as the reference. No text labels, no arrows, no school crest.
[paste AVOID block here]
```

---

## 4. Consistencia entre los tres (y con el juego)

- **Mismo estilo, misma escala:** como los tres se piden con el mismo bloque de estilo, quedan del mismo mundo. Tallas pedidas: Arturo 1,75 m, Hernán 1,72 m, la muchacha 1,62 m.
  Esas tallas son **[propuesta]** mía (el guion no las fija). Lo importante es que la muchacha quede **más baja que Arturo y Hernán** en las tres hojas.
- **Paleta común:** gris del terno, verde grisáceo de la chaqueta, blanco y azul marino de la muchacha: **sin colores saturados**. Las únicas notas de color fuertes del trío son la
  **corbata granate** de Arturo y el **abrigo rojo** de la señora de Hernán (en la foto): se repiten a propósito.
- **Parecido Arturo–muchacha:** las mismas cejas gruesas y la misma nariz recta. No más que eso (que se note sin ser gemelos).
- **Parecido muchacha–Isabella:** el guion lo usa («con esta luz, se parecen»): joven, pelo oscuro, talla parecida; la ropa es lo que las distingue. **No** copies la ropa de Isabella.
  Ojo: Isabella no es morena, es de **pelo rojo oscuro bajo capucha negra** (§2b); la muchacha es la de pelo oscuro. Siempre describe a Isabella con su bloque de identidad (§2b.2), nunca con «dark hair».
- **El mismo fondo gris (#8a8a8a)** en todas las hojas: sirve para recortarlas sin trabajo.
- **Nombres de archivo sugeridos** (los subes a donde tú me los pases): `arturo_A_cuerpo.png`, `arturo_B_cara_manos.png`, `arturo_C_ropa.png`, `hernan_A_cuerpo.png`, … `muchacha_C_ropa.png`, `hernan_D_foto.png`.

---

## 5. El video de 10 segundos (1 por día): recomendación y prompt

### 5.1 Qué escena y por qué

**Recomiendo la escena de la muchacha (E3, casa de cambios).** Razones:
1. Es la escena que el guion marca como la más fuerte (`GUION_MEJORADO.md` §E3: «★ la que más me gusta») y la que más se parece al «descubrimiento» de Dario Rosso:
   alguien **ya está ahí, escondido y agachado**, se da vuelta, se levanta de golpe, habla y se va por donde llegó.
2. Tiene **más acciones físicas legibles en 10 s** que las otras dos: agacharse/pararse, retroceder con las manos al frente, contar con el índice, acomodarse la correa de la mochila, mirar la puerta,
   la reacción callada de Isabella y de Leo. Eso es lo que más le sirve a Claude para afinar los gestos del modelo (`GestureRig`).
3. Es la que peor se ve hoy (la muchacha va **descalza**, de espaldas, con la falda rota: ver `docs/capturas_escenas/escena_muchacha_casa_de_cambios.png`), así que es donde más se gana.
4. Muestra **el silencio de Isabella** (la decisión moral del capítulo, sin texto): el plano de reacción es justo el tipo de corte que queremos en el juego.
5. La sala es **pequeña y simple** (una habitación, una luz): los generadores de video la repiten mejor y se parece a la sala real.

Alternativa si prefieres empezar por la primera escena que verá el jugador: **E1 (Arturo, andén)**; pero el andén es grande y de noche, y los generadores de video suelen perder la consistencia del terno.
Haz **primero la muchacha** y, si el resultado te sirve, otro día la de Arturo.

**Para qué sirve el video:** es una **referencia de dirección** (ritmo, ángulos de cámara, actuación, duración de los planos) que Claude compara con las capturas del juego. **No entra al juego.**

### 5.2 Qué adjuntar (capturas del juego y hojas)

Adjunta **en este orden** (si la herramienta admite pocas imágenes, usa las 1, 2 y 3; el orden importa: lo primero pesa más):
1. **`isabella_A_cuerpo.png`**: la hoja de Isabella que generas con el Prompt A de §2b.3 (así el video usa a la Isabella real). Si todavía no la tienes, adjunta
   `docs/capturas_escenas/isabella_frente.png` y `isabella_cara.png`.
2. **`muchacha_A_cuerpo.png`** (la hoja aprobada): la identidad de la muchacha.
3. **`docs/capturas_escenas/escena_muchacha_casa_de_cambios.png`**: la sala real, desde la cámara del juego (ladrillo, pizarra, escritorio, puerta, luz). Isabella y Leo (gata gris) se ven en cuadro, pero en pequeño: la identidad de Isabella la manda la imagen 1.
4. (Opcional) **`docs/capturas_escenas/escena_arturo_anden.png`** y **`escena_hernan_oficina_jefe.png`**: solo para que veas el «antes» y no los copies.

Las capturas de la sala están en `docs/capturas_escenas/` (1280x720, con las franjas negras de cine arriba y abajo; el subtítulo está en la franja de abajo: **dile al generador que ignore las franjas negras**).
Abre el archivo desde GitHub en tu teléfono y guárdalo; no necesitas PC.

**Problema del primer intento:** en el plano 1 del video salió **Isabella duplicada** (dos Isabellas en cuadro), y Isabella no se parecía a la del juego. Causas: el prompt solo decía
«young woman, dark hair», y el plano ancho no decía cuántas personas había. Arreglo en el prompt de abajo: bloque de identidad + «exactly one Isabella and exactly one girl in the frame, no one else».
Si aun así se duplica, genera el plano 1 aparte (5 s: planos 1-2) con la frase al inicio y al final del prompt.

### 5.3 Prompt del video (en inglés) — plano por plano

```
Use the attached screenshot as the exact room reference (a small brick-walled exchange office at night: wooden floor, a blackboard on the back wall, a green padded bench along the right wall,
a desk with an old radio on the left, a wooden door at the back, one warm tungsten lamp). Ignore the black letterbox bars and the subtitle text in the screenshot.
ATTACHMENTS, in this order: image 1 = character sheet of ISABELLA (the protagonist); image 2 = character sheet of the school girl; image 3 = the room screenshot.
Use image 1 for Isabella: keep the exact face, hair and outfit of the attached sheet, do not redesign her. Use image 2 for the school girl (same face, hair, white blouse, navy skirt, navy socks,
black school shoes, blue backpack). Isabella's small gray cat Leo is a plain solid-gray small cat.
CAST: exactly one Isabella and exactly one girl in the frame, plus exactly one cat. No other people, no duplicates, no reflections or twins of any character in any shot.

IDENTITY ISABELLA: a slim, athletic young woman, about 27, short dark-red (burgundy) hair with a long side-swept fringe across her forehead, ALWAYS wearing a black hood up with an olive-mustard trim, grey-green high collar,
black shoulder cape with grey rivets, short-sleeved muted olive-green tunic, wide black belt with a mustard-gold front plate and a dark-red sash knotted at the front with one long tail on her left, long black bracers on both forearms,
loose black knee-length trousers, grey-beige calf wraps, black boots with crossed brown straps. No quiver, no bow, no backpack. Hands empty.

STYLE: cinematic survival-horror, slow and tense, late-1990s PlayStation horror cutscene feel with modern image quality. Low-key warm lamp light against cold blue night coming through the door,
desaturated colors, subtle film grain, shallow depth of field in close-ups, handheld-free LOCKED-OFF cameras (no camera movement within a shot), hard cuts only (no fades, no dissolves, no whip pans).
Aspect 16:9. Duration exactly 10 seconds, 7 shots, no on-screen text, no subtitles, no music, quiet room tone only, soft footsteps, one door creak at the end.

SHOT 1 (0.0-1.5 s) WIDE, high corner camera like a fixed surveillance angle: exactly one Isabella (hooded, dark-red hair) enters from the dark doorway on the left and stops, the gray cat at her feet.
In the middle of the room a small hunched figure is crouched behind the green bench, very still, half in shadow.
SHOT 2 (1.5-3.0 s) MEDIUM, camera at eye level on the crouched girl: she lifts her head sharply, wide eyes, one hand rises toward her mouth, she is trembling but silent.
SHOT 3 (3.0-4.5 s) REVERSE ANGLE from the opposite side of the room (Isabella is not in frame): the girl stands up abruptly, steps back with both hands out in front of her, palms open.
She says in a trembling Chilean Spanish whisper: "¡Ay! ¿Estái mordida? ¿Estái viva?"
SHOT 4 (4.5-6.0 s) MEDIUM on the girl, same side as shot 2: she raises her right index finger and counts in the air, slowly, three times, her eyes fixed on the door behind her. No sound except her breath.
SHOT 5 (6.0-7.5 s) CLOSE-UP on Isabella, her face visible under the black hood with the dark-red side-swept fringe: she says nothing. She slowly lowers her eyes to the gray cat at her feet. The cat lowers its head. A long silent beat.
SHOT 6 (7.5-9.0 s) MEDIUM on the girl: a small nervous smile, she tightens the backpack strap on her shoulder and says softly: "Es mi papá. Me debe estar esperando en Paine."
SHOT 7 (9.0-10.0 s) WIDE, same angle as shot 1: the girl walks away from camera to the wooden door at the back, opens it (a short creak), a cold blue night light floods in, she steps out and the door closes.
Isabella and the cat stand alone and still under the warm lamp. Hold.

KEEP THE GIRL IDENTICAL IN EVERY SHOT (same face, ponytail, blouse, skirt, socks, shoes, backpack). Isabella (exactly as in image 1: hood, dark-red hair, olive tunic, red sash) and the cat identical in every shot.
REMINDER: exactly one Isabella and exactly one girl in the frame in every shot.
AVOID: a second Isabella or any duplicate or look-alike of her, Isabella with black or brown hair, Isabella without the hood, Isabella in modern tactical gear, any text or subtitles on screen, logos, blood, wounds, zombies, weapons drawn, jump scares, camera movement, fades, other people, music, fantasy elements, glamorous look,
anything sexualized, the school girl looking older than 17.
```

**Si tu herramienta solo da 8 s:** quita el plano 4 y acorta el 1 a 1,0 s.
**Si el audio sale en otro idioma o con voces raras:** pide la misma toma **sin voz** («no dialogue, mouth movements only»); lo importante es la **dirección de planos y la actuación**, no el audio.
**Si Isabella no se parece o sale duplicada:** repite el video adjuntando primero `isabella_A_cuerpo.png` y la frase «exactly one Isabella» al inicio y al final; si sigue, genera por separado los planos 1-4 y 5-7.
**Si falla la consistencia de la muchacha entre planos:** genera dos videos de 5 s por separado (planos 1–4 y 5–7) cuando tengas el cupo del siguiente día.

### 5.4 Qué hará Claude con el video
Medirá la duración de cada plano y la compara con la lista de planos del juego (`docs/CHATGPT_P24_ESCENAS_CINE_PROMPT.md` §8.3), ajustará los gestos (contar con el índice, el paso atrás, la correa),
y decidirá si la muchacha se ve mejor agachada junto al bastidor `(0.0, -1.6)` que en `(0.3, 0.2)`. Si algo del video **contradice el guion** (por ejemplo, que Isabella hable), manda el guion.

---

## 5b. Video de ARTURO (andén norte, escena E1)

**Qué es:** reemplaza la caminata 3D de Arturo (`GUION_MEJORADO.md` §E1) por un video de 10 s, como el de la muchacha (§5). **Un solo prompt, todo junto** (Nano Banana no acepta dos).
Las voces se dejan **sin audio**: la IA inventa un español raro. El diálogo va en **subtítulos del juego**, con los textos de abajo, tal cual.

### 5b.1 Qué adjuntar, en este orden (el primero pesa más)
1. **`isabella_A_cuerpo.png`** (hoja de Isabella, §2b.3). Si aún no la tienes: `docs/capturas_escenas/isabella_frente.png` + `isabella_cara.png`.
2. **`arturo_A_cuerpo.png`** (hoja de Arturo, §3.1 Prompt A).
3. **`docs/capturas_escenas/sala_anden_cam4.png`**: el andén **limpio** (sin Arturo, sin franjas negras ni subtítulos), con Isabella y Leo (gata gris, pequeña) en su marca. Es la sala y la luz de los planos 1, 4 y 5.
4. (Opcional, si admite una cuarta) **`docs/capturas_escenas/sala_anden_cam1.png`**: la misma sala desde el otro ángulo (detrás de Isabella, hacia el andén y los rieles), para los planos 2 y 3.
   `sala_anden_cam2.png` es un plano general del andén entero (sirve si quieres un plano de establecimiento extra; el prompt no lo usa).

Notas de las capturas (para que no te sorprenda): hay un **cajón azul** pequeño en el suelo (adelante a la izquierda en cam4) y manchas oscuras en el piso: son del juego, el prompt dice que se ignoren los objetos sueltos.
Las capturas son del juego (modelos 3D): la IA debe copiar **la sala y la luz**, no el aspecto de «render 3D» de Isabella ni de Leo.

### 5b.2 Subtítulos del juego (tal cual; **no** van en el video)
| Plano | Segundos en el video | Línea |
|---|---|---|
| 1 | 1,0 – 2,0 | Arturo: ¿Hija? |
| 2 | 2,2 – 4,0 | Arturo: No… Perdone. Con esta luz, se parecen. |
| 3 | 4,1 – 6,0 | Arturo: Estudia en Buin. Ningún tren la trajo de vuelta. |
| 3 | 6,0 – 7,6 | Arturo: Voy a pie. Usted también busca a alguien, ¿no? |
| 4 | 7,7 – 8,5 | Isabella: «…A mi hermana.» |

(Son tiempos de guía; los ajusta Claude viendo el video.)

### 5b.3 Prompt (pegar completo)

```
ATTACHMENTS, in this order: image 1 = character sheet of ISABELLA (the protagonist). image 2 = character sheet of ARTURO (the father). image 3 = the exact room reference: a night railway platform with a red-and-ochre waiting-room wall, a cobblestone floor, a wooden bench, two dark brick crates on the right, black iron pillars, a warm lamp over the wall, a landscape poster on the wall. Image 3 also shows the protagonist and her gray cat standing in the room. Image 4 (if present) = the same platform seen from another angle, from behind and slightly left of Isabella. In images 3 and 4 IGNORE any lettering, ignore the small blue box and the dark stains on the floor, and note that Arturo is NOT in those images: he must be added from image 2.
The game screenshots are 3D renders: copy the ROOM, the LIGHT and the CAMERA ANGLES from them, but draw the people in the realistic cinematic style of the character sheets, not as 3D game models.

RULE (read twice): exactly ONE Isabella, exactly ONE Arturo and exactly ONE gray cat (Leo) in every single frame of the video, from the first frame to the last. Never two Isabellas, never a twin, a reflection, a ghost or a look-alike. No other people, no extra cats.

IDENTITY ISABELLA (keep it identical in every shot, copy it from image 1, do not redesign her): a slim, athletic young woman, about 27 years old, about 1.68 m tall, fair warm skin, light greenish eyes with slightly heavy lids, straight nose, closed pink lips, a serious tired expression, no glamour makeup. Short dark-red (burgundy, about #5a0a0a) hair with a long side-swept fringe falling across her forehead, and one longer lock behind one ear. She ALWAYS wears a black hood up (about #0d0a0e) with an olive-mustard leaf-shaped trim (about #7a6a20) over the forehead, a tall grey-green high collar (about #4a4a3e), and a black shoulder cape with small grey rivets. A short-sleeved muted olive-green tunic (about #4a4636) with blue-grey hems, ending at mid-hip. A wide black belt with a mustard-gold front plate (about #7a6428) and a dark-red sash (about #7a0f10) knotted at the front with one long tail hanging on her left side. Long black fabric bracers with grey-green cloth under them on both forearms, bare hands. Loose black knee-length trousers, a brown strap with a small buckle on her right thigh, grey-beige bandage wraps (about #8a8470) on both calves, and black ankle boots with a mustard top edge, crossed brown straps and open toes. No quiver, no bow, no arrows, no backpack, no jewelry, hands empty.

IDENTITY ARTURO (keep it identical in every shot, copy it from image 2): a Chilean man of about 55, office worker, slightly heavy-set but upright, around 1.75 m tall. Short gray-white hair neatly combed to the side, clean-shaven, tired kind eyes with dark circles, thin round metal-framed glasses, thick eyebrows, straight medium nose, soft jaw. He wears a worn but clean and well-pressed medium-gray two-piece suit (#666870) with darker gray lapels (#4D4D54), an off-white dress shirt (#E6E6DB) buttoned to the collar, a dark red (burgundy) tie (#591419) correctly knotted, a thin dark brown leather belt, dark gray socks and dark brown leather lace-up dress shoes (#291A12). He carries a plain scuffed brown leather briefcase (#382114, about 42 cm wide, no logos, one handle) in his RIGHT hand. No coat, no hat, no hood. Polite, dignified, exhausted bearing. ARTURO MUST LOOK CLEARLY DIFFERENT FROM ISABELLA: he is a middle-aged man in a gray business suit, white shirt and burgundy tie, with gray hair and glasses and no head covering. He never wears or carries anything of hers (no hood, no cape, no sash, no olive tunic, no bracers), and she never wears anything of his.

LEO: Isabella's small cat, a plain solid-gray short-haired cat, no collar, no markings, always close to Isabella's feet.

STYLE: cinematic survival-horror, slow and tense, late-1990s PlayStation horror cutscene feel with modern image quality. Night. Warm tungsten lamplight from the waiting-room wall against a cold blue night, desaturated colors, subtle film grain. LOCKED-OFF cameras (no camera movement inside a shot), hard cuts only (no fades, no dissolves, no whip pans, no zooms). Aspect 16:9, exactly 10 seconds, 5 shots. No on-screen text, no subtitles. NO DIALOGUE AND NO VOICES: nobody speaks out loud; Arturo's lips move softly as if saying short polite phrases, Isabella's lips stay closed. Audio: only quiet night ambience, soft footsteps on cobblestones, one door closing far away at the very end.

SHOT 1 (0.0-2.0 s) WIDE, the framing of image 3 (high front angle, the waiting-room wall behind). Isabella already stands still in her place at the center of the frame, facing toward the left edge; Leo sits at her feet. From the LEFT edge of the frame, as if he has just come through the waiting-room door that is out of camera, ARTURO walks onto the cobblestones (he is never seen coming through a wall), briefcase in his right hand, and stops about two meters from her. Hurried half-step, then he raises his open left hand toward her, his lips forming one short word, hopeful.
SHOT 2 (2.0-4.1 s) MEDIUM, a second camera placed behind and slightly to the left of Isabella (image 4 if present): Isabella is seen from behind, only her black hood, the shoulder cape and a sliver of her back at the edge of the frame, Arturo stands facing her in the middle of the frame, his face fully visible. His raised hand lowers slowly, his hopeful face falls into polite embarrassment, he shakes his head gently, lips moving softly.
SHOT 3 (4.1-6.0 s) MEDIUM-CLOSE on Arturo, same camera: he holds his hand flat at shoulder height ("she is this tall"), looks at Isabella, then lifts the briefcase and points it away from the platform toward the dark railway tunnel, off frame. He asks her something with a tired kind look.
SHOT 4 (6.0-8.0 s) WIDE, same angle as shot 1: Isabella slowly lowers her eyes to the floor, silent, the hood hiding part of her face; Leo looks up at her. Arturo nods once, gently, then straightens his burgundy tie with his free hand, dignified, sad.
SHOT 5 (8.0-10.0 s) WIDE, same angle as shot 1: Arturo turns and walks away calmly (he does not run), briefcase in his right hand, off through the LEFT edge of the frame, back toward the waiting-room door that is out of camera, and he is gone from the frame by second 9.3. Isabella and Leo stay alone and completely still in the lamplight. Hold on them until the end; a faint door closes far away.

ABOUT THE LAST SHOTS: the cat Leo must be in shots 1, 4 and 5 visible next to Isabella; in shots 2 and 3 it may be out of frame but never a second one.

CONSISTENCY: Arturo identical in every shot (gray suit, burgundy tie, round glasses, gray hair, briefcase in his right hand). Isabella identical in every shot (black hood, dark-red hair, olive tunic, dark-red sash). Leo identical in every shot.
REMINDER (middle of the video): exactly one Isabella, exactly one Arturo, exactly one gray cat in every frame.

PRIORITIES if you cannot do everything: (1) exactly one Isabella, one Arturo and one cat, no duplicates; (2) Arturo's clothes clearly different from Isabella's, and Isabella with her black hood and dark-red hair; (3) Arturo enters from the left edge and leaves through the left edge, never through a wall; (4) the five-shot structure with hard cuts and locked cameras; (5) the gestures (raised hand, head shake, shoulder-height hand, briefcase pointing, tie fix); (6) the silent hold at the end. Drop the gestures before dropping any of the first three.

AVOID: a second Isabella or any duplicate or look-alike of her; Isabella with black or brown hair or without her hood; Isabella in modern tactical gear; Arturo wearing a hood, cape, sash, olive tunic or any item of Isabella's; Arturo with black or brown hair, without glasses, or without his briefcase; two Arturos; two cats or no cat; any text, letters or subtitles on screen; logos; blood on people; wounds; zombies; weapons; jump scares; camera movement, zooms or fades; spoken dialogue or voices; music; other people; fantasy elements; a glamorous look.
```

### 5b.4 Si algo sale mal (Arturo)
- **Isabella duplicada o distinta:** repite adjuntando solo 1, 2 y 3 y pon la frase «exactly one Isabella» también al inicio de cada plano.
- **Arturo con la ropa de Isabella (capucha, faja):** agrega al inicio «Arturo wears NO hood and NO sash, only a gray suit and a burgundy tie» y repite.
- **Arturo atraviesa el muro / aparece de la nada:** cambia el plano 1 a «Arturo is already standing at the left edge of the frame when the shot starts» (pierdes la entrada, ganas limpieza).
- **El plano 2 sale raro:** si la herramienta no entiende «detrás de Isabella», pide ese plano de frente (Arturo hablándole a cámara) y conserva el resto.
- **Solo 8 s:** quita el plano 3 y acorta el 1 y el 5 a 1,5 s.

---

## 5c. Video de HERNÁN (oficina del jefe, escena E2)

**Qué es:** reemplaza la entrada 3D de Hernán (`GUION_MEJORADO.md` §E2, con `found:pistol`: Isabella va armada, por eso «¡No dispare!»). Misma regla: **un solo prompt**, **sin voz**, diálogo en **subtítulos del juego**.
Tras el video, el juego agrega (sin imagen) la tos de Raúl tras la puerta del baño; **no** la pidas en el video.

### 5c.1 Qué adjuntar, en este orden
1. **`isabella_A_cuerpo.png`** (hoja de Isabella, §2b.3; o `isabella_frente.png` + `isabella_cara.png`).
2. **`hernan_A_cuerpo.png`** (hoja de Hernán, §3.2 Prompt A). (La foto de su señora, `hernan_D_foto.png` del Prompt D, es opcional y va como **imagen 5**, al final: sirve para que la foto en su mano tenga el mismo aspecto; en cuadro nunca se ve legible.)
3. **`docs/capturas_escenas/sala_oficina_cam1.png`**: la oficina **limpia** (sin Hernán, sin franjas ni subtítulos), vista desde el este, con Isabella a la izquierda y Leo (gata gris) junto a sus pies. Es el plano ancho (planos 2 y 4).
4. **`docs/capturas_escenas/sala_oficina_cam2.png`**: la misma oficina vista desde el oeste, **detrás de Isabella** (ella queda justo al lado de la cámara; en esa captura no se ve). Es el «contraplano» (planos 1, 3 y 5): la puerta del fondo es por donde entra y sale Hernán.
   (Si la herramienta solo admite 4 imágenes, deja fuera la foto D.)

Notas: las capturas son del juego (3D): copia **sala, luz y ángulos**, no el aspecto de modelo 3D de las personas. La sala es oscura y cálida (vigas, piso de tablas, mesa larga de madera, escritorio con radio, armario, muro de piedra): es normal.

### 5c.2 Subtítulos del juego (tal cual; **no** van en el video)
| Plano | Segundos en el video | Línea |
|---|---|---|
| 1 | 1,2 – 2,3 | Hernán: ¡No dispare! Estoy vivo. |
| 2 | 2,5 – 4,3 | Hernán: Busco a mi señora. Abrigo rojo. Venía en el 6:30. |
| 3 | 4,4 – 6,3 | Hernán: En Buin juntan a la gente en el andén. Ella no estaba. |
| 4 | 6,4 – 7,4 | Hernán: Así que está en la vía. |
| 4 | 7,4 – 8,0 | Hernán: Viva. |

(Tiempos de guía; los ajusta Claude viendo el video.)

### 5c.3 Prompt (pegar completo)

```
ATTACHMENTS, in this order: image 1 = character sheet of ISABELLA (the protagonist). image 2 = character sheet of HERNAN (a working man). image 3 = the exact room reference, camera A: a small dim office with a plank wooden floor, ceiling beams, a long wooden table in the middle, a desk with an old radio and a green desk pad at the left, a tall wooden cabinet, a stone wall on the right, wooden doors, warm amber lamplight. In image 3 the protagonist stands at the left with her gray cat at her feet, seen from the front. image 4 = the same office from the opposite side, camera B: the camera is right behind Isabella, a door stands at the far end of the room, the long table in the foreground, a desk on the right. IGNORE any lettering in images 3 and 4. Hernan is NOT in images 3 and 4: he must be added from image 2. (If a fifth image shows a small old photograph, it is the photo he holds: faces never readable.)
The game screenshots are 3D renders: copy the ROOM, the LIGHT and the CAMERA ANGLES from them, but draw the people in the realistic cinematic style of the character sheets, not as 3D game models.

RULE (read twice): exactly ONE Isabella, exactly ONE Hernan and exactly ONE gray cat (Leo) in every single frame of the video, from the first frame to the last. Never two Isabellas, never a twin, a reflection, a ghost or a look-alike. No other people, no extra cats. Raul, the boss, is NOT in the video and is never seen.

IDENTITY ISABELLA (keep it identical in every shot, copy it from image 1, do not redesign her): a slim, athletic young woman, about 27 years old, about 1.68 m tall, fair warm skin, light greenish eyes with slightly heavy lids, straight nose, closed pink lips, a serious tired expression, no glamour makeup. Short dark-red (burgundy, about #5a0a0a) hair with a long side-swept fringe falling across her forehead, and one longer lock behind one ear. She ALWAYS wears a black hood up (about #0d0a0e) with an olive-mustard leaf-shaped trim (about #7a6a20) over the forehead, a tall grey-green high collar (about #4a4a3e), and a black shoulder cape with small grey rivets. A short-sleeved muted olive-green tunic (about #4a4636) with blue-grey hems, ending at mid-hip. A wide black belt with a mustard-gold front plate (about #7a6428) and a dark-red sash (about #7a0f10) knotted at the front with one long tail hanging on her left side. Long black fabric bracers with grey-green cloth under them on both forearms, bare hands. Loose black knee-length trousers, a brown strap with a small buckle on her right thigh, grey-beige bandage wraps (about #8a8470) on both calves, and black ankle boots with a mustard top edge, crossed brown straps and open toes. No quiver, no bow, no arrows, no backpack, no jewelry. In this scene she holds a small pistol in her right hand pointing at the floor (never aimed at anyone, never fired). If you cannot show a pistol, show her right hand empty and relaxed.

IDENTITY HERNAN (keep it identical in every shot, copy it from image 2): a Chilean working man of about 45, lean and wiry, around 1.72 m tall, weathered face with a three-day dark stubble beard, short dark messy hair with some gray at the temples, deep-set tense eyes with dark circles, thick straight eyebrows, a slightly crooked nose, hard jaw, rough sun-worn skin. He wears a zip-up gray-green work jacket (#475C40) closed to the collar, with a chest pocket on the wearer's left side and button cuffs, a light gray cotton T-shirt underneath (only visible at the neck), dark blue work trousers/denim (#242E4D) with a plain dark leather belt, and worn dark brown work boots. His neck is clean and fully visible, no scarf. In his right hand he holds a small old color photograph (about 12 x 16 cm, cream-white paper, white border, the picture side facing out). Strong calloused hands. Urgent, stubborn, tense bearing. HERNAN MUST LOOK CLEARLY DIFFERENT FROM ISABELLA: he is a stubbled middle-aged man in a long gray-green zip work jacket and BLUE denim trousers, bare dark hair, no head covering. He never wears or carries anything of hers (no hood, no cape, no sash, no tunic, no bracers, no calf wraps), and she never wears anything of his.

LEO: Isabella's small cat, a plain solid-gray short-haired cat, no collar, no markings, always close to Isabella's feet.

STYLE: cinematic survival-horror, slow and tense, late-1990s PlayStation horror cutscene feel with modern image quality. Dim amber lamplight in a dark wooden office, deep shadows, desaturated colors, subtle film grain. LOCKED-OFF cameras (no camera movement inside a shot), hard cuts only (no fades, no dissolves, no whip pans, no zooms). Aspect 16:9, exactly 10 seconds, 5 shots. No on-screen text, no subtitles. NO DIALOGUE AND NO VOICES: nobody speaks out loud; Hernan's lips move as if saying short urgent phrases, Isabella's lips stay closed. Audio: only quiet room tone, footsteps on wooden planks, one wooden door closing hard at the end.

SHOT 1 (0.0-2.4 s) WIDE from camera B (image 4: right behind Isabella, her black hood and shoulder cape fill the left foreground edge slightly out of focus, Leo at her feet in the lower left corner). At the far end of the room a wooden door opens and HERNAN steps through it (he never walks through a wall), hands raised high beside his head, the small photograph held in his right hand, and walks quickly toward the camera until he stops by the long table about two meters from Isabella. Tense eyes, lips forming "don't shoot".
SHOT 2 (2.4-4.4 s) MEDIUM-WIDE from camera A (image 3: Isabella at the left of the frame seen from the front, pistol lowered, Leo at her feet; Hernan in the middle-center): Hernan lowers his left hand and turns the photograph toward Isabella with his right hand, holding it firm and steady at chest height, his eyes on her.
SHOT 3 (4.4-6.4 s) MEDIUM from camera B on Hernan (Isabella's hood at the edge of the frame): he shakes his head, his free left hand closes into a fist, his jaw tight, lips moving fast.
SHOT 4 (6.4-8.0 s) MEDIUM-WIDE from camera A: Hernan slides the photograph into his gray-green jacket's chest pocket (his left chest) and pats it twice with his flat hand; he is already turning away. Isabella stays still, silent, the pistol low; Leo looks at him.
SHOT 5 (8.0-10.0 s) WIDE from camera B: Hernan jogs back across the room to the far door, goes out, and the door shuts hard behind him. Isabella (hood at the frame edge) and Leo stay alone and completely still. Hold on the closed door until the end.

CONSISTENCY: Hernan identical in every shot (gray-green zip work jacket, blue denim trousers, stubble, short dark hair, the photograph in his right hand until shot 4). Isabella identical in every shot (black hood, dark-red hair, olive tunic, dark-red sash). Leo identical in every shot.
REMINDER (middle of the video): exactly one Isabella, exactly one Hernan, exactly one gray cat in every frame.

PRIORITIES if you cannot do everything: (1) exactly one Isabella, one Hernan and one cat, no duplicates; (2) Hernan's clothes clearly different from Isabella's (blue trousers, work jacket, no hood) and Isabella with her black hood and dark-red hair; (3) Hernan enters through the far door and leaves through it, never through a wall; (4) the five-shot structure with hard cuts and locked cameras; (5) the gestures (hands up, photo shown, head shake with fist, pocketing the photo); (6) the pistol, and the silent hold at the end. Drop the pistol and the gestures before dropping any of the first three.

AVOID: a second Isabella or any duplicate or look-alike of her; Isabella with black or brown hair or without her hood; Isabella in modern tactical gear; Hernan wearing a hood, cape, sash, olive tunic or any item of Isabella's; Hernan with a shaved face, without the photograph or without his jacket; two Hernans; a third person; two cats or no cat; any text, letters or subtitles on screen; logos; blood on people; wounds; zombies; Isabella aiming or shooting; jump scares; camera movement, zooms or fades; spoken dialogue or voices; music; fantasy elements; a glamorous look.
```

### 5c.4 Si algo sale mal (Hernán)
- **Isabella duplicada o distinta / Hernán con su ropa:** mismas soluciones que en §5b.4. Hernán **no** lleva capucha ni faja; su chaqueta verde grisáceo se parece al verde oliva de ella: insiste en «**blue denim trousers**» y «**no hood**».
- **La IA rechaza la pistola:** borra la frase de la pistola (queda con la mano vacía); no cambia nada del guion.
- **Hernán atraviesa un muro:** pon en el plano 1 «Hernan is already standing by the long table when the shot starts» y en el 5 «he walks out through the far door».
- **El contraplano B no se entiende:** reemplaza «from camera B» por «from the opposite side of the room» y quita la descripción del hombro de Isabella (pierdes el borde con su capucha, pero la regla sigue valiendo).
- **Solo 8 s:** quita el plano 3 y acorta el 1 y el 5 a 1,5 s.

### 5c.5 Qué hará Claude con los dos videos
Los pasa por la misma revisión que el de la muchacha: duración de cada plano, subtítulos sincronizados con la **posición del video**, y las capturas limpias de `docs/capturas_escenas/sala_*` sirven para comprobar que la sala del video se parece a la real. Capturas hechas con `tools/capture_sala_limpia.gd` (ver su cabecera).

---

## 6. Lista de capturas que Chris debe adjuntar (resumen)

| Para qué | Archivo | De dónde |
|---|---|---|
| Video de la muchacha (sala y luz) | `docs/capturas_escenas/escena_muchacha_casa_de_cambios.png` | ya está en el repo |
| Video / hojas: «cómo se ve hoy» (Arturo) | `docs/capturas_escenas/escena_arturo_anden.png` | ya está en el repo |
| Video / hojas: «cómo se ve hoy» (Hernán) | `docs/capturas_escenas/escena_hernan_oficina_jefe.png` | ya está en el repo |
| Video de Arturo (sala limpia, con Isabella y Leo) | `docs/capturas_escenas/sala_anden_cam4.png` (+ `sala_anden_cam1.png`, `sala_anden_cam2.png`) | ya están en el repo (§5b) |
| Video de Hernán (sala limpia, con Isabella y Leo) | `docs/capturas_escenas/sala_oficina_cam1.png` + `sala_oficina_cam2.png` | ya están en el repo (§5c) |
| Referencia de Isabella (pelo, ropa, altura) | `docs/capturas_escenas/isabella_{frente,tres_cuartos,perfil,espalda,cara}.png` | ya están en el repo; con ellas generas `isabella_A_cuerpo.png` (§2b.3) |
| Referencia de Leo | una captura de Leo (gata gris) cerca de Isabella | la sacas tú en el teléfono |
| Consistencia de cada personaje (Isabella incluida) | la hoja A de ese personaje (`*_A_cuerpo.png`) | la generas tú en Nano Banana |

**Reglas de las capturas:** sin el HUD (si puedes, pausa el juego antes), sin dedos en pantalla, sin texto de diálogo encima de la cara, con el brillo al máximo; si hay franjas negras, avisa a la herramienta que las ignore.

---

## 7. Notas de avance

(Quien genere las imágenes o el video anota aquí qué salió, qué falló y cuántos intentos hicieron falta.)

- **16-12-2026 (Claude):** el primer video de la muchacha salió con una Isabella genérica y duplicada en el plano 1. Se agregó §2b (identidad real de Isabella, Prompt A con las capturas
  `docs/capturas_escenas/isabella_*.png`) y se corrigió el prompt del video (§5.3). Falta: que Chris genere `isabella_A_cuerpo.png` y repita el video.
- **18-12-2026 (Claude):** se agregaron §5b (video de Arturo) y §5c (video de Hernán), con capturas limpias de las salas en `docs/capturas_escenas/sala_*.png` (hechas con `tools/capture_sala_limpia.gd`, sin NPC, HUD ni franjas). Falta: que Chris genere las hojas A de Arturo y Hernán y pruebe un video por día.
