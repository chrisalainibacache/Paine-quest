# Arquitectura

## Principios

1. **Una escena por cosa.** Jugador, infectado, Leo, cada sala, cada pantalla de UI
   es su propia escena (`.tscn`) con su script al lado.
2. **Escenas armadas en el editor, no en código.** Las salas se construyen con piezas
   modulares colocadas a mano. El código solo agrega comportamiento.
3. **Datos fuera del código.** Armas, ítems, enemigos y diálogos son recursos `.tres`
   en `data/`. Cambiar el daño de la pistola no requiere tocar scripts.
4. **Sistemas globales pequeños (autoloads)** que se comunican por señales.
5. **Nombres por función, nunca por versión.** Nada de `V68Game.gd`: el historial está en git.
6. **Scripts cortos.** Si un script pasa de ~300 líneas, se divide.

## Carpetas

```
res://
├─ assets/          Archivos importados tal cual (no se editan a mano)
│  ├─ characters/   Isabella, Leo, infectados + animaciones
│  ├─ environment/  Kits modulares de cada zona (estación, tren, fábrica, mina)
│  ├─ props/        Barriles, cajas, señales, vehículos
│  ├─ weapons/      Modelos de armas
│  ├─ ui/           Íconos, fuentes de la interfaz, texturas de botones
│  ├─ audio/        Música, efectos, ambientes
│  ├─ fonts/
│  └─ vfx/
├─ actors/          Cosas vivas (escena + script juntos)
│  ├─ player/       Isabella: movimiento, combate, animación
│  ├─ enemies/      Infectado, jefe
│  └─ companion/    Leo
├─ levels/          Una carpeta por zona; una escena por sala
│  ├─ kit/          Piezas modulares (KitBlock, vías, CameraZone, Room, interact/, items/, props/)
│  ├─ station/      Capítulo 1: platform.tscn, waiting_room.tscn, ...
│  └─ tracks/       Capítulo 2: vía norte, tren descarrilado, vagón, convoy, paso bajo nivel, casa de cambios
├─ systems/         Autoloads (ver abajo)
├─ ui/              hud/, inventory/, dialogue/, title/, theme/
├─ data/            Recursos .tres: items/, weapons/, enemies/, documents/
├─ shaders/         Filtro PS1, materiales especiales
├─ tests/           Pruebas automáticas (headless)
├─ tools/           Scripts de apoyo (export, importación)
└─ docs/            GDD, arquitectura, assets, convenciones
```

## Sistemas globales (systems/)

Los scripts que corren con `godot -s` (pruebas) no ven los autoloads al compilar, así
que el estado global es **estático** (`class_name` + `static var/func`) y los nodos que
necesitan el árbol registran su instancia al iniciar.

| Pieza | Tipo | Responsabilidad |
| --- | --- | --- |
| `InputSetup` | autoload | Registra las acciones (`move_*`, `aim`, `fire`, `interact`, `inventory`). |
| `Sfx` (`SfxPlayer`) | autoload + `Sfx.play()` estático | Efectos sintetizados con pool de reproductores. |
| `GameState` | estático | Mochila, arma equipada, notas, banderas, salud, cargador, sala actual. |
| `GraphicsSettings` | estático | Modo gráfico Retro/Moderno (`user://ajustes.cfg`). `apply(nodo)` cambia materiales `ps1_surface` ↔ `modern_surface`, filtrado de texturas, ambiente (tonemap, glow), sombra en la luz más fuerte, MSAA y el filtro PS1 (grupo `ps1_filter`). Lo llaman `SceneLoader` al cargar cada sala y el botón `ui/graphics_toggle.gd`. |
| `Inventory` | clase | 16 casillas; cada tipo de munición y cada comida va en una sola (`ItemData.stack_limit()`); se serializa a rutas de recursos. |
| `PuzzleState` | helper estático | Guarda progreso de códigos, fusibles, secuencias de palancas y contenedores como banderas `puzzle:<id>:...` dentro de `GameState`; no mantiene una base de datos aparte. |
| `SaveSystem` | estático | Guarda/carga `GameState` en `user://partida.json` (una ranura manual). |
| `SessionResume` | helper estático (`systems/session_resume.gd`, no autoload) | Snapshot temporal Android en `user://session_resume.json`; independiente del guardado manual. |
| `SceneLoader` | nodo en `Main` | Cambia de sala: fundido, descarga, instancia, ubica a Isabella y Leo, elige cámara. |
| `Dialogue` | escena en `Main` | Mensajes, preguntas (`ask`) y lector de documentos. Pausa el juego. |
| `InventoryMenu` | escena en `Main` | Mochila: casillas 3D, estado, usar/equipar/examinar, NOTAS. |

