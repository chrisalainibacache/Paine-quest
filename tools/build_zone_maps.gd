extends SceneTree
## Genera el plano del mapa de la mochila: para cada sala de data/zones/*.tres calcula la planta caminable
## (relleno con el cuerpo real de Isabella), su contorno y sus puertas, y acomoda las salas pegadas por las puertas.
## Escribe en cada sala del .tres: outline, map_offset, map_doors (y conserva map_offset_fix, el ajuste manual).
## Uso: godot --headless --path . -s res://tools/build_zone_maps.gd -- [zona ...]
const CELL := 0.25
const MAX_CELLS := 24000
const WALL_GROW := 0.15        # el contorno se infla un poco para llegar a la pared
const SIMPLIFY := 0.2
const MIN_AREA := 0.6
const CLOSE_RADIUS := 3        # celdas: rellena muescas de muebles y pilares (cierre morfológico)
const DOOR_GAP := 0.6
const PUSH_STEP := 0.5

var loader: Node
var player: CharacterBody3D


func _init() -> void:
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    _run.call_deferred()


func _run() -> void:
    SaveSystem.save_path = "user://build_zone_maps.json"
    GameState.new_game()
    var main := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    for i in 10:
        await process_frame
    loader = main.get_node("SceneLoader")
    player = loader.player
    var wanted: Array = OS.get_cmdline_user_args()
    var files := DirAccess.get_files_at("res://data/zones")
    files.sort()
    for file in files:
        if not file.ends_with(".tres") or (not wanted.is_empty() and file.get_basename() not in wanted):
            continue
        await _build_zone("res://data/zones/" + file)
    SaveSystem.delete_save()
    quit()


func _build_zone(path: String) -> void:
    var zone := load(path) as ZoneMapData
    print("== ", zone.id)
    var info: Dictionary = {}     # id -> {outline, doors}
    for room: Dictionary in zone.rooms:
        var room_id := String(room["id"])
        info[room_id] = await _scan_room(room)
        print("  %-30s %2d polígonos, %2d puertas" % [room_id, info[room_id].outline.size(), info[room_id].doors.size()])
    var offsets := _place(zone, info)
    for room: Dictionary in zone.rooms:
        var room_id := String(room["id"])
        room["outline"] = info[room_id].outline
        room["map_doors"] = info[room_id].doors
        room["map_offset"] = offsets[room_id]
        room["map_offset_fix"] = Vector2(room.get("map_offset_fix", Vector2.ZERO))
    var err := ResourceSaver.save(zone, path)
    print("  guardado: ", path, " (", error_string(err), ")")


# --- Planta de una sala ---------------------------------------------------------------------------

func _scan_room(room_data: Dictionary) -> Dictionary:
    var path := String(room_data["scene_path"])
    var tmp := (load(path) as PackedScene).instantiate()
    var spawn_ids: Array[String] = []
    for m in tmp.find_children("*", "Marker3D", true, false):
        if m.get_parent().name == "Spawns":
            spawn_ids.append(String(m.name))
    tmp.free()
    if spawn_ids.is_empty():
        return {"outline": [], "doors": []}
    loader._place_room(path, spawn_ids[0], false)
    for i in 8:
        await physics_frame
    var room: Node3D = loader.room
    player.controls_locked = true
    var space := player.get_world_3d().direct_space_state
    var enemy_root := room.get_node_or_null("Enemies")
    if enemy_root:
        for e in enemy_root.find_children("*", "CollisionObject3D", true, false):
            (e as CollisionObject3D).collision_layer = 0
            e.set_physics_process(false)
    for i in 2:
        await physics_frame
    var seeds: Array[Vector3] = []
    for sid in spawn_ids:
        seeds.append(room.get_spawn(sid).origin)
    var raw_doors: Array = []
    for door: Node3D in room.find_children("*", "Door", true, false):
        if String(door.get("target_room")).is_empty():
            continue
        raw_doors.append(door)
        seeds.append(door.global_position - _door_inward(door))
    var cells := {}
    for origin: Vector3 in seeds:
        var floor_y = _floor(space, origin + Vector3.UP * 0.6)
        if floor_y == null:
            continue
        var start := Vector3(origin.x, floor_y, origin.z)
        if cells.has(_key(start)):
            continue
        _flood(space, start, cells)
    var occupied := {}
    for key: Vector3i in cells:
        occupied[Vector2i(key.x, key.z)] = true
    var outline := _outline(_close(occupied, CLOSE_RADIUS))
    player.controls_locked = false
    var doors: Array = []
    var used: Dictionary = {}
    for door: Node3D in raw_doors:
        var target := String(door.get("target_room")).get_file().get_basename()
        var entry := {"target": target, "locked": not String(door.get("lock_id")).is_empty()}
        # Une los datos de llave del recurso (por orden entre las puertas al mismo destino).
        var nth := int(used.get(target, 0))
        used[target] = nth + 1
        var seen := 0
        for d: Dictionary in room_data.get("doors", []):
            if String(d.get("target", "")) == target:
                if seen == nth:
                    for k in ["lock_id", "key_item_id", "one_way", "origin", "requires_flag"]:
                        if d.has(k):
                            entry[k] = d[k]
                    break
                seen += 1
        var local := Vector2(door.global_position.x, door.global_position.z)
        var snapped := _snap_to_outline(local, outline)
        entry["pos"] = snapped[0]
        entry["dir"] = snapped[1]
        doors.append(entry)
    return {"outline": outline, "doors": doors}


