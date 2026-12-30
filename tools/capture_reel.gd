extends SceneTree
## Revisa o graba una escena hecha de planos (live_reel.gd) en su sala de verdad.
##   cuadros sueltos: … --resolution 1600x720 -s res://tools/capture_reel.gd -- <id> <carpeta> fotos 0.5,3,7.2
##   tramo:           … --fixed-fps 30 -s res://tools/capture_reel.gd -- <id> <carpeta> tramo <desde> <hasta>   (un JPG por cuadro)
##   sonido:          … --fixed-fps 30 --write-movie <a.png> -s … -- <id> <carpeta> sonido   (imprime en qué cuadro empieza)
const REEL := preload("res://levels/kit/live/live_reel.gd")


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/live/%s/escena.json" % args[0]))
    DirAccess.make_dir_recursive_absolute(args[1])
    LiveCue.enabled = false   # la sala no parte la suya encima
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://planos_%s_%d.json" % [args[0], OS.get_process_id()]
    GraphicsSettings.set_modern(true)
    GameState.new_game()
    GameState.room_path = data["sala"]
    for flag: String in data.get("banderas", []):   # cómo viene la partida que se graba
        GameState.set_flag(flag)
    change_scene_to_file("res://main.tscn")
    for i in 30:
        await process_frame
    var room := current_scene.get("room") as Node3D
    var scene := REEL.new()
    scene.set("id", args[0])
    room.get_node("Interactables").add_child(scene)   # como en el juego
    var player := get_first_node_in_group("player") as Player
    for sound: Node in root.get_node("SfxPlayer").get_children():   # lo que la sala alcanzó a tocar al abrirse no es de la escena
        sound.call("stop")
    scene.call("start", player)
    if args[2] == "sonido":
        (scene.get("_camera") as Camera3D).cull_mask = 0
        print("INICIO ", Engine.get_frames_drawn())
        await scene.finished
        print("FIN ", Engine.get_frames_drawn())
        quit()
        return
    var from := float(args[3]) if args[2] == "tramo" else 0.0
    if args[2] == "fotos":
        scene.set("cues", [])
    else:   # el remezón de cámara también viene en los avisos: solo se sacan los que ya pasaron
        scene.set("cues", (scene.get("cues") as Array).filter(func(cue: Array) -> bool: return float(cue[0]) >= from))
    (scene.get("_letterbox") as Node).call("_process", 1.0)
    if OS.has_environment("LIMPIO"):   # copia sin franjas ni subtítulos, para trabajarla en otro programa
        (scene.get("_letterbox") as CanvasLayer).visible = false
    if args[2] == "fotos":
        scene.set_process(false)
        for text in args[3].split(","):
            scene.set("_shot", -1)
            scene.set("clock", float(text))
            scene.call("_show", float(text))
            for i in 2:
                await process_frame
            scene.call("_show", float(text))   # otra vez: la sala prende sus sombras recién cuando ve la cámara nueva
            for i in 2:
                await process_frame
            await RenderingServer.frame_post_draw
            root.get_viewport().get_texture().get_image().save_jpg(args[1].path_join("%05.2f.jpg" % float(text)), 0.92)
        quit()
        return
    if float(args[3]) > 0.0:
        scene.set("clock", float(args[3]) - 1.0 / 30.0)
    while bool(scene.get("running")) and float(scene.get("clock")) < float(args[4]) - 0.001:
        await RenderingServer.frame_post_draw
        root.get_viewport().get_texture().get_image().save_jpg(args[1].path_join("%05d.jpg" % roundi(float(scene.get("clock")) * 30.0)), 0.97)
        await process_frame
    quit()
