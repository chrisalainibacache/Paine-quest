extends SceneTree
## Revisión de arte y costo de las heridas, los chorros y el estado herido (Z11-Z13): 6 infectados reciben una ráfaga
## de tiros (pecho, cabeza y piernas). Guarda capturas y anota el tiempo medio de cuadro antes y durante la ráfaga.
## Uso: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_hurt.gd -- <carpeta>
const TYPES := ["infected", "infected_worker", "infected_pale", "infected_heavy", "infected_burnt", "infected_fast"]


func _init() -> void:
    _run.call_deferred()


func _frame_ms(seconds: float) -> float:
    var total := 0
    var frames := 0
    var end := Time.get_ticks_msec() + int(seconds * 1000.0)
    while Time.get_ticks_msec() < end:
        var t := Time.get_ticks_usec()
        await process_frame
        total += Time.get_ticks_usec() - t
        frames += 1
    return float(total) / 1000.0 / maxf(float(frames), 1.0)


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    GameState.new_game()
    GraphicsSettings.set_modern(true)
    var room := Node3D.new()
    root.add_child(room)
    var body := StaticBody3D.new()
    body.collision_layer = 1
    var cs := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(40, 1, 40)
    cs.shape = box
    cs.position = Vector3(0, -0.5, 0)
    body.add_child(cs)
    room.add_child(body)
    var ground := MeshInstance3D.new()
    ground.mesh = PlaneMesh.new()
    ground.mesh.size = Vector2(30, 30)
    room.add_child(ground)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.12, 0.12, 0.14)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.6, 0.6, 0.64)
    room.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-40, 30, 0)
    room.add_child(sun)
    var camera := Camera3D.new()
    camera.position = Vector3(0, 1.5, -5.6)
    camera.fov = 48.0
    room.add_child(camera)
    camera.look_at(Vector3(0, 1.0, 0))
    camera.make_current()
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    room.add_child(player)
    player.global_position = Vector3(0, 0.05, -4.5)
    var zs: Array[Infected] = []
    for i in TYPES.size():
        var z: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
        z.data = load("res://data/enemies/%s.tres" % TYPES[i])
        room.add_child(z)
        z.global_position = Vector3(-3.6 + i * 1.45, 0.05, 1.0)
        z.model.rotation.y = PI
        z.health = 99
        zs.append(z)
        z.set_physics_process(false)
        z._play("Zombie_Walk_Fwd", 0.0)
    await create_timer(1.0).timeout
    var base := await _frame_ms(1.0)
    root.get_viewport().get_texture().get_image().save_png(out + "/a_antes.png")
    # Ráfaga: 6 infectados, 3 tiros cada uno en 0,6 s (pecho, cabeza, pierna).
    var shots := [[1.15, 0.0], [1.7, 0.0], [0.35, 0.0]]
    var hit_usec := 0
    for round_index in 3:
        var t0 := Time.get_ticks_usec()
        for z in zs:
            var h: float = shots[round_index][0]
            z.take_hit(1, z.global_position + Vector3(0, 1.2, -4.0), z.global_position + Vector3(randf_range(-0.15, 0.15), h, -0.2), 0.0)
        hit_usec += Time.get_ticks_usec() - t0
        if round_index == 1:
            await create_timer(0.12).timeout
            root.get_viewport().get_texture().get_image().save_png(out + "/b_chorros.png")
        await create_timer(0.2).timeout
    var process_ms := 0.0
    var samples := 0
    var burst := 0.0
    var end := Time.get_ticks_msec() + 1000
    var total := 0
    while Time.get_ticks_msec() < end:
        var t := Time.get_ticks_usec()
        await process_frame
        total += Time.get_ticks_usec() - t
        process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
        samples += 1
    burst = float(total) / 1000.0 / maxf(float(samples), 1.0)
    print("18 tiros (6 infectados x 3): %.2f ms en total (%.2f ms por tiro); proceso medio por cuadro tras la rafaga: %.3f ms" % [hit_usec / 1000.0, hit_usec / 1000.0 / 18.0, process_ms / maxf(float(samples), 1.0)])
    await create_timer(0.8).timeout
    root.get_viewport().get_texture().get_image().save_png(out + "/c_heridas.png")
    print("CUADRO ms: antes=%.2f  durante la rafaga=%.2f" % [base, burst])
    for z in zs:
        z.set_physics_process(true)
    var hurt_count := 0
    for z in zs:
        if z.get("_hurt") != null and z._hurt.hurt:
            hurt_count += 1
    print("heridos: ", hurt_count, " de ", zs.size())
    quit()
