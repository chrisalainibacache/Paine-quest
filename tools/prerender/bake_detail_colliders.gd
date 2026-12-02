extends SceneTree
## Convierte el detalle que solo se dibuja en los fondos (render_src/scenes/<sala>_detail.tscn) en cajas de colisión
## para el juego: data/render_colliders/<sala>.json. Así Isabella no atraviesa sillas, máquinas, autos ni cajas que se ven en pantalla.
## Uso: godot --headless --path . -s res://tools/prerender/bake_detail_colliders.gd -- [sala ...]
const ReachCheck := preload("res://tools/reach_check.gd")
const SRC := "res://render_src/scenes/"
const OUT := "res://data/render_colliders/"
const ZONES := ["station", "tracks", "buin", "maestranza", "centro_nos"]
## No estorban: vegetación baja, basura y papeles tirados.
const SKIP := ["grass", "fern", "shrub", "weed", "nettle", "bush", "mushroom", "trash_", "casing", "shell", "plant_0", "stain", "decal"]
## Árboles: solo frena el tronco.
const TREES := ["spurce", "spruce", "fir", "pine", "birch", "tree"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    var wanted: Array = OS.get_cmdline_user_args()
    var total := 0
    for file in DirAccess.get_files_at(SRC):
        if not file.ends_with("_detail.tscn"):
            continue
        var room_id := file.trim_suffix("_detail.tscn")
        if not wanted.is_empty() and not (room_id in wanted):
            continue
        var detail := (load(SRC + file) as PackedScene).instantiate() as Node3D
        root.add_child(detail)
        var keep := _keep_points(room_id)
        var boxes: Array = []
        for child in detail.get_children():
            var prop := child as Node3D
            if prop == null or prop is Light3D:
                continue
            var box := _bounds(prop)
            # Solo lo que estorba: alto (> 0.4 m), con cuerpo (> 0.3 m) y apoyado en el piso (no colgado de un muro).
            if box.size == Vector3.ZERO or box.size.y < 0.4 or maxf(box.size.x, box.size.z) < 0.3 or box.position.y > 0.55:
                continue
            if box.size.y > 4.5 or box.size.x > 8.0 or box.size.z > 8.0:
                continue
            var lower := String(prop.name).to_lower()
            if _has_any(lower, SKIP):
                continue
            var c := box.get_center()
            var s := box.size * Vector3(0.9, 1.0, 0.9)
            if _has_any(lower, TREES) and box.size.y > 2.0:
                s = Vector3(0.45, box.size.y, 0.45)
            # No tapa puertas, ítems ni apariciones: se descarta si queda a menos de 1.3 m de un interactuable o 0.8 m de una aparición.
            var blocks := false
            for k: Array in keep:
                var at: Vector3 = k[0]
                var margin: float = k[1]
                if absf(at.x - c.x) < s.x * 0.5 + margin and absf(at.z - c.z) < s.z * 0.5 + margin:
                    blocks = true
                    break
            if blocks:
                continue
            boxes.append({"c": [snappedf(c.x, 0.01), snappedf(c.y, 0.01), snappedf(c.z, 0.01)],
                "s": [snappedf(maxf(s.x, 0.25), 0.01), snappedf(s.y, 0.01), snappedf(maxf(s.z, 0.25), 0.01)], "n": prop.name})
        detail.free()
        boxes = await _verify(room_id, boxes)
        var f := FileAccess.open(OUT + room_id + ".json", FileAccess.WRITE)
        f.store_string(JSON.stringify(boxes))
        f.close()
        total += boxes.size()
        print("%-34s %d cajas" % [room_id, boxes.size()])
    print("TOTAL %d" % total)
    quit()


func _bounds(node: Node3D) -> AABB:
    var merged := AABB()
    var first := true
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mi := mesh_node as MeshInstance3D
        if mi.mesh == null or not mi.visible:
            continue
        var box := mi.global_transform * mi.get_aabb()
        merged = box if first else merged.merge(box)
        first = false
    return merged


func _has_any(text: String, words: Array) -> bool:
    for w: String in words:
        if text.contains(w):
            return true
    return false


## Posiciones de apariciones e interactuables de la sala real.
func _keep_points(room_id: String) -> Array:
    var out: Array = []
    for zone in ZONES:
        var path := "res://levels/%s/%s.tscn" % [zone, room_id]
        if not ResourceLoader.exists(path):
            continue
        var room := (load(path) as PackedScene).instantiate()
        for group_name in ["Spawns", "Interactables"]:
            var group := room.get_node_or_null(group_name)
            if group == null:
                continue
            for child in group.get_children():
                if child is Node3D:
                    out.append([(child as Node3D).position, 0.8 if group_name == "Spawns" else 1.3])
        room.free()
        break
    return out


## Pone las cajas en la sala real y quita las que cierran el paso a una puerta, aparición o ítem (el caso base debe estar limpio).
func _verify(room_id: String, boxes: Array) -> Array:
    var path := _room_path(room_id)
    if path == "" or boxes.is_empty():
        return boxes
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    var holder := Node3D.new()
    room.add_child(holder)
    var bodies: Array = []
    for entry: Dictionary in boxes:
        var body := StaticBody3D.new()
        var shape := CollisionShape3D.new()
        var cube := BoxShape3D.new()
        cube.size = Vector3(entry["s"][0], entry["s"][1], entry["s"][2])
        shape.shape = cube
        body.add_child(shape)
        holder.add_child(body)
        body.position = Vector3(entry["c"][0], entry["c"][1], entry["c"][2])
        bodies.append(body)
    var removed := 0
    for round in 60:
        for i in 3:
            await physics_frame
        var bad: Array = ReachCheck.unreachable(room)
        if bad.is_empty():
            break
        # Quita la caja viva más cercana al primer problema.
        var target: Vector3 = bad[0]["pos"]
        var best := -1
        var best_d := 1.0e9
        for i in bodies.size():
            if bodies[i] == null:
                continue
            var c: Array = boxes[i]["c"]
            var d := Vector2(c[0] - target.x, c[2] - target.z).length()
            if d < best_d:
                best_d = d
                best = i
        if best < 0:
            break
        (bodies[best] as Node).free()
        bodies[best] = null
        removed += 1
    var kept: Array = []
    for i in boxes.size():
        if bodies[i] != null:
            kept.append(boxes[i])
    room.free()
    await physics_frame
    if removed > 0:
        print("  %s: %d cajas quitadas por cerrar el paso" % [room_id, removed])
    return kept


func _room_path(room_id: String) -> String:
    for zone in ZONES:
        var path := "res://levels/%s/%s.tscn" % [zone, room_id]
        if ResourceLoader.exists(path):
            return path
    return ""
