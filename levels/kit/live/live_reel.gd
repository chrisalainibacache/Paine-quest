extends "res://levels/kit/live/live_scene.gd"
## Escena en vivo hecha de planos: todo (cámaras, actuación, objetos, luces, textos y sonidos) sale de data/live/<id>/escena.json, que
## escribe tools/cinematics/escenas/<id>.py. Se juega en la sala de verdad.

const PROP := preload("res://levels/kit/live/live_prop.gd")
const TROUPE := preload("res://levels/kit/live/live_troupe.gd")
const TRACK := preload("res://levels/kit/live/live_track.gd")
const FOLDER := "res://data/live/"

@export var id := ""

var _data: Dictionary = {}
var _black: CanvasLayer
var _tracks: Array[AudioStreamPlayer] = []   # música y sonido grabados para la escena (`pistas` en los datos)
var _held: Array[Resource] = []   # sigue en memoria mientras exista la escena


static func exists(scene_id: String) -> bool:
    return FileAccess.file_exists(FOLDER + scene_id + "/escena.json")


static func read(scene_id: String) -> Dictionary:
    return JSON.parse_string(FileAccess.get_file_as_string(FOLDER + scene_id + "/escena.json"))


## Pide en segundo plano los modelos y las actuaciones, para que la escena no parta con un tirón.
static func preload_async(scene_id: String) -> void:
    for path: String in files_of(read(scene_id), scene_id):
        if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
            ResourceLoader.load_threaded_request(path)


## Archivos que usa una escena.
static func files_of(data: Dictionary, scene_id: String) -> PackedStringArray:
    var files := PackedStringArray()
    for who: String in data["people"]:
        files.append(data["people"][who]["model"])
    for shot: Dictionary in data["shots"]:
        for clip: String in (shot["people"] as Dictionary).values() + ([shot["objects"]] if shot.has("objects") else []):
            files.append(FOLDER + scene_id + "/" + clip + ".res")
    for track: Array in data.get("pistas", []):
        files.append(track[0])
    return files


## Parte la escena con su propio elenco. Isabella espera (oculta) donde la deja el último plano: al volver el control ya está ahí, con su cámara.
func start(player: Player) -> void:
    if running:
        return
    var troupe := get_node_or_null("Elenco") as Node3D
    if troupe == null:
        troupe = TROUPE.new()
        troupe.name = "Elenco"
        add_child(troupe)
    if _data.is_empty():
        _data = read(id)
    for path: String in files_of(_data, id):   # lo que se pidió antes (preload_async)
        if ResourceLoader.load_threaded_get_status(path) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
            _held.append(ResourceLoader.load_threaded_get(path))
    troupe.set("folder", FOLDER + id)
    troupe.set("data", _data)
    if _data.has("fin"):
        _leave(player, _data["fin"])
    for spec: Array in _data.get("pistas", []):
        var track := TRACK.new()
        track.setup(spec)
        add_child(track)
        _tracks.append(track)
    play(player, troupe)


## `fin`: [x, y, z, hacia dónde mira en grados].
func _leave(player: Player, mark: Array) -> void:
    player.global_position = to_global(PROP.vector(mark))
    player.velocity = Vector3.ZERO
    player.model.rotation.y = deg_to_rad(float(mark[3]))
    player.reset_motion()


func _write() -> void:
    if _data.is_empty():
        _data = read(id)
    length = _data["length"]
    for cut: Array in _data.get("cortes", []):   # [bandera, segundo]: sin esa bandera, la escena termina antes
        if not GameState.has_flag(cut[0]):
            length = minf(length, float(cut[1]))
    for raw: Dictionary in _data["lines"]:
        if not goes(raw):
            continue
        # `segun`: [[bandera, texto]…]; vale la primera bandera puesta
        var line := raw.duplicate()
        for option: Array in raw.get("segun", []):
            if GameState.has_flag(option[0]):
                line["text"] = option[1]
                break
        lines.append(line)
    for raw: Dictionary in _data["shots"]:
        if not goes(raw):
            continue
        var shot := raw.duplicate()
        for key: String in ["pos", "to_pos", "look", "to_look", "up"]:
            if shot.has(key):
                shot[key] = PROP.vector(shot[key])
        shots.append(shot)
    for cue: Array in _data["cues"]:
        cues.append([float(cue[0]), _cue_call.bind(cue)])


## Un plano o una línea con `si` va solo si esa bandera está puesta; con `no`, solo si no lo está. Los que sobran no dejan hueco: sigue el anterior.
static func goes(part: Dictionary) -> bool:
    return (not part.has("si") or GameState.has_flag(part["si"])) and (not part.has("no") or not GameState.has_flag(part["no"]))


func _cue_call(cue: Array) -> void:
    match cue[1]:
        "hush":
            AudioDirector.hush(float(cue[2]))
        "dead_silence":
            AudioDirector.dead_silence(float(cue[2]))
        "jolt":
            jolt(float(cue[2]))
            Sfx.vibrate(int(float(cue[2]) * 220.0))
        "vibrate":
            Sfx.vibrate(int(cue[2]))
        _:   # [segundo, sonido, decibeles, lugar o null, tono]
            Sfx.play(cue[1], to_global(PROP.vector(cue[3])) if cue.size() > 3 and cue[3] != null else null, float(cue[2]), 0.0, float(cue[4]) if cue.size() > 4 else 1.0)


func _show(t: float) -> void:
    for track in _tracks:
        track.call("follow", t)
    var index := 0
    while index + 1 < shots.size() and t >= float(shots[index + 1]["at"]) - 0.0001:
        index += 1
    var cut := index != _shot
    _shot = index
    if cut:
        cast.call("stage", shots[index])
        _air(shots[index])
    cast.pose(t - float(shots[index]["at"]))
    _show_line(t)
    _frame(shots[index], t, cut)
    if _data.has("negro") and t >= float(_data["negro"]):
        _black_out()


## Desde el segundo `negro` la pantalla queda negra, y sigue así al terminar: después viene el fin del capítulo. Cuelga de la sala, no de la escena.
func _black_out() -> void:
    if is_instance_valid(_black):
        return
    _black = CanvasLayer.new()
    _black.name = "Negro"
    _black.layer = 60
    var cover := ColorRect.new()
    cover.color = Color.BLACK
    cover.set_anchors_preset(Control.PRESET_FULL_RECT)
    _black.add_child(cover)
    get_parent().add_child(_black)


func stop(completed: bool) -> void:
    if not completed and is_instance_valid(_black):
        _black.queue_free()
    for track in _tracks:
        track.call("leave", 1.2 if completed else 0.4)
    _tracks.clear()
    super(completed)


## `aire`: cuánta de la luz pareja de la sala llega al plano (dentro del túnel, casi nada), y el color en que se pierde lo lejano.
func _air(shot: Dictionary) -> void:
    if not shot.has("aire"):
        _camera.environment = null
        return
    var own := get_viewport().find_world_3d().environment
    if own == null:
        return
    var air := own.duplicate() as Environment
    air.ambient_light_energy *= float(shot["aire"])
    air.background_energy_multiplier *= float(shot["aire"])
    if air.fog_enabled:
        air.fog_light_energy *= float(shot["aire"])
    _camera.environment = air
