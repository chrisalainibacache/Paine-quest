extends "res://tests/test_case.gd"
## Revisa todas las salas del capítulo 1 sin jugar: puertas y puntos de
## aparición conectados, Isabella aparece sobre el piso y dentro de una cámara,
## ninguna cámara ve huecos y el capítulo se puede terminar (las llaves están
## antes de las puertas que abren).
## Uso: godot --headless --path . -s res://tests/levels_test.gd

## Cada capítulo: carpeta de salas, sala inicial y llave necesaria para avanzar.
const TEST_ROOMS := ["res://levels/test/puzzle_lab.tscn"]
## Salas con escena de encuentro que no son de ningún capítulo (se les pasa `_check_room`, sin la prueba de puzles).
const ENCOUNTER_ROOMS := ["res://levels/test/encounter_lab.tscn"]

const ROUTE_PUZZLES := preload("res://tests/route_puzzle_solver.gd")
const CHAPTERS := [
    ["res://levels/station/", "res://levels/station/platform.tscn", "gate_key", "pistol"],
    ["res://levels/tracks/", "res://levels/tracks/track_north.tscn", "engineer_key", "mauser"],
    ["res://levels/buin/", "res://levels/buin/bridge.tscn", "shed_key", "sniper_rifle"],
    ["res://levels/maestranza/", "res://levels/maestranza/maestranza_acceso.tscn", "maestranza_llave_porton", "grenade_launcher"],
    ["res://levels/centro_nos/", "res://levels/centro_nos/nos_atrio.tscn", "nos_llave_preaislamiento", "bazooka"],
]


func _run() -> void:
    SaveSystem.save_path = "user://test_niveles.json"
    GameState.new_game()
    GameState.give_pistol()
    for i in CHAPTERS.size():
        var chapter: Array = CHAPTERS[i]
        var rooms := _room_paths(chapter[0])
        _check(rooms.size() >= 6, "el capítulo %d tiene sus 6 salas (hay %d)" % [i + 1, rooms.size()])
        for path in rooms:
            await _check_room(path)
        _check_chapter_flow(i + 1, chapter[0], chapter[1], chapter[2], chapter[3])
    for test_path: String in TEST_ROOMS:
        await _check_room(test_path)
        await _check_puzzle_room(test_path)
    for test_path: String in ENCOUNTER_ROOMS:
        await _check_room(test_path)
    _check((load(CHAPTERS[1][1]) as PackedScene).instantiate().get_node_or_null("Spawns/start") != null,
        "el capítulo 2 tiene su punto de inicio")
    _finish()


func _room_paths(dir: String) -> Array[String]:
    var paths: Array[String] = []
    for file in DirAccess.get_files_at(dir):
        if file.ends_with(".tscn"):
            paths.append(dir + file)
    return paths


