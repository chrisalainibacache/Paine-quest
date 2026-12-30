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
  (`tools/cinematics/cast.py`). Para que se vean los dientes hay que subir `MouthUpperUp` y bajar `MouthLowerDown`, no solo abrir la mandíbula.
- **Primeros planos:** `IsabellaLook.close_up()` (`actors/player/isabella_look.gd`) suaviza la luz en piel y pelo. Los ojos llevan su propio material, con brillo.
- **Con sangre:** `isabella_cabeza_sangre.jpg` reemplaza la textura de la cara (`live_cast.gd`, `stain()`).
- **Dedos:** la última falange se llama «Bip01 R Finger12» y no es hueso humanoide de Godot; `tools/bake_finger_tips.gd` le agrega su movimiento a la
  biblioteca. `tests/isabella_test.gd` falla si un dedo se dobla al revés o si algo del juego vuelve a cargar el modelo anterior.
- **Mochila:** al jugar se usa `mochila_juego.res` (`tools/bake_backpack.gd`), que va apoyada en la chaqueta y se dobla con ella; la de `isabella.glb` es rígida y queda a casi 5 cm de la espalda. Si cambia el modelo, volver a correr la herramienta.
- **Capucha:** `tools/isabella/capucha.py` quita de `isabella.glb` las correas y el pelo que la capucha tapa (la atravesaban y se veía manchada) y pinta de pelo un pedazo de la nuca. Si se rehace el modelo, correrla sobre el archivo nuevo y después `tools/bake_backpack.gd`. `tests/isabella_test.gd` falla si algo vuelve a asomar.
- **Arrodillada:** con un herido usa «Kneel_Idle», una rodilla en tierra (`tools/bake_kneel.gd`, lo arma desde «Crouch_Idle»). Si se rehace `cony_animations.res`, volver a correrla.
- **Armas:** `actors/player/weapon_hold.gd` corre después de la animación y deja cada mano en su lugar. Los puntos van en cada arma (`data/weapons/*.tres`, medidos en la empuñadura, z hacia el cañón): `handle` (centro de la empuñadura, cae en la palma derecha), `trigger` (yema del índice), `butt` (culata, al hombro; cero = arma corta), `support` y `support_kind` (madera por abajo, empuñadura parada o puño de pistola) y `port` (por donde entra la munición). Un arma nueva solo necesita esos puntos.
  `tests/isabella_test.gd` mide las siete apuntando a un blanco de pie, en alto y tendido cerca, y al recargar: izquierda a menos de 4,5 cm de su apoyo, derecha a menos de 2 y yema a menos de 3. Las fotos de cerca salen con `tools/capture_player.gd`.
- **Apuntar arriba y abajo:** siempre se usa «Pistol_Aim_Neutral»; `weapon_hold.gd` (`_follow_target`) sube o baja los dos brazos desde los hombros hasta que el cañón da en el blanco, con un poco de espalda (`LEAN`) y la cara siguiéndolo (`LOOK`). No volver a «Pistol_Aim_Up» ni «Pistol_Aim_Down»: apuntan al techo (80 grados) y a sus propios pies (−59), esté donde esté el blanco. `tests/movement_re3_test.gd` falla si el cañón se aparta más de 5 grados.
- **Muñecas:** el modelo no trae huesos de giro en el antebrazo. `weapon_hold.gd` reparte el giro de la mano: el brazo gira hacia el plano en que se dobla el codo (`ROLL`), y lo que falta va por mitades a la muñeca y al codo (`_share`). La muñeca no dobla más de 60 grados (`MAX_BEND`). `tests/isabella_test.gd` lo mide con las siete armas, apuntando y recargando.
- **Cara:** malla `Cara` con 67 formas (`AK_…` son las 52 de ARKit y `AA_VI_…` las de la boca), para las escenas en vivo.
- **Licencia:** MIT, sirve para el repositorio público (`assets/characters/isabella/LICENSE.txt`).
- **Pendiente:** los videos de Arturo y de la muchacha todavía muestran a la Isabella anterior. `cony.glb` sigue en el repo para comparar, pero ya no va en el APK.
