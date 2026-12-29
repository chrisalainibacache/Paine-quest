class_name SceneLoader
extends Node
## Cambia de sala: fundido a negro, libera la sala anterior, instancia la nueva,
## ubica a Isabella (y a Leo a su lado) en el punto de aparición y elige la cámara.
## Vive como hijo de Main; las puertas llaman a SceneLoader.go_to().

signal room_changed(room: Room)

const FADE_TIME := 0.35
## Hasta esta distancia de una máquina de escribir, el lugar guardado es de ahí.
const TYPEWRITER_RANGE := 3.0

static var _instance: SceneLoader

## Las pruebas automáticas las apagan (el diálogo pausa el juego).
static var intros_enabled := true
## Las pruebas y las capturas la apagan (no hay que esperar un video).
static var cinematics_enabled := true
const OPENING_VIDEO := "res://assets/video/intro.ogv"
const TYPEWRITER := preload("res://levels/kit/interact/typewriter.gd")
const SESSION_RESUME := preload("res://systems/session_resume.gd")
const REENTRY_GUARD := preload("res://actors/enemies/reentry_guard.gd")
var room: Room
var world: Node3D
var player: Player
var leo: Node3D
var fade: ColorRect
var busy := false
## La sala que se está cargando ya se había visitado.
var _returning := false
## Al terminar de llegar a una sala, las puertas no se pueden usar durante ARRIVAL_GUARD_MS (dev-7: el toque que quedaba
## guardado del cambio de sala, o uno doble, usaba al tiro la puerta de vuelta, a 0,4 m de la llegada, y Isabella rebotaba:
## «no se puede entrar a la bodega»).
const ARRIVAL_GUARD_MS := 800
static var arrival_ms := -100000
## Entrando a la primera sala (partida nueva o CONTINUAR): los botones siguen escondidos hasta que terminan la intro y las líneas.
var _arriving := false


func _ready() -> void:
    _instance = self


func setup(world_node: Node3D, player_node: Player, leo_node: Node3D, fade_rect: ColorRect) -> void:
    world = world_node
    player = player_node
    leo = leo_node
    fade = fade_rect


## Empieza el cambio de sala y vuelve al tiro: quien lo pide (una puerta) se
## borra junto con su sala, así que no debe quedarse esperando.
static func go_to(room_path: String, spawn_id: String) -> void:
    if _instance:
        _instance._go_to(room_path, spawn_id)


## Cierra un capítulo: fundido y pantalla de fin.
static func end_chapter(chapter: int) -> void:
    if _instance:
        _instance._end_chapter(chapter)


static func is_busy() -> bool:
    return _instance != null and _instance.busy


## ¿Acaba de llegar a la sala (las puertas aún no responden)?
static func just_arrived() -> bool:
    return Time.get_ticks_msec() - arrival_ms < ARRIVAL_GUARD_MS


## ¿La partida recién se está abriendo? Ninguna escena parte por su cuenta todavía: partía con los botones escondidos y al terminar los
## dejaba así para siempre (dev-50: CONTINUAR en la pasarela del convoy).
static func is_arriving() -> bool:
    return _instance != null and _instance._arriving


static func current_room_path() -> String:
    if _instance and _instance.room:
        return _instance.room.scene_file_path
    return GameState.room_path


## Primera sala al empezar (o al cargar una partida): sin fundido de salida.
func enter_first_room() -> void:
    _arriving = true
    fade.color.a = 1.0
    _place_room(GameState.room_path, GameState.spawn_id, GameState.use_spawn_transform)
    if GameState.has_flag("cinematic:intro_pending"):   # partida nueva: desde ya CONTINUAR abre esta y no una vieja
        _autosave()
    _show_hud(false)   # los botones aparecen cuando de verdad sirven: después del video, las líneas y la primera escena
    await _settle()
    await _play_opening()
    await _play_cinematic()
    await _fade_to(0.0)
    await _play_intro()
    _arriving = false
    if Dialogue.holds() == 0:   # con una escena en curso los devuelve ella
        _show_hud(true)