func _check_room(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    for latch: BarLatch in room.find_children("*", "BarLatch", true, false):
        GameState.set_flag("unlocked:" + latch.lock_id)   # se miran las salas con el paso ya abierto; atrancado lo prueba systems_test
    root.add_child(room)
    await _frames(3)
    var name := path.get_file().get_basename()
    var zones: Array = room.find_children("*", "CameraZone", true, false)
    _check(not room.ambience.is_empty(), "%s: tiene ambiente asignado (%s)" % [name, room.ambience])
    _check(not zones.is_empty(), "%s: tiene cámaras fijas" % name)
    # Los documentos de las salas nuevas deben tener texto para el lector y el paquete exportado.
    for note: Node in room.find_children("*", "Interactable", true, false):
        var script: Script = note.get_script()
        if script != null and script.resource_path.ends_with("interact/note.gd"):
            var document := note.get("document") as DocumentData
            _check(document != null and not document.pages.is_empty(), "%s: la nota %s tiene texto" % [name, note.name])

    # Sin carteles de destino sobre los dinteles (se veían mal): ningún texto cuelga del grupo de puertas.
    var door_group := room.get_node_or_null("Doors")
    if door_group != null:
        _check(door_group.find_children("*", "Label3D", true, false).is_empty(),
            "%s: las puertas no llevan letreros blancos sobre el dintel" % name)
    # Puertas: la sala y el punto de aparición de destino existen.
    for door: Door in room.find_children("*", "Door", true, false):
        if door.target_room.is_empty():
            continue
        var exists := ResourceLoader.exists(door.target_room)
        var spawn_ok := false
        if exists:
            var target := (load(door.target_room) as PackedScene).instantiate()
            spawn_ok = target.get_node_or_null("Spawns/" + door.target_spawn) != null
            target.free()
        _check(exists and spawn_ok, "%s: la puerta %s lleva a %s/%s" % [name, door.name, door.target_room.get_file(), door.target_spawn])
        _check(not Door.label_for(door.target_room).is_empty() or not door.marker_text.is_empty(),
            "%s: la puerta %s tiene letrero (falta el nombre de %s en Door.LABELS)" % [name, door.name, door.target_room.get_file()])
        if door.prompt.begins_with("VOLVER"):
            _check(door.get_node_or_null("Marker") == null,
                "%s: la puerta %s de vuelta no crea Marker" % [name, door.name])
        else:
            var marker := door.get_node_or_null("Marker") as Node3D
            _check(marker != null, "%s: la puerta de avance %s crea Marker" % [name, door.name])
            if marker != null:
                var expected_text := door.marker_text if not door.marker_text.is_empty() else Door.label_for(door.target_room)
                if door.one_way and not door.one_way_origin and door.is_locked():
                    expected_text = "SOLO DESDE EL OTRO LADO"
                elif door.is_locked() and door.key_item != null and not GameState.inventory.has_id(door.key_item.id):
                    expected_text = "CON LLAVE"
                _check(door._marker_label != null and door._marker_label.text == expected_text,
                    "%s: Marker de %s muestra el destino o CON LLAVE" % [name, door.name])

    # Puntos de aparición: sobre el piso, sin chocar con nada y cubiertos por una cámara.
    var space := room.get_world_3d().direct_space_state
    for spawn: Node3D in room.get_node("Spawns").get_children():
        var origin := spawn.global_position
        var down := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.5, origin + Vector3.DOWN * 0.6)
        down.collision_mask = 1
        var hit := space.intersect_ray(down)
        _check(not hit.is_empty() and absf(hit.position.y - origin.y) < 0.2, "%s: «%s» está sobre el piso" % [name, spawn.name])
        var capsule := CapsuleShape3D.new()
        capsule.radius = 0.28
        capsule.height = 1.5
        var shape_query := PhysicsShapeQueryParameters3D.new()
        shape_query.shape = capsule
        shape_query.transform = Transform3D(Basis.IDENTITY, origin + Vector3.UP * 0.95)
        shape_query.collision_mask = 1
        _check(space.intersect_shape(shape_query, 1).is_empty(), "%s: «%s» no queda dentro de un muro" % [name, spawn.name])
        var covered := false
        for zone: CameraZone in zones:
            var shape := zone.get_node("Zone") as CollisionShape3D
            var box := shape.shape as BoxShape3D
            var local := shape.global_transform.affine_inverse() * (origin + Vector3.UP * 0.9)
            if absf(local.x) <= box.size.x / 2 and absf(local.y) <= box.size.y / 2 and absf(local.z) <= box.size.z / 2:
                covered = true
        _check(covered, "%s: alguna cámara cubre «%s»" % [name, spawn.name])

    _check_runners(room, name, zones, space)
    _check_encounters(room, name, zones, space)
    _check_e0(room, name, space)

    # Ninguna cámara ve el vacío.
    for zone: CameraZone in zones:
        var misses := await _count_void_rays(zone.get_camera())
        _check(misses == 0, "%s: la cámara %s no ve huecos (rayos perdidos: %d)" % [name, zone.name, misses])
    room.free()
    await _frames(1)


