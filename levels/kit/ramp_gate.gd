extends Node3D
## Reja de la rampa (salida del capítulo 1): portón de dos hojas con cadena y candado. Es solo la imagen: la llave, la pregunta
## y el paso los lleva `chapter_exit.gd`. Cuando se marca `flag`, la cadena cae y las hojas se abren hacia la vía.
## Sigue andando con el juego en pausa: el candado se abre justo cuando aparece el mensaje de la llave.

@export var flag := "unlocked:gate_south"
## Cuánto gira cada hoja (grados) y en cuánto tiempo (s).
@export var open_degrees := Vector2(82.0, 74.0)
@export var open_time := 1.5

var _open := false

@onready var _left: Node3D = $LeafL
@onready var _right: Node3D = $LeafR


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if GameState.has_flag(flag):
        _set_open(1.0)
        _show_chain(true)
        _open = true
        return
    var timer := Timer.new()
    timer.wait_time = 0.2
    timer.timeout.connect(_check.bind(timer))
    add_child(timer)
    timer.start()


func is_open() -> bool:
    return _open


func _check(timer: Timer) -> void:
    if _open or not GameState.has_flag(flag):
        return
    _open = true
    timer.queue_free()
    _show_chain(true)
    Sfx.play("gate_chain", global_position, -4.0)
    var tween := create_tween()
    tween.tween_interval(0.35)
    tween.tween_callback(Sfx.play.bind("door_metal", global_position, -6.0))
    tween.tween_method(_set_open, 0.0, 1.0, open_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _show_chain(opened: bool) -> void:
    $Closed.visible = not opened
    $LeafL/Hanging.visible = opened


func _set_open(amount: float) -> void:
    _left.rotation.y = deg_to_rad(open_degrees.x) * amount
    _right.rotation.y = -deg_to_rad(open_degrees.y) * amount
