extends Node3D
## Skull aparece por primera vez en el patio (costado del convoy). Un ferroviario llega corriendo, se da vuelta a mirar y se cae; detrás, de
## lo oscuro de la misma reja, sale Skull caminando sin apuro. Se planta sobre él, abre los brazos y le grita a Isabella. Esos segundos los muestra la cámara
## del otro lado y ella no se puede mover; después recupera el control mientras él engancha al hombre y se lo lleva: ese rato es su ventaja
## para llegar al galpón. Parte solo si ya tiene la llave.

const LOOK := preload("res://levels/kit/civilian_look.gd")
const PUSH := preload("res://levels/kit/camera_push.gd")
const DOOR := preload("res://actors/enemies/stalker/stalker_door.gd")
const RUN_SPEED := 3.1
const LOOK_BACK := 0.4
## Segundos que Skull viene atrás del hombre.
const BEHIND := 0.35
const FALL_BACK := 1.1

## Bandera que dice que ya tiene la llave.
@export var requires_flag := ""
@export var keep_infected := ""
## Isabella tiene que haber pasado esta x: ya está en el patio y no al lado de la puerta por la que llegó.
@export var seen_from_x := 0.0
## Recorrido del ferroviario; el último punto es donde se cae.
@export var points: PackedVector3Array = []
## De dónde sale Skull y dónde se planta.
@export var skull_from := Vector3.ZERO
@export var skull_mark := Vector3.ZERO
## Reja por la que salen los dos (nombre del marcador de llegada) y su tamaño: queda abierta mientras dura la escena y se tranca al cerrarse.
@export var gate_spawn := ""
@export var gate_size := Vector2(2.2, 2.6)
@export var gate_haze := Color(0.21, 0.045, 0.045)
## Cámara de la sala que los muestra de frente.
@export var front_camera := ""
@export var drag_meters := 2.2
@export var lines: PackedStringArray = []
@export var after_lines: PackedStringArray = []

enum Step { WAIT, RUN, TURN, FALL, ROAR, TAKEN, DONE }

var step := Step.WAIT
var _man: Node3D
var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _next := 1
var _time := 0.0
var _clock := 0.0
var _stalker: Stalker
var _player: Player
var _before: Camera3D
var _front: Camera3D
var _close := 1.0
var _walking := false
var _gate: Node3D


func _init() -> void:
    process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
    if Pursuit.is_awake() or not GameState.has_flag(requires_flag) or SceneLoader._instance == null:
        set_physics_process(false)
        return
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
    _clock += delta
    if step != Step.WAIT and not _walking and _clock >= BEHIND:
        _walking = true
        _stalker.process_mode = Node.PROCESS_MODE_PAUSABLE   # los demás quedan quietos mientras dura la escena
        _stalker.walk_in(to_global(skull_from), to_global(skull_mark))
        _stalker.roared.connect(_give_back, CONNECT_ONE_SHOT)
    if step in [Step.RUN, Step.TURN, Step.FALL, Step.ROAR]:
        _push_in(delta)
    match step:
        Step.WAIT: _wait()
        Step.RUN: _run(delta)
        Step.TURN: _turn(delta)
        Step.FALL: _fall(delta)


func _wait() -> void:
    _player = get_tree().get_first_node_in_group("player") as Player
    _stalker = Pursuit.body()
    if _player == null or _stalker == null or not is_instance_valid(_stalker) or SceneLoader.is_busy() or Dialogue.is_open() or _player.controls_locked \
            or _player.is_down() or _player.interaction.busy or to_local(_player.global_position).x < seen_from_x:
        return
    Pursuit.start_with_scene()
    _go(Step.RUN)
    _clock = 0.0
    _take_control()
    # El corte de cámara tapa el cambio de la reja dibujada por esta: nadie la ve abrirse sola.
    _gate = DOOR.at_marker(SceneLoader._instance.room, (SceneLoader._instance.room.get_node("Spawns/" + gate_spawn) as Node3D).global_transform, gate_size, gate_haze)
    _gate.swing(true, 0.0)
    _man.position = points[0]
    _man.visible = true
    _anim.play("z/Sprint")
    Sfx.play("door_metal", to_global(points[0]), 0.0)
    Dialogue.shout(Array(lines))
    if not GameState.has_flag("seen:muchacha_runs"):
        GameState.set_flag("seen:muchacha_runs")


