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
- **Dedos:** la última falange se llama «Bip01 R Finger12» y no es hueso humanoide de Godot; `tools/bake_finger_tips.gd` le agrega su movimiento a la
  biblioteca. `tests/isabella_test.gd` falla si un dedo se dobla al revés o si algo del juego vuelve a cargar el modelo anterior.
- **Mochila:** al jugar se usa `mochila_juego.res` (`tools/bake_backpack.gd`), que se dobla con la espalda; la de `isabella.glb` es rígida.
- **Armas:** la empuñadura cae en la palma con `Grip` (`held_weapon.tscn`, `pistol.tscn`) y `grip_offset` de cada arma. Se revisa con `tools/capture_player.gd`.
- **Cara:** malla `Cara` con 67 formas (`AK_…` son las 52 de ARKit y `AA_VI_…` las de la boca), para las escenas en vivo.
- **Licencia:** MIT, sirve para el repositorio público (`assets/characters/isabella/LICENSE.txt`).
- **Pendiente:** los videos de Arturo y de la muchacha todavía muestran a la Isabella anterior. `cony.glb` sigue en el repo para comparar, pero ya no va en el APK.