## E0 (bugs rápidos): llegadas junto a su puerta, infectados vivos fuera de sólidos y de las llegadas, y salas seguras sin infectados.
func _check_e0(room: Room, name: String, space: PhysicsDirectSpaceState3D) -> void:
    var doors := room.find_children("*", "Door", true, false)
    var spawns: Array[Node3D] = []
    for spawn: Node3D in room.get_node("Spawns").get_children():
        if String(spawn.name).begins_with("from_"):
            spawns.append(spawn)
            var nearest := INF
            for door: Node3D in doors:
                nearest = minf(nearest, Vector2(door.global_position.x - spawn.global_position.x, door.global_position.z - spawn.global_position.z).length())
            # Sin puertas en la sala (llegada por cinemática) no hay nada que medir.
            if not doors.is_empty():
                _check(nearest <= 1.6, "%s: «%s» aparece junto a una puerta (a %.1f m)" % [name, spawn.name, nearest])
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.4
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.collision_mask = 1
    for enemy: Node3D in room.get_tree().get_nodes_in_group("enemies"):
        if not room.is_ancestor_of(enemy) or String(enemy.get("start_state")) in ["corpse", "lying", "dying"]:
            continue
        query.transform = Transform3D(Basis.IDENTITY, enemy.global_position + Vector3.UP * 0.8)
        _check(space.intersect_shape(query, 1).is_empty(), "%s: el infectado %s no nace dentro de un sólido (escalera, mueble, muro)" % [name, enemy.name])
        if String(enemy.get("appear_flag")) != "":
            # Una emboscada que sale con la sala ya cargada no debe aparecer encima del punto de llegada.
            for spawn in spawns:
                var d := Vector2(enemy.global_position.x - spawn.global_position.x, enemy.global_position.z - spawn.global_position.z).length()
                _check(d >= 1.5, "%s: la emboscada %s está a %.1f m de «%s» (mínimo 1,5)" % [name, enemy.name, d, spawn.name])
    if name in ["waiting_room", "switch_house", "south_platform", "sala_locomotora"]:
        for enemy: Node3D in room.get_tree().get_nodes_in_group("enemies"):
            if room.is_ancestor_of(enemy):
                _check(String(enemy.get("start_state")) == "corpse", "%s: sala segura sin infectados vivos (%s)" % [name, enemy.name])
    if name == "storeroom":
        var fuentes := room.get_node("Enemies/Fuentes/Survivor")
        _check(fuentes.gives_clip == 5, "bodega: Fuentes entrega la escopeta con 5 cartuchos («quedan cinco»)")
    if name == "platform":
        var gate := room.get_node("Interactables/Gate") as Node3D
        var back := room.get_node("Spawns/from_south_platform") as Node3D
        _check(gate.global_position.distance_to(back.global_position) < 1.5, "andén: llegar desde el andén sur deja a Isabella junto al portón")


## Gente que huye: cada tramo del recorrido está libre de muros (cápsula de 0,3 m de radio barrida con cast_motion) y la entrada y la
## salida quedan fuera de las cámaras que cubren la zona que dispara la carrera.
func _check_runners(room: Room, name: String, zones: Array, space: PhysicsDirectSpaceState3D) -> void:
    for runner: Node3D in room.find_children("*", "Node3D", true, false):
        if runner.get_script() == null or not String(runner.get_script().resource_path).ends_with("fleeing_survivor.gd"):
            continue
        var points: PackedVector3Array = runner.points
        var label := "%s: %s" % [name, runner.name]
        _check(points.size() >= 2, "%s: tiene recorrido" % label)
        var capsule := CapsuleShape3D.new()
        capsule.radius = 0.3
        capsule.height = 1.4
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = capsule
        query.collision_mask = 1
        for i in points.size():
            query.transform = Transform3D(Basis.IDENTITY, runner._to_world(points[i]) + Vector3.UP * 0.95)
            query.motion = Vector3.ZERO
            _check(space.intersect_shape(query, 1).is_empty(), "%s: el punto %d no queda dentro de un muro" % [label, i])
            if i == 0:
                continue
            var a: Vector3 = runner._to_world(points[i - 1]) + Vector3.UP * 0.95
            var b: Vector3 = runner._to_world(points[i]) + Vector3.UP * 0.95
            query.transform = Transform3D(Basis.IDENTITY, a)
            query.motion = b - a
            var result := space.cast_motion(query)
            _check(result.size() == 2 and result[0] >= 0.999, "%s: el tramo %d-%d está libre de muros (avanza %.0f %%)" % [label, i - 1, i, result[0] * 100.0])
        # Entrada y salida fuera de la cámara que ve la zona de disparo.
        var trigger_center := Vector3.ZERO
        var found := false
        for flag_zone: Node3D in room.find_children("*", "Area3D", true, false):
            if flag_zone.get("sets_flag") == runner.trigger_flag:
                trigger_center = flag_zone.global_position
                found = true
        _check(found, "%s: existe la zona que marca %s" % [label, runner.trigger_flag])
        for zone: CameraZone in zones:
            var shape := zone.get_node("Zone") as CollisionShape3D
            var box := shape.shape as BoxShape3D
            var local := shape.global_transform.affine_inverse() * trigger_center
            if absf(local.x) > box.size.x / 2 or absf(local.y) > box.size.y / 2 or absf(local.z) > box.size.z / 2:
                continue
            zone.get_camera().make_current()
            for end in [0, points.size() - 1]:
                # Fuera de cámara, o entra/sale por una puerta (suena: entry_sfx / exit_sfx).
                var door_sound: String = runner.entry_sfx if end == 0 else runner.exit_sfx
                _check(not runner._is_on_screen(runner._to_world(points[end])) or not door_sound.is_empty(),
                    "%s: el punto %d queda fuera de la cámara %s o lleva sonido de puerta" % [label, end, zone.name])


