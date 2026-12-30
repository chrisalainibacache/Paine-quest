extends "res://tests/test_case.gd"
## Lógica de los capítulos 1 y 2 (revisión del 22-12): orden de la historia, llaves, guardado y vuelta a las salas.
## Cada bloque repite un error que se podía ver jugando. Uso: godot --headless --path . -s res://tests/logic_test.gd

const ST := "res://levels/station/"
const TR := "res://levels/tracks/"
const AMMO := preload("res://data/items/ammo_9mm.tres")
const CRANK := preload("res://data/items/manivela.tres")   # una por casilla: llena la mochila
const ENGINEER_KEY := preload("res://data/items/engineer_key.tres")
const GATE_KEY := preload("res://data/items/gate_key.tres")
const WAGON_BURST := "puzzle:cap2_tool_case:container_searched"

## Lo que se leyó en pantalla desde la última limpieza.
var said: Array[String] = []
var _reading := true


func _run() -> void:
    await _start_game("user://test_logic.json")
    _read_dialogues()
    await _chapter_end_saves()
    await _bar_needs_pistol()
    await _paz_messages_in_order()
    await _reentry_keeps_distance()
    await _yard_gate()
    await _old_save_keeps_working()
    await _leo_hints()
    await _lucho_never_loses_ammo()
    await _known_people()
    await _raul_knows_you_have_the_key()
    await _bodies_and_wounds_stay()
    await _map_counts_the_dying()
    await _tool_case_with_full_bag()
    await _hernan_waits_for_the_pistol()
    _seen_encounters_survive_retry()
    _texts()
    _reading = false
    await _frames(3)
    _finish()


# --- Utilidades ------------------------------------------------------------------------------------------------------------

## Pasa los mensajes solos y anota cada línea.
func _read_dialogues() -> void:
    while _reading:
        await process_frame
        var box = Dialogue._instance
        if box == null or not Dialogue.is_open() or box._asking or not box.box.visible:
            continue
        if said.is_empty() or said[-1] != str(box.text.text):
            said.append(str(box.text.text))
        Dialogue.advance()


func _heard(part: String) -> bool:
    for line in said:
        if part in line:
            return true
    return false


func _go(path: String, spawn: String) -> void:
    SceneLoader.go_to(path, spawn)
    await _frames(4)
    while SceneLoader.is_busy() or SceneLoader.just_arrived():
        await _frames(2)
    main.player.cinematic_immune = true


func _use(node_name: String) -> void:
    said.clear()
    var node: Interactable = main.room.get_node("Interactables/" + node_name) if main.room.has_node("Interactables/" + node_name) \
        else main.room.find_child(node_name, true, false)
    main.player.interaction.use(node)
    await _frames(6)
    while Dialogue.is_open() or main.player.interaction.busy:
        await _frames(2)


func _freeze_enemies() -> void:
    for enemy in get_nodes_in_group("enemies"):
        enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _active_hints() -> Array[String]:
    var out: Array[String] = []
    for hint in get_nodes_in_group("leo_hints"):
        if main.room.is_ancestor_of(hint) and hint.is_active():
            out.append(String(hint.name) + ": " + " / ".join(hint.lines))
    return out


func _reset(armed := true) -> void:
    GameState.flags.clear()
    GameState.inventory.clear()
    GameState.equipped = null
    if armed:
        GameState.give_pistol()


# --- Errores graves --------------------------------------------------------------------------------------------------------

## 1. Al abrirse FIN DEL CAPÍTULO 1 la partida ya queda guardada en el comienzo del 2.
func _chapter_end_saves() -> void:
    _reset()
    GameState.room_path = ST + "waiting_room.tscn"
    SaveSystem.save_game()
    GameState.inventory.add(load("res://data/items/shotgun.tres"))
    GameState.set_flag("chapter_done:1")
    GameState.set_flag("last_chapter_done", 1)
    var screen := (load("res://ui/chapter_end/chapter_end.tscn") as PackedScene).instantiate()
    root.add_child(screen)
    await _frames(2)
    var data := SaveSystem.read_data()
    _check(data.get("room_path") == TR + "track_north.tscn" and data.get("spawn_id") == "start",
        "fin del cap. 1: sin tocar nada, la partida guardada parte en el capítulo 2")
    _check((data.get("flags", {}) as Dictionary).has("chapter_done:1") and "shotgun" in str(data.get("inventory")),
        "fin del cap. 1: se guarda el avance y la mochila")
    screen.free()
    # Al terminar el 2 no hay capítulo siguiente publicado: la partida guardada no se toca.
    GameState.set_flag("last_chapter_done", 2)
    GameState.room_path = TR + "switch_house.tscn"
    screen = (load("res://ui/chapter_end/chapter_end.tscn") as PackedScene).instantiate()
    root.add_child(screen)
    await _frames(2)
    _check(SaveSystem.read_data().get("room_path") == TR + "track_north.tscn", "fin del cap. 2: no guarda una sala que no existe")
    screen.free()


