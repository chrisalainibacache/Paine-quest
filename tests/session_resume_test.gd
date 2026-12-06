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

    var saved := SESSION_RESUME.save_session(player, menu, main.room)
    _check(saved, "Android: se guarda un snapshot temporal")
    _check(not FileAccess.file_exists(SaveSystem.save_path),
        "Android: el snapshot no crea ni reemplaza la ranura manual")

    var session := SESSION_RESUME.load_session()
    _check(not session.is_empty(), "Android: el snapshot se puede leer")
    var game_data: Dictionary = session.get("game_state", {})
    _check(game_data.get("room_path", "") == main.room.scene_file_path,
        "Android: se conserva la sala actual")
    var saved_transform: Variant = str_to_var(str(game_data.get("spawn_transform", "")))
    _check(saved_transform is Transform3D
        and (saved_transform as Transform3D).origin.distance_to(player.global_position) < 0.01,
        "Android: se conserva la posición de Isabella")

    menu.call("close")
    menu.call("restore_session_state", player, session.get("inventory_ui", {}))
    _check(menu.call("is_open"), "Android: la mochila vuelve abierta si estaba abierta")
    _check(menu.get("selected") == 0, "Android: se conserva el objeto seleccionado")
    _check(get_tree().paused, "Android: el mundo sigue pausado con la mochila abierta")

    menu.call("close")
    SESSION_RESUME.clear_session()
    _check(not FileAccess.file_exists(SESSION_RESUME.SESSION_PATH),
        "Android: la sesión temporal se elimina después de restaurar")
    _finish()
