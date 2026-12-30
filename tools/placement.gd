class_name Placement
extends RefCounted
## Mide dónde y de qué tamaño está cada objeto de una sala (cajas orientadas de sus mallas, ya instanciadas en Godot).
## Lo usan tests/placement_test.gd (frena el APK) y tools/audit_placement.gd (tabla para revisar a mano). Reglas en docs/ESTANDAR_DETALLE.md.

## Grupos que son la obra gruesa: de aquí cuelga o se apoya todo lo demás.
const STRUCTURE := ["Ground", "Walls", "Shell", "Canopy", "Partitions", "Balcony", "Stairs", "Trains", "TunnelMouthBlock", "EastMouthBlock",
    "NorthWestBlock", "WestMouthBlock", "MidZone"]
const SKIP := ["Cameras", "Spawns", "Lights", "EdgeBlocker", "Enemies"]
const TOUCH := 0.035      ## m: más que esto ya se ve separado


## Cada objeto: {name, path, type, group, structure, node, boxes: [[Transform3D, AABB]], box: AABB del mundo, size: medida propia ya escalada, scale}
static func measure(room: Node3D) -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    for child in room.get_children():
        if child is Node3D and not String(child.name) in SKIP:
            _walk(child as Node3D, String(child.name), room, out)
    return out


static func _walk(node: Node3D, group: String, room: Node3D, out: Array[Dictionary]) -> void:
    if not node.visible:
        return
    var type := ""
    if node.scene_file_path != "":
        type = node.scene_file_path.get_file().get_basename()
    elif node is KitBlock:
        type = "block"
    elif node is MeshInstance3D:
        type = "mesh"
    elif node.get_script() != null:
        type = "@" + (node.get_script() as Script).resource_path.get_file().get_basename()
    if type == "":
        for child in node.get_children():
            if child is Node3D:
                _walk(child as Node3D, group, room, out)
        return
    var boxes: Array = []
    _boxes(node, boxes)
    if boxes.is_empty():
        return
    var world := AABB()
    var local := AABB()
    var inverse := node.global_transform.affine_inverse()
    for i in boxes.size():
        var xf: Transform3D = boxes[i][0]
        var bb: AABB = boxes[i][1]
        world = xf * bb if i == 0 else world.merge(xf * bb)
        local = (inverse * xf) * bb if i == 0 else local.merge((inverse * xf) * bb)
    var scale := node.global_transform.basis.get_scale()
    out.append({"name": String(node.name), "path": String(room.get_path_to(node)), "type": type, "group": group, "node": node, "boxes": boxes,
        "structure": group in STRUCTURE and type in ["block", "mesh", "@rail_track", "tunnel_portal_dark", "tunnel_portal_red"], "box": world,
        "size": local.size * scale, "scale": scale})


static func _boxes(node: Node, boxes: Array) -> void:
    if node is Node3D and not (node as Node3D).visible:
        return
    if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
        boxes.append([(node as MeshInstance3D).global_transform, (node as MeshInstance3D).get_aabb()])
    for child in node.get_children(true):
        _boxes(child, boxes)


## Separación (m) entre dos cajas orientadas; negativa = cuánto se meten una en la otra.
static func gap(a: Array, b: Array) -> float:
    var ta: Transform3D = a[0]; var tb: Transform3D = b[0]
    var ba: AABB = a[1]; var bb: AABB = b[1]
    var d := tb * bb.get_center() - ta * ba.get_center()
    var ha := [ta.basis.x * ba.size.x * 0.5, ta.basis.y * ba.size.y * 0.5, ta.basis.z * ba.size.z * 0.5]
    var hb := [tb.basis.x * bb.size.x * 0.5, tb.basis.y * bb.size.y * 0.5, tb.basis.z * bb.size.z * 0.5]
    var axes: Array[Vector3] = [ta.basis.x, ta.basis.y, ta.basis.z, tb.basis.x, tb.basis.y, tb.basis.z]
    for i in 3:
        for j in 3:
            axes.append((axes[i] as Vector3).cross(axes[3 + j]))
    var best := -INF
    for axis in axes:
        if axis.length_squared() < 1e-8:
            continue
        var n := axis.normalized()
        var r := 0.0
        for v: Vector3 in ha:
            r += absf(v.dot(n))
        for v: Vector3 in hb:
            r += absf(v.dot(n))
        best = maxf(best, absf(d.dot(n)) - r)
    return best


