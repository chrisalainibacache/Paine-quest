extends Interactable
## Primer encuentro con Skull (tren descarrilado). Volviendo de la caseta hacia el vagón, él cae de arriba a su espalda, se endereza, abre los
## brazos y grita. Queda ella más cerca de la puerta que él: corre, sube y adentro la traba (stalker_siege.gd). Si no pasó por la
## caseta, la escena parte al intentar subir. Si se mete a la caseta, ahí está a salvo; al volver, él cae otra vez.
## Vive sobre la puerta del vagón: mientras no haya pasado la escena, el toque de «ENTRAR» lo atiende este nodo y no la puerta.

const STALKER := preload("res://actors/enemies/stalker/stalker.gd")
const NAV := preload("res://actors/enemies/stalker/stalker_nav.gd")
const PUSH := preload("res://levels/kit/camera_push.gd")
## "" (todavía no), CHASE (la persigue en el tren) o DONE (dio la vuelta).
const STAGE := "stalker:train"
const CHASE := "chase"
const DONE := "done"
const NUDGED := "stalker:nudged"
const SEEN := "cinematic:skull_tren"
## Segundo de «caida» en que vuelve el control: él todavía tiene los brazos abiertos y no parte hasta bajarlos. Es la ventaja de ella.
const GIVE_BACK := 3.4
## Cámara que lo muestra de frente, respecto de donde cae (X va hacia donde está ella): de dónde a dónde se acerca, y a qué altura mira al
## aterrizar y al gritar.
const LENS_FROM := Vector3(3.3, 0.8, -0.25)
const LENS_TO := Vector3(2.55, 0.72, -0.2)
const LOW := Vector3(0.0, 0.75, 0.0)
const HIGH := Vector3(0.0, 1.5, 0.0)

@export var door_path: NodePath
## La aparición (live_cue.gd, «skull_tren»): termina con los dos parados en sus marcas. Sin ella, o apagada, corre `_scene`.
@export var scene: NodePath
## Bandera de haber pasado por la caseta: con ella la escena parte sola al caminar hacia el vagón.
@export var visit_first := ""
@export var visit_lines: PackedStringArray = []
## Isabella tiene que venir de más allá de esta x hacia el vagón.
@export var starts_at_x := 0.0
## Dónde cae él, detrás de ella; y dónde queda ella si la escena la pilló más cerca de él que eso. Son las marcas de la cinemática.
@export var isabella_mark := Vector3.ZERO
@export var skull_mark := Vector3.ZERO
## El cuerpo viene con la sala: así se carga con la pantalla en negro y no se pega un tirón cuando aparece.
@export var body: PackedScene
@export var lines: PackedStringArray = []

var skull: Stalker
var _nav: RefCounted
var _room: Room
var _player: Player
var _back := -1.0
var _armed := false


func _init() -> void:
    prompt = "ENTRAR"
    reach = 1.3


func _ready() -> void:
    super()
    set_physics_process(false)
    if GameState.get_flag(STAGE, "") != DONE and SceneLoader._instance != null:
        SceneLoader._instance.room_changed.connect(_on_arrived, CONNECT_ONE_SHOT)


func can_interact() -> bool:
    return _waiting() and not SceneLoader.just_arrived()


func _waiting() -> bool:
    return skull != null and not GameState.has_flag(STAGE)


func _on_arrived(room: Room) -> void:
    if not room.is_ancestor_of(self):
        return
    _room = room
    _player = SceneLoader._instance.player
    _nav = NAV.of(room)
    skull = STALKER.new()
    skull.player = _player
    skull.nav = _nav
    skull.visible = false
    room.get_node("Enemies").add_child(skull)
    set_physics_process(true)
    if GameState.get_flag(STAGE, "") == CHASE:
        Pursuit.thin_out(room, "")
        _back = 1.0
    else:
        get_node(door_path).remove_from_group("interactables")


func interact(_who: Player) -> void:
    if not GameState.has_flag(visit_first) and not GameState.has_flag(NUDGED):
        GameState.set_flag(NUDGED)
        Dialogue.say(Array(visit_lines))
        return
    await _start()


func _physics_process(delta: float) -> void:
    if skull == null or not is_instance_valid(skull):
        return
    if not _nav.ready:
        _nav.build()
        return
    if _waiting():
        _armed = _armed or _player.global_position.x > starts_at_x + 0.6
        if _armed and _can_start():
            _start()
        return
    if _back < 0.0 or SceneLoader.is_busy() or Dialogue.is_open():
        return
    _back -= delta
    if _back < 0.0:
        skull.fall_in(_room.to_global(skull_mark), false)


func _can_start() -> bool:
    return GameState.has_flag(visit_first) and _player.global_position.x < starts_at_x and _player.is_alive() and not _player.controls_locked \
        and not _player.is_hurt() and not _player.interaction.busy and not SceneLoader.is_busy() and not Dialogue.is_open()


