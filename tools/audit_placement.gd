extends SceneTree
## Tabla de los objetos de cada sala con su medida real, escala, separación al piso y a los muros.
## Uso: godot --headless --path . -s res://tools/audit_placement.gd -- [sala ...]
const DIRS := ["res://levels/station/", "res://levels/tracks/"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var wanted := OS.get_cmdline_user_args()
    for dir: String in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
                var room := (load(dir + file) as PackedScene).instantiate() as Node3D
                root.add_child(room)
                await process_frame
                _print(file.get_basename(), Placement.measure(room))
                room.free()
    quit()


func _print(id: String, all: Array[Dictionary]) -> void:
    var loose := Placement.floating(all).map(func(o: Dictionary) -> String: return o.path)
    print("== %s (%d objetos)" % [id, all.size()])
    for o in all:
        if o.structure or o.type in ["decal", "stain"]:
            continue
        var c := (o.box as AABB).get_center()
        var wall := INF
        for s in all:
            if s.structure and (s.box as AABB).size.y > 1.0 and s.node != o.node:
                wall = minf(wall, Placement.object_gap(o, s, 0.6))
        var fall := Placement.drop(o, all)
        print("%-34s %-20s %.2fx%.2fx%.2f esc %.2f c(%.2f,%.2f,%.2f) base %.2f cae %s muro %.2f yaw %d%s" % [o.path, o.type, o.size.x, o.size.y, o.size.z,
            (o.scale as Vector3).y, c.x, c.y, c.z, (o.box as AABB).position.y, "-" if fall == INF else "%.2f" % fall, wall,
            roundi(rad_to_deg((o.node as Node3D).global_rotation.y)), "  FLOTA" if o.path in loose else ""])
