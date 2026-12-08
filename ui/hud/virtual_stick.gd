extends Control
## Stick virtual flotante: se toca en cualquier parte de la mitad izquierda de
## la pantalla y el centro aparece bajo el dedo. Empujar poco = caminar,
## empujar a fondo = trotar.

const RADIUS := 110.0
const DEAD_ZONE := 0.12
const RING_COLOR := Color(0.85, 0.82, 0.75, 0.35)
const KNOB_COLOR := Color(0.9, 0.86, 0.78, 0.55)

var _touch_index := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO
var _vector := Vector2.ZERO
var _safe_rect := Rect2()
var player: Player


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_preset(Control.PRESET_FULL_RECT)
    _safe_rect = get_viewport_rect()


func set_safe_rect(rect: Rect2) -> void:
    _safe_rect = rect
    queue_redraw()


func set_player(new_player: Player) -> void:
    player = new_player


func _touches_player(screen_position: Vector2) -> bool:
    if player == null or not is_instance_valid(player):
        return false
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return false
    var center := camera.unproject_position(player.global_position + Vector3.UP * 0.9)
    var character_rect := Rect2(center - Vector2(72.0, 120.0), Vector2(144.0, 240.0))
    return character_rect.has_point(screen_position)


func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,
            NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
        _release()


func _exit_tree() -> void:
    _release()


func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        var left_limit := _safe_rect.position.x + _safe_rect.size.x * 0.5
        if touch.pressed and _touch_index == -1 and not get_tree().paused \
                and _safe_rect.has_point(touch.position) and touch.position.x < left_limit \
                and not _touches_player(touch.position):
            _touch_index = touch.index
            _center = touch.position
            _set_knob(touch.position)
        elif not touch.pressed and touch.index == _touch_index:
            _release()
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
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
    var center := _center if _touch_index != -1 else Vector2(
        _safe_rect.position.x + RADIUS + 24.0,
        _safe_rect.end.y - RADIUS - 24.0
    )
    var knob := _knob if _touch_index != -1 else center
    var alpha := 1.0 if _touch_index != -1 else 0.5
    draw_arc(center, RADIUS, 0.0, TAU, 48, RING_COLOR * Color(1, 1, 1, alpha), 3.0)
    draw_circle(knob, 42.0, KNOB_COLOR * Color(1, 1, 1, alpha))
