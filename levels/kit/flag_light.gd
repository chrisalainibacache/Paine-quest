extends OmniLight3D
## Luz que solo se enciende cuando se activa una bandera (p. ej. la energía de la Maestranza). Se enciende suave, sin parpadeo.

@export var required_flag := "unlocked:maestranza_energia"
@export var on_energy := 1.2

var _on := false


func _ready() -> void:
    _on = GameState.has_flag(required_flag)
    light_energy = on_energy if _on else 0.0
    if not _on:
        var timer := Timer.new()
        timer.wait_time = 0.5
        timer.timeout.connect(_check)
        add_child(timer)
        timer.start()


func _check() -> void:
    if _on or not GameState.has_flag(required_flag):
        return
    _on = true
    create_tween().tween_property(self, "light_energy", on_energy, 1.5)