## Separación mínima entre dos objetos (mira solo pares de cajas cercanas).
static func object_gap(a: Dictionary, b: Dictionary, reach: float = 0.3) -> float:
    if not (a.box as AABB).grow(reach).intersects(b.box):
        return reach
    var best := reach
    for ba: Array in a.boxes:
        var wa := ((ba[0] as Transform3D) * (ba[1] as AABB)).grow(reach)
        for bb: Array in b.boxes:
            if wa.intersects((bb[0] as Transform3D) * (bb[1] as AABB)):
                best = minf(best, gap(ba, bb))
    return best


## Distancia hacia abajo desde la base del objeto hasta lo que tenga debajo (0 = apoyado, INF = nada debajo).
static func drop(o: Dictionary, all: Array[Dictionary]) -> float:
    var base: float = (o.box as AABB).position.y
    var foot := (o.box as AABB)
    var best := INF
    for other in all:
        if other.node == o.node:
            continue
        for bb: Array in other.boxes:
            var w: AABB = (bb[0] as Transform3D) * (bb[1] as AABB)
            var top := w.end.y
            if top > base + 0.12:
                continue
            if foot.position.x < w.end.x and foot.end.x > w.position.x and foot.position.z < w.end.z and foot.end.z > w.position.z:
                best = minf(best, base - top)
    return best


## Marca como sostenido todo lo que toca la obra gruesa, directo o a través de otro objeto sostenido.
static func floating(all: Array[Dictionary]) -> Array[Dictionary]:
    var held := {}
    var queue: Array[Dictionary] = []
    for o in all:
        if o.structure:
            held[o.path] = true
            queue.append(o)
    while not queue.is_empty():
        var from: Dictionary = queue.pop_back()
        for o in all:
            if not held.has(o.path) and object_gap(from, o, 0.06) <= TOUCH:
                held[o.path] = true
                queue.append(o)
    return all.filter(func(o: Dictionary) -> bool: return not held.has(o.path))


# ------------------------------------------------------------------ Reglas
const STATION := ["platform", "south_platform", "waiting_room", "ticket_office", "cabina_senales", "oficina_jefe", "banos", "service_corridor", "sala_maquinas", "storeroom"]
const TRACKS := ["track_north", "derailed_train", "convoy_side", "wagon_interior", "underpass", "switch_house", "sala_locomotora", "galpon_carga", "pasarela_convoy", "cuarto_drenaje", "vagon_reventado"]

