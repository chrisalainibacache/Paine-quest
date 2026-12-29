extends "res://levels/kit/live/live_scene.gd"
## Escena en vivo hecha de planos: todo (cámaras, actuación, objetos, luces, textos y sonidos) sale de data/live/<id>/escena.json, que
## escribe tools/cinematics/escenas/<id>.py. Se juega en la sala de verdad.

const PROP := preload("res://levels/kit/live/live_prop.gd")
const TROUPE := preload("res://levels/kit/live/live_troupe.gd")
const FOLDER := "res://data/live/"

@export var id := ""

var _data: Dictionary = {}
var _black: CanvasLayer
var _film: CanvasLayer   # el trozo de video
var _own_air: Environment   # el aire de la sala con que se armó el del plano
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
    if data.has("video"):
        files.append(FOLDER + scene_id + "/" + data["video"]["archivo"])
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
    tracks.assign(_data.get("pistas", []))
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
    _follow(t)
    var index := 0
    while index + 1 < shots.size() and t >= float(shots[index + 1]["at"]) - 0.0001:
        index += 1
    var cut := index != _shot
    _shot = index
    if cut:
        cast.call("stage", shots[index])
    if cut or get_viewport().find_world_3d().environment != _own_air:   # al partir, la sala recién está soltando su imagen fija
        _air(shots[index])
    cast.pose(t - float(shots[index]["at"]))
    _show_line(t)
    _frame(shots[index], t, cut)
    if _data.has("video") and t >= float(_data["video"]["at"]):
        _roll_film(_data["video"])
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


## `video`: {at, archivo[, db, alto]}: desde ese segundo, entre las dos franjas negras de siempre, corre un video (Ogg Theora, lo único que Godot
## trae para el teléfono) con su sonido. `alto`: qué parte se conserva, porque el hueco es más ancho que el video: de 0 (lo de arriba) a 1 (lo de
## abajo), o una curva [[segundo del video, cuánto]…] para que la vista suba o baje. Mientras corre, la sala no se dibuja.
func _roll_film(spec: Dictionary) -> void:
    if not is_instance_valid(_film):
        _film = CanvasLayer.new()
        _film.name = "Video"
        _film.layer = _letterbox.layer - 1
        var back := ColorRect.new()
        back.name = "Back"
        back.color = Color.BLACK
        back.set_anchors_preset(Control.PRESET_FULL_RECT)
        back.visible = false
        _film.add_child(back)
        var screen := VideoStreamPlayer.new()
        screen.name = "Screen"
        screen.stream = load(FOLDER + id + "/" + spec["archivo"])
        screen.expand = true
        screen.bus = &"Ambience"
        screen.volume_db = spec.get("db", 0.0)
        screen.process_priority = -1   # avanza antes que esta función: la altura de la vista corresponde al cuadro que se ve
        back.add_child(screen)
        add_child(_film)
        screen.play()
    var shown := _film.get_node("Back/Screen") as VideoStreamPlayer
    if shown.stream_position <= 0.0:   # antes del primer cuadro se sigue viendo la sala, y si el video se acaba antes que la escena queda el último
        return
    get_viewport().disable_3d = true
    (_film.get_node("Back") as Control).visible = true
    var view := (_film.get_node("Back") as Control).size
    var gap := Vector2(view.x, view.y * (1.0 - 2.0 * LETTERBOX.BAR_FRACTION))
    var picture := Vector2(16.0, 9.0) * maxf(gap.x / 16.0, gap.y / 9.0)
    shown.size = picture
    shown.position = Vector2((gap.x - picture.x) * 0.5, (view.y - gap.y) * 0.5 + (gap.y - picture.y) * _height_at(spec.get("alto", 0.5), shown.stream_position))


static func _height_at(spec: Variant, t: float) -> float:
    if not spec is Array:
        return float(spec)
    var level := float(spec[0][1])
    for i in (spec as Array).size() - 1:
        if t >= float(spec[i][0]):
            level = remap(minf(t, float(spec[i + 1][0])), float(spec[i][0]), float(spec[i + 1][0]), float(spec[i][1]), float(spec[i + 1][1]))
    return level


func stop(completed: bool) -> void:
    if is_instance_valid(_film):
        get_viewport().disable_3d = false
        _film.queue_free()
    if not completed and is_instance_valid(_black):
        _black.queue_free()
    super(completed)


## `aire`: cuánta de la luz pareja de la sala llega al plano (dentro del túnel, casi nada), y el color en que se pierde lo lejano.
func _air(shot: Dictionary) -> void:
    _own_air = get_viewport().find_world_3d().environment
    if not shot.has("aire"):
        _camera.environment = null
        return
    if _own_air == null:
        return
    var air := _own_air.duplicate() as Environment
    air.ambient_light_energy *= float(shot["aire"])
    air.background_energy_multiplier *= float(shot["aire"])
    if air.fog_enabled:
        air.fog_light_energy *= float(shot["aire"])
    _camera.environment = air
