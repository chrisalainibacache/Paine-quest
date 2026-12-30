extends SceneTree
## Pasa a Godot los movimientos de Skull hechos con capturas (JSON de criatura/fuente/maquinista/skull2.py): giros de cada hueso y altura de la
## cadera. Los deja en assets/characters/maquinista/skull_moves.res, aparte del modelo, para no volver a exportarlo.
## Uso: godot --headless --path . -s res://tools/bake_skull_moves.gd -- carpeta_con_los_json andar grito ...

const MODEL := "res://assets/characters/maquinista/maquinista.glb"
const OUT := "res://assets/characters/maquinista/skull_moves.res"
const LOOPS := ["andar"]
## Blender (Z arriba) -> Godot (Y arriba).
const TO_GODOT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var model := (load(MODEL) as PackedScene).instantiate()
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    var sample := player.get_animation("quieto")
    var base := String(sample.track_get_path(0)).get_slice(":", 0)
    var library: AnimationLibrary = load(OUT).duplicate() if ResourceLoader.exists(OUT) else AnimationLibrary.new()
    for clip in args.slice(1):
        var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0].path_join(clip + ".json")))
        if library.has_animation(clip):
            library.remove_animation(clip)
        library.add_animation(clip, _bake(data, skeleton, base, clip in LOOPS))
        print(clip, ": ", data.n, " cuadros, ", library.get_animation(clip).get_track_count(), " pistas")
    print("guardado: ", ResourceSaver.save(library, OUT, ResourceSaver.FLAG_COMPRESS))
    model.free()
    quit()


func _bake(data: Dictionary, skeleton: Skeleton3D, base: String, loops: bool) -> Animation:
    var animation := Animation.new()
    var frames := int(data.n)
    var step := 1.0 / float(data.fps)
    animation.length = step * (frames if loops else frames - 1)
    animation.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
    animation.step = step
    var order: Array = data.bones
    var globals: Array = []   # [cuadro][hueso] -> giro en el espacio del modelo
    for f in frames:
        var row: Array = data.W[f]
        var turns := {}
        for b in order.size():
            var o := b * 9
            var m := Basis(Vector3(row[o], row[o + 3], row[o + 6]), Vector3(row[o + 1], row[o + 4], row[o + 7]), Vector3(row[o + 2], row[o + 5], row[o + 8]))
            turns[order[b]] = TO_GODOT * m * TO_GODOT.transposed()
        globals.append(turns)
    for i in skeleton.get_bone_count():
        var bone := skeleton.get_bone_name(i)
        if not globals[0].has(bone):
            continue
        var parent := skeleton.get_bone_parent(i)
        var turn := animation.add_track(Animation.TYPE_ROTATION_3D)
        animation.track_set_path(turn, "%s:%s" % [base, bone])
        var place := -1
        if bone == "pelvis":
            place = animation.add_track(Animation.TYPE_POSITION_3D)
            animation.track_set_path(place, "%s:%s" % [base, bone])
        for f in frames + (1 if loops else 0):
            var turns: Dictionary = globals[f % frames]
            var up := Basis.IDENTITY
            if parent >= 0:
                up = (turns.get(skeleton.get_bone_name(parent), Basis.IDENTITY) as Basis) * skeleton.get_bone_global_rest(parent).basis
            var own := (turns[bone] as Basis) * skeleton.get_bone_global_rest(i).basis
            animation.rotation_track_insert_key(turn, f * step, (up.inverse() * own).get_rotation_quaternion())
            if place >= 0:
                var o := order.find(bone) * 3
                var row: Array = data.P[f % frames]
                var at := TO_GODOT * Vector3(row[o], row[o + 1], row[o + 2])
                var root := skeleton.get_bone_global_rest(parent) if parent >= 0 else Transform3D.IDENTITY
                animation.position_track_insert_key(place, f * step, root.affine_inverse() * at)
    if data.has("ritmo"):
        animation.set_meta("pace", PackedFloat32Array(data.ritmo))   # cuánto avanza en cada cuadro, para que la bota apoyada no se mueva
        animation.set_meta("speed", float(data.v))
    return animation