## Persistencia y reanudación Android

Hay dos archivos con propósitos distintos:

- **Guardado manual:** `SaveSystem` escribe el estado completo de `GameState` en `user://partida.json`. Es una sola ranura, sobrescrita al confirmar GUARDAR en una máquina de escribir.
- **Sesión temporal:** `SessionResume` escribe `user://session_resume.json` al recibir `NOTIFICATION_APPLICATION_PAUSED` o `NOTIFICATION_WM_CLOSE_REQUEST`. No reemplaza la ranura manual ni modifica el `GameState` que sigue vivo en memoria.

El snapshot temporal contiene la versión del formato, fecha, `GameState.to_data()`, velocidad de Isabella, estado de la interfaz de mochila y snapshots de infectados vivos (ruta dentro de la sala, salud, estado y transformación). La copia de `GameState` se ajusta con la sala, transformación, salud y cargador actuales sin mutar el estado en memoria. No se guarda en cooperativo. La sesión caduca a los siete días; también se descarta si el JSON, la versión o la ruta de sala no son válidos.

Al arrancar, `studio_splash.gd` valida el snapshot. Si existe, restaura `GameState`, lo deja como `pending_session` y entra directamente a `main.tscn`. `main.gd` carga primero la sala y después `SessionResume.apply_pending()` restaura enemigos, velocidad y estado de la mochila; al terminar elimina el snapshot. Si Android devuelve la aplicación al mismo proceso, la memoria sigue siendo la fuente de verdad y se borra el snapshot antiguo. Si la aplicación se pausa en un estado no seguro (jugador muerto, cambio de sala en curso o diálogo abierto), se elimina el snapshot en vez de guardar una sesión incoherente. Una máquina de escribir que guarda correctamente también borra cualquier snapshot anterior para que no pueda imponerse al guardado manual.

## Economía de recursos

En este proyecto, «economía» significa **distribución de recursos de combate**, no una economía monetaria: en los sistemas revisados no hay moneda, cartera ni tiendas. El equilibrio se expresa en munición por tipo, curaciones, armas disponibles, salud de enemigos y cantidad/composición de encuentros.

- `ItemData` define la categoría (`WEAPON`, `AMMO`, `HEALING`, `KEY`, `COMPONENT`, `MAP`), acumulación, curación y, para armas, el recurso `WeaponData`.
- `WeaponData` concentra daño, munición usada, tamaño de cargador, intervalo, tiempo de recarga, alcance, cono de apuntado, ráfaga, caída de daño y parámetros de explosivos. El balance se modifica en `data/weapons/*.tres`, no con valores duplicados en escenas.
- `Inventory` tiene 16 casillas normales. Las llaves y mapas se guardan en una lista separada y no consumen esas casillas. `GameState.chest` es un baúl común de 24 casillas. `GameState.equip()` conserva el saldo de cargador por ID de arma en `GameState.clips`.
- `docs/ECONOMIA.md` es el resumen de balance por capítulo. Se regenera con `python3 tools/audit_economy.py`, que lee las escenas: suma munición, curas y armas de pickups/contenedores y cuenta enemigos según sus recursos de datos; los cadáveres de utilería no cuentan. Es una auditoría estática de colocación, no una simulación de accesibilidad, consumo ni dificultad durante una partida. Si cambia una puerta, requisito o contenido de contenedor, contrasta el total con las pruebas de recorrido y actualiza la lectura de balance.

## Máquinas de escribir

`typewriter.gd` no cura ni repone munición: solo guarda el estado actual. Al confirmar GUARDAR actualiza en `GameState` la sala, la transformación de aparición, la salud y el cargador; después llama a `SaveSystem.save_game()`. Si el guardado funciona, elimina el snapshot temporal de Android.

El export `with_table` permite que la máquina cree su propio mueble cuando la sala no lo tiene en el fondo prerenderizado. En `_ready()` construye mesa, cuatro patas, máquina, hoja y lámpara verde mediante mallas y materiales; añade un `StaticBody3D` con forma de caja para la colisión. La lámpara usa emisión del material: no crea una luz real adicional, para no añadir coste de iluminación en Android. Si `with_table` es falso, no genera ese conjunto.

El GDD registra 11 máquinas de escribir, al menos dos por capítulo: sala de espera y andén sur; casa de cambios y caseta de combustible; control militar, galpón y estación de Buin; acceso ferroviario y puesto sanitario; atrio y preaislamiento. Las ubicaciones y su presencia visual se mantienen en las escenas/generadores de cada sala.

