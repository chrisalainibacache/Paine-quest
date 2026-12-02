extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 4 no lineal (La Maestranza): hub en el patio de herramientas, tres alas con su sello (azul, rojo, verde),
## cada ala se resuelve con objetos de su propia ala, dos sellos cualesquiera abren el puesto sanitario y los tres el portón del patio de maniobras.
## Uso: godot --headless --path . -s res://tests/chapter4_test.gd

const DIR := "res://levels/maestranza/"
const ROOMS := ["maestranza_acceso", "maestranza_guardia", "patio_herramientas", "maestranza_oficina", "maestranza_enfermeria", "maestranza_vestuario",
    "maestranza_pasillo_cuarentena", "maestranza_cuarentena_tomas", "maestranza_taller", "maestranza_cuarto_herramientas", "maestranza_fosa",
    "maestranza_puesto_sanitario", "patio_maniobras"]
## Objetos que exige cada sello y salas de su ala: cada objeto debe estar en un contenedor de SU ala (los sellos no se cruzan).
const WINGS := {
    "azul": [["maestranza_guardia", "maestranza_oficina"], ["maestranza_llave_oficina", "maestranza_sello_goma"]],
    "rojo": [["maestranza_enfermeria", "maestranza_vestuario", "maestranza_pasillo_cuarentena"], ["maestranza_llave_cuarentena"]],
    "verde": [["maestranza_taller", "maestranza_cuarto_herramientas", "maestranza_fosa"],
        ["maestranza_fusible_a", "maestranza_fusible_b", "manivela", "eje_oxidado"]],
}


func _run() -> void:
    GameState.new_game()
    _structure()
    _wings_are_independent()
    _reachability()
    _seal_counter()
    _exit_requirements()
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
    var hub := _room("patio_herramientas")
    var map_box: Interactable = hub.get_node("Interactables/MapCabinet")
    _check("map_maestranza" in map_box.content_item_ids and str(map_box.required_flag).is_empty(), "hub: el mapa está en el archivador, sin requisitos")
    hub.free()
    var office := _room("maestranza_oficina")
    var code: Interactable = office.get_node("Interactables/AdminControl")
    _check(code.puzzle.code == "0427", "ala A: el control administrativo usa el código 0427 (llegada del convoy: 4:10 + 17 min)")
    var cabinet: Interactable = office.get_node("Interactables/OfficeCabinet")
    _check(cabinet.key_item != null and cabinet.key_item.id == "maestranza_llave_oficina", "ala A: el archivador exige la llave de la oficina")
    var validate: Interactable = office.get_node("Interactables/ValidateParte")
    _check(validate.required_flag == "unlocked:maestranza_parte_habilitado" and validate.unlock_id == "maestranza_sello_azul", "ala A: validar el parte da el sello azul y exige el código")
    office.free()
    var corridor := _room("maestranza_pasillo_cuarentena")
    _check(_count(corridor, "lever_sequence.gd") == 1 and _count(corridor, "lever.gd") == 3 and _count(corridor, "fuse_box.gd") == 1, "ala B: el pasillo tiene el control y las tres palancas del cierre")
    var lever: Interactable = corridor.get_node("Interactables/LeverCierre")
    _check(lever.required_flag == "unlocked:maestranza_control_cuarentena" and lever.unlock_id == "maestranza_sello_rojo", "ala B: las palancas exigen abrir el control y dan el sello rojo")
    _check(corridor.get_node_or_null("Interactables/SealedNosWagon") != null, "el vagón del Centro de Nos sigue sellado (puerta sin destino)")
    var seal_door: Door = corridor.get_node("Interactables/SealedNosWagon")
    _check(seal_door.target_room.is_empty(), "el precinto no lleva a ninguna sala: el vagón no se abre")
    corridor.free()
    var tomas := _room("maestranza_cuarentena_tomas")
    var care: Interactable = tomas.get_node("Interactables/TomasCare")
    _check(care.puzzle.required_items.has("maestranza_suero"), "Tomás: se le ayuda con el suero")
    tomas.free()
    var shop := _room("maestranza_taller")
    var board: Interactable = shop.get_node("Interactables/MainBoard")
    _check(board.puzzle.required_items.size() == 2 and board.unlock_id == "maestranza_energia", "ala C: el tablero pide los dos fusibles y da la energía")
    shop.free()
    var pit := _room("maestranza_fosa")
    _check(pit.get_node_or_null("Interactables/ServicePanel") == null, "ala C: la fosa ya no pide llave de panel")
    var lever_c: Interactable = pit.get_node("Interactables/LeverDesvio")
    _check(lever_c.required_flag == "unlocked:maestranza_energia" and pit.get_node("Interactables/LeverBloqueo").required_flag == "unlocked:maestranza_energia", "ala C: las palancas de la fosa exigen la energía del taller")
    _check(lever_c.unlock_id == "maestranza_sello_verde" and _count(pit, "lever.gd") == 2, "ala C: desvío y bloqueo dan el sello verde")
    pit.free()
    var guard := _room("maestranza_guardia")
    var radio_cab: Interactable = guard.get_node("Interactables/RadioCabinet")
    var supply_cab: Interactable = guard.get_node("Interactables/SupplyCabinet")
    _check(radio_cab.key_item != null and radio_cab.key_item.id == "maestranza_llave_oficina" and str(radio_cab.required_flag).is_empty(), "garita: el gabinete de la radio se abre con la llave administrativa, sin sello")
    _check(supply_cab.key_item != null and supply_cab.lock_id == radio_cab.lock_id, "garita: los dos gabinetes comparten la cerradura de la llave administrativa")
    var admin_key := load("res://data/items/maestranza_llave_oficina.tres") as ItemData
    _check(admin_key.lock_ids.has("maestranza_archivador_oficina") and admin_key.lock_ids.has("maestranza_gabinete_garita"), "la llave administrativa abre el archivador y los gabinetes")
    _check(guard.get_node_or_null("Interactables/ReceptionBoardLook") != null, "garita: la pizarra de recepción da el trayecto de 17 min")
    guard.free()
    var post := _room("maestranza_puesto_sanitario")
    _check(post.get_node_or_null("Interactables/Typewriter") != null and post.get_node_or_null("Interactables/StorageChest") != null, "puesto sanitario: máquina de escribir y baúl para guardar")
    post.free()
    var vest := _room("maestranza_vestuario")
    _check(str(vest.get_node("Interactables/LightLocker").required_flag).is_empty() and vest.get_node("Interactables/WorkerTestimony").get_script().resource_path.ends_with("note.gd"), "vestuario: casillero sin electricidad y testimonio como documento")
    vest.free()
    var tools_room := _room("maestranza_cuarto_herramientas")
    var chest: Interactable = tools_room.get_node("Interactables/ToolChest")
    _check(chest.content_item_ids.size() == 1 and chest.content_item_ids[0] == "manivela", "cuarto de herramientas: la caja solo guarda la manivela")
    tools_room.free()
    var recipe := load("res://data/recipes/manivela_eje.tres") as RecipeData
    _check(recipe != null and recipe.result_item.id == "manija_reja", "ala C: manivela + eje oxidado = manija de la reja")


