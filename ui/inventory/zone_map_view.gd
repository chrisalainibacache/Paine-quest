class_name ZoneMapView
extends Control
## Plano de una zona, visto desde arriba: cada sala con su forma real y las salas pegadas por sus puertas.
## Los polígonos, puertas y desplazamientos vienen ya calculados en el .tres (tools/build_zone_maps.gd);
## aquí solo se escala al área disponible y se colorea según la partida. El dibujo está en zone_map_draw.gd.

const Draw := preload("res://ui/inventory/zone_map_draw.gd")
const MARGIN := 24.0
const TITLE_HEIGHT := 38.0
const LEGEND_HEIGHT := 34.0
const BLINK_HZ := 1.5
const MIN_SCALE := 13.0       # px por metro: bajo esto las salas no se leen; el plano se desplaza con el dedo y parte centrado en Isabella

var _zone: ZoneMapData
var _rooms: Array[Dictionary] = []      # una entrada por sala, con datos en metros
var _links: Array[Array] = []           # pares de puertas pegadas: [{room, index}, {room, index}]
var _bounds := Rect2()
var _scale := 10.0
var _origin := Vector2.ZERO
var _here_room := ""
var _here_pos := Vector2.ZERO           # metros
var _here_dir := Vector2.DOWN
var _marker: Control


func _ready() -> void:
    _marker = Control.new()
    _marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _marker.draw.connect(_draw_marker)
    add_child(_marker)
    resized.connect(_fit)
    set_process(false)
    _on_visibility()


func _notification(what: int) -> void:
    if what == NOTIFICATION_VISIBILITY_CHANGED:
        _on_visibility()


## El parpadeo solo corre con el mapa a la vista.
func _on_visibility() -> void:
    set_process(is_visible_in_tree() and _marker != null)


func _process(_delta: float) -> void:
    var phase := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * BLINK_HZ)
    _marker.modulate.a = lerpf(0.55, 1.0, phase)


func render(zone: ZoneMapData) -> void:
    _zone = zone
    _rooms.clear()
    _links.clear()
    _here_room = ""
    if _zone == null or not _zone.is_valid():
        queue_redraw()
        return
    var current := GameState.room_path.get_file().get_basename()
    for room_data: Dictionary in _zone.rooms:
        _rooms.append(_build_room(room_data))
    _find_links()
    _locate_player(current)
    _fit()


## Cantidad de salas dibujadas en el plano (para las pruebas).
func room_count() -> int:
    return _rooms.size()


func _build_room(room_data: Dictionary) -> Dictionary:
    var room_id := String(room_data.get("id", ""))
    var polys := ZoneMapData.map_polygons(room_data)
    var offset := ZoneMapData.room_offset(room_data)
    var fills: Array[PackedVector2Array] = []
    var best_area := -1.0
    var best_poly := PackedVector2Array()
    for poly in polys:
        # Si el polígono no se puede triangular (se cruza), se rellena con su casco convexo.
        fills.append(poly if not Geometry2D.triangulate_polygon(poly).is_empty() else Geometry2D.convex_hull(poly))
        var area := absf(_area(poly))
        if area > best_area:
            best_area = area
            best_poly = poly
    var doors: Array[Dictionary] = []
    for door: Dictionary in room_data.get("map_doors", []):
        doors.append({
            "pos": Vector2(door.get("pos", Vector2.ZERO)) + offset,
            "dir": Vector2(door.get("dir", Vector2.DOWN)),
            "target": String(door.get("target", "")),
            "closed": _zone.door_closed(door),
        })
    var spot := _label_spot(best_poly)
    return {
        "id": room_id, "name": String(room_data.get("name", room_id)), "state": _zone.room_state(room_id),
        "polys": polys, "fills": fills, "doors": doors, "label": spot[0], "chord": spot[1], "vchord": spot[2], "offset": offset,
    }


## Pares de puertas que se tocan (una de A hacia B y una de B hacia A, cercanas): se unen con un pasillo corto.
func _find_links() -> void:
    for i in _rooms.size():
        for di in _rooms[i].doors.size():
            var a: Dictionary = _rooms[i].doors[di]
            for j in range(i + 1, _rooms.size()):
                if _rooms[j].id != a.target:
                    continue
                for dj in _rooms[j].doors.size():
                    var b: Dictionary = _rooms[j].doors[dj]
                    if b.target == _rooms[i].id and a.pos.distance_to(b.pos) < 8.0 and a.dir.dot(b.dir) < -0.5:
                        _links.append([[i, di], [j, dj]])