func _take_control() -> void:
    CinematicGuard.begin(get_tree(), _player)
    get_tree().call_group("hud", "hide")
    var to := to_global(skull_mark) - _player.global_position
    _player.reset_motion()
    _player.face_direction(Vector3(to.x, 0.0, to.z).normalized(), 1.0)
    _before = get_viewport().get_camera_3d()
    _front = SceneLoader._instance.room.get_node("Cameras/" + front_camera).get_camera()
    _front.make_current()


## La cámara se va cerrando sobre él desde que se planta: llena la pantalla justo al abrir los brazos.
func _push_in(delta: float) -> void:
    var arrived := _stalker.phase == Stalker.Phase.ROAR
    _close = lerpf(_close, 0.46 if arrived else 0.72, 1.0 - exp(-(2.2 if arrived else 0.9) * delta))
    PUSH.toward(SceneLoader._instance.room, _front, to_global(skull_mark) + Vector3.UP * lerpf(1.0, 1.5, inverse_lerp(1.0, 0.46, _close)), _close)


## Terminó de gritar: vuelve la cámara y el control, y él engancha al hombre.
func _give_back() -> void:
    CinematicGuard.end(get_tree(), _player)
    PUSH.reset(SceneLoader._instance.room, _front)
    _stalker.process_mode = Node.PROCESS_MODE_INHERIT
    _gate.swing(false, 0.7)
    Sfx.play("door_metal", _gate.global_position + Vector3.UP, 0.0, 0.03, 0.8)
    get_tree().call_group("hud", "show")
    if is_instance_valid(_before):
        _before.make_current()
    _player.controls_locked = false
    _go(Step.TAKEN)
    _stalker.grab.begin(_man, _skeleton, 0.0, drag_meters, Vector3.RIGHT, _let_go)
    if not after_lines.is_empty():
        Dialogue.shout(Array(after_lines))


func _go(next: Step) -> void:
    step = next
    _time = 0.0


func _run(delta: float) -> void:
    var to := points[_next] - _man.position
    var move := RUN_SPEED * delta
    if to.length() <= move:
        _man.position = points[_next]
        _next += 1
        if _next >= points.size():
            _next = points.size() - 1
            _anim.play("z/Idle", 0.2)
            _go(Step.TURN)
        return
    _man.position += to.normalized() * move
    _man.rotation.y = lerp_angle(_man.rotation.y, atan2(to.x, to.z), 1.0 - exp(-10.0 * delta))


## Se da vuelta a mirar si lo sigue.
func _turn(delta: float) -> void:
    var to := skull_mark - _man.position
    _man.rotation.y = lerp_angle(_man.rotation.y, atan2(to.x, to.z), 1.0 - exp(-11.0 * delta))
    if _time < LOOK_BACK:
        return
    _go(Step.FALL)
    _anim.play("i/Hit_Knockback", 0.12)
    Sfx.play("death", _man.global_position + Vector3.UP, 1.0, 0.03, 1.12)


## Retrocede, se enreda y cae de espaldas.
func _fall(delta: float) -> void:
    var k := clampf(_time / 0.6, 0.0, 1.0)
    if k < 1.0:
        _man.position += Vector3.LEFT * FALL_BACK * 2.0 * (1.0 - k) / 0.6 * delta
        return
    Sfx.play("fall", _man.global_position, 0.0)
    _go(Step.ROAR)


## Lo suelta lejos, en lo oscuro: el cuerpo queda ahí.
func _let_go() -> void:
    Sfx.play("fall", _man.global_position, -4.0)
    _go(Step.DONE)
    set_physics_process(false)


## La sala se fue a mitad de la escena (no debería): nadie queda tomado.
func _exit_tree() -> void:
    if step in [Step.RUN, Step.TURN, Step.FALL, Step.ROAR] and is_instance_valid(_player):
        CinematicGuard.end(get_tree(), _player)
        _player.controls_locked = false
