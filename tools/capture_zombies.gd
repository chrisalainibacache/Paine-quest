extends SceneTree
## Captura una fila con los modelos «vinish» (y el pack anterior para comparar), caminando.
## Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/capture_zombies.gd -- <archivo.png>

const NEW := ["nurse", "soldier", "brute", "office_worker", "prisoner", "woman"]
const OLD := ["butcher", "chef", "brute"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    GameState.new_game()
    GraphicsSettings.set_modern(true)
    var stage := Node3D.new()
    root.add_child(stage)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.18, 0.2, 0.24)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
    stage.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-40, 25, 0)
    stage.add_child(sun)
    var all: Array = []
    for n in NEW:
        all.append("res://assets/characters/infected/vinish/zombie_%s.glb" % n)
    for n in OLD:
        all.append("res://assets/characters/infected/pack/zombie_%s.glb" % n)
    for i in all.size():
        var inf := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
        var data := (load("res://data/enemies/infected_worker.tres") as EnemyData).duplicate() as EnemyData
        var variant: PackedScene = load(all[i])
        data.modern_variants = [variant]
        inf.data = data
        stage.add_child(inf)
        var x: float = (i - (all.size() - 1) / 2.0) * 1.15
        inf.global_position = Vector3(x, 0.0, 0.0)
        inf.set_physics_process(false)
        inf.model.rotation.y = PI * 0.12
    var cam := Camera3D.new()
    stage.add_child(cam)
    cam.fov = 40
    cam.position = Vector3(0, 1.2, 9.5)
    cam.look_at(Vector3(0, 0.95, 0))
    cam.make_current()
    await create_timer(1.0).timeout
    if OS.get_cmdline_user_args().size() > 1:   # segundo argumento: prueba de desmembramiento
        for child in stage.get_children():
            if child is Infected:
                InfectedGore.death_gore(child, child.global_position + Vector3(0, 1.6, 0), child.global_position + Vector3(0, 1.6, 3), 99)
        await create_timer(0.6).timeout
    root.get_viewport().get_texture().get_image().save_png(out)
    quit()
