extends RefCounted
## Mapa caminable de una sala para Skull: grilla de 0,25 m en varios niveles (piso, escalera y altillo), con la holgura que pide su
## cuerpo. Se arma con la colisión real de la sala, de a poco por cuadro mientras él todavía viene por la puerta de al lado, y queda
## guardado por sala. Sin él, en el galpón se quedaría empujando contra la escalera.

const CELL := 0.25
## Desnivel máximo entre celdas vecinas (la rampa de una escalera sube 0,15 por celda).
const STEP := 0.3
const RADIUS := 0.42
const BODY_LOW := 0.1
const BODY_HIGH := 2.0
## Presupuesto por cuadro (microsegundos): en un teléfono lento se demora más cuadros, no traba.
const BUDGET_USEC := 1200
## Pegado a un muro pesa más: camina por el medio cuando puede.
const WALL_WEIGHT := 2.2
## Cerca de una cámara fija pesa más: que no se le meta el cuerpo en el lente.
const LENS_RADIUS := 1.3
const LENS_WEIGHT := 5.0
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const DIAGONALS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1)]

static var _cache: Dictionary = {}

var ready := false
var astar := AStar3D.new()
## Celda (x, z) -> ids de los puntos en esa columna (uno por nivel).
var _columns: Dictionary = {}
## Altura libre sobre cada punto (para agacharse bajo el altillo).
var _headroom: Dictionary = {}
## Punto del mapa frente a cada puerta.
var exits: Array[int] = []
var _doors: Array[Vector3] = []
var _open: Array[Vector3] = []
var _space: PhysicsDirectSpaceState3D
var _probe := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _lenses: Array[Vector3] = []
var _phase := 0
var _ids: PackedInt64Array = []
var _next := 0
var _room: Node3D
var _since := 0


## El mapa de esta sala (nuevo o el ya calculado). Hay que llamar a build() cada cuadro hasta que `ready`.
static func of(room: Node3D) -> RefCounted:
    var key := room.scene_file_path
    if _cache.has(key) and _cache[key].ready and _cache[key].point_count() > 0:
        return _cache[key]
    var nav: RefCounted = load("res://actors/enemies/stalker/stalker_nav.gd").new()
    nav._room = room
    nav._since = Engine.get_physics_frames()
    _cache[key] = nav
    return nav


static func forget() -> void:
    _cache.clear()


## El motor de física recién ve los muros de una sala nueva un par de cuadros después de instalarla.
func _start(room: Node3D) -> void:
    _space = room.get_world_3d().direct_space_state
    var capsule := CapsuleShape3D.new()
    capsule.radius = RADIUS
    capsule.height = BODY_HIGH - BODY_LOW
    _probe.shape = capsule
    _probe.collision_mask = 1
    _ray.collision_mask = 1
    for camera: Node3D in room.find_children("*", "Camera3D", true, false):
        _lenses.append(camera.global_position)
    for marker: Node3D in room.get_node("Spawns").get_children():
        _visit(marker.global_position)
        _doors.append(marker.global_position)


## Avanza el cálculo dentro del presupuesto. `all`: de una vez (pruebas).
func build(all := false) -> void:
    if ready:
        return
    if _room != null:
        if Engine.get_physics_frames() - _since < 2 or not is_instance_valid(_room):
            return
        _start(_room)
        _room = null
    var until := Time.get_ticks_usec() + BUDGET_USEC
    while not ready and (all or Time.get_ticks_usec() < until):
        if _phase == 0:
            if _open.is_empty():
                _phase = 1
                _ids = astar.get_point_ids()
                continue
            var at: Vector3 = _open.pop_back()
            for d in DIRS:
                _visit(at + Vector3(d.x * CELL, 0.0, d.y * CELL))
        else:
            if _next >= _ids.size():
                for door in _doors:
                    exits.append(nearest(door))
                ready = true
                _space = null
                return
            _link(_ids[_next])
            _next += 1


static func _cell(at: Vector3) -> Vector2i:
    return Vector2i(floori(at.x / CELL), floori(at.z / CELL))


## Mide la celda de `at`: ¿hay piso a su altura y cabe el cuerpo? Si es nueva, queda por expandir.
func _visit(at: Vector3) -> void:
    var cell := _cell(at)
    var x := (cell.x + 0.5) * CELL
    var z := (cell.y + 0.5) * CELL
    for id: int in _columns.get(cell, []):
        if absf(astar.get_point_position(id).y - at.y) <= STEP:
            return
    _ray.from = Vector3(x, at.y + STEP + 0.15, z)
    _ray.to = Vector3(x, at.y - STEP - 0.15, z)
    var hit := _space.intersect_ray(_ray)
    if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
        return
    var floor_at := hit.position as Vector3
    if absf(floor_at.y - at.y) > STEP:
        return
    _probe.transform = Transform3D(Basis.IDENTITY, floor_at + Vector3.UP * (BODY_LOW + BODY_HIGH) * 0.5)
    if not _space.intersect_shape(_probe, 1).is_empty():
        return
    var id := astar.get_available_point_id()
    var weight := 1.0
    for lens in _lenses:
        if absf(lens.y - floor_at.y - 1.6) < 1.4 and Vector2(lens.x - x, lens.z - z).length() < LENS_RADIUS:
            weight = LENS_WEIGHT
    astar.add_point(id, floor_at, weight)
    _ray.from = floor_at + Vector3.UP * 1.0
    _ray.to = floor_at + Vector3.UP * 3.2
    var roof := _space.intersect_ray(_ray)
    _headroom[id] = 9.0 if roof.is_empty() else (roof.position as Vector3).y - floor_at.y
    var column: PackedInt32Array = _columns.get(cell, PackedInt32Array())
    column.append(id)
    _columns[cell] = column
    _open.append(floor_at)