func _start() -> void:
    Pursuit.safe_point()
    GameState.set_flag(STAGE, CHASE)
    get_node(door_path).add_to_group("interactables")
    Pursuit.thin_out(_room, "")
    var cue := get_node_or_null(scene) as LiveCue
    if cue != null and not cue.was_seen() and SceneLoader.cinematics_enabled and await cue.play():
        skull.appear_at(_room.to_global(skull_mark), 1.0)
        _place_her()
        _give_back()
        return
    CinematicGuard.begin(get_tree(), _player)
    _player.reset_motion()
    _player.combat.aiming = false
    _player.face_direction(_room.to_global(skull_mark) - _player.global_position, 1.0)
    Dialogue.hold()
    await _scene()
    GameState.set_flag(SEEN)
    Dialogue.release()
    CinematicGuard.end(get_tree(), _player)
    _give_back()


func _give_back() -> void:
    skull.process_mode = Node.PROCESS_MODE_INHERIT
    _player.controls_locked = false
    if not lines.is_empty():
        Dialogue.shout(Array(lines))


## Nunca queda pegada a él, y termina mirando hacia el vagón: el control vuelve listo para correr.
func _place_her() -> void:
    var him := _room.to_global(skull_mark)
    if _player.global_position.distance_to(him) < isabella_mark.distance_to(skull_mark):
        _player.global_position = _room.to_global(isabella_mark)
    _player.velocity = Vector3.ZERO
    _player.face_direction(_player.global_position - him, 1.0)
    _player.reset_motion()
    _room.pick_camera_for(_player)


## Suena arriba, cae y se lo mira de frente mientras se endereza y grita. Si la cámara de la sala alcanza a ver dónde cae, el lente recién
## cambia con el golpe.
func _scene() -> void:
    var spot := _room.to_global(skull_mark)
    var there := get_viewport().get_camera_3d()
    get_tree().call_group("hud", "hide")
    AudioDirector.hush(4.0)
    for i in 2:
        Sfx.play("heavy_step", spot + Vector3.UP * 4.0, 3.0, 0.03, 0.72)
        Sfx.play("impact_metal", spot + Vector3.UP * 4.0, -4.0, 0.03, 0.5)
        await get_tree().create_timer(0.42).timeout
    await get_tree().physics_frame   # el fondo pintado cambia en _process: si la cámara cambia después, sale un cuadro cruzado
    skull.process_mode = Node.PROCESS_MODE_ALWAYS
    skull.fall_in(spot)
    var lens := _build_lens(spot)
    var far := there == null or not there.is_position_in_frustum(spot + Vector3.UP * 1.2)
    if far:
        lens.make_current()
    while skull.phase == Stalker.Phase.FALL and skull.look.clip_time() < GIVE_BACK:
        var now: float = skull.look.clip_time()
        var hit: float = skull.look.LANDS_AT
        if now < hit + 0.1 and not far:
            PUSH.toward(_room, there, spot + Vector3.UP * 1.2, lerpf(1.0, 0.6, smoothstep(0.0, hit, now)))
        else:
            if not lens.current:
                PUSH.reset(_room, there)
                lens.make_current()
            _aim_lens(lens, spot, now - hit)
        await get_tree().physics_frame
    PUSH.reset(_room, there)
    _place_her()
    _room.get_active_camera().make_current()
    lens.queue_free()
    get_tree().call_group("hud", "show")


func _build_lens(spot: Vector3) -> Camera3D:
    var lens := Camera3D.new()
    lens.fov = 52.0
    add_child(lens)
    var warm := OmniLight3D.new()   # el fuego del tren, que le pega de costado
    warm.light_color = Color(1.0, 0.5, 0.2)
    warm.light_energy = 1.7
    warm.omni_range = 5.0
    lens.add_child(warm)
    warm.global_position = spot + _facing_her() * Vector3(1.6, 1.0, -1.3)
    warm.top_level = true
    _aim_lens(lens, spot, 0.0)
    return lens


## Se acerca despacio, sube la mirada cuando él se endereza y tiembla con el golpe y con el grito.
func _aim_lens(lens: Camera3D, spot: Vector3, since: float) -> void:
    var near := smoothstep(0.0, GIVE_BACK - 0.5, since)
    var up := smoothstep(0.45, 1.35, since)
    var shake := 0.07 * exp(-since * 5.0) * float(since >= 0.0) + 0.012 * smoothstep(1.1, 1.25, since)
    var jitter := Vector3(0.0, sin(since * 71.0), sin(since * 57.0 + 1.0)) * shake
    lens.look_at_from_position(spot + _facing_her() * LENS_FROM.lerp(LENS_TO, near) + jitter, spot + LOW.lerp(HIGH, up) + jitter * 0.5)


## Giro que lleva el eje X hacia donde está ella, visto desde él.
func _facing_her() -> Basis:
    var way := (isabella_mark - skull_mark).slide(Vector3.UP)
    return Basis(Vector3.UP, atan2(-way.z, way.x))
