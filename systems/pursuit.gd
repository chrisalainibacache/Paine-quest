class_name Pursuit
extends Node
## La persecución de Skull entre salas (capítulo 2). Vive en Main y decide cuándo entra a la sala, por dónde, cuándo la pierde y cuándo
## vuelve; cómo se mueve y pega es de actors/enemies/stalker/stalker.gd. Reglas en docs/GDD.md:
## - Entra por la misma puerta que ella, unos segundos después (lo que se demora en llegar), y se oye antes.
## - La pierde si ella cruza otra puerta antes de que él entre, si sale mientras está en el suelo o si llega a una sala sin StalkerRoom.
## - Perdido, vuelve al rato por la última puerta que ella usó: nunca por la que tiene por delante.
## Estado en banderas simples (se guardan solas): MODE y WAIT. Lo demás se rehace al cargar.

const MODE := "stalker:mode"
const WAIT := "stalker:wait"
const HUNT := "hunt"
const LOST := "lost"
const STALKER := preload("res://actors/enemies/stalker/stalker.gd")
const NAV := preload("res://actors/enemies/stalker/stalker_nav.gd")
const DOOR := preload("res://actors/enemies/stalker/stalker_door.gd")
const LINES := preload("res://systems/pursuit_lines.gd")
const LEO_ALARM := preload("res://systems/pursuit_leo.gd")
const DATA := preload("res://data/enemies/stalker.tres")
## Volver sobre sus pasos: él queda por lo menos a esta distancia.
const RETURN_DISTANCE := 5.0
## Con más infectados de pie que estos, perdido no vuelve todavía.
const MAX_STANDING := 1
## Más cerca que esto de la puerta, no cabe para entrar sin aplastarla.
const PUSH_RANGE := 2.6

static var _instance: Pursuit
## Quiénes piden que no aparezca (una conversación, una escena).
static var _holds: Dictionary = {}

var stalker: Stalker
var player: Player
var config: StalkerRoom
var nav: RefCounted
var _leo_alarm: RefCounted = LEO_ALARM.new()
## Segundos para que entre a esta sala (-1 = no viene en camino).
var pending := -1.0
var _room: Room
var _door: Node3D
## Marcador por el que llegó ella: por ahí entra él.
var _spawn := ""
## Sala actual y la anterior (rutas).
var _here := ""
var _before := ""
var _patience := 0.0
## Una escena de la sala se encarga de que aparezca.
var _scripted := false
var _bang := 0.0
var _last_spot := Vector3.ZERO


func _ready() -> void:
    _instance = self
    _holds.clear()
    var loader := get_parent().get_node("SceneLoader") as SceneLoader
    loader.room_changed.connect(_on_room_changed)


# --- Lo que usan otros sistemas --------------------------------------------------------------------------------------

## La viene siguiendo ahora (en la sala o por llegar).
static func is_hunting() -> bool:
    return GameState.get_flag(MODE, "") == HUNT


## Ya se despertó en esta partida.
static func is_awake() -> bool:
    return GameState.has_flag(MODE)


## Enciende la persecución: entra por la puerta que ella acaba de usar.
static func start(delay := 4.0) -> void:
    GameState.set_flag(MODE, HUNT)
    if _instance != null and _instance.config != null and _instance.stalker != null:
        _instance.pending = delay


## Una escena de la sala lo hace aparecer a su manera (stalker_arrival.gd): la persecución queda encendida y espera a que se vea. Si ella
## se va antes, la sigue igual que siempre.
static func start_with_scene() -> void:
    GameState.set_flag(MODE, HUNT)
    if _instance != null:
        _instance._scripted = true


## Punto de reintento justo antes de Skull: morir no devuelve hasta la última máquina de escribir. Con un mínimo de vida, para que
## reintentar valga la pena.
static func safe_point() -> void:
    SaveSystem.autosave()


## Cuerpo listo para esta sala, todavía sin aparecer.
static func body() -> Stalker:
    return _instance.stalker if _instance != null else null