## Qué es cada objeto: dónde va sujeto, cuánto mide de verdad (ancho, alto, fondo en metros) y en qué salas tiene sentido.
## Un objeto que no está aquí no pasa: primero se decide su medida real y su lugar.
## Sujeción: "piso", "piso_muro" (en el piso y de espaldas a un muro), "muro", "techo", "encima" (sobre un mueble o el piso), "libre".
const CATALOG := {
    "thermos": ["encima", Vector3(0.1, 0.25, 0.1), ["sala_locomotora"]],
    "tin_cup": ["encima", Vector3(0.1, 0.075, 0.08), ["sala_locomotora"]],
    "bench": ["piso", Vector3(1.6, 1.0, 0.47), ["waiting_room"]],
    "park_bench": ["piso", Vector3(1.6, 0.88, 0.51), ["platform", "south_platform"]],
    "seat_row": ["piso_muro", Vector3(1.5, 0.87, 0.5), ["waiting_room"]],
    "seat_pair": ["piso", Vector3(1.64, 1.25, 0.95), ["wagon_interior"]],
    "conductor_seat": ["muro", Vector3(0.5, 0.93, 0.44), ["wagon_interior"]],
    "office_chair": ["piso", Vector3(0.57, 1.04, 0.6), ["ticket_office", "cabina_senales", "oficina_jefe"]],
    "cot": ["piso", Vector3(0.86, 0.65, 2.0), ["switch_house"]],
    "office_desk": ["piso_muro", Vector3(1.5, 1.14, 0.75), ["cabina_senales", "oficina_jefe", "ticket_office"]],
    "typewriter_desk": ["piso_muro", Vector3(1.0, 1.12, 0.6), ["waiting_room", "switch_house"]],
    "filing_cabinet": ["piso_muro", Vector3(0.46, 1.3, 0.9), ["ticket_office", "cabina_senales", "oficina_jefe"]],
    "shelf_unit": ["piso_muro", Vector3(1.2, 2.0, 0.46), ["cabina_senales", "sala_maquinas", "storeroom", "galpon_carga"]],
    "workbench": ["piso_muro", Vector3(1.8, 1.13, 0.75), ["cabina_senales", "sala_maquinas"]],
    "vending_machine": ["piso_muro", Vector3(0.9, 1.9, 0.72), ["waiting_room", "platform"]],
    "washbasin": ["piso_muro", Vector3(0.56, 0.96, 0.44), ["banos"]],
    "toilet": ["piso_muro", Vector3(0.4, 0.84, 0.59), ["banos"]],
    "shoes": ["encima", Vector3(0.32, 0.11, 0.29), ["banos"]],
    "mirror": ["muro", Vector3(0.64, 0.84, 0.024), ["banos"]],
    "mirror_broken": ["muro", Vector3(0.68, 0.94, 0.024), ["banos"]],
    "mop_bucket": ["piso", Vector3(0.31, 1.55, 0.37), ["banos", "service_corridor"]],
    "junction_box": ["muro", Vector3(0.6, 1.4, 0.44), ["service_corridor", "sala_maquinas"]],
    "bag_bolso": ["piso", Vector3(0.56, 0.3, 0.28), ["platform", "waiting_room", "south_platform", "sala_maquinas", "cabina_senales", "storeroom", "wagon_interior"]],
    "bag_mochila": ["piso", Vector3(0.31, 0.47, 0.27), ["track_north", "sala_locomotora", "convoy_side", "galpon_carga", "pasarela_convoy", "underpass"]],
    "suitcase": ["piso", Vector3(0.69, 0.21, 0.5), ["derailed_train"]],
    "crate": ["piso", Vector3(0.9, 0.9, 0.9), ["platform", "storeroom", "galpon_carga"]],
    "sack_pallet": ["piso", Vector3(1.27, 0.6, 1.0), ["storeroom", "galpon_carga"]],
    "coat_bottle": ["encima", Vector3(1.03, 0.16, 1.06), ["storeroom"]],
    "oil_barrel": ["piso", Vector3(0.62, 0.92, 0.62), ["sala_maquinas", "storeroom", "sala_locomotora", "galpon_carga"]],
    "cable_drum": ["piso", Vector3(0.82, 0.84, 0.64), ["sala_maquinas", "storeroom"]],
    "ladder": ["piso", Vector3(0.49, 2.07, 0.46), ["sala_maquinas", "storeroom", "derailed_train"]],
    "fuel_tank": ["piso_muro", Vector3(2.68, 1.67, 1.4), ["sala_locomotora"]],
    "drain_pump": ["piso_muro", Vector3(1.11, 2.95, 0.6), ["cuarto_drenaje"]],
    "drain_grate": ["piso", Vector3(1.0, 0.02, 0.39), ["cuarto_drenaje"]],
    "wall_pipe": ["muro", Vector3(3.0, 0.21, 0.21), ["cuarto_drenaje", "banos", "sala_maquinas"]],
    "lever_frame": ["piso_muro", Vector3(3.4, 1.6, 0.67), ["switch_house"]],
    "track_diagram": ["muro", Vector3(3.0, 0.72, 0.07), ["cabina_senales", "switch_house"]],
    "luggage": ["encima", Vector3(1.28, 0.72, 0.89), ["waiting_room", "south_platform", "platform"]],
    "luggage_cart": ["piso", Vector3(2.01, 1.11, 1.01), ["south_platform", "platform"]],
    "extinguisher": ["muro", Vector3(0.2, 0.57, 0.17), ["waiting_room", "ticket_office", "cabina_senales", "sala_maquinas", "service_corridor", "south_platform",
        "storeroom", "galpon_carga", "sala_locomotora", "switch_house"]],
    "notice_board": ["muro", Vector3(1.3, 0.9, 0.09), ["ticket_office", "cabina_senales", "waiting_room"]],
    "travel_poster": ["muro", Vector3(0.92, 1.32, 0.04), ["platform", "south_platform", "ticket_office", "waiting_room", "oficina_jefe"]],
    "wall_calendar": ["muro", Vector3(0.42, 0.63, 0.02), ["ticket_office", "oficina_jefe"]],
    "wall_clock": ["muro", Vector3(0.44, 0.44, 0.06), ["platform", "waiting_room"]],
    "wall_lantern": ["muro", Vector3(0.16, 0.34, 0.42), ["platform", "south_platform", "cabina_senales"]],
    "window_arch": ["muro", Vector3(1.32, 1.32, 0.08), ["platform"]],
    "departure_board": ["muro", Vector3(1.9, 1.02, 0.06), ["waiting_room"]],
    "tv_crt": ["muro", Vector3(0.8, 1.38, 0.62), ["waiting_room"]],
    "tv_screen": ["libre", Vector3(0.61, 0.48, 0.08), ["waiting_room"]],
    "hanging_lamp": ["techo", Vector3(0.44, 0.78, 0.44), ["banos", "sala_maquinas", "cabina_senales"]],
    "sodium_lamp": ["techo", Vector3(0.5, 0.7, 0.5), ["platform", "south_platform", "waiting_room"]],
    "station_sign": ["techo", Vector3(2.2, 0.5, 0.07), ["platform", "south_platform"]],
    "crt_computer": ["encima", Vector3(0.44, 0.5, 0.61), ["ticket_office"]],
    "crt_computer_signals": ["encima", Vector3(0.44, 0.5, 0.61), ["cabina_senales"]],
    "ticket_printer": ["encima", Vector3(0.6, 0.26, 0.57), ["ticket_office"]],
    "desk_phone": ["encima", Vector3(0.3, 0.17, 0.24), ["ticket_office", "cabina_senales", "oficina_jefe"]],
    "desk_set": ["encima", Vector3(1.34, 0.46, 0.45), ["oficina_jefe"]],
    "field_radio": ["encima", Vector3(0.38, 0.57, 0.19), ["cabina_senales"]],
    "plant_pot": ["piso", Vector3(0.85, 1.38, 0.85), ["platform", "oficina_jefe", "waiting_room"]],
    "iron_column": ["piso", Vector3(0.42, 3.4, 1.85), ["platform", "south_platform"]],
    "ramp_gate": ["piso", Vector3(1.67, 2.3, 0.23), ["south_platform"]],
    "fire": ["piso", Vector3(1.23, 0.3, 1.13), ["track_north", "derailed_train", "convoy_side"]],
    "locomotive": ["libre", Vector3(12.3, 3.85, 3.1), ["derailed_train"]],
    "train_wagon": ["libre", Vector3(14.28, 3.85, 3.0), ["convoy_side"]],
    "train_wagon_half": ["libre", Vector3(7.78, 3.7, 3.0), ["derailed_train", "convoy_side"]],
    "train_wagon_half_wrecked": ["libre", Vector3(8.58, 3.84, 3.56), ["derailed_train", "track_north"]],
    "train_wagon_wrecked": ["libre", Vector3(15.08, 3.84, 3.56), ["derailed_train"]],
}
## Calcomanías y bocas de túnel: no son objetos, se pegan a la obra gruesa.
const NOT_OBJECTS := ["decal", "stain", "tunnel_portal_dark", "tunnel_portal_red"]

