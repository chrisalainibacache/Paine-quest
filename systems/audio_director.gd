class_name AudioDirector
extends Node
## Música y ambiente globales. Los archivos OGG son opcionales: sin ellos hay silencio
## ambiental/musical, mientras Sfx conserva su respaldo sintetizado.

static var _instance: AudioDirector
static var enabled := true

const MUSIC_DIR := "res://assets/audio/music/"
const AMBIENCE_DIR := "res://assets/audio/ambience/"
const MUSIC_DB := -8.0
const AMBIENCE_DB := -10.0
const GAIN := preload("res://systems/sound_gain.gd")
const ACOUSTICS := preload("res://systems/room_acoustics.gd")

var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _music_track := ""
var _ambience_track := ""
var _chapter_track := "explore_night"
var _tension_time := 0.0
var _was_chasing := false
var _dialogue_was_open := false
var _inventory_was_open := false
var _dead := false
## Silencio antes de un susto: mientras quede tiempo, la música no suena.
var _hush_time := 0.0
var _ambience_tween: Tween
var _hush_tween: Tween


func _ready() -> void:
    _instance = self
    process_mode = Node.PROCESS_MODE_ALWAYS
    _music = AudioStreamPlayer.new()
    _music.name = "MusicPlayer"
    _music.bus = "Music"
    add_child(_music)
    _ambience = AudioStreamPlayer.new()
    _ambience.name = "AmbiencePlayer"
    _ambience.bus = "Ambience"
    add_child(_ambience)
    var loader := get_parent().get_node_or_null("SceneLoader") as SceneLoader
    if loader:
        loader.room_changed.connect(_on_room_changed)


static func play_music(track: String) -> void:
    if _instance != null and enabled:
        _instance._chapter_track = track
        _instance._set_music(track)


## Corta la música en seco durante `seconds` y después la deja volver de a poco.
static func hush(seconds: float) -> void:
    if _instance != null and enabled:
        _instance._start_hush(seconds)


## Silencio de verdad: también se apaga el ambiente de la sala (los grillos, un perro lejos) y vuelve solo.
static func dead_silence(seconds: float) -> void:
    if _instance != null and enabled:
        _instance._dead_silence(seconds)


static func ambience_db() -> float:
    return _instance._ambience.volume_db if _instance != null else -60.0


static func is_hushed() -> bool:
    return _instance != null and _instance._hush_time > 0.0


static func current_music_track() -> String:
    return _instance._music_track if _instance != null else ""


func _process(delta: float) -> void:
    if not enabled:
        _stop_all()
        return
    if _dead:
        return
    var player := get_parent().get_node_or_null("World/Player") as Player
    if player and not player.is_alive():
        _on_player_died()
        return
    if _hush_time > 0.0:
        _hush_time -= delta
        if _hush_time <= 0.0:
            _fade_music_to(_music_target_db(), 1.2)
    var pursuit := _pursuit_track()
    var chasing := not pursuit.is_empty()
    if chasing:
        _tension_time = 0.0
        _was_chasing = true
        _set_music(pursuit)
    elif _was_chasing:
        _tension_time += delta
        if _tension_time >= 6.0:
            _was_chasing = false
            _set_music(_chapter_track)

    var dialogue_open := Dialogue.is_open()
    if dialogue_open != _dialogue_was_open:
        _dialogue_was_open = dialogue_open
        _update_music_volume()
    var menu := get_parent().get_node_or_null("InventoryMenu") as CanvasLayer
    var inventory_open: bool = menu != null and menu.visible
    if inventory_open and not _inventory_was_open:
        _inventory_was_open = true
        _music.stop()
        # Olvida la pista actual: al cerrar la mochila hay que volver a ponerla.
        _music_track = ""
    elif not inventory_open and _inventory_was_open:
        _inventory_was_open = false
        if not _was_chasing:
            _set_music(_chapter_track)


