extends "res://tests/test_case.gd"
## Comprueba que el snapshot temporal Android no toca el guardado manual.

const SESSION_RESUME := preload("res://systems/session_resume.gd")


func _run() -> void:
    await _start_game("user://test_session_manual.json")
    var player: Player = main.player
    var menu: Node = main.get_node("InventoryMenu")
    player.global_position = Vector3(2.0, 0.0, 1.0)
    player.model.rotation.y = 0.65
    menu.call("open", player)
    menu.call("select", 0)

    var original_room := GameState.room_path
    var original_transform := GameState.spawn_transform
    var original_use_transform := GameState.use_spawn_transform
    var original_health := GameState.health
    var original_clip := GameState.clip
    var saved := SESSION_RESUME.save_session(player, menu, main.room)
    _check(saved, "Android: se guarda un snapshot temporal")
    _check(GameState.room_path == original_room
        and GameState.use_spawn_transform == original_use_transform
        and GameState.spawn_transform.origin.distance_to(original_transform.origin) < 0.01
        and GameState.health == original_health and GameState.clip == original_clip,
        "Android: el snapshot temporal no altera el estado de la partida en memoria")
    _check(not FileAccess.file_exists(SaveSystem.save_path),
        "Android: el snapshot no crea ni reemplaza la ranura manual")

    var session := SESSION_RESUME.load_session()
    _check(not session.is_empty(), "Android: el snapshot se puede leer")
    var game_data: Dictionary = session.get("game_state", {})
    _check(game_data.get("room_path", "") == main.room.scene_file_path,
        "Android: se conserva la sala actual")
    var saved_transform: Variant = str_to_var(str(game_data.get("spawn_transform", "")))
    var position_matches := false
    if saved_transform is Transform3D:
        var transform_3d: Transform3D = saved_transform
        position_matches = transform_3d.origin.distance_to(player.global_position) < 0.01
    _check(position_matches, "Android: se conserva la posición de Isabella")

    # Simula el arranque de un proceso Android nuevo: GameState debe reconstruirse
    # desde el snapshot antes de que SceneLoader cargue la sala.
    var original_game_data := GameState.to_data()
    GameState.from_data(game_data)
    _check(GameState.room_path == main.room.scene_file_path
        and GameState.health == player.health
        and GameState.use_spawn_transform,
        "Android: se reconstruye el estado de juego para arrancar desde la sesión")
    GameState.from_data(original_game_data)

    SESSION_RESUME.pending_session = {"keep_in_memory": true}
    SESSION_RESUME.clear_persisted_snapshot()
    _check(SESSION_RESUME.pending_session.has("keep_in_memory")
        and not FileAccess.file_exists(SESSION_RESUME.SESSION_PATH),
        "Android: al volver con el mismo proceso se elimina el snapshot viejo sin perder estado en memoria")
    SESSION_RESUME.pending_session.clear()

    menu.call("close")
    SESSION_RESUME.pending_session = session
    SESSION_RESUME.apply_pending(player, main.room, menu)
    _check(menu.call("is_open"), "Android: la mochila vuelve abierta si estaba abierta")
    _check(menu.get("selected") == 0, "Android: se conserva el objeto seleccionado")
    _check(main.get_tree().paused, "Android: el mundo sigue pausado con la mochila abierta")

    menu.call("close")
    var closed_state: Dictionary = menu.call("get_session_state")
    menu.call("restore_session_state", player, closed_state)
    _check(not menu.call("is_open") and not main.get_tree().paused,
        "Android: si la mochila estaba cerrada, vuelve cerrada")

    SESSION_RESUME.clear_session()
    _check(not FileAccess.file_exists(SESSION_RESUME.SESSION_PATH),
        "Android: la sesión temporal se elimina después de restaurar")
    _finish()
