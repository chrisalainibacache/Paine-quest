extends SceneTree
## Capturas y medición de Leo en un escenario simple (suelo + luz + cámara lateral).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 -s res://tools/capture_leo.gd -- <prefijo> <modo>...
##   modos: walk, run, sit, hiss, lie, groom, bench (mide ms por cuadro con Leo corriendo).
var leo: CharacterBody3D
var cam: Camera3D
var goal: Node3D
var stage: Node3D
var enemy: Node3D


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var prefix: String = args[0]
    SceneLoader.intros_enabled = false
    stage = Node3D.new()
    root.add_child(stage)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.12, 0.13, 0.16)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.45, 0.5, 0.6)
    stage.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, -35, 0)
    sun.light_energy = 1.1
    stage.add_child(sun)
    var floor_mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(40, 40)
    floor_mesh.mesh = plane
    var floor_mat := StandardMaterial3D.new()
    floor_mat.albedo_color = Color(0.3, 0.27, 0.24)
    floor_mesh.material_override = floor_mat
    stage.add_child(floor_mesh)
    var ground := StaticBody3D.new()
    var ground_shape := CollisionShape3D.new()
    ground_shape.shape = WorldBoundaryShape3D.new()
    ground.add_child(ground_shape)
    stage.add_child(ground)
    cam = Camera3D.new()
    cam.fov = 35.0
    stage.add_child(cam)
    cam.make_current()
    goal = Node3D.new()
    stage.add_child(goal)
    leo = (load("res://actors/companion/leo.tscn") as PackedScene).instantiate()
    leo.target = goal
    stage.add_child(leo)
    leo.get_script().guide_enabled = false
    for i in range(1, args.size()):
        await _mode(prefix, args[i])
    quit()


func _wait(seconds: float) -> void:
    await create_timer(seconds).timeout


func _follow() -> void:
    # Cámara 3/4 lateral, a la altura del lomo.
    var p := leo.global_position
    cam.global_position = p + Vector3(0.95, 0.42, 0.7)
    cam.look_at(p + Vector3(0, 0.2, 0))


func _sheet(file: String, anim_name: String, frames: int) -> void:
    # Hoja de contacto: varios cuadros de un ciclo, con Leo quieto en el origen.
    leo.set_physics_process(false)
    var ap := leo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    var length := ap.get_animation(anim_name).length
    var sheet := Image.create(960, 540, false, Image.FORMAT_RGBA8)
    for i in frames:
        ap.speed_scale = 1.0
        ap.play(anim_name, 0.0)
        ap.seek(length * i / frames, true)
        ap.speed_scale = 0.0
        _follow()
        await process_frame
        await process_frame
        var img := root.get_texture().get_image()
        img.resize(480, 270)
        sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i((i % 2) * 480, (i / 2) * 270))
    sheet.save_png(file)
    print("guardada ", file)
    leo.set_physics_process(true)


func _face(file: String) -> void:
    # Primer plano de la cabeza con la pupila en distintas luces (args: luz clara y luz oscura).
    leo.set_physics_process(false)
    var sk := leo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var body = leo._body
    var sheet := Image.create(960, 540, false, Image.FORMAT_RGBA8)
    for i in 2:
        body._pupil_target = 0.07 if i == 0 else 0.42
        body._pupil = body._pupil_target
        body._light_timer = 99.0
        await process_frame
        await process_frame
        var head: Vector3 = sk.global_transform * sk.get_bone_global_pose(3).origin
        cam.global_position = head + Vector3(0.28, 0.1, 0.34)
        cam.look_at(head + Vector3(0, 0.05, 0.05))
        await process_frame
        var img := root.get_texture().get_image()
        img.resize(480, 270)
        sheet.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i(i * 480, 0))
    sheet.save_png(file)
    print("guardada ", file)
    leo.set_physics_process(true)


