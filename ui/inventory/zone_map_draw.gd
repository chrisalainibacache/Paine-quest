extends RefCounted
## Piezas de dibujo del plano de zona (papel, cuadrícula, salas, puertas, candados, leyenda). Sin estado:
## cada función dibuja sobre el CanvasItem que se le pasa. Lo usa zone_map_view.gd.

const PAPER := Color(0.06, 0.09, 0.13)
const UNVISITED_FILL := Color(0.16, 0.18, 0.21)
const UNVISITED_LINE := Color(0.4, 0.44, 0.5)
const CLEAR_FILL := Color(0.18, 0.36, 0.62)
const PENDING_FILL := Color(0.62, 0.16, 0.14)
const WALL_LINE := Color(0.85, 0.9, 0.95)
const DOOR_OPEN := Color(0.62, 0.82, 1.0)
const DOOR_LOCKED := Color(0.86, 0.2, 0.16)
const HERE := Color(1.0, 0.85, 0.2)
const TEXT := Color(0.92, 0.95, 1.0)
const TEXT_DIM := Color(0.7, 0.76, 0.84)


static func fill_color(state: int) -> Color:
    match state:
        ZoneMapData.RoomState.NOT_VISITED:
            return UNVISITED_FILL
        ZoneMapData.RoomState.PENDING:
            return PENDING_FILL
        _:
            return CLEAR_FILL


## Papel de plano con cuadrícula de 1 m (tenue) y de 5 m (más marcada). `origin` es el píxel del metro (0,0).
static func paper(ci: CanvasItem, size: Vector2, origin: Vector2, scale: float) -> void:
    ci.draw_rect(Rect2(Vector2.ZERO, size), PAPER)
    var first_x := int(floor(-origin.x / scale))
    var last_x := int(ceil((size.x - origin.x) / scale))
    var first_y := int(floor(-origin.y / scale))
    var last_y := int(ceil((size.y - origin.y) / scale))
    var step := 1 if scale >= 5.0 else 5
    for gx in range(first_x - first_x % step, last_x + 1, step):
        var x := origin.x + gx * scale
        ci.draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.12 if gx % 5 == 0 else 0.06), 1.0)
    for gy in range(first_y - first_y % step, last_y + 1, step):
        var y := origin.y + gy * scale
        ci.draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.12 if gy % 5 == 0 else 0.06), 1.0)


## Sala: relleno según estado y contorno (punteado si no se ha visitado).
static func room(ci: CanvasItem, fill_pts: Array, line_pts: Array, state: int) -> void:
    var color := fill_color(state)
    for pts: PackedVector2Array in fill_pts:
        ci.draw_colored_polygon(pts, color)
    for pts: PackedVector2Array in line_pts:
        if state == ZoneMapData.RoomState.NOT_VISITED:
            for i in pts.size():
                ci.draw_dashed_line(pts[i], pts[(i + 1) % pts.size()], UNVISITED_LINE, 2.0, 6.0, true)
        else:
            var closed := pts.duplicate()
            closed.append(pts[0])
            ci.draw_polyline(closed, WALL_LINE, 2.5, true)


## Puerta: rectángulo perpendicular al muro que tapa el contorno. `center` en píxeles, `dir` hacia afuera de la sala.
static func door(ci: CanvasItem, center: Vector2, dir: Vector2, scale: float, closed: bool) -> void:
    var along := Vector2(-dir.y, dir.x)
    var half_w := maxf(0.9 * scale, 14.0) * 0.5
    var half_d := maxf(0.25 * scale, 6.0) * 0.5
    var color := DOOR_LOCKED if closed else DOOR_OPEN
    var corners := PackedVector2Array([
        center - along * half_w - dir * half_d, center + along * half_w - dir * half_d,
        center + along * half_w + dir * half_d, center - along * half_w + dir * half_d])
    ci.draw_colored_polygon(corners, color)
    var loop := corners.duplicate()
    loop.append(corners[0])
    ci.draw_polyline(loop, Color(0.03, 0.05, 0.08), 1.2, true)
    if closed:
        padlock(ci, center - dir * (half_d + 7.0), 1.0)


## Candado: cuerpo cuadrado y arco encima.
static func padlock(ci: CanvasItem, center: Vector2, k: float) -> void:
    var w := 10.0 * k
    var h := 8.0 * k
    var body := Rect2(center + Vector2(-w * 0.5, -h * 0.25), Vector2(w, h))
    ci.draw_arc(center + Vector2(0, -h * 0.25), w * 0.32, PI, TAU, 10, Color(0.03, 0.05, 0.08), 4.0 * k, true)
    ci.draw_arc(center + Vector2(0, -h * 0.25), w * 0.32, PI, TAU, 10, Color(0.95, 0.9, 0.7), 2.0 * k, true)
    ci.draw_rect(body.grow(1.2), Color(0.03, 0.05, 0.08))
    ci.draw_rect(body, Color(0.95, 0.9, 0.7))


## Conector entre dos puertas pegadas (el pasillo corto entre salas).
static func link(ci: CanvasItem, a: Vector2, b: Vector2, scale: float) -> void:
    ci.draw_line(a, b, Color(0.3, 0.38, 0.5), clampf(0.45 * scale, 3.0, 5.0), false)


## Texto con contorno negro, centrado en `center`.
static func label(ci: CanvasItem, font: Font, text: String, center: Vector2, size: int, color: Color = TEXT) -> void:
    var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
    var ascent := font.get_ascent(size)
    var height := font.get_height(size)
    var pos := Vector2(center.x - width * 0.5, center.y - height * 0.5 + ascent)
    ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 5, Color(0, 0, 0, 0.95))
    ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


## Texto en mayúsculas espaciadas (título de la zona).
static func spaced(ci: CanvasItem, font: Font, text: String, pos: Vector2, size: int, color: Color, spacing: float) -> void:
    var x := pos.x
    for i in text.length():
        var ch := text.substr(i, 1)
        ci.draw_string(font, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
        x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x + spacing


## Leyenda con muestras de color reales; devuelve el ancho usado.
static func legend(ci: CanvasItem, font: Font, origin: Vector2) -> float:
    var x := origin.x
    var y := origin.y
    var size := 15
    var items := [["here", "Estás aquí"], ["clear", "Despejada"], ["pending", "Con objetos"], ["unseen", "Sin explorar"], ["locked", "Cerrada con llave"]]
    for item: Array in items:
        var swatch := Rect2(Vector2(x, y - 12.0), Vector2(16, 16))
        match String(item[0]):
            "here":
                ci.draw_colored_polygon(PackedVector2Array([swatch.position + Vector2(8, 0), swatch.position + Vector2(16, 16), swatch.position + Vector2(8, 12), swatch.position + Vector2(0, 16)]), HERE)
            "clear":
                ci.draw_rect(swatch, CLEAR_FILL)
                ci.draw_rect(swatch, WALL_LINE, false, 1.5)
            "pending":
                ci.draw_rect(swatch, PENDING_FILL)
                ci.draw_rect(swatch, WALL_LINE, false, 1.5)
            "unseen":
                ci.draw_rect(swatch, UNVISITED_FILL)
                ci.draw_rect(swatch, UNVISITED_LINE, false, 1.5)
            "locked":
                ci.draw_rect(Rect2(swatch.position + Vector2(0, 5), Vector2(16, 6)), DOOR_LOCKED)
                padlock(ci, swatch.position + Vector2(8, 3), 0.75)
        x += 24.0
        var text := String(item[1])
        ci.draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, TEXT_DIM)
        x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x + 26.0
    return x - origin.x