func _on_room_changed(room: Room) -> void:
    if not enabled or room == null:
        return
    var path := room.scene_file_path
    var has_typewriter := room.find_child("Typewriter", true, false) != null
    _chapter_track = "safe" if has_typewriter else ("explore_day" if "/buin/" in path or "/maestranza/" in path else "explore_night")
    _set_music(_chapter_track)
    var ambience := _room_ambience(room)
    _set_ambience(ambience)
    Sfx.set_room_bus(ACOUSTICS.bus_for(path, ambience))


## T8 añade esta propiedad exportada a Room; T7 ya entiende el contrato.
func _room_ambience(room: Room) -> String:
    for property: Dictionary in room.get_property_list():
        if String(property.name) == "ambience":
            return String(room.get("ambience"))
    return ""


## Música de persecución: el tema de Skull si él persigue (si existe el archivo), la tensión de siempre si son infectados.
func _pursuit_track() -> String:
    var track := ""
    for node: Node in get_tree().get_nodes_in_group("enemies"):
        var infected := node as Infected
        if infected and (infected.state == Infected.State.CHASE or infected.state == Infected.State.ATTACK):
            track = "tension"
        if node is Stalker and (node as Stalker).is_chasing():
            return "skull" if ResourceLoader.exists(MUSIC_DIR + "skull.ogg") else "tension"
    return track


func _has_pursuit() -> bool:
    return not _pursuit_track().is_empty()


func _set_music(track: String) -> void:
    if track == _music_track:
        return
    _music_track = track
    var path := MUSIC_DIR + track + ".ogg"
    if not ResourceLoader.exists(path):
        _music.stop()
        _music.stream = null
        return
    var stream := load(path) as AudioStream
    if stream == null:
        _music.stop()
        return
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = true
    _music.stream = stream
    _music.volume_db = -60.0
    _music.play()
    if _hush_time <= 0.0:
        _fade_music_to(_music_target_db(), 1.5)


func _set_ambience(track: String) -> void:
    if track == _ambience_track:
        return
    _ambience_track = track
    if track.is_empty() or not ResourceLoader.exists(AMBIENCE_DIR + track + ".ogg"):
        _ambience.stop()
        _ambience.stream = null
        return
    var stream := load(AMBIENCE_DIR + track + ".ogg") as AudioStream
    if stream == null:
        _ambience.stop()
        return
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = true
    _ambience.stream = stream
    _ambience.volume_db = -60.0
    _ambience.play()
    _fade_ambience().tween_property(_ambience, "volume_db", _ambience_target_db(), 1.5)


func _ambience_target_db() -> float:
    return AMBIENCE_DB + float(GAIN.AMBIENCE.get(_ambience_track, 0.0))


func _fade_ambience() -> Tween:
    if _ambience_tween != null:
        _ambience_tween.kill()
    _ambience_tween = _ambience.create_tween()
    return _ambience_tween


func _dead_silence(seconds: float) -> void:
    if not _ambience.playing:
        return
    var fade := _fade_ambience()
    fade.tween_property(_ambience, "volume_db", -60.0, 0.4)
    fade.tween_interval(seconds)
    fade.tween_property(_ambience, "volume_db", _ambience_target_db(), 0.8)


func _start_hush(seconds: float) -> void:
    if _hush_time <= 0.0:
        _fade_music_to(-60.0, 0.25)
    _hush_time = maxf(_hush_time, seconds)


func _fade_music_to(volume_db: float, seconds: float) -> void:
    if _hush_tween != null:
        _hush_tween.kill()
    if _music.playing:
        _hush_tween = _music.create_tween()
        _hush_tween.tween_property(_music, "volume_db", volume_db, seconds)


func _music_target_db() -> float:
    return MUSIC_DB - (6.0 if _dialogue_was_open else 0.0)


func _update_music_volume() -> void:
    if _music.playing and _hush_time <= 0.0:
        _fade_music_to(_music_target_db(), 0.2)


func _on_player_died() -> void:
    _dead = true
    _fade_stop(_music)
    _fade_stop(_ambience)


func _fade_stop(player: AudioStreamPlayer) -> void:
    if not player.playing:
        return
    var tween := create_tween()
    tween.tween_property(player, "volume_db", -60.0, 0.6)
    tween.tween_callback(player.stop)


func _stop_all() -> void:
    _music.stop()
    _ambience.stop()