## Excepciones a propósito, con su motivo: "sala/ruta" -> reglas que se le perdonan.
const EXCEPTIONS := {
    "waiting_room/SouthDetails/Clock": ["medida"],                 # reloj grande de estación (0,75 m): es la pista de las 7:12 y se lee de lejos
    "waiting_room/Props/Television": ["choque"],                   # el cable del televisor entra al cielo a propósito
    "platform/Facade_Details/Poster": ["choque"],                  # el marco pisa 6 cm la moldura del zócalo; el fondo no se puede rehacer aquí
    "derailed_train/Interactables/WalkwayLadder": ["choque"],      # apoyada entre los fierros del tren volcado
    "track_north/Props/CrossWagon": ["choque"], "track_north/Props/FireEast": ["choque"],
    "track_north/Props/ServiceBulb": ["flota"],                    # 5 cm del muro, pintada en un fondo que no se puede rehacer aquí
    "waiting_room/TicketOffice/Tube": ["flota"],                   # tubo de luz dentro de la boletería, detrás del vidrio
}

## Piezas de modelos externos pintadas en los fondos (data/render_colliders): lado mayor real en metros [mínimo, máximo].
const PAINTED := {"street_lamp_01": [3.0, 5.0], "vintage_suitcase": [0.4, 1.4], "old_tyre": [0.5, 0.8], "boulder_01": [0.4, 2.5]}
const SIZE_TOLERANCE := 0.12
const SINK := 0.06        ## m que dos cosas pueden meterse una en otra sin que se note
## Se funden con el muro o son follaje: rozar no es un error.
const SOFT := ["window_arch", "plant_pot", "tv_screen"]
const DOOR_CLEAR := 0.45  ## m libres delante de una puerta


