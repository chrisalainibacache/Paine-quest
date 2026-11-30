extends SceneTree
## Cada tipo de mueble/objeto (levels/kit/props) se pone solo en un piso y se empuja una cápsula como Isabella desde cuatro lados:
## si la cápsula lo cruza, el objeto es atravesable. Uso: godot --headless --path . -s res://tools/audit_prop_types.gd

func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var bad: Array = []
    for file in DirAccess.get_files_at("res://levels/kit/props/"):
        if not file.ends_with(".tscn"):
            continue
        var holder := Node3D.new()
        root.add_child(holder)
        var floor_body := StaticBody3D.new()
        var floor_shape := CollisionShape3D.new()
        var floor_box := BoxShape3D.new()
        floor_box.size = Vector3(40, 1, 40)
        floor_shape.shape = floor_box
        floor_body.add_child(floor_shape)
        floor_body.position = Vector3(0, -0.5, 0)
        holder.add_child(floor_body)
        var prop := (load("res://levels/kit/props/" + file) as PackedScene).instantiate() as Node3D
        holder.add_child(prop)
        await physics_frame
        var box := _aabb(prop)
        if box.size.y < 0.4 or maxf(box.size.x, box.size.z) < 0.35 or box.position.y > 1.0:
            holder.queue_free()
            await process_frame
            continue
        var c := box.get_center()
        var through: Array = []
        for dir in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
            var extent := absf(dir.x) * box.size.x * 0.5 + absf(dir.z) * box.size.z * 0.5
            var body := CharacterBody3D.new()
            body.collision_layer = 2
            body.collision_mask = 1
            var shape := CollisionShape3D.new()
            var capsule := CapsuleShape3D.new()
            capsule.radius = 0.28
            capsule.height = 1.7
            shape.shape = capsule
            shape.position = Vector3(0, 0.85, 0)
            body.add_child(shape)
            holder.add_child(body)
            body.global_position = Vector3(c.x, 0.02, c.z) - dir * (extent + 1.0)
            for i in 120:
                await physics_frame
                body.velocity = dir * 2.0
                body.move_and_slide()
            var travelled := (body.global_position - Vector3(c.x, 0.02, c.z)).dot(dir)
            if travelled > extent * 0.4:
                through.append("%s(pasó %.1f)" % [dir, travelled])
            body.queue_free()
        if not through.is_empty():
            bad.append("%s  %.1fx%.1fx%.1f  %s" % [file, box.size.x, box.size.y, box.size.z, str(through)])
        holder.queue_free()
        await process_frame
    print("\nTIPOS ATRAVESABLES: %d" % bad.size())
    for line: String in bad:
        print("  " + line)
    quit()


func _aabb(node: Node3D) -> AABB:
    var merged := AABB()
    var first := true
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mi := mesh_node as MeshInstance3D
        if mi.mesh == null or not mi.visible:
            continue
        var b := mi.global_transform * mi.get_aabb()
        merged = b if first else merged.merge(b)
        first = false
    return merged
