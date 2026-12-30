extends "res://tests/test_case.gd"
## Tres casos en que se perdía avance: reintentar tras reanudar la sesión, cajones
## con dos objetos y una sola casilla libre, y pasar a otra app con un mensaje abierto.

const SESSION_RESUME := preload("res://systems/session_resume.gd")
const CRANK := preload("res://data/items/manivela.tres")
const AMMO_9MM := preload("res://data/items/ammo_9mm.tres")
const HANDROLL := preload("res://data/items/handroll.tres")


func _run() -> void:
    await _start_game("user://test_progress_loss.json")
    await _retry_after_cold_resume()
    await _container_with_one_free_slot()
    await _pause_with_dialogue_open()
    await _continue_is_this_game()
    await _retry_lands_in_this_room()
    await _back_gesture()
    await _hit_at_the_door()
    SESSION_RESUME.clear_session()
    _finish()


## Android mata el proceso y al volver Isabella muere: REINTENTAR no debe empezar de cero.
func _retry_after_cold_resume() -> void:
    GameState.set_flag("found:prueba_avance")
    SaveSystem.save_game()   # máquina de escribir: aquí queda el punto de reintento
    var saved := SESSION_RESUME.save_session(main.player, main.get_node("InventoryMenu"), main.room)
    _check(saved, "Sesión: se guarda el snapshot")
    var session := SESSION_RESUME.load_session()
    _check(not (session.get("run_checkpoint", {}) as Dictionary).is_empty(),
        "Sesión: el snapshot lleva el punto de reintento")

    # Proceso nuevo: las variables estáticas vuelven a su valor inicial.
    GameState.run_checkpoint = {}
    GameState.inventory.clear()
    GameState.flags.clear()
    SESSION_RESUME.restore_game_state(session)
    _check(not GameState.run_checkpoint.is_empty(), "Sesión: tras reanudar hay punto de reintento")
    _check(GameState.restore_checkpoint() and GameState.has_flag("found:prueba_avance")
        and GameState.inventory.has_id("pistol"),
        "Sesión: REINTENTAR vuelve a la máquina de escribir con la pistola y el avance")

    # Snapshot viejo (sin punto de reintento): se usa la ranura manual.
    session.erase("run_checkpoint")
    GameState.run_checkpoint = {}
    SESSION_RESUME.restore_game_state(session)
    _check(GameState.run_checkpoint.get("flags", {}).has("found:prueba_avance"),
        "Sesión: un snapshot viejo usa la máquina de escribir como punto de reintento")

    # Sin ranura manual ni punto guardado: el estado reanudado.
    SaveSystem.delete_save()
    GameState.run_checkpoint = {}
    SESSION_RESUME.restore_game_state(session)
    _check(GameState.restore_checkpoint() and GameState.inventory.has_id("pistol"),
        "Sesión: sin máquina de escribir, REINTENTAR vuelve al estado reanudado")
    SESSION_RESUME.clear_session()
    await _frames(2)


## Cajón de la boletería (balas 9 mm + handroll) con una sola casilla libre.
func _container_with_one_free_slot() -> void:
    var room := (load("res://levels/station/ticket_office.tscn") as PackedScene).instantiate()
    root.add_child(room)
    await _frames(3)
    var box: SearchContainer = null
    for node in room.find_children("*", "", true, false):
        if node is SearchContainer and Array((node as SearchContainer).content_item_ids).has("handroll"):
            box = node
    _check(box != null, "Cajón: está el cajón de balas y handroll en la boletería")
    if box == null:
        room.queue_free()
        return
    PuzzleState.reset_puzzle(box.puzzle.id)
    GameState.inventory.clear()
    # Pistola sin balas y el resto manivelas (una por casilla): las balas y el handroll piden una casilla cada uno y queda una sola.
    GameState.give_pistol(0)
    GameState.inventory.add(CRANK, Inventory.SIZE - 2)
    var free := 0
    for i in GameState.inventory.capacity:
        if GameState.inventory.get_item(i) == null:
            free += 1
    _check(free == 1, "Cajón: la mochila queda con una casilla libre (%d)" % free)
    var ammo_before := GameState.inventory.count_of(AMMO_9MM)

    box.interact(main.player)
    await _close_dialogues()
    _check(GameState.inventory.count_of(HANDROLL) == 0 and GameState.inventory.count_of(AMMO_9MM) == ammo_before,
        "Cajón: si no cabe todo, no saca nada")
    _check(not PuzzleState.is_container_searched(box.puzzle.id),
        "Cajón: si no cabe todo, no queda marcado como revisado")

    # Con espacio para todo, entrega los dos.
    GameState.inventory.take(CRANK, 1)
    box.interact(main.player)
    await _close_dialogues()
    _check(GameState.inventory.count_of(HANDROLL) == 1
        and GameState.inventory.count_of(AMMO_9MM) == ammo_before + 15,
        "Cajón: con espacio entrega las balas y el handroll")
    _check(PuzzleState.is_container_searched(box.puzzle.id), "Cajón: después queda revisado")
    room.queue_free()
    GameState.inventory.clear()
    GameState.give_pistol()
    await _frames(2)


## Pasar a otra app con un mensaje en pantalla guarda la sesión igual.
func _pause_with_dialogue_open() -> void:
    SESSION_RESUME.clear_session()
    Dialogue.say(["Recogí: Balas 9 mm (10)."])
    await _frames(3)
    _check(Dialogue.is_open(), "Mensaje: hay un mensaje abierto")
    main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    _check(FileAccess.file_exists(SESSION_RESUME.SESSION_PATH),
        "Mensaje: con un mensaje abierto también se guarda la sesión")
    await _close_dialogues()
    SESSION_RESUME.clear_session()


