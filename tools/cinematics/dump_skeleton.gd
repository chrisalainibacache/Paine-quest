extends SceneTree
## Reposo del esqueleto de un modelo, para choreo.py. Uso: godot --headless --path . -s res://tools/cinematics/dump_skeleton.gd -- <modelo.glb> <salida.json>


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    var model := (load(args[0]) as PackedScene).instantiate()
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var bones := []
    for i in skeleton.get_bone_count():
        var rest := skeleton.get_bone_rest(i)
        var q := rest.basis.get_rotation_quaternion()
        bones.append([skeleton.get_bone_name(i), skeleton.get_bone_parent(i), [rest.origin.x, rest.origin.y, rest.origin.z], [q.w, q.x, q.y, q.z]])
    var f := FileAccess.open(args[1], FileAccess.WRITE)
    f.store_string(JSON.stringify(bones))
    print(model.get_path_to(skeleton) if model.is_ancestor_of(skeleton) else "", " ", skeleton.transform, " huesos: ", bones.size())
    model.free()
    quit()
