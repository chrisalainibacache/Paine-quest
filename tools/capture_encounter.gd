extends SceneTree
## Capturas de una escena de encuentro (levels/kit/encounter): carga la sala, deja correr la escena en tiempo real y guarda una imagen
## a cada segundo pedido (contado desde que bajan las franjas). Sirve para revisar caras, brazos, franjas y subtítulos.
## Uso (PAINE_SCALE = escala de tiempo, 0,25 por defecto): xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tools/capture_encounter.gd -- <prefijo> <sala> <spawn> <t1,t2,...> [nodo]
##   p. ej.: ... -- /tmp/enc levels/test/encounter_lab.tscn start 2,5,8,11,13 Arturo
##   Hernán (con la pistola): PAINE_PISTOL=1 ... -- /tmp/hernan levels/station/oficina_jefe.tscn from_ticket_office 1,3,5,7,9,11,13,15,16.5 Hernan
##   el andén: ... -- /tmp/arturo levels/station/platform.tscn start 2,5,8,11,13,15,16,17,17.5 Arturo
const DIRECTOR := preload("res://levels/kit/encounter/encounter_director.gd")


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var prefix: String = args[0]
    var room_path := "res://" + args[1]
    var spawn: String = args[2]
    var times: PackedFloat32Array = []
    for t in String(args[3]).split(","):
        times.append(float(t))
    var node_name: String = args[4] if args.size() > 4 else "Arturo"
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    load("res://actors/companion/leo.gd").guide_enabled = false
    SaveSystem.save_path = "user://captura_encuentro.json"
    GameState.new_game()
    GameState.set_flag("intro:" + room_path)   # salas cuya escena empieza al terminar la intro (andén)
    if OS.get_environment("PAINE_PISTOL") != "":
        GameState.give_pistol()   # escenas que piden la pistola (Hernán en la oficina del jefe)
        GameState.set_flag("beat:paz_1")   # sin el mensaje de Paz, que abriría un diálogo al entrar
    change_scene_to_file("res://main.tscn")
    await _wait(1.2)
    DIRECTOR.enabled = true
    DIRECTOR.video_enabled = OS.get_environment("PAINE_VIDEO") != ""   # PAINE_VIDEO=1: el FMV de la sala (muchacha, Arturo); sin ella, la escena viva
    SceneLoader.go_to(room_path, spawn)
    await _wait(1.3)
    var director: Node = current_scene.room.get_node("Interactables/" + node_name)
    while director.state != DIRECTOR.State.ARRIVING and director.state != DIRECTOR.State.VIDEO:
        await process_frame
        if director.state == DIRECTOR.State.DONE:
            print("la escena terminó sin empezar")
            quit(1)
            return
    # Con el render por software (xvfb) los cuadros tardan: se baja la escala de tiempo para que cada cuadro cubra poca simulación y el
    # tiempo de la escena (cuadros de física ÷ 60 × escala) sea exacto.
    Engine.time_scale = float(OS.get_environment("PAINE_SCALE")) if OS.get_environment("PAINE_SCALE") != "" else 0.25
    var started := Engine.get_physics_frames()
    var next := 0
    while director.state != DIRECTOR.State.DONE and next < times.size():
        await process_frame
        var now := (Engine.get_physics_frames() - started) / float(Engine.physics_ticks_per_second) * Engine.time_scale   # tiempo de simulación (el delta de cada cuadro de física va escalado)
        if now >= times[next]:
            var file := "%s_%04.1f.png" % [prefix, times[next]]
            root.get_viewport().get_texture().get_image().save_png(file)
            var actor: Node3D = director.actor
            print("t=%.1f estado=%s actor=%s isabella=%s franjas=%.2f -> %s" % [now, DIRECTOR.State.keys()[director.state],
                actor.global_position if actor != null else "-", current_scene.player.global_position, _bars(), file])
            next += 1
    quit()


func _bars() -> float:
    var boxes := get_nodes_in_group("letterbox")
    return boxes[0].amount() if not boxes.is_empty() else 0.0


func _wait(seconds: float) -> void:
    await create_timer(seconds).timeout
