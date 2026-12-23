extends SceneTree
## Verifica la pantalla de arranque con el logo de Doc Games: carga, se puede saltar y lleva a la pantalla de título.

var failures: Array[String] = []


func _init() -> void:
    preload("res://tests/mix_wait.gd").every_frame(self)
    _run.call_deferred()


func _run() -> void:
    _check(ProjectSettings.get_setting("application/run/main_scene") == "res://ui/splash/studio_splash.tscn", "la escena principal es el logo de Doc Games")
    var scene := load("res://ui/splash/studio_splash.tscn") as PackedScene
    _check(scene != null, "la escena del logo carga")
    if scene != null:
        var splash := scene.instantiate()
        root.add_child(splash)
        await process_frame
        _check(splash.get_node_or_null("Logo") is TextureRect and (splash.get_node("Logo") as TextureRect).texture != null, "muestra el logo")
        splash.call("_leave")
        await create_timer(1.2).timeout
        _check(current_scene != null and current_scene.scene_file_path == "res://ui/title/title_screen.tscn", "después del logo aparece la pantalla de título")
    print("\nRESULTADO: %s (%d fallas)" % ["OK" if failures.is_empty() else "FALLÓ", failures.size()])
    for f in failures:
        print("  XX ", f)
    quit(0 if failures.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
    if not ok:
        failures.append(what)
    print("  %s %s" % ["OK" if ok else "XX", what])
