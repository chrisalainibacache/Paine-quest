extends Interactable
## La hoja que ofrece el teniente (ACCIÓN: TOMAR LA HOJA).

var available := false
var used: Callable


func can_interact() -> bool:
    return available


func interact(player: Player) -> void:
    if used.is_valid():
        used.call(player)