## Dev-46: con una partida vieja guardada al comienzo del capítulo 2, morir en el capítulo 1 y tocar CONTINUAR saltaba al capítulo 2.
func _continue_is_this_game() -> void:
    const HALL := "res://levels/station/waiting_room.tscn"
    main.queue_free()
    await _frames(3)
    SaveSystem.delete_save()
    GameState.new_game()
    GameState.room_path = "res://levels/tracks/track_north.tscn"
    var old := FileAccess.open(SaveSystem.save_path, FileAccess.WRITE)   # como la dejaba el fin del capítulo 1 en las versiones anteriores
    old.store_string(JSON.stringify(GameState.to_data()))
    old.close()
    _check(SaveSystem.has_save() and SaveSystem.read_data().get("room_path") == "res://levels/tracks/track_north.tscn",
        "Continuar: sin punto automático, sirve la partida vieja")

    GameState.new_game()
    main = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    await _frames(20)
    _check(SaveSystem.read_data().get("room_path") == GameState.START_ROOM, "Continuar: apenas parte la partida nueva, CONTINUAR abre esa")
    GameState.set_flag("found:algo_del_anden")
    SceneLoader.go_to(HALL, "from_platform")
    await create_timer(1.6).timeout
    main.player.health = 9
    GameState.health = 9
    SceneLoader.go_to(GameState.START_ROOM, "from_waiting_room")
    await create_timer(1.6).timeout
    main.player.take_damage(50, Vector3.ZERO)
    await _frames(5)
    _check(not main.player.is_alive(), "Continuar: murió en el andén")
    _check(SaveSystem.load_game() and GameState.room_path == GameState.START_ROOM and GameState.spawn_id == "from_waiting_room",
        "Continuar: vuelve a la entrada de la sala donde murió (%s)" % GameState.room_path)
    _check(GameState.has_flag("found:algo_del_anden") and GameState.health >= SaveSystem.RETRY_HEALTH,
        "Continuar: con lo que llevaba y vida para seguir (%d)" % GameState.health)


## Dev-47 a dev-50: tras usar la máquina de escribir, el punto automático de la sala siguiente llevaba las coordenadas de la máquina. Morir
## ahí, o CONTINUAR, dejaba a Isabella fuera de los muros o cayendo bajo el piso.
func _retry_lands_in_this_room() -> void:
    const HALL := "res://levels/station/waiting_room.tscn"
    const CABIN := "res://levels/station/cabina_senales.tscn"
    await _boot(func() -> void: GameState.room_path = HALL)
    var machine: Node3D = main.room.get_node("Interactables/Typewriter")
    main.player.global_position = machine.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 0.7)
    machine.interact(main.player)
    await _frames(3)
    Dialogue.choose(0)
    await _close_dialogues()
    var at_machine: Vector3 = main.player.global_position
    SceneLoader.go_to(CABIN, "from_south_platform")
    await create_timer(1.6).timeout
    var door: Vector3 = main.room.get_spawn("from_south_platform").origin
    await _boot(GameState.restore_checkpoint)
    _check(GameState.room_path == CABIN and main.player.global_position.distance_to(door) < 0.6,
        "Máquina: morir en la sala siguiente devuelve a su puerta (quedó a %.1f m)" % main.player.global_position.distance_to(door))
    # Una partida guardada por esas versiones ya trae la mezcla: tampoco puede dejarla afuera.
    await _boot(func() -> void:
        GameState.room_path = CABIN
        GameState.spawn_id = "from_south_platform"
        GameState.spawn_transform = Transform3D(Basis.IDENTITY, at_machine)
        GameState.use_spawn_transform = true)
    _check(main.player.global_position.distance_to(door) < 0.6,
        "Máquina: una partida con el lugar de otra sala parte en la puerta (quedó a %.1f m)" % main.player.global_position.distance_to(door))


## Arma la partida de nuevo con el estado que deja `state`.
func _boot(state: Callable) -> void:
    if is_instance_valid(main):
        main.queue_free()
        await _frames(3)
    state.call()
    main = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    await _frames(20)


## «Atrás» del teléfono (botón o gesto desde el borde, justo donde va el stick) cerraba el juego.
func _back_gesture() -> void:
    _check(not ProjectSettings.get_setting("application/config/quit_on_go_back"), "Atrás: no cierra el juego en plena partida")
    await _boot(GameState.new_game)
    var menu: Node = main.get_node("InventoryMenu")
    main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
    await _frames(2)
    _check(menu.visible and paused, "Atrás: abre la mochila")
    main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
    await _frames(2)
    _check(not menu.visible and not paused, "Atrás: otra vez la cierra y el juego sigue")


## Un golpe justo al cruzar una puerta, con la pantalla yéndose a negro, la dejaba muerta en la sala siguiente (o al empezar el capítulo 2).
func _hit_at_the_door() -> void:
    await _boot(GameState.new_game)
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    await _frames(2)
    main.player.take_damage(999, Vector3.ZERO)
    await create_timer(1.6).timeout
    _check(main.player.is_alive() and GameState.room_path.ends_with("waiting_room.tscn"), "Puerta: un golpe en el fundido no la mata")
