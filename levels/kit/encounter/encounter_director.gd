extends Node3D
## Director de una escena de encuentro con una persona viva (franjas de cine, sin pausa del árbol, cámara fija de la sala).
## WAITING -> ARMING -> ARRIVING -> STOPPING -> TALKING -> LEAVING -> CLEANUP -> DONE (ver docs/PLAN_ENCUENTROS.md §B2).
##  - Entra por una puerta FUERA de cuadro (solo se oye abrir/cerrar), camina lento (~1 m/s), se detiene frente a Isabella, conversa y sale.
##  - Isabella camina sola a su marca (isabella_puppet.gd). La escena NO se salta; los subtítulos avanzan por tiempo.
##  - `once_flag` se marca al EMPEZAR la salida (la conversación ya se vio). Cualquier fallo (muerte, cambio de sala, carga) aborta con
##    restauración completa: CLEANUP es idempotente y también corre desde _exit_tree.
## Se arma con roomkit `k.encounter(...)`. Todas las coordenadas son de la sala (el director cuelga de Interactables, sin giro).

signal state_changed(state: int)
signal finished(completed: bool)

enum State { WAITING, ARMING, ARRIVING, STOPPING, TALKING, LEAVING, CLEANUP, DONE }

const LETTERBOX := preload("res://ui/cinematic/letterbox.gd")
const SCENE_LOCK := preload("res://levels/kit/encounter/scene_lock.gd")
const ACTOR := preload("res://levels/kit/encounter/encounter_actor.gd")
const PUPPET := preload("res://levels/kit/encounter/isabella_puppet.gd")
const POLL := 0.25
const ARMING_TIME := 0.3
const ARRIVE_CAP := 15.0
const STOP_CAP := 1.5
const LINE_PAD := 0.5
const ISABELLA_WAIT := 3.0
const BARS_TIME := 0.25
const CLOSE_DELAY := 0.8

## Las pruebas y capturas lo apagan (como SceneLoader.intros_enabled).
static var enabled := true

@export var id := ""
@export var kind := "office_worker"
@export var cloth_names: PackedStringArray = []
@export var cloth_colors: PackedColorArray = []
@export var briefcase := false
## Recorrido de entrada: el primer punto (fuera de cámara, junto a la puerta) es donde aparece; el último, donde se detiene.
@export var entry_path: PackedVector3Array = []
## Recorrido de salida; vacío = el de entrada al revés. El último punto queda fuera de cámara.
@export var exit_path: PackedVector3Array = []
@export var isabella_mark := Vector3.ZERO
@export var lines: PackedStringArray = []
@export var seconds: PackedFloat32Array = []
## Gestos por línea («nombre@lado:arg» separados por «;», «look=player|actor|none», «point=x,y,z@lado»), de la persona y de Isabella.
@export var actor_cues: PackedStringArray = []
@export var isabella_cues: PackedStringArray = []
@export var arrive_cue := ""
@export var leave_cue := ""
@export var door_pos := Vector3.ZERO
@export var door_sfx := "door"
@export var close_sfx := "door_close"
@export var trigger_flag := ""
@export var requires_flag := ""
@export var forbid_flag := ""
@export var skip_if_flag := ""
@export var once_flag := ""
@export var delay := 1.0
@export var walk_speed := 1.0
@export var exit_speed := 1.0
@export var exit_clip := "Walk"

var state := State.WAITING
var history: Array[int] = [State.WAITING]
var actor: Node3D
var camera_at_start: Camera3D
var _player: Player
var _lock := SCENE_LOCK.new()
var _puppet := PUPPET.new()
var _letterbox: CanvasLayer
var _t := 0.0   # tiempo en el estado actual
var _poll := 0.0
var _ready_for := 0.0
var _line := -1
var _line_t := 0.0
var _isabella_going := false
var _actor_stopped := false
var _bars_closing := false
var _cleaned := false


func _ready() -> void:
    process_physics_priority = 10   # después de Isabella: el títere camina sobre lo que ella ya calculó
    if (not once_flag.is_empty() and GameState.has_flag(once_flag)) or (not skip_if_flag.is_empty() and GameState.has_flag(skip_if_flag)):
        _go(State.DONE)   # ya se vio (también al cargar una partida): no se arma ni el modelo
        return
    _build_actor()


