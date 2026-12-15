extends SceneTree
## Mide la «velocidad natural» de un clip de marcha o carrera: cuánto retrocede el pie de apoyo por segundo
## en el espacio del modelo (el pie más bajo es el que pisa). Con velocidad de juego = velocidad natural los pies no patinan.
## OJO (Opus): en carreras este promedio subestima ~25 %: el pie «más bajo» incluye fases en el aire. Para correr, medir solo
## el pie apoyado (altura < mínimo + 5 cm): Jog_Fwd 5,4 m/s y Sprint 4,2 m/s en Isabella.
## Uso: godot --headless --path . -s res://tools/measure_stride.gd -- cony Walk Jog Jog_Fwd Sprint
##      godot --headless --path . -s res://tools/measure_stride.gd -- res://assets/characters/infected/vinish/zombie_woman.glb Run Walk
## Con `cony` usa el modelo y la biblioteca de Isabella; con un .glb usa las animaciones propias del archivo
## (sin nombres de clip, lista las que tiene). `ual:<clip>` mide un clip UAL reasignado a un modelo vinish.
const SAMPLES := 120


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var source: String = args[0]
    var model: Node3D
    var player := AnimationPlayer.new()
    var prefix := ""
    if source == "cony":
        model = (load("res://assets/characters/cony/cony.glb") as PackedScene).instantiate() as Node3D
        root.add_child(model)
        root.add_child(player)
        player.root_node = player.get_path_to(model)
        player.add_animation_library(&"cony", load("res://actors/player/cony_animations.res") as AnimationLibrary)
        prefix = "cony/"
    elif source.begins_with("ual:"):
        # Clips UAL reasignados a un modelo vinish (como los usa fleeing_survivor.gd): ual:woman
        var runner := (load("res://levels/kit/fleeing_survivor.gd") as GDScript).new() as Node3D
        runner.set("kind", source.substr(4))
        root.add_child(runner)
        model = runner.get("_model") as Node3D
        player = runner.get("_anim") as AnimationPlayer
        # La biblioteca de fleeing_survivor solo trae Sprint: se reemplaza por la de los clips pedidos (Walk, Jog_Fwd, Idle…).
        var look := load("res://levels/kit/civilian_look.gd")
        player.remove_animation_library(&"z")
        player.add_animation_library(&"z", look.library_for(model, look.find_skeleton(model), PackedStringArray(args.slice(1))))
        prefix = "z/"
    else:
        model = (load(source) as PackedScene).instantiate() as Node3D
        root.add_child(model)
        var own: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
        player = own
        if args.size() < 2:
            print("clips: ", player.get_animation_list())
            quit()
            return
    var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
    var left := skeleton.find_bone("LeftFoot")
    var right := skeleton.find_bone("RightFoot")
    for i in range(1, args.size()):
        var clip: String = args[i]
        if not player.has_animation(prefix + clip) and not player.has_animation(clip):
            print("%s: no existe" % clip)
            continue
        var path := prefix + clip if player.has_animation(prefix + clip) else clip
        var length := player.get_animation(path).length
        player.play(path)
        player.pause()
        var travel := 0.0
        var last_foot := -1
        var last_pose := [0.0, 0.0]
        var stride_min := 99.0
        var stride_max := -99.0
        for s in SAMPLES + 1:
            player.seek(length * s / SAMPLES, true)
            skeleton.force_update_all_bone_transforms()
            var to_model := model.global_transform.affine_inverse() * skeleton.global_transform
            var pl := (to_model * skeleton.get_bone_global_pose(left)).origin
            var pr := (to_model * skeleton.get_bone_global_pose(right)).origin
            if last_foot >= 0:
                # El pie que pisaba en el cuadro anterior retrocede respecto del cuerpo.
                travel += float(last_pose[0 if last_foot == left else 1]) - (pl.z if last_foot == left else pr.z)
            last_foot = left if pl.y < pr.y else right
            last_pose = [pl.z, pr.z]
            stride_min = minf(stride_min, minf(pl.z, pr.z))
            stride_max = maxf(stride_max, maxf(pl.z, pr.z))
        print("%-12s largo=%.3fs  velocidad natural=%.2f m/s  (amplitud de paso %.2f m)" % [clip, length, travel / length, stride_max - stride_min])
    quit()