## Hacia adentro de la sala desde la puerta (para sembrar el relleno del otro lado del umbral).
func _door_inward(door: Node3D) -> Vector3:
    var p := door.global_position
    var best := Vector3.ZERO
    var best_d := INF
    for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
        for step in [0.5, 0.8]:
            var q: Vector3 = p + dir * step
            if not _blocked(Vector3(q.x, p.y, q.z)):
                var d: float = step
                if d < best_d:
                    best_d = d
                    best = dir * step
    return -best


func _flood(space: PhysicsDirectSpaceState3D, start: Vector3, cells: Dictionary) -> void:
    var queue: Array[Vector3] = [start]
    cells[_key(start)] = start
    var dirs := [Vector3(CELL, 0, 0), Vector3(-CELL, 0, 0), Vector3(0, 0, CELL), Vector3(0, 0, -CELL)]
    while not queue.is_empty() and cells.size() < MAX_CELLS:
        var p: Vector3 = queue.pop_back()
        for d: Vector3 in dirs:
            var from := Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.12)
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


func _blocked(p: Vector3) -> bool:
    return player.test_move(Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.12), Vector3(0, 0.01, 0))


func _floor(space: PhysicsDirectSpaceState3D, from: Vector3):
    var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.5, player.collision_mask, [player.get_rid()])
    var hit := space.intersect_ray(q)
    return null if hit.is_empty() else hit.position.y


func _key(p: Vector3) -> Vector3i:
    return Vector3i(roundi(p.x / CELL), roundi(p.y / 0.5), roundi(p.z / CELL))


# --- Contorno ---------------------------------------------------------------------------------------

## Cierre morfológico (dilatar y erosionar): tapa muescas y huecos más chicos que 2·r celdas.
func _close(occupied: Dictionary, r: int) -> Dictionary:
    var grown: Dictionary = {}
    for cell: Vector2i in occupied:
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                grown[cell + Vector2i(dx, dy)] = true
    var closed: Dictionary = {}
    for cell: Vector2i in grown:
        var keep := true
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                if not grown.has(cell + Vector2i(dx, dy)):
                    keep = false
                    break
            if not keep:
                break
        if keep:
            closed[cell] = true
    return closed


