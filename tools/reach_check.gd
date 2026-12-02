extends RefCounted
## Comprobación de alcance de una sala (para herramientas): lo que no se puede alcanzar caminando desde la primera aparición.
const HALF := 16.0
const CELL := 0.3


## Devuelve [{"name", "pos"}] de apariciones e interactuables a ras de piso que Isabella no puede alcanzar.
static func unreachable(room: Room) -> Array:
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
            query.transform = Transform3D(Basis.IDENTITY, Vector3(-HALF + ix * CELL, 0.95, -HALF + iz * CELL))
            if space.intersect_shape(query, 1).is_empty():
                free[Vector2i(ix, iz)] = true
    var spawns := room.get_node("Spawns").get_children()
    var out: Array = []
    if spawns.is_empty():
        return out
    var seen := {}
    var frontier: Array[Vector2i] = []
    var start := _cell((spawns[0] as Node3D).global_position)
    if free.has(start):
        frontier.append(start)
        seen[start] = true
    while not frontier.is_empty():
        var c: Vector2i = frontier.pop_back()
        for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            var nb: Vector2i = c + d
            if free.has(nb) and not seen.has(nb):
                seen[nb] = true
                frontier.append(nb)
    for s: Node3D in spawns.slice(1):
        if not seen.has(_cell(s.global_position)):
            out.append({"name": String(s.name), "pos": s.global_position})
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
                out.append({"name": String(it.name), "pos": it.global_position})
    return out


static func _cell(p: Vector3) -> Vector2i:
    return Vector2i(int((p.x + HALF) / CELL), int((p.z + HALF) / CELL))
