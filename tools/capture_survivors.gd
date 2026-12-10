extends SceneTree
## Primeros planos de moribundos (S5) y de gente que huye: carga una sala, apunta una cámara a un nodo y guarda capturas.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tools/capture_survivors.gd -- <salida.png> <sala> <nodo> <dx> <dy> <dz> [accion] [segundos]
##   nodo: ruta desde la raíz de la sala (p. ej. Enemies/Fuentes). La cámara queda en nodo + (dx, dy, dz) y mira al nodo + 0,7 m de altura;
##   con 0 0 0 usa la cámara fija de la sala (variable PAINE_ISA="x,y,z" coloca a Isabella para activar la cámara de esa zona).
##   accion: «hablar» (interactúa con el nodo Survivor), «girar» (turn() tras hablar), «correr» (dispara la bandera `trigger` del nodo y espera).
var out_path := ""


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    out_path = args[0]
    var room_name: String = args[1]
    var node_path: String = args[2]
    var offset := Vector3(float(args[3]), float(args[4]), float(args[5]))
    var action: String = args[6] if args.size() > 6 else ""
    var seconds := float(args[7]) if args.size() > 7 else 0.0
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://captura_s5.json"
    GameState.new_game()
    GameState.give_pistol()
    change_scene_to_file("res://main.tscn")
    await _wait(1.2)
    var path := _room_path(room_name)
    var probe := (load(path) as PackedScene).instantiate()
    var spawn: String = probe.get_node("Spawns").get_child(0).name
    probe.free()
    SceneLoader.go_to(path, spawn)
    await _wait(1.3)
    var room: Room = current_scene.room
    var target := room.get_node(node_path) as Node3D
    # Con offset (0, 0, 0) se usa la cámara fija de la sala (salas con fondo prerenderizado: una cámara propia no cambiaría la imagen);
    # Isabella se coloca en PAINE_ISA="x,y,z" (para activar la cámara de esa zona). Con offset, ella se aparta para no tapar el plano.
    var custom := offset != Vector3.ZERO
    var isa := OS.get_environment("PAINE_ISA")
    if isa != "":
        var parts := isa.split(",")
        current_scene.player.global_position = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
    elif custom:
        current_scene.player.global_position = Vector3(0, -50, 0)
        current_scene.leo.global_position = Vector3(0, -50, 0)
    var cam := Camera3D.new()
    cam.fov = 45.0
    room.add_child(cam)
    if custom:
        cam.global_position = target.global_position + offset
        cam.look_at(target.global_position + Vector3(0, 0.7, 0))
        cam.make_current()
    else:
        await _wait(0.6)
    match action:
        "hablar":
            target.get_node("Survivor").interact(null)
        "girar":
            target.get_node("Survivor").interact(null)
            await _wait(0.2)
            target.turn()
        "correr":
            # Sin infectados en el plano: que se vea solo a quien corre.
            for enemy: Node in room.get_node("Enemies").get_children():
                enemy.queue_free()
            GameState.set_flag(str(target.get("trigger_flag")))
    # La cámara queda fija y sigue con la vista al nodo (gente que huye: sale a mitad de la carrera).
    var started := Time.get_ticks_msec()
    var limit := (seconds if seconds > 0.0 else 0.6) * 1000.0
    while Time.get_ticks_msec() - started < limit:
        await process_frame
        if custom:
            if action == "correr":
                cam.global_position = target.global_position + offset   # cámara que acompaña a quien corre
            cam.look_at(target.global_position + Vector3(0, 0.9, 0))
    print("objetivo: pos=", target.global_position, " visible=", target.visible, " cam=", cam.global_position)
    root.get_viewport().get_texture().get_image().save_png(out_path)
    print("captura: ", out_path)
    quit()


func _wait(seconds: float) -> void:
    await create_timer(seconds).timeout


func _room_path(room_name: String) -> String:
    for zone in ["station", "tracks", "buin", "maestranza", "centro_nos", "test"]:
        var path := "res://levels/%s/%s.tscn" % [zone, room_name]
        if ResourceLoader.exists(path):
            return path
    return ""
