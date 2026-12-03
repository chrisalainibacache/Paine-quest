extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 2: un único puzle obligatorio (las tres válvulas de combustible 2·3·1) y uno opcional (el estuche
## 16008 del vagón con la llave del maquinista, cartuchos y un handroll). La escopeta está a la vista sobre el portaequipaje.
## Las salas del atajo (galpón, drenaje) y la caseta de cambios no tienen puzles: la salida solo exige cortar el fuego.
## Uso: godot --headless --path . -s res://tests/chapter2_test.gd

const DIR := "res://levels/tracks/"
const ROOMS := ["track_north", "derailed_train", "sala_locomotora", "wagon_interior", "convoy_side", "galpon_carga",
    "pasarela_convoy", "cuarto_drenaje", "underpass", "switch_house"]


func _run() -> void:
    GameState.new_game()
    _seals_exist()
    _reachability()
    _exit_needs_only_fire()
    _finish()


func _room(name: String) -> Node:
    return (load(DIR + name + ".tscn") as PackedScene).instantiate()


func _count(room: Node, script_name: String) -> int:
    var n := 0
    for node in room.find_children("*", "Interactable", true, false):
        if node.get_script().resource_path.ends_with(script_name):
            n += 1
    return n


## El fuego se apaga con las válvulas de la locomotora (muro este, a la vista); el resto de las salas no tiene puzle.
func _seals_exist() -> void:
    var locomotive := _room("sala_locomotora")
    _check(_count(locomotive, "lever_sequence.gd") == 1 and _count(locomotive, "lever.gd") == 3, "la caseta de combustible tiene las tres válvulas")
    for valve in locomotive.find_children("Valve?", "Interactable", true, false):
        _check(valve.position.x > 3.0, "la válvula %s está en el muro este" % valve.name)
        _check(locomotive.get_node_or_null("Interactables/ValveWheel" + str(valve.name).trim_prefix("Valve")) != null, "la válvula %s tiene su rueda dibujada" % valve.name)
    var fuel_plate: Interactable = locomotive.get_node("Interactables/ServicePlate")
    _check(fuel_plate.document.id == "loco_fuel_plate" and fuel_plate.position.x > 3.0, "la placa de servicio está junto a las válvulas")
    var compartment: Interactable = locomotive.get_node("Interactables/ToolCompartment")
    _check(compartment.required_flag == "unlocked:tracks_fire_out" and not str(compartment.locked_text).is_empty(), "el compartimento exige el fuego apagado y explica por qué")
    locomotive.free()
    var hub := _room("derailed_train")
    var fires := hub.get_node_or_null("Interactables/Fires")
    _check(fires != null and fires.flag == "unlocked:tracks_fire_out" and not fires.visible_when_set and fires.get_node_or_null("FireCab") != null, "el fuego del hub se apaga a la vista al cortar el combustible")
    var luggage: Interactable = hub.get_node("Interactables/LostLuggage")
    _check("map_tracks" in luggage.content_item_ids and hub.get_node_or_null("Interactables/LostLuggageCase") != null, "el mapa está en una maleta visible")
    hub.free()
    var north := _room("track_north")
    var tunnel_fire := north.get_node_or_null("Interactables/TunnelFire")
    _check(tunnel_fire != null and tunnel_fire.flag == "unlocked:tracks_fire_out", "el fuego del túnel norte también se apaga al cortar el combustible")
    north.free()
    var shed := _room("galpon_carga")
    _check(_count(shed, "fuse_box.gd") == 0 and _count(shed, "container.gd") == 1, "el galpón es sala de recursos: sin tablero, solo la estiba")
    var stock: Interactable = shed.get_node("Interactables/CargoStock")
    _check("ammo_shells" in stock.content_item_ids and "ammo_9mm" in stock.content_item_ids and not ("fuse_10a" in stock.content_item_ids)
        and str(stock.required_flag).is_empty(), "la estiba da munición (sin fusible) y no exige ningún otro paso")
    shed.free()
    var drain := _room("cuarto_drenaje")
    _check(_count(drain, "container.gd") == 0 and _count(drain, "cistern_valve.gd") == 0 and _count(drain, "lever.gd") == 0 and _count(drain, "lever_sequence.gd") == 0,
        "el cuarto de drenaje es solo pasillo del atajo (sin puzle)")
    _check(drain.get_node_or_null("Interactables/Water") == null and drain.get_node_or_null("Interactables/DrainCabinet") == null, "el drenaje no tiene agua interactiva ni gabinete")
    drain.free()
    var house := _room("switch_house")
    _check(_count(house, "lever.gd") == 0 and _count(house, "fuse_box.gd") == 0 and _count(house, "lever_sequence.gd") == 0, "la casa de cambios no tiene puzles")
    _check(house.get_node_or_null("Interactables/Rocket") == null, "la casa de cambios no regala cohetes")
    _check(house.get_node_or_null("Interactables/Switchframe") != null, "el bastidor de los cambios se puede examinar")
    var lamp := house.get_node_or_null("Interactables/PowerLamp")
    _check(lamp != null and lamp.flag == "unlocked:tracks_fire_out", "la lámpara de la caseta se enciende al cortar el fuego")
    house.free()
    var wagon := _room("wagon_interior")
    _check(_count(wagon, "code_lock.gd") == 1 and wagon.get_node_or_null("Interactables/EngineerKey") == null, "la llave del maquinista no está a la vista: va en un estuche con código")
    var case_lock: Interactable = wagon.get_node("Interactables/ToolCaseCode")
    _check(case_lock.puzzle.code == "16008" and wagon.get_node_or_null("Interactables/BrokenClock") == null, "el estuche se abre con el n.º del tren (16008), no con un reloj")
    _check(case_lock.position.y > 0.3, "la cerradura del estuche está a la altura del cojín (visible)")
    var tool_case: Interactable = wagon.get_node("Interactables/ToolCase")
    _check("engineer_key" in tool_case.content_item_ids and "ammo_shells" in tool_case.content_item_ids and "handroll" in tool_case.content_item_ids,
        "el estuche guarda la llave del maquinista, los cartuchos y el handroll")
    _check(wagon.get_node_or_null("Interactables/Handroll") == null, "el handroll del vagón va dentro del estuche (no suelto)")
    var shotgun: Node3D = wagon.get_node("Interactables/CarabinerosShotgun")
    _check(shotgun.position.y > 1.9, "la escopeta está sobre el portaequipaje, a la vista")
    wagon.free()


## Recorre el grafo sin ningún objeto: las puertas de un solo lado y las que piden llave están cerradas hasta ganar el acceso.
func _reachability() -> void:
    var reached := {"track_north": true}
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
                if open:
                    reached[target] = true
                    changed = true
                if door.one_way and door.one_way_origin:
                    opened[door.lock_id] = true     # se abre desde este lado
            room.free()
    for name: String in ROOMS:
        _check(reached.has(name), "alcanzable desde el inicio sin objetos previos: %s" % name)
    # La llave del maquinista exige el código (opcional) pero NO es necesaria: el galpón y el drenaje dan otro camino al paso bajo nivel.
    _check(reached.has("underpass") and reached.has("switch_house"), "el paso bajo nivel se alcanza también por la pasarela y el drenaje (sin la llave)")


## La salida de la casa de cambios exige solo cortar el fuego (una bandera).
func _exit_needs_only_fire() -> void:
    var house := _room("switch_house")
    root.add_child(house)
    var exit: Interactable = house.get_node("Interactables/TrackExit")
    _check(exit.required_flags.size() == 1 and exit.required_flags[0] == "unlocked:tracks_fire_out", "la salida exige solo unlocked:tracks_fire_out")
    GameState.flags.erase("unlocked:tracks_fire_out")
    _check(not exit.call("requirements_met"), "salida cerrada mientras el fuego arde")
    GameState.set_flag("unlocked:tracks_fire_out")
    _check(exit.call("requirements_met"), "salida abierta al cortar el fuego")
    GameState.flags.erase("unlocked:tracks_fire_out")
    house.queue_free()
