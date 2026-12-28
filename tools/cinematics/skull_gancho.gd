extends SceneTree
## Dónde va la punta del gancho de Skull en un movimiento, para enganchar algo a ella (vagon.py). Con él en el origen mirando a +Z.
## Uso: godot --headless --path . -s res://tools/cinematics/skull_gancho.gd -- <movimiento> <salida.json>
##      … -- <poses.json> : {nombre: {"spec": lo que va en `bestia` del plano, sin `ruta`; "dura": segundos}}; agrega a cada una "base" (la muñeca
##      del gancho), "punta" y "cabeza", 30 por segundo (venia_detras.py).


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var beast := (load("res://levels/kit/live/live_beast.gd") as GDScript).new() as Node3D
    root.add_child(beast)
    beast.call("build", {"model": "res://assets/characters/maquinista/maquinista.glb"}, 1)
    var skeleton := beast.get("_skeleton") as Skeleton3D
    var hook := skeleton.find_bone("gancho")
    if args[0].ends_with(".json"):
        _poses(beast, skeleton, args[0])
        quit()
        return
    var length := (beast.get("_player") as AnimationPlayer).get_animation(args[0]).length
    var out := {"largo": length, "punta": [], "mano": [], "pie_l": [], "pie_r": []}
    for k in int(length * 30.0) + 1:
        beast.call("pose", {"clip": args[0], "ruta": [[0, 0, 0, 0, 0]]}, k / 30.0)
        var tip := skeleton.global_transform * skeleton.get_bone_global_pose(hook) * skeleton.get_bone_global_rest(hook).affine_inverse() * Vector3(.787, .456, .028)
        for pair: Array in [["punta", tip], ["mano", _at(skeleton, "hand_l")], ["pie_l", _at(skeleton, "foot_l")], ["pie_r", _at(skeleton, "foot_r")]]:
            out[pair[0]].append([snappedf(pair[1].x, .001), snappedf(pair[1].y, .001), snappedf(pair[1].z, .001)])
    FileAccess.open(args[1], FileAccess.WRITE).store_string(JSON.stringify(out))
    quit()


func _poses(beast: Node3D, skeleton: Skeleton3D, path: String) -> void:
    var poses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
    var hook := skeleton.find_bone("gancho")
    for id: String in poses:
        var spec: Dictionary = poses[id]["spec"].duplicate()
        spec["ruta"] = [[0, 0, 0, 0, 0]]
        var rows := {"base": [], "punta": [], "cabeza": []}
        for k in int(float(poses[id]["dura"]) * 30.0) + 4:
            beast.call("pose", spec, k / 30.0)
            var tip := skeleton.global_transform * skeleton.get_bone_global_pose(hook) * skeleton.get_bone_global_rest(hook).affine_inverse() * Vector3(.787, .456, .028)
            for pair: Array in [["base", _at(skeleton, "gancho")], ["punta", tip], ["cabeza", _at(skeleton, "head")]]:
                rows[pair[0]].append([snappedf(pair[1].x, .001), snappedf(pair[1].y, .001), snappedf(pair[1].z, .001)])
        poses[id].merge(rows, true)
    FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(poses))


func _at(skeleton: Skeleton3D, bone: String) -> Vector3:
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