## 2. Sin la pistola la barra del pasillo no se mueve: no se puede llegar a la bodega con las manos vacías.
func _bar_needs_pistol() -> void:
    _reset(false)
    await _go(ST + "service_corridor.tscn", "from_platform")
    _freeze_enemies()
    var hints := _active_hints()
    _check(hints.size() > 0 and "boletería" in hints[0].to_lower(), "pasillo sin pistola: Leo manda a la boletería (%s)" % str(hints))
    _check(not (main.room.find_child("LongGun", true, false) as Interactable).can_interact(), "pasillo: el fusil atrancando la puerta no se recoge suelto")
    await _use("FallenBar")
    _check(not GameState.has_flag("unlocked:station_latch_removed") and said.size() > 0,
        "pasillo sin pistola: la barra no se mueve y se dice por qué (%s)" % str(said))
    GameState.give_pistol()
    await _use("FallenBar")
    _check(GameState.has_flag("unlocked:station_latch_removed"), "pasillo con pistola: la barra se retira")
    _check(GameState.inventory.has_id("assault_rifle") and main.room.find_child("LongGun", true, false) == null,
        "pasillo: al retirar la barra Isabella se queda con el fusil que la atrancaba (%s)" % str(said))
    # Partida guardada de antes: la barra ya no está y el fusil quedó sin recoger. Espera suelto junto a la puerta.
    _reset(true)
    GameState.set_flag("unlocked:station_latch_removed")
    await _go(ST + "service_corridor.tscn", "from_platform")
    _freeze_enemies()
    await _use("LongGun")
    _check(GameState.inventory.has_id("assault_rifle"), "pasillo con la barra ya retirada: el fusil se recoge suelto")


# --- Historia en orden -----------------------------------------------------------------------------------------------------

## 6. El mensaje de las 00:31 nunca suena antes que el de las 23:52.
func _paz_messages_in_order() -> void:
    for path in [ST + "service_corridor.tscn", ST + "south_platform.tscn"]:
        _reset()
        GameState.inventory.add(GATE_KEY)
        var room := (load(path) as PackedScene).instantiate()
        var second: StoryBeat = room.get_node("StoryPaz2")
        _check(not second.is_ready_to_play(), "Paz: sin haber leído el primer mensaje no llega el segundo (%s)" % path.get_file())
        GameState.set_flag("beat:paz_1")
        _check(second.is_ready_to_play(), "Paz: después del primero llega el segundo (%s)" % path.get_file())
        room.free()
    await _frames(1)


## 3. Al volver a una sala con infectados sueltos, ninguno de pie queda pegado a la puerta.
func _reentry_keeps_distance() -> void:
    for c: Array in [
            [TR + "wagon_interior.tscn", "from_convoy", WAGON_BURST],
            [ST + "storeroom.tscn", "from_corridor", "puzzle:station_gate_locker:container_searched"],
            [TR + "underpass.tscn", "from_drain", "zone:underpass_mid"],
            [TR + "convoy_side.tscn", "from_underpass", "seen:muchacha_runs"]]:
        _reset()
        GameState.set_flag(c[2])
        if c[2] == "seen:muchacha_runs":
            GameState.set_flag(Pursuit.MODE, Pursuit.LOST)   # Skull ya se llevó al ferroviario y anda en otra parte
            GameState.set_flag(Pursuit.WAIT, 60.0)
        GameState.set_flag("visited:" + String(c[0]).get_file().get_basename())
        SceneLoader.go_to(c[0], c[1])
        await _frames(4)
        while main.player.controls_locked or main.room.scene_file_path != c[0]:
            await _frames(1)
        main.player.cinematic_immune = false
        main.player.health = 100
        var nearest := INF
        var who := ""
        var inside := true
        for enemy: Node in get_nodes_in_group("enemies"):
            if enemy is Infected and enemy.is_standing():
                var distance: float = enemy.global_position.distance_to(main.player.global_position)
                if distance < nearest:
                    nearest = distance
                    who = enemy.name
                inside = inside and not enemy.test_move(enemy.global_transform.translated(Vector3.UP * 0.1), Vector3.ZERO)
        _check(nearest >= 2.8, "volver a %s: el más cercano queda a %.1f m (%s)" % [main.room.room_name, nearest, who])
        _check(inside, "volver a %s: nadie queda metido en un mueble o en otro" % main.room.room_name)
        await _seconds(1.5)
        _check(main.player.health == 100, "volver a %s: 1,5 s sin golpes (vida %d)" % [main.room.room_name, main.player.health])
        while SceneLoader.is_busy():
            await _frames(1)
        main.player.health = 100


