extends SceneTree
## Revisión de la postura de Isabella (player_posture.gd): Bien, Precaución y Peligro, caminando con el pie derecho
## apoyado (cojera) y quieta con la pose armada.
## Uso: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_posture.gd -- <archivo.png> [lado|frente] [Walk|Pistol_Idle]

const HEALTH := [100, 50, 15]
const LABELS := ["Bien", "Precaución", "Peligro"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var view: String = args[1] if args.size() > 1 else "frente"
    var clip: String = args[2] if args.size() > 2 else "Walk"
    GameState.new_game()
    GameState.inventory.clear()
    GameState.give_pistol()
    var room := Node3D.new()
    root.add_child(room)
    var ground := MeshInstance3D.new()
    ground.mesh = PlaneMesh.new()
    ground.mesh.size = Vector2(20, 20)
    room.add_child(ground)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.16, 0.16, 0.19)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.6, 0.6, 0.64)
    room.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-40, 30, 0)
    room.add_child(sun)
    var players: Array[Player] = []
    for i in HEALTH.size():
        var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
        room.add_child(player)
        player.global_position = Vector3(-1.3 + i * 1.3, 0.0, 0.0)
        player.model.rotation.y = {"frente": 0.6, "cara": 0.0}.get(view, PI / 2)
        player.health = HEALTH[i]
        players.append(player)
    var label := Label3D.new()
    room.add_child(label)
    label.text = "   ".join(LABELS)
    label.position = Vector3(0, 2.05, 0)
    label.font_size = 48
    await process_frame
    await process_frame
    for player in players:
        player.set_physics_process(false)
        player._speed = 1.0 if clip == "Walk" else 0.0
        player.anim.play("cony/" + clip, 0.0)
    # Busca la fase del clip con el pie derecho más abajo (apoyado), para ver la cojera.
    var length := players[0].anim.current_animation_length
    var phase := 0.0
    if clip == "Walk":
        var skeleton := players[0].model.find_child("GeneralSkeleton", true, false) as Skeleton3D
        var best := -INF
        for k in 40:
            var t := length * k / 40.0
            players[0].anim.seek(t, true)
            var left := skeleton.get_bone_global_pose(skeleton.find_bone("LeftFoot")).origin.y
            var right := skeleton.get_bone_global_pose(skeleton.find_bone("RightFoot")).origin.y
            if left - right > best:
                best = left - right
                phase = t
    for player in players:
        player.anim.seek(phase, true)
        player.anim.pause()
    for i in 90:   # deja que la postura llegue a su peso (entra a 2,5/s)
        await process_frame
    var camera := Camera3D.new()
    room.add_child(camera)
    camera.position = Vector3(0.0, 1.0, 3.3)
    camera.look_at(Vector3(0.0, 0.9, 0.0))
    camera.make_current()
    for i in 5:
        await process_frame
    root.get_viewport().get_texture().get_image().save_png(out)
    print("capture_posture: ", out, " (", clip, ", fase ", snappedf(phase, 0.01), " s)")
    quit()
