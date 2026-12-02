extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 5 (Centro de Nos): hub en el atrio, tres alas independientes con su llave de paso, el panel exige las tres llaves,
## todas las salas se alcanzan sin objetos previos (salvo el preaislamiento), la sala del jefe final y su salida.
## Uso: godot --headless --path . -s res://tests/chapter5_test.gd

const DIR := "res://levels/centro_nos/"
const ROOMS := ["nos_atrio", "nos_laboratorio_humedo", "nos_archivo", "nos_sala_muestras", "nos_enfermeria", "nos_quirofano", "nos_mortuorio", "nos_camara_fria",
    "nos_celdas", "nos_control_contencion", "nos_transferencia", "nos_anden_vagon", "nos_pasillo_tecnico", "nos_preaislamiento", "nos_sala_aislamiento"]
const WINGS := {
    "investigacion": [["nos_laboratorio_humedo", "nos_archivo", "nos_sala_muestras"],
        ["nos_llave_archivo", "nos_sello_custodia", "nos_tubo_esteril", "nos_muestra_elias", "nos_llave_paso_investigacion"]],
    "atencion": [["nos_enfermeria", "nos_quirofano", "nos_mortuorio", "nos_camara_fria"],
        ["nos_llave_frio", "nos_tarjeta_cierre", "nos_fusible_frio", "nos_llave_paso_atencion"]],
    "contencion": [["nos_celdas", "nos_control_contencion", "nos_transferencia", "nos_anden_vagon"],
        ["nos_llave_celda", "nos_modulo_enclavamiento", "nos_cinta_codigo", "nos_acoplador", "nos_llave_paso_contencion"]],
}


func _run() -> void:
    GameState.new_game()
    _structure()
    _wings_are_independent()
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
    var hub := _room("nos_atrio")
    var panel: Interactable = hub.get_node("Interactables/KeysPanel")
    _check(panel.puzzle.required_items.size() == 3 and panel.unlock_id == "nos_tres_llaves", "atrio: el panel exige las tres llaves de paso y activa nos_tres_llaves")
    var map_box: Interactable = hub.get_node("Interactables/MapCabinet")
    _check("map_nos" in map_box.content_item_ids and str(map_box.required_flag).is_empty(), "atrio: el mapa está en el archivador, sin requisitos")
    _check(hub.get_node_or_null("Interactables/Paz") != null, "atrio: Paz espera aquí (no es seguidora)")
    var pre_door: Door = hub.get_node("Interactables/Doornos_preaislamiento")
    _check(pre_door.requires_flag and pre_door.lock_id == "nos_tres_llaves", "atrio: la puerta al preaislamiento exige solo nos_tres_llaves")
    hub.free()
    var archive := _room("nos_archivo")
    var code: Interactable = archive.get_node("Interactables/DrawerLock")
    _check(code.puzzle.code == "1708", "ala A: el cajón de custodia usa el código 1708 (día y mes de ingreso)")
    archive.free()
    var cold := _room("nos_camara_fria")
    var thermal: Interactable = cold.get_node("Interactables/ThermalCabinet")
    _check(thermal.key_item != null and thermal.key_item.id == "nos_llave_frio" and thermal.lock_id == "nos_armario_frio", "ala B: el fusible está en el armario que abre la llave de frío")
    var key_item := load("res://data/items/nos_llave_frio.tres") as ItemData
    _check(key_item.lock_ids.has("nos_frio") and key_item.lock_ids.has("nos_armario_frio"), "ala B: la llave de frío no se consume hasta abrir puerta y armario")
    cold.free()
    var control := _room("nos_control_contencion")
    _check(_count(control, "lever_sequence.gd") == 1 and _count(control, "lever.gd") == 3, "ala C: el control tiene la secuencia aislar → liberar → confirmar")
    var lever: Interactable = control.get_node("Interactables/LeverAislar")
    _check(lever.required_flag == "unlocked:nos_enclavamiento_listo" and lever.unlock_id == "nos_llave_contencion", "ala C: las palancas exigen el tablero de enclavamiento y dan la llave de contención")
    control.free()
    var wagon := _room("nos_anden_vagon")
    var seal: Interactable = wagon.get_node("Interactables/Seal")
    _check(seal.content_item_ids.size() == 1 and seal.content_item_ids[0] == "nos_muestra_vagon", "el vagón solo contiene la muestra en el contenedor roto")
    wagon.free()
    var recipe := load("res://data/recipes/nos_cinta.tres") as RecipeData
    _check(recipe != null and recipe.result_item.id == "nos_cinta_calibrada", "receta: cinta de calibración + acoplador = cinta acoplada")
    var arena := _room("nos_sala_aislamiento")
    _check(arena.get_node_or_null("FinalBoss") != null and arena.get_node_or_null("BossEncounter") != null, "sala de aislamiento: jefe final en tres fases")
    _check(_count(arena, "boss_hazard.gd") == 3, "sala de aislamiento: tres palancas de compuerta")
    arena.free()


