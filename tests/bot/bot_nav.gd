extends RefCounted
## Caminos dentro de una sala para el jugador automático: la grilla de room_reach.gd (donde cabe Isabella) unida con AStar3D.
## Las celdas pegadas a un muro cuestan más, para no ir rozando. Se rehace al cambiar de sala o al abrirse un paso.

const REACH := preload("res://tests/room_reach.gd")
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const LINKS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]

var reach: RefCounted
var _astar := AStar3D.new()
var _ids := {}


## Arma la grilla desde donde está Isabella. Falso si no cabe en ninguna celda cercana (quedó metida en algo).
func build(room: Node3D, from: Vector3) -> bool:
    reach = REACH.new(room.get_world_3d().direct_space_state, REACH.room_bounds(room), 1)
    var started: bool = reach.flood(from)
    for ring: float in [0.12, 0.25, 0.4]:
        for i in 8:
            if not started:
                started = reach.flood(from + Vector3(ring, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 8.0))
    _astar.clear()
    _ids.clear()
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
