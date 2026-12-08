extends "res://tests/test_case.gd"
## Prueba (headless) del capítulo 4 (La Maestranza): sin puzles. Hub en el patio de herramientas; la única llave (la del portón,
## en el tablero de la garita) abre el patio de maniobras del jefe. El arma nueva es el lanzagranadas, junto a un soldado muerto del taller.
## Uso: godot --headless --path . -s res://tests/chapter4_test.gd

const DIR := "res://levels/maestranza/"
const ROOMS := ["maestranza_acceso", "maestranza_guardia", "patio_herramientas", "maestranza_oficina", "maestranza_enfermeria", "maestranza_vestuario",
    "maestranza_pasillo_cuarentena", "maestranza_cuarentena_tomas", "maestranza_taller", "maestranza_cuarto_herramientas", "maestranza_fosa",
    "maestranza_puesto_sanitario", "patio_maniobras"]
func _run() -> void:
    GameState.new_game()
    _structure()
    _reachability()
    _exit_requirements()
    await _yard_hazards()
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
                _check(door.key_item.id == "maestranza_llave_porton" and door.target_room.ends_with("patio_maniobras.tscn"),
                    "%s/%s: la única puerta con llave es el portón de maniobras" % [name, door.name])
        _check(room.find_child("PowerLamp", true, false) == null, "%s no tiene la luz de red muerta" % name)
        room.free()
    var hub := _room("patio_herramientas")
    var map_box: Interactable = hub.get_node("Interactables/MapCabinet")
    _check("map_maestranza" in map_box.content_item_ids, "hub: el mapa está en el archivador")
    hub.free()
    var guard := _room("maestranza_guardia")
    _check("maestranza_llave_porton" in guard.get_node("Interactables/KeyBoard").content_item_ids, "garita: el tablero de llaves guarda la llave del portón")
    _check(guard.get_node("Interactables/PazTape1").required_flag.is_empty(), "garita: la grabación de Paz se escucha sin instalar nada")
    guard.free()
    var corridor := _room("maestranza_pasillo_cuarentena")
    var seal_door: Door = corridor.get_node("Interactables/SealedNosWagon")
    _check(seal_door.target_room.is_empty(), "el precinto no lleva a ninguna sala: el vagón no se abre")
    corridor.free()
    var tomas := _room("maestranza_cuarentena_tomas")
    var care: Interactable = tomas.get_node("Interactables/TomasCare")
    _check(care.sets_flag == "unlocked:maestranza_tomas_ayudado", "Tomás: hablar con él marca la ayuda que Paz recuerda en el jefe final")
    tomas.free()
    var shop := _room("maestranza_taller")
    var launcher: Node3D = shop.get_node("Interactables/GrenadeLauncher")
    var soldier: Node3D = shop.get_node("Enemies/DeadSoldier")
    _check(launcher.item.id == "grenade_launcher" and soldier.start_state == "corpse" and launcher.position.distance_to(soldier.position) < 1.8,
        "taller: el lanzagranadas está junto a un soldado muerto")
    _check(shop.get_node("Interactables/Grenades").item.id == "ammo_grenades", "taller: las granadas están al lado del lanzagranadas")
    shop.free()
    var post := _room("maestranza_puesto_sanitario")
    _check(post.get_node_or_null("Interactables/Typewriter") != null and post.get_node_or_null("Interactables/StorageChest") != null, "puesto sanitario: máquina de escribir y baúl para guardar")
    post.free()
    for gone in ["maestranza_llave_oficina", "maestranza_suero", "maestranza_fusible_a", "maestranza_llave_rejilla"]:
        _check(not FileAccess.file_exists("res://data/items/%s.tres" % gone), "ya no existe el objeto de puzle %s" % gone)


## Recorre el grafo con un conjunto de banderas (las llaves se recogen de los contenedores alcanzados).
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
        _check(none.has(name), "alcanzable desde el inicio sin banderas: %s" % name)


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


## El patio tiene palanca de desvío y barril de combustible que hieren al jefe (una vez cada uno).
func _yard_hazards() -> void:
    var yard := _room("patio_maniobras")
    root.add_child(yard)
    var lever: Interactable = yard.get_node("Interactables/DesvioLever")
    var barrel: Interactable = yard.get_node("Interactables/FuelBarrel")
    _check(lever.get("boss_group") == "cap4_boss" and barrel.get("boss_group") == "cap4_boss", "patio: los peligros apuntan al jefe del capítulo 4")
    _check(yard.get_node("BossEncounter").get("boss_group") == "cap4_boss", "patio: el jefe se agrega al grupo de los peligros")
    _check(lever.prompt == "ACCIONAR DESVÍO" and barrel.prompt == "PRENDER BARRIL DE COMBUSTIBLE", "patio: textos propios de la palanca y el barril")
    _check(lever.can_interact() and barrel.can_interact(), "patio: los peligros empiezan disponibles")
    yard.queue_free()