## Escenas de encuentro (docs/PLAN_ENCUENTROS.md, EN3): recorridos de entrada y salida libres de sólidos, marcas fuera de sólidos y a
## distancia de conversación, entrada y salida FUERA de la cámara que ve la conversación (la de mayor prioridad entre las zonas que
## contienen la marca de Isabella; sin excepción por sonido de puerta), cabeza y pies de ambas marcas dentro de cuadro, y ningún infectado
## vivo en la sala salvo los que solo existen con la bandera que bloquea la escena.
func _check_encounters(room: Room, name: String, zones: Array, space: PhysicsDirectSpaceState3D) -> void:
    for director: Node3D in room.find_children("*", "Node3D", true, false):
        if director.get_script() == null or not String(director.get_script().resource_path).ends_with("encounter_director.gd"):
            continue
        var label := "%s: %s" % [name, director.name]
        var entry: PackedVector3Array = director.entry_path
        var exit_points: PackedVector3Array = director.exit_path if not director.exit_path.is_empty() else _reversed_path(entry)
        var mark: Vector3 = director.to_global(director.isabella_mark)
        var stop: Vector3 = director.to_global(entry[entry.size() - 1])
        var capsule := CapsuleShape3D.new()
        capsule.radius = 0.3
        capsule.height = 1.4
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = capsule
        query.collision_mask = 1
        for route: Array in [[entry, "entrada"], [exit_points, "salida"]]:
            var points: PackedVector3Array = route[0]
            _check(points.size() >= 2, "%s: recorrido de %s con al menos 2 puntos" % [label, route[1]])
            for i in range(1, points.size()):
                var a: Vector3 = director.to_global(points[i - 1]) + Vector3.UP * 0.95
                var b: Vector3 = director.to_global(points[i]) + Vector3.UP * 0.95
                query.transform = Transform3D(Basis.IDENTITY, a)
                query.motion = b - a
                var result := space.cast_motion(query)
                _check(result.size() == 2 and result[0] >= 0.999, "%s: tramo %d-%d de %s libre de sólidos (avanza %.0f %%)" % [label, i - 1, i, route[1], result[0] * 100.0])
        query.motion = Vector3.ZERO
        for p: Vector3 in [mark, stop]:
            query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.95)
            _check(space.intersect_shape(query, 1).is_empty(), "%s: la marca %s no está dentro de un sólido" % [label, p])
        var gap := Vector2(mark.x - stop.x, mark.z - stop.z).length()
        _check(gap >= 1.6 and gap <= 2.2, "%s: marcas a %.2f m (1,6 a 2,2)" % [label, gap])
        # Cámaras que ven la conversación: de las zonas que contienen la marca, las de mayor prioridad.
        var seeing: Array[CameraZone] = []
        var best_priority := -INF
        for zone: CameraZone in zones:
            if _zone_has(zone, mark + Vector3.UP * 0.9):
                best_priority = maxf(best_priority, float(zone.camera_priority))
        for zone: CameraZone in zones:
            if _zone_has(zone, mark + Vector3.UP * 0.9) and float(zone.camera_priority) == best_priority:
                seeing.append(zone)
        _check(not seeing.is_empty(), "%s: alguna cámara cubre la marca de Isabella" % label)
        for zone: CameraZone in seeing:
            var cam := zone.get_camera()
            for end: Vector3 in [director.to_global(entry[0]), director.to_global(exit_points[exit_points.size() - 1])]:
                var hidden := true
                for height in [0.05, 1.0, 1.75]:
                    var ndc := _ndc_in(cam, end + Vector3.UP * height, 2.28)   # 1640x720 (Redmi 13C): la pantalla más ancha
                    if absf(ndc.x) < 1.0 and absf(ndc.y) < 1.0:
                        hidden = false
                _check(hidden, "%s: entrada/salida %s fuera de la cámara %s" % [label, end, zone.name])
            for p: Vector3 in [mark, stop]:
                var inside := true
                for height in [0.0, 1.75]:
                    var ndc := _ndc_in(cam, p + Vector3.UP * height, 16.0 / 9.0)
                    if absf(ndc.x) >= 0.95 or absf(ndc.y) >= 0.95:
                        inside = false
                _check(inside, "%s: cabeza y pies de %s dentro de la cámara %s" % [label, p, zone.name])
        # Sin infectados vivos: lo que no sea cadáver solo existe con la bandera que bloquea la escena.
        for enemy: Node3D in room.get_tree().get_nodes_in_group("enemies"):
            if room.is_ancestor_of(enemy) and String(enemy.get("start_state")) != "corpse":
                _check(String(enemy.get("requires_flag")) != "" and String(enemy.get("requires_flag")) == String(director.forbid_flag),
                    "%s: el infectado %s solo aparece con %s (forbid_flag de la escena)" % [label, enemy.name, director.forbid_flag])
        _check(not String(director.once_flag).is_empty(), "%s: tiene bandera de una sola vez" % label)
        _check_encounter_trigger(room, label, director, zones, mark)


