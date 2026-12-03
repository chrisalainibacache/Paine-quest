extends SceneTree
## Auditoría de visibilidad: para cada puerta y objeto importante (ítems, contenedores, cajas de fusibles,
## palancas, cerraduras) mide, desde la cámara que cubre a Isabella cuando está frente a él, qué fracción del
## objeto se ve (fuera de cuadro o tapado por un muro, mueble o baranda).
## Puertas: se muestrean 12 puntos sobre la hoja. Objetos: 5 puntos alrededor del centro.
## Uso: godot --headless --path . -s res://tools/audit_visibility.gd -- [sala ...] [--verbose]
const Check := preload("res://tools/camera_check.gd")
const DIRS := ["res://levels/station/", "res://levels/tracks/", "res://levels/buin/", "res://levels/maestranza/", "res://levels/centro_nos/"]
## Fracción mínima visible para dar por bueno un objeto.
const MIN_VISIBLE_DOOR := 0.75
const MIN_VISIBLE_ITEM := 0.6
## Margen de pantalla (coordenadas -1..1): el objeto debe quedar dentro de esta zona (los botones tapan los bordes).
const SAFE_X := 0.80
const SAFE_Y := 0.80

var verbose := false
var bad := 0
var checked := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var wanted: Array = []
    for arg in OS.get_cmdline_user_args():
        if arg == "--verbose":
            verbose = true
        else:
            wanted.append(arg)
    for dir in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
                await _audit(dir + file)
    print("\nVISIBILIDAD: %d objetos revisados, %d con problemas" % [checked, bad])
    quit(1 if bad > 0 else 0)


