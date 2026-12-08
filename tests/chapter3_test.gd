extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 3 no lineal (Buin): la estación es el hub, cada sello vive en su ala, todas las salas se
## alcanzan sin objetos previos (las llaves van en contenedores, no en el piso) y la radio exige los tres sellos en cualquier orden.
## Uso: godot --headless --path . -s res://tests/chapter3_test.gd

const DIR := "res://levels/buin/"
const ROOMS := ["bridge", "checkpoint", "station", "warehouse", "field", "vineyard", "shed", "canal_riego", "caseta_bomba",
    "patio_cosecha", "pasarela_vina"]


func _run() -> void:
    GameState.new_game()
    await _seals_exist()
    _reachability()
    _radio_in_any_order()
    _finish()


func _room(name: String) -> Node:
    return (load(DIR + name + ".tscn") as PackedScene).instantiate()


func _count(room: Node, script_name: String) -> int:
    var n := 0
    for node in room.find_children("*", "Interactable", true, false):
        if node.get_script().resource_path.ends_with(script_name):
            n += 1
    return n


func _seals_exist() -> void:
    var checkpoint := _room("checkpoint")
    root.add_child(checkpoint)
    await _frames(2)
    _check(_count(checkpoint, "code_lock.gd") == 1, "ala A: el control tiene la caja de mando con código")
    var order: Interactable = checkpoint.get_node("Interactables/Order")
    var order_paper: Node3D = checkpoint.get_node("Interactables/Order/Paper")
    var typewriter: Interactable = checkpoint.get_node("Interactables/Typewriter")
    var control_anchor: Interactable = checkpoint.get_node("Interactables/ControlFolder")
    _check(order_paper.global_position.distance_to(Vector3(-4.7, 0.78, -3.6)) < 0.01,
        "carpa: el papel de la orden permanece visualmente sobre la mesa")
    await _check_walkable_approaches(checkpoint, [order, typewriter, control_anchor])
    var box: Interactable = checkpoint.get_node("Interactables/ControlFolder")
    _check(box.puzzle.code == "2100" and box.unlock_id == "buin_control_clear", "ala A: la caja de mando se abre con 2100 (hora de la orden del día) y despeja el control")
    _check(checkpoint.get_node_or_null("Interactables/CampClock") == null, "ala A: no hay un reloj detenido que dé la clave")
    var locker: Interactable = checkpoint.get_node("Interactables/SupplyLocker")
    _check(locker.required_flag == "unlocked:buin_control_clear", "retroceso premiado: el armero abre tras despejar el control")
    _check("assault_rifle" in locker.content_item_ids and "ammo_rifle" in locker.content_item_ids, "armas: la metralleta y sus balas están en el ARMERO del control")
    _check(checkpoint.get_node_or_null("Interactables/ArmoryLabel") != null, "el armero tiene su rótulo")
    _check(checkpoint.get_node_or_null("Interactables/MilitaryAssaultRifle") == null, "la metralleta ya no está suelta en la caja de armas")
    checkpoint.queue_free()
    await _frames(2)
    var station := _room("station")
    var cabinet: Interactable = station.get_node("Interactables/AttendanceCabinet")
    _check("map_buin" in cabinet.content_item_ids and str(cabinet.required_flag).is_empty(), "hub: el mapa está en el archivador de atención, sin requisitos")
    station.free()
    var warehouse := _room("warehouse")
    var tractor: Interactable = warehouse.get_node("Interactables/TractorCompartment")
    _check("shed_key" in tractor.content_item_ids and str(tractor.required_flag).is_empty(), "ala B: la llave del galpón está en el compartimento del tractor")
    _check(warehouse.get_node_or_null("Interactables/ShedKey") == null, "ala B: la llave no está a la vista en el piso")
    warehouse.free()
    var canal := _room("canal_riego")
    _check(_count(canal, "lever_sequence.gd") == 1 and _count(canal, "lever.gd") == 2, "ala C: el canal tiene la compuerta y el desagüe")
    var water := canal.get_node_or_null("Interactables/WaterLevel")
    _check(water != null and water.get("flag") == "unlocked:buin_canal" and water.get("visible_when_set") == false, "ala C: el agua del canal baja (flag_toggle) al abrir el desagüe")
    canal.free()
    var pump := _room("caseta_bomba")
    _check(_count(pump, "lever_sequence.gd") == 0 and _count(pump, "lever.gd") == 0 and _count(pump, "cistern_valve.gd") == 0, "ala C: la caseta ya no tiene válvula ni palancas (el puzle es el canal)")
    _check(pump.get_node_or_null("Interactables/ReturnValve") == null, "ala C: sin válvula de retorno")
    var battery: Interactable = pump.get_node("Interactables/BatteryCabinet")
    _check("radio_cell" in battery.content_item_ids and str(battery.required_flag).is_empty(), "ala C: la batería está en el gabinete, libre (llegar a la caseta ya cuesta el canal)")
    pump.free()
    var yard := _room("patio_cosecha")
    _check(_count(yard, "lever_sequence.gd") == 0 and _count(yard, "lever.gd") == 0, "el patio ya no tiene palancas sin sentido")
    var crate: Interactable = yard.get_node("Interactables/HarvestCrate")
    _check(str(crate.required_flag).is_empty(), "patio: la caja de cosecha (opcional) está libre")
    _check("handroll" in crate.content_item_ids and "ammo_9mm" in crate.content_item_ids, "patio: la caja de cosecha guarda la sanación y balas que salieron del armero")
    yard.free()
    var shed := _room("shed")
    _check(_count(shed, "fuse_box.gd") == 1, "ala C: el galpón tiene el zócalo de la batería de la radio")
    var shed_ammo: Node = shed.get_node_or_null("Interactables/HuntingMauser")
    _check(shed_ammo != null and shed_ammo.get("item") != null and shed_ammo.item.id == "ammo_rifle", "galpón: sobre la mesa hay cartuchos de rifle (el Mauser se fue al cap. 1)")
    shed.free()