## Escena disparada por una zona (Area3D que marca `trigger_flag`): desde cualquier punto de esa zona hasta la marca de Isabella no se entra ni
## se sale de ninguna zona de cámara (si no, la cámara cortaría a mitad de la escena). Con la sala que, además, trae a Isabella con su remate.
func _check_encounter_trigger(room: Room, label: String, director: Node3D, zones: Array, mark: Vector3) -> void:
    var trigger: Area3D = null
    for area: Area3D in room.find_children("*", "Area3D", true, false):
        if str(area.get("sets_flag")) == String(director.trigger_flag) and not String(director.trigger_flag).is_empty():
            trigger = area
    if trigger == null:
        return   # la escena empieza por otra bandera (p. ej. el fin de la intro): sin zona que medir
    var box := (trigger.get_node("Zone") as CollisionShape3D).shape as BoxShape3D
    var at_mark := _zones_with(zones, mark + Vector3.UP * 0.9)
    _check(not at_mark.is_empty(), "%s: la marca de Isabella está en alguna zona de cámara" % label)
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            var corner := trigger.global_position + Vector3(sx * box.size.x * 0.5, 0.0, sz * box.size.z * 0.5)
            corner.y = mark.y + 0.9
            _check(_zones_with(zones, corner) == at_mark, "%s: la esquina %s de la zona de disparo ve las mismas cámaras que la marca (sin corte)" % [label, corner])
    var after := String(director.after_sfx)
    if not after.is_empty():
        _check(not director.after_pos.is_zero_approx(), "%s: el remate sonoro tiene lugar" % label)


func _zones_with(zones: Array, point: Vector3) -> Array[String]:
    var names: Array[String] = []
    for zone: CameraZone in zones:
        if _zone_has(zone, point):
            names.append(String(zone.name))
    names.sort()
    return names


func _zone_has(zone: CameraZone, point: Vector3) -> bool:
    var shape := zone.get_node("Zone") as CollisionShape3D
    var box := shape.shape as BoxShape3D
    var local := shape.global_transform.affine_inverse() * point
    return absf(local.x) <= box.size.x / 2 and absf(local.y) <= box.size.y / 2 and absf(local.z) <= box.size.z / 2


## Punto en coordenadas de pantalla (−1..1) de una cámara; fuera de cuadro (INF) si queda detrás o casi pegado a ella.
func _ndc_in(cam: Camera3D, point: Vector3, aspect: float) -> Vector2:
    var local := cam.global_transform.affine_inverse() * point
    if local.z > -0.1:
        return Vector2(INF, INF)
    var h := tan(deg_to_rad(cam.fov) * 0.5)
    return Vector2(local.x / (-local.z * h * aspect), local.y / (-local.z * h))


func _reversed_path(points: PackedVector3Array) -> PackedVector3Array:
    var out := PackedVector3Array()
    for i in range(points.size() - 1, -1, -1):
        out.append(points[i])
    return out


