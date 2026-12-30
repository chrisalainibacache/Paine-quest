extends SceneTree
## Planificador de cámaras fijas: para cada sala parte el piso en zonas (1 a 9) y
## busca la mejor cámara de cada una (posición, altura, FOV) para que Isabella se vea
## entera, de buen tamaño y sin que nada sólido la tape en cualquier punto.
## Guarda el resultado en tools/level_gen/cameras.json; los generadores (tscn.py)
## lo aplican solos al regenerar cada sala.
## Uso: godot --headless --path . -s res://tools/plan_cameras.gd -- sala [sala ...]

const Check := preload("res://tools/camera_check.gd")
const DIRS := ["res://levels/station/", "res://levels/tracks/", "res://levels/buin/", "res://levels/maestranza/", "res://levels/centro_nos/", "res://levels/test/"]
var OUT := "res://tools/level_gen/cameras.json"
const STEP := 0.25
## Cantidad de zonas (en X, en Z) que se prueba, de menos a más cámaras.
const LAYOUTS := [[1, 1], [2, 1], [1, 2], [3, 1], [2, 2], [4, 1], [3, 2], [4, 2], [5, 2], [3, 3], [4, 3], [5, 3], [6, 2], [6, 3], [4, 4], [5, 4], [6, 4]]
const HEIGHTS := [1.8, 2.1, 2.4, 2.8, 3.2, 3.7, 4.3, 4.9, 5.6, 6.4, 7.2]
const FOVS := [56.0, 62.0, 68.0]
## Las zonas se solapan un poco para que el corte de cámara no parpadee en el borde.
const OVERLAP := 0.5
## Margen de las zonas del borde: cubre hasta el último paso de Isabella junto al muro.
const EDGE := 1.0
## Se acepta la primera distribución con la peor zona ≥ 96 % y media ≥ 98 %.
const TARGET_WORST := 0.96
const TARGET_MEAN := 0.98
const HIGH_WORST := 0.90
const HIGH_MEAN := 0.95
const MAX_SAMPLES := 260
const CELL := 1.0
## Alcance de las cámaras (el mismo que escribe camera_plan.py).
const FAR := 60.0
## Ángulo de picado preferido (grados): más cenital se ve mejor por dónde seguir.
const PREFERRED_PITCH := 42.0
const MAX_PITCH := 62.0
## Las puertas de avance deben verse desde la cámara de la zona donde Isabella anda cerca.
const DOOR_RANGE := 3.0
const DOOR_WEIGHT := 0.06
## Salas con cámara estable (pedido de Chris, diciembre: "la cámara cambia mucho"): todas sus cámaras miran hacia el mismo
## lado (dirección x, z del valor), van altas y son 3 como máximo, así un corte nunca da vuelta la imagen ni el stick.
## Valor: [dirección principal, dirección de reserva, altura mínima, picado mínimo]. La de reserva (a 90° como máximo de la
## principal) solo se usa en una zona que no se ve bien desde la principal, como un recodo junto a la puerta: un corte puede girar
## 90°, nunca dar vuelta la imagen. Altura y picado son opcionales (una sala con techo bajo no admite cámaras altas).
const STABLE_ROOMS := {
    # Tren descarrilado: mira al oeste (hacia la entrada y las puertas); el recodo de la puerta de servicio se ve mirando al sur.
    "derailed_train": [Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
    # Galpón de carga: piso y pasarelas miran al este, hacia el tope, el vagón y el portón: el vagón tapa cualquier cámara del otro lado.
    # Se planifica con el vagón contra el tope (bandera salinas:muerto), que es como queda la sala.
    "galpon_carga": [Vector2(1.0, 0.0), Vector2.ZERO],
    # Paso bajo nivel: NO. Túnel de 3 m de ancho con techo a 2,8 m: la cámara del extremo no cabe detrás de su zona y la única
    # forma de ver ese tramo es mirando al revés (probado el 21-12: el tramo del fondo queda 0 % visible).
}
const STABLE_LAYOUTS := [[1, 1], [2, 1], [1, 2], [3, 1], [2, 2], [3, 2], [4, 1], [4, 2]]
const STABLE_MIN_HEIGHT := 3.7
const STABLE_MIN_PITCH := 25.0
const STABLE_MAX_PITCH := 62.0
## Giro máximo (grados) entre una cámara y la dirección de la sala: entre dos cámaras vecinas, a lo más el doble.
const STABLE_MAX_TURN := 35.0
const STABLE_LAST_TURN := 90.0
## Parches de rincón: hasta cuántos por nivel, con cuántos puntos malos como mínimo y cuánto margen (m) alrededor.
const STABLE_MAX_PATCHES := 2
const STABLE_PATCH_MIN_POINTS := 6
const STABLE_PATCH_MARGIN := 0.5
## Salas donde un rincón sin salida solo se ve mirando al revés y Chris aceptó ese contraplano solo ahí (22-12: Tren descarrilado,
## el tramo este donde se examinan la cabina y el vagón del túnel).
const STABLE_REVERSE_PATCH_ROOMS := ["derailed_train"]
## Un rincón entre muros altos se ve mejor casi desde arriba.
const STABLE_PATCH_MAX_PITCH := 75.0
## El parche se acepta con menos cobertura propia: igual se queda solo si deja menos puntos malos que antes.
const STABLE_PATCH_MIN_COVERAGE := 0.5
## Desde arriba y en una sola dirección no todo cabe igual de bien: se acepta un poco menos de cuadro y de cobertura por cámara.
const STABLE_MIN_FRAME := 0.85
const STABLE_MIN_COVERAGE := 0.7
## Con menos cámaras y más altas se acepta algo menos de cobertura (en un rincón Isabella puede quedar tapada).
const STABLE_WORST := 0.88
const STABLE_MEAN := 0.94
## Cuánto más atrás de la zona caminable (m) puede ir una cámara estable.
const STABLE_BACK_ROOM := 6.0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    if OS.get_environment("PLAN_OUT") != "":
        OUT = OS.get_environment("PLAN_OUT")
    var plans := {}
    if FileAccess.file_exists(OUT):
        plans = JSON.parse_string(FileAccess.get_file_as_string(OUT))
    for room_name in OS.get_cmdline_user_args():
        var path := ""
        for dir in DIRS:
            if ResourceLoader.exists(dir + room_name + ".tscn"):
                path = dir + room_name + ".tscn"
        if path == "":
            print("no existe la sala ", room_name)
            continue
        var plan: Array = await _plan_room(path)
        plans[room_name] = plan
        var file := FileAccess.open(OUT, FileAccess.WRITE)
        file.store_string(JSON.stringify(plans, "  "))
        file.close()
    quit()


var _level_high := false
## Dirección común de la sala en modo estable (Vector2.ZERO = reparto normal).
var _stable_dir := Vector2.ZERO
var _stable_main := Vector2.ZERO
var _stable_alt := Vector2.ZERO
var _stable_min_height := STABLE_MIN_HEIGHT
var _stable_turn := STABLE_MAX_TURN
## Direcciones de los parches ya puestos: uno nuevo no puede girar más de 90° respecto de ellos (nada de rincones enfrentados).
var _patch_dirs: Array = []
## Picado máximo de la búsqueda en curso (los parches de rincón pueden mirar más desde arriba).
var _max_pitch := MAX_PITCH
var _reverse_patch := false
var _stable_min_pitch := STABLE_MIN_PITCH


func _plan_room(path: String) -> Array:
    var dirs: Array = STABLE_ROOMS.get(path.get_file().get_basename(), [Vector2.ZERO, Vector2.ZERO])
    _stable_main = (dirs[0] as Vector2).normalized()
    _stable_alt = (dirs[1] as Vector2).normalized()
    _stable_dir = _stable_main
    _stable_min_height = float(dirs[2]) if dirs.size() > 2 else STABLE_MIN_HEIGHT
    _stable_min_pitch = float(dirs[3]) if dirs.size() > 3 else STABLE_MIN_PITCH
    _reverse_patch = STABLE_REVERSE_PATCH_ROOMS.has(path.get_file().get_basename())
    GameState.set_flag("salinas:muerto")
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    for i in 4:
        await physics_frame
    Check.prepare_visual_blockers(room)
    for i in 2:
        await physics_frame
    var space := room.get_world_3d().direct_space_state
    _spawns = Check.spawn_positions(room)
    _doors = []
    for node in room.find_children("*", "Door", true, false):
        var door := node as Door
        if not door.target_room.is_empty() and not door.prompt.begins_with("VOLVER"):
            _doors.append(door.global_position)
    var all_points: Array = Check.reachable(Check.walkable_points(space, Check.SEARCH_BOUNDS, STEP), Check.spawn_positions(room), STEP)
    # Dos niveles: el piso (cámaras de abajo) y los pisos elevados con sus escaleras (cámaras de arriba, con prioridad).
    var low: Array = []
    var high: Array = []
    for p: Vector3 in all_points:
        if Check.ramp_points.has(p) or p.y >= 0.9:
            high.append(p)
        else:
            low.append(p)
    var started := Time.get_ticks_msec()
    var best_plan: Array = []
    for level in ["low", "high"]:
        var points: Array = low if level == "low" else high
        if points.size() < 6:
            continue
        _level_high = level == "high"
        var plan := _plan_level(path, space, points)
        var top := 0.0
        for p: Vector3 in points:
            top = maxf(top, p.y)
        for z: Dictionary in plan:
            if _level_high:
                z["name"] = "Hi" + String(z["name"]).substr(3)
                var lower := 1.75
                z["zone_center"] = [z["zone_center"][0], (lower + top + 2.3) * 0.5, z["zone_center"][2]]
                z["zone_size"] = [z["zone_size"][0], top + 2.3 - lower, z["zone_size"][2]]
                z["priority"] = 1
            else:
                z["zone_center"] = [z["zone_center"][0], 1.35, z["zone_center"][2]]
                z["zone_size"] = [z["zone_size"][0], 3.3, z["zone_size"][2]]
            best_plan.append(z)
        if _stable_main != Vector2.ZERO:
            best_plan.append_array(_corner_patches(space, points, plan, area_of(points)))
    print("%s: %d cámaras (%.0f s)" % [path.get_file().get_basename(), best_plan.size(), (Time.get_ticks_msec() - started) / 1000.0])
    room.free()
    await physics_frame
    return best_plan


func _plan_level(path: String, space: PhysicsDirectSpaceState3D, points: Array) -> Array:
    var area := _points_rect(points)
    var best_plan: Array = []
    var best_score := -1.0
    var stable := _stable_dir != Vector2.ZERO
    for layout: Array in (STABLE_LAYOUTS if stable else LAYOUTS):
        var plan := _plan_layout(space, points, area, layout[0], layout[1])
        var worst := 1.0
        var total := 0.0
        var all_count := 0
        for z: Dictionary in plan:
            worst = minf(worst, z["coverage"])
            total += z["coverage"] * z["points"]
            all_count += z["points"]
        var mean := total / maxf(all_count, 1)
        var score := mean - 0.02 * plan.size() + 0.03 * worst
        if stable:
            # Donde aparece Isabella al entrar tiene que verse bien: un reparto que la pierde ahí pierde puntaje.
            score -= 0.1 * _bad_spawns(space, plan)
        print("  %s %s %dx%d: %d cámaras, peor zona %.1f%%, media %.1f%%" % [path.get_file().get_basename(), "ALTO" if _level_high else "bajo", layout[0], layout[1], plan.size(), worst * 100.0, mean * 100.0])
        if score > best_score:
            best_score = score
            best_plan = plan
        # El nivel alto (pasarelas chicas) se conforma con menos: 12 cámaras para una pasarela no valen el peso del APK.
        var target_worst := STABLE_WORST if stable else (HIGH_WORST if _level_high else TARGET_WORST)
        var target_mean := STABLE_MEAN if stable else (HIGH_MEAN if _level_high else TARGET_MEAN)
        if worst >= target_worst and mean >= target_mean:
            best_plan = plan
            break
    return best_plan


var _spawns: Array = []
var _doors: Array = []


func _plan_layout(space: PhysicsDirectSpaceState3D, points: Array, area: Rect2, nx: int, nz: int) -> Array:
    var plan: Array = []
    var index := 1
    for iz in nz:
        for ix in nx:
            var cell := Rect2(area.position + Vector2(area.size.x * ix / nx, area.size.y * iz / nz), Vector2(area.size.x / nx, area.size.y / nz))
            var extended := cell.grow_individual(OVERLAP if ix > 0 else EDGE, OVERLAP if iz > 0 else EDGE, OVERLAP if ix < nx - 1 else EDGE, OVERLAP if iz < nz - 1 else EDGE)
            var inside: Array = []
            for p: Vector3 in points:
                # Borde incluido (igual que la zona real: Area3D y la auditoría).
                if p.x >= extended.position.x - 0.01 and p.x <= extended.end.x + 0.01 \
                        and p.z >= extended.position.y - 0.01 and p.z <= extended.end.y + 0.01:
                    inside.append(p)
            if inside.size() < 3:
                continue
            # Los puntos de aparición (donde llega Isabella al cambiar de sala) cuentan ×8.
            var weighted: Array = inside.duplicate()
            for s: Vector3 in _spawns:
                if s.x >= extended.position.x and s.x <= extended.end.x and s.z >= extended.position.y and s.z <= extended.end.y:
                    for k in 8:
                        weighted.append(s)
            # Puertas de avance cerca de esta zona: la cámara tiene que mostrarlas.
            var wanted: Array = []
            for d: Vector3 in _doors:
                if extended.grow(DOOR_RANGE).has_point(Vector2(d.x, d.z)) and (d.y >= 1.4) == _level_high:
                    wanted.append(d)
            _stable_dir = _stable_main
            var best := _best_camera(space, weighted, area, wanted)
            if _stable_alt != Vector2.ZERO and best["coverage"] < STABLE_WORST:
                _stable_dir = _stable_alt
                var alt := _best_camera(space, weighted, area, wanted)
                _stable_dir = _stable_main
                if alt["coverage"] > best["coverage"] + 0.05:
                    best = alt
            if _stable_main != Vector2.ZERO and best["coverage"] < 0.0:
                # Último recurso (el extremo de un pasillo, con el muro justo detrás): cualquier ángulo a 90° o menos de la
                # dirección de la sala. Sigue sin haber contraplano.
                _stable_turn = STABLE_LAST_TURN
                best = _best_camera(space, weighted, area, wanted)
                _stable_turn = STABLE_MAX_TURN
            # La búsqueda usa una muestra; el resultado se mide con todos los puntos.
            var pos := Vector3(best["cam_pos"][0], best["cam_pos"][1], best["cam_pos"][2])
            var tgt := Vector3(best["target"][0], best["target"][1], best["target"][2])
            var xf := Transform3D(Basis.looking_at(tgt - pos, Vector3.UP), pos)
            var good := 0
            for p: Vector3 in inside:
                if Check.problem(space, xf, best["fov"], p) == "":
                    good += 1
            best["coverage"] = float(good) / inside.size()
            best["name"] = "Cam%d" % index
            best["zone_center"] = [extended.get_center().x, 1.5, extended.get_center().y]
            best["zone_size"] = [extended.size.x, 3.0, extended.size.y]
            best["points"] = inside.size()
            plan.append(best)
            index += 1
    return plan


func _best_camera(space: PhysicsDirectSpaceState3D, points: Array, area: Rect2, wanted_doors: Array = []) -> Dictionary:
    var samples: Array = points
    if points.size() > MAX_SAMPLES:
        samples = []
        var stride := float(points.size()) / MAX_SAMPLES
        for i in MAX_SAMPLES:
            samples.append(points[int(i * stride)])
    var rect := _points_rect(points)
    var center := rect.get_center()
    var mean_y := 0.0
    for p: Vector3 in points:
        mean_y += p.y
    mean_y /= maxf(points.size(), 1)
    var target := Vector3(center.x, mean_y + 0.6, center.y)
    var region := area.grow(1.2)
    if _stable_dir != Vector2.ZERO:
        # La cámara se puede alejar hacia atrás (contra el muro opuesto) para que la zona entera quepa en cuadro desde arriba.
        var back := STABLE_BACK_ROOM
        region = region.grow_individual(back if _stable_dir.x > 0.5 else 0.0, back if _stable_dir.y > 0.5 else 0.0,
            back if _stable_dir.x < -0.5 else 0.0, back if _stable_dir.y < -0.5 else 0.0)
    var sphere := SphereShape3D.new()
    sphere.radius = 0.35
    var best := {"cam_pos": [0, 3, 0], "target": [target.x, target.y, target.z], "fov": 62.0, "coverage": -1.0}
    var candidates: Array = []
    var x := region.position.x
    while x <= region.end.x:
        var z := region.position.y
        while z <= region.end.y:
            var flat := Vector2(x, z).distance_to(center)
            if flat >= 2.2 and flat <= 16.0:
                for h: float in HEIGHTS:
                    var pos := Vector3(x, h, z)
                    var pitch := rad_to_deg(atan2(h - target.y, flat))
                    if pitch < 8.0 or pitch > _max_pitch:
                        continue
                    if _stable_dir != Vector2.ZERO:
                        var look := Vector2(target.x - x, target.z - z).normalized()
                        if h < _stable_min_height or pitch < _stable_min_pitch or pitch > maxf(STABLE_MAX_PITCH, _max_pitch) \
                                or absf(rad_to_deg(look.angle_to(_stable_dir))) > _stable_turn:
                            continue
                        var clash := false
                        for d: Vector2 in _patch_dirs:
                            if absf(rad_to_deg(look.angle_to(d))) > STABLE_LAST_TURN:
                                clash = true
                        if clash:
                            continue
                    if not _free_space(space, pos, sphere):
                        continue
                    var xf := Transform3D(Basis.looking_at(target - pos, Vector3.UP), pos)
                    for fov: float in FOVS:
                        var ok: Array = []
                        for p: Vector3 in samples:
                            if Check.frame_problem(xf, fov, p) == "":
                                ok.append(p)
                        var frame_cov := float(ok.size()) / samples.size()
                        var min_frame := STABLE_MIN_FRAME if _stable_dir != Vector2.ZERO else 0.9
                        if frame_cov < min_frame or frame_cov < best["coverage"] - 0.03:
                            continue
                        var good := 0
                        for p: Vector3 in ok:
                            if not Check.occluded(space, pos, p):
                                good += 1
                        var coverage := float(good) / samples.size()
                        # Prefiere ángulos de cine: picado de ~30°, FOV normal, cerca de un muro (no en
                        # medio de la sala) y ni muy lejos de Isabella.
                        var edge := minf(minf(x - area.position.x, area.end.x - x), minf(z - area.position.y, area.end.y - z))
                        var score := coverage - 0.012 * absf(pitch - PREFERRED_PITCH) / 15.0 - 0.01 * maxf(pitch - 58.0, 0.0) / 15.0 - 0.01 * (fov - 56.0) / 12.0 \
                            - 0.01 * clampf(flat - 8.0, 0.0, 8.0) / 8.0 - 0.012 * clampf(edge, 0.0, 3.5) / 3.5
                        for d: Vector3 in wanted_doors:
                            # La puerta y su letrero (flota a ~2,5 m) tienen que caber en cuadro y no estar tapados.
                            var seen := Check.frame_problem(xf, fov, d) == "" and Check.frame_problem(xf, fov, d + Vector3.UP * 1.3) == "" \
                                and not Check.occluded(space, pos, d)
                            score += DOOR_WEIGHT if seen else -DOOR_WEIGHT
                        var min_cov := STABLE_MIN_COVERAGE if _stable_dir != Vector2.ZERO else 0.8
                        if _max_pitch > MAX_PITCH:
                            min_cov = STABLE_PATCH_MIN_COVERAGE
                        if coverage >= min_cov:
                            candidates.append([score, pos, fov, coverage])
            z += CELL
        x += CELL
    # La mejor que además no ve el vacío (ningún rayo sin choque al borde de la sala).
    candidates.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
    for i in mini(candidates.size(), 900):
        var c: Array = candidates[i]
        var xf := Transform3D(Basis.looking_at(target - c[1], Vector3.UP), c[1])
        if Check.void_rays(space, xf, c[2], FAR) == 0 and Check.near_rays(space, xf, c[2]) <= Check.MAX_NEAR_RAYS:
            var pos: Vector3 = c[1]
            return {"cam_pos": [pos.x, pos.y, pos.z], "target": [target.x, target.y, target.z], "fov": c[2], "coverage": c[3]}
    # Ninguna cumple todo: la menos mala sin vacío, y si no, la mejor a secas.
    for relaxed in [1, 2]:
        for i in mini(candidates.size(), 400):
            var c: Array = candidates[i]
            var xf := Transform3D(Basis.looking_at(target - c[1], Vector3.UP), c[1])
            if relaxed == 2 or Check.void_rays(space, xf, c[2], FAR) == 0:
                var pos: Vector3 = c[1]
                return {"cam_pos": [pos.x, pos.y, pos.z], "target": [target.x, target.y, target.z], "fov": c[2], "coverage": c[3]}
    return best


## ¿La cámara cabe en ese lugar (no dentro de un muro ni pegada al cielo)?
func _free_space(space: PhysicsDirectSpaceState3D, pos: Vector3, sphere: SphereShape3D) -> bool:
    var s := PhysicsShapeQueryParameters3D.new()
    s.shape = sphere
    s.transform = Transform3D(Basis.IDENTITY, pos)
    s.collision_mask = Check.SIGHT_MASK
    if not space.intersect_shape(s, 1).is_empty():
        return false
    var up := PhysicsRayQueryParameters3D.create(pos, pos + Vector3.UP * 0.3)
    up.collision_mask = Check.SIGHT_MASK
    return space.intersect_ray(up).is_empty()


func area_of(points: Array) -> Rect2:
    return _points_rect(points)


## ¿Se ve bien Isabella en p? Igual que tools/audit_cameras.gd: mandan las zonas de mayor prioridad que contienen el punto
## y todas tienen que verla bien.
func _point_ok(space: PhysicsDirectSpaceState3D, plan: Array, p: Vector3) -> bool:
    var top := -999
    var inside: Array = []
    for z: Dictionary in plan:
        var c: Array = z["zone_center"]
        var sz: Array = z["zone_size"]
        if absf(p.x - c[0]) <= sz[0] * 0.5 and absf(p.z - c[2]) <= sz[2] * 0.5:
            inside.append(z)
            top = maxi(top, int(z.get("priority", 0)))
    if inside.is_empty():
        return true
    for z: Dictionary in inside:
        if int(z.get("priority", 0)) != top:
            continue
        var pos := Vector3(z["cam_pos"][0], z["cam_pos"][1], z["cam_pos"][2])
        var tgt := Vector3(z["target"][0], z["target"][1], z["target"][2])
        if Check.problem(space, Transform3D(Basis.looking_at(tgt - pos, Vector3.UP), pos), z["fov"], p) != "":
            return false
    return true


## Rincones sin salida (el muro justo detrás de la dirección común): donde las cámaras del reparto pierden a Isabella se pone
## una zona chica con más prioridad y su propia cámara, a 90° o menos de la dirección de la sala. Se queda solo si la ve mejor.
func _corner_patches(space: PhysicsDirectSpaceState3D, points: Array, plan: Array, area: Rect2) -> Array:
    var patches: Array = []
    _patch_dirs = []
    var base_priority := 1 if _level_high else 0
    var index := plan.size() + 1
    for round in STABLE_MAX_PATCHES:
        var all_zones := plan + patches
        var bad: Array = []
        for p: Vector3 in points:
            if not _point_ok(space, all_zones, p):
                bad.append(p)
        if bad.size() < STABLE_PATCH_MIN_POINTS:
            break
        # El grupo más grande de puntos malos vecinos.
        var cluster := _largest_cluster(bad)
        if cluster.size() < STABLE_PATCH_MIN_POINTS:
            break
        var box := _points_rect(cluster).grow(STABLE_PATCH_MARGIN)
        var inside: Array = []
        for p: Vector3 in points:
            if box.has_point(Vector2(p.x, p.z)) or Vector2(p.x, p.z).distance_to(box.get_center()) < 0.01:
                inside.append(p)
        _stable_turn = 180.0 if _reverse_patch else STABLE_LAST_TURN
        _max_pitch = STABLE_PATCH_MAX_PITCH
        var cam := _best_camera(space, inside, area)
        _stable_turn = STABLE_MAX_TURN
        _max_pitch = MAX_PITCH
        if cam["coverage"] < 0.0:
            print("  rincón: %d puntos malos sin cámara posible" % cluster.size())
            break
        var level_zone: Dictionary = plan[0]
        cam["name"] = ("Hi%d" if _level_high else "Cam%d") % index
        cam["zone_center"] = [box.get_center().x, level_zone["zone_center"][1], box.get_center().y]
        cam["zone_size"] = [box.size.x, level_zone["zone_size"][1], box.size.y]
        cam["priority"] = base_priority + 2
        cam["points"] = inside.size()
        var good := 0
        var bad_before := 0
        var pos := Vector3(cam["cam_pos"][0], cam["cam_pos"][1], cam["cam_pos"][2])
        var tgt := Vector3(cam["target"][0], cam["target"][1], cam["target"][2])
        var xf := Transform3D(Basis.looking_at(tgt - pos, Vector3.UP), pos)
        for p: Vector3 in inside:
            if Check.problem(space, xf, cam["fov"], p) == "":
                good += 1
            if not _point_ok(space, all_zones, p):
                bad_before += 1
        cam["coverage"] = float(good) / maxf(inside.size(), 1)
        var bad_after := inside.size() - good
        print("  rincón %s: %d puntos, malos %d -> %d" % [cam["name"], inside.size(), bad_before, bad_after])
        if bad_after >= bad_before:
            break
        patches.append(cam)
        _patch_dirs.append(Vector2(tgt.x - pos.x, tgt.z - pos.z).normalized())
        index += 1
    _patch_dirs = []
    return patches


func _largest_cluster(pts: Array) -> Array:
    var left := pts.duplicate()
    var best: Array = []
    while not left.is_empty():
        var group: Array = [left.pop_back()]
        var i := 0
        while i < group.size():
            var a: Vector3 = group[i]
            var j := left.size() - 1
            while j >= 0:
                var b: Vector3 = left[j]
                if Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z)) <= 0.6:
                    group.append(b)
                    left.remove_at(j)
                j -= 1
            i += 1
        if group.size() > best.size():
            best = group
    return best


