extends SceneTree
## Captura los tipos de infectado lado a lado (revisión de arte).
## Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/capture_lineup.gd -- <archivo.png>

const TYPES := ["infected_police", "infected_firefighter", "infected_soldier", "infected", "infected_worker", "infected_heavy", "infected_burnt"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    GameState.new_game()
    # PAINE_GRAFICOS=moderno|retro elige el modo (modelos y materiales).
    var mode := OS.get_environment("PAINE_GRAFICOS")
    if mode != "":
        GraphicsSettings.set_modern(mode == "moderno")
    var room := Node3D.new()
    root.add_child(room)
    var floor := MeshInstance3D.new()
    floor.mesh = PlaneMesh.new()
    floor.mesh.size = Vector2(20, 20)
    room.add_child(floor)
    var environment := WorldEnvironment.new()
    environment.environment = Environment.new()
    environment.environment.background_mode = Environment.BG_COLOR
    environment.environment.background_color = Color(0.12, 0.12, 0.14)
    environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
    room.add_child(environment)
    # PAINE_SOLO=<tipo> muestra solo ese tipo, grande y de frente (revisión de detalle del equipo).
    var solo := OS.get_environment("PAINE_SOLO")
    var count := 1 if solo != "" else TYPES.size()
    for i in count:
        var infected: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
        infected.data = (load("res://data/enemies/%s.tres" % (solo if solo != "" else TYPES[i])) as EnemyData).duplicate()
        if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "base":
            infected.data.modern_variants = []   # solo el modelo original de cada tipo
        room.add_child(infected)
        infected.global_position = Vector3(-3.3 + i * (6.6 / maxf(count - 1, 1)), 0.05, 1.8) if solo == "" else Vector3(0, 0.05, 1.8)
        infected.set_physics_process(false)
        infected.model.rotation.y = 0.0
        infected._play("Zombie_Walk_Fwd", 0.0)
    var camera := Camera3D.new()
    room.add_child(camera)
    camera.global_position = Vector3(0.0, 1.5, 7.2) if solo == "" else Vector3(0.0, 1.2, 4.2)
    camera.look_at(Vector3(0.0, 0.9, 1.8))
    camera.fov = 50
    camera.make_current()
    var light := OmniLight3D.new()
    room.add_child(light)
    light.global_position = Vector3(0, 2.4, 3.6)
    light.omni_range = 6.0
    light.light_energy = 1.4
    GraphicsSettings.apply(room)
    await create_timer(1.3).timeout
    root.get_viewport().get_texture().get_image().save_png(out)
    quit()
