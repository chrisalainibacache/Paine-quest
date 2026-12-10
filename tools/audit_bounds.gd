extends SceneTree
## Auditoría de límites (capítulos 1 y 2 por defecto): recorre cada sala con el cuerpo real de Isabella
## (CharacterBody3D.test_move, relleno por celdas de 0,3 m desde cada aparición) y avisa de:
## apariciones dentro de un sólido, zonas caminables sin cámara, objetos visibles que se atraviesan,
## sólidos sin nada dibujado (paredes invisibles), interactuables fuera de alcance y enemigos fuera del área.
## Uso: godot --headless --path . -s res://tools/audit_bounds.gd -- [sala ...]
const DIRS := ["res://levels/station/", "res://levels/tracks/"]
const CELL := 0.3
const MAX_CELLS := 9000
const SKIP_PARENTS := ["Enemies", "Interactables", "Cameras", "Decals", "Spawns", "Lights", "LeoHints"]

var loader: Node
var player: CharacterBody3D
var total := {}


func _init() -> void:
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    _run.call_deferred()


func _run() -> void:
    SaveSystem.save_path = "user://audit_bounds.json"
    GameState.new_game()
    var main := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    for i in 10:
        await process_frame
    loader = main.get_node("SceneLoader")
    player = loader.player
    var wanted: Array = OS.get_cmdline_user_args()
    for dir: String in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
                await _audit(dir + file)
    print("\nRESUMEN")
    for key: String in total:
        print("  %-34s %d" % [key, total[key]])
    SaveSystem.delete_save()
    quit()


func _count(key: String) -> void:
    total[key] = int(total.get(key, 0)) + 1


