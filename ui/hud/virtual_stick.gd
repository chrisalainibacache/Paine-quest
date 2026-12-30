extends Control
## Stick virtual flotante: se toca en cualquier parte de la mitad izquierda de
## la pantalla y el centro aparece bajo el dedo. Empujar poco = caminar,
## empujar a fondo = trotar.

const RADIUS := 110.0
const DEAD_ZONE := 0.12
const RING_COLOR := Color(0.85, 0.82, 0.75, 0.35)
const KNOB_COLOR := Color(0.9, 0.86, 0.78, 0.55)

var _touch_index := -1
## Dedos que se apoyaron en su mitad mientras no podía tomarlos (una escena, un mensaje): valen sin levantarlos cuando vuelve el control.
## Solo esos: tomando cualquier dedo que se moviera, el de APUNTAR también la hacía caminar.
var _resting := {}
## Apagado durante las escenas con franjas: no lee toques y suelta lo que tuviera pulsado.
var enabled := true
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _vector := Vector2.ZERO


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)


func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,
            NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
        _resting.clear()
        _release()


func _exit_tree() -> void:
    _release()


func set_enabled(on: bool) -> void:
    enabled = on
    if not on:
        if _touch_index != -1:
            _resting[_touch_index] = true
        _release()


func _input(event: InputEvent) -> void:
    var can_take: bool = enabled and _touch_index == -1 and not get_tree().paused
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if not touch.pressed:
            _resting.erase(touch.index)
            if touch.index == _touch_index:
                _release()
        elif touch.position.x < get_viewport_rect().size.x * 0.5:
            if can_take:
                _touch_index = touch.index
                _center = touch.position
                _set_knob(touch.position)
            elif _touch_index == -1:
                _resting[touch.index] = true
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        if can_take and _resting.has(drag.index):
            _resting.erase(drag.index)
            _touch_index = drag.index
            _center = drag.position
        if drag.index == _touch_index:
            _set_knob(drag.position)


func get_vector() -> Vector2:
    return _vector


func _set_knob(position_on_screen: Vector2) -> void:
    var offset := (position_on_screen - _center).limit_length(RADIUS)
    _knob = _center + offset
    var value := offset / RADIUS
    _vector = value if value.length() > DEAD_ZONE else Vector2.ZERO
    _apply(&"move_left", maxf(-_vector.x, 0.0))
    _apply(&"move_right", maxf(_vector.x, 0.0))
    _apply(&"move_forward", maxf(-_vector.y, 0.0))
    _apply(&"move_back", maxf(_vector.y, 0.0))
    queue_redraw()


func _release() -> void:
    _touch_index = -1
    _vector = Vector2.ZERO
    for action in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
        Input.action_release(action)
    queue_redraw()


func _apply(action: StringName, strength: float) -> void:
    if strength > 0.0:
        Input.action_press(action, strength)
    else:
        Input.action_release(action)


func _draw() -> void:
    var size_px := get_viewport_rect().size
    var center := _center if _touch_index != -1 else Vector2(RADIUS + 70.0, size_px.y - RADIUS - 60.0)
    var knob := _knob if _touch_index != -1 else center
    var alpha := 1.0 if _touch_index != -1 else 0.5
    draw_arc(center, RADIUS, 0.0, TAU, 48, RING_COLOR * Color(1, 1, 1, alpha), 3.0)
    draw_circle(knob, 42.0, KNOB_COLOR * Color(1, 1, 1, alpha))
