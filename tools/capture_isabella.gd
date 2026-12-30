extends SceneTree
## Capturas de referencia de Isabella (hoja de personaje para Nano Banana): fondo neutro claro, luz de estudio, 1280x720.
## Salida: <carpeta>/isabella_{frente,tres_cuartos,perfil,espalda,cara}.png (+ isabella_armada_tres_cuartos.png con pistola).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tools/capture_isabella.gd -- docs/capturas_escenas

var cam: Camera3D
var player: Node3D


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    GameState.new_game()
    var stage := Node3D.new()
    root.add_child(stage)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.36, 0.37, 0.40)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.8, 0.8, 0.84)
    env.environment.ambient_light_energy = 0.55
    stage.add_child(env)
    # Luz principal, relleno y contraluz suave.
    for cfg: Array in [[Vector3(-35, -30, 0), 0.7], [Vector3(-20, 150, 0), 0.4], [Vector3(-40, 90, 0), 0.25]]:
        var sun := DirectionalLight3D.new()
        sun.rotation_degrees = cfg[0]
        sun.light_energy = cfg[1]
        stage.add_child(sun)
    var floor_mesh := MeshInstance3D.new()
    floor_mesh.mesh = PlaneMesh.new()
    (floor_mesh.mesh as PlaneMesh).size = Vector2(30, 30)
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color(0.3, 0.3, 0.32)
    floor_mesh.material_override = floor_mat
    stage.add_child(floor_mesh)
    cam = Camera3D.new()
    cam.fov = 28.0
    stage.add_child(cam)
    cam.make_current()
    player = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
    stage.add_child(player)
    player.set_physics_process(false)
    player.global_position = Vector3.ZERO
    GraphicsSettings.apply(stage)
    await create_timer(0.8).timeout
    # Modelo mira a +Z; yaw del modelo para cada vista.
    await _shot(out + "/isabella_frente.png", 0.0, false)
    await _shot(out + "/isabella_tres_cuartos.png", 40.0, false)
    await _shot(out + "/isabella_perfil.png", 90.0, false)
    await _shot(out + "/isabella_espalda.png", 180.0, false)
    await _shot(out + "/isabella_cara.png", 20.0, true)
    quit()


func _shot(file: String, yaw: float, face: bool) -> void:
    player.rotation_degrees.y = yaw
    if face:
        cam.fov = 14.0
        cam.global_position = Vector3(0.0, 1.62, 2.0)
        cam.look_at(Vector3(0.0, 1.6, 0.0))
    else:
        cam.fov = 22.0
        cam.global_position = Vector3(0.0, 0.9, 5.3)
        cam.look_at(Vector3(0.0, 0.85, 0.0))
    await create_timer(0.4).timeout
    await process_frame
    root.get_viewport().get_texture().get_image().save_png(file)
    print("guardada ", file)
