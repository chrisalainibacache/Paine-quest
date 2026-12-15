extends SceneTree
## Hoja de contacto de los gestos del GestureRig (actors/shared/gesture_catalog.gd) sobre un modelo: una celda por gesto, cámara ortogonal
## de frente. Sirve para revisar brazos torcidos o cuellos rotos tras tocar el catálogo.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1620x1200 -s res://tools/capture_gestures.gd -- <salida.png> [cony|ignacia|woman|office_worker] [lado|frente]
## `lado` mira los gestos desde la derecha del personaje (cabeza y brazos hacia adelante).
const RIG := preload("res://actors/shared/gesture_rig.gd")
const CATALOG := preload("res://actors/shared/gesture_catalog.gd")
const COLUMNS := 6
const CELL := Vector2(1.8, 2.1)


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out: String = args[0]
    var who: String = args[1] if args.size() > 1 else "cony"
    var view: String = args[2] if args.size() > 2 else "frente"
    GameState.new_game()
    GraphicsSettings.set_modern(true)
    var room := Node3D.new()
    root.add_child(room)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.16, 0.16, 0.19)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.62, 0.62, 0.66)
    room.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-30, 25 if view == "frente" else 75, 0)
    room.add_child(sun)
    var names: Array = CATALOG.NAMES.duplicate()
    names.append("(reposo)")
    var rows := ceili(names.size() / float(COLUMNS))
    var rigs: Array = []
    for i in names.size():
        var holder := Node3D.new()
        room.add_child(holder)
        holder.position = Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * CELL.x, -(i / COLUMNS - (rows - 1) / 2.0) * CELL.y - 0.9, 0.0)
        holder.rotation.y = 0.0 if view == "frente" else deg_to_rad(-90.0)   # de lado: el frente apunta a la izquierda del cuadro
        var model := _make_model(who, holder)
        var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
        var rig: Node = RIG.new()
        sk.add_child(rig)
        rig.setup(model, sk, i)
        var gesture: String = names[i]
        if gesture != "(reposo)":
            var arg: Variant = 3 if gesture == "count" else (Vector3(0.55, 0.15, 0.8) if gesture == "point" else null)
            rig.play(gesture, 0 if gesture in ["raise_hand_open"] else 1, arg, -1.0)
        var label := Label3D.new()
        label.text = gesture
        label.font_size = 40
        label.pixel_size = 0.004
        label.position = Vector3(0, 2.0, 0.0)
        label.no_depth_test = true
        holder.add_child(label)
        rigs.append(rig)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = rows * CELL.y + 0.2
    camera.position = Vector3(0, 0, 12.0)
    room.add_child(camera)
    camera.make_current()
    var started := Time.get_ticks_msec()
    while Time.get_ticks_msec() - started < 3500:
        await process_frame
    root.get_viewport().get_texture().get_image().save_png(out)
    print("guardado ", out)
    quit()


func _make_model(who: String, holder: Node3D) -> Node3D:
    var model: Node3D
    var ap := AnimationPlayer.new()
    match who:
        "woman", "office_worker", "nurse", "prisoner", "soldier", "brute":
            model = (load("res://assets/characters/infected/vinish/zombie_%s.glb" % who) as PackedScene).instantiate()
        "ignacia":
            model = (load("res://assets/characters/ignacia/ignacia.glb") as PackedScene).instantiate()
        _:
            model = (load("res://assets/characters/cony/cony.glb") as PackedScene).instantiate()
    holder.add_child(model)
    if who in ["cony", "ignacia"]:
        holder.add_child(ap)
        ap.root_node = ap.get_path_to(model)
        ap.add_animation_library(&"cony", load("res://actors/player/cony_animations.res") as AnimationLibrary)
        ap.play("cony/Idle")
        ap.advance(0.6)
    return model