## Lista de fallas de una sala, en español y con la medida que lo prueba.
static func problems(id: String, room: Node3D) -> Array[String]:
    var all := measure(room)
    var out: Array[String] = []
    for o in floating(all):
        if not _forgiven(id, o, "flota") and not o.type in NOT_OBJECTS:
            out.append("%s/%s (%s) flota: no toca piso, muro ni otro objeto" % [id, o.path, o.type])
    var props: Array[Dictionary] = all.filter(func(o: Dictionary) -> bool: return _is_prop(o))
    for o in props:
        if not CATALOG.has(o.type):
            out.append("%s/%s: «%s» no está en el catálogo (falta decidir su medida real y en qué sala va)" % [id, o.path, o.type])
            continue
        var rule: Array = CATALOG[o.type]
        if not id in rule[2]:
            out.append("%s/%s: «%s» no corresponde a esta sala" % [id, o.path, o.type])
        if not _forgiven(id, o, "medida"):
            var size: Vector3 = o.size; var real: Vector3 = rule[1]
            for axis in 3:
                if absf(size[axis] - real[axis]) > maxf(real[axis] * SIZE_TOLERANCE, 0.03):
                    out.append("%s/%s: «%s» mide %.2f x %.2f x %.2f m y debería medir %.2f x %.2f x %.2f" % [id, o.path, o.type, size.x, size.y, size.z, real.x, real.y, real.z])
                    break
        if not _forgiven(id, o, "sujecion"):
            var issue := _mount_issue(o, rule[0], all)
            if issue != "":
                out.append("%s/%s: «%s» %s" % [id, o.path, o.type, issue])
    for i in props.size():
        for o in all:
            if o.node == props[i].node or (_is_prop(o) and all.find(o) < all.find(props[i])):
                continue
            if _forgiven(id, props[i], "choque") or _forgiven(id, o, "choque") or _large(props[i]) or _large(o) or o.type in NOT_OBJECTS or o.type.begins_with("@"):
                continue
            if props[i].type in SOFT or o.type in SOFT or (props[i].type == "wall_pipe" and o.type == "wall_pipe"):
                continue
            if _is_skirting(o):      # el zócalo y su moldura quedan detrás de los muebles
                continue
            var depth := -object_gap(props[i], o, 0.05)
            if depth > SINK:
                out.append("%s/%s («%s») se mete %d cm en %s" % [id, props[i].path, props[i].type, roundi(depth * 100.0), o.path])
    out.append_array(_blocked_doors(id, all))
    return out


## Modelos externos pintados en el fondo: solo los declarados, y de tamaño real.
static func painted_problems(id: String) -> Array[String]:
    var out: Array[String] = []
    var path := "res://data/render_colliders/%s.json" % id
    if not FileAccess.file_exists(path):
        return out
    for item: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
        var kind := String(item.n).rstrip("0123456789").trim_suffix("_")
        var side := 0.0
        for v: float in item.s:
            side = maxf(side, v)
        if not PAINTED.has(kind):
            out.append("%s: el fondo trae «%s», que no está declarado" % [id, item.n])
        elif side < PAINTED[kind][0] or side > PAINTED[kind][1]:
            out.append("%s: «%s» pintado en el fondo mide %.2f m" % [id, item.n, side])
    return out


