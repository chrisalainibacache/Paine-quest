extends SceneTree
## Captura los clips nuevos de Z4 (Run, Scream, Bite, Death02) en tres modelos: una tanda de 5 por modelo (Walk de referencia, Run, Scream, Bite, Death02).
## Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/capture_zombie_clips.gd -- <archivo.png> [segundo del clip]
## Modo andar (E2): ... -- <archivo.png> <segundo> gait [frente|lado|tres] [clip]  -> 4 perfiles de infected_gait.gd x 3 modelos, en CHASE.
## 6.º argumento: número de modelo (0 a 2) para una sola fila grande; 7.º: `retro` usa el modelo retro (gráficos Clásico) de infected_worker. `clip` = Zombie_Walk_Fwd (por defecto) o Zombie_Walk_Shamble; con `arms` como 5.º argumento, los brazos van caídos (arms_down = 1).

const MODELS := ["res://assets/characters/infected/infected_city.glb", "res://assets/characters/infected/vinish/zombie_woman.glb",
    "res://assets/characters/infected/vinish/zombie_prisoner.glb"]
## Clip de referencia (caminar) y los cuatro nuevos.
const CLIPS := ["Zombie_Walk_Fwd", "Zombie_Run", "Zombie_Scream", "Zombie_Bite", "Death02"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var at := float(args[1]) if args.size() > 1 else 0.4
    var gait_mode := args.size() > 2 and args[2] == "gait"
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
    if gait_mode:
        await _gait_sheet(stage, args, at)
        return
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


## Hoja de andar: una fila por modelo y una columna por perfil (CHASE, reloj de la animación detenido en `at`).
func _gait_sheet(stage: Node3D, args: PackedStringArray, at: float) -> void:
    var view: String = args[3] if args.size() > 3 else "frente"
    var clip: String = args[4] if args.size() > 4 else "Zombie_Walk_Fwd"
    var arms := args.size() > 5 and args[5] == "arms"
    var only := int(args[6]) if args.size() > 6 else -1
    var retro := args.size() > 7 and args[7] == "retro"
    GraphicsSettings.set_modern(not retro)
    var yaw := {"frente": 0.0, "lado": PI * 0.5, "tres": PI * 0.25}.get(view, 0.0) as float
    var spacing := 1.5 if view == "lado" else 1.2
    for row in MODELS.size():
        if only >= 0 and row != only:
            continue
        for col in 4:
            var inf := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
            var data := (load("res://data/enemies/infected_worker.tres") as EnemyData).duplicate() as EnemyData
            data.modern_variants = [load(MODELS[row]) as PackedScene]
            data.modern_model_scene = data.modern_variants[0]
            inf.data = data
            inf.name = "G%d_%d" % [row, col]
            stage.add_child(inf)
            inf.global_position = Vector3(((0 if only >= 0 else row * 4) + col - (1.5 if only >= 0 else 5.5)) * spacing, 0.0, 0.0)
            inf.set_physics_process(false)
            inf._gait.force_profile(col)
            inf._gait.shamble = clip == "Zombie_Walk_Shamble"
            inf.model.rotation.y = yaw
            inf._enter(Infected.State.CHASE)
            inf._play(clip, 0.0, 1.0)
            inf._anim.seek(at, true)
            inf._anim.pause()
            inf._steer.arms_down = 1.0 if arms else 0.0
            print(MODELS[row].get_file(), " perfil ", col)
    var cam := Camera3D.new()
    stage.add_child(cam)
    cam.fov = 40
    cam.position = Vector3(0, 1.0, 6.5 if only >= 0 else 13.0)
    cam.look_at(Vector3(0, 0.9, 0))
    cam.make_current()
    await create_timer(1.2).timeout
    root.get_viewport().get_texture().get_image().save_png(args[0])
    quit()