## Verifica un trayecto despejado desde la entrada y la selección real del interactuable.
func _check_walkable_approaches(checkpoint: Node3D, targets: Array[Interactable]) -> void:
    var spawn := checkpoint.get_node("Spawns/from_bridge") as Node3D
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    root.add_child(player)
    await _frames(2)
    var space := checkpoint.get_world_3d().direct_space_state
    for target: Interactable in targets:
        var approach := target.global_position + Vector3(0.0, -0.73, 0.75)
        approach.y = 0.05
        var origin := spawn.global_position + Vector3.UP * 0.85
        var destination := approach + Vector3.UP * 0.85
        var route_direction := (destination - origin).normalized()
        var side := Vector3(route_direction.z, 0.0, -route_direction.x) * 0.24
        var clear_route := true
        for offset: Vector3 in [Vector3.ZERO, side, -side]:
            var query := PhysicsRayQueryParameters3D.create(origin + offset, destination + offset)
            query.collision_mask = 1
            if not space.intersect_ray(query).is_empty():
                clear_route = false
                break
        _check(clear_route, "carpa: ruta despejada desde la entrada hasta " + target.name)
        if clear_route:
            player.global_position = approach
            var direction := target.global_position - player.global_position
            player.model.rotation.y = atan2(direction.x, direction.z)
            await _frames(1)
            _check(player.interaction.call("_find_focus") == target,
                "carpa: el selector permite interactuar con " + target.name + " dentro de su alcance")
    player.queue_free()
    await _frames(2)


## Recorre el grafo sin ningún objeto: las puertas de un solo lado y las que piden llave o palanca están cerradas hasta ganar el acceso.
func _reachability() -> void:
    var reached := {"bridge": true}
    var keys := {}
    var opened := {}
    var changed := true
    while changed:
        changed = false
        for name: String in reached.keys():
            var room := _room(name)
            for node in room.find_children("*", "Interactable", true, false):
                if node.get_script().resource_path.ends_with("container.gd") and str(node.required_flag).is_empty():
                    for item_id: String in node.content_item_ids:
                        var item := load("res://data/items/%s.tres" % item_id) as ItemData
                        if item != null and item.kind == ItemData.Kind.KEY and not keys.has(item.id):
                            keys[item.id] = true
                            changed = true
                if node.get_script().resource_path.ends_with("lever_sequence.gd") and not opened.has("lever:" + node.puzzle.id):
                    opened["lever:" + node.puzzle.id] = true   # las palancas de la sala se accionan sin objetos
                    changed = true
            for door: Door in room.find_children("*", "Door", true, false):
                var target := door.target_room.get_file().get_basename()
                if target.is_empty() or reached.has(target):
                    continue
                var open := true
                if door.one_way and not door.one_way_origin and not opened.has(door.lock_id):
                    open = false
                if door.key_item != null and not keys.has(door.key_item.id):
                    open = false
                if door.requires_flag and not opened.has("lever:buin_canal_levers"):
                    open = false
                if open:
                    reached[target] = true
                    changed = true
                if door.one_way and door.one_way_origin:
                    opened[door.lock_id] = true     # se abre desde este lado
            room.free()
    for name: String in ROOMS:
        _check(reached.has(name), "alcanzable desde el inicio sin objetos previos: %s" % name)


## La radio exige los tres sellos; vale cualquier orden (A→B→C y C→B→A).
func _radio_in_any_order() -> void:
    var steps := ["unlocked:buin_control_clear", "talked:rosa", "unlocked:buin_radio_power"]
    var shed := _room("shed")
    root.add_child(shed)
    var radio: Interactable = shed.get_node("Interactables/Radio")
    for order in [[0, 1, 2], [2, 1, 0]]:
        for f in steps:
            GameState.flags.erase(f)
        for i in order:
            _check(not radio.call("requirements_met"), "la radio sigue muda hasta completar los tres sellos (faltan %d)" % (3 - order.find(i)))
            GameState.set_flag(steps[i])
        _check(radio.call("requirements_met"), "la radio funciona con los tres sellos en el orden %s" % str(order))
    for f in steps:
        GameState.flags.erase(f)
    shed.queue_free()
