extends "res://tests/test_case.gd"
## Escenas hechas de planos del capítulo 1 («¿Quién está contigo?», «Cumplí», «Las manos», don Arturo, la muchacha y Hernán) y Skull en el tren descarrilado, en su sala de verdad: los textos caben y se
## alcanzan a leer, no falta ningún archivo, no se saltan, y al terminar o cortarse la sala queda como estaba.
## Uso: godot --headless --path . -s res://tests/reel_scene_test.gd

const REEL := preload("res://levels/kit/live/live_reel.gd")
const TRACK := preload("res://levels/kit/live/live_track.gd")
const ALL := ["boleteria", "cumpli", "manos", "arturo", "muchacha", "hernan", "skull_tren", "contesta", "cafe", "borrese", "no_mires", "vagon", "venia_detras"]

var _player: Player


func _run() -> void:
    await _start_game("user://reel_scene_test.json")
    var only := OS.get_environment("ESCENA")   # para probar una sola
    for id: String in ALL if only.is_empty() else [only]:
        var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/live/%s/escena.json" % id))
        # Una partida sin nada visto y la que se graba: los textos y los planos que cambian según las banderas también tienen que calzar.
        for flags: Array in [[], data["banderas"]] if data.has("banderas") else [[]]:
            for flag: String in flags:
                GameState.set_flag(flag)
            _texts(id, data)
            _files(id, data)
            await _plays(id, data)
    _finish()


func _texts(id: String, data: Dictionary) -> void:
    var length := float(data["length"])
    _check(length >= 18.0 and length <= {"vagon": 42.5, "venia_detras": 36.0}.get(id, 32.0), "%s: dura entre 18 y 32 s (%.1f)" % [id, length])
    var last := 0.0
    var slow := PackedStringArray()
    for line: Dictionary in data["lines"].filter(REEL.goes):
        var text: String = line["text"]
        for option: Array in line.get("segun", []):
            if String(option[1]).length() > text.length():
                text = option[1]   # la más larga manda
        var time := float(line["until"]) - float(line["at"])
        if text.length() > 70 or "carabinero" in text.to_lower() or time < 1.39 or float(line["at"]) < last - 0.001 or float(line["until"]) > length \
                or (":" in text and Dialogue.speaker_of(text).is_empty()):   # sin nombre = lo que piensa Isabella
            slow.append("%s (%.2f s)" % [text, time])
        last = float(line["until"])
    _check(slow.is_empty(), "%s: los textos caben, se leen y no se pisan %s" % [id, slow])
    if id == "venia_detras":   # Skull no se da vuelta a mirarla al final
        var end: Dictionary = data["shots"][-1]
        _check(not end.has("beast") and not end.has("bestia") and "cerca" in end["people"], "%s: termina en la cara de ella, sin Skull" % id)


func _files(id: String, data: Dictionary) -> void:
    var folder := "res://data/live/%s/" % id
    var missing := PackedStringArray()
    var last := -1.0
    for shot: Dictionary in data["shots"]:
        if REEL.goes(shot) and float(shot["at"]) <= last:
            missing.append("plano fuera de orden: %s" % shot["at"])
        if REEL.goes(shot):
            last = float(shot["at"])
        var clips: Array = (shot["people"] as Dictionary).values()
        if shot.has("objects"):
            clips.append(shot["objects"])
        for clip: String in clips:
            if not ResourceLoader.exists(folder + clip + ".res"):
                missing.append(clip)
        for swap: Array in shot.get("screens", []):
            if not ResourceLoader.exists(folder + String(swap[2])):
                missing.append(swap[2])
        for prop: String in shot.get("show", []):
            if not (data["props"] as Dictionary).has(prop):
                missing.append(prop)
    for cue: Array in data["cues"]:
        if not cue[1] in ["hush", "dead_silence", "jolt", "vibrate"] and not ResourceLoader.exists("res://assets/audio/sfx/%s_1.ogg" % cue[1]) and not ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % cue[1]):
            missing.append("sonido " + String(cue[1]))
    for track: Array in data.get("pistas", []):
        # Una pista con curva ([archivo, bus, dB, desde, [[segundo, dB]…]]) tiene que alcanzar hasta que se calla; sin curva, toda la escena.
        var until := float(track[4][-1][0]) if track.size() > 4 else float(data["length"])
        if not ResourceLoader.exists(track[0]) or AudioServer.get_bus_index(track[1]) < 0 or (load(track[0]) as AudioStream).get_length() < minf(until, float(data["length"])) + (float(track[3]) if track.size() > 3 else 0.0) - 0.1:
            missing.append("pista " + String(track[0]))
    _check(missing.is_empty(), "%s: no falta ninguna actuación, imagen ni sonido %s" % [id, missing])


