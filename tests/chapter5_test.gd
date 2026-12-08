extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 5 (Centro de Nos): sin puzles. Hub en el atrio; la única llave (la del preaislamiento, en el armario
## de módulos del control de contención) abre el camino al jefe final. El arma nueva es la bazuca, en el vagón junto a un soldado muerto.
## Uso: godot --headless --path . -s res://tests/chapter5_test.gd

const DIR := "res://levels/centro_nos/"
const ROOMS := ["nos_atrio", "nos_laboratorio_humedo", "nos_archivo", "nos_sala_muestras", "nos_enfermeria", "nos_quirofano", "nos_mortuorio", "nos_camara_fria",
    "nos_celdas", "nos_control_contencion", "nos_transferencia", "nos_anden_vagon", "nos_pasillo_tecnico", "nos_preaislamiento", "nos_sala_aislamiento"]

func _run() -> void:
    GameState.new_game()
    _structure()
    _reachability()
    _panel_and_exit()
    _revision()
    _finish()


func _room(name: String) -> Node:
    return (load(DIR + name + ".tscn") as PackedScene).instantiate()


func _count(room: Node, script_name: String) -> int:
    var n := 0
    for node in room.find_children("*", "Interactable", true, false):
        if node.get_script().resource_path.ends_with(script_name):
            n += 1
    return n


func _structure() -> void:
    for name: String in ROOMS:
        var room := _room(name)
        for script_name in ["lever.gd", "lever_sequence.gd", "fuse_box.gd", "code_lock.gd"]:
            _check(_count(room, script_name) == 0, "%s no tiene %s" % [name, script_name])
        for node in room.find_children("*", "Interactable", true, false):
            if node.get_script().resource_path.ends_with("container.gd"):
                _check(str(node.required_flag).is_empty() and node.key_item == null, "%s/%s se registra sin condiciones" % [name, node.name])
        for door: Door in room.find_children("*", "Door", true, false):
            if door.key_item != null:
                _check(door.key_item.id == "nos_llave_preaislamiento" and door.target_room.ends_with("nos_preaislamiento.tscn"),
                    "%s/%s: la única puerta con llave es la del preaislamiento" % [name, door.name])
        room.free()
    var hub := _room("nos_atrio")
    var map_box: Interactable = hub.get_node("Interactables/MapCabinet")
    _check("map_nos" in map_box.content_item_ids, "atrio: el mapa está en el archivador")
    _check(hub.get_node_or_null("Interactables/Paz") != null, "atrio: Paz espera aquí (no es seguidora)")
    var pre_door: Door = hub.get_node("Interactables/Doornos_preaislamiento")
    _check(pre_door.key_item != null and not pre_door.requires_flag, "atrio: la puerta al preaislamiento pide solo su llave")
    hub.free()
    var control := _room("nos_control_contencion")
    var modules: Interactable = control.get_node("Interactables/ModuleCabinet")
    _check(modules.content_item_ids.has("nos_llave_preaislamiento"), "ala C: el armario de módulos guarda la llave del preaislamiento")
    control.free()
    var wagon := _room("nos_anden_vagon")
    var seal: Interactable = wagon.get_node("Interactables/Seal")
    _check(seal.content_item_ids.has("bazooka") and seal.content_item_ids.has("ammo_rockets"), "el vagón guarda la bazuca y los cohetes")
    var escort: Node3D = wagon.get_node("Enemies/Escort")
    _check(escort.start_state == "corpse" and escort.position.distance_to(seal.position) < 2.0, "la bazuca está junto al soldado de la escolta, muerto")
    wagon.free()
    var arena := _room("nos_sala_aislamiento")
    _check(arena.get_node_or_null("FinalBoss") != null and arena.get_node_or_null("BossEncounter") != null, "sala de aislamiento: jefe final en tres fases")
    _check(_count(arena, "boss_hazard.gd") == 3, "sala de aislamiento: tres palancas de compuerta")
    arena.free()


func _reach(flags: Dictionary) -> Dictionary:
    var reached := {"nos_atrio": true}
    var keys := {}
    var opened := {}
    var changed := true
    while changed:
        changed = false
        for name: String in reached.keys():
            var room := _room(name)
            for node in room.find_children("*", "Interactable", true, false):
                if node.get_script().resource_path.ends_with("container.gd") and (str(node.required_flag).is_empty() or flags.has(node.required_flag)):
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
                if door.requires_flag and not flags.has("unlocked:" + door.lock_id):
                    open = false
                if open:
                    reached[target] = true
                    changed = true
                if door.one_way and door.one_way_origin:
                    opened[door.lock_id] = true
            room.free()
    return reached


func _reachability() -> void:
    var none := _reach({})
    for name: String in ROOMS:
        if name != "nos_sala_aislamiento":
            _check(none.has(name), "alcanzable desde el inicio sin banderas: %s" % name)
    var after_boss := _reach({"unlocked:nos_jefe": true})
    _check(after_boss.has("nos_sala_aislamiento"), "la sala del jefe final se alcanza")


func _panel_and_exit() -> void:
    var arena := _room("nos_sala_aislamiento")
    root.add_child(arena)
    var exit: Interactable = arena.get_node("Interactables/Exit")
    GameState.flags.erase("unlocked:nos_jefe_derrotado")
    _check(not exit.call("requirements_met"), "la salida del capítulo 5 está cerrada hasta vencer al jefe final")
    GameState.set_flag("unlocked:nos_jefe_derrotado")
    _check(exit.call("requirements_met"), "con el jefe final vencido se abre la salida")
    GameState.flags.erase("unlocked:nos_jefe_derrotado")
    arena.queue_free()


## Guardado antes del jefe y provisiones.
func _revision() -> void:
    var pre := _room("nos_preaislamiento")
    _check(pre.get_node_or_null("Interactables/Typewriter") != null and pre.get_node_or_null("Interactables/StorageChest") != null, "preaislamiento: máquina de escribir y baúl para guardar antes del jefe")
    var cart: Interactable = pre.get_node("Interactables/EmergencyCart")
    _check(cart.content_item_ids.has("ammo_rockets") and cart.content_item_ids.has("ammo_9mm"), "preaislamiento: el carro de emergencia reúne las provisiones")
    _check(pre.get_node_or_null("Interactables/RosaRecord") != null, "preaislamiento: registro de personal de Rosa")
    pre.free()
    var hub := _room("nos_atrio")
    _check(str(hub.get_node("Interactables/CintaFinalPaz").required_flag).is_empty(), "atrio: la cinta de Paz se escucha sin condiciones")
    hub.free()
    for gone in ["nos_llave_archivo", "nos_llave_frio", "nos_llave_celda", "nos_llave_paso_investigacion"]:
        _check(not FileAccess.file_exists("res://data/items/%s.tres" % gone), "ya no existe el objeto de puzle %s" % gone)
