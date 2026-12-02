extends Node3D
## Muestra u oculta a sus hijos según una bandera (fuego que se apaga, foco que se enciende, reja que se abre). Se actualiza sola.
@export var flag: String = ""
## true = visible mientras la bandera esté activa; false = visible hasta que se active.
@export var visible_when_set: bool = true


func _ready() -> void:
    _apply()
    var timer := Timer.new()
    timer.wait_time = 0.4
    timer.timeout.connect(_apply)
    add_child(timer)
    timer.start()


func _apply() -> void:
    visible = GameState.has_flag(flag) == visible_when_set
