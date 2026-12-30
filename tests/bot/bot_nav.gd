extends RefCounted
## Caminos dentro de una sala para el jugador automático: la grilla de room_reach.gd (donde cabe Isabella) unida con AStar3D.
## Las celdas pegadas a un muro cuestan más, para no ir rozando. Se rehace al cambiar de sala o al abrirse un paso.

const REACH := preload("res://tests/room_reach.gd")
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const LINKS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]

var reach: RefCounted
var _astar := AStar3D.new()
var _ids := {}
## Puntos encarecidos por tener a Skull al lado -> su peso normal.
var _feared := {}


## Arma la grilla desde donde está Isabella. Falso si no cabe en ninguna celda cercana (quedó metida en algo).
func build(room: Node3D, from: Vector3) -> bool:
    # Ella puede haber retrocedido más allá de la última cosa útil de la sala: el rectángulo también la incluye.
    var bounds: Rect2 = REACH.room_bounds(room).expand(Vector2(from.x, from.z)).grow(0.5)
    reach = REACH.new(room.get_world_3d().direct_space_state, bounds, 1)
    var started: bool = _flood(from)
    for ring: float in [0.12, 0.25, 0.4]:
        for i in 8:
            if not started:
                started = _flood(from + Vector3(ring, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 8.0))
    _astar.clear()
    _ids.clear()
    _feared.clear()
    if not started:
        return false
    _astar.reserve_space(reach.cells.size())
    for cell: Vector3i in reach.cells:
        var open := 0
        for side in SIDES:
            if _next_to(cell, side) != Vector3i.MAX:
                open += 1
        _ids[cell] = _ids.size()
        _astar.add_point(_ids[cell], Vector3(cell.x * REACH.CELL, float(reach.cells[cell]), cell.y * REACH.CELL), 1.0 + (4 - open) * 1.5)
    for cell: Vector3i in _ids:
        for link in LINKS:
            var other := _next_to(cell, link)
            if other == Vector3i.MAX:
                continue
            if link.x != 0 and link.y != 0 and (_next_to(cell, Vector2i(link.x, 0)) == Vector3i.MAX or _next_to(cell, Vector2i(0, link.y)) == Vector3i.MAX):
                continue   # no corta esquinas
            _astar.connect_points(_ids[cell], _ids[other])
    return true


## Con ella apretada en una esquina cabe justo donde está, pero no en el centro de la celda de al lado: una inundación de un par de celdas
## no es la sala, se prueba un poco más allá.
func _flood(from: Vector3) -> bool:
    return reach.flood(from) and reach.cells.size() > 30


## Celda vecina transitable (el nivel puede cambiar en una escalera), o Vector3i.MAX.
func _next_to(cell: Vector3i, side: Vector2i) -> Vector3i:
    for level: int in [0, 1, -1]:
        var other := Vector3i(cell.x + side.x, cell.y + side.y, cell.z + level)
        if reach.cells.has(other) and absf(float(reach.cells[other]) - float(reach.cells[cell])) <= REACH.MAX_STEP:
            return other
    return Vector3i.MAX


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
    if _astar.get_point_count() == 0:
        return PackedVector3Array()
    return _astar.get_point_path(_astar.get_closest_point(from), _astar.get_closest_point(to))


## Encarece lo que queda cerca de `danger`: el camino da la vuelta por donde se pueda. INF = ya no hay peligro.
func fear(danger: Vector3, radius: float) -> void:
    for id: int in _feared:
        _astar.set_point_weight_scale(id, _feared[id])
    _feared.clear()
    if not danger.is_finite():
        return
    for cell: Vector3i in _ids:
        var id: int = _ids[cell]
        var gap := _astar.get_point_position(id).distance_to(danger)
        if gap < radius:
            _feared[id] = _astar.get_point_weight_scale(id)
            _astar.set_point_weight_scale(id, _feared[id] + (radius - gap) * 14.0)


## Metros libres en línea recta (hasta `limit`).
func free_run(from: Vector3, direction: Vector3, limit: float) -> float:
    var gone := 0.0
    while gone < limit:
        gone += REACH.CELL
        var at := from + direction * gone
        var p := _astar.get_point_position(_astar.get_closest_point(at))
        if Vector2(p.x - at.x, p.z - at.z).length() > REACH.CELL * 0.9 or absf(p.y - from.y) > 0.9:
            return gone - REACH.CELL
    return limit


## Largo del camino en metros (INF si no hay).
func distance(from: Vector3, to: Vector3) -> float:
    var points := path(from, to)
    if points.is_empty():
        return INF
    var total := 0.0
    for i in range(1, points.size()):
        total += points[i - 1].distance_to(points[i])
    return total


## Puntos desde los que un objeto queda a mano: en su mismo piso, o debajo si está colgado o en un portaequipaje.
func spots(target: Vector3, radius: float) -> Array[Vector3]:
    var same: Array[Vector3] = []
    var below: Array[Vector3] = []
    for cell: Vector3i in _ids:
        var p := _astar.get_point_position(_ids[cell])
        if Vector2(p.x - target.x, p.z - target.z).length() > radius:
            continue
        var height := target.y - p.y
        if height > -0.4 and height < 1.6:
            same.append(p)
        elif height >= 1.6 and height < 2.4:
            below.append(p)
    return same if not same.is_empty() else below


## Hasta 4 lugares repartidos donde ACCIÓN elegiría este objeto, del más cercano al más lejano.
func spots_for(target: Interactable, from: Vector3) -> Array[Vector3]:
    var good: Array[Vector3] = []
    for margin: float in [0.85, 0.98]:
        for p in spots(target.global_position, target.reach * margin):
            if _would_focus(p, target):
                good.append(p)
        if not good.is_empty():
            break
    good.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
    var out: Array[Vector3] = []
    for p in good:
        if out.size() >= 4:
            break
        if out.all(func(q: Vector3) -> bool: return q.distance_to(p) > 0.35):
            out.append(p)
    if out.is_empty() and not good.is_empty():
        out.append(good[0])
    return out


## Misma cuenta que PlayerInteraction, parada en `p` y mirando el objeto.
func _would_focus(p: Vector3, target: Interactable) -> bool:
    var forward := target.global_position - p
    forward.y = 0.0
    var best: Interactable = null
    var best_score := INF
    for node in target.get_tree().get_nodes_in_group("interactables"):
        var item := node as Interactable
        if item == null or not item.can_interact():
            continue
        var to := item.global_position - p
        to.y = 0.0
        var d := to.length()
        if d > item.reach:
            continue
        var angle := 0.0 if d < PlayerInteraction.CLOSE_DISTANCE or forward.length() < 0.01 else forward.angle_to(to)
        if angle > PlayerInteraction.FACING_ANGLE:
            continue
        var score := d + angle * 0.6 + item.focus_cost()
        if score < best_score:
            best_score = score
            best = item
    return best == target