func _audit(path: String) -> void:
    var name := path.get_file().get_basename()
    var spawns: Array[Marker3D] = []
    var tmp := (load(path) as PackedScene).instantiate()
    for m in tmp.find_children("*", "Marker3D", true, false):
        if m.get_parent().name == "Spawns":
            spawns.append(m)
    var spawn_ids: Array[String] = []
    for m in spawns:
        spawn_ids.append(String(m.name))
    tmp.free()
    if spawn_ids.is_empty():
        print("%-18s sin apariciones" % name)
        return
    loader._place_room(path, spawn_ids[0], false)
    for i in 8:
        await physics_frame
    var room: Node3D = loader.room
    player.controls_locked = true
    var space := player.get_world_3d().direct_space_state
    # Los enemigos no cuentan como pared (se pueden matar): se apagan sus capas mientras se mide.
    var enemy_root := room.get_node_or_null("Enemies")
    if enemy_root:
        for e in enemy_root.find_children("*", "CollisionObject3D", true, false):
            (e as CollisionObject3D).collision_layer = 0
            e.set_physics_process(false)
    for i in 2:
        await physics_frame
    # Relleno desde cada aparición.
    var cells := {}        # clave -> Vector3 (posición sobre el piso)
    var islands := {}
    for sid in spawn_ids:
        var origin: Vector3 = room.get_spawn(sid).origin
        var floor_y = _floor(space, origin + Vector3.UP * 0.6)
        if floor_y == null:
            print("%-18s aparición %s sin piso debajo" % [name, sid])
            _count("aparición sin piso")
            continue
        var start := Vector3(origin.x, floor_y, origin.z)
        if _blocked(start):
            print("%-18s aparición %s dentro de un sólido @%s (%s)" % [name, sid, _v(start), _hit_name(space, start)])
            _count("aparición dentro de sólido")
        var key := _key(start)
        if cells.has(key):
            continue
        var found := _flood(space, start, cells)
        islands[sid] = found
    # Apariciones que quedan aisladas del resto (no se llega caminando a ninguna otra).
    if islands.size() > 1:
        print("%-18s zonas separadas (aparición: celdas): %s" % [name, islands])
        _count("salas con zonas separadas")
    var cam_zones := room.find_children("*", "CameraZone", true, false)
    var uncovered: Array[Vector3] = []
    for key in cells:
        var p: Vector3 = cells[key]
        var covered := false
        for zone: Node in cam_zones:
            for shape_node in zone.get_children():
                if shape_node is CollisionShape3D and shape_node.shape is BoxShape3D:
                    var local: Vector3 = shape_node.global_transform.affine_inverse() * (p + Vector3.UP * 0.9)
                    var half: Vector3 = shape_node.shape.size * 0.5
                    if absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z:
                        covered = true
        if not covered:
            uncovered.append(p)
    if not uncovered.is_empty():
        print("%-18s %d celdas caminables (%.1f m²) sin cámara, p. ej. %s" % [name, uncovered.size(), uncovered.size() * CELL * CELL, _v(uncovered[0])])
        _count("salas con zonas sin cámara")
    # Objetos visibles que se atraviesan.
    for mi in room.find_children("*", "MeshInstance3D", true, false):
        var mesh_node := mi as MeshInstance3D
        if mesh_node.mesh == null or not mesh_node.is_visible_in_tree() or _under_skip(mesh_node, room):
            continue
        var box := mesh_node.global_transform * mesh_node.get_aabb()
        if box.size.y < 0.45 or box.size.x < 0.35 or box.size.z < 0.35 or box.size.x > 8.0 or box.size.z > 8.0:
            continue
        # Prueba en el espacio propio del objeto (cajas giradas sin esquinas vacías).
        var inv := mesh_node.global_transform.affine_inverse()
        var raw_box := mesh_node.get_aabb()
        if raw_box.size.x < 0.4 or raw_box.size.y < 0.4 or raw_box.size.z < 0.4:
            continue
        var local_box := raw_box.grow(-0.15)
        var inside := 0
        for key in cells:
            var p: Vector3 = cells[key]
            for h in [0.5, 0.9]:
                if local_box.has_point(inv * (p + Vector3.UP * h)):
                    inside += 1
                    break
        if inside >= 2:
            print("%-18s se atraviesa: %s (%.1f x %.1f x %.1f, %d celdas)" % [name, room.get_path_to(mesh_node), box.size.x, box.size.y, box.size.z, inside])
            _count("objetos que se atraviesan")
    # Sólidos sin nada dibujado cerca del área caminable (paredes invisibles).
    var meshes: Array[AABB] = []
    for mi in room.find_children("*", "MeshInstance3D", true, false):
        if (mi as MeshInstance3D).mesh != null and (mi as MeshInstance3D).is_visible_in_tree():
            meshes.append((mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb())
    for body in room.find_children("*", "StaticBody3D", true, false):
        if _under_skip(body, room):
            continue
        for cs in body.get_children():
            if not (cs is CollisionShape3D) or cs.disabled or cs.shape == null:
                continue
            var sbox := _shape_aabb(cs)
            if sbox.size.y < 0.5 or sbox.position.y > 1.5:
                continue
            var near := false
            for key in cells:
                var p: Vector3 = cells[key]
                if sbox.grow(0.5).has_point(p + Vector3.UP * 0.9):
                    near = true
                    break
            if not near:
                continue
            var drawn := false
            for mb in meshes:
                if mb.intersects(sbox.grow(-0.05)) and mb.size.y > 0.2:
                    drawn = true
                    break
            if not drawn:
                print("%-18s pared invisible: %s (%.1f x %.1f x %.1f) @%s" % [name, room.get_path_to(body), sbox.size.x, sbox.size.y, sbox.size.z, _v(sbox.get_center())])
                _count("paredes invisibles")
    # Interactuables fuera de alcance.
    for node in room.find_children("*", "Interactable", true, false):
        var it := node as Interactable
        if not it.is_inside_tree() or not it.can_interact():
            continue
        var best := INF
        for key in cells:
            var p: Vector3 = cells[key]
            if absf(p.y - it.global_position.y) > 2.2:
                continue
            best = minf(best, Vector2(p.x - it.global_position.x, p.z - it.global_position.z).length())
        if best > it.reach:
            print("%-18s fuera de alcance: %s %s (le falta %.2f m)" % [name, it.name, _v(it.global_position), best - it.reach])
            _count("interactuables fuera de alcance")
    # Enemigos fuera del área caminable.
    var enemies := room.get_node_or_null("Enemies")
    if enemies:
        for e in enemies.get_children():
            if not (e is Node3D) or str(e.get("start_state")) == "corpse":
                continue
            var best := INF
            for key in cells:
                var p: Vector3 = cells[key]
                best = minf(best, Vector2(p.x - e.global_position.x, p.z - e.global_position.z).length())
            if best > 0.9:
                print("%-18s enemigo fuera del área: %s %s (a %.1f m)" % [name, e.name, _v(e.global_position), best])
                _count("enemigos fuera del área")
    print("%-18s área caminable %.0f m², %d apariciones" % [name, cells.size() * CELL * CELL, spawn_ids.size()])
    player.controls_locked = false


func _flood(space: PhysicsDirectSpaceState3D, start: Vector3, cells: Dictionary) -> int:
    var queue: Array[Vector3] = [start]
    cells[_key(start)] = start
    var added := 1
    var dirs := [Vector3(CELL, 0, 0), Vector3(-CELL, 0, 0), Vector3(0, 0, CELL), Vector3(0, 0, -CELL)]
    while not queue.is_empty() and cells.size() < MAX_CELLS:
        var p: Vector3 = queue.pop_back()
        for d: Vector3 in dirs:
            var from := Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.12)
            # Rampas y escaleras: si choca de frente, se prueba el mismo paso 0,4 m más arriba.
            if player.test_move(from, d) and (player.test_move(from, Vector3.UP * 0.4) or player.test_move(from.translated(Vector3.UP * 0.4), d)):
                continue
            var f = _floor(space, p + d + Vector3.UP * 0.5)
            if f == null or absf(f - p.y) > 0.4:
                continue
            var q := Vector3(p.x + d.x, f, p.z + d.z)
            var k := _key(q)
            if cells.has(k):
                continue
            cells[k] = q
            queue.append(q)
            added += 1
    return added