func _plays(id: String, data: Dictionary) -> void:
    var room_path: String = data["sala"]
    GameState.room_path = room_path
    var packed := (load(room_path) as PackedScene).instantiate()
    var spawn := String(packed.get_node("Spawns").get_child(0).name)
    packed.free()
    SceneLoader.go_to(room_path, spawn)
    await _seconds(1.3)
    var room := main.get("room") as Node3D
    _player = get_first_node_in_group("player") as Player
    for path: String in data.get("hide", []):
        _check(room.get_node_or_null(path) != null, "%s: existe lo que se esconde (%s)" % [id, path])
    var scene := REEL.new()
    scene.set("id", id)
    room.get_node("Interactables").add_child(scene)   # como en el juego
    var before := _state(room)
    scene.call("start", _player)
    await _frames(3)
    var hud := get_first_node_in_group("hud") as CanvasLayer
    _check(bool(scene.get("running")) and _player.controls_locked and not hud.visible and not _player.model.visible, "%s: la escena toma el control" % id)
    _check(root.get_camera_3d() == scene.get("_camera"), "%s: manda la cámara de la escena" % id)
    await _seconds(0.3)   # la sala suelta su imagen fija un par de cuadros después
    var air: Environment = (scene.get("_camera") as Camera3D).environment
    _check(air == null or not air.has_meta("photo"), "%s: el primer plano no parte con el aire de la imagen fija" % id)
    var tap := InputEventMouseButton.new()
    tap.pressed = true
    var line: Dictionary = data["lines"][0] if not (data["lines"] as Array).is_empty() else {"at": 1.0}   # la de Skull no tiene texto
    scene.set("clock", float(line["at"]) + 0.3)
    await _frames(2)
    scene.call("_on_touch", tap)
    _check(float(scene.get("clock")) < float(line["at"]) + 0.9, "%s: un toque apurado no adelanta" % id)
    await _tracks(id, data, scene)
    var length: float = scene.get("length")
    for shot: Dictionary in data["shots"].filter(REEL.goes):
        scene.set("clock", float(shot["at"]) + 0.2)
        await _frames(2)
    _check(bool(scene.get("running")), "%s: pasa por todos sus planos" % id)
    scene.set("clock", length - 0.1)
    await _seconds(1.6 if data.has("pistas") else 0.6)
    _check(_playing(scene).is_empty(), "%s: al terminar no sigue sonando ninguna pista" % id)
    _check(not bool(scene.get("running")) and _state(room) == before and not _player.controls_locked and hud.visible and _player.model.visible and not Dialogue.is_open(), "%s: al terminar queda todo como estaba %s" % [id, _changed(before, _state(room))])
    scene.call("start", _player)
    await _frames(3)
    scene.call("stop", false)
    await _seconds(0.4)
    _check(_state(room) == before and not _player.controls_locked and _player.model.visible, "%s: cortada a la mitad, también %s" % [id, _changed(before, _state(room))])
    scene.queue_free()
    await _frames(2)


## La música y el sonido grabados van pegados a la imagen: si un toque adelanta el reloj, saltan con él. Cada una suena solo donde su curva la deja.
func _tracks(id: String, data: Dictionary, scene: Node) -> void:
    if id == "skull_tren":   # esa usa la música del juego
        return
    _check(data.has("pistas"), "%s: tiene música" % id)
    for at: float in [2.0, 9.0, float(scene.get("length")) - 2.5]:
        scene.set("clock", at)
        await _seconds(0.3)
        var now := float(scene.get("clock"))
        var wrong := PackedStringArray()
        for track: Array in data.get("pistas", []):
            var since := float(track[3]) if track.size() > 3 else 0.0
            var level := TRACK.level_of(track, now)
            var on := _playing(scene).filter(func(player: AudioStreamPlayer) -> bool: return player.stream.resource_path == track[0] and absf(player.get_playback_position() - since - now) < 0.3)
            if on.is_empty() != (level <= TRACK.OFF):
                wrong.append("%s desde %.1f (%.0f dB)" % [String(track[0]).get_file(), since, level])
        _check(wrong.is_empty(), "%s: la música va con la imagen en el segundo %.0f %s" % [id, at, wrong])


func _playing(scene: Node) -> Array:
    return scene.find_children("*", "AudioStreamPlayer", true, false).filter(func(track: AudioStreamPlayer) -> bool: return track.playing)


## Lo que quedó distinto (para que la falla diga qué es).
func _changed(before: Array, after: Array) -> Array:
    return after.filter(func(row: Array) -> bool: return not row in before) + before.filter(func(row: Array) -> bool: return not row in after)


## Lo que la escena toca de la sala: qué se ve y qué luces parpadean.
func _state(room: Node3D) -> Array:
    var out := []
    for node: Node3D in room.find_children("*", "Node3D", true, false):
        if node.find_parent("Elenco") == null and node.name != "Elenco" and node.get_script() != REEL and not String(node.name).begins_with("@") and not _is_thrown(node):   # sin los destellos, que laten solos
            out.append([String(room.get_path_to(node)), node.visible, node.is_processing() if node is Light3D else false])
    return out


## La botella, la piedra o el fierro que un infectado alcanza a tirar antes o después de la escena: no es cosa de ella.
func _is_thrown(node: Node) -> bool:
    return (node.scene_file_path + node.get_parent().scene_file_path).contains("res://assets/props/thrown/")