## Que no aparezca mientras dure algo (hablar con Salinas, una cinemática). Se libera con release().
static func hold(who: String) -> void:
    _holds[who] = true
    if _instance != null and is_hunting():
        _instance._lose(12.0)


## Algo grande cambió de lugar en la sala (el vagón de Salinas): por dónde puede caminar se calcula de nuevo.
static func room_changed_shape() -> void:
    NAV.forget()
    if _instance == null or _instance._room == null or not is_instance_valid(_instance.stalker):
        return
    _instance.nav = NAV.of(_instance._room)
    _instance.stalker.nav = _instance.nav


## Pasó algo y recién vuelve el control: él la busca de nuevo, pero ella tiene estos segundos, viniera él como viniera.
static func give_time(seconds: float) -> void:
    if _instance != null and is_awake():
        _instance._lose(seconds)


static func release(who: String) -> void:
    _holds.erase(who)


## ¿La intro de esta sala tiene que esperar a que él no esté detrás?
static func holds_intro(room: Room) -> bool:
    var here := StalkerRoom.of(room)
    return is_hunting() and here != null and here.hold_intro


# --- Cambio de sala --------------------------------------------------------------------------------------------------

func _on_room_changed(room: Room) -> void:
    var was_pending := pending
    var was_out := stalker != null and is_instance_valid(stalker) and stalker.is_out()
    var travel := _travel_time()
    var came_from := _here
    var behind := _before   # donde estaba él si todavía venía en camino
    _before = came_from
    _here = room.scene_file_path
    _room = room
    _spawn = GameState.spawn_id
    player = (get_parent().get_node("SceneLoader") as SceneLoader).player
    config = StalkerRoom.of(room)
    stalker = null
    _door = null
    pending = -1.0
    _patience = 0.0
    _scripted = false
    if config == null:
        if is_hunting():
            _forget(DATA.lost_min)
        return
    _prepare_body(room)
    if not is_hunting():
        return
    if came_from.is_empty():
        pending = 5.0   # partida cargada o continuada en plena persecución: un respiro
    elif was_out or (was_pending >= 0.0 and _here != behind):
        _forget(randf_range(DATA.lost_min, DATA.lost_max))
        LINES.lost()
        return
    elif was_pending >= 0.0:
        _meet_on_the_way_back()
    else:
        pending = clampf(travel + DATA.door_time, DATA.arrival_min, DATA.arrival_max) + config.extra_delay
    thin_out(room, config.keep_infected)


## El cuerpo se arma con la pantalla en negro y espera escondido; el mapa de la sala se calcula de a poco.
func _prepare_body(room: Room) -> void:
    nav = NAV.of(room)
    stalker = STALKER.new()
    stalker.player = player
    stalker.nav = nav
    stalker.can_charge = config.can_charge
    stalker.visible = false
    stalker.fell_to_knees.connect(LINES.kneeled)
    room.get_node("Enemies").add_child(stalker)   # ahí se dibuja en vivo aunque el fondo sea una imagen


## Lo que tarda en llegar a la puerta por la que ella salió.
func _travel_time() -> float:
    if stalker == null or not is_instance_valid(stalker) or not stalker.visible:
        return 2.0
    if stalker.phase == Stalker.Phase.SCENE:
        return 6.0
    return stalker.path_left / DATA.travel_speed + stalker.grab.seconds_left()


## Con él detrás cabe un infectado más, no tres: los otros no aparecen en esta visita (no cuentan como muertos).
static func thin_out(room: Room, keep: String) -> void:
    for enemy: Infected in room.find_children("*", "Infected", true, false):
        if enemy.start_state in ["corpse", "dying"] or enemy.name == keep or not enemy.is_alive():
            continue
        enemy.get_parent().remove_child(enemy)
        enemy.queue_free()


