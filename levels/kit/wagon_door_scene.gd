extends RefCounted
## Lo que Isabella hace con las manos en la puerta del vagón (stalker_siege.gd): entra corriendo, se da vuelta y la cierra empujando la hoja;
## después toma el fierro que está apoyado al lado y lo calza en los dos soportes. Cada mano sigue el punto real de la hoja o del fierro, así
## nada salta. Las medidas van respecto de la puerta: x hacia adentro del coche, z a lo largo del muro.

const HAND_WORK := preload("res://actors/player/hand_work.gd")
const FACE_LOOK := preload("res://actors/shared/face_look.gd")
const OPEN := 1.32
## Segundos: cerrar, y el momento del portazo; poner el fierro, y el momento en que calza.
const SHUT_LENGTH := 2.05
const SLAM := 1.5
const BAR_LENGTH := 2.55
const SEATED := 1.7
## De dónde toma el fierro cada mano (sobre el largo de la barra).
const GRIP_RIGHT := 0.25
const GRIP_LEFT := -0.36

var _player: Player
var _door: Node3D
var _work: SkeletonModifier3D
var _bar: Node3D
var _origin: Vector3
var _time := 0.0
var _step := ""


func _init(player: Player, door: Node3D, bar: Node3D, origin: Vector3) -> void:
    _player = player
    _door = door
    _bar = bar
    _origin = origin
    _work = HAND_WORK.of(player)


## Apoyado en el muro, al lado de la puerta.
static func leaning(origin: Vector3) -> Transform3D:
    return _along(origin + Vector3(0.30, 0.02, -0.86), origin + Vector3(0.05, 1.40, -0.78))


## Calzado en los soportes.
static func seated(origin: Vector3) -> Transform3D:
    return _along(origin + Vector3(0.095, 1.097, 0.71), origin + Vector3(0.095, 1.097, -0.71))


static func _along(from: Vector3, to: Vector3) -> Transform3D:
    var x := (to - from).normalized()
    var z := x.cross(Vector3.UP if absf(x.y) < 0.8 else Vector3.LEFT).normalized()
    return Transform3D(Basis(x, z.cross(x), z), (from + to) * 0.5)


func start(step: String) -> void:
    _step = step
    _time = 0.0
    _player.controls_locked = true
    _player.hands_full = true   # sin el arma en la mano
    _player.get_tree().call_group("hud", "hide")
    _player.reset_motion()


func time() -> float:
    return _time


## Avanza la escena. Devuelve false cuando terminó.
func tick(delta: float) -> bool:
    _time += delta
    _player.controls_locked = true
    match _step:
        "shut":
            _shut()
            return _time < SHUT_LENGTH
        "bar":
            _place()
            return _time < BAR_LENGTH
        "unbar":
            _take_out()
            return _time < BAR_LENGTH - 0.6
    return false


func finish() -> void:
    _work.drop()
    _player.hands_full = false
    _player.get_tree().call_group("hud", "show")
    _player.velocity = Vector3.ZERO
    _player.reset_motion()
    FACE_LOOK.of(_skeleton(), _player.model).release()
    _step = ""


func _skeleton() -> Skeleton3D:
    return _player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D


# --- Cerrar la puerta ------------------------------------------------------------------------------------------------

func _shut() -> void:
    var t := _time
    var swing := smoothstep(0.92, SLAM, t)
    swing *= swing * 0.35 + 0.65   # parte pesada y termina de golpe
    _door.open_to(lerpf(OPEN, 0.0, swing))
    # Entra corriendo, frena, se da vuelta y vuelve sobre la hoja.
    var x := lerpf(0.25, 1.32, smoothstep(0.0, 0.6, t))
    x = lerpf(x, 0.62, smoothstep(0.78, SLAM - 0.05, t))
    var z := lerpf(0.0, -0.02, smoothstep(0.0, 0.6, t))
    z = lerpf(z, 0.06, smoothstep(0.7, 1.3, t))
    _stand(Vector3(x, 0.0, z))
    var turn := smoothstep(0.42, 0.86, t)
    _player.model.rotation.y = lerp_angle(PI / 2.0, -PI / 2.0 + 0.001, turn)
    if t < 0.5:
        _walk("Sprint", 0.85)
    elif t < 0.72:
        _walk("Idle", 1.0)
    elif t < SLAM - 0.05:
        _walk("Walk", 1.15)
    else:
        _walk("Idle", 1.0)
    FACE_LOOK.of(_skeleton(), _player.model).look_at_point(_origin + Vector3(-1.2, 1.6, 0.0))
    # La izquierda toma el canto de la hoja y la trae; la derecha entra a empujar cuando ya la tiene de frente. Con el portazo, las dos aprietan.
    var normal: Vector3 = _door.leaf_normal()
    var let_go := 1.0 - smoothstep(SLAM + 0.28, SHUT_LENGTH - 0.05, t)
    var fold := Vector3.UP * 0.9 - normal * 0.45
    _work.hand("Left", _door.on_leaf(lerpf(0.9, 0.42, smoothstep(1.05, 1.4, t)), 1.18, 0.035), fold, -normal, "flat", smoothstep(0.74, 0.96, t) * let_go)
    _work.hand("Right", _door.on_leaf(0.8, 1.22, 0.035), fold, -normal, "flat", smoothstep(1.08, 1.34, t) * let_go)
    _work.lean = 14.0 * smoothstep(1.0, SLAM, t) * let_go


