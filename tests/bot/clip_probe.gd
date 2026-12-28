extends Node
## Mira los cuerpos mientras se juega (pedido de Chris, 27-12-2026: «los personajes pisan los rieles y los atraviesan, o atraviesan una
## pared con la mitad del cuerpo»). Cada cuarto de segundo de juego toma las articulaciones de cada cuerpo con huesos (Isabella, Leo,
## infectados, Skull, la gente de las escenas) y avisa si una quedó dentro de algo que se dibuja: muro, riel, durmiente, mueble, puerta,
## suelo. Lo dibujado se copia como malla cerrada en una capa física propia (la 20), que nadie más mira: el juego no cambia.
## Además, con FOTOS=<carpeta> (y pantalla, xvfb), saca una foto en cada cámara nueva y cada pocos segundos de cada escena.

const LAYER := 1 << 19
const EVERY := 15                       # cuadros de física entre una mirada y la siguiente (60 por segundo)
const DIRS := [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
## Qué tan adentro tiene que quedar la articulación (metros) para contarlo. Las manos y los pies tienen piel alrededor: con 3 cm la piel
## ya pasó de lado a lado del riel o del muro.
const DEPTH := {"default": 0.06, "hand": 0.03, "foot": 0.03, "toe": 0.03}
## Lo que dura menos de 2 s de juego (8 miradas) no se cuenta como falla: cambia de una partida a otra y no se alcanza a ver.
## Con CHOQUES_TODO=1 se listan también los de un instante.
var MIN_TIMES := 2 if OS.get_environment("CHOQUES_TODO") != "" else 8
## En el piso los dedos se doblan al pisar y la cámara queda lejos: ahí recién cuenta desde 7 cm (el pie entero bajo el piso).
const FLOOR_DEPTH := 0.07
const FLOORS := ["floor", "ground", "slab", "walkway", "piso", "suelo"]
## Efectos que se dibujan pero no son cosas (sangre que salta, polvo, humo): no son obstáculo.
const EFFECTS := ["spray", "blood", "sangre", "dust", "polvo", "smoke", "humo", "flame", "llama", "splat", "shadow", "sombra", "glow", "decal"]
const BONES := ["hip", "pelvis", "spine", "chest", "neck", "head", "shoulder", "arm", "elbow", "hand", "wrist", "leg", "thigh", "knee",
    "calf", "shin", "foot", "ankle", "toe"]
const SKIP_BONES := ["end", "twist", "finger", "thumb", "index", "middle", "ring", "pinky", "eye", "jaw", "tongue", "teeth", "hair",
    "whisker", "bigote", "tail", "cola", "ear", "oreja", "ik", "pole", "root", "prop", "weapon", "arma"]
## Grupos que son cuerpos o cosas que van con ellos (no se cuentan como obstáculo).
const ACTOR_GROUPS := ["player", "enemies", "companion", "leo", "stalker"]

## room, actor, parte, objeto -> {primero, veces, hondo, donde}
var findings := {}
var photos := 0
var _frame := 0
var _room: Node = null
var _world: Node3D = null
var _pairs: Array = []                  # [geometría, cuerpo de prueba]
var _photo_dir := ""
var _seen_cams := {}
var _last_reel_shot := -10.0
var _clock := 0.0
var _clip_skip: Array = []
var _reels: Array[Node] = []
var _queue: Array[String] = []
var _start := {}
var _movers := {}


func _ready() -> void:
    _photo_dir = OS.get_environment("FOTOS")
    if _photo_dir != "":
        DirAccess.make_dir_recursive_absolute(_photo_dir)
        RenderingServer.render_loop_enabled = false   # solo se dibuja para las fotos: así la partida sigue rápida
        get_tree().node_added.connect(_on_node_added)
    process_physics_priority = 1000
    var allow := "res://tests/bot/clip_allow.json"
    if FileAccess.file_exists(allow):
        _clip_skip = JSON.parse_string(FileAccess.get_file_as_string(allow))


func _physics_process(delta: float) -> void:
    _clock += delta
    _frame += 1
    if _frame % EVERY != 0:
        return
    var room := _current_room()
    if room == null:
        return
    if room != _room or not is_instance_valid(_world):
        _build(room)
        return   # las copias recién puestas recién cuentan para los rayos después del próximo paso de física
    _sync()
    _look(room)
    if _photo_dir != "":
        _maybe_photo(room)


func _current_room() -> Node3D:
    var scene := get_tree().current_scene
    if scene == null or not ("room" in scene):
        return null
    var room = scene.get("room")
    return room if room is Node3D and is_instance_valid(room) and (room as Node).is_inside_tree() else null


## Copia lo dibujado de la sala como mallas cerradas en la capa 20.
func _build(room: Node3D) -> void:
    _room = room
    _pairs.clear()
    _world = Node3D.new()
    _world.name = "ClipProbeWorld"
    room.add_child(_world)
    for node: Node in room.find_children("*", "GeometryInstance3D", true, false):
        if _is_actor(node) or _is_effect(node):
            continue
        if node is MeshInstance3D:
            var mi := node as MeshInstance3D
            if mi.mesh == null or mi.skin != null or mi.mesh.get_surface_count() == 0:
                continue
            _add_shape(mi, mi.mesh, Transform3D.IDENTITY)
        elif node is MultiMeshInstance3D:
            var mm := (node as MultiMeshInstance3D).multimesh
            if mm == null or mm.mesh == null or mm.instance_count > 400:
                continue
            for i in mm.instance_count:
                _add_shape(node, mm.mesh, mm.get_instance_transform(i))


func _add_shape(owner_node: GeometryInstance3D, mesh: Mesh, local: Transform3D) -> void:
    var aabb := mesh.get_aabb()
    # Planos sin grosor (sombras, manchas, letreros): no encierran nada.
    if aabb.size.x < 0.004 or aabb.size.y < 0.004 or aabb.size.z < 0.004:
        return
    var faces := mesh.get_faces()
    if faces.size() < 12:
        return
    var shape := ConcavePolygonShape3D.new()
    shape.set_faces(faces)
    shape.backface_collision = true
    var body := StaticBody3D.new()
    body.collision_layer = LAYER
    body.collision_mask = 0
    var cs := CollisionShape3D.new()
    cs.shape = shape
    body.add_child(cs)
    body.set_meta("geo", owner_node)
    body.set_meta("local", local)
    body.set_meta("faces", faces)
    _world.add_child(body)
    body.global_transform = owner_node.global_transform * local
    _pairs.append([owner_node, body, local])


## Las puertas que se abren y lo que mueven las escenas: la copia sigue al original.
func _sync() -> void:
    for pair: Array in _pairs:
        var geo = pair[0]
        var body := pair[1] as StaticBody3D
        if not is_instance_valid(geo):
            body.collision_layer = 0
            continue
        var want: Transform3D = (geo as Node3D).global_transform * (pair[2] as Transform3D)
        if not body.global_transform.is_equal_approx(want):
            body.global_transform = want
        body.collision_layer = LAYER if (geo as Node3D).is_visible_in_tree() else 0


func _is_effect(node: Node) -> bool:
    var path := str(_room.get_path_to(node)).to_lower()
    for word: String in EFFECTS:
        if word in path:
            return true
    return false


func _is_actor(node: Node) -> bool:
    var at := node
    while at != null and at != _room:
        if at is Skeleton3D or at is CharacterBody3D or at is RigidBody3D or at is BoneAttachment3D:
            return true
        for group: String in ACTOR_GROUPS:
            if at.is_in_group(group):
                return true
        if at.name in ["Enemies", "Corpses", "Troupe", "Cast", "Live"]:
            return true
        at = at.get_parent()
    return false


func _look(room: Node3D) -> void:
    var space := room.get_world_3d().direct_space_state
    var scene: Node = get_tree().current_scene if get_tree().current_scene != null else room
    for skeleton: Node in scene.find_children("*", "Skeleton3D", true, false):
        var sk := skeleton as Skeleton3D
        if not sk.is_visible_in_tree():
            continue
        var actor := _actor_name(sk)
        var mover := _moved(sk)
        for bone in sk.get_bone_count():
            var part := _part(sk.get_bone_name(bone))
            if part == "":
                continue
            # Un milímetro de corrimiento: una articulación justo sobre la cara de un piso no cuenta como adentro.
            var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(bone).origin + Vector3(0.0007, 0.0011, 0.0009)
            var hit := _inside(space, at)
            if hit.is_empty():
                continue
            var depth: float = hit["depth"]
            var need: float = DEPTH.get(_kind(part), DEPTH["default"])
            if _is_floor(hit["what"]):
                # En el piso lo que importa es cuánto quedó bajo la cara de arriba; sin rayo hacia arriba no está bajo el piso.
                depth = hit["up"]
                if _kind(part) in ["foot", "toe"]:
                    need = FLOOR_DEPTH
            if depth < need:
                continue
            if OS.has_environment("CHOQUES_DEBUG") and findings.size() < 6:
                print("DBG ", room.name, " ", actor, " ", part, " ", at, " ", hit, " frame ", _frame, " pares ", _pairs.size(), " sk ", sk.get_path())
                _debug_rays(space, at)
            _note(room, actor, part, hit["what"], depth, at, mover)


## Articulación dentro de una malla cerrada: al menos 4 de los 6 rayos salen por una cara de atrás de la misma malla. Godot da la
## normal siempre hacia el rayo, así que la cara se mira en la malla misma (face_index): con el orden de Godot, (b-a)×(c-a) apunta
## hacia adentro, y desde adentro el rayo sale contra esa dirección.
func _inside(space: PhysicsDirectSpaceState3D, at: Vector3) -> Dictionary:
    var votes := {}
    var nearest := {}
    var upright := {}   # lo confirma un rayo vertical: si no, la articulación iba rozando una cara plana
    var above := {}     # cuánto falta hasta la cara de arriba (para el piso, eso es lo hondo)
    for dir: Vector3 in DIRS:
        var skip: Array[RID] = []
        for k in 5:
            var q := PhysicsRayQueryParameters3D.create(at, at + dir * 12.0, LAYER, skip)
            q.hit_back_faces = true
            var r := space.intersect_ray(q)
            if r.is_empty():
                break
            var col: Object = r["collider"]
            if _face_dot(col, int(r.get("face_index", -1)), dir) < 0.0:   # cara de atrás: venía de adentro
                votes[col] = votes.get(col, 0) + 1
                if dir.y != 0.0:
                    upright[col] = true
                if dir.y > 0.0:
                    above[col] = at.distance_to(r["position"])
                nearest[col] = minf(nearest.get(col, 99.0), at.distance_to(r["position"]))
                break
            skip.append(r["rid"])
    var best: Object = null
    for col: Object in votes:
        if votes[col] >= 4 and upright.has(col) and (best == null or nearest[col] > nearest[best]):
            best = col
    if best == null:
        return {}
    return {"what": _geo_name(best), "depth": nearest[best], "up": above.get(best, -1.0)}


func _debug_rays(space: PhysicsDirectSpaceState3D, at: Vector3) -> void:
    for dir: Vector3 in DIRS:
        var skip: Array[RID] = []
        for k in 5:
            var q := PhysicsRayQueryParameters3D.create(at, at + dir * 12.0, LAYER, skip)
            q.hit_back_faces = true
            var r := space.intersect_ray(q)
            if r.is_empty():
                print("   ", dir, " nada"); break
            var dot := _face_dot(r["collider"], int(r.get("face_index", -1)), dir)
            print("   ", dir, " ", _geo_name(r["collider"]), " d=", at.distance_to(r["position"]), " dot=", dot, " body=", (r["collider"] as Node3D).global_position)
            if dot < 0.0: break
            skip.append(r["rid"])


func _face_dot(body: Object, face: int, dir: Vector3) -> float:
    if face < 0:
        return 1.0
    var f: PackedVector3Array = (body as Node).get_meta("faces")
    if face * 3 + 2 >= f.size():
        return 1.0
    var n := (body as Node3D).global_basis * (f[face * 3 + 1] - f[face * 3]).cross(f[face * 3 + 2] - f[face * 3])
    return n.dot(dir)


func _geo_name(body: Object) -> String:
    var geo = (body as Node).get_meta("geo")
    if not is_instance_valid(geo):
        return "?"
    return str(_room.get_path_to(geo)) if _room.is_ancestor_of(geo) else str(geo.name)


func _actor_name(sk: Skeleton3D) -> String:
    var at: Node = sk
    var best := String(sk.name)
    while at != null and at != get_tree().current_scene and at != _room:
        if at is CharacterBody3D or at.get_parent() == _room or (at.get_parent() != null and at.get_parent().name in ["Enemies", "Troupe", "Cast", "Live"]):
            best = String(at.name)
            if at is CharacterBody3D:
                break
        at = at.get_parent()
    return best


static func _part(bone: String) -> String:
    var low := bone.to_lower()
    for word: String in SKIP_BONES:
        if word in low.replace("mixamorig:", "").replace("mixamorig_", ""):
            return ""
    for word: String in BONES:
        if word in low:
            return bone
    return ""


static func _is_floor(what: String) -> bool:
    var low := what.to_lower()
    for word: String in FLOORS:
        if word in low:
            return true
    return false


static func _kind(part: String) -> String:
    var low := part.to_lower()
    if "toe" in low:
        return "toe"
    if "foot" in low or "ankle" in low:
        return "foot"
    if "hand" in low or "wrist" in low:
        return "hand"
    return "default"


## Los que caminan por su cuenta (Isabella, infectados, Skull) chocan distinto en cada partida: lo suyo es aviso, no falla, para que el APK
## no dependa de la suerte. Lo puesto en la sala (muertos, gente quieta) y las escenas salen igual siempre: eso sí falla.
func _moved(sk: Skeleton3D) -> bool:
    var at: Node = sk
    while at != null and not (at is CharacterBody3D):
        at = at.get_parent()
    if at == null:
        return false
    var body := at as CharacterBody3D
    var id := body.get_instance_id()
    # Isabella, Skull y los infectados que se levantan a pelear terminan donde los deje la pelea: siempre cuentan como de los que caminan.
    # Solo lo puesto quieto (muertos, tendidos, sentados) sale igual en cada partida.
    if body is Player or body.is_in_group("stalker") or ("phase" in body) \
            or ("start_state" in body and not (String(body.get("start_state")) in ["corpse", "lying", "dead", "sit", "sitting"])):
        return true
    if not _start.has(id):
        _start[id] = body.global_position
    if body.global_position.distance_to(_start[id]) > 0.5:
        _movers[id] = true
    return _movers.has(id)


func _note(room: Node3D, actor: String, part: String, what: String, depth: float, at: Vector3, mover := false) -> void:
    var room_id := room.scene_file_path.get_file().get_basename()
    for rule in _clip_skip:
        if _matches(rule, room_id, actor, what):
            return
    var key := "%s | %s | %s" % [room_id, _clean(actor), what]
    if _photo_dir != "" and not findings.has(key):
        _shoot_close("choque_%s_%s_%s" % [room_id, _clean(actor), what.get_slice("/", what.get_slice_count("/") - 2) if "/" in what else what], at)
    var f: Dictionary = findings.get(key, {"first": _clock, "times": 0, "depth": 0.0, "parts": {}, "at": at, "mover": false})
    f["mover"] = f["mover"] or mover
    f["times"] += 1
    (f["parts"] as Dictionary)[part] = true
    if depth > f["depth"]:
        f["depth"] = depth
        f["at"] = at
    findings[key] = f


static func _matches(rule: Dictionary, room_id: String, actor: String, what: String) -> bool:
    return (not rule.has("sala") or rule["sala"] == room_id) and (not rule.has("quien") or String(rule["quien"]) in actor) \
        and (not rule.has("objeto") or String(rule["objeto"]) in what)


static func _clean(actor: String) -> String:
    # «Infected7» y «Infected12» son el mismo tipo de problema si chocan con lo mismo.
    var out := ""
    for c in actor:
        if not c.is_valid_int():
            out += c
    return out


## Una línea por problema, de lo más hondo a lo menos: solo lo que sale igual en cada partida (avisos = false) o solo lo de los que caminan.
func report(avisos := false) -> PackedStringArray:
    var keys := findings.keys()
    keys.sort_custom(func(a, b) -> bool: return findings[a]["depth"] > findings[b]["depth"])
    var out := PackedStringArray()
    for key: String in keys:
        var f: Dictionary = findings[key]
        if bool(f["mover"]) != avisos:
            continue
        if f["times"] < MIN_TIMES:
            continue   # un roce de un instante (un zarpazo, un paso) no se alcanza a ver, y cada partida tiene otros
        out.append("%s: %d cm adentro, %d veces desde el minuto %.1f (%s) en %s" % [key, int(f["depth"] * 100.0), f["times"],
            f["first"] / 60.0, ", ".join(PackedStringArray((f["parts"] as Dictionary).keys()).slice(0, 4)), (f["at"] as Vector3).snapped(Vector3.ONE * 0.01)])
    return out


# ---------------------------------------------------------------- fotos

func _maybe_photo(room: Node3D) -> void:
    var cam := get_viewport().get_camera_3d()
    if cam == null:
        return
    var room_id := room.scene_file_path.get_file().get_basename()
    var in_reel := _in_reel()
    # La cámara del juego es una sola que se cambia de lugar: cada lugar nuevo cuenta como cámara nueva.
    var key := "%s/%s/%s" % [room_id, cam.global_position.snapped(Vector3.ONE * 0.5), (-cam.global_basis.z).snapped(Vector3.ONE * 0.25)]
    if OS.has_environment("FOTOS_SOLO_CHOQUES"):
        return
    if in_reel != "":
        if _clock - _last_reel_shot < 2.5:
            return
        _last_reel_shot = _clock
        _shoot("%s_escena_%s" % [room_id, in_reel])
    elif not _seen_cams.has(key):
        _seen_cams[key] = true
        _shoot("%s_camara%d" % [room_id, _seen_cams.size()])


func _on_node_added(node: Node) -> void:
    var sc: Script = node.get_script()
    if sc != null and sc.resource_path.ends_with("live_reel.gd"):
        _reels.append(node)


func _in_reel() -> String:
    for reel: Node in _reels:
        if is_instance_valid(reel) and reel.get("running"):
            return String(reel.get("id"))
    return ""


## Foto de cerca del choque: una cámara de paso a 1,4 m del punto, del lado de la cámara del juego, y después se vuelve a la del juego.
func _shoot_close(label: String, at: Vector3) -> void:
    var game_cam := get_viewport().get_camera_3d()
    if game_cam == null or not _queue.is_empty():
        return
    var from := game_cam.global_position - at
    from.y = maxf(from.y, 0.6)
    var cam := Camera3D.new()
    cam.fov = 50.0
    _room.add_child(cam)
    cam.global_position = at + from.normalized() * 1.4
    cam.look_at(at, Vector3.UP)
    cam.make_current()
    await _shoot(label)
    if is_instance_valid(game_cam):
        game_cam.make_current()
    cam.queue_free()


func _shoot(label: String) -> void:
    photos += 1
    var file := "%s/%03d_%s.jpg" % [_photo_dir, photos, label.validate_filename()]
    _queue.append(file)
    if _queue.size() > 1:
        return
    while not _queue.is_empty():
        RenderingServer.render_loop_enabled = true
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        var img := get_viewport().get_texture().get_image()
        if img != null:
            img.resize(960, 540)
            img.save_jpg(_queue[0], 0.82)
        _queue.pop_front()
    RenderingServer.render_loop_enabled = false