## Une un punto con sus vecinos (sin cortar esquinas) y lo encarece si está pegado a un muro.
func _link(id: int) -> void:
    var at := astar.get_point_position(id)
    var cell := _cell(at)
    var missing := 0
    for d in DIRS:
        var other := _neighbor(cell, d, at.y)
        if other < 0:
            missing += 1
        elif other > id:
            astar.connect_points(id, other)
    for d in DIAGONALS:
        var other := _neighbor(cell, d, at.y)
        if other >= 0 and _neighbor(cell, Vector2i(d.x, 0), at.y) >= 0 and _neighbor(cell, Vector2i(0, d.y), at.y) >= 0:
            astar.connect_points(id, other)
    if missing > 0:
        astar.set_point_weight_scale(id, maxf(astar.get_point_weight_scale(id), WALL_WEIGHT))


func _neighbor(cell: Vector2i, step: Vector2i, y: float) -> int:
    for id: int in _columns.get(cell + step, []):
        if absf(astar.get_point_position(id).y - y) <= STEP:
            return id
    return -1


## Punto caminable más cercano (con el desnivel pesando más: no saltar de piso).
func nearest(at: Vector3) -> int:
    var cell := _cell(at)
    var best := -1
    var best_score := INF
    for ring in 5:
        for dx in range(-ring, ring + 1):
            for dz in range(-ring, ring + 1):
                if maxi(absi(dx), absi(dz)) != ring:
                    continue
                for id: int in _columns.get(cell + Vector2i(dx, dz), []):
                    var p := astar.get_point_position(id)
                    var score := Vector2(p.x - at.x, p.z - at.z).length() + absf(p.y - at.y) * 4.0
                    if score < best_score:
                        best_score = score
                        best = id
        if best >= 0 and best_score < ring * CELL:
            break
    return best if best >= 0 else astar.get_closest_point(at)


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
    var a := nearest(from)
    var b := nearest(to)
    if a < 0 or b < 0:
        return PackedVector3Array()
    return astar.get_point_path(a, b, true)


## Largo del camino a pie (INF si el mapa no está o no hay paso).
func distance(from: Vector3, to: Vector3) -> float:
    var points := path(from, to)
    if points.is_empty():
        return INF
    var total := from.distance_to(points[0]) if points.size() == 1 else 0.0
    for i in range(1, points.size()):
        total += points[i - 1].distance_to(points[i])
    return total


## ¿Se puede ir derecho de un punto a otro sin salirse del mapa (ni rozar un lente, si `strict`)?
func clear_line(from: Vector3, to: Vector3, strict := true) -> bool:
    var flat := Vector2(to.x - from.x, to.z - from.z)
    var steps := maxi(ceili(flat.length() / (CELL * 0.6)), 1)
    var y := from.y
    for i in range(1, steps + 1):
        var at := from.lerp(to, float(i) / steps)
        var id := -1
        for candidate: int in _columns.get(_cell(at), []):
            if absf(astar.get_point_position(candidate).y - y) <= STEP:
                id = candidate
                break
        if id < 0 or (strict and astar.get_point_weight_scale(id) >= LENS_WEIGHT):
            return false
        y = astar.get_point_position(id).y
    return absf(y - to.y) < 0.6


## Metros libres en línea recta desde `from` hacia `direction` (hasta `limit`).
func free_run(from: Vector3, direction: Vector3, limit: float) -> float:
    var flat := Vector3(direction.x, 0.0, direction.z).normalized()
    var y := from.y
    var gone := 0.0
    while gone < limit:
        gone += CELL * 0.6
        var id := -1
        for candidate: int in _columns.get(_cell(from + flat * gone), []):
            if absf(astar.get_point_position(candidate).y - y) <= STEP:
                id = candidate
                break
        if id < 0:
            return gone
        y = astar.get_point_position(id).y
    return limit


## Puntos del mismo nivel a menos de `radius` metros.
func ids_around(at: Vector3, radius: float) -> Array:
    var out := []
    var cell := _cell(at)
    var ring := ceili(radius / CELL) + 1
    for dx in range(-ring, ring + 1):
        for dz in range(-ring, ring + 1):
            for id: int in _columns.get(cell + Vector2i(dx, dz), []):
                var p := astar.get_point_position(id)
                if absf(p.y - at.y) < 0.9 and Vector2(p.x - at.x, p.z - at.z).length() < radius:
                    out.append(id)
    return out


func around(at: Vector3, radius: float) -> Array:
    return ids_around(at, radius).map(func(id: int) -> Vector3: return astar.get_point_position(id))


func headroom(at: Vector3) -> float:
    var id := nearest(at)
    return _headroom.get(id, 9.0)


func point_count() -> int:
    return astar.get_point_count()


## Puntos del mapa (pruebas y para elegir dónde reaparece).
func points() -> PackedVector3Array:
    var out := PackedVector3Array()
    for id in astar.get_point_ids():
        out.append(astar.get_point_position(id))
    return out