func _audit(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    for i in 4:
        await physics_frame
    Check.prepare_visual_blockers(room)
    for i in 2:
        await physics_frame
    var space := room.get_world_3d().direct_space_state
    var zones: Array = room.find_children("*", "CameraZone", true, false)
    var samples: Array = Check.reachable(Check.walkable_points(space, Check.SEARCH_BOUNDS, 0.25), Check.spawn_positions(room), 0.25)
    var name := path.get_file().get_basename()
    for node in room.find_children("*", "Interactable", true, false):
        var it := node as Interactable
        var kind := _kind(it)
        if kind == "":
            continue
        # Puntos a medir y desde dónde se mira.
        var pts: Array = _door_points(room, it) if kind == "puerta" else _item_points(it)
        var stand := _stand_point(samples, it)
        if stand == Vector3.INF:
            continue
        var best_frac := -1.0
        var worst_msg := ""
        var zs := _zones_at(zones, stand)
        if zs.is_empty():
            var nearest := room._nearest_camera_zone(stand, zones)
            zs = [nearest] if nearest else []
        var report := ""
        var min_ok := MIN_VISIBLE_DOOR if kind == "puerta" else MIN_VISIBLE_ITEM
        var failing := false
        for zone: CameraZone in zs:
            var cam := zone.get_camera()
            var res := _visible(space, cam, pts, it)
            checked += 0
            if res["frac"] < min_ok:
                failing = true
                report += "   cámara %s: se ve %d%% (%s)\n" % [zone.name, int(res["frac"] * 100), res["why"]]
        checked += 1
        if failing:
            bad += 1
            print("%-26s %-7s %-24s en %s" % [name, kind, it.name, _fmt(it.global_position)])
            print(report.trim_suffix("\n"))
        elif verbose:
            print("%-26s %-7s %-24s ok" % [name, kind, it.name])
    room.free()
    await physics_frame


## Tipos que importan: puertas con destino, ítems, contenedores, fusibles, palancas, cerraduras.
func _kind(it: Interactable) -> String:
    if it is Door:
        return "puerta" if String((it as Door).target_room) != "" else ""
    var script_name := String(it.get_script().resource_path.get_file())
    for tag in ["pickup", "container", "fuse_box", "lever", "code_lock", "storage_chest", "typewriter", "cistern_valve", "chapter_exit"]:
        if script_name.begins_with(tag):
            return "objeto"
    return ""


## Punto del piso, alcanzable, frente al objeto (el más cercano al interactuable): ahí está Isabella al usarlo.
func _stand_point(samples: Array, it: Interactable) -> Vector3:
    var spot := it.global_position
    var best := Vector3.INF
    var best_d := INF
    for p: Vector3 in samples:
        var d := Vector2(p.x, p.z).distance_to(Vector2(spot.x, spot.z))
        if d < best_d and absf(p.y - spot.y) < 1.2:
            best_d = d
            best = p
    return best if best_d <= maxf(it.reach, 1.0) else Vector3.INF


## Puntos sobre la hoja de la puerta más cercana (grupo Doors, *Panel); si no hay, alrededor del nodo.
func _door_points(room: Node, it: Interactable) -> Array:
    var panel: Node3D = null
    var best := 1.6
    for c in room.find_children("*Panel", "Node3D", true, false):
        if String(c.get_parent().name) != "Doors" and not String(c.name).begins_with("Door"):
            continue
        var d := Vector2(c.global_position.x - it.global_position.x, c.global_position.z - it.global_position.z).length()
        if d < best:
            best = d
            panel = c
    var pts: Array = []
    if panel == null:
        for dy in [0.4, 1.1, 1.8]:
            pts.append(it.global_position + Vector3(0, dy, 0))
        return pts
    var size := Vector3(0.6, 2.2, 0.06)
    for child in panel.get_children():
        if child is CollisionShape3D and (child as CollisionShape3D).shape is BoxShape3D:
            size = ((child as CollisionShape3D).shape as BoxShape3D).size
    var thin_x := size.x < size.z
    var width := size.z if thin_x else size.x
    var base := panel.global_position
    for fx in [-0.35, 0.0, 0.35]:
        for y in [0.35, 0.9, 1.5, 2.0]:
            var off := Vector3(0, y - base.y, width * fx) if thin_x else Vector3(width * fx, y - base.y, 0)
            pts.append(base + off)
    return pts


func _item_points(it: Interactable) -> Array:
    var c := it.global_position
    var top := 0.0
    # Los ítems del piso se miden al nivel del objeto; los contenedores/palancas, a media altura del mueble.
    if it.get_script().resource_path.get_file().begins_with("pickup"):
        top = 0.12
    else:
        top = 0.8
    return [c + Vector3(0, top, 0), c + Vector3(0.15, top, 0), c + Vector3(-0.15, top, 0), c + Vector3(0, top + 0.2, 0), c + Vector3(0, top * 0.5, 0)]


## Fracción de puntos dentro del cuadro (con margen) y sin nada sólido delante; `why` resume el motivo.
func _visible(space: PhysicsDirectSpaceState3D, cam: Camera3D, pts: Array, it: Interactable) -> Dictionary:
    var xf := cam.global_transform
    var to_local := xf.affine_inverse()
    var t := tan(deg_to_rad(cam.fov) * 0.5)
    var ok := 0
    var out_n := 0
    var blockers := {}
    for p: Vector3 in pts:
        var v := to_local * p
        if v.z > -0.15:
            out_n += 1
            continue
        var nx := v.x / (-v.z * t * Check.ASPECT)
        var ny := v.y / (-v.z * t)
        if absf(nx) > SAFE_X or absf(ny) > SAFE_Y:
            out_n += 1
            continue
        var q := PhysicsRayQueryParameters3D.create(xf.origin, p)
        q.collision_mask = Check.SIGHT_MASK
        var hit := space.intersect_ray(q)
        # Lo que queda a menos de 0.45 m del punto es parte de la misma puerta (marco, manija, umbral).
        var own := false
        if not hit.is_empty():
            var holder: Node = hit.collider
            # Marco, manija y umbral de la misma puerta (grupo Doors) no cuentan como tapa hasta 0.8 m del punto.
            own = holder.get_parent() != null and String(holder.get_parent().name) == "Doors" and hit.position.distance_to(p) < 0.8
        if not hit.is_empty() and not own and hit.position.distance_to(p) > 0.45 and xf.origin.distance_to(hit.position) < xf.origin.distance_to(p) - 0.3:
            var col: Node = hit.collider
            var label := String(col.name)
            if col.get_parent() != null:
                label = "%s/%s" % [col.get_parent().name, col.name]
            blockers[label] = int(blockers.get(label, 0)) + 1
            continue
        ok += 1
    var why := ""
    if out_n > 0:
        why = "fuera de cuadro %d/%d" % [out_n, pts.size()]
    if not blockers.is_empty():
        var arr: Array = blockers.keys()
        arr.sort_custom(func(a, b): return blockers[a] > blockers[b])
        why += ("; " if why != "" else "") + "tapado por " + ", ".join(arr.slice(0, 3))
    return {"frac": float(ok) / float(pts.size()), "why": why}


func _fmt(p: Vector3) -> String:
    return "(%.1f, %.1f, %.1f)" % [p.x, p.y, p.z]


func _zones_at(zones: Array, p: Vector3) -> Array:
    var found: Array = []
    for zone: CameraZone in zones:
        if zone.get_camera() == null:
            continue
        var shape := zone.get_node("Zone") as CollisionShape3D
        var local := shape.global_transform.affine_inverse() * (p + Vector3.UP * 0.9)
        var half := (shape.shape as BoxShape3D).size * 0.5
        if absf(local.x) <= half.x and absf(local.y) <= half.y and absf(local.z) <= half.z:
            found.append(zone)
    var top_priority := -999
    for zone: CameraZone in found:
        top_priority = maxi(top_priority, zone.camera_priority)
    var best: Array = []
    for zone: CameraZone in found:
        if zone.camera_priority == top_priority:
            best.append(zone)
    return best
