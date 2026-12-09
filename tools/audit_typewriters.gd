extends SceneTree
## Audita las máquinas de escribir: alcanzable desde las entradas, sin quedar flotando ni dentro de muros.
## Uso: godot --headless --path . -s res://tools/audit_typewriters.gd

func _init() -> void:
    await process_frame
    var paths: Array[String] = []
    for dir_name in ["station", "tracks", "buin", "maestranza", "centro_nos"]:
        var dir := DirAccess.open("res://levels/%s/" % dir_name)
        for f in dir.get_files():
            if f.ends_with(".tscn"):
                paths.append("res://levels/%s/%s" % [dir_name, f])
    for path in paths:
        var room := (load(path) as PackedScene).instantiate()
        root.add_child(room)
        await process_frame
        await process_frame
        var tw: Node3D = room.get_node_or_null("Interactables/Typewriter")
        if tw == null:
            room.queue_free()
            continue
        var space: PhysicsDirectSpaceState3D = room.get_world_3d().direct_space_state
        var spawns: Array[String] = []
        for sp in room.get_node("Spawns").get_children():
            var o: Vector3 = (sp as Node3D).global_position + Vector3.UP * 0.85
            var approach: Vector3 = tw.global_position + Vector3(0.0, -0.73, 0.75)
            approach.y = 0.05
            var dest := approach + Vector3.UP * 0.85
            var q := PhysicsRayQueryParameters3D.create(o, dest)
            q.collision_mask = 1
            var hit: Dictionary = space.intersect_ray(q)
            spawns.append("%s:%s" % [sp.name, "libre" if hit.is_empty() else "BLOQ(%s)" % str(hit.collider.name)])
        # ¿hay superficie debajo (mesa)? rayo hacia abajo desde la máquina
        var dq := PhysicsRayQueryParameters3D.create(tw.global_position, tw.global_position + Vector3.DOWN * 1.2)
        dq.collision_mask = 1
        var down: Dictionary = space.intersect_ray(dq)
        var below := "sin superficie" if down.is_empty() else "apoyo %.2f m (%s)" % [tw.global_position.y - down.position.y, down.collider.name]
        var has_table: Variant = tw.get("with_table")
        print("TW ", path.get_file(), " pos=", tw.position, " mesa_propia=", has_table, " | ", below, " | ", ", ".join(spawns))
        room.queue_free()
        await process_frame
    quit()
