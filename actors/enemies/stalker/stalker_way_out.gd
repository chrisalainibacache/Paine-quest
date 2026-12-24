extends RefCounted
## Que Isabella nunca quede encerrada: Skull es un cuerpo que choca, y en un rincón (o en el altillo del galpón) la tapaba sin dejarle por
## dónde salir. Después de pegarle, y al caer de rodillas, retrocede de frente a ella hasta donde ya no le corta el camino a una puerta.

## Lo que ocupan los dos cuerpos, con un poco de aire.
const BLOCKS := 0.98
## Hasta dónde se corre, a qué paso y cuántos lugares prueba.
const REACH := 2.8
const PACE := 1.05
const TRIES := 48
## Hasta dónde se busca su primer paso, y lo que ocupa ella.
const NEAR_HER := 0.9
const HER_RADIUS := 0.29
## Más cerca que esto, los cuerpos se están tocando (0,62 + 0,28 y un poco).
const TOUCHING := 0.97

var goal := Vector3.INF
var _s: Stalker


func _init(stalker: Stalker) -> void:
    _s = stalker


## Elige a dónde correrse. Si ella ya tiene por dónde salir, no se mueve.
func plan() -> void:
    goal = Vector3.INF
    if not _s.nav.ready:
        return
    var at := _s.global_position
    var starts := first_steps()
    var doors := open_doors()
    if leaves_way(at, starts, doors):
        return
    var spots: Array[Vector3] = []
    for spot: Vector3 in _s.nav.around(at, REACH):
        if spot.distance_to(_s.player.global_position) > BLOCKS and _s.nav.clear_line(at, spot, false):
            spots.append(spot)
    spots.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(at) < b.distance_squared_to(at))
    for i in mini(spots.size(), TRIES):
        if leaves_way(spots[i], starts, doors):
            goal = spots[i]
            return


## Con él parado en `spot`, ¿llega Isabella caminando a alguna puerta?
func leaves_way(spot: Vector3, starts: Array = first_steps(), doors: Array = open_doors()) -> bool:
    var map: AStar3D = _s.nav.astar
    var her := _s.player.global_position
    var shut: Array = _s.nav.ids_around(spot, BLOCKS)
    for id: int in shut:
        map.set_point_disabled(id, true)
    var out := false
    for start: int in starts:
        if map.is_point_disabled(start) or not _passes(her, map.get_point_position(start), spot):
            continue
        for exit: int in doors:
            out = out or (not map.is_point_disabled(exit) and not map.get_id_path(start, exit).is_empty())
        if out:
            break
    for id: int in shut:
        map.set_point_disabled(id, false)
    return out


## Punto del mapa frente a cada puerta que ella puede usar ahora: una reja con llave no es salida.
func open_doors() -> Array:
    var out := []
    for door: Door in SceneLoader._instance.room.find_children("*", "Door", true, false):
        if not door.is_locked() or (door.one_way and door.one_way_origin):
            out.append(_s.nav.nearest(door.global_position))
    return out


## Celdas a las que ella puede dar el primer paso: cerca y sin nada entremedio. El mapa es el de Skull; en un hueco angosto no hay celdas.
func first_steps() -> Array:
    var her := _s.player.global_position
    var ball := SphereShape3D.new()
    ball.radius = HER_RADIUS
    var probe := PhysicsShapeQueryParameters3D.new()
    probe.shape = ball
    probe.collision_mask = 1
    probe.transform.origin = her + Vector3.UP * 0.7
    var out := []
    for id: int in _s.nav.ids_around(her, NEAR_HER):
        probe.motion = (_s.nav.astar.get_point_position(id) - her).slide(Vector3.UP)
        if _s.get_world_3d().direct_space_state.cast_motion(probe)[0] > 0.98:
            out.append(id)
    return out


## ¿Cabe entre él y lo que haya, yendo derecho a esa celda? Pegada a él solo cuenta si se le aleja: de lado, por un centímetro se traba.
func _passes(her: Vector3, goal_at: Vector3, him: Vector3) -> bool:
    var from := Vector2(her.x, her.z)
    var to := Vector2(goal_at.x, goal_at.z)
    var center := Vector2(him.x, him.z)
    if from.distance_to(center) < TOUCHING:
        return (to - from).normalized().dot((from - center).normalized()) > 0.3
    return Geometry2D.get_closest_point_to_segment(center, from, to).distance_to(center) > TOUCHING - 0.03


## Un cuadro del retroceso, sin dejar de mirarla. Las piernas van hacia atrás (stalker_pose.gd).
func step(delta: float) -> void:
    var to := (goal - _s.global_position).slide(Vector3.UP) if goal.is_finite() else Vector3.ZERO
    if to.length() < 0.06:
        goal = Vector3.INF
        _s.speed = 0.0
        _s.walk.settle(delta)
        return
    _s.speed = 0.0
    var way := to.normalized() * minf(PACE, to.length() / delta)
    var fall := 0.0 if _s.is_on_floor() else _s.velocity.y - Stalker.GRAVITY * delta
    _s.velocity = Vector3(way.x, fall, way.z)
    var before := _s.global_position
    _s.move_and_slide()
    if _s.global_position.distance_to(before) < PACE * delta * 0.15:
        goal = Vector3.INF   # topó con algo: hasta ahí no más
    _s.look.pose.stride = -PACE if way.dot(_s.facing()) < 0.0 else PACE