# --- El patio: galpón con candado y reja que abre desde abajo --------------------------------------------------------------

## 4. La llave del maquinista abre el galpón; la reja del paso solo se abre desde abajo y después queda abierta.
func _yard_gate() -> void:
    _reset()
    await _go(TR + "convoy_side.tscn", "from_wagon")
    _freeze_enemies()
    await _use("ToShed")
    _check(main.room.scene_file_path == TR + "convoy_side.tscn" and _heard("candado"), "patio: sin llave, el galpón tiene candado (%s)" % str(said))
    GameState.inventory.add(ENGINEER_KEY)
    await _use("ToUnderpass")
    await _seconds(0.5)
    _check(main.room.scene_file_path == TR + "convoy_side.tscn" and not _heard("candado") and said.size() > 0,
        "patio: la reja del paso no se abre desde arriba ni con la llave (%s)" % str(said))
    await _use("ToShed")
    await _seconds(1.5)
    _check(main.room.scene_file_path == TR + "galpon_carga.tscn", "patio: con la llave del maquinista se entra al galpón")
    _check(not GameState.inventory.has_id("engineer_key"), "patio: la llave se gasta en el galpón (%s)" % str(said))
    await _go(TR + "underpass.tscn", "from_drain")
    _freeze_enemies()
    await _use("ToConvoy")
    await _seconds(1.5)
    _check(main.room.scene_file_path == TR + "convoy_side.tscn", "patio: desde abajo la reja se abre")
    _check(not (main.room.get_node("Interactables/ToUnderpass") as Door).is_locked(), "patio: la reja cruzada queda abierta")


## Una partida guardada antes del cambio (reja ya abierta y llave gastada) no puede quedar pegada en el patio.
func _old_save_keeps_working() -> void:
    _reset()
    GameState.set_flag("unlocked:underpass_gate")
    var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_data()))
    GameState.from_data(data)
    var room := (load(TR + "convoy_side.tscn") as PackedScene).instantiate()
    root.add_child(room)
    await _frames(1)
    _check(not (room.get_node("Interactables/ToShed") as Door).is_locked() and not (room.get_node("Interactables/ToUnderpass") as Door).is_locked(),
        "partida antigua con la reja abierta: galpón y paso quedan abiertos")
    room.free()


# --- Pistas de Leo ---------------------------------------------------------------------------------------------------------

