extends SceneTree
## Los muertos y los tirados de los capítulos 1 y 2, con el cuerpo más grande que les puede tocar (infected.gd, _vary_look: ±6 %), no quedan con
## la mano o el pie dentro de un muro o un mueble. En la partida automática sale al azar: pasaba una vez de cada cuatro.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/corpse_walls_test.gd

const PROBE := preload("res://tests/bot/clip_probe.gd")
const BIGGEST := 1.06
const ROOMS := ["station/platform", "station/sala_maquinas", "station/service_corridor", "station/south_platform", "tracks/convoy_side",
    "tracks/cuarto_drenaje", "tracks/derailed_train", "tracks/track_north", "tracks/underpass", "tracks/vagon_reventado", "tracks/wagon_interior"]

var _failures: Array[String] = []


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    load("res://levels/kit/encounter/encounter_director.gd").enabled = false
    LiveCue.enabled = false
    SaveSystem.save_path = "user://prueba_muros.json"
    GraphicsSettings.set_modern(true)
    var bodies := 0
    for path: String in ROOMS:
        GameState.new_game()
        for flag: String in ["found:pistol", "met:arturo", "met:hernan"]:
            GameState.set_flag(flag, true)
        GameState.room_path = "res://levels/%s.tscn" % path
        GameState.spawn_id = ""
        change_scene_to_file("res://main.tscn")
        await _frames(50)
        var room: Node = current_scene.get("room")
        (get_first_node_in_group("player") as Player).cinematic_immune = true
        for body: Infected in room.find_children("*", "Infected", true, false):
            if body.start_state in ["corpse", "lying"]:
                bodies += 1
                body.model.scale = Vector3.ONE * body.data.body_scale * BIGGEST
        var probe := PROBE.new()
        room.add_child(probe)
        await _frames(150)
        var stuck: Array[String] = []
        for key: String in probe.findings:
            var found: Dictionary = probe.findings[key]
            if not found.mover:
                stuck.append("%s, %.0f cm" % [key, found.depth * 100.0])
        _check(stuck.is_empty(), "%s: nadie tirado queda dentro de un muro (%s)" % [path, "; ".join(stuck)])
    _check(bodies >= 12, "se miraron los tirados (%d)" % bodies)
    for failure in _failures:
        printerr("FALLA: " + failure)
    print("RESULTADO: ", "OK (0 fallas)" if _failures.is_empty() else "ERROR (%d fallas)" % _failures.size())
    quit(0 if _failures.is_empty() else 1)


func _frames(count: int) -> void:
    for i in count:
        await physics_frame


func _check(ok: bool, what: String) -> void:
    print("  ok  " if ok else "  XX  ", what)
    if not ok:
        _failures.append(what)
