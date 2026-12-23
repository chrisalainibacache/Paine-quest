extends Interactable
## Primer encuentro con Skull (tren descarrilado). La puerta del vagón está trabada y se abre haciendo palanca con el fierro que hay en el
## suelo: al tomarlo se guarda el punto de reintento, corre la cinemática y Skull queda de frente. Isabella corre al vagón con el fierro y
## adentro traba la puerta (stalker_siege.gd). Si se mete a la caseta o vuelve atrás, ahí está a salvo; al volver, él viene otra vez.

const HELD_BAR := preload("res://levels/kit/held_bar.gd")
const STALKER := preload("res://actors/enemies/stalker/stalker.gd")
const NAV := preload("res://actors/enemies/stalker/stalker_nav.gd")
## "" (todavía no), CHASE (la persigue en el tren) o DONE (dio la vuelta).
const STAGE := "stalker:train"
const CHASE := "chase"
const DONE := "done"
const NUDGED := "stalker:nudged"
const SEEN := "cinematic:skull_tren"
## La cinemática (hilo de escenas). Mientras no exista, corre `_stand_in`.
const VIDEO := "res://assets/video/skull_tren.ogv"

## Puerta que se abre con el fierro (como en bar_latch.gd).
@export var lock_id := ""
## Donde queda cada uno al volver el control, y hacia dónde mira ella.
@export var isabella_mark := Vector3.ZERO
@export var skull_mark := Vector3.ZERO
@export var toward := Vector3.LEFT
@export var roof := Vector3.ZERO
## Cámara de la sala que muestra el lado de Skull (para el reemplazo de la cinemática).
@export var skull_camera := ""
## El cuerpo viene con la sala: así se carga con la pantalla en negro y no se pega un tirón cuando aparece.
@export var body: PackedScene
@export var lines: PackedStringArray = []
## Antes de la caseta (donde se guarda), Leo propone revisarla; la segunda vez Isabella toma el fierro igual.
@export var visit_first := ""
@export var visit_lines: PackedStringArray = []

var skull: Stalker
var _nav: RefCounted
var _room: Room
var _back := -1.0


func _init() -> void:
    prompt = "TOMAR EL FIERRO"
    reach = 1.2


func _ready() -> void:
    super()
    if not GameState.has_flag(HELD_BAR.TAKEN):
        var bar := HELD_BAR.make_mesh()
        bar.name = "Bar"
        bar.position.y = 0.04
        bar.rotation.y = 0.35
        add_child(bar)
    if GameState.get_flag(STAGE, "") != DONE and SceneLoader._instance != null:
        SceneLoader._instance.room_changed.connect(_on_arrived, CONNECT_ONE_SHOT)


func can_interact() -> bool:
    return not GameState.has_flag(HELD_BAR.TAKEN)


func _on_arrived(room: Room) -> void:
    if not room.is_ancestor_of(self):
        return
    _room = room
    _nav = NAV.of(room)
    skull = STALKER.new()
    skull.player = SceneLoader._instance.player
    skull.nav = _nav
    skull.visible = false
    room.get_node("Enemies").add_child(skull)
    HELD_BAR.sync(skull.player)
    if GameState.get_flag(STAGE, "") == CHASE:
        Pursuit.thin_out(room, "")
        _back = 1.6


func interact(player: Player) -> void:
    if not visit_first.is_empty() and not GameState.has_flag(visit_first) and not GameState.has_flag(NUDGED):
        GameState.set_flag(NUDGED)
        Dialogue.say(Array(visit_lines))
        return
    Pursuit.safe_point()
    GameState.set_flag(HELD_BAR.TAKEN)
    GameState.set_flag("unlocked:" + lock_id)
    GameState.set_flag(STAGE, CHASE)
    get_node("Bar").queue_free()
    Sfx.play("impact_metal", global_position, -3.0, 0.05, 0.8)
    HELD_BAR.sync(player)
    CinematicGuard.begin(get_tree(), player)
    Dialogue.hold()
    if not GameState.has_flag(SEEN) and SceneLoader.cinematics_enabled and ResourceLoader.exists(VIDEO):
        Pursuit.thin_out(_room, "")
        await VideoCinematic.play(self, VIDEO)
    else:
        await _stand_in(player)
    GameState.set_flag(SEEN)
    Dialogue.release()
    CinematicGuard.end(get_tree(), player)
    player.global_position = _room.to_global(isabella_mark)
    player.velocity = Vector3.ZERO
    player.face_direction(toward, 1.0)
    player.reset_motion()
    _room.pick_camera_for(player)
    player.controls_locked = false
    skull.appear_at(_room.to_global(skull_mark), 0.35)
    skull.face(toward)
    if not lines.is_empty():
        Dialogue.shout(Array(lines))


## Reemplazo de la cinemática: la cámara del otro extremo muestra cómo cae y ruge. Se quita sola cuando exista el video.
func _stand_in(player: Player) -> void:
    var before := get_viewport().get_camera_3d()
    get_tree().call_group("hud", "hide")
    var there := _room.get_node_or_null("Cameras/%s/Camera3D" % skull_camera) as Camera3D
    if there == null:
        there = _room.get_node("Cameras/" + skull_camera).get_camera()
    AudioDirector.hush(3.0)
    Sfx.play("creature_step_far", _room.to_global(roof), 4.0, 0.03, 0.75)
    await get_tree().create_timer(0.7).timeout
    Pursuit.thin_out(_room, "")
    there.make_current()
    skull.process_mode = Node.PROCESS_MODE_ALWAYS
    skull.drop_from(_room.to_global(roof), _room.to_global(skull_mark), toward)
    await skull.landed
    await get_tree().create_timer(0.5).timeout
    skull.scan(9.0)
    skull.look.pose.mouth = 1.0
    Sfx.play("creature_scream_far", skull.global_position + Vector3.UP * 2.2, 4.0, 0.02, 0.8)
    await get_tree().create_timer(1.3).timeout
    skull.process_mode = Node.PROCESS_MODE_INHERIT
    if is_instance_valid(before):
        before.make_current()
    get_tree().call_group("hud", "show")
    player.face_direction(toward, 1.0)


func _physics_process(delta: float) -> void:
    if skull == null or not is_instance_valid(skull):
        return
    if not _nav.ready:
        _nav.build()
    if _back < 0.0 or SceneLoader.is_busy() or Dialogue.is_open() or not _nav.ready:
        return
    _back -= delta
    if _back < 0.0:
        skull.drop_from(_room.to_global(roof), _room.to_global(skull_mark), toward)