## Morir devuelve a la entrada de la última sala. Con Skull detrás no: vale el punto de justo antes de él (Pursuit.safe_point).
func _autosave() -> void:
    if GameState.cooperative or Pursuit.is_hunting() or room.scene_file_path.begins_with("res://levels/test/") or not player.is_alive():
        return
    GameState.health = player.health
    GameState.clip = player.combat.clip
    SaveSystem.autosave()


func _show_hud(on: bool) -> void:
    var hud := get_tree().get_first_node_in_group("hud") as CanvasLayer
    if hud:
        hud.visible = on


## Cinemática de apertura: solo en una partida nueva y una sola vez.
func _play_opening() -> void:
    if not cinematics_enabled or not GameState.has_flag("cinematic:intro_pending"):
        return
    GameState.set_flag("cinematic:intro")
    GameState.flags.erase("cinematic:intro_pending")
    CinematicGuard.begin(get_tree(), player)
    await VideoCinematic.play(self, OPENING_VIDEO)
    CinematicGuard.end(get_tree(), player)
    player.controls_locked = false


func _go_to(room_path: String, spawn_id: String) -> void:
    if busy:
        return
    busy = true
    if _arriving:   # salió antes de que terminaran las líneas de la llegada: esa espera murió con la sala
        _arriving = false
        _show_hud(true)
    player.controls_locked = true
    await _fade_to(1.0)
    _place_room(room_path, spawn_id, false)
    await _settle()
    _autosave()
    Sfx.play("door_close", null, -8.0)
    player.controls_locked = false
    await _play_cinematic()
    await _fade_to(0.0)
    busy = false
    arrival_ms = Time.get_ticks_msec()
    await _play_intro()


func _end_chapter(chapter: int) -> void:
    if busy:
        return
    busy = true
    player.controls_locked = true
    GameState.set_flag("chapter_done:%d" % chapter)
    GameState.set_flag("last_chapter_done", chapter)
    GameState.health = player.health
    await _fade_to(1.0)
    get_tree().change_scene_to_file("res://ui/chapter_end/chapter_end.tscn")


func _place_room(room_path: String, spawn_id: String, use_saved_transform: bool) -> void:
    if room:
        # Se saca del árbol al tiro para que sus infectados e interactuables
        # dejen de contar (grupos) en este mismo cuadro.
        world.remove_child(room)
        room.queue_free()
    var scene := load(room_path) as PackedScene
    room = scene.instantiate() as Room
    world.add_child(room)
    # Modo gráfico (Retro / Moderno) sobre la sala recién armada.
    GraphicsSettings.apply(room)
    GameState.room_path = room_path
    GameState.spawn_id = spawn_id
    var visited := "visited:" + room_path.get_file().get_basename()
    _returning = GameState.has_flag(visited)
    GameState.set_flag(visited)

    use_saved_transform = use_saved_transform and _saved_here()
    GameState.use_spawn_transform = false   # ese lugar era para esta entrada: con él puesto, el punto automático de la sala siguiente la dejaba fuera de los muros (dev-47)
    var spawn := GameState.spawn_transform if use_saved_transform else room.get_spawn(spawn_id)
    # Los marcadores miran hacia -Z; el modelo de Isabella mira hacia +Z.
    var yaw := spawn.basis.get_euler().y + (0.0 if use_saved_transform else PI)
    player.global_position = spawn.origin
    player.rotation = Vector3.ZERO
    player.model.rotation.y = yaw
    player.velocity = Vector3.ZERO
    player.reset_motion()
    room.camera_changed.connect(player.set_camera)
    player.set_flashlight(room.dark)
    # Selección inmediata con la geometría del spawn; _settle la confirma
    # de nuevo después de que el servidor de física actualice las áreas.
    room.pick_camera_for(player)

    var forward := Vector3(sin(yaw), 0.0, cos(yaw))
    var right := Vector3(cos(yaw), 0.0, -sin(yaw))
    leo.global_position = spawn.origin - forward * 0.3 + right * 0.7
    leo.velocity = Vector3.ZERO
    room_changed.emit(room)