func _mode(prefix: String, mode: String) -> void:
    if mode == "face":
        await _face(prefix + "_face.png")
        return
    if mode.begins_with("sheet:"):
        await _sheet(prefix + "_" + mode.get_slice(":", 1) + ".png", mode.get_slice(":", 1), 4)
        return
    if enemy:
        enemy.queue_free()
        enemy = null
    leo.global_position = Vector3.ZERO
    goal.global_position = Vector3(0, 0, 0.3)
    await _wait(0.8)
    match mode:
        "sheet":
            # Hoja de contacto: 4 cuadros de un ciclo de una animación (nombre en args[2]).
            pass
        "pose":
            goal.global_position = Vector3(0, 0, 40)
            await _wait(0.6)
            var sk := leo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
            var ap := leo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
            print("anim ", ap.current_animation, " playing ", ap.is_playing(), " speed ", ap.speed_scale, " active ", ap.active)
            for i in 4:
                await _wait(0.15)
                print("t=", snappedf(ap.current_animation_position, 0.01), " ", sk.get_bone_pose_rotation(sk.find_bone("Bone_009")), " ", sk.get_bone_pose_rotation(sk.find_bone("Bone_015")))
        "walk":
            await _shoot_moving(prefix + "_walk.png", 1.75, 2.0)
        "trot":
            await _shoot_moving(prefix + "_trot.png", 2.3, 2.0)
        "run":
            await _shoot_moving(prefix + "_run.png", 4.0, 2.0)
        "sit":
            await _wait(4.5)
            _follow()
            await _wait(0.2)
            _save(prefix + "_sit.png")
        "lie":
            leo.idle_time = 30.0
            await _wait(3.0)
            _follow()
            await _wait(0.2)
            _save(prefix + "_lie.png")
        "hiss":
            var s := GDScript.new()
            s.source_code = "extends Node3D\nfunc is_alive() -> bool:\n    return true\n"
            s.reload()
            enemy = Node3D.new()
            enemy.set_script(s)
            enemy.add_to_group("enemies")
            stage.add_child(enemy)
            enemy.global_position = Vector3(2.0, 0, 1.5)
            await _wait(0.75)
            _follow()
            await _wait(0.2)
            _save(prefix + "_hiss.png")
        "groom":
            leo.idle_time = 4.0
            await _wait(2.5)
            leo.start_groom()
            await _wait(0.9)
            _follow()
            await _wait(0.2)
            _save(prefix + "_groom.png")
        "bench":
            goal.global_position = Vector3(0, 0, 4000)
            await _wait(1.0)
            var total := 0.0
            var n := 0
            var t0 := Time.get_ticks_usec()
            for i in 240:
                _follow()
                await process_frame
            total = (Time.get_ticks_usec() - t0) / 240000.0
            print("BENCH ms/cuadro: ", snappedf(total, 0.01))
            # Costo de los scripts de Leo por separado.
            var t1 := Time.get_ticks_usec()
            for i in 300:
                leo._physics_process(0.016)
            print("BENCH _physics_process us: ", (Time.get_ticks_usec() - t1) / 300.0)


func _shoot_moving(file: String, lead: float, seconds: float) -> void:
    # La meta va siempre «lead» metros delante de Leo (a lo largo de +Z): fuerza una marcha fija.
    var elapsed := 0.0
    while elapsed < seconds:
        goal.global_position = leo.global_position + Vector3(0, 0, lead)
        await process_frame
        elapsed += 1.0 / 60.0
        _follow()
    var h := Vector2(leo.velocity.x, leo.velocity.z).length()
    print("MARCHA ", file.get_file(), ": velocidad ", snappedf(h, 0.01), " m/s, anim ", leo._anim.current_animation, ", speed_scale ", snappedf(leo._anim.speed_scale, 0.01))
    _save(file)


func _save(file: String) -> void:
    var img := root.get_texture().get_image()
    img.save_png(file)
    print("guardada ", file)
