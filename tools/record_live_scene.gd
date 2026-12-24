extends SceneTree
## Graba una escena en vivo tal como se juega; la usa tools/cinematics/make_mp4.sh.
##   imagen: … --resolution 1600x720 --fixed-fps 30 -s res://tools/record_live_scene.gd -- <lista|tope> <carpeta> <desde> <hasta>   (un JPG por cuadro)
##   sonido: … --fixed-fps 30 --write-movie <carpeta/a.png> -s … -- <lista|tope> sonido   (no dibuja la sala; imprime en qué cuadro empieza)

const ROOM := "res://levels/tracks/galpon_carga.tscn"


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var sound := args[1] == "sonido"
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://grabacion_%s.json" % args[0]
    GameState.new_game()
    GameState.room_path = ROOM
    GameState.spawn_id = "from_convoy"
    GameState.set_flag("talked:rojas")   # el video cuenta la partida en que Isabella encontró al sargento
    change_scene_to_file("res://main.tscn")
    for i in 24:   # la sala termina de aparecer (fundido de entrada)
        await process_frame
    var flow := (current_scene.get("room") as Node).get_node("SalinasFlow")
    flow.set("auto_start", false)
    flow.call("start_" + args[0], get_first_node_in_group("player"))
    var scene := flow.get_node(args[0].capitalize())
    if sound:
        (scene.get("_camera") as Camera3D).cull_mask = 0
        print("INICIO ", Engine.get_frames_drawn())
        await flow.scene_done
        print("FIN ", Engine.get_frames_drawn())
        quit()
        return
    if float(args[2]) > 0.0:
        scene.set("clock", float(args[2]) - 1.0 / 30.0)
        scene.set("cues", [])
        (scene.get("_letterbox") as Node).call("_process", 1.0)
    while bool(scene.get("running")) and float(scene.get("clock")) < float(args[3]) - 0.001:
        await RenderingServer.frame_post_draw
        var frame := roundi(float(scene.get("clock")) * 30.0)
        root.get_viewport().get_texture().get_image().save_jpg(args[1].path_join("%05d.jpg" % frame), 0.97)
        await process_frame
    quit()