func _locate_player(current: String) -> void:
    for room: Dictionary in _rooms:
        if room.id != current:
            continue
        _here_room = current
        var polys: Array = room.polys
        _here_pos = room.label
        _here_dir = Vector2.DOWN
        if is_inside_tree():
            var player := get_tree().get_first_node_in_group("player") as Player
            if player != null:
                _here_pos = Vector2(player.global_position.x, player.global_position.z) + Vector2(room.offset)
                var forward := player.get_forward()
                _here_dir = Vector2(forward.x, forward.z).normalized()
                if _here_dir.length() < 0.1:
                    _here_dir = Vector2.DOWN
        if polys.is_empty():
            _here_room = ""
        return


## Escala el plano para que quepa entero entre los márgenes, bajo el título y sobre la leyenda.
func _fit() -> void:
    if _rooms.is_empty():
        queue_redraw()
        return
    _bounds = Rect2()
    var first := true
    for room: Dictionary in _rooms:
        for poly: PackedVector2Array in room.polys:
            for p in poly:
                _bounds = Rect2(p, Vector2.ZERO) if first else _bounds.expand(p)
                first = false
    var scroll := _find_scroll()
    var avail := size
    if scroll != null:
        avail = Vector2(scroll.size.x, size.y if size.y >= 200.0 else scroll.size.y)
    var inner := Vector2(avail.x - MARGIN * 2.0, avail.y - MARGIN * 2.0 - TITLE_HEIGHT - LEGEND_HEIGHT)
    if inner.x < 50.0 or inner.y < 50.0 or _bounds.size.x < 0.01 or _bounds.size.y < 0.01:
        queue_redraw()
        return
    # Cabe entero si se puede; si no, no baja de MIN_SCALE y el ScrollContainer lo desplaza.
    _scale = minf(inner.y / _bounds.size.y, maxf(inner.x / _bounds.size.x, MIN_SCALE))
    var content_w := _bounds.size.x * _scale + MARGIN * 2.0
    var view_w := maxf(avail.x, content_w)
    if scroll != null:
        custom_minimum_size.x = view_w
    var area := Rect2(Vector2(MARGIN, MARGIN + TITLE_HEIGHT), Vector2(view_w - MARGIN * 2.0, inner.y))
    _origin = area.position + (area.size - _bounds.size * _scale) * 0.5 - _bounds.position * _scale
    if scroll != null and content_w > avail.x:
        var focus := _px(_here_pos).x if not _here_room.is_empty() else content_w * 0.5
        scroll.set_deferred("scroll_horizontal", int(focus - avail.x * 0.5))
    queue_redraw()
    if _marker != null:
        _marker.queue_redraw()


func _find_scroll() -> ScrollContainer:
    var node := get_parent()
    while node != null:
        if node is ScrollContainer:
            return node
        node = node.get_parent()
    return null


func _px(p: Vector2) -> Vector2:
    return _origin + p * _scale


func _px_poly(poly: PackedVector2Array) -> PackedVector2Array:
    var out := PackedVector2Array()
    for p in poly:
        out.append(_px(p))
    return out


func _draw() -> void:
    Draw.paper(self, size, _origin, _scale)
    var font := get_theme_default_font()
    if _zone == null or _rooms.is_empty():
        return
    for room: Dictionary in _rooms:
        var fills: Array = []
        var lines: Array = []
        for poly: PackedVector2Array in room.fills:
            fills.append(_px_poly(poly))
        for poly: PackedVector2Array in room.polys:
            lines.append(_px_poly(poly))
        Draw.room(self, fills, lines, room.state)
    for pair in _links:
        var a: Dictionary = _rooms[pair[0][0]].doors[pair[0][1]]
        var b: Dictionary = _rooms[pair[1][0]].doors[pair[1][1]]
        Draw.link(self, _px(a.pos), _px(b.pos), _scale)
    for room: Dictionary in _rooms:
        for door: Dictionary in room.doors:
            Draw.door(self, _px(door.pos), door.dir, _scale, door.closed)
    for room: Dictionary in _rooms:
        _draw_name(font, room)
    Draw.spaced(self, font, _zone.display_name.to_upper(), Vector2(MARGIN, MARGIN + 14.0), 24, Draw.TEXT, 4.0)
    Draw.legend(self, font, Vector2(MARGIN, size.y - MARGIN * 0.5 - 2.0))


