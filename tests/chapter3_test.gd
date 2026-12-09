extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 3 (Buin): sin puzles. La única llave (la del galpón, en el tractor de la bodega) abre el galpón
## de la viña, donde están Rosa y la radio. El arma nueva es el rifle de francotirador, en el armero abierto junto a un soldado muerto.
## Uso: godot --headless --path . -s res://tests/chapter3_test.gd

const DIR := "res://levels/buin/"
const ROOMS := ["bridge", "checkpoint", "station", "warehouse", "field", "vineyard", "shed", "canal_riego", "caseta_bomba",
    "patio_cosecha", "pasarela_vina"]


func _run() -> void:
    GameState.new_game()
    _layout()
    await _tent_access()
    _reachability()
    _radio_needs_only_rosa()
    _finish()


## La orden del día y la máquina de escribir de la carpa deben poder alcanzarse caminando desde la entrada
## y el selector real de interacción debe elegirlas desde su punto de acercamiento.
func _tent_access() -> void:
    var checkpoint := _room("checkpoint")
    root.add_child(checkpoint)
    await _frames(2)
    var spawn := checkpoint.get_node("Spawns/from_bridge") as Node3D
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    root.add_child(player)
    await _frames(2)
    var space: PhysicsDirectSpaceState3D = checkpoint.get_world_3d().direct_space_state
    for target_name: String in ["Order", "Typewriter"]:
        var target: Interactable = checkpoint.get_node("Interactables/" + target_name)
        var approach := target.global_position + Vector3(0.0, -0.73, 0.75)
        approach.y = 0.05
        var origin := spawn.global_position + Vector3.UP * 0.85
        var destination := approach + Vector3.UP * 0.85
        var direction := (destination - origin).normalized()
        var side := Vector3(direction.z, 0.0, -direction.x) * 0.24
        var clear_route := true
        for offset: Vector3 in [Vector3.ZERO, side, -side]:
            var query := PhysicsRayQueryParameters3D.create(origin + offset, destination + offset)
            query.collision_mask = 1
            if not space.intersect_ray(query).is_empty():
                clear_route = false
                break
        _check(clear_route, "carpa: ruta despejada desde la entrada hasta " + target_name)
        if clear_route:
            player.global_position = approach
            var look := target.global_position - player.global_position
            player.model.rotation.y = atan2(look.x, look.z)
            await _frames(1)
            _check(player.interaction.call("_find_focus") == target,
                "carpa: el selector permite interactuar con " + target_name)
    player.queue_free()
    checkpoint.queue_free()
    await _frames(2)


func _room(name: String) -> Node:
    return (load(DIR + name + ".tscn") as PackedScene).instantiate()


func _count(room: Node, script_name: String) -> int:
    var n := 0
    for node in room.find_children("*", "Interactable", true, false):
        if node.get_script().resource_path.ends_with(script_name):
            n += 1
    return n


func _layout() -> void:
    for name: String in ROOMS:
        var room := _room(name)
        for script_name in ["lever.gd", "lever_sequence.gd", "fuse_box.gd", "code_lock.gd", "cistern_valve.gd", "flag_lift.gd"]:
            _check(_count(room, script_name) == 0, "%s no tiene %s" % [name, script_name])
        for node in room.find_children("*", "Interactable", true, false):
            if node.get_script().resource_path.ends_with("container.gd"):
                _check(str(node.required_flag).is_empty(), "%s/%s se registra sin condiciones" % [name, node.name])
        room.free()
    var checkpoint := _room("checkpoint")
    var locker: Interactable = checkpoint.get_node("Interactables/SupplyLocker")
    _check("sniper_rifle" in locker.content_item_ids and "ammo_rifle" in locker.content_item_ids, "arma nueva: el rifle con mira y sus balas en el ARMERO")
    var soldier: Node3D = checkpoint.get_node("Enemies/ArmorySoldier")
    _check(soldier.start_state == "corpse" and soldier.position.distance_to(locker.position) < 1.8, "el armero está junto a un soldado muerto")
    checkpoint.free()
    var station := _room("station")
    var cabinet: Interactable = station.get_node("Interactables/AttendanceCabinet")
    _check("map_buin" in cabinet.content_item_ids, "hub: el mapa está en el archivador de atención")
    station.free()
    var warehouse := _room("warehouse")
    var tractor: Interactable = warehouse.get_node("Interactables/TractorCompartment")
    _check("shed_key" in tractor.content_item_ids, "la llave del galpón está en el compartimento del tractor")
    warehouse.free()
    var canal := _room("canal_riego")
    var water: Node = canal.get_node_or_null("Interactables/WaterLevel")
    _check(water != null and water.get_script() == null, "el agua del canal es escenografía (sin bandera)")
    canal.free()
    var pump := _room("caseta_bomba")
    var cabinet_pump: Interactable = pump.get_node("Interactables/BatteryCabinet")
    _check("ammo_rifle" in cabinet_pump.content_item_ids, "el gabinete de la caseta guarda munición")
    pump.free()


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
            for door: Door in room.find_children("*", "Door", true, false):
                var target := door.target_room.get_file().get_basename()
                if target.is_empty() or reached.has(target):
                    continue
                var open := true
                if door.one_way and not door.one_way_origin and not opened.has(door.lock_id):
                    open = false
                if door.key_item != null and not keys.has(door.key_item.id):
                    open = false
                if door.requires_flag:
                    open = false
                if open:
                    reached[target] = true
                    changed = true
                if door.one_way and door.one_way_origin:
                    opened[door.lock_id] = true     # se abre desde este lado
            room.free()
    for name: String in ROOMS:
        _check(reached.has(name), "alcanzable desde el inicio sin objetos previos: %s" % name)


## La radio solo exige haber hablado con Rosa.
func _radio_needs_only_rosa() -> void:
    var shed := _room("shed")
    root.add_child(shed)
    var radio: Interactable = shed.get_node("Interactables/Radio")
    GameState.flags.erase("talked:rosa")
    _check(not radio.call("requirements_met"), "la radio espera a que Isabella hable con Rosa")
    GameState.set_flag("talked:rosa")
    _check(radio.call("requirements_met"), "tras hablar con Rosa, la radio funciona")
    GameState.flags.erase("talked:rosa")
    shed.queue_free()
