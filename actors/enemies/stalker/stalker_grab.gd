extends RefCounted
## Skull engancha un cuerpo tendido por el tobillo y se lo lleva arrastrando: a Isabella cuando la mata y al ferroviario en el convoy.
## El cuerpo cuelga del gancho por un pie y la espalda lo sigue por el suelo, como con una cuerda.

enum Step { REACH, HOOK, TURN, DRAG }

const DEATH_CAMERA := preload("res://actors/enemies/stalker/stalker_death_camera.gd")
## Dónde tiene que quedar el tobillo frente a él para que el gancho baje justo ahí (medido en el clip).
const HOOK_SPOT := Vector3(0.40, 0.0, 1.61)
const HOOK_AT := 1.42
const TURN_AT := 2.25
const TURN_TIME := 0.75
const DRAG_RATE := 1.35
const FOOT := "LeftFoot"
const CHEST := "UpperChest"
## Alto de la espalda sobre el piso (m).
const BACK := 0.13
const SHOW_SECONDS := 5.2

var _stalker: Stalker
var _model: Node3D
var _skeleton: Skeleton3D
var _step := Step.REACH
var _time := 0.0
var _hooked := false
var _chest := Vector3.ZERO
var _from := Vector3.ZERO
var _yaw := 0.0
var _floor := 0.0
var _drag_direction := Vector3.ZERO
## Al soltar el cuerpo: metros por arrastrar (INF = hasta que se corte la escena) y a quién avisar.
var _left := INF
var _done := Callable()
var _wait := 0.0


func _init(stalker: Stalker) -> void:
    _stalker = stalker


## Isabella con poca vida: cae, la engancha y se la lleva. Es su muerte.
func take_player() -> void:
    var player := _stalker.player
    player.seize(_stalker.global_position, SHOW_SECONDS)
    begin(player.model, player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D, 0.95, INF)
    DEATH_CAMERA.begin(_stalker, player)


## `wait`: lo que demora el cuerpo en quedar tendido. `meters`: cuánto lo arrastra. `direction`: hacia dónde (cero = hacia los pies).
func begin(model: Node3D, skeleton: Skeleton3D, wait: float, meters: float, direction := Vector3.ZERO, done := Callable()) -> void:
    _model = model
    _skeleton = skeleton
    _wait = wait
    _left = meters
    _drag_direction = direction
    _done = done
    _hooked = false
    _time = 0.0
    _step = Step.REACH
    _from = _stalker.global_position
    _floor = _stalker.global_position.y
    _stalker._enter(Stalker.Phase.GRAB)
    _stalker._set_solid(false)
    _stalker.speed = 0.0


func active() -> bool:
    return _stalker.phase == Stalker.Phase.GRAB


## Segundos que le quedan antes de volver a perseguir (aproximado).
func seconds_left() -> float:
    if not active() or _left == INF:
        return 0.0
    var before: float = {Step.REACH: 4.5, Step.HOOK: 3.0 - minf(_time, 2.9), Step.TURN: 0.6, Step.DRAG: 0.0}[_step]
    return before + _left / (0.776 * DRAG_RATE)


func tick(delta: float) -> void:
    if not is_instance_valid(_model):
        _finish()
        return
    _time += delta
    match _step:
        Step.REACH: _reach(delta)
        Step.HOOK: _hook()
        Step.TURN: _turn()
        Step.DRAG: _drag(delta)
    if _hooked:
        _pull()


func _bone(bone: String) -> Vector3:
    return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).origin


## Se acerca hasta dejar el tobillo donde baja el gancho.
func _reach(delta: float) -> void:
    var foot := _bone(FOOT)
    var to := foot - _stalker.global_position
    to.y = 0.0
    if _time < _wait:
        if _time > 0.5:
            _stalker.look.play("quieto", 1.3, 0.3)
        return
    var yaw := atan2(to.x, to.z) - atan2(HOOK_SPOT.x, HOOK_SPOT.z)
    _stalker.look.rotation.y = lerp_angle(_stalker.look.rotation.y, yaw, 1.0 - exp(-7.0 * delta))
    var spot := foot - Basis(Vector3.UP, yaw) * HOOK_SPOT
    spot.y = _floor
    var gap := spot - _stalker.global_position
    var step: float = _stalker.data.walk_speed * _stalker.look.pace() * delta
    _stalker.look.move(_stalker.data.walk_speed)
    if gap.length() > step and _time < _wait + 2.0:
        _stalker.global_position += gap.normalized() * step
        return
    _stalker.global_position = spot
    _stalker.look.rotation.y = yaw
    _stalker.look.play("enganchar", 1.0, 0.2, 0.35)
    _step = Step.HOOK
    _time = 0.0


