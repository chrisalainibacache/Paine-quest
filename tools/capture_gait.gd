extends SceneTree
## Revisión de la marcha de Isabella: 4 fases de una animación (frente 3/4 y de lado).
## Uso: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_gait.gd -- <archivo.png> <anim> [lado|frente]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var anim_name: String = args[1] if args.size() > 1 else "Walk"
    var view: String = args[2] if args.size() > 2 else "frente"
    GameState.new_game()
    GraphicsSettings.set_modern(true)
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
    var lib := load("res://actors/player/cony_animations.res") as AnimationLibrary
    var length := lib.get_animation(anim_name).length
    for i in 5:
        var holder := Node3D.new()
        var model := (load("res://assets/characters/ignacia/ignacia.glb") as PackedScene).instantiate() as Node3D
        holder.add_child(model)
        var ap := AnimationPlayer.new()
        holder.add_child(ap)
        ap.root_node = ap.get_path_to(model)
        ap.add_animation_library(&"cony", lib)
        room.add_child(holder)
        holder.position = Vector3(-3.2 + i * 1.6, 0.0, 0.0)
        holder.rotation.y = 0.6 if view == "frente" else PI / 2
        ap.play("cony/" + anim_name)
        ap.seek(length * i / 5.0, true)
        ap.pause()
    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 1.0, 5.6)
    camera.fov = 38.0
    room.add_child(camera)
    camera.look_at(Vector3(0.0, 0.95, 0.0))
    camera.make_current()
    for i in 6:
        await process_frame
    root.get_viewport().get_texture().get_image().save_png(out)
    print("guardado ", out, " largo=", length)
    quit()