## Cada objeto de un sello está en un contenedor de su propia ala (nunca en otra): los sellos son independientes.
func _wings_are_independent() -> void:
    var location := {}
    for room_name: String in ROOMS:
        var room := _room(room_name)
        for node in room.find_children("*", "Interactable", true, false):
            if node.get_script().resource_path.ends_with("container.gd"):
                for item_id: String in node.content_item_ids:
                    location[item_id] = room_name
        room.free()
    for seal: String in WINGS:
        var rooms: Array = WINGS[seal][0]
        for item_id: String in WINGS[seal][1]:
            _check(location.has(item_id) and rooms.has(location[item_id]), "sello %s: %s está en su propia ala (%s)" % [seal, item_id, str(location.get(item_id, "NO ESTÁ"))])


## Recorre el grafo con un conjunto de banderas: puestos y portones se abren solo con los sellos correspondientes.
func _reach(flags: Dictionary) -> Dictionary:
    var reached := {"maestranza_acceso": true}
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
        if name != "maestranza_puesto_sanitario" and name != "patio_maniobras":
            _check(none.has(name), "alcanzable desde el inicio sin sellos ni objetos previos: %s" % name)
    _check(not none.has("maestranza_puesto_sanitario") and not none.has("patio_maniobras"), "sin sellos no se llega al puesto sanitario ni al patio de maniobras")
    var two := _reach({"unlocked:maestranza_dos_sellos": true})
    _check(two.has("maestranza_puesto_sanitario") and not two.has("patio_maniobras"), "con dos sellos se abre el puesto sanitario pero no el portón del patio")
    var three := _reach({"unlocked:maestranza_dos_sellos": true, "unlocked:maestranza_tres_sellos": true})
    _check(three.has("patio_maniobras"), "con los tres sellos se llega al patio de maniobras")


## Dos sellos cualesquiera -> «dos sellos»; los tres -> «tres sellos» (en cualquier orden, A→B→C y C→B→A).
func _seal_counter() -> void:
    var seals := ["unlocked:maestranza_sello_azul", "unlocked:maestranza_sello_rojo", "unlocked:maestranza_sello_verde"]
    for order in [[0, 1, 2], [2, 1, 0], [1, 2, 0]]:
        for f in seals + ["unlocked:maestranza_dos_sellos", "unlocked:maestranza_tres_sellos"]:
            GameState.flags.erase(f)
        GameState.set_flag(seals[order[0]])
        _check(not GameState.has_flag("unlocked:maestranza_dos_sellos"), "un sello no abre el puesto sanitario (orden %s)" % str(order))
        GameState.set_flag(seals[order[1]])
        _check(GameState.has_flag("unlocked:maestranza_dos_sellos") and not GameState.has_flag("unlocked:maestranza_tres_sellos"), "dos sellos abren el puesto sanitario (orden %s)" % str(order))
        GameState.set_flag(seals[order[2]])
        _check(GameState.has_flag("unlocked:maestranza_tres_sellos"), "tres sellos abren el portón (orden %s)" % str(order))
    for f in seals + ["unlocked:maestranza_dos_sellos", "unlocked:maestranza_tres_sellos"]:
        GameState.flags.erase(f)


## La salida del capítulo exige haber vencido al jefe y haber visto a Paz.
func _exit_requirements() -> void:
    var yard := _room("patio_maniobras")
    root.add_child(yard)
    var exit: Interactable = yard.get_node("Interactables/TrackExit")
    for f in ["unlocked:maestranza_jefe", "talked:paz"]:
        GameState.flags.erase(f)
    _check(not exit.call("requirements_met"), "la salida a la vía está cerrada al principio")
    GameState.set_flag("unlocked:maestranza_jefe")
    _check(not exit.call("requirements_met"), "vencer al jefe no basta: falta ver a Paz")
    GameState.set_flag("talked:paz")
    _check(exit.call("requirements_met"), "con el jefe vencido y Paz vista se abre la salida")
    for f in ["unlocked:maestranza_jefe", "talked:paz"]:
        GameState.flags.erase(f)
    yard.queue_free()