func _hook() -> void:
    var at: float = _stalker.look.clip_time()
    if not _hooked and at >= HOOK_AT:
        _hooked = true
        if _model.get_parent() is Player:
            _model.get_parent().set_physics_process(false)
            _model.get_node("../BlobShadow").visible = false
        _model.top_level = true
        _chest = _bone(CHEST)
        Sfx.play("bite", _stalker.look.hook(), 2.0, 0.04, 0.7)
        Sfx.play("gate_chain", _stalker.look.hook(), 0.0, 0.05, 1.0)
        _spray(_stalker.look.hook())
        Input.vibrate_handheld(140)
    if at >= TURN_AT:
        _step = Step.TURN
        _time = 0.0
        _yaw = _stalker.look.rotation.y
        var away := _drag_direction if _drag_direction != Vector3.ZERO else _bone(FOOT) - _bone(CHEST)
        _drag_direction = Vector3(away.x, 0.0, away.z).normalized()
        _stalker.look.play("arrastrar", DRAG_RATE, 0.45, 0.0)


## Sangre del tobillo. La cámara está encima: gotas chicas y redondas en vez del chorro común, que de cerca se ve en cuadrados.
func _spray(at: Vector3) -> void:
    var drop := SphereMesh.new()
    drop.radius = 0.016
    drop.height = 0.046
    drop.radial_segments = 6
    drop.rings = 3
    var red := StandardMaterial3D.new()
    red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    red.albedo_color = Color(0.4, 0.015, 0.015)
    drop.material = red
    var burst := BloodBurst.new()
    burst.amount = 46
    burst.mesh = drop
    burst.direction = Vector3.UP
    burst.spread = 55.0
    burst.initial_velocity_min = 0.9
    burst.initial_velocity_max = 2.8
    burst.scale_amount_min = 0.5
    burst.scale_amount_max = 1.5
    burst.particle_flag_align_y = true
    _stalker.get_parent().add_child(burst)
    burst.global_position = at
    burst.emitting = true
    burst.finished.connect(burst.queue_free)


## Da media vuelta sin soltar.
func _turn() -> void:
    var k := smoothstep(0.0, 1.0, _time / TURN_TIME)
    var goal := atan2(_drag_direction.x, _drag_direction.z)
    _stalker.look.rotation.y = _yaw + angle_difference(_yaw, goal) * k
    if _time >= TURN_TIME:
        _step = Step.DRAG
        _time = 0.0


func _drag(delta: float) -> void:
    var step := 0.776 * DRAG_RATE * delta
    var nav: RefCounted = _stalker.nav
    if _left == INF and nav.ready and nav.free_run(_stalker.global_position, _drag_direction, 1.0) < 0.6:
        return   # llegó a un muro: se queda tirando ahí
    _stalker.global_position += _drag_direction * step
    _left -= step
    if fmod(_time, 1.1) < delta:
        Sfx.play("step_gravel", _model.global_position, -8.0, 0.2, 0.6)
    if _left <= 0.0:
        _finish()


## El pie va en el gancho; el pecho lo sigue por el piso a la distancia del cuerpo.
func _pull() -> void:
    var hook: Vector3 = _stalker.look.hook()
    hook.y = maxf(hook.y - 0.04, _floor + 0.1)
    var foot_local := _model.global_transform.affine_inverse() * _bone(FOOT)
    var chest_local := _model.global_transform.affine_inverse() * _bone(CHEST)
    var length := foot_local.distance_to(chest_local)
    var drop := _floor + BACK - hook.y
    var flat := Vector3(_chest.x - hook.x, 0.0, _chest.z - hook.z)
    flat = flat.normalized() if flat.length() > 0.01 else -_stalker.facing()
    _chest = hook + flat * sqrt(maxf(length * length - drop * drop, 0.01)) + Vector3.UP * drop
    var turn := _frame(_chest - hook) * _frame(chest_local - foot_local).inverse()
    _model.global_transform = Transform3D(turn, hook - turn * foot_local)


## Base con el eje X a lo largo del cuerpo y el Y lo más hacia arriba posible.
static func _frame(along: Vector3) -> Basis:
    var x := along.normalized()
    var z := x.cross(Vector3.UP).normalized()
    return Basis(x, z.cross(x), z)


func _finish() -> void:
    _hooked = false
    _stalker._set_solid(true)
    if _done.is_valid():
        _done.call()
    _stalker.scan(0.8)
