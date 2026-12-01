class_name ZoneMapView
extends Control
## Dibuja el grafo de una zona y colorea cada sala según el progreso guardado. La disposición se calcula sola
## (fuerzas: las salas conectadas quedan cerca y sin encimarse), marca dónde está Isabella y explica los colores.

const BOX := Vector2(168, 66)
const PADDING := Vector2(24, 24)
const SPACING := Vector2(232.0, 142.0)
const ITERATIONS := 420

var _zone: ZoneMapData
var _pos: Dictionary = {}
var _current := ""
var _legend_pos := Vector2.ZERO


func render(zone: ZoneMapData) -> void:
    _zone = zone
    for child: Node in get_children():
        child.queue_free()
    if _zone == null or not _zone.is_valid():
        custom_minimum_size = Vector2.ZERO
        queue_redraw()
        return
    _current = GameState.room_path.get_file().get_basename()
    _pos = _layout(_zone)
    var bottom_right := Vector2.ZERO
    for room_data: Dictionary in _zone.rooms:
        var room_id := String(room_data.get("id", ""))
        var center: Vector2 = _pos[room_id]
        bottom_right = bottom_right.max(center + BOX * 0.5)
        var state := _zone.room_state(room_id)
        var locked := _zone.has_locked_door(room_id)
        var here := room_id == _current
        var button := Button.new()
        button.position = center - BOX * 0.5
        button.custom_minimum_size = BOX
        button.size = BOX
        button.text = ("◆ " if here else "") + String(room_data.get("name", room_id))
        if locked:
            button.text += "\n🔑"
        button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        button.add_theme_font_size_override("font_size", 19)
        button.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
        button.add_theme_constant_override("outline_size", 4)
        button.alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.add_theme_color_override("font_color", Color(1.0, 0.93, 0.6) if here else Color(0.92, 0.87, 0.77))
        button.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.focus_mode = Control.FOCUS_NONE
        var style := StyleBoxFlat.new()
        style.bg_color = _state_color(state)
        style.set_border_width_all(5 if here else 3)
        style.border_color = Color(1.0, 0.85, 0.2) if here else (Color(0.78, 0.28, 0.2) if locked else Color(0.47, 0.42, 0.34))
        style.set_corner_radius_all(6)
        style.content_margin_left = 8
        style.content_margin_right = 8
        style.content_margin_top = 6
        style.content_margin_bottom = 6
        button.add_theme_stylebox_override("normal", style)
        button.add_theme_stylebox_override("hover", style)
        button.add_theme_stylebox_override("pressed", style)
        button.add_theme_stylebox_override("disabled", style)
        add_child(button)
    _legend_pos = Vector2(PADDING.x, bottom_right.y + 40.0)
    custom_minimum_size = Vector2(maxf(bottom_right.x + PADDING.x, 760.0), bottom_right.y + 60.0)
    size = custom_minimum_size
    queue_redraw()


func _draw() -> void:
    if _zone == null:
        return
    for room_data: Dictionary in _zone.rooms:
        var room_id := String(room_data.get("id", ""))
        if not _pos.has(room_id):
            continue
        for target_id: String in room_data.get("connections", PackedStringArray()):
            if target_id <= room_id or not _pos.has(target_id):
                continue
            draw_line(_pos[room_id], _pos[target_id], Color(0.58, 0.49, 0.35, 0.9), 4.0, true)
    draw_string(ThemeDB.fallback_font, _legend_pos, "◆ Estás aquí     Verde: visitada     Café: con algo pendiente     Oscura: sin visitar     🔑 con llave", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color(0.8, 0.76, 0.66))


## Disposición por fuerzas, determinista: parte de la cuadrícula del recurso, junta lo conectado y separa lo que se encima.
func _layout(zone: ZoneMapData) -> Dictionary:
    var ids: Array[String] = []
    var pos: Dictionary = {}
    for room_data: Dictionary in zone.rooms:
        var room_id := String(room_data.get("id", ""))
        ids.append(room_id)
        var grid: Vector2i = room_data.get("grid_position", Vector2i.ZERO)
        var jitter := Vector2(float(hash(room_id) % 17) - 8.0, float(hash(room_id + "z") % 17) - 8.0)
        pos[room_id] = Vector2(grid.x * SPACING.x, grid.y * SPACING.y) + jitter
    var edges: Array = []
    for room_data: Dictionary in zone.rooms:
        var room_id := String(room_data.get("id", ""))
        for target_id: String in room_data.get("connections", PackedStringArray()):
            if target_id > room_id and pos.has(target_id):
                edges.append([room_id, target_id])
    var k := 150.0 if ids.size() <= 11 else 125.0
    for iteration in ITERATIONS:
        var temperature := 36.0 * (1.0 - float(iteration) / ITERATIONS) + 1.0
        var move: Dictionary = {}
        for id: String in ids:
            move[id] = Vector2.ZERO
        for i in ids.size():
            for j in range(i + 1, ids.size()):
                var delta: Vector2 = pos[ids[i]] - pos[ids[j]]
                var d := maxf(delta.length(), 1.0)
                var push := delta / d * (k * k / d)
                move[ids[i]] += push
                move[ids[j]] -= push
        for edge: Array in edges:
            var delta: Vector2 = pos[edge[0]] - pos[edge[1]]
            var d := maxf(delta.length(), 1.0)
            var pull := delta / d * (d * d / k)
            move[edge[0]] -= pull
            move[edge[1]] += pull
        for id: String in ids:
            var step: Vector2 = move[id]
            if step.length() > temperature:
                step = step.normalized() * temperature
            pos[id] += step
    # Separación final: ninguna caja encima de otra.
    for pass_index in 80:
        var moved := false
        for i in ids.size():
            for j in range(i + 1, ids.size()):
                var delta: Vector2 = pos[ids[i]] - pos[ids[j]]
                var overlap_x := BOX.x + 26.0 - absf(delta.x)
                var overlap_y := BOX.y + 22.0 - absf(delta.y)
                if overlap_x > 0.0 and overlap_y > 0.0:
                    moved = true
                    if overlap_x < overlap_y:
                        var shift := Vector2(overlap_x * 0.5 * (1.0 if delta.x >= 0.0 else -1.0), 0.0)
                        pos[ids[i]] += shift
                        pos[ids[j]] -= shift
                    else:
                        var shift := Vector2(0.0, overlap_y * 0.5 * (1.0 if delta.y >= 0.0 else -1.0))
                        pos[ids[i]] += shift
                        pos[ids[j]] -= shift
        if not moved:
            break
    var top_left := Vector2(INF, INF)
    for id: String in ids:
        top_left = top_left.min(pos[id])
    for id: String in ids:
        pos[id] = pos[id] - top_left + PADDING + BOX * 0.5
    return pos


func _state_color(state: ZoneMapData.RoomState) -> Color:
    match state:
        ZoneMapData.RoomState.NOT_VISITED:
            return Color(0.13, 0.14, 0.15, 0.98)
        ZoneMapData.RoomState.PENDING:
            return Color(0.43, 0.28, 0.13, 0.98)
        _:
            return Color(0.19, 0.3, 0.25, 0.98)
