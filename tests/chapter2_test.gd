extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 2: sin puzles. Una sola llave (la del maquinista, en el estuche del vagón) abre el galpón de
## carga; el arma nueva es el Mauser del sargento Rojas (milicia), sobre el portaequipaje. El fuego del tren arde siempre (escenografía).
## Uso: godot --headless --path . -s res://tests/chapter2_test.gd

const DIR := "res://levels/tracks/"
const ROOMS := ["track_north", "derailed_train", "sala_locomotora", "wagon_interior", "convoy_side", "galpon_carga",
    "pasarela_convoy", "cuarto_drenaje", "underpass", "switch_house", "vagon_reventado"]


func _run() -> void:
    GameState.new_game()
    _no_puzzles()
    _ambushes()
    _reachability()
    _exit_is_free()
    _finish()


func _room(name: String) -> Node:
    return (load(DIR + name + ".tscn") as PackedScene).instantiate()


func _count(room: Node, script_name: String) -> int:
    var n := 0
    for node in room.find_children("*", "Interactable", true, false):
        if node.get_script().resource_path.ends_with(script_name):
            n += 1
    return n


## Ninguna sala del capítulo tiene puzles: el fuego es escenografía, el estuche está abierto y el Mauser está a la vista.
func _no_puzzles() -> void:
    for name: String in ROOMS:
        var room := _room(name)
        for script_name in ["lever.gd", "lever_sequence.gd", "fuse_box.gd", "code_lock.gd", "cistern_valve.gd"]:
            _check(_count(room, script_name) == 0, "%s no tiene %s" % [name, script_name])
        for node in room.find_children("*", "Interactable", true, false):
            if node.get_script().resource_path.ends_with("container.gd"):
                _check(str(node.required_flag).is_empty(), "%s/%s se registra sin condiciones" % [name, node.name])
        room.free()
    var hub := _room("derailed_train")
    var fires: Node = hub.get_node_or_null("Interactables/Fires")
    _check(fires != null and fires.get_script() == null and fires.get_node_or_null("FireCab") != null, "el fuego del hub arde siempre (sin bandera)")
    var luggage: Interactable = hub.get_node("Interactables/LostLuggage")
    _check("map_tracks" in luggage.content_item_ids and hub.get_node_or_null("Interactables/LostLuggageCase") != null, "el mapa está en una maleta visible")
    hub.free()
    var north := _room("track_north")
    _check(north.get_node_or_null("Interactables/TunnelFire") != null and north.get_node("Interactables/TunnelFire").get_script() == null,
        "el fuego del túnel norte arde siempre")
    var arrival := north.get_node_or_null("Interactables/SceneVeniaDetras") as LiveCue
    var turn_back := north.get_node_or_null("Interactables/TunnelNoReturn")
    _check(turn_back != null and "No debo volver por ahí" in turn_back.lines[0] and "La criatura ya viene. Debo irme" in turn_back.lines[1],
        "el túnel oeste queda abierto e Isabella dice por qué no vuelve")
    _check(arrival != null and arrival.on_arrival and arrival.id == "venia_detras", "el capítulo 2 abre con «El que venía detrás»")
    north.free()
    var shed := _room("galpon_carga")
    var stock: Interactable = shed.get_node("Interactables/CargoStock")
    _check("ammo_shells" in stock.content_item_ids and "ammo_9mm" in stock.content_item_ids, "la estiba del galpón da munición")
    shed.free()
    var house := _room("switch_house")
    _check(house.get_node_or_null("Interactables/PowerLamp") == null and house.get_node_or_null("Interactables/Switchframe") != null,
        "la casa de cambios no depende de ninguna bandera")
    house.free()
    var wagon := _room("wagon_interior")
    var tool_case: Interactable = wagon.get_node("Interactables/ToolCase")
    _check("engineer_key" in tool_case.content_item_ids, "el estuche del conductor guarda la llave del maquinista")
    var mauser: Node3D = wagon.get_node("Interactables/CarabinerosMauser")
    _check(mauser.item.id == "mauser" and mauser.position.y > 1.9, "el Mauser está sobre el portaequipaje, a la vista")
    var rojas: Node3D = wagon.get_node("Enemies/Rojas")
    _check(rojas.start_state == "dying" and rojas.corpse_pose == "sit_seat" and rojas.get_node("Survivor").gives_item == ""
        and rojas.get_node("Survivor").rise_flag == "puzzle:cap2_tool_case:container_searched" and rojas.get_node("Survivor").rise_after_s == 40.0,
        "el sargento Rojas está moribundo, sentado bajo su Mauser (no entrega nada; se levanta con el estallido 1)")
    wagon.free()


## Emboscadas: 3 infectados en el coche al sacar la llave del estuche; 2 en el paso bajo nivel al cruzar la mitad.
func _ambushes() -> void:
    var wagon := _room("wagon_interior")
    var burst := "puzzle:cap2_tool_case:container_searched"
    var n := 0
    for e in wagon.get_node("Enemies").get_children():
        if e.appear_flag == burst:
            n += 1
    _check(n == 3, "coche: 3 infectados esperan la llave del estuche (hay %d)" % n)
    _check(wagon.get_node("StoryEstallido").play_now and wagon.get_node("StoryEstallido").requires_flag == burst, "coche: el texto del estallido suena al sacar la llave")
    wagon.free()
    var under := _room("underpass")
    var zone: Area3D = under.get_node("MidZone")
    n = 0
    for e in under.get_node("Enemies").get_children():
        if e.appear_flag == zone.sets_flag:
            n += 1
    _check(n == 2 and not zone.sets_flag.is_empty(), "paso bajo nivel: 2 infectados aparecen al cruzar la mitad (hay %d)" % n)
    under.free()


## Desde el inicio se llega a todo; sin la llave del maquinista el recorrido se corta en el patio (era posible terminar sin ella).
func _reachability() -> void:
    var reached := _reach("")
    for name: String in ROOMS:
        _check(reached.has(name), "alcanzable desde el inicio sin objetos previos: %s" % name)
    var without_key := _reach("engineer_key")
    for name: String in ["galpon_carga", "pasarela_convoy", "cuarto_drenaje", "underpass", "switch_house", "vagon_reventado"]:
        _check(not without_key.has(name), "sin la llave del maquinista no se llega a: %s" % name)


## Recorre el grafo sin ningún objeto: las puertas de un solo lado y las que piden llave están cerradas hasta ganar el acceso.
## `missing` = objeto que nunca se encuentra.
func _reach(missing: String) -> Dictionary:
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
                        if item != null and item.kind == ItemData.Kind.KEY and item_id != missing and not keys.has(item.id):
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
    return reached


## La lista del vagón (fin del capítulo 2) no exige banderas.
func _exit_is_free() -> void:
    var house := _room("vagon_reventado")
    root.add_child(house)
    var exit: Interactable = house.get_node("Interactables/TrackExit")
    _check(exit.required_flags.is_empty() and exit.call("requirements_met"), "la salida del capítulo 2 está libre")
    house.queue_free()
