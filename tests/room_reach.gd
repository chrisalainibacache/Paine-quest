extends RefCounted
## Alcance físico dentro de una sala: grilla de celdas donde cabe la cápsula de Isabella
## (radio 0,28) sobre piso real, unidas si el desnivel entre vecinas es de peldaño o rampa.
## Lo usan levels_test (puertas alcanzables en ambos sentidos) y las herramientas de auditoría.

const CELL := 0.12
const RADIUS := 0.28
## Cápsula como la de la prueba de spawns: alta 1,5 m, su base 0,2 m sobre el piso (peldaños, bordes de alfombra).
const HEIGHT := 1.5
const LIFT := 0.2
## Desnivel máximo entre dos celdas vecinas (rampas de escalera y peldaños sueltos).
const MAX_STEP := 0.16

var space: PhysicsDirectSpaceState3D
var mask := 1
## Vector3i(x, z, nivel) -> altura del piso alcanzado. El nivel (cada 1,2 m) separa el piso de abajo de un balcón encima.
var cells := {}
var _query: PhysicsShapeQueryParameters3D
var _bounds: Rect2


func _init(room_space: PhysicsDirectSpaceState3D, bounds: Rect2, collision_mask: int = 1) -> void:
    space = room_space
    mask = collision_mask
    _bounds = bounds
    var capsule := CapsuleShape3D.new()
    capsule.radius = RADIUS
    capsule.height = HEIGHT
    _query = PhysicsShapeQueryParameters3D.new()
    _query.shape = capsule
    _query.collision_mask = mask


## Altura del piso bajo (x, z) cerca de `near_y`, o NAN si no hay piso.
func floor_at(x: float, z: float, near_y: float) -> float:
    var ray := PhysicsRayQueryParameters3D.create(Vector3(x, near_y + 0.45, z), Vector3(x, near_y - 0.6, z))
    ray.collision_mask = 1
    var hit := space.intersect_ray(ray)
    # Un rayo justo en el canto (fin de la rampa sobre la losa) da una normal lateral: vale igual, la cápsula decide si cabe.
    if hit.is_empty():
        return NAN
    return hit.position.y


## ¿Cabe Isabella de pie en (x, y, z)?
func fits(p: Vector3) -> bool:
    _query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (LIFT + HEIGHT * 0.5))
    return space.intersect_shape(_query, 1).is_empty()


func key_of(x: int, z: int, y: float) -> Vector3i:
    return Vector3i(x, z, floori(y / 1.2 + 0.5))


## Inunda desde `start` (normalmente un punto de aparición). Devuelve false si el inicio no cabe.
func flood(start: Vector3) -> bool:
    cells.clear()
    var y0 := floor_at(start.x, start.z, start.y)
    if is_nan(y0) or not fits(Vector3(start.x, y0, start.z)):
        return false
    var first := key_of(roundi(start.x / CELL), roundi(start.z / CELL), y0)
    cells[first] = y0
    var frontier: Array[Vector3i] = [first]
    var steps := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
    while not frontier.is_empty():
        var c: Vector3i = frontier.pop_back()
        var y: float = cells[c]
        for d: Vector2i in steps:
            var x := (c.x + d.x) * CELL
            var z := (c.y + d.y) * CELL
            if not _bounds.has_point(Vector2(x, z)):
                continue
            var ny := floor_at(x, z, y)
            if is_nan(ny) or absf(ny - y) > MAX_STEP:
                continue
            var n := key_of(c.x + d.x, c.y + d.y, ny)
            if cells.has(n) or not fits(Vector3(x, ny, z)):
                continue
            cells[n] = ny
            frontier.append(n)
    return true


## Distancia horizontal mínima de una celda alcanzada a `target` (INF si nada se alcanzó).
func nearest(target: Vector3) -> float:
    var best := INF
    for c: Vector3i in cells:
        var d := Vector2(c.x * CELL - target.x, c.y * CELL - target.z).length()
        if d < best and absf(float(cells[c]) - target.y) < 1.6:
            best = d
    return best


## Celdas alcanzadas a menos de `radius` de `target` (y a su altura), como puntos 3D.
func points_near(target: Vector3, radius: float) -> Array[Vector3]:
    var out: Array[Vector3] = []
    for c: Vector3i in cells:
        var p := Vector3(c.x * CELL, float(cells[c]), c.y * CELL)
        if Vector2(p.x - target.x, p.z - target.z).length() <= radius and absf(p.y - target.y) < 1.0:
            out.append(p)
    return out


## Rectángulo XZ que abarca puntos de aparición, puertas e interactuables de la sala (+2 m).
static func room_bounds(room: Node) -> Rect2:
    var rect := Rect2()
    var first := true
    for node: Node in room.find_children("*", "Node3D", true, false):
        if not (node is Marker3D or node is Interactable):
            continue
        var p := (node as Node3D).global_position
        if first:
            rect = Rect2(Vector2(p.x, p.z), Vector2.ZERO)
            first = false
        else:
            rect = rect.expand(Vector2(p.x, p.z))
    return rect.grow(2.0)
