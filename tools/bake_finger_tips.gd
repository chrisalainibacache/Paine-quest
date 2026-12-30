extends SceneTree
## La última falange de Isabella no es un hueso humanoide de Godot («Bip01 R Finger12») y cony_animations.res no la movía: los dedos
## quedaban con la punta tiesa. Copia ahí cuánto dobla la punta en cada movimiento. Se puede volver a correr: reemplaza lo anterior.
## Uso: godot --headless --path . -s res://tools/bake_finger_tips.gd
const LIBRARY := "res://actors/player/cony_animations.res"
const BODY := "res://assets/characters/isabella/isabella.glb"
const FINGERS: PackedStringArray = ["Thumb", "Index", "Middle", "Ring", "Little"]
const MAX_BEND := 1.1   # rad


func _init() -> void:
    var library := load(LIBRARY) as AnimationLibrary
    var model := (load(BODY) as PackedScene).instantiate()
    var skeleton := model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    for clip in library.get_animation_list():
        var animation := library.get_animation(clip)
        for i in range(animation.get_track_count() - 1, -1, -1):
            if String(animation.track_get_path(i).get_concatenated_subnames()).begins_with("Bip01 "):
                animation.remove_track(i)
        for side: String in ["Left", "Right"]:
            for f in FINGERS.size():
                var tip := _track(animation, side + FINGERS[f] + "Distal")
                var middle := _track(animation, side + FINGERS[f] + ("Proximal" if f == 0 else "Intermediate"))
                if tip < 0 or middle < 0:
                    continue
                var bone := "Bip01 %s Finger%d2" % [side.left(1), f]
                var rest := skeleton.get_bone_rest(skeleton.find_bone(bone)).basis.get_rotation_quaternion()
                var out := animation.add_track(Animation.TYPE_ROTATION_3D)
                animation.track_set_path(out, NodePath("%s:%s" % [animation.track_get_path(tip).get_concatenated_names(), bone]))
                for k in animation.track_get_key_count(tip):
                    var at := animation.track_get_key_time(tip, k)
                    var bend := animation.track_get_key_value(tip, k) as Quaternion
                    var with := animation.rotation_track_interpolate(middle, at)
                    if bend.w < 0.0: bend = -bend
                    if with.w < 0.0: with = -with
                    var amount := clampf(bend.get_angle() * signf(Vector3(bend.x, bend.y, bend.z).dot(Vector3(with.x, with.y, with.z))), -0.1, MAX_BEND)
                    animation.rotation_track_insert_key(out, at, rest * Quaternion(Vector3.BACK, amount))
    print("guardado: ", error_string(ResourceSaver.save(library, LIBRARY, ResourceSaver.FLAG_COMPRESS)))
    model.free()
    quit()


func _track(animation: Animation, bone: String) -> int:
    for i in animation.get_track_count():
        if animation.track_get_type(i) == Animation.TYPE_ROTATION_3D and String(animation.track_get_path(i).get_concatenated_subnames()) == bone:
            return i
    return -1