## 5. Las pistas de Leo siguen lo que Isabella ya tiene.
func _leo_hints() -> void:
    _reset()
    await _go(TR + "wagon_interior.tscn", "from_derailed")
    _freeze_enemies()
    _check("LeoKey" in _active_hints()[0], "vagón sin llave: Leo muestra el estuche")
    GameState.inventory.add(ENGINEER_KEY)
    GameState.set_flag(WAGON_BURST)
    GameState.set_flag("found:mauser")
    var hints := _active_hints()
    _check(hints.size() > 0 and "LeoExit" in hints[0], "vagón con llave y Mauser: Leo muestra la salida (%s)" % str(hints))
    await _go(TR + "convoy_side.tscn", "from_wagon")
    _freeze_enemies()
    hints = _active_hints()
    _check(hints.size() > 0 and "galpón" in hints[0].to_lower() and "llave" in hints[0].to_lower(), "patio con llave: Leo manda al galpón (%s)" % str(hints))
    GameState.inventory.take(ENGINEER_KEY, 1)
    hints = _active_hints()
    _check(hints.size() > 0 and "vagón" in hints[0].to_lower() and not "Usa la llave" in hints[0], "patio sin llave: Leo no pide usarla (%s)" % str(hints))
    GameState.inventory.add(GATE_KEY)
    await _go(ST + "south_platform.tscn", "from_storeroom")
    hints = _active_hints()
    _check(hints.size() > 0 and not "bodega" in str(hints), "andén sur con la llave: Leo no manda de vuelta a la bodega (%s)" % str(hints))
    await _go(ST + "ticket_office.tscn", "from_waiting_room")
    for line in _active_hints():
        if line.begins_with("LeoSafe"):
            _check("Raúl" in line and not "Héctor" in line, "boletería: el papel de Rosa es para Raúl (%s)" % line)
    await _go(TR + "cuarto_drenaje.tscn", "from_walkway")
    _freeze_enemies()
    _check(not "no de vuelta" in str(_active_hints()), "drenaje: Leo no dice que la escotilla es solo de ida")


# --- Personas --------------------------------------------------------------------------------------------------------------

## 7. Don Lucho no pierde balas: o caben todas o primero hay que hacer espacio.
func _lucho_never_loses_ammo() -> void:
    _reset(false)
    GameState.inventory.add(CRANK, Inventory.SIZE)   # sin balas en la mochila: las suyas piden una casilla
    var before := GameState.inventory.count_of(AMMO)
    await _go(TR + "cuarto_drenaje.tscn", "from_walkway")
    _freeze_enemies()
    await _use("Survivor")
    _check(GameState.inventory.count_of(AMMO) == before and not GameState.has_flag("dying_gave:lucho") and not GameState.has_flag("talked:lucho"),
        "Lucho con la mochila llena: espera a que haya lugar, no se pierde ninguna (%s)" % str(said))
    GameState.inventory.take(CRANK, 2)
    await _use("Survivor")
    _check(GameState.inventory.count_of(AMMO) == before + 15, "Lucho con espacio: entrega las 15")
    _check(_heard("(15)") and not _heard("(0)"), "Lucho: el mensaje dice cuántas entregó (%s)" % str(said.filter(func(l: String) -> bool: return "Recogí" in l)))


## 8. Isabella no habla de gente que el jugador se saltó.
func _known_people() -> void:
    for met: bool in [false, true]:
        _reset()
        if met:
            for flag in ["met:hernan", "met:arturo", "talked:fuentes"]:
                GameState.set_flag(flag)
        await _go(TR + "derailed_train.tscn", "from_track_north")
        _freeze_enemies()
        await _use("HernanLook")
        _check(_heard("oficina de Raúl") == met and said.size() >= 2, "Hernán muerto, conocido=%s (%s)" % [met, str(said)])
        await _go(TR + "track_north.tscn", "from_derailed")
        _freeze_enemies()
        await _use("ArturoLook")
        _check(_heard("El caballero del andén") == met and _heard("a buscar a su hija") == met and said.size() >= 2, "Arturo muerto, conocido=%s (%s)" % [met, str(said)])
        await _go(TR + "wagon_interior.tscn", "from_derailed")
        _freeze_enemies()
        await _use("Survivor")
        _check(_heard("Llegó, sargento") == met and _heard("Mi Mauser está arriba"), "Rojas, habló con Fuentes=%s (%s)" % [met, str(said)])


## 9. Con la llave en el bolso, Raúl no manda a buscarla.
func _raul_knows_you_have_the_key() -> void:
    _reset()
    await _go(ST + "oficina_jefe.tscn", "from_ticket_office")
    GameState.inventory.add(GATE_KEY)
    await _use("RaulDoor")
    _check(not _heard("está en el cajón") and not _heard("Dispárele") and _heard("pasan los militares") and GameState.has_flag("talked:raul"),
        "Raúl con la llave ya encontrada (%s)" % str(said))


# --- Estado de las salas ---------------------------------------------------------------------------------------------------

## Dónde se ve el cuerpo en el piso: la cadera, porque cada caída termina con el cuerpo a distinta distancia de su punto.
func _hips_of(body: Infected) -> Vector3:
    var skeleton: Skeleton3D = body._skeleton_of_model()
    var at := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Hips"))).origin
    return Vector3(at.x, 0.0, at.z)


