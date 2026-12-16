# Nano Banana: hojas de personaje (Arturo, Hernán, la muchacha) y 1 video de 10 s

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

Adjunta, **en este orden de importancia** (si la herramienta admite pocas imágenes, usa 1–3):
1. **`docs/capturas_escenas/escena_muchacha_casa_de_cambios.png`**: la sala real, desde la cámara del juego (ladrillo, pizarra, escritorio, puerta, luz). Isabella (de negro, con pelo oscuro) y Leo (gata gris) se ven en cuadro.
2. **`muchacha_A_cuerpo.png`** (la hoja aprobada): la identidad de la muchacha.
3. **Una captura de Isabella** bien iluminada (de pie, cuerpo entero, de frente): sácala tú desde el teléfono en cualquier sala con luz (por ejemplo la sala de espera del andén). Si no puedes, usa la captura 1.
4. (Opcional) **`docs/capturas_escenas/escena_arturo_anden.png`** y **`escena_hernan_oficina_jefe.png`**: solo para que veas el «antes» y no los copies.

Las 3 capturas del juego que dejé hechas están en `docs/capturas_escenas/` (1280×720, con las franjas negras de cine arriba y abajo; el subtítulo está en la franja de abajo: **dile al generador que ignore las franjas negras**).
Abre el archivo desde GitHub en tu teléfono y guárdalo; no necesitas PC.

### 5.3 Prompt del video (en inglés) — plano por plano

```
Use the attached screenshot as the exact room reference (a small brick-walled exchange office at night: wooden floor, a blackboard on the back wall, a green padded bench along the right wall,
a desk with an old radio on the left, a wooden door at the back, one warm tungsten lamp). Ignore the black letterbox bars and the subtitle text in the screenshot.
Use the attached character sheet for the school girl (same face, hair, white blouse, navy skirt, navy socks, black school shoes, blue backpack) and the attached reference for Isabella
(young woman, dark hair, dark tactical clothes) and her small gray cat Leo.

STYLE: cinematic survival-horror, slow and tense, late-1990s PlayStation horror cutscene feel with modern image quality. Low-key warm lamp light against cold blue night coming through the door,
desaturated colors, subtle film grain, shallow depth of field in close-ups, handheld-free LOCKED-OFF cameras (no camera movement within a shot), hard cuts only (no fades, no dissolves, no whip pans).
Aspect 16:9. Duration exactly 10 seconds, 7 shots, no on-screen text, no subtitles, no music, quiet room tone only, soft footsteps, one door creak at the end.

SHOT 1 (0.0-1.5 s) WIDE, high corner camera like a fixed surveillance angle: Isabella enters from the dark doorway on the left and stops, the gray cat at her feet.
In the middle of the room a small hunched figure is crouched behind the green bench, very still, half in shadow.
SHOT 2 (1.5-3.0 s) MEDIUM, camera at eye level on the crouched girl: she lifts her head sharply, wide eyes, one hand rises toward her mouth, she is trembling but silent.
SHOT 3 (3.0-4.5 s) REVERSE ANGLE from the opposite side of the room (Isabella is not in frame): the girl stands up abruptly, steps back with both hands out in front of her, palms open.
She says in a trembling Chilean Spanish whisper: "¡Ay! ¿Estái mordida? ¿Estái viva?"
SHOT 4 (4.5-6.0 s) MEDIUM on the girl, same side as shot 2: she raises her right index finger and counts in the air, slowly, three times, her eyes fixed on the door behind her. No sound except her breath.
SHOT 5 (6.0-7.5 s) CLOSE-UP on Isabella: she says nothing. She slowly lowers her eyes to the gray cat at her feet. The cat lowers its head. A long silent beat.
SHOT 6 (7.5-9.0 s) MEDIUM on the girl: a small nervous smile, she tightens the backpack strap on her shoulder and says softly: "Es mi papá. Me debe estar esperando en Paine."
SHOT 7 (9.0-10.0 s) WIDE, same angle as shot 1: the girl walks away from camera to the wooden door at the back, opens it (a short creak), a cold blue night light floods in, she steps out and the door closes.
Isabella and the cat stand alone and still under the warm lamp. Hold.

KEEP THE GIRL IDENTICAL IN EVERY SHOT (same face, ponytail, blouse, skirt, socks, shoes, backpack). Isabella and the cat identical in every shot.
AVOID: any text or subtitles on screen, logos, blood, wounds, zombies, weapons drawn, jump scares, camera movement, fades, other people, music, fantasy elements, glamorous look,
anything sexualized, the school girl looking older than 17.
```

**Si tu herramienta solo da 8 s:** quita el plano 4 y acorta el 1 a 1,0 s.
**Si el audio sale en otro idioma o con voces raras:** pide la misma toma **sin voz** («no dialogue, mouth movements only»); lo importante es la **dirección de planos y la actuación**, no el audio.
**Si falla la consistencia de la muchacha entre planos:** genera dos videos de 5 s por separado (planos 1–4 y 5–7) cuando tengas el cupo del siguiente día.

### 5.4 Qué hará Claude con el video
Medirá la duración de cada plano y la compara con la lista de planos del juego (`docs/CHATGPT_P24_ESCENAS_CINE_PROMPT.md` §8.3), ajustará los gestos (contar con el índice, el paso atrás, la correa),
y decidirá si la muchacha se ve mejor agachada junto al bastidor `(0.0, -1.6)` que en `(0.3, 0.2)`. Si algo del video **contradice el guion** (por ejemplo, que Isabella hable), manda el guion.

---

## 6. Lista de capturas que Chris debe adjuntar (resumen)

| Para qué | Archivo | De dónde |
|---|---|---|
| Video de la muchacha (sala y luz) | `docs/capturas_escenas/escena_muchacha_casa_de_cambios.png` | ya está en el repo |
| Video / hojas: «cómo se ve hoy» (Arturo) | `docs/capturas_escenas/escena_arturo_anden.png` | ya está en el repo |
| Video / hojas: «cómo se ve hoy» (Hernán) | `docs/capturas_escenas/escena_hernan_oficina_jefe.png` | ya está en el repo |
| Referencia de Isabella (pelo, ropa, altura) | una captura de pantalla de Isabella de pie, cuerpo entero, bien iluminada | la sacas tú en el teléfono |
| Referencia de Leo | una captura de Leo (gata gris) cerca de Isabella | la sacas tú en el teléfono |
| Consistencia de cada personaje | la hoja A de ese personaje (`*_A_cuerpo.png`) | la generas tú en Nano Banana |

**Reglas de las capturas:** sin el HUD (si puedes, pausa el juego antes), sin dedos en pantalla, sin texto de diálogo encima de la cara, con el brillo al máximo; si hay franjas negras, avisa a la herramienta que las ignore.

---

## 7. Notas de avance

(Quien genere las imágenes o el video anota aquí qué salió, qué falló y cuántos intentos hicieron falta.)