## Cuántos puntos de aparición no se ven bien desde la cámara de alguna zona que los contenga.
func _bad_spawns(space: PhysicsDirectSpaceState3D, plan: Array) -> int:
    var bad := 0
    for sp: Vector3 in _spawns:
        if (sp.y >= 0.9) != _level_high:
            continue
        var seen := false
        var inside := false
        for z: Dictionary in plan:
            var c: Array = z["zone_center"]
            var sz: Array = z["zone_size"]
            if absf(sp.x - c[0]) > sz[0] * 0.5 or absf(sp.z - c[2]) > sz[2] * 0.5:
                continue
            inside = true
            var pos := Vector3(z["cam_pos"][0], z["cam_pos"][1], z["cam_pos"][2])
            var tgt := Vector3(z["target"][0], z["target"][1], z["target"][2])
            if Check.problem(space, Transform3D(Basis.looking_at(tgt - pos, Vector3.UP), pos), z["fov"], sp) == "":
                seen = true
        if inside and not seen:
            bad += 1
    return bad


func _points_rect(points: Array) -> Rect2:
    var rect := Rect2(Vector2(points[0].x, points[0].z), Vector2.ZERO)
    for p: Vector3 in points:
        rect = rect.expand(Vector2(p.x, p.z))
    return rect


func _zone_bounds(zones: Array) -> AABB:
    var box := AABB()
    var first := true
    for zone: CameraZone in zones:
        var shape := zone.get_node("Zone") as CollisionShape3D
        var size := (shape.shape as BoxShape3D).size
        var aabb := AABB(shape.global_position - size * 0.5, size)
        box = aabb if first else box.merge(aabb)
        first = false
    return box