## ¿El lugar guardado es de esta sala? Al reanudar la sesión siempre; si viene de la máquina de escribir, tiene que haber una al lado (las
## partidas de dev-47 a dev-50 pueden traer el lugar de otra sala).
func _saved_here() -> bool:
    if not SESSION_RESUME.pending_session.is_empty():
        return true
    for item: Node3D in room.get_tree().get_nodes_in_group("interactables"):
        if item.get_script() == TYPEWRITER and room.is_ancestor_of(item) and item.global_position.distance_to(GameState.spawn_transform.origin) < TYPEWRITER_RANGE:
            return true
    return false


## La escena en vivo con que se llega a una sala (LiveCue con `on_arrival`), una vez por partida. Va con la pantalla todavía en negro y la deja en
## negro: partiendo después del fundido, la sala se veía unos segundos antes (el túnel ya tapado; dev-49).
func _play_cinematic() -> void:
    if not SceneLoader.cinematics_enabled or room == null:
        return
    for cue: LiveCue in room.find_children("*", "LiveCue", true, false):
        if not cue.on_arrival or not cue.is_due():
            continue
        cue.play()
        if not cue.is_running():
            continue
        await get_tree().process_frame   # la cámara de la escena ya manda cuando se abre el negro
        await get_tree().process_frame
        fade.color.a = 0.0
        await cue.finished
        fade.color.a = 1.0


## Primera visita a una sala con intro: Isabella cuenta qué ve (una sola vez).
func _play_intro() -> void:
    if room == null:
        return
    if not intros_enabled:
        return
    var flag := "intro:" + GameState.room_path
    if not room.intro_lines.is_empty() and not GameState.has_flag(flag) and not Pursuit.holds_intro(room):
        GameState.set_flag(flag)
        await _play_intro_rumbles()
        await Dialogue.say(Array(room.intro_lines))
        await _play_intro_scene()
    await _play_story_beat()


## La escena que espera a la intro (don Arturo en el andén) parte pegada a ella, y carga en negro. Partiendo por su cuenta, Isabella recibía
## los controles un segundo, los volvía a perder y la pantalla quedaba quieta mientras cargaba (dev-46: «cuando el juego parte, pierdes los controles»).
func _play_intro_scene() -> void:
    for node in get_tree().get_nodes_in_group("encounters"):
        if not room.is_ancestor_of(node) or not node.follows_intro():
            continue
        player.controls_locked = true
        await _fade_to(1.0)
        player.controls_locked = false
        var started: bool = node.start_now()
        for i in 4:
            await get_tree().process_frame
        await _fade_to(0.0)
        if started and is_instance_valid(node) and node.state != node.State.DONE:
            await node.finished
        return


## Sonidos de la sala que van con la primera intro (levels/kit/sound_cues.gd), una sola vez.
func _play_intro_rumbles() -> void:
    for node in get_tree().get_nodes_in_group("intro_rumbles"):
        if room.is_ancestor_of(node) and node.has_method("play"):
            await node.play()


## Después de la intro suena a lo más una pieza de historia por entrada (la primera que cumpla las condiciones).
func _play_story_beat() -> void:
    for node in get_tree().get_nodes_in_group("story_beats"):
        var beat := node as StoryBeat
        if beat == null or beat.play_now or not room.is_ancestor_of(beat):
            continue
        if beat.is_ready_to_play():
            await beat.play()
            return


## Las áreas de cámara detectan a Isabella recién en el siguiente paso de física.
func _settle() -> void:
    await get_tree().physics_frame
    await get_tree().physics_frame
    if _returning:
        REENTRY_GUARD.apply(room, player)
    room.pick_camera_for(player)


func _fade_to(alpha: float) -> void:
    var tween := create_tween()
    tween.tween_property(fade, "color:a", alpha, FADE_TIME)
    await tween.finished