## Celdas ocupadas -> polígonos exteriores en metros (se ignoran los huecos y las islas diminutas).
func _outline(occupied: Dictionary) -> Array:
    # Aristas dirigidas en coordenadas dobles (vértices en 2i±1); el interior queda a la derecha en pantalla.
    var edges: Dictionary = {}    # vértice -> Array[vértice]
    for cell: Vector2i in occupied:
        var a := Vector2i(2 * cell.x - 1, 2 * cell.y - 1)
        var b := Vector2i(2 * cell.x + 1, 2 * cell.y - 1)
        var c := Vector2i(2 * cell.x + 1, 2 * cell.y + 1)
        var d := Vector2i(2 * cell.x - 1, 2 * cell.y + 1)
        if not occupied.has(cell + Vector2i(0, -1)):
            _add_edge(edges, a, b)
        if not occupied.has(cell + Vector2i(1, 0)):
            _add_edge(edges, b, c)
        if not occupied.has(cell + Vector2i(0, 1)):
            _add_edge(edges, c, d)
        if not occupied.has(cell + Vector2i(-1, 0)):
            _add_edge(edges, d, a)
    var loops: Array[PackedVector2Array] = []
    while not edges.is_empty():
        var start: Vector2i = edges.keys()[0]
        var loop := PackedVector2Array()
        var cur := start
        var prev_dir := Vector2i.ZERO
        while true:
            loop.append(Vector2(cur) * 0.5 * CELL)
            var outs: Array = edges[cur]
            var next: Vector2i = outs[0]
            if outs.size() > 1:
                # Vértice compartido en diagonal: gira a la derecha para no cruzar los lazos.
                for cand: Vector2i in outs:
                    var dir := cand - cur
                    if prev_dir != Vector2i.ZERO and prev_dir.x * dir.y - prev_dir.y * dir.x > 0:
                        next = cand
                        break
            outs.erase(next)
            if outs.is_empty():
                edges.erase(cur)
            prev_dir = next - cur
            cur = next
            if cur == start:
                break
            if not edges.has(cur):
                break
        loops.append(loop)
    var result: Array = []
    for loop in loops:
        var area := _signed_area(loop)
        if area <= 0.0:      # huecos (pilares, muebles): se dejan fuera
            continue
        for grown: PackedVector2Array in Geometry2D.offset_polygon(loop, WALL_GROW, Geometry2D.JOIN_MITER):
            if _signed_area(grown) <= 0.0:
                continue
            var simple := _simplify_ring(grown, SIMPLIFY)
            if simple.size() >= 3 and absf(_signed_area(simple)) >= MIN_AREA:
                result.append(simple)
    return result


func _add_edge(edges: Dictionary, a: Vector2i, b: Vector2i) -> void:
    if not edges.has(a):
        edges[a] = []
    edges[a].append(b)


## Área con signo (positiva = interior a la derecha en pantalla, y hacia abajo).
func _signed_area(poly: PackedVector2Array) -> float:
    var sum := 0.0
    for i in poly.size():
        var p := poly[i]
        var q := poly[(i + 1) % poly.size()]
        sum += p.x * q.y - q.x * p.y
    return sum * 0.5


func _simplify_ring(poly: PackedVector2Array, tolerance: float) -> PackedVector2Array:
    if poly.size() < 4:
        return poly
    var far := 0
    var far_d := 0.0
    for i in poly.size():
        var d := poly[0].distance_squared_to(poly[i])
        if d > far_d:
            far_d = d
            far = i
    var first := poly.slice(0, far + 1)
    var second := poly.slice(far)
    second.append(poly[0])
    var out := PackedVector2Array()
    var a := _dp(first, tolerance)
    var b := _dp(second, tolerance)
    for i in a.size():
        out.append(a[i])
    for i in range(1, b.size() - 1):
        out.append(b[i])
    return out


func _dp(pts: PackedVector2Array, tolerance: float) -> PackedVector2Array:
    if pts.size() < 3:
        return pts
    var worst := -1
    var worst_d := 0.0
    var a := pts[0]
    var b := pts[pts.size() - 1]
    for i in range(1, pts.size() - 1):
        var d := _seg_dist(pts[i], a, b)
        if d > worst_d:
            worst_d = d
            worst = i
    if worst_d <= tolerance:
        return PackedVector2Array([a, b])
    var left := _dp(pts.slice(0, worst + 1), tolerance)
    var right := _dp(pts.slice(worst), tolerance)
    var out := PackedVector2Array()
    for i in left.size() - 1:
        out.append(left[i])
    for i in right.size():
        out.append(right[i])
    return out


func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
    return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Punto del contorno más cercano a la puerta y normal hacia afuera de la sala.