## Recorre el capítulo con sus datos reales: resuelve llaves, candados y códigos
## antes de cruzar; confirma que el arma y la salida quedan alcanzables.
func _check_chapter_flow(chapter: int, dir: String, start_room: String,
        needed_key: String, weapon_id: String) -> void:
    var saved_flags := GameState.flags.duplicate()
    var saved_revision := GameState.progress_revision
    GameState.flags.clear()
    var reached := {start_room: true}
    var keys := {}
    var weapons := {}
    var exit_found := false
    var key_lock_opened := false
    var lock_keys := {}
    var code_locks := 0
    for path: String in _room_paths(dir):
        var scan := (load(path) as PackedScene).instantiate()
        for node in scan.find_children("*", "Interactable", true, false):
            var script: Script = node.get_script()
            if node.get("key_item") != null and (node is Door
                    or script.resource_path.ends_with("chapter_exit.gd")):
                lock_keys[node.key_item.id] = true
        var room_codes: Array = scan.find_children("*", "CodeLock", true, false)
        code_locks += room_codes.size()
        for code: CodeLock in room_codes:
            _check(code.puzzle != null and code.puzzle.is_valid(),
                "capítulo %d: código %s tiene PuzzleData válido" % [chapter, code.name])
        scan.free()
    _check(lock_keys.size() == 1 and lock_keys.has(needed_key),
        "capítulo %d: una sola llave de avance (%s)" % [chapter, str(lock_keys.keys())])
    _check(code_locks == (1 if chapter == 1 else 0),
        "capítulo %d: candados con clave = %d" % [chapter, code_locks])

    var changed := true
    while changed:
        changed = false
        for path: String in reached.keys():
            var room := (load(path) as PackedScene).instantiate()
            # Los códigos válidos del capítulo se resuelven con su dato real.
            for code: CodeLock in room.find_children("*", "CodeLock", true, false):
                if code.puzzle != null and code.puzzle.is_valid():
                    var solved_flag := "puzzle:" + code.puzzle.id + ":code_solved"
                    if not GameState.has_flag(solved_flag):
                        PuzzleState.set_code_solved(code.puzzle.id)
                        changed = true
                    if not code.unlock_id.is_empty():
                        var code_flag := "unlocked:" + code.unlock_id
                        if not GameState.has_flag(code_flag):
                            GameState.set_flag(code_flag)
                            changed = true

            if ROUTE_PUZZLES.solve_lever_sequences(room):
                changed = true
            for pickup: Pickup in room.find_children("*", "Pickup", true, false):
                if pickup.item == null:
                    continue
                if pickup.item.kind == ItemData.Kind.KEY and not keys.has(pickup.item.id):
                    keys[pickup.item.id] = true
                    changed = true
                elif pickup.item.kind == ItemData.Kind.WEAPON and pickup.item.weapon != null:
                    weapons[pickup.item.id] = true
                if not pickup.sets_flag.is_empty() and not GameState.has_flag(pickup.sets_flag):
                    GameState.set_flag(pickup.sets_flag)
                    changed = true

            for node in room.find_children("*", "Interactable", true, false):
                var script: Script = node.get_script()
                # La barra caída se levanta sin objetos y libera la puerta de la bodega.
                if script.resource_path.get_file() == "bar_latch.gd":
                    var latch_flag: String = "unlocked:" + str(node.lock_id)
                    if not GameState.has_flag(latch_flag):
                        GameState.set_flag(latch_flag)
                        changed = true
                if script.resource_path.ends_with("chapter_exit.gd"):
                    exit_found = true
                    if node.key_item != null and node.key_item.id == needed_key and keys.has(needed_key):
                        key_lock_opened = true
                if not script.resource_path.ends_with("container.gd"):
                    continue
                if not node.can_interact():
                    continue
                if not node.required_flag.is_empty() and not GameState.has_flag(node.required_flag):
                    continue
                if node.key_item != null:
                    if not keys.has(node.key_item.id):
                        continue
                    var container_flag: String = "unlocked:" + node._container_lock_id()
                    if not GameState.has_flag(container_flag):
                        GameState.set_flag(container_flag)
                        changed = true
                for item_id: String in node.content_item_ids:
                    var stored := load("res://data/items/%s.tres" % item_id) as ItemData
                    if stored == null:
                        continue
                    if stored.kind == ItemData.Kind.KEY and not keys.has(stored.id):
                        keys[stored.id] = true
                        changed = true
                    elif stored.kind == ItemData.Kind.WEAPON and stored.weapon != null:
                        weapons[stored.id] = true

            for door: Door in room.find_children("*", "Door", true, false):
                if door.target_room.is_empty():
                    continue
                var lock_key := door._lock_key()
                if door.one_way and not door.one_way_origin \
                        and not GameState.has_flag("one_way_open:" + lock_key):
                    continue
                if door.requires_flag and not GameState.has_flag("unlocked:" + lock_key):
                    continue
                if door.key_item != null and not keys.has(door.key_item.id):
                    continue
                if door.one_way and door.one_way_origin:
                    var one_way_flag := "one_way_open:" + lock_key
                    if not GameState.has_flag(one_way_flag):
                        GameState.set_flag(one_way_flag)
                        changed = true
                if door.key_item != null and door.key_item.id == needed_key:
                    key_lock_opened = true
                if reached.has(door.target_room):
                    continue
                reached[door.target_room] = true
                changed = true
            room.free()

    var total := _room_paths(dir).size()
    _check(reached.size() == total,
        "capítulo %d: desde el inicio se llega a todas las salas (%d de %d)" % [chapter, reached.size(), total])
    _check(keys.has(needed_key),
        "capítulo %d: la llave %s se obtiene desde una sala alcanzable" % [chapter, needed_key])
    _check(key_lock_opened,
        "capítulo %d: la llave %s abre su puerta o la salida" % [chapter, needed_key])
    var weapon_data := load("res://data/items/%s.tres" % weapon_id) as ItemData
    _check(weapons.has(weapon_id) and weapon_data != null
        and weapon_data.kind == ItemData.Kind.WEAPON and weapon_data.weapon != null,
        "capítulo %d: el arma %s está alcanzable y tiene datos válidos" % [chapter, weapon_id])
    _check(exit_found and keys.has(needed_key) and weapons.has(weapon_id),
        "capítulo %d: llave → puerta → arma → salida se puede completar sin saltos" % chapter)
    GameState.flags = saved_flags
    GameState.progress_revision = saved_revision


