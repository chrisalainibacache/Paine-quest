extends SceneTree
## Vista previa de la escopeta sola (revisión de arte). Uso:
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_shotgun_model.gd -- <carpeta>


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    var env := Environment.new()
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.35, 0.4, 0.5)
    sky_mat.sky_horizon_color = Color(0.6, 0.62, 0.65)
    sky_mat.ground_bottom_color = Color(0.08, 0.07, 0.06)
    sky_mat.ground_horizon_color = Color(0.45, 0.42, 0.4)
    sky.sky_material = sky_mat
    env.sky = sky
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.12, 0.12, 0.14)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
    env.ambient_light_energy = 1.0
    var we := WorldEnvironment.new()
    we.environment = env
    root.add_child(we)
    var key := DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-45, -35, 0)
    key.light_energy = 2.0
    root.add_child(key)
    var fill := OmniLight3D.new()
    fill.position = Vector3(-1.0, 0.8, 0.8)
    fill.light_energy = 1.2
    fill.omni_range = 6.0
    root.add_child(fill)
    var gun: Node3D = (load("res://assets/weapons/shotgun.glb") as PackedScene).instantiate()
    root.add_child(gun)
    var cam := Camera3D.new()
    root.add_child(cam)
    cam.fov = 30.0
    var views := {
        "lado": [Vector3(1.6, 0.05, 0.22), Vector3(0, 0.03, 0.22)],
        "tres_cuartos": [Vector3(1.0, 0.45, -0.7), Vector3(0, 0.04, 0.2)],
        "caja": [Vector3(0.5, 0.2, 0.3), Vector3(0, 0.06, 0.1)],
        "boca": [Vector3(0.35, 0.12, 1.0), Vector3(0, 0.08, 0.7)],
    }
    for k in views:
        cam.global_position = views[k][0]
        cam.look_at(views[k][1])
        cam.make_current()
        await create_timer(0.4).timeout
        root.get_viewport().get_texture().get_image().save_png(out + "/shotgun_%s.png" % k)
    quit()
