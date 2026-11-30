extends SceneTree
## Auditoría de sólidos: lista los objetos grandes de cada sala por los que Isabella pasaría de largo (sin colisión).
## Uso: godot --headless --path . -s res://tools/audit_solids.gd -- [sala ...]
const DIRS := ["res://levels/station/", "res://levels/tracks/", "res://levels/buin/", "res://levels/maestranza/", "res://levels/centro_nos/"]
const PARENTS := ["Props", "DetailProps", "Furniture", "Office", "Architecture", "Shell", "Partitions"]
var total := 0
var by_scene := {}


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var wanted: Array = OS.get_cmdline_user_args()
    for dir in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
                await _audit(dir + file)
    print("\nOBJETOS ATRAVESABLES: %d" % total)
    for scene: String in by_scene:
        print("  %-28s %d" % [scene, by_scene[scene]])
    quit()


func _audit(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    for i in 4:
        await physics_frame
    var space := room.get_world_3d().direct_space_state
    var name := path.get_file().get_basename()
    for parent_name in PARENTS:
        var parent := room.get_node_or_null(parent_name)
        if parent == null:
            continue
        for child in parent.get_children():
            if not (child is Node3D):
                continue
            var box := _aabb(child as Node3D)
            if box.size == Vector3.ZERO:
                continue
            # Solo cosas que estorban: altas (> 0.45 m), de cuerpo (> 0.35 m de lado) y apoyadas en el piso.
            if box.size.y < 0.45 or maxf(box.size.x, box.size.z) < 0.35 or box.position.y > 1.2:
                continue
            var shape := BoxShape3D.new()
            shape.size = box.size * 0.55
            var q := PhysicsShapeQueryParameters3D.new()
            q.shape = shape
            q.transform = Transform3D(Basis.IDENTITY, box.get_center())
            q.collision_mask = 1
            if space.intersect_shape(q, 1).is_empty():
                total += 1
                by_scene[name] = int(by_scene.get(name, 0)) + 1
                print("%-24s %-22s %s (%.1f x %.1f x %.1f)" % [name, child.name, child.scene_file_path.get_file(), box.size.x, box.size.y, box.size.z])
    room.free()
    await physics_frame


func _aabb(node: Node3D) -> AABB:
    var merged := AABB()
    var first := true
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := mesh_node as MeshInstance3D
        if mesh_instance.mesh == null or not mesh_instance.visible:
            continue
        var box := mesh_instance.global_transform * mesh_instance.get_aabb()
        merged = box if first else merged.merge(box)
        first = false
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and first:
        merged = (node as Node3D).global_transform * (node as MeshInstance3D).get_aabb()
    return merged
