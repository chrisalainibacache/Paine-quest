extends RefCounted
## Cómo camina Skull: sigue el camino de la grilla, gira con límite y sale si queda trabado contra algo. El cuerpo avanza a tirones, como
## el paso (stalker_look.pace): carga el peso en cada pisada y después empuja.

const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")
const REPATH := 0.28
const LOOK_AHEAD := 5.0

var _stalker: Stalker
var _path := PackedVector3Array()
var _index := 0
var _repath := 0.0
var _stuck := 0.0
## Lo que de verdad avanza (m/s, sin el vaivén del paso): los pies van a ese ritmo.
var _rate := 0.0


func _init(stalker: Stalker) -> void:
    _stalker = stalker


## Rumbo hacia Isabella: derecho si no hay nada entremedio, si no por el camino de la grilla.
func wish(delta: float, to: Vector3) -> Vector3:
    var nav := _stalker.nav
    var at := _stalker.global_position
    if not nav.ready:
        _stalker.path_left = to.length()
        return to
    _repath -= delta
    if _repath <= 0.0:
        _repath = REPATH
        _path = nav.path(at, _stalker.player.global_position)
        _stalker.path_left = 0.0
        for i in range(1, _path.size()):
            _stalker.path_left += _path[i - 1].distance_to(_path[i])
        _index = MOVES.farthest_visible(nav, at, _path, LOOK_AHEAD)
    if _path.is_empty() or (_stalker.path_left < 1.2 and absf(to.y) < Stalker.LEVEL):
        return to
    while _index < _path.size() - 1 and Vector2(_path[_index].x - at.x, _path[_index].z - at.z).length() < 0.4:
        _index += 1
    return _path[_index] - at


## Gira hacia `direction` sin pasarse de esa velocidad. Devuelve lo que le falta (radianes).
func turn_to(direction: Vector3, degrees_per_second: float, delta: float) -> float:
    if Vector2(direction.x, direction.z).length() < 0.05:
        return 0.0
    var look := _stalker.look
    var target := atan2(direction.x, direction.z)
    var most := deg_to_rad(degrees_per_second) * delta
    look.rotation.y += clampf(angle_difference(look.rotation.y, target), -most, most)
    var left := angle_difference(look.rotation.y, target)
    look.pose.turn_left(left)
    return absf(left)


## Avanza hacia donde mira el cuerpo y gira con límite: para darse vuelta da pasos cortos en arco, no gira en el sitio.
func advance(delta: float, direction: Vector3, top: float) -> void:
    var data := _stalker.data
    var turn := lerpf(data.turn_standing, data.turn_walking, clampf(_stalker.speed / data.walk_speed, 0.0, 1.0))
    var off := turn_to(direction, turn, delta)
    var goal := top * clampf(1.0 - (off - 0.2) / deg_to_rad(80.0), 0.3, 1.0)
    _stalker.speed = move_toward(_stalker.speed, goal, (data.acceleration if goal > _stalker.speed else data.brake) * delta)
    var before := _stalker.global_position
    var pace: float = _stalker.look.pace()
    slide(delta)
    var after := _stalker.global_position
    var gone := Vector2(after.x - before.x, after.z - before.z).length() / delta / maxf(pace, 0.1)
    _rate = lerpf(_rate, minf(gone, _stalker.speed), 1.0 - exp(-8.0 * delta))
    _stalker.look.move(_rate)
    # Trabado contra algo: camino nuevo y vuelta a partir.
    _stuck = _stuck + delta if top > 1.0 and gone < 0.3 and off < 0.4 else 0.0
    if _stuck > 0.7:
        _stuck = 0.0
        _stalker.speed = 0.0
        _repath = 0.0
        MOVES.unstick(_stalker)


func slide(delta: float) -> void:
    var forward := _stalker.facing()
    var fall := 0.0 if _stalker.is_on_floor() else _stalker.velocity.y - Stalker.GRAVITY * delta
    var speed: float = _stalker.speed * _stalker.look.pace()
    _stalker.velocity = Vector3(forward.x * speed, fall, forward.z * speed)
    _stalker.move_and_slide()


## Frena donde está.
func settle(delta: float) -> void:
    _stalker.speed = move_toward(_stalker.speed, 0.0, _stalker.data.brake * delta)
    slide(delta)