## Ella volvió a la sala donde él todavía estaba: aparece lejos, nunca pegado a la puerta.
func _meet_on_the_way_back() -> void:
    nav.build(true)
    var from := player.global_position
    var spot := _last_spot
    if spot.distance_to(from) < RETURN_DISTANCE or nav.distance(from, spot) == INF:
        var best := 0.0
        for at: Vector3 in nav.points():
            var gap := at.distance_to(from)
            if gap > best and gap < RETURN_DISTANCE * 2.0:
                best = gap
                spot = at
    stalker.appear_at.call_deferred(spot, 1.2)


# --- Perderla y volver -----------------------------------------------------------------------------------------------

func _forget(seconds: float) -> void:
    GameState.set_flag(MODE, LOST)
    GameState.set_flag(WAIT, seconds)
    pending = -1.0


## Se va de la sala donde esté y la busca más tarde.
func _lose(seconds: float) -> void:
    _forget(seconds)
    if stalker != null and is_instance_valid(stalker):
        stalker.visible = false
        stalker._set_solid(false)
        stalker.phase = Stalker.Phase.WAIT


func _physics_process(delta: float) -> void:
    if _room == null or config == null or player == null or not is_instance_valid(stalker):
        return
    if not nav.ready:
        nav.build()
    if stalker.visible:
        _last_spot = stalker.global_position
        _scripted = false
        _leo_alarm.tick(delta, stalker, player)
        return
    if _scripted:
        return
    if not _holds.is_empty() or player.cinematic_immune or SceneLoader.is_busy() or not player.is_alive():
        return
    match GameState.get_flag(MODE, ""):
        HUNT: _tick_arrival(delta)
        LOST: _tick_lost(delta)


func _tick_lost(delta: float) -> void:
    if Dialogue.is_open() or player.controls_locked or player.is_down():
        return
    var left := float(GameState.get_flag(WAIT, 0.0)) - delta
    GameState.set_flag(WAIT, left)
    if left > 0.0 or _standing_infected() > MAX_STANDING:
        return
    GameState.set_flag(MODE, HUNT)
    pending = 4.5 + config.extra_delay * 0.5


func _standing_infected() -> int:
    var count := 0
    for node: Node in get_tree().get_nodes_in_group("enemies"):
        if node is Infected and node.is_alive() and node.is_standing():
            count += 1
    return count


## Viene en camino: suena detrás de la puerta, golpea si ella está encima y entra.
func _tick_arrival(delta: float) -> void:
    if pending < 0.0:
        pending = 4.0
    if _door == null:
        _door = DOOR.at_marker(_room, _marker())
    pending = maxf(pending - delta, 0.0)
    if pending > 0.0:
        if config.overhead and pending > 3.0:
            LINES.walk_above(_marker().origin, player.global_position, delta)
        elif pending < 6.0:
            _door.approach(pending, delta)
        return
    if not nav.ready:
        return
    var gap := player.global_position.distance_to(_marker().origin)
    if gap < DATA.door_clearance and _patience < DATA.door_patience:
        _patience += delta
        _bang -= delta
        if _bang <= 0.0:
            _bang = 1.15
            _door.bang()
        return
    var rest: float = DATA.entry_grace
    if gap < PUSH_RANGE:
        if player.controls_locked or not player.can_be_hit():
            return
        # Lleva cuatro segundos avisando y ella sigue ahí: la puerta que revienta la bota sin quitarle vida.
        player.knock_down(0, player.global_position - _door.inward, 1.45)
        rest = 3.8
    _bring_in(rest)


func _bring_in(rest: float) -> void:
    pending = -1.0
    _patience = 0.0
    _door.burst()
    stalker.enter_by_door(_door.entry_points(_marker().origin), rest)
    _door = null
    LINES.arrived()


func _marker() -> Transform3D:
    var spawns := _room.get_node("Spawns")
    var marker := spawns.get_node_or_null(_spawn) as Node3D
    if marker == null:
        marker = spawns.get_child(0) as Node3D
    return marker.global_transform