## Nombre en mayúsculas dentro de la sala: una línea, dos líneas o letra más chica según el ancho disponible.
func _draw_name(font: Font, room: Dictionary) -> void:
    var text := String(room.name).to_upper()
    var center := _px(room.label)
    var room_width := float(room.chord) * _scale * 0.92
    var font_size := 15
    var lines: Array[String] = [text]
    while font_size > 11 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > room_width:
        font_size -= 1
    var needs_split := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x > room_width
    if needs_split and text.contains(" ") and float(room.vchord) * _scale >= font.get_height(11) * 2.0:
        lines = _split_in_two(text)
        font_size = 15
        while font_size > 11 and _widest(font, lines, font_size) > room_width:
            font_size -= 1
    var line_h := font.get_height(font_size) - 2.0
    var top := center.y - line_h * (lines.size() - 1) * 0.5
    for i in lines.size():
        Draw.label(self, font, lines[i], Vector2(center.x, top + i * line_h), font_size)


func _widest(font: Font, lines: Array[String], font_size: int) -> float:
    var widest := 0.0
    for line in lines:
        widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
    return widest


## Parte el texto en el espacio que deja las dos mitades más parejas.
func _split_in_two(text: String) -> Array[String]:
    var best := text.length() / 2
    var best_gap := 999
    for i in text.length():
        if text[i] == " " and absi(i - text.length() / 2) < best_gap:
            best_gap = absi(i - text.length() / 2)
            best = i
    return [text.substr(0, best), text.substr(best + 1)]


## Flecha amarilla de «Estás aquí» (capa aparte para parpadear sin redibujar el plano).
func _draw_marker() -> void:
    if _here_room.is_empty():
        return
    var c := _px(_here_pos)
    var d := _here_dir
    var n := Vector2(-d.y, d.x)
    var tri := PackedVector2Array([c + d * 12.0, c - d * 8.0 + n * 8.0, c - d * 3.0, c - d * 8.0 - n * 8.0])
    _marker.draw_colored_polygon(tri, Draw.HERE)
    var loop := tri.duplicate()
    loop.append(tri[0])
    _marker.draw_polyline(loop, Color(0.1, 0.07, 0.0), 1.5, true)


## Punto bien adentro del polígono (el más alejado de los bordes, cerca del centro) y el ancho libre a esa altura.
func _label_spot(poly: PackedVector2Array) -> Array:
    if poly.size() < 3:
        return [Vector2.ZERO, 1.0, 1.0]
    var box := Rect2(poly[0], Vector2.ZERO)
    var centroid := Vector2.ZERO
    for p in poly:
        box = box.expand(p)
        centroid += p
    centroid /= poly.size()
    var best := centroid
    var best_score := -INF
    var step := 0.5
    var y := box.position.y + step * 0.5
    while y < box.end.y:
        var x := box.position.x + step * 0.5
        while x < box.end.x:
            var p := Vector2(x, y)
            if Geometry2D.is_point_in_polygon(p, poly):
                var score := _edge_distance(p, poly) - 0.04 * p.distance_to(centroid)
                if score > best_score:
                    best_score = score
                    best = p
            x += step
        y += step
    return [best, _chord(best, poly, false), _chord(best, poly, true)]


func _edge_distance(p: Vector2, poly: PackedVector2Array) -> float:
    var best := INF
    for i in poly.size():
        var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
        best = minf(best, p.distance_to(q))
    return best


## Distancia libre alrededor de `p` (en horizontal, o en vertical si `vertical`) hasta los muros más cercanos.
func _chord(p: Vector2, poly: PackedVector2Array, vertical: bool) -> float:
    var low := INF
    var high := INF
    for i in poly.size():
        var a := poly[i]
        var b := poly[(i + 1) % poly.size()]
        if vertical:
            a = Vector2(a.y, a.x)
            b = Vector2(b.y, b.x)
        var q := Vector2(p.y, p.x) if vertical else p
        if (a.y <= q.y) == (b.y <= q.y):
            continue
        var x := a.x + (q.y - a.y) / (b.y - a.y) * (b.x - a.x)
        if x < q.x:
            low = minf(low, q.x - x)
        else:
            high = minf(high, x - q.x)
    return minf(low, high) * 2.0 if low < INF and high < INF else 2.0


func _area(poly: PackedVector2Array) -> float:
    var sum := 0.0
    for i in poly.size():
        var q := poly[(i + 1) % poly.size()]
        sum += poly[i].x * q.y - q.x * poly[i].y
    return sum * 0.5
