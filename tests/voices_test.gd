extends SceneTree
## Voces grabadas: cada una calza EXACTA con un texto del juego, su audio está, cabe antes de la línea que sigue, suena al aparecer el texto, se
## corta al saltárselo y mueve la boca de quien habla. Uso: godot --headless --path . -s res://tests/voices_test.gd
const REEL := preload("res://levels/kit/live/live_reel.gd")
var _failures := 0


func _init() -> void:
    _run.call_deferred()


func _check(ok: bool, text: String) -> void:
    print("  ok  " if ok else "  XX  ", text)
    if not ok:
        _failures += 1


func _run() -> void:
    var spoken := {}   # texto -> [dónde, segundos hasta la línea que sigue]
    for scene in DirAccess.get_directories_at("res://data/live"):
        if not FileAccess.file_exists("res://data/live/%s/escena.json" % scene):
            continue
        var data: Dictionary = REEL.read(scene)
        for i in (data["lines"] as Array).size():
            var line: Dictionary = data["lines"][i]
            var next := float(data["lines"][i + 1]["at"]) if i + 1 < data["lines"].size() else float(data["length"])
            for text: String in [line["text"]] + (line.get("segun", []) as Array).map(func(option: Array) -> String: return option[1]):
                spoken[text] = [scene, next - float(line["at"])]
    for flag: bool in [true, false]:
        GameState.new_game()
        if flag:
            GameState.set_flag("talked:rojas")
        for path: String in ["res://levels/kit/live/salinas_lista.gd", "res://levels/kit/live/salinas_tope.gd"]:
            var scene := (load(path) as GDScript).new() as Node
            scene.call("_write")
            var lines: Array = scene.get("lines")
            for i in lines.size():
                spoken[lines[i]["text"]] = [path.get_file(), (float(lines[i + 1]["at"]) if i + 1 < lines.size() else float(scene.get("length"))) - float(lines[i]["at"])]
            scene.free()
    var said := ""   # lo que se dice en mensajes: ahí no hay apuro, la línea espera el toque
    for path: String in ["res://levels/tracks/sala_locomotora.tscn"]:
        said += FileAccess.get_file_as_string(path)
    var used := {}
    for text: String in Voices.list():
        var voice: Dictionary = Voices.list()[text]
        used[voice["file"]] = true
        _check(ResourceLoader.exists(Voices.FOLDER + voice["file"] + ".ogg") and not Dialogue.speaker_of(text).is_empty(), "%s: está su audio y se sabe quién habla" % voice["file"])
        _check(spoken.has(text) or text in said, "%s: el texto es el mismo del juego («%s»)" % [voice["file"], text])
        if spoken.has(text):
            _check(Voices.seconds(text) <= float(spoken[text][1]) + 0.02, "%s: cabe antes de la línea que sigue en %s (%.2f s de %.2f)" % [voice["file"], spoken[text][0], Voices.seconds(text), spoken[text][1]])
        var stream := load(Voices.FOLDER + voice["file"] + ".ogg") as AudioStream
        _check(absf(stream.get_length() - float(voice["seconds"])) < 0.1 and absf((voice["mouth"] as Array).size() / 30.0 - float(voice["seconds"])) < 0.15, "%s: la boca dura lo mismo que la voz" % voice["file"])
    for file in DirAccess.get_files_at(Voices.FOLDER):
        if file.ends_with(".ogg"):
            _check(used.has(file.get_basename()), "%s: se usa" % file)
    var missing := spoken.keys().filter(func(text: String) -> bool: return Dialogue.speaker_of(text) in ["Arturo", "Paz", "Fuentes", "Salinas"] and not Voices.has(text))
    _check(missing.is_empty(), "nadie que ya tiene voz se queda mudo en una escena %s" % [missing])
    await _heard()
    await _mouth()
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "FALLA", _failures])
    quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
    await create_timer(seconds).timeout


func _heard() -> void:
    var bars := (load("res://ui/cinematic/letterbox.gd") as GDScript).new() as Node
    root.add_child(bars)
    bars.call("show_line", "Fuentes: ¿La mandó mi teniente?")
    await _wait(0.4)
    _check(Voices.is_speaking() and Voices.last == "Fuentes: ¿La mandó mi teniente?", "al aparecer el texto suena su voz")
    bars.call("show_line", "Isabella: «No. Busco a mi hermana.»")
    await _wait(0.1)
    _check(Voices.is_speaking(), "una línea sin voz no corta la que está terminando")
    Voices.stop()
    await _wait(0.3)
    _check(not Voices.is_speaking(), "al saltarse la línea, se calla")
    bars.free()


func _mouth() -> void:
    var text := "Fuentes: Ya ni me miran, ¿cachó? Saben que soy de ellos."
    var body := (load("res://assets/characters/milicia/fuentes.glb") as PackedScene).instantiate()
    root.add_child(body)
    var skeleton := body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var jaw := skeleton.find_bone(Voices.JAW)
    var rest := skeleton.get_bone_rest(jaw).basis.get_rotation_quaternion()
    var widest := 0.0
    var closed := 99.0
    for i in int(Voices.seconds(text) * 30.0):
        Voices.move_mouth(text, i / 30.0, [skeleton])
        var open := rad_to_deg(rest.angle_to(skeleton.get_bone_pose_rotation(jaw)))
        widest = maxf(widest, open)
        closed = minf(closed, open)
    _check(widest > 9.0 and widest < 14.0 and closed < 1.0, "la boca se abre y se cierra con la voz (%.1f a %.1f grados)" % [closed, widest])
    Voices.move_mouth(text, Voices.seconds(text) + 0.1, [skeleton])
    _check(rest.angle_to(skeleton.get_bone_pose_rotation(jaw)) < 0.01, "al terminar queda cerrada")
    body.free()