## P12-d: la sala de prueba existe fuera de los capítulos y contiene todas las mecánicas.
func _check_puzzle_room(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    await _frames(2)
    var codes := room.find_children("*", "CodeLock", true, false)
    var fuse_boxes := room.find_children("*", "FuseBox", true, false)
    var levers := room.find_children("*", "Lever", true, false)
    var sequences := room.find_children("*", "LeverSequence", true, false)
    var containers := room.find_children("*", "SearchContainer", true, false)
    var code_lock := codes[0] as CodeLock if not codes.is_empty() else null
    var fuse_box := fuse_boxes[0] as FuseBox if not fuse_boxes.is_empty() else null
    var search_container := containers[0] as SearchContainer if not containers.is_empty() else null
    var one_way_count := 0
    for door: Door in room.find_children("*", "Door", true, false):
        if door.one_way:
            one_way_count += 1
    var fuse_pickups := 0
    var part_pickups := 0
    for pickup: Pickup in room.find_children("*", "Pickup", true, false):
        if pickup.item != null and pickup.item.id == "fuse_10a":
            fuse_pickups += 1
        if pickup.item != null and pickup.item.kind == ItemData.Kind.COMPONENT:
            part_pickups += 1
    _check(code_lock != null and code_lock.puzzle.code == "0712",
        "sala de prueba: cerradura táctil con código de prueba 0712")
    _check(fuse_box != null and fuse_box.puzzle.required_items.size() == 2,
        "sala de prueba: tablero que necesita dos fusibles")
    _check(levers.size() == 3 and sequences.size() == 1,
        "sala de prueba: tres palancas y un controlador de secuencia")
    _check(search_container != null and search_container.prompt == "REGISTRAR",
        "sala de prueba: un contenedor con acción REGISTRAR")
    _check(one_way_count == 2, "sala de prueba: ambos lados del atajo unidireccional")
    _check(fuse_pickups == 2 and part_pickups >= 2,
        "sala de prueba: fusibles y piezas para combinar disponibles")
    _check(room.find_children("*", "Infected", true, false).is_empty(),
        "sala de prueba: no contiene enemigos")
    room.free()
    await _frames(1)
