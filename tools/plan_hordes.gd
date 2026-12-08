extends SceneTree
## Busca huecos para hordas: recorre cada sala con la malla de Isabella (como audit_reach.gd), se queda con las celdas
## alcanzables a ras de suelo, lejos de puertas, apariciones, interactuables y enemigos ya puestos, y elige puntos
## repartidos (muestreo del más lejano). Escribe tools/level_gen/horde_spots.json; tools/level_gen/hordes.py decide
## cuántos y de qué tipo, y tscn.Scene.save los agrega a «Enemies».
## Uso: godot --headless --path . -s res://tools/plan_hordes.gd
const DIRS := ["res://levels/station/", "res://levels/tracks/", "res://levels/buin/", "res://levels/maestranza/", "res://levels/centro_nos/"]
const OUT := "res://tools/level_gen/horde_spots.json"
const CELL := 0.3
const HALF := 16.0
const MAX_SPOTS := 8
const FROM_DOOR := 2.4       # lejos de puertas y llegadas: nadie te muerde al entrar
const FROM_ITEM := 1.1       # no tapar lo que se recoge o registra
const FROM_FOE := 1.6        # sin amontonar
const CLEAR := 1             # celdas libres alrededor (0,3 m + radio 0,32): que no queden pegados a un mueble


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out := {}
    for dir in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn"):
                out[file.get_basename()] = await _spots(dir + file)
    var f := FileAccess.open(OUT, FileAccess.WRITE)
    f.store_string(JSON.stringify(out, "  ", true) + "\n")
    f.close()
    print("huecos para hordas: %d salas -> %s" % [out.size(), OUT])
    quit()


func _spots(path: String) -> Array:
    var room := (load(path) as PackedScene).instantiate() as Room
    # Los enemigos ya puestos (capa 8) no cuentan como sólidos: se guardan sus posiciones para no amontonar.
    var foes: Array[Vector3] = []
    var enemies := room.get_node_or_null("Enemies")
    if enemies != null:
        for e: Node3D in enemies.get_children():
            if not str(e.name).begins_with("Horde"):     # las hordas que ya puso hordes.py no cuentan (el plan es estable)
                foes.append(e.position)
    root.add_child(room)
    for i in 4:
        await physics_frame
    var space := room.get_world_3d().direct_space_state
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.5
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.collision_mask = 1
    var n := int(HALF * 2.0 / CELL)
    var free := {}
    for ix in n:
        for iz in n:
            query.transform = Transform3D(Basis.IDENTITY, Vector3(-HALF + ix * CELL, 0.95, -HALF + iz * CELL))
            if space.intersect_shape(query, 1).is_empty():
                free[Vector2i(ix, iz)] = true
    var spawns := room.get_node("Spawns").get_children()
    var result: Array = []
    if spawns.is_empty():
        room.free()
        return result
    # Alcanzable desde la primera aparición.
    var seen := {}
    var frontier: Array[Vector2i] = [_cell((spawns[0] as Node3D).position)]
    if not free.has(frontier[0]):
        room.free()
        return result
    seen[frontier[0]] = true
    while not frontier.is_empty():
        var c: Vector2i = frontier.pop_back()
        for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var nb: Vector2i = c + d
            if free.has(nb) and not seen.has(nb):
                seen[nb] = true
                frontier.append(nb)
    var doors: Array[Vector3] = []
    for s: Node3D in spawns:
        doors.append(s.position)
    var items: Array[Vector3] = []
    var inter := room.get_node_or_null("Interactables")
    if inter != null:
        for it: Node in inter.get_children():
            if not it is Node3D:
                continue
            if str(it.name).begins_with("Supply"):
                continue
            if it is Door:
                doors.append((it as Node3D).position)
            elif it.get_script() != null:
                items.append((it as Node3D).position)
    var ray := PhysicsRayQueryParameters3D.new()
    ray.collision_mask = 1
    var cands: Array[Vector2] = []
    for c: Vector2i in seen:
        var ok := true
        for dx in range(-CLEAR, CLEAR + 1):
            for dz in range(-CLEAR, CLEAR + 1):
                if not seen.has(c + Vector2i(dx, dz)):
                    ok = false
        if not ok:
            continue
        var p := Vector3(-HALF + c.x * CELL, 0.0, -HALF + c.y * CELL)
        # Piso a ras (no sobre un altillo ni en un foso).
        ray.from = Vector3(p.x, 0.6, p.z)
        ray.to = Vector3(p.x, -0.6, p.z)
        var hit := space.intersect_ray(ray)
        if hit.is_empty() or absf((hit["position"] as Vector3).y) > 0.15:
            continue
        if _near(p, doors, FROM_DOOR) or _near(p, items, FROM_ITEM) or _near(p, foes, FROM_FOE):
            continue
        cands.append(Vector2(p.x, p.z))
    # Muestreo del más lejano: el primero, el más alejado de las puertas; después, el más alejado de lo elegido.
    var chosen: Array[Vector2] = []
    var taken: Array[Vector2] = []
    for f in foes:
        taken.append(Vector2(f.x, f.z))
    for d in doors:
        taken.append(Vector2(d.x, d.z))
    while chosen.size() < MAX_SPOTS and not cands.is_empty():
        var best := -1
        var best_d := -1.0
        for i in cands.size():
            var dmin := 1.0e9
            for t in taken:
                dmin = minf(dmin, cands[i].distance_to(t))
            if dmin > best_d:
                best_d = dmin
                best = i
        if best_d < FROM_FOE:
            break
        chosen.append(cands[best])
        taken.append(cands[best])
        cands.remove_at(best)
    for c2 in chosen:
        result.append([snappedf(c2.x, 0.1), snappedf(c2.y, 0.1)])
    room.free()
    await physics_frame
    return result


func _near(p: Vector3, list: Array[Vector3], dist: float) -> bool:
    for q in list:
        if Vector2(p.x - q.x, p.z - q.z).length() < dist:
            return true
    return false


func _cell(p: Vector3) -> Vector2i:
    return Vector2i(int((p.x + HALF) / CELL), int((p.z + HALF) / CELL))
