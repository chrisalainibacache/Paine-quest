extends "res://tests/test_case.gd"
## Escenas de encuentro (franjas, sin pausa). EN0: franjas y «diálogo abierto» sin pausa, bloqueo/restauración de controles, HUD, stick,
## enemigos congelados. EN1: gestos por hueso y control externo de Isabella. EN2: personaje + director (estados, una sola vez, abortos).
## Uso: godot --headless --path . -s res://tests/encounters_test.gd

const LETTERBOX := preload("res://ui/cinematic/letterbox.gd")
const SCENE_LOCK := preload("res://levels/kit/encounter/scene_lock.gd")
const LONG_LINE := "Arturo: Estudia en Buin. Ningún tren la trajo de vuelta, ni uno solo de los que pasaron."


func _run() -> void:
    await _start_game("user://encounters_test.json", false)
    await _letterbox()
    await _hold()
    GameState.give_pistol()   # con pistola el andén trae infectados (Feeding/Lying): sirven para probar el congelado
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    await _seconds(1.0)
    SceneLoader.go_to("res://levels/station/platform.tscn", "start")
    await _seconds(1.5)
    await _lock()
    _finish()


func _hud() -> CanvasLayer:
    return get_first_node_in_group("hud") as CanvasLayer


# --- EN0: franjas ------------------------------------------------------------------------------------------------------

func _letterbox() -> void:
    var box := LETTERBOX.new()
    root.add_child(box)
    await _frames(2)
    _check(box.bar_height() == 0.0, "franjas: nacen en 0")
    box.open(0.25)
    await _seconds(0.1)
    _check(box.amount() > 0.1 and box.amount() < 1.0, "franjas: a los 0,1 s van a medias (%.2f)" % box.amount())
    await _seconds(0.3)
    var height := box.get_viewport().get_visible_rect().size.y
    _check(is_equal_approx(box.amount(), 1.0), "franjas: a los 0,4 s están completas")
    _check(absf(box.bar_height() / height - 0.12) < 0.002, "franjas: miden el 12 %% del alto (%.3f)" % (box.bar_height() / height))
    # Subtítulo dentro de la franja de abajo, con margen lateral.
    box.show_line(LONG_LINE)
    await _frames(3)
    var text: Label = box._text
    var name_label: Label = box._name
    var bar_top := height - box.bar_height()
    _check(text.visible and text.text.begins_with("Estudia en Buin"), "franjas: el texto no repite el nombre del hablante")
    _check(name_label.visible and name_label.text == "ARTURO", "franjas: el nombre del hablante va aparte (%s)" % name_label.text)
    _check(text.get_global_rect().position.y >= bar_top - 0.5 and text.get_global_rect().end.y <= height + 0.5,
        "franjas: el subtítulo cabe dentro de la franja de abajo (y %.0f-%.0f, franja desde %.0f)" % [text.get_global_rect().position.y, text.get_global_rect().end.y, bar_top])
    _check(name_label.get_global_rect().position.y >= bar_top - 0.5, "franjas: el nombre también queda dentro de la franja")
    _check(text.get_global_rect().position.x >= 47.0 and text.get_global_rect().end.x <= box.get_viewport().get_visible_rect().size.x - 47.0,
        "franjas: margen lateral de al menos 48 px")
    box.show_line("Isabella: «…A mi hermana.»")
    _check(box._name.text == "ISABELLA", "franjas: Isabella tiene su nombre")
    # Cierra dos veces seguidas: no rompe y el nodo se borra.
    box.close(0.25)
    box.close(0.25)
    await _seconds(0.1)
    _check(box.amount() < 1.0, "franjas: al cerrar bajan solas")
    await _seconds(0.4)
    _check(not is_instance_valid(box) or box.is_queued_for_deletion(), "franjas: tras cerrar, el nodo se borra")
    _check(get_nodes_in_group("letterbox").is_empty(), "franjas: no queda ninguna en el árbol")
    # Se borra el dueño con las franjas puestas (cambio de sala): llamar a close() en ese mismo cuadro no rompe.
    var owner_node := Node3D.new()
    root.add_child(owner_node)
    var second := LETTERBOX.new()
    owner_node.add_child(second)
    second.open(0.25)
    await _frames(2)
    owner_node.queue_free()
    second.close(0.25)
    await _frames(3)
    _check(not is_instance_valid(second), "franjas: si se borra el dueño a mitad, se van con él sin errores")


# --- EN0: diálogo abierto sin pausa -----------------------------------------------------------------------------------

