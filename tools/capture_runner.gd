extends SceneTree
## Revisión de la gente que huye (fleeing_survivor.gd): 3 fases del clip de carrera de un modelo, de lado.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_runner.gd -- <archivo.png> [modelo] [clip]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var kind: String = args[1] if args.size() > 1 else "office_worker"
    var clip: String = args[2] if args.size() > 2 else "Sprint"
    GameState.new_game()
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
    for i in 3:
        var runner := Node3D.new()
        runner.set_script(load("res://levels/kit/fleeing_survivor.gd"))
        runner.set("kind", kind)
        room.add_child(runner)
        runner.position = Vector3(-2.2 + i * 2.2, 0.0, 0.0)
        runner.visible = true   # fleeing_survivor se esconde hasta que corre
        var model := runner.get("_model") as Node3D
        model.rotation.y = PI / 2   # de lado, mirando hacia +X
        var anim := runner.get("_anim") as AnimationPlayer
        anim.play("z/" + clip)
        anim.seek(anim.get_animation("z/" + clip).length * (i + 0.5) / 3.0, true)
        anim.pause()
    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 1.0, 6.0)
    camera.fov = 38.0
    room.add_child(camera)
    camera.look_at(Vector3(0.0, 0.95, 0.0))
    camera.make_current()
    for i in 6:
        await process_frame
    root.get_viewport().get_texture().get_image().save_png(out)
    print("guardado ", out)
    quit()
