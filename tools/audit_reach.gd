extends SceneTree
## Auditoría de alcance: recorre cada sala con una malla de celdas (como Isabella) y avisa de apariciones o interactuables
## a los que no se puede llegar caminando (tapados por un mueble, por detalle sólido o por una partición).
## Uso: godot --headless --path . -s res://tools/audit_reach.gd -- [sala ...]
const DIRS := ["res://levels/station/", "res://levels/tracks/", "res://levels/buin/", "res://levels/maestranza/", "res://levels/centro_nos/"]
## Tamaño de la celda (PAINE_CELL la cambia: más fina = más lenta).
var CELL := 0.3
const HALF := 16.0
var bad := 0


func _init() -> void:
    if OS.get_environment("PAINE_CELL") != "":
        CELL = float(OS.get_environment("PAINE_CELL"))
    _run.call_deferred()


func _run() -> void:
    var wanted: Array = OS.get_cmdline_user_args()
    for dir in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
                await _audit(dir + file)
    print("\nPROBLEMAS DE ALCANCE: %d" % bad)
    quit()


func _audit(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    for i in 4:
        await physics_frame
    var space := room.get_world_3d().direct_space_state
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.5
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.collision_mask = 1
    var n := int(HALF * 2.0 / CELL)
    var free := {}
    for ix in n:
        for iz in n:
            var p := Vector3(-HALF + ix * CELL, 0.95, -HALF + iz * CELL)
            query.transform = Transform3D(Basis.IDENTITY, p)
            if space.intersect_shape(query, 1).is_empty():
                free[Vector2i(ix, iz)] = true
    var spawns := room.get_node("Spawns").get_children()
    var name := path.get_file().get_basename()
    if spawns.is_empty():
        room.free()
        return
    var start := _cell((spawns[0] as Node3D).global_position)
    var seen := {}
    var frontier: Array[Vector2i] = []
    if free.has(start):
        frontier.append(start)
        seen[start] = true
    else:
        print("%-30s spawn %s cae dentro de un sólido" % [name, spawns[0].name])
        bad += 1
    while not frontier.is_empty():
        var c: Vector2i = frontier.pop_back()
        for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var nb: Vector2i = c + d
            if free.has(nb) and not seen.has(nb):
                seen[nb] = true
                frontier.append(nb)
    for s: Node3D in spawns.slice(1):
        if not seen.has(_cell(s.global_position)):
            print("%-30s spawn %s NO se alcanza desde %s @%s tapado por: %s; lo alcanzable más cerca: %s" % [name, s.name, spawns[0].name, str(s.global_position.snapped(Vector3(0.1, 0.1, 0.1))), _blockers(space, query, s.global_position), _nearest(seen, s.global_position)])
            bad += 1
    var inter := room.get_node_or_null("Interactables")
    if inter != null:
        for it: Node3D in inter.get_children():
            if it.global_position.y > 0.6:
                continue
            var reach: float = float(it.get("reach")) if it.get("reach") != null else 1.3
            var ok := false
            var r := int(ceil((reach + 0.3) / CELL))
            var c0 := _cell(it.global_position)
            for dx in range(-r, r + 1):
                for dz in range(-r, r + 1):
                    if Vector2(dx, dz).length() * CELL <= reach and seen.has(c0 + Vector2i(dx, dz)):
                        ok = true
            if not ok:
                print("%-30s %s (%s) NO se puede alcanzar @%s cerca: %s" % [name, it.name, it.get_script().get_global_name() if it.get_script() else "?", str(it.global_position.snapped(Vector3(0.1, 0.1, 0.1))), _blockers(space, query, it.global_position)])
                bad += 1
    # Enemigos vivos a ras de suelo: deben estar en la zona caminable (si no, quedan atascados en un mueble).
    var foes := room.get_node_or_null("Enemies")
    if foes != null:
        for e: Node3D in foes.get_children():
            if not e is CharacterBody3D or e.global_position.y > 0.6 or e.get("start_state") == "corpse":
                continue
            var c1 := _cell(e.global_position)
            var near := false
            for dx in range(-1, 2):
                for dz in range(-1, 2):
                    if seen.has(c1 + Vector2i(dx, dz)):
                        near = true
            if not near:
                print("%-30s enemigo %s atascado o fuera del área caminable @%s cerca: %s" % [name, e.name, str(e.global_position.snapped(Vector3(0.1, 0.1, 0.1))), _blockers(space, query, e.global_position)])
                bad += 1
    if OS.get_environment("PAINE_MAPA") == name:
        _print_map(spawns, inter, free, seen)
    room.free()
    await physics_frame


## PAINE_MAPA=<sala>: dibuja la malla (# sólido, . alcanzable, o libre pero aislado, S aparición, I interactuable).
func _print_map(spawns: Array, inter: Node, free: Dictionary, seen: Dictionary) -> void:
    var marks := {}
    for s: Node3D in spawns:
        marks[_cell(s.global_position)] = "S"
    if inter != null:
        for it: Node3D in inter.get_children():
            marks[_cell(it.global_position)] = "I"
    var lo := Vector2i(9999, 9999)
    var hi := Vector2i(-9999, -9999)
    for c: Vector2i in seen:
        lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
        hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
    for z in range(lo.y - 4, hi.y + 5):
        var line := ""
        for x in range(lo.x - 4, hi.x + 5):
            var c := Vector2i(x, z)
            line += marks[c] if marks.has(c) else ("." if seen.has(c) else ("o" if free.has(c) else "#"))
        print(line)


## Nombres de lo que se solapa con la cápsula de Isabella en ese punto (para saber qué tapa el paso).
func _blockers(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, at: Vector3) -> String:
    query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 0.95, at.z))
    var names: Array[String] = []
    for hit in space.intersect_shape(query, 6):
        var collider := hit["collider"] as Node
        if collider != null:
            names.append(collider.name)
    return ",".join(names) if not names.is_empty() else "nada (zona aislada)"


## Celda alcanzable más cercana a un punto (para ver dónde se corta el paso).
func _nearest(seen: Dictionary, at: Vector3) -> String:
    var best := Vector2i.ZERO
    var best_d := 1.0e9
    for c: Vector2i in seen:
        var d := Vector2(-HALF + c.x * CELL - at.x, -HALF + c.y * CELL - at.z).length()
        if d < best_d:
            best_d = d
            best = c
    return "(%.1f, %.1f) a %.1f m" % [-HALF + best.x * CELL, -HALF + best.y * CELL, best_d]


func _cell(p: Vector3) -> Vector2i:
    return Vector2i(int((p.x + HALF) / CELL), int((p.z + HALF) / CELL))
