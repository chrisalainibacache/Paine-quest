class_name FlagZone
extends Area3D
## Zona invisible: cuando Isabella entra marca una bandera una sola vez.
## Sirve para disparar emboscadas a mitad de una sala (infectados con appear_flag).

@export var sets_flag := ""
## Si no está vacía, la zona no marca nada hasta que exista esta bandera.
@export var requires_flag := ""


func _ready() -> void:
    collision_layer = 0
    collision_mask = 2  # capa del jugador
    monitorable = false
    body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
    if not requires_flag.is_empty() and not GameState.has_flag(requires_flag):
        return
    if body.is_in_group("player") and not sets_flag.is_empty() and not GameState.has_flag(sets_flag):
        GameState.set_flag(sets_flag)