# --- Poner el fierro -------------------------------------------------------------------------------------------------

func _place() -> void:
    var t := _time
    var carried := _along(_origin + Vector3(0.42, 0.98, 0.56), _origin + Vector3(0.40, 1.28, -0.84))
    var above := _along(_origin + Vector3(0.10, 1.25, 0.71), _origin + Vector3(0.10, 1.25, -0.71))
    var keys := [[0.0, leaning(_origin)], [0.62, leaning(_origin)], [1.08, carried], [1.5, above], [SEATED, seated(_origin)], [99.0, seated(_origin)]]
    _bar.global_transform = _between(keys, t)
    var spot := Vector3(0.98, 0.0, -0.05).lerp(Vector3(0.66, 0.0, -0.34), smoothstep(0.0, 0.45, t))
    spot = spot.lerp(Vector3(0.62, 0.0, 0.10), smoothstep(0.72, 1.3, t)).lerp(Vector3(0.86, 0.0, 0.12), smoothstep(2.1, BAR_LENGTH, t))
    _stand(spot)
    var aside := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.7, 1.15, t))
    _player.model.rotation.y = lerp_angle(_player.model.rotation.y, -PI / 2.0 - 0.75 * aside, 0.25)
    _walk("Walk" if t < 0.42 or (t > 0.78 and t < 1.22) or t > 2.1 else "Idle", 0.8 if t < 2.0 else -0.7)
    var let_go := 1.0 - smoothstep(2.0, BAR_LENGTH - 0.15, t)
    _grip(smoothstep(0.12, 0.55, t) * let_go, smoothstep(0.72, 1.06, t) * let_go)
    _work.lean = (16.0 * smoothstep(0.1, 0.5, t) * (1.0 - smoothstep(0.65, 1.0, t)) + 13.0 * smoothstep(1.2, SEATED, t)) * let_go
    FACE_LOOK.of(_skeleton(), _player.model).look_at_point(_bar.global_position if t < 2.1 else _origin + Vector3(-1.0, 1.6, 0.0))


## Al revés: lo levanta de los soportes y lo deja apoyado donde estaba.
func _take_out() -> void:
    var t := _time
    var above := _along(_origin + Vector3(0.12, 1.25, 0.71), _origin + Vector3(0.12, 1.25, -0.71))
    var carried := _along(_origin + Vector3(0.42, 0.98, 0.56), _origin + Vector3(0.40, 1.28, -0.84))
    var keys := [[0.0, seated(_origin)], [0.45, seated(_origin)], [0.75, above], [1.1, carried], [1.6, leaning(_origin)], [99.0, leaning(_origin)]]
    _bar.global_transform = _between(keys, t)
    _stand(Vector3(0.70, 0.0, 0.06).lerp(Vector3(0.7, 0.0, -0.3), smoothstep(0.9, 1.4, t)))
    _player.model.rotation.y = lerp_angle(_player.model.rotation.y, -PI / 2.0 - 0.6 * smoothstep(0.9, 1.4, t), 0.25)
    _walk("Walk" if t > 0.95 and t < 1.4 else "Idle", 0.8)
    var let_go := 1.0 - smoothstep(1.62, 1.9, t)
    _grip(smoothstep(0.0, 0.4, t) * let_go, smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(1.05, 1.3, t)))
    _work.lean = 12.0 * smoothstep(0.0, 0.4, t) * let_go


## Las dos manos sobre la barra, por arriba.
func _grip(right: float, left: float) -> void:
    var bar := _bar.global_transform
    var upright := absf(bar.basis.x.y)
    var ahead := Vector3(-1.0, -0.45, 0.0).normalized()
    var fingers := ahead.lerp(Vector3(-0.75, 0.25, 0.65).normalized(), upright)
    var palm := Vector3(-0.35, -1.0, 0.0).normalized().lerp(Vector3(-0.6, -0.1, -0.8).normalized(), upright)
    _work.hand("Right", bar * Vector3(GRIP_RIGHT, 0, 0), fingers, palm, "bar", right)
    _work.hand("Left", bar * Vector3(GRIP_LEFT, 0, 0), ahead, Vector3(-0.35, -1.0, 0.0), "bar", left)


# --- Cuerpo ----------------------------------------------------------------------------------------------------------

func _stand(spot: Vector3) -> void:
    _player.global_position = Vector3(_origin.x + spot.x, _player.global_position.y, _origin.z + spot.z)
    _player.velocity = Vector3.ZERO


func _walk(clip: String, rate: float) -> void:
    if _player.get_current_animation() != clip or not _player.is_in_action():
        _player.play_action(clip, 9.0)
    _player.anim.speed_scale = rate


static func _between(keys: Array, t: float) -> Transform3D:
    for i in range(1, keys.size()):
        if t <= keys[i][0]:
            var k := smoothstep(keys[i - 1][0], keys[i][0], t)
            return (keys[i - 1][1] as Transform3D).interpolate_with(keys[i][1], k)
    return keys[-1][1]
