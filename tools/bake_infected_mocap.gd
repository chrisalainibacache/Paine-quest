extends SceneTree
## Suma a la biblioteca de los infectados los movimientos hechos con capturas de personas reales (CMU Motion Capture Database, uso libre):
## levantarse del suelo, caer de espaldas y caminar. Lee el JSON de criatura/fuente/infectados/clips.py (giro de cada hueso en ejes de Godot
## respecto a la pose T, y la cadera en alturas de cadera) y lo deja sobre el esqueleto fuente, como los demás clips: a cada modelo lo pasa
## infected_retarget.gd. Metadatos: `root` (cuánto avanza el cuerpo en cada cuadro, en alturas de cadera) y `speed` (alturas/s del paso).
## `rate`: cuadros por segundo con que se pasa a cada modelo (los golpes con herramienta bajan rápido y necesitan más que un paso lento).
## Uso, siempre después de bake_infected_animations.gd: godot --headless --path . -s res://tools/bake_infected_mocap.gd -- clips.json

const LIBRARY := "res://actors/enemies/infected_animations.res"
const RETARGET := preload("res://actors/enemies/infected_retarget.gd")
## Hueso humanoide -> articulación de la captura.
const JOINTS := {"Hips": "Hips", "Spine": "LowerBack", "Chest": "Spine", "UpperChest": "Spine1", "Neck": "Neck", "Head": "Head",
    "LeftShoulder": "LeftShoulder", "LeftUpperArm": "LeftArm", "LeftLowerArm": "LeftForeArm", "LeftHand": "LeftHand",
    "LeftUpperLeg": "LeftUpLeg", "LeftLowerLeg": "LeftLeg", "LeftFoot": "LeftFoot", "LeftToes": "LeftToeBase",
    "RightShoulder": "RightShoulder", "RightUpperArm": "RightArm", "RightLowerArm": "RightForeArm", "RightHand": "RightHand",
    "RightUpperLeg": "RightUpLeg", "RightLowerLeg": "RightLeg", "RightFoot": "RightFoot", "RightToes": "RightToeBase"}
## Huesos que se alinean por su dirección (la pose T de la captura no es la del modelo) -> hueso que les sigue.
const NEXT := {"LeftUpperArm": "LeftLowerArm", "LeftLowerArm": "LeftHand", "LeftUpperLeg": "LeftLowerLeg", "LeftLowerLeg": "LeftFoot",
    "LeftFoot": "LeftToes", "RightUpperArm": "RightLowerArm", "RightLowerArm": "RightHand", "RightUpperLeg": "RightLowerLeg",
    "RightLowerLeg": "RightFoot", "RightFoot": "RightToes"}


func _init() -> void:
    var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
    var library := load(LIBRARY) as AnimationLibrary
    var path := String(library.get_animation("LayToIdle").track_get_path(0)).get_slice(":", 0)
    var scene := (load(RETARGET.SOURCE_SCENE) as PackedScene).instantiate()
    var skeleton := scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    for clip: String in clips:
        if library.has_animation(clip):
            library.remove_animation(clip)
        library.add_animation(clip, _bake(clips[clip], skeleton, path))
        print(clip, " ", snappedf(library.get_animation(clip).length, 0.01), " s")
    scene.free()
    print("guardado: ", error_string(ResourceSaver.save(library, LIBRARY, ResourceSaver.FLAG_COMPRESS)))
    quit()


func _bake(data: Dictionary, skeleton: Skeleton3D, path: String) -> Animation:
    var loops := data.has("loop")
    var frames := int(data.n)
    var step := 1.0 / float(data.fps)
    var animation := Animation.new()
    animation.length = step * (frames if loops else frames - 1)
    animation.loop_mode = Animation.LOOP_LINEAR if loops else Animation.LOOP_NONE
    var place := animation.add_track(Animation.TYPE_POSITION_3D)
    animation.track_set_path(place, path + ":Hips")
    var names: Array = data.bones
    var last := frames + (1 if loops else 0)
    for f in last:
        var at: Array = data.hips[f % frames]
        animation.position_track_insert_key(place, f * step, Vector3(at[0], at[1], at[2]))
    var globals: Array[Dictionary] = []   # [cuadro] hueso -> orientación global en el esqueleto fuente
    for f in frames:
        var turns := {}
        for bone: String in JOINTS:
            var o := names.find(JOINTS[bone]) * 9
            var m: Array = data.G[f]
            var turn := Basis(Vector3(m[o], m[o + 3], m[o + 6]), Vector3(m[o + 1], m[o + 4], m[o + 7]), Vector3(m[o + 2], m[o + 5], m[o + 8]))
            turns[bone] = turn.orthonormalized() * _align(skeleton, bone, data.dir) * _rest(skeleton, bone)
        globals.append(turns)
    for bone: String in JOINTS:
        var i := skeleton.find_bone(bone)
        var parent := skeleton.get_bone_name(skeleton.get_bone_parent(i))
        var track := animation.add_track(Animation.TYPE_ROTATION_3D)
        animation.track_set_path(track, "%s:%s" % [path, bone])
        var before := Quaternion.IDENTITY
        for f in last:
            var turns := globals[f % frames]
            var up: Basis = turns[parent] if turns.has(parent) else skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized()
            var q := (up.inverse() * (turns[bone] as Basis)).get_rotation_quaternion()
            if q.dot(before) < 0.0:
                q = -q
            before = q
            animation.rotation_track_insert_key(track, f * step, q)
    if data.has("rate"):
        animation.set_meta("rate", float(data.rate))
    if data.has("speed"):
        animation.set_meta("speed", float(data.speed))
    else:
        var root := PackedVector2Array()
        for at: Array in data.root:
            root.append(Vector2(at[0], at[1]))
        animation.set_meta("root", root)
    return animation


static func _rest(skeleton: Skeleton3D, bone: String) -> Basis:
    return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).basis.orthonormalized()


## Lleva la dirección del hueso en el modelo a la que tiene en la pose T de la captura.
static func _align(skeleton: Skeleton3D, bone: String, directions: Dictionary) -> Basis:
    if not NEXT.has(bone):
        return Basis.IDENTITY
    var here := skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin
    var next := skeleton.get_bone_global_rest(skeleton.find_bone(NEXT[bone])).origin
    var to: Array = directions[JOINTS[bone]]
    return Basis(Quaternion((next - here).normalized(), Vector3(to[0], to[1], to[2]).normalized()))