## 10. Un muerto queda donde cayó y un herido sigue herido al volver.
func _bodies_and_wounds_stay() -> void:
    _reset()
    await _go(ST + "service_corridor.tscn", "from_platform")
    var body: Infected = main.room.get_node("Enemies/Lying")
    var spot := Vector3(-3.0, 0.05, 0.2)
    body.global_position = spot
    body.model.rotation.y = 0.7
    body.take_hit(999, spot + Vector3(0, 1.3, 2), spot + Vector3(0, 1.0, 0), 0.0)
    await _frames(90)
    var seen := _hips_of(body)
    await _go(ST + "platform.tscn", "from_service_corridor")
    _freeze_enemies()
    var hurt: Infected = main.room.get_node("Enemies/Horde1")
    hurt.take_hit(2, hurt.global_position + Vector3(0, 1, 2), hurt.global_position + Vector3(0, 1, 0), 0.0)
    var left := hurt.health
    # Ida y vuelta por el archivo: así se lee una partida guardada.
    GameState.flags = JSON.parse_string(JSON.stringify(GameState.flags))
    await _go(ST + "service_corridor.tscn", "from_platform")
    body = main.room.get_node("Enemies/Lying")
    _check(not body.is_alive() and _hips_of(body).distance_to(seen) < 0.4 and absf(body.model.rotation.y - 0.7) < 0.1,
        "el muerto del pasillo sigue donde cayó (la cadera, a %.2f m)" % _hips_of(body).distance_to(seen))
    await _go(ST + "platform.tscn", "from_service_corridor")
    _freeze_enemies()
    hurt = main.room.get_node("Enemies/Horde1")
    _check(left < hurt.data.health and hurt.health == left, "el herido del andén sigue con %d de vida (%d)" % [left, hurt.health])
    # Fuentes, ya levantado y muerto en medio de la bodega, no vuelve a sentarse contra la pared.
    await _go(ST + "storeroom.tscn", "from_corridor")
    _freeze_enemies()
    await _use("Survivor")
    var fuentes: Infected = main.room.get_node("Enemies/Fuentes")
    fuentes.turn()
    spot = Vector3(1.2, 0.05, 1.6)
    fuentes.global_position = spot
    fuentes.take_hit(999, spot + Vector3(0, 1.3, 2), spot + Vector3(0, 1.0, 0), 0.0)
    await _frames(90)
    seen = _hips_of(fuentes)
    await _go(ST + "service_corridor.tscn", "from_storeroom")
    await _go(ST + "storeroom.tscn", "from_corridor")
    _freeze_enemies()
    fuentes = main.room.get_node("Enemies/Fuentes")
    var anim: AnimationPlayer = fuentes.get_node("AnimationPlayer")
    _check(not fuentes.is_alive() and _hips_of(fuentes).distance_to(seen) < 0.4 and anim.assigned_animation == "z/Death01",
        "Fuentes muerto en medio de la bodega queda tendido ahí (la cadera, a %.2f m)" % _hips_of(fuentes).distance_to(seen))


## 11. El mapa no da por terminada la bodega si Fuentes todavía tiene la escopeta.
func _map_counts_the_dying() -> void:
    _reset()
    await _go(ST + "storeroom.tscn", "from_corridor")
    _freeze_enemies()
    for node in main.room.find_children("*", "Interactable", true, false):
        if node is Pickup:
            GameState.set_flag("left:" + GameState.node_key(node), 0)
        elif node is SearchContainer:
            PuzzleState.mark_container_searched(node.puzzle.id)
        elif node.get("document") != null:
            GameState.set_flag("read:" + node.document.id)
    var map := load("res://data/zones/station.tres") as ZoneMapData
    _check(map.is_room_pending("storeroom"), "mapa: la bodega sigue pendiente con la escopeta sin recoger")
    GameState.set_flag("dying_gave:fuentes")
    _check(not map.is_room_pending("storeroom"), "mapa: con la escopeta entregada la bodega queda lista")