static func _is_prop(o: Dictionary) -> bool:
    return not o.structure and not o.type in ["block", "mesh"] and not o.type.begins_with("@") and not o.type in NOT_OBJECTS \
        and (o.node as Node3D).scene_file_path.begins_with("res://levels/kit/props/")


static func _is_skirting(o: Dictionary) -> bool:
    var n := String(o.name)
    return n.begins_with("Dado") or n.begins_with("Wainscot") or (n.begins_with("Base") and o.group == "Detail")


static func _large(o: Dictionary) -> bool:
    return CATALOG.has(o.type) and CATALOG[o.type][0] == "libre"


static func _forgiven(id: String, o: Dictionary, rule: String) -> bool:
    return rule in EXCEPTIONS.get("%s/%s" % [id, o.path], [])


static func _mount_issue(o: Dictionary, mount: String, all: Array[Dictionary]) -> String:
    var fall := drop(o, all)
    match mount:
        "piso", "piso_muro", "encima":
            if fall > 0.04:
                return "queda a %s de lo que tiene debajo" % ("mucha distancia" if fall == INF else "%d cm" % roundi(fall * 100.0))
            if mount == "piso_muro":
                return _back_issue(o, all)
        "muro":
            var near := 1.0
            for s in all:
                if s.node != o.node and (s.structure or s.type == "block") and (s.box as AABB).size.y > 1.0:
                    near = minf(near, object_gap(o, s, 1.0))
            if near > TOUCH:
                return "va en un muro y está a %d cm" % roundi(near * 100.0)
        "techo":
            var top := (o.box as AABB).end.y
            var best := INF
            for s in all:
                if s.node != o.node and s.type in ["block", "mesh"]:
                    var b: AABB = s.box
                    if b.position.y > top - 0.3 and b.grow(0.05).intersects((o.box as AABB).grow(0.4)):
                        best = minf(best, b.position.y - top)
            if best > 0.12:
                return "va colgado del techo y le faltan %s" % ("varios metros" if best == INF else "%d cm" % roundi(best * 100.0))
    return ""


## De espaldas a un muro y mirando a la sala: un estante en medio del paso o al revés no pasa.
static func _back_issue(o: Dictionary, all: Array[Dictionary]) -> String:
    var node := o.node as Node3D
    var back := -node.global_transform.basis.z.normalized()
    var c := (o.box as AABB).get_center()
    var half: float = absf(back.x) * (o.box as AABB).size.x * 0.5 + absf(back.z) * (o.box as AABB).size.z * 0.5
    var behind := INF
    for s in all:
        if s.structure and (s.box as AABB).size.y > 0.8:
            var hit: Variant = (s.box as AABB).intersects_segment(c, c + back * 3.0)
            if hit != null:
                behind = minf(behind, c.distance_to(hit) - half)
    if behind > 0.2:
        return "tiene la espalda a %s del muro (o está al revés)" % ("más de 2 m" if behind == INF else "%d cm" % roundi(behind * 100.0))
    return ""


## Nada de más de 40 cm de alto delante de una hoja de puerta.
static func _blocked_doors(id: String, all: Array[Dictionary]) -> Array[String]:
    var out: Array[String] = []
    for door in all:
        if door.group != "Doors" or not String(door.name).ends_with("Panel"):
            continue
        var zone: AABB = door.box
        var thin := 0 if zone.size.x < zone.size.z else 2
        zone.position[thin] -= DOOR_CLEAR
        zone.size[thin] += DOOR_CLEAR * 2.0
        zone.position.y += 0.3
        zone.size.y = 1.2
        var side := 2 - thin
        zone.position[side] += 0.12       # el canto del marco puede rozar un mueble
        zone.size[side] -= 0.24
        for o in all:
            if o.structure or o.group in ["Doors", "Detail", "Interactables", "Decals"] or o.type in NOT_OBJECTS or (o.box as AABB).end.y < 0.4:
                continue
            for b: Array in o.boxes:
                if zone.intersects((b[0] as Transform3D) * (b[1] as AABB)):
                    out.append("%s/%s tapa la puerta %s" % [id, o.path, door.name])
                    break
    return out