func _build_actor() -> void:
    if actor != null or not enabled or entry_path.size() < 2:
        return
    actor = ACTOR.new()
    actor.name = "Actor"
    add_child(actor)
    actor.build(kind, cloth_names, cloth_colors, briefcase)


func _exit_tree() -> void:
    if state != State.DONE:
        _cleanup()


func _go(next: State) -> void:
    state = next
    _t = 0.0
    history.append(next)
    state_changed.emit(next)
    set_physics_process(next != State.DONE)


## Aborta la escena (muerte, cambio de sala, carga…): restaura todo igual que al terminar.
func abort() -> void:
    if state != State.DONE and state != State.CLEANUP:
        _cleanup()


func _physics_process(delta: float) -> void:
    _t += delta
    if state == State.WAITING:
        _poll -= delta
        if _poll <= 0.0:
            _poll = POLL
            _wait(POLL)
        return
    if not is_instance_valid(_player) or not _player.is_alive() or SceneLoader.is_busy():
        abort()
        return
    _lock.reassert()
    _puppet.step(delta)
    match state:
        State.ARMING:
            if _t >= ARMING_TIME:
                _arrive()
        State.ARRIVING:
            _arriving()
        State.STOPPING:
            if (_puppet.is_settled() and actor.facing_error() < deg_to_rad(10.0)) or _t >= STOP_CAP:
                _go(State.TALKING)
        State.TALKING:
            _talking(delta)
        State.LEAVING:
            _leaving()


# --- WAITING ---------------------------------------------------------------------------------------------------------------

func _wait(step: float) -> void:
    if not enabled:
        return
    if not forbid_flag.is_empty() and GameState.has_flag(forbid_flag):   # bloqueo permanente: no ocurre, y no vuelve a intentarlo
        if not once_flag.is_empty():
            GameState.set_flag(once_flag)
        GameState.set_flag("encounter_skipped:" + id)
        _go(State.DONE)
        return
    _build_actor()
    _player = get_tree().get_first_node_in_group("player") as Player
    _ready_for = _ready_for + step if _guards_ok() else 0.0
    if actor != null and _ready_for >= delay:
        _arm()


func _guards_ok() -> bool:
    if actor == null or _player == null or not _player.is_alive() or _player.controls_locked or _player.cinematic_immune or _player.is_hurt():
        return false
    if GameState.cooperative or SceneLoader.is_busy() or Dialogue.is_open() or _player.interaction.busy:
        return false
    if (not trigger_flag.is_empty() and not GameState.has_flag(trigger_flag)) or (not requires_flag.is_empty() and not GameState.has_flag(requires_flag)):
        return false
    return SCENE_LOCK.living_enemies(get_tree(), _room()) == 0   # con un infectado vivo en la sala no empieza


func _room() -> Node:
    var node := get_parent()
    while node != null and not node is Room:
        node = node.get_parent()
    return node


# --- ARMING / ARRIVING -----------------------------------------------------------------------------------------------------

func _arm() -> void:
    _go(State.ARMING)
    camera_at_start = get_viewport().get_camera_3d()
    _lock.begin(get_tree(), _player)
    _puppet.begin(_player)
    _letterbox = LETTERBOX.new()
    add_child(_letterbox)
    _letterbox.open(BARS_TIME)
    var spawn := to_global(entry_path[0])
    actor.place(spawn, atan2(entry_path[1].x - entry_path[0].x, entry_path[1].z - entry_path[0].z))
    _door_sound(door_sfx)
    get_tree().create_timer(CLOSE_DELAY).timeout.connect(Sfx.play.bind(close_sfx, to_global(door_pos), -2.0))
    _puppet.look_at_point(to_global(door_pos) + Vector3.UP * 1.4)


func _arrive() -> void:
    _go(State.ARRIVING)
    _cue(arrive_cue, actor)
    var points := PackedVector3Array()
    for i in range(1, entry_path.size()):
        points.append(to_global(entry_path[i]))
    actor.walk_path(points, walk_speed)


func _arriving() -> void:
    if not _isabella_going and (actor.is_on_screen() or _t >= ISABELLA_WAIT):   # Isabella se mueve cuando él ya se ve
        _isabella_going = true
        _puppet.look_at_node(actor)
        _puppet.walk_to(to_global(isabella_mark))
    if actor.path_done:
        if not _actor_stopped:
            _actor_stopped = true
            actor.stop()
        if _isabella_going and not _puppet.walking:
            _stop_and_face()
    elif _t >= ARRIVE_CAP:
        abort()