## 12. Con la mochila llena el estuche entrega la llave igual (y empieza la emboscada); el resto espera adentro.
func _tool_case_with_full_bag() -> void:
    _reset(false)
    GameState.inventory.add(CRANK, Inventory.SIZE)
    await _go(TR + "wagon_interior.tscn", "from_derailed")
    _freeze_enemies()
    await _use("ToolCase")
    _check(GameState.inventory.has_id("engineer_key") and GameState.has_flag(WAGON_BURST), "estuche con mochila llena: entrega la llave y suben los infectados (%s)" % str(said))
    var map := load("res://data/zones/tracks.tres") as ZoneMapData
    await _use("ToolCase")
    _check(_heard("No me cabe") and not GameState.inventory.has_id("ammo_shells"), "estuche con mochila llena: el resto sigue adentro (%s)" % str(said))
    _check((main.room.get_node("Interactables/ToolCase") as SearchContainer).has_contents() and map.is_room_pending("wagon_interior"), "estuche con mochila llena: el mapa lo marca pendiente")
    GameState.inventory.take(CRANK, 3)
    await _use("ToolCase")
    _check(GameState.inventory.count_of(ENGINEER_KEY) == 1 and GameState.inventory.has_id("ammo_shells") and not (main.room.get_node("Interactables/ToolCase") as SearchContainer).has_contents(),
        "estuche: con espacio entrega el resto, sin repetir la llave (%s)" % str(said))


## 13. Pisar la oficina sin la pistola no deja a Hernán esperando en la puerta.
func _hernan_waits_for_the_pistol() -> void:
    _reset(false)
    await _go(ST + "oficina_jefe.tscn", "from_ticket_office")
    var zone: Area3D = main.room.get_node("ZoneHernan")
    main.player.global_position = zone.global_position + Vector3.DOWN * 0.95
    await _frames(6)
    _check(not GameState.has_flag("zone:hernan_office"), "oficina sin pistola: la zona de Hernán no se marca")
    main.player.global_position = zone.global_position + Vector3(4.0, -0.95, 0.0)
    await _frames(6)
    GameState.give_pistol()
    main.player.global_position = zone.global_position + Vector3.DOWN * 0.95
    await _frames(6)
    _check(GameState.has_flag("zone:hernan_office"), "oficina con pistola: la zona de Hernán funciona")


## 14. Una escena ya vista completa no se repite al reintentar.
func _seen_encounters_survive_retry() -> void:
    _reset(false)
    GameState.mark_checkpoint()
    GameState.set_flag("met:arturo")
    GameState.set_flag("taken:algo")
    GameState.restore_checkpoint()
    _check(GameState.has_flag("met:arturo") and not GameState.has_flag("taken:algo"), "reintentar: Arturo no repite su escena, y lo demás sí vuelve atrás")


# --- Textos ----------------------------------------------------------------------------------------------------------------

## 15, 16, 17 y 19. Contradicciones y restos de capítulos que no van.
func _texts() -> void:
    var jumped := 0
    for path in [ST + "platform.tscn", ST + "south_platform.tscn"]:
        if "saltaron" in FileAccess.get_file_as_string(path):
            jumped += 1
    _check(jumped == 2, "andenes: se explica cómo bajaron los otros a la vía y por qué Isabella no salta (%d de 2)" % jumped)
    _check(not "Héctor" in FileAccess.get_file_as_string("res://data/documents/engineer_note.tres"), "Jorge no cita a don Héctor")
    var screen: Script = load("res://ui/chapter_end/chapter_end.gd")
    var ending := String(screen.get_script_constant_map()["TEXTS"][1][2])
    _check(not "Arriba" in ending and "vía" in ending.get_slice("\n", 1), "fin del cap. 1: las siluetas están en la vía (%s)" % ending.get_slice("\n", 1))
    _check(not "Buin" in FileAccess.get_file_as_string("res://ui/title/title_screen.tscn"), "título: ya no promete Buin")
    var solution := String((load("res://ui/options/solucion_texto.gd") as Script).get_script_constant_map()["TEXTO"])
    _check("CAPÍTULO 2" in solution and not "CAPÍTULO 3" in solution, "hoja de solución: solo capítulos 1 y 2")
    var store := FileAccess.get_file_as_string("res://docs/store/ficha_google_play.md")
    _check(not "rurales de Buin" in store and not "rural de Buin" in store and not "around Buin" in store and not "sectores rurales" in store,
        "ficha de Google Play: no promete los sectores rurales")
