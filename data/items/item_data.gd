class_name ItemData
extends Resource
## Un tipo de ítem de la mochila (balas, comida, llaves, armas).
## Cambiar textos o balance = editar el .tres, no el código.

enum Kind { WEAPON, AMMO, HEALING, KEY, COMPONENT, MAP }

const NO_LIMIT := 2147483647

## Identificador estable: se usa en las partidas guardadas y en las puertas.
@export var id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.KEY
## Cuántas unidades caben en una casilla. La munición y la comida no lo usan: ver stack_limit().
@export var max_stack: int = 1
## Vida que recupera (comida).
@export var heal_amount: int = 0
## Datos del arma (solo armas).
@export var weapon: WeaponData
## Modelo 3D: se usa en el suelo, en el ícono de la mochila y al examinar.
## Cerraduras que consume esta llave cuando todas están abiertas.
@export var lock_ids: PackedStringArray = []
@export var model: PackedScene


## Tope real por casilla. Cada tipo de munición y cada comida van juntos en una sola, sin tope.
func stack_limit() -> int:
    return NO_LIMIT if kind == Kind.AMMO or kind == Kind.HEALING else max_stack


func is_stackable() -> bool:
    return stack_limit() > 1


## Cantidad para los mensajes («Balas 9 mm (10)»). Una sola comida se nombra sin número.
func amount_text(amount: int) -> String:
    return " (%d)" % amount if is_stackable() and (amount > 1 or kind != Kind.HEALING) else ""