## Piezas reutilizables de una sala

| Nodo/escena | Uso |
| --- | --- |
| `Room` (script base) | Raíz de cada sala. Cámaras fijas y puntos de aparición (`Spawns/<id>`). |
| `CameraZone` | Area3D + Camera3D fija. Corte de cámara al entrar. |
| `Interactable` | Base de todo lo que usa el botón ACCIÓN (`prompt`, `reach`, `interact()`). |
| `Door` | Lleva a otra sala (`target_room`, `target_spawn`); puede pedir llave (`key_item`, `lock_id`). |
| `Pickup` | Ítem en el suelo (`ItemData` + cantidad) con brillo; se recuerda al recogerlo. |
| `note.gd` | Documento legible (`DocumentData`). |
| `examine_spot.gd` | Objeto que solo muestra mensajes. |
| `typewriter.gd` | Punto de guardado manual. Pregunta GUARDAR/NO y actualiza sala, posición, salud y cargador antes de escribir la ranura única. `with_table` genera la mesa y su colisión en runtime cuando el fondo no trae mueble. |
| `chapter_exit.gd` | Salida que cierra un capítulo (pregunta antes; `SceneLoader.end_chapter`). El fin del capítulo 1 ofrece CONTINUAR al 2 (guarda un punto de control); el del 2 es el final. |
| `Room.dark` | Sala a oscuras: Isabella enciende la linterna (`Player.set_flashlight`). |
| `WeaponData` | Daño, cargador, caída de daño, ráfaga, explosivos (`explosive_radius`), modelo en la mano (`held_scene` o `held_model` + `muzzle_offset`) y sonido. `GameState.equip()` guarda el cargador de cada arma. |
| `actors/fx/` | `Explosion` (fuego, humo, esquirlas, mancha) y `Projectile` (granada/cohete en vuelo). |
| `flicker_light.gd` | OmniLight3D que parpadea de vez en cuando. |
| `props/decal.tscn` | Calcomanía (grafiti, sangre, hoyo, mancha) en un QuadMesh pegado al muro o al piso (shader `decal`, con `wear` para pintura gastada). |
| `Infected` | `start_state` idle / feeding / lying / corpse; `requires_flag` lo hace aparecer según el progreso. |

### Pruebas

- `tests/smoke_test.gd`: movimiento, cámaras, Leo y combate.
- `tests/systems_test.gd`: mochila, recoger, notas, puertas, guardado, recorrido del capítulo.
- `tests/levels_test.gd`: revisa **todas** las salas de `levels/station/` (puertas y apariciones
  conectadas, Isabella aparece sobre el piso y dentro de una cámara, ninguna cámara ve huecos, el
  capítulo se puede terminar). Una sala nueva queda cubierta solo por existir en la carpeta.

Cada sala se arma en `levels/<zona>/` con nodos `Interactables`, `Enemies`, `Cameras`
y `Spawns`. Las banderas de progreso usan `GameState.node_key(nodo)` =
`"<archivo de la sala>:<ruta del nodo>"`, así que **no renombres nodos de ítems o
infectados en salas ya publicadas** (se perdería lo guardado).

## Flujo de una sala

1. Una `Door` llama `SceneLoader.go_to(sala, spawn)` (sin esperar: la puerta se borra con su sala).
2. Fundido a negro; Isabella queda sin controles.
3. Se saca la sala anterior del árbol; se instancia la nueva. Infectados y pickups
   consultan `GameState` en su `_ready` (muertos / ya recogidos).
4. Isabella y Leo se ubican en `Spawns/<spawn>`; se elige la `CameraZone` que contiene a Isabella.
5. Fundido de entrada y vuelven los controles.

## Convenciones de código

- GDScript con tipos estáticos (`var speed: float = 3.0`).
- `snake_case` para archivos, funciones y variables; `PascalCase` para `class_name` y nodos.
- `class_name` solo en clases reutilizables de verdad (`Room`, `Door`, `ItemData`...).
- Comentarios en español, breves, explicando el *por qué*.
- Indentación con 4 espacios (sin tabs).


## Preguntas abiertas

- La documentación de capítulo 4 menciona un contador de sellos en `GameState` que produce `unlocked:maestranza_dos_sellos` y `unlocked:maestranza_tres_sellos`. En el `systems/game_state.gd` revisado no aparece ese contador ni un método equivalente. Confirmar si esa mecánica está pendiente, vive en otro módulo o la documentación de zona quedó desactualizada antes de describirla como comportamiento implementado.
