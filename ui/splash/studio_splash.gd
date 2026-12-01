extends Control
## Pantalla de arranque: logo de Doc Games a pantalla completa y luego la pantalla de título.
## Se salta tocando la pantalla (después de un instante, para no saltarla sin querer).

const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const FADE_IN := 0.7
const HOLD := 1.9
const FADE_OUT := 0.6
const SKIP_AFTER := 0.5

@onready var logo: TextureRect = $Logo
@onready var cover: ColorRect = $Cover

var _elapsed := 0.0
var _leaving := false


func _ready() -> void:
    cover.color = Color(0.004, 0.016, 0.039, 1.0)
    cover.modulate.a = 1.0
    var tween := create_tween()
    tween.tween_property(cover, "modulate:a", 0.0, FADE_IN)
    tween.tween_interval(HOLD)
    tween.tween_callback(_leave)


func _process(delta: float) -> void:
    _elapsed += delta


func _input(event: InputEvent) -> void:
    if _leaving or _elapsed < SKIP_AFTER:
        return
    if event is InputEventScreenTouch and event.pressed \
            or event is InputEventMouseButton and event.pressed \
            or event is InputEventKey and event.pressed:
        _leave()


func _leave() -> void:
    if _leaving:
        return
    _leaving = true
    var tween := create_tween()
    tween.tween_property(cover, "modulate:a", 1.0, FADE_OUT)
    tween.tween_callback(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
