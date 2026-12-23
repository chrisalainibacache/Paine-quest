extends SceneTree
## Arma «Kneel_Idle» en cony_animations.res: Isabella con una rodilla en tierra, para hablar con un herido. Parte de «Crouch_Idle», que es
## una pose de escondida (la rodilla en el aire y el pie de atrás en punta), y solo le cambia las piernas. Se puede volver a correr.
## Uso: godot --headless --path . -s res://tools/bake_kneel.gd
const LIBRARY := "res://actors/player/cony_animations.res"
const BODY := "res://assets/characters/isabella/isabella.glb"
const SOURCE := "Crouch_Idle"
const OUT := "Kneel_Idle"
const STEP := 0.1
## Todo en metros del modelo: x a su izquierda, y arriba, z adelante.
const HIPS := Vector3(0.0, -0.05, 0.12)   # el cuerpo baja un poco y se adelanta sobre la rodilla
const KNEE_HEIGHT := 0.040                # del centro de la rodilla al suelo: lo que ocupa el pantalón
const ANKLE_X := -0.14
const FRONT_FOOT := Vector3(0.0, 0.004, 0.0)
const BACK_FOOT := -0.008

var _skeleton: Skeleton3D
var _to_model: Transform3D


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var library := load(LIBRARY) as AnimationLibrary
    var model := (load(BODY) as PackedScene).instantiate() as Node3D
    _skeleton = model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    root.add_child(model)   # fuera del árbol, el esqueleto no recalcula los huesos hijos
    var node: Node3D = _skeleton
    while node != model:
        _to_model = node.transform * _to_model
        node = node.get_parent() as Node3D
    var from := library.get_animation(SOURCE)
    var clip := from.duplicate(true) as Animation
    var changed: Array[String] = ["Hips", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]
    var tracks := {}
    for bone in changed:
        var kind := Animation.TYPE_POSITION_3D if bone == "Hips" else Animation.TYPE_ROTATION_3D
        tracks[bone] = _track(clip, bone, kind)
        for k in range(clip.track_get_key_count(tracks[bone]) - 1, -1, -1):
            clip.track_remove_key(tracks[bone], k)
    for i in int(ceil(from.length / STEP)) + 1:
        var t := minf(i * STEP, from.length)
        _pose(from, t)
        var foot := {"Left": _at("LeftFoot"), "Right": _at("RightFoot")}
        var knee_was := {"Left": _at("LeftLowerLeg").origin, "Right": _at("RightLowerLeg").origin}
        var hips := _skeleton.find_bone("Hips")
        _skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips) + _to_model.basis.inverse() * HIPS)
        _bend("Left", foot["Left"].origin + FRONT_FOOT, knee_was["Left"] + HIPS)
        var ankle := Vector3(ANKLE_X, foot["Right"].origin.y + BACK_FOOT, foot["Right"].origin.z)
        var near := -0.3
        var far := -0.7   # con el tobillo más atrás la rodilla baja: se busca el que la deja en el suelo
        for n in 24:
            ankle.z = (near + far) / 2.0
            if _knee("Right", ankle, _at("RightUpperLeg").origin + Vector3(0, -0.2, 1.0)).y > KNEE_HEIGHT:
                near = ankle.z
            else:
                far = ankle.z
        _bend("Right", ankle, _at("RightUpperLeg").origin + Vector3(0, -0.2, 1.0))
        for side: String in ["Left", "Right"]:   # los pies siguen como estaban, planos o en la punta de los dedos
            _turn(side + "Foot", foot[side].basis)
        clip.position_track_insert_key(tracks["Hips"], t, _skeleton.get_bone_pose_position(hips) / _skeleton.motion_scale)
        for bone in changed.slice(1):
            clip.rotation_track_insert_key(tracks[bone], t, _skeleton.get_bone_pose_rotation(_skeleton.find_bone(bone)))
        if i == 0:
            print("rodilla %s tobillo %s" % [_at("RightLowerLeg").origin.snappedf(0.001), _at("RightFoot").origin.snappedf(0.001)])
    if library.has_animation(OUT):
        library.remove_animation(OUT)
    library.add_animation(OUT, clip)
    print("guardado: ", error_string(ResourceSaver.save(library, LIBRARY, ResourceSaver.FLAG_COMPRESS)))
    model.free()
    quit()


func _pose(clip: Animation, t: float) -> void:
    _skeleton.reset_bone_poses()
    for i in clip.get_track_count():
        var bone := _skeleton.find_bone(String(clip.track_get_path(i).get_concatenated_subnames()))
        if bone < 0:
            continue
        if clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
            _skeleton.set_bone_pose_rotation(bone, clip.rotation_track_interpolate(i, t))
        elif clip.track_get_type(i) == Animation.TYPE_POSITION_3D:
            _skeleton.set_bone_pose_position(bone, clip.position_track_interpolate(i, t) * _skeleton.motion_scale)   # como lo hace Godot al jugar


func _at(bone: String) -> Transform3D:
    return _to_model * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))


## Dónde cae la rodilla si el tobillo va en `ankle`, doblando hacia `toward`.
func _knee(side: String, ankle: Vector3, toward: Vector3) -> Vector3:
    var hip := _at(side + "UpperLeg").origin
    var thigh := hip.distance_to(_at(side + "LowerLeg").origin)
    var shin := _at(side + "LowerLeg").origin.distance_to(_at(side + "Foot").origin)
    var line := ankle - hip
    var reach := clampf(line.length(), absf(thigh - shin) + 0.001, thigh + shin - 0.001)
    var along := (thigh * thigh - shin * shin + reach * reach) / (2.0 * reach)
    var out := (toward - hip) - line.normalized() * (toward - hip).dot(line.normalized())
    return hip + line.normalized() * along + out.normalized() * sqrt(maxf(thigh * thigh - along * along, 0.0))


func _bend(side: String, ankle: Vector3, toward: Vector3) -> void:
    var knee := _knee(side, ankle, toward)
    _aim(side + "UpperLeg", side + "LowerLeg", knee)
    _aim(side + "LowerLeg", side + "Foot", ankle)


func _aim(bone: String, child: String, point: Vector3) -> void:
    var now := _at(bone)
    var turn := Quaternion((_at(child).origin - now.origin).normalized(), (point - now.origin).normalized())
    _turn(bone, Basis(turn) * now.basis)


## Deja el hueso con ese giro en el modelo.
func _turn(bone: String, basis: Basis) -> void:
    var i := _skeleton.find_bone(bone)
    var parent := (_to_model * _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i))).basis
    _skeleton.set_bone_pose_rotation(i, (parent.inverse() * basis).orthonormalized().get_rotation_quaternion())


func _track(clip: Animation, bone: String, kind: int) -> int:
    for i in clip.get_track_count():
        if clip.track_get_type(i) == kind and String(clip.track_get_path(i).get_concatenated_subnames()) == bone:
            return i
    return -1
