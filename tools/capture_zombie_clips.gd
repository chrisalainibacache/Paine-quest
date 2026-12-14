extends SceneTree
## Captura los clips nuevos de Z4 (Run, Scream, Bite, Death02) en tres modelos: una tanda de 5 por modelo (Walk de referencia, Run, Scream, Bite, Death02).
## Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/capture_zombie_clips.gd -- <archivo.png> [segundo del clip]

const MODELS := ["res://assets/characters/infected/infected_city.glb", "res://assets/characters/infected/vinish/zombie_woman.glb",
    "res://assets/characters/infected/vinish/zombie_brute.glb"]
## Clip de referencia (caminar) y los cuatro nuevos.
const CLIPS := ["Zombie_Walk_Fwd", "Zombie_Run", "Zombie_Scream", "Zombie_Bite", "Death02"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var at := float(args[1]) if args.size() > 1 else 0.4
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
    for row in MODELS.size():
        for col in CLIPS.size():
            var inf := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
            var data := (load("res://data/enemies/infected_worker.tres") as EnemyData).duplicate() as EnemyData
            data.modern_variants = [load(MODELS[row]) as PackedScene]
            data.modern_model_scene = data.modern_variants[0]
            inf.data = data
            stage.add_child(inf)
            inf.global_position = Vector3((row * 5 + col - 7.0) * 1.1, 0.0, 0.0)
            inf.set_physics_process(false)
            var clip: String = CLIPS[col]
            inf._anim.play("z/" + clip)
            inf._anim.seek(at, true)
            inf._anim.pause()
            print(MODELS[row].get_file(), " ", clip)
    var cam := Camera3D.new()
    stage.add_child(cam)
    cam.fov = 55
    cam.position = Vector3(0, 1.3, 10.0)
    cam.look_at(Vector3(0, 0.9, 0))
    cam.make_current()
    await create_timer(1.0).timeout
    root.get_viewport().get_texture().get_image().save_png(args[0])
    quit()