func _hold() -> void:
    var paused_before := paused
    _check(not Dialogue.is_open(), "hold: antes no hay diálogo abierto")
    Dialogue.hold()
    _check(Dialogue.is_open(), "hold: cuenta como diálogo abierto")
    _check(not Dialogue.is_speaking(), "hold: pero no hay diálogo realmente abierto")
    _check(paused == paused_before and not paused, "hold: el árbol NO se pausa")
    Dialogue.hold()
    Dialogue.release()
    _check(Dialogue.is_open() and Dialogue.holds() == 1, "hold: dos hold y un release siguen abiertos")
    Dialogue.release()
    Dialogue.release()
    Dialogue.release()
    _check(not Dialogue.is_open() and Dialogue.holds() == 0, "hold: release de más no baja de 0")
    # Leo no da su pista vaga mientras dure la escena.
    var leo_script := load("res://actors/companion/leo.gd")
    leo_script.guide_enabled = true
    var leo: Node = main.leo
    SceneLoader.go_to("res://levels/station/platform.tscn", "start")
    await _seconds(1.0)
    leo._last_progress_revision = GameState.progress_revision
    leo._vague_requested = false
    leo._no_progress_time = leo.VAGUE_HINT_DELAY + 1.0
    Dialogue.hold()
    await _frames(10)
    _check(not leo._vague_requested, "hold: con una escena en curso Leo no pide su pista vaga")
    Dialogue.release()
    await _frames(10)
    _check(leo._vague_requested, "hold: al terminar la escena Leo vuelve a poder hablar")
    leo_script.guide_enabled = false
    await _close_dialogues()
    leo._vague_requested = false
    # El guardado de sesión de Android no toma foto a media escena.
    var path: String = main.SESSION_RESUME.SESSION_PATH
    main.SESSION_RESUME.clear_session()
    main._notification(NOTIFICATION_APPLICATION_PAUSED)
    _check(FileAccess.file_exists(path), "hold: sin escena, al pausar Android se guarda la sesión")
    main.SESSION_RESUME.clear_session()
    Dialogue.hold()
    main._notification(NOTIFICATION_APPLICATION_PAUSED)
    _check(not FileAccess.file_exists(path), "hold: con una escena en curso no se guarda foto de la sesión")
    Dialogue.release()
    main.SESSION_RESUME.clear_session()


# --- EN0: bloqueo y restauración ------------------------------------------------------------------------------------

func _lock() -> void:
    var player: Player = main.player
    var hud := _hud()
    var stick: Control = hud.get_node("VirtualStick")
    var enemies := get_nodes_in_group("enemies")
    _check(not enemies.is_empty(), "bloqueo: el andén con pistola trae infectados para probar el congelado")
    _check(SCENE_LOCK.living_enemies(self, main.room) > 0, "bloqueo: se cuentan los infectados vivos de la sala")
    var modes := {}
    for e: Node in enemies:
        modes[e] = e.process_mode
    player.controls_locked = true   # estado previo: ya bloqueada (p. ej. otra cosa) -> debe volver a true
    var lock := SCENE_LOCK.new()
    lock.begin(self, player)
    await _frames(3)
    _check(player.controls_locked and player.cinematic_immune, "bloqueo: controles bloqueados e Isabella inmune")
    _check(not hud.visible, "bloqueo: el HUD se oculta")
    _check(not stick.enabled, "bloqueo: el stick virtual deja de leer toques")
    _check(Dialogue.is_open() and not paused, "bloqueo: diálogo abierto sin pausa")
    var frozen := true
    for e: Node in enemies:
        frozen = frozen and e.process_mode == Node.PROCESS_MODE_DISABLED
    _check(frozen, "bloqueo: todos los enemigos quedan congelados")
    var hp := player.health
    player.take_damage(30, player.global_position + Vector3.RIGHT)
    _check(player.health == hp, "bloqueo: Isabella no recibe daño")
    # El stick no lee un toque aunque llegue (y sí lo lee cuando está activo).
    var touch := InputEventScreenTouch.new()
    touch.index = 0
    touch.pressed = true
    touch.position = Vector2(200, 300)
    stick._input(touch)
    var drag := InputEventScreenDrag.new()
    drag.index = 0
    drag.position = Vector2(320, 300)
    stick._input(drag)
    _check(stick.get_vector() == Vector2.ZERO and not Input.is_action_pressed(&"move_right"), "bloqueo: el stick ignora los toques")
    player.controls_locked = false   # una interacción que termina no puede devolver los controles
    lock.reassert()
    _check(player.controls_locked, "bloqueo: reafirmar vuelve a bloquear si algo los soltó")
    lock.end()
    lock.end()   # idempotente
    await _frames(2)
    _check(player.controls_locked, "restaura: los controles vuelven a su valor previo (true)")
    _check(not player.cinematic_immune, "restaura: Isabella vuelve a recibir daño")
    _check(hud.visible, "restaura: el HUD vuelve")
    _check(stick.enabled, "restaura: el stick vuelve a leer toques")
    _check(not Dialogue.is_open(), "restaura: se libera el diálogo abierto")
    var same := true
    for e: Node in enemies:
        if is_instance_valid(e):
            same = same and e.process_mode == modes[e]
    _check(same, "restaura: cada enemigo vuelve a su modo de proceso")
    touch.pressed = true
    stick._input(touch)
    stick._input(drag)
    _check(stick.get_vector().x > 0.5, "restaura: el stick vuelve a leer (%s)" % stick.get_vector())
    touch.pressed = false
    stick._input(touch)
    player.controls_locked = false