func _wings_are_independent() -> void:
    var location := {}
    for room_name: String in ROOMS:
        var room := _room(room_name)
        for node in room.find_children("*", "Interactable", true, false):
            if node.get_script().resource_path.ends_with("container.gd"):
                for item_id: String in node.content_item_ids:
                    location[item_id] = room_name
        room.free()
    for wing: String in WINGS:
        var rooms: Array = WINGS[wing][0]
        for item_id: String in WINGS[wing][1]:
            _check(location.has(item_id) and rooms.has(location[item_id]), "ala %s: %s está en su propia ala (%s)" % [wing, item_id, str(location.get(item_id, "NO ESTÁ"))])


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
        if name != "nos_preaislamiento" and name != "nos_sala_aislamiento":
            _check(none.has(name), "alcanzable desde el inicio sin objetos previos: %s" % name)
    _check(not none.has("nos_preaislamiento"), "sin las tres llaves no se llega al preaislamiento")
    var three := _reach({"unlocked:nos_tres_llaves": true})
    _check(three.has("nos_preaislamiento") and three.has("nos_sala_aislamiento"), "con las tres llaves se llega a la sala de aislamiento")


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


## Revisión de puzles (§6 de docs/REVISION_PUZLES_OPUS.md): guardado antes del jefe, llave del archivo, custodia con muestra, tablero clínico de dos piezas.
func _revision() -> void:
    var pre := _room("nos_preaislamiento")
    _check(pre.get_node_or_null("Interactables/Typewriter") != null and pre.get_node_or_null("Interactables/StorageChest") != null, "preaislamiento: máquina de escribir y baúl para guardar antes del jefe")
    var cart: Interactable = pre.get_node("Interactables/EmergencyCart")
    _check(cart.content_item_ids.size() == 6 and cart.content_item_ids.has("ammo_9mm"), "preaislamiento: el carro de emergencia reúne las provisiones")
    var loose := 0
    for node in pre.get_node("Interactables").get_children():
        if node.get_script() != null and node.get_script().resource_path.ends_with("pickup.gd") and str(node.name).begins_with("Last"):
            loose += 1
    _check(loose == 0, "preaislamiento: no quedan provisiones tiradas en el piso")
    _check(pre.get_node_or_null("Interactables/RosaRecord") != null, "preaislamiento: registro de personal de Rosa")
    pre.free()
    var hub := _room("nos_atrio")
    var tape: Interactable = hub.get_node("Interactables/CintaFinalPaz")
    _check(tape.required_flag == "unlocked:nos_tres_llaves", "atrio: la cinta de Paz aparece con las tres llaves")
    _check(hub.get_node_or_null("Interactables/PazLegs") == null and hub.get_node_or_null("Props/PazTorso") == null, "atrio: Paz ya no es una figura de bloques")
    hub.free()
    var lab := _room("nos_laboratorio_humedo")
    var to_archive: Door = lab.get_node("Interactables/Doornos_archivo")
    var to_samples: Door = lab.get_node("Interactables/Doornos_sala_muestras")
    _check(to_archive.key_item != null and to_archive.key_item.id == "nos_llave_archivo", "ala A: la llave del archivo abre laboratorio -> archivo")
    _check(to_samples.key_item == null, "ala A: la sala de muestras no pide llave")
    lab.free()
    var samples := _room("nos_sala_muestras")
    var board: Interactable = samples.get_node("Interactables/CustodyBoard")
    _check(board.puzzle.required_items.size() == 3 and board.puzzle.required_items.has("nos_muestra_elias"), "ala A: el tablero de custodia exige muestra, tubo y sello")
    var bio: Interactable = samples.get_node("Interactables/BioCabinet")
    _check(str(bio.required_flag).is_empty(), "ala A: la muestra de Elías se toma del armario sin requisitos")
    samples.free()
    var cold := _room("nos_camara_fria")
    var clinic: Interactable = cold.get_node("Interactables/ClinicBoard")
    _check(clinic.puzzle.required_items.size() == 2, "ala B: el tablero clínico pide solo tarjeta y fusible")
    cold.free()
    var surgery := _room("nos_quirofano")
    var spare: Interactable = surgery.get_node("Interactables/ServiceSpare")
    _check(spare.content_item_ids.size() == 1 and spare.content_item_ids[0] == "nos_tarjeta_cierre", "ala B: la tarjeta está en el cajón del tablero de servicio")
    surgery.free()
    _check(not FileAccess.file_exists("res://data/items/nos_pinza_quirurgica.tres"), "ala B: la pinza quirúrgica ya no existe")
    var yard := _room("nos_anden_vagon")
    var seal: Interactable = yard.get_node("Interactables/Seal")
    _check(seal.prompt == "ROMPER PRECINTO" and not str(seal.locked_text).is_empty(), "ala C: el precinto dice qué falta")
    yard.free()
