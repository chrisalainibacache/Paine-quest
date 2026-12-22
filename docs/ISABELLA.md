# Isabella: ficha fija

Elegida por Chris el 22-12-2026. Todo lo que muestre a Isabella (juego, escenas, imágenes) parte de aquí.

| Qué | Cómo es |
|---|---|
| Cara | Rocketbox Female_Adult_08: ojos claros, piel clara, cejas castañas |
| Pelo | Rojizo cobrizo, liso, suelto hasta los hombros, partido al lado |
| Ropa | Chaqueta de mezclilla abierta, polerón mostaza con cierre y capucha, polera oscura, jeans, zapatillas negras de suela blanca |
| Lleva | Mochila chica gris oscuro |
| Nunca | Rojo en la ropa (es del abrigo de la señora de Hernán) ni verde militar (es de la milicia) |

- **Modelo:** `assets/characters/isabella/isabella.glb`. 11.039 triángulos (la anterior tenía 20.038). Salinas tiene 7.510: juntos caben en una sala.
- **Movimientos:** los de siempre (`actors/player/cony_animations.res`). El reposo va con los brazos en T: si se rehace el modelo en la pose
  original de Rocketbox, se le doblan mal los codos al apuntar y al trotar.
- **Cara:** malla `Cara` con 67 formas (`AK_…` son las 52 de ARKit y `AA_VI_…` las de la boca). En las escenas las mueve `her_face()`
  (`tools/cinematics/cast.py`). Para que se vean los dientes hay que subir `MouthUpperUp` y bajar `MouthLowerDown`, no solo abrir la mandíbula.
- **Primeros planos:** `IsabellaLook.close_up()` (`actors/player/isabella_look.gd`) suaviza la luz en piel y pelo. Los ojos llevan su propio material, con brillo.
- **Con sangre:** `isabella_cabeza_sangre.jpg` reemplaza la textura de la cara (`live_cast.gd`, `stain()`).
- **Licencia:** MIT, sirve para el repositorio público (`assets/characters/isabella/LICENSE.txt`).
- **Pendiente:** los videos de Arturo y de la muchacha todavía muestran a la Isabella anterior, y `cony.glb` sigue en el repo para comparar.
