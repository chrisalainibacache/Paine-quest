extends Node3D
## Skull aparece por primera vez en el patio (costado del convoy): un ferroviario viene corriendo y gritando, Skull le cae detrás desde el
## techo del vagón, lo bota de un golpe, lo engancha del pie y se lo lleva. Isabella nunca pierde el control: ese rato es su ventaja para
## llegar al galpón. Parte solo si ya tiene la llave, y calcula cuándo para que se vea desde la cámara de la sala.

const LOOK := preload("res://levels/kit/civilian_look.gd")
const RUN_SPEED := 3.9
const FALL_FROM_ROOF := 0.69
const LOOK_BACK := 0.35
const STRIKE_AT := 0.72
const THROW := 1.35

## Bandera que dice que ya tiene la llave.
@export var requires_flag := ""
@export var keep_infected := ""
## Isabella tiene que haber pasado (o estar por pasar) esta x para que se vea en cámara.
@export var seen_from_x := 0.0
## Recorrido del ferroviario; el último punto es donde lo alcanza.
@export var points: PackedVector3Array = []
@export var roof := Vector3.ZERO
@export var landing := Vector3.ZERO
@export var drag_meters := 3.4
@export var lines: PackedStringArray = []
@export var after_lines: PackedStringArray = []

enum Step { WAIT, RUN, TURN, STRIKE, THROWN, DONE }

var step := Step.WAIT
var _man: Node3D
var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _next := 1
var _time := 0.0
var _stalker: Stalker
var _length := 0.0
var _dropped := false


func _ready() -> void:
    if Pursuit.is_awake() or not GameState.has_flag(requires_flag) or SceneLoader._instance == null:
        set_physics_process(false)
        return
    for i in range(1, points.size()):
        _length += points[i - 1].distance_to(points[i])
    _build_man()
    SceneLoader._instance.room_changed.connect(_on_arrived, CONNECT_ONE_SHOT)


## Pantalla en negro todavía: la sala queda con un solo infectado y se fija el punto de reintento.
func _on_arrived(room: Room) -> void:
    if not room.is_ancestor_of(self):
        return
    Pursuit.thin_out(room, keep_infected)
    Pursuit.safe_point()


func _build_man() -> void:
    _man = Node3D.new()
    _man.name = "Railwayman"
    _man.visible = false
    add_child(_man)
    var model := LOOK.build_model(_man, "prisoner", ["Orange"], [Color(0.9, 0.38, 0.08)])
    _skeleton = LOOK.find_skeleton(model)
    _anim = AnimationPlayer.new()
    _man.add_child(_anim)
    _anim.root_node = _anim.get_path_to(model)
    _anim.add_animation_library(&"z", LOOK.library_for(model, _skeleton, PackedStringArray(["Sprint", "Idle"])))
    _anim.add_animation_library(&"i", Infected.LIBRARY.get_for(model, _skeleton))


func _physics_process(delta: float) -> void:
    _time += delta
    match step:
        Step.WAIT: _wait()
        Step.RUN: _run(delta)
        Step.TURN: _turn(delta)
        Step.STRIKE: _strike()
        Step.THROWN: _fly(delta)


func _wait() -> void:
    var player := get_tree().get_first_node_in_group("player") as Player
    _stalker = Pursuit.body()
    if player == null or _stalker == null or not is_instance_valid(_stalker) or SceneLoader.is_busy() or Dialogue.is_open() or player.controls_locked:
        return
    # Donde estará cuando le caiga encima: así la cámara que la sigue alcanza a mostrarlo, vaya corriendo o caminando.
    if player.global_position.x + player.velocity.x * _length / RUN_SPEED < seen_from_x:
        return
    Pursuit.start_with_scene()
    _go(Step.RUN)
    _man.position = points[0]
    _man.visible = true
    _anim.play("z/Sprint")
    Sfx.play("door_metal", to_global(points[0]), 0.0)
    Dialogue.shout(Array(lines))


func _go(next: Step) -> void:
    step = next
    _time = 0.0


func _run(delta: float) -> void:
    var left := _man.position.distance_to(points[_next])
    for i in range(_next + 1, points.size()):
        left += points[i - 1].distance_to(points[i])
    if not _dropped and left <= RUN_SPEED * FALL_FROM_ROOF:
        _dropped = true
        _stalker.landed.connect(_on_landed, CONNECT_ONE_SHOT)
        _stalker.drop_from(roof, landing, Vector3.LEFT)
    var to := points[_next] - _man.position
    var move := RUN_SPEED * delta
    if to.length() <= move:
        _man.position = points[_next]
        _next += 1
        if _next >= points.size():
            _next = points.size() - 1
            _anim.play("z/Idle", 0.15)
            _go(Step.TURN)
        return
    _man.position += to.normalized() * move
    _man.rotation.y = lerp_angle(_man.rotation.y, atan2(to.x, to.z), 1.0 - exp(-10.0 * delta))


func _on_landed() -> void:
    _stalker.hold_for_scene()
    _stalker.look.pose.gaze = _man.global_position + Vector3.UP * 1.2
    AudioDirector.hush(1.2)


## Se da vuelta a mirar qué cayó.
func _turn(delta: float) -> void:
    var to := landing - _man.position
    _man.rotation.y = lerp_angle(_man.rotation.y, atan2(to.x, to.z), 1.0 - exp(-12.0 * delta))
    if _time < LOOK_BACK or _stalker.phase != Stalker.Phase.SCENE:
        return
    _go(Step.STRIKE)
    _stalker.look.play("golpe", 1.15, 0.2, 0.0)
    _stalker.look.pose.mouth = 1.0
    Sfx.play("creature_roar_far", _stalker.global_position + Vector3.UP * 2.0, 5.0, 0.02, 0.95)
    if not GameState.has_flag("seen:muchacha_runs"):
        GameState.set_flag("seen:muchacha_runs")


func _strike() -> void:
    var k := clampf(_time / STRIKE_AT, 0.0, 1.0)
    # Medio paso adelante, lo justo para que el gancho llegue.
    var reach := _man.global_position + (_stalker.global_position - _man.global_position).normalized() * 1.5
    _stalker.global_position = _stalker.global_position.lerp(Vector3(reach.x, _stalker.global_position.y, reach.z), k * 0.12)
    if k < 1.0:
        return
    _go(Step.THROWN)
    _anim.play("i/Hit_Knockback", 0.06)
    Sfx.play("hit_heavy", _man.global_position + Vector3.UP, 3.0, 0.04, 0.8)
    Sfx.play("death", _man.global_position + Vector3.UP, 3.0, 0.03, 1.12)
    BloodBurst.spawn(get_parent(), _man.global_position + Vector3.UP * 1.2, Vector3.LEFT, 1.4)
    Input.vibrate_handheld(120)
    _stalker.grab.begin(_man, _skeleton, 0.95, drag_meters, Vector3.RIGHT, _let_go)
    if not after_lines.is_empty():
        Dialogue.shout(Array(after_lines))


## Sale despedido hacia Isabella.
func _fly(delta: float) -> void:
    var k := clampf(_time / 0.5, 0.0, 1.0)
    if k < 1.0:
        _man.position += Vector3.LEFT * THROW * 2.0 * (1.0 - k) / 0.5 * delta
    else:
        _go(Step.DONE)
        set_physics_process(false)


## Lo suelta lejos, en lo oscuro: el cuerpo queda ahí.
func _let_go() -> void:
    Sfx.play("fall", _man.global_position, -4.0)
