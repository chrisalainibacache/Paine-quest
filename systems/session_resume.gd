extends RefCounted
## Snapshot temporal para reanudar la sesión al volver desde otra aplicación.
## No utiliza ni modifica la ranura manual de las máquinas de escribir.

const SESSION_PATH := "user://session_resume.json"
const SESSION_VERSION := 1
const MAX_AGE_SECONDS := 604800 # Siete días.

static var pending_session: Dictionary = {}


static func save_session(player: Player, inventory_menu: Node, room: Room) -> bool:
    if player == null or room == null or not is_instance_valid(player) or GameState.cooperative:
        return false

    # Copiamos el estado y sobrescribimos solo el snapshot temporal. No mutamos
    # GameState en memoria: el juego sigue vivo al volver de WhatsApp y el
    # guardado manual no debe heredar una transformación temporal antigua.
    var game_data := GameState.to_data()
    game_data["room_path"] = room.scene_file_path
    game_data["spawn_transform"] = var_to_str(Transform3D(
        Basis(Vector3.UP, player.model.rotation.y),
        player.global_position
    ))
    game_data["use_spawn_transform"] = true
    game_data["health"] = player.health
    game_data["clip"] = player.combat.clip

    var menu_state: Dictionary = {}
    if inventory_menu != null and inventory_menu.has_method("get_session_state"):
        menu_state = inventory_menu.call("get_session_state")

    var data := {
        "version": SESSION_VERSION,
        "saved_at": Time.get_unix_time_from_system(),
        "game_state": game_data,
        # Punto de reintento de ESTA partida: sin él, morir tras un arranque en frío
        # caía en GameState.new_game() y se perdía todo el avance.
        "run_checkpoint": GameState.run_checkpoint.duplicate(true),
        "player_velocity": var_to_str(player.velocity),
        "inventory_ui": menu_state,
        "enemies": _capture_enemies(room),
    }
    var file := FileAccess.open(SESSION_PATH, FileAccess.WRITE)
    if file == null:
        push_error("No se pudo guardar la sesión temporal: %s" % SESSION_PATH)
        return false
    file.store_string(JSON.stringify(data, "  "))
    file.close()
    return true


static func load_session() -> Dictionary:
    if not FileAccess.file_exists(SESSION_PATH):
        return {}
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SESSION_PATH))
    if not parsed is Dictionary:
        clear_session()
        return {}
    var data: Dictionary = parsed
    if int(data.get("version", 0)) != SESSION_VERSION:
        clear_session()
        return {}
    var saved_at := int(data.get("saved_at", 0))
    if saved_at <= 0 or Time.get_unix_time_from_system() - saved_at > MAX_AGE_SECONDS:
        clear_session()
        return {}
    var game_state: Variant = data.get("game_state", {})
    if not game_state is Dictionary:
        clear_session()
        return {}
    var room_path := str(game_state.get("room_path", ""))
    if room_path.is_empty() or not ResourceLoader.exists(room_path):
        clear_session()
        return {}
    return data


## Reconstruye GameState desde un snapshot (arranque en frío) junto con su punto de
## reintento. Snapshots viejos sin él: se usa la última máquina de escribir y, si no
## hay, el estado reanudado.
static func restore_game_state(data: Dictionary) -> void:
    GameState.from_data(data.get("game_state", {}))
    var checkpoint: Variant = data.get("run_checkpoint", {})
    if checkpoint is Dictionary and not (checkpoint as Dictionary).is_empty():
        GameState.run_checkpoint = (checkpoint as Dictionary).duplicate(true)
        return
    var manual := SaveSystem.read_data()
    if not manual.is_empty():
        GameState.run_checkpoint = manual
    else:
        GameState.mark_checkpoint()


static func apply_pending(player: Player, room: Room, inventory_menu: Node) -> void:
    if pending_session.is_empty():
        return
    var data := pending_session.duplicate(true)
    _restore_enemies(room, data.get("enemies", []))
    var velocity_value: Variant = str_to_var(str(data.get("player_velocity", "Vector3.ZERO")))
    if velocity_value is Vector3:
        player.velocity = velocity_value
    var menu_state: Variant = data.get("inventory_ui", {})
    if menu_state is Dictionary and inventory_menu != null and inventory_menu.has_method("restore_session_state"):
        inventory_menu.call("restore_session_state", player, menu_state)
    clear_session()


## Si el mismo proceso Android vuelve a primer plano, su estado en memoria
## ya es la fuente de verdad: elimina el snapshot viejo sin tocar pending_session.
static func clear_persisted_snapshot() -> void:
    if FileAccess.file_exists(SESSION_PATH):
        DirAccess.remove_absolute(SESSION_PATH)


static func clear_session() -> void:
    pending_session.clear()
    clear_persisted_snapshot()


static func _capture_enemies(room: Room) -> Array[Dictionary]:
    var snapshots: Array[Dictionary] = []
    for node: Node in room.get_tree().get_nodes_in_group("enemies"):
        if not node is Infected or not node.is_inside_tree():
            continue
        var enemy := node as Infected
        if not enemy.is_alive():
            continue
        snapshots.append({
            "path": str(room.get_path_to(enemy)),
            "health": enemy.health,
            "state": int(enemy.state),
            "transform": var_to_str(enemy.global_transform),
        })
    return snapshots


static func _restore_enemies(room: Room, snapshots: Variant) -> void:
    if not snapshots is Array:
        return
    for entry: Variant in snapshots:
        if not entry is Dictionary:
            continue
        var enemy_path := NodePath(str(entry.get("path", "")))
        var enemy := room.get_node_or_null(enemy_path) as Infected
        if enemy == null or not enemy.is_alive():
            continue
        enemy.health = clampi(int(entry.get("health", enemy.health)), 1, enemy.data.health)
        var saved_transform: Variant = str_to_var(str(entry.get("transform", "")))
        if saved_transform is Transform3D:
            enemy.global_transform = saved_transform
        enemy.call("_enter", int(entry.get("state", int(enemy.state))))