func _blocked(p: Vector3) -> bool:
    return player.test_move(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.12), Vector3(0, 0.01, 0))


func _floor(space: PhysicsDirectSpaceState3D, from: Vector3):
    var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.5, player.collision_mask, [player.get_rid()])
    var hit := space.intersect_ray(q)
    return null if hit.is_empty() else hit.position.y


func _hit_name(space: PhysicsDirectSpaceState3D, p: Vector3) -> String:
    var q := PhysicsShapeQueryParameters3D.new()
    var s := CapsuleShape3D.new()
    s.radius = 0.3
    s.height = 1.6
    q.shape = s
    q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.95)
    q.collision_mask = player.collision_mask
    q.exclude = [player.get_rid()]
    var names: Array[String] = []
    for h in space.intersect_shape(q, 4):
        names.append(String(h.collider.name))
    return ", ".join(names)


func _shape_aabb(cs: CollisionShape3D) -> AABB:
    var shape := cs.shape
    var local := AABB()
    if shape is BoxShape3D:
        local = AABB(-shape.size * 0.5, shape.size)
    elif shape is CylinderShape3D or shape is CapsuleShape3D:
        local = AABB(Vector3(-shape.radius, -shape.height * 0.5, -shape.radius), Vector3(shape.radius * 2, shape.height, shape.radius * 2))
    elif shape is ConcavePolygonShape3D or shape is ConvexPolygonShape3D:
        var pts: PackedVector3Array = shape.get_faces() if shape is ConcavePolygonShape3D else shape.points
        if pts.size() > 0:
            local = AABB(pts[0], Vector3.ZERO)
            for pt in pts:
                local = local.expand(pt)
    else:
        local = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
    return cs.global_transform * local


func _under_skip(node: Node, room: Node) -> bool:
    var n := node
    while n != null and n != room:
        if String(n.name) in SKIP_PARENTS or n is CharacterBody3D or n is GPUParticles3D or n is CPUParticles3D:
            return true
        n = n.get_parent()
    return false


func _key(p: Vector3) -> Vector3i:
    return Vector3i(roundi(p.x / CELL), roundi(p.y / 0.5), roundi(p.z / CELL))


func _v(p: Vector3) -> String:
    return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]