func _stop_and_face() -> void:
    _go(State.STOPPING)
    actor.face_toward(_player.global_position)
    _puppet.face_point(actor.global_position)
    actor.look_at_node(_player)
    actor.rig.stop(arrive_cue.get_slice("@", 0).get_slice(":", 0))


# --- TALKING / LEAVING -------------------------------------------------------------------------------------------------

func _talking(delta: float) -> void:
    if Dialogue.is_speaking():
        return   # alguien abrió un diálogo con pausa: la escena espera
    _line_t -= delta
    if _line_t > 0.0:
        return
    _line += 1
    if _line >= lines.size():
        _leave()
        return
    _letterbox.show_line(lines[_line])
    _cue(actor_cues[_line] if _line < actor_cues.size() else "", actor)
    _cue(isabella_cues[_line] if _line < isabella_cues.size() else "", _puppet)
    _line_t = seconds[_line] + (LINE_PAD if _line == lines.size() - 1 else 0.0)


func _leave() -> void:
    _go(State.LEAVING)
    if not once_flag.is_empty():
        GameState.set_flag(once_flag)   # la conversación ya se vio
    _letterbox.clear_line()
    actor.look_clear()
    _puppet.look_at_node(actor)   # lo sigue con la mirada hasta que sale
    _cue(leave_cue, actor)
    var points := PackedVector3Array()
    var source := exit_path if not exit_path.is_empty() else _reversed(entry_path)
    for i in range(1 if exit_path.is_empty() else 0, source.size()):
        points.append(to_global(source[i]))
    actor.walk_path(points, exit_speed, exit_clip)


func _leaving() -> void:
    if not _bars_closing and not actor.is_on_screen():
        _bars_closing = true
        _letterbox.close(BARS_TIME)
    if actor.path_done:
        actor.visible = false
        _door_sound(door_sfx)
        get_tree().create_timer(CLOSE_DELAY).timeout.connect(Sfx.play.bind(close_sfx, to_global(door_pos), -2.0))
        _cleanup()


func _reversed(points: PackedVector3Array) -> PackedVector3Array:
    var out := PackedVector3Array()
    for i in range(points.size() - 1, -1, -1):
        out.append(points[i])
    return out


# --- Gestos ------------------------------------------------------------------------------------------------------------------

## «nombre@lado:arg;look=player;point=x,y,z@lado» sobre `who` (la persona o el títere de Isabella).
func _cue(spec: String, who: Object) -> void:
    for token in spec.split(";", false):
        var head := token.strip_edges().get_slice(":", 0)
        var arg := token.strip_edges().get_slice(":", 1) if ":" in token else ""
        var side := int(head.get_slice("@", 1)) if "@" in head else 1
        var name := head.get_slice("@", 0)
        if name.begins_with("look="):
            var target := name.substr(5)
            match target:
                "player":
                    who.look_at_node(_player)
                "actor":
                    who.look_at_node(actor)
                "none":
                    who.look_clear()
                _:
                    who.look_at_point(to_global(_vec(target)))
        elif name.begins_with("point="):
            who.rig.point_at(to_global(_vec(name.substr(6))), side)
        else:
            who.gesture(name, side, int(arg) if not arg.is_empty() else null)


static func _vec(text: String) -> Vector3:
    var p := text.split(",")
    return Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else Vector3.ZERO


func _door_sound(sound: String) -> void:
    if not sound.is_empty():
        Sfx.play(sound, to_global(door_pos), -2.0)


# --- CLEANUP -----------------------------------------------------------------------------------------------------------------

## Restaura TODO (idempotente): títere y rig de Isabella, bloqueo (controles, HUD, stick, enemigos, diálogo abierto), franjas y persona.
func _cleanup() -> void:
    if _cleaned:
        return
    _cleaned = true
    var completed: bool = history.has(State.LEAVING) and actor != null and actor.path_done
    if state != State.CLEANUP:
        _go(State.CLEANUP)
    _puppet.end()
    _lock.end()
    if is_instance_valid(_letterbox):
        _letterbox.close(BARS_TIME)
    if is_instance_valid(actor):
        actor.visible = false
        actor.queue_free()
    actor = null
    _go(State.DONE)
    finished.emit(completed)