func _snap_to_outline(pos: Vector2, outline: Array) -> Array:
    var best := pos
    var best_d := INF
    var best_dir := Vector2.DOWN
    for poly: PackedVector2Array in outline:
        for i in poly.size():
            var a := poly[i]
            var b := poly[(i + 1) % poly.size()]
            var q := Geometry2D.get_closest_point_to_segment(pos, a, b)
            var d := pos.distance_to(q)
            if d < best_d and a != b:
                best_d = d
                best = q
                var edge := (b - a).normalized()
                best_dir = Vector2(edge.y, -edge.x)    # normal derecha; se corrige abajo
    var inside := false
    for poly: PackedVector2Array in outline:
        if Geometry2D.is_point_in_polygon(best + best_dir * 0.15, poly):
            inside = true
    if inside:
        best_dir = -best_dir
    return [best, best_dir]


# --- Ubicación de las salas -------------------------------------------------------------------------

func _place(zone: ZoneMapData, info: Dictionary) -> Dictionary:
    var offsets: Dictionary = {}
    var placed: Array[String] = []
    var first := String(zone.rooms[0]["id"])
    offsets[first] = Vector2.ZERO
    placed.append(first)
    var queue: Array[String] = [first]
    while not queue.is_empty():
        var a: String = queue.pop_front()
        for door_a: Dictionary in info[a].doors:
            var b := String(door_a["target"])
            if offsets.has(b) or not info.has(b) or bool(door_a.get("one_way", false)):
                continue
            var door_b := _reciprocal(info[b], a)
            if door_b.is_empty() or bool(door_b.get("one_way", false)):
                continue
            var dir_a: Vector2 = door_a["dir"]
            var offset: Vector2 = offsets[a] + Vector2(door_a["pos"]) + dir_a * DOOR_GAP - Vector2(door_b["pos"])
            var steps := 0
            while steps < 80 and _collides(offset, info[b].outline, offsets, info):
                offset += dir_a * PUSH_STEP
                steps += 1
            offsets[b] = offset
            queue.append(b)
    # Salas que no se alcanzaron por puertas de dos sentidos: se cuelgan de cualquier vecino ya puesto.
    var changed := true
    while changed:
        changed = false
        for room: Dictionary in zone.rooms:
            var b := String(room["id"])
            if offsets.has(b):
                continue
            for a: String in offsets.keys():
                var link := _any_link(info, a, b)
                if link.is_empty():
                    continue
                var dir_a: Vector2 = link[0]["dir"]
                var offset: Vector2 = offsets[a] + Vector2(link[0]["pos"]) + dir_a * DOOR_GAP - Vector2(link[1]["pos"])
                var steps := 0
                while steps < 80 and _collides(offset, info[b].outline, offsets, info):
                    offset += dir_a * PUSH_STEP
                    steps += 1
                offsets[b] = offset
                changed = true
                break
    # Lo que siga suelto (sin ninguna puerta) va debajo de todo.
    var bottom := 0.0
    for id: String in offsets:
        for poly: PackedVector2Array in info[id].outline:
            for p in poly:
                bottom = maxf(bottom, p.y + Vector2(offsets[id]).y)
    for room: Dictionary in zone.rooms:
        var b := String(room["id"])
        if not offsets.has(b):
            push_warning("sala sin puertas: " + b)
            offsets[b] = Vector2(0.0, bottom + 2.0)
            bottom += 8.0
    return offsets


func _reciprocal(room_info: Dictionary, to: String) -> Dictionary:
    for d: Dictionary in room_info.doors:
        if String(d["target"]) == to and not bool(d.get("one_way", false)):
            return d
    return {}


func _any_link(info: Dictionary, a: String, b: String) -> Array:
    for da: Dictionary in info[a].doors:
        if String(da["target"]) == b:
            for db: Dictionary in info[b].doors:
                if String(db["target"]) == a:
                    return [da, db]
    return []


func _collides(offset: Vector2, outline: Array, offsets: Dictionary, info: Dictionary) -> bool:
    var moved: Array = []
    for poly: PackedVector2Array in outline:
        var m := PackedVector2Array()
        for p in poly:
            m.append(p + offset)
        moved.append(m)
    for id: String in offsets:
        var other: Array = []
        for poly: PackedVector2Array in info[id].outline:
            var m := PackedVector2Array()
            for p in poly:
                m.append(p + Vector2(offsets[id]))
            other.append(m)
        if ZoneMapData.polygons_overlap(moved, other):
            return true
    return false
