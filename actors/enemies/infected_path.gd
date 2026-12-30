extends RefCounted
## Camino de emergencia para un infectado atascado (E1): A* sobre una grilla de 0,25 m alrededor de él y de Isabella, con la
## cápsula real contra el mundo (capa 1). Solo se calcula cuando el esquive local no basta (p. ej. detrás de la consola de la
## cabina de señales, una «U» de la que el esquive por rayos no sale). Sin navmesh: no toca las salas.

const CELL := 0.25
const FOLLOW_TIME := 5.0     # s que sigue un camino antes de volver al rumbo directo
const PROGRESS_TIME := 2.0   # s sin acercarse PROGRESS_MIN a Isabella → también pide camino
const PROGRESS_MIN := 0.4
const WAYPOINT_REACH := 0.35
const RADIUS := 0.3
const MARGIN := 5.0   # holgura: el rodeo puede salir bastante de la caja entre ambos (cabina: 4 m)
const MAX_EXPAND := 2500
const MAX_SIDE := 64   # celdas por lado (16 m)


var _points := PackedVector3Array()
var _i := 0
var _left := 0.0
var _best := INF
var _no_progress := 0.0


func clear() -> void:
    _points = PackedVector3Array()
    _i = 0
    _left = 0.0
    _best = INF
    _no_progress = 0.0


## ¿Va siguiendo un camino?
func active() -> bool:
    return _i < _points.size() and _left > 0.0


## Cada cuadro. true si lleva PROGRESS_TIME sin acercarse a Isabella (se mueve pero resbala en una «U»).
func tick(delta: float, distance: float, requested: float) -> bool:
    _left -= delta
    if active() or distance < _best - PROGRESS_MIN:
        _best = distance   # siguiendo un camino puede alejarse un rato: no se mide el avance
        _no_progress = 0.0
        return false
    _no_progress += delta
    if _no_progress < PROGRESS_TIME or requested <= 0.05:
        return false
    _no_progress = 0.0
    _best = distance
    return true


## Calcula un camino de `from` a `to` (como mucho uno por segundo). true si lo encontró.
func start(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
    if _left > FOLLOW_TIME - 1.0:
        return false
    _points = find(space, from, to)
    _i = 0
    _left = FOLLOW_TIME
    return not _points.is_empty()


## Rumbo horizontal al punto siguiente (ZERO si no hay camino activo).
func direction(at: Vector3) -> Vector3:
    if not active():
        return Vector3.ZERO
    var to := _points[_i] - at
    to.y = 0.0
    if to.length() < WAYPOINT_REACH:
        _i += 1
        if not active():
            return Vector3.ZERO
        to = _points[_i] - at
        to.y = 0.0
    return to


## Puntos (en el mundo) de `from` a `to`, sin el primero; vacío si no hay camino o el área es muy grande.
static func find(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> PackedVector3Array:
    var lo := Vector2(minf(from.x, to.x), minf(from.z, to.z)) - Vector2.ONE * MARGIN
    var hi := Vector2(maxf(from.x, to.x), maxf(from.z, to.z)) + Vector2.ONE * MARGIN
    var w := mini(ceili((hi.x - lo.x) / CELL), MAX_SIDE)
    var h := mini(ceili((hi.y - lo.y) / CELL), MAX_SIDE)
    var capsule := CapsuleShape3D.new()
    capsule.radius = RADIUS
    capsule.height = 1.2
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.collision_mask = 1
    var ray := PhysicsRayQueryParameters3D.new()
    ray.collision_mask = 1
    var cell_of := func(p: Vector3) -> Vector2i:
        return Vector2i(clampi(int((p.x - lo.x) / CELL), 0, w - 1), clampi(int((p.z - lo.y) / CELL), 0, h - 1))
    var start: Vector2i = cell_of.call(from)
    var goal: Vector2i = cell_of.call(to)
    var walk := {}   # Vector2i -> bool (celda libre), se mide al visitarla
    var free_at := func(c: Vector2i) -> bool:
        if walk.has(c):
            return walk[c]
        var x := lo.x + (c.x + 0.5) * CELL
        var z := lo.y + (c.y + 0.5) * CELL
        ray.from = Vector3(x, from.y + 0.5, z)
        ray.to = Vector3(x, from.y - 0.5, z)
        var ok := not space.intersect_ray(ray).is_empty()
        if ok:
            query.transform = Transform3D(Basis.IDENTITY, Vector3(x, from.y + 0.3 + 0.6, z))
            ok = space.intersect_shape(query, 1).is_empty()
        walk[c] = ok
        return ok
    var came := {start: start}
    var cost := {start: 0.0}
    var open: Array[Vector2i] = [start]
    var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
        Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
    var expanded := 0
    var reached := false
    while not open.is_empty() and expanded < MAX_EXPAND:
        # Abierto pequeño: se busca el mejor a mano (sin cola de prioridad).
        var best_i := 0
        var best_f := INF
        for i in open.size():
            var f: float = cost[open[i]] + Vector2(open[i] - goal).length()
            if f < best_f:
                best_f = f
                best_i = i
        var c: Vector2i = open[best_i]
        open.remove_at(best_i)
        expanded += 1
        if c == goal or Vector2(c - goal).length() <= 2.0:
            goal = c
            reached = true
            break
        for d: Vector2i in dirs:
            var n := c + d
            if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
                continue
            if not free_at.call(n):
                continue
            if d.x != 0 and d.y != 0 and (not free_at.call(Vector2i(c.x + d.x, c.y)) or not free_at.call(Vector2i(c.x, c.y + d.y))):
                continue   # sin cortar esquinas
            var g: float = cost[c] + (1.41421 if d.x != 0 and d.y != 0 else 1.0)
            if not cost.has(n) or g < cost[n]:
                cost[n] = g
                came[n] = c
                if not open.has(n):
                    open.append(n)
    var out := PackedVector3Array()
    if not reached:
        return out
    var c2 := goal
    var cells: Array[Vector2i] = []
    while c2 != start:
        cells.push_front(c2)
        c2 = came[c2]
    # Un punto cada 3 celdas (y el último): basta para guiar el esquive.
    for i in cells.size():
        if i % 3 == 2 or i == cells.size() - 1:
            out.append(Vector3(lo.x + (cells[i].x + 0.5) * CELL, from.y, lo.y + (cells[i].y + 0.5) * CELL))
    return out
