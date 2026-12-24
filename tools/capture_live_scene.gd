extends SceneTree
## Revisa una escena en vivo cuadro a cuadro: la congela en cada segundo pedido y guarda la imagen.
## Uso: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_live_scene.gd -- <carpeta> <lista|tope|juego> 0,1.5,3…

const ROOM := "res://levels/tracks/galpon_carga.tscn"


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    DirAccess.make_dir_recursive_absolute(args[0])
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://captura_viva_%s.json" % args[1]
    GameState.new_game()
    GameState.room_path = ROOM
    GameState.spawn_id = "from_convoy"
    change_scene_to_file("res://main.tscn")
    await create_timer(1.0).timeout
    var flow := (current_scene.get("room") as Node).get_node("SalinasFlow")
    var player := get_first_node_in_group("player") as Player
    if args[1] == "juego":
        flow.set("auto_start", false)
        for zone: CameraZone in flow.get_parent().find_children("*", "CameraZone", true, false):
            zone.get_camera().make_current()
            await _shot(args[0].path_join("juego_%s.jpg" % zone.name))
        quit()
        return
    flow.call("start_" + args[1], player)
    var scene := flow.get_node(args[1].capitalize())
    scene.set_process(false)
    var last := -1
    for text in args[2].split(","):
        var t := float(text)
        (scene.get("_letterbox") as Node).call("_process", 1.0)
        scene.set("_shot", -1)
        scene.set("clock", t)
        scene.call("_show", t)
        await _shot(args[0].path_join("%s_%05.2f.jpg" % [args[1], t]))
    quit()


func _shot(path: String) -> void:
    for i in 3:
        await process_frame
    root.get_viewport().get_texture().get_image().save_jpg(path, 0.9)
