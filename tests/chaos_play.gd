extends "res://tests/playthrough_test.gd"
## Jugador caótico: juega los capítulos 1 y 2 como el automático, pero en cualquier cuadro (un mensaje, una escena, un cambio de sala) cierra
## la app, la mata, muere, abre la mochila o aprieta todo a la vez. Encontró lo que las cuatro maneras no ven: Isabella fuera de la sala al
## continuar y los botones que no volvían (dev-51). No va en run_tests.sh porque cada partida es larga; correrlo antes de un APK con varias semillas.
## Uso: SEMILLA=2 CADA=900 PASOS=1 godot --headless --fixed-fps 60 --path . -s res://tests/chaos_play.gd -- completa
##      (CADA = cuadros entre maldades, en promedio; sin él, 1500). Un «prometía N y entregó 0» justo después de «aporrea» es del jugador, no del juego.
class Caos extends "res://tests/bot/bot_body.gd":
    var rng := RandomNumberGenerator.new()
    var inside := false
    var brain: RefCounted
    var every := 1500   # cuadros entre maldades, en promedio
    var count := {}
    var hidden := 0
    func tick() -> void:
        await super()
        if inside or main() == null or room() == null or player() == null: return
        _look()
        if rng.randi() % every != 0: return
        inside = true
        await _mischief()
        for i in 3000:   # recién llegada las puertas no responden: sin esta espera el cerebro creía que no quedaba nada por hacer
            if not SceneLoader.just_arrived(): break
            await super()
        inside = false
    var pad_open := 0
    func _look() -> void:
        var pad := tree.root.get_node_or_null("CodeLockPad")
        pad_open = pad_open + 1 if pad != null else 0
        if pad_open == 90:
            for button in pad.find_children("*", "Button", true, false):
                if button.text == "CANCELAR": button.pressed.emit()
        var hud := tree.get_first_node_in_group("hud") as CanvasLayer
        hidden = hidden + 1 if is_free() and hud != null and not hud.visible else 0
        if hidden == 120: judge.blame("%s: con control y sin botones en pantalla" % room_name())
        var y := player().global_position.y
        if y < -8.0 or y > 15.0: judge.blame("%s: Isabella fuera de la sala %s" % [room_name(), player().global_position])
    func _now() -> String:
        return "%s (%s)" % [room_name(), why_stuck()]
    func _mischief() -> void:
        var what: String = ["pausa", "cierra", "corte", "muere", "mochila", "mochila", "aporrea", "aporrea", "aporrea"][rng.randi() % 9]
        count[what] = int(count.get(what, 0)) + 1
        var at := _now()
        if OS.has_environment("PASOS"): print("      ~ ", what, " en ", at)
        match what:
            "pausa":
                main().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
                await tick()
                if main() != null: main().notification(Node.NOTIFICATION_APPLICATION_RESUMED)
            "cierra", "corte":
                var free := is_free()
                GameState.room_path = room().scene_file_path
                var before: Dictionary = judge.photo()
                var spot := player().global_position
                if what == "cierra": main().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
                var kept := FileAccess.file_exists("user://session_resume.json")
                await _reopen()
                if not await wait_free(90.0) :
                    if main() != null: judge.blame("tras %s en %s: no vuelve (%s)" % [what, at, _now()])
                elif what == "cierra" and kept:
                    judge.nothing_lost(before, "tras cerrar en " + at)
                    if free and player().global_position.distance_to(spot) > 0.8: judge.blame("tras cerrar en %s aparece a %.1f m" % [at, player().global_position.distance_to(spot)])
                _forget()
            "muere":
                if not player().is_alive(): return
                assisted = false
                player().cinematic_immune = false if rng.randi() % 2 == 0 and not Dialogue.is_open() else player().cinematic_immune
                player()._invulnerable_time = 0.0
                player().take_damage(999, player().global_position + Vector3.FORWARD)
                judge._health = player().health   # este golpe es del jugador caótico: que «al volver la golpean» no lo cuente
                if not player().is_alive():
                    await _die(at)
                    _forget()
                assisted = true
            "mochila":
                var hud: Node = tree.get_first_node_in_group("hud")
                if player().is_alive() and not player().controls_locked: hud.inventory_requested.emit()
                var menu: Node = tree.get_first_node_in_group("inventory_menu")
                if menu.visible:
                    for i in rng.randi_range(1, 6):
                        menu.select(rng.randi() % 16)
                        if Dialogue.is_open(): break
                        for button in menu.find_children("*", "Button", true, false):
                            if button.is_visible_in_tree() and not button.disabled and rng.randi() % 7 == 0 and not (button.text in ["DIAG", "DESCARTAR", "OPCIONES"]) and not button.text.begins_with("BRILLO"):
                                button.pressed.emit()
                        await tree.physics_frame
                    while Dialogue.is_open():
                        Dialogue.advance()
                        await tree.physics_frame
                    if is_instance_valid(menu): menu.close()
            "aporrea":
                for i in rng.randi_range(30, 150):
                    if main() == null or player() == null: break
                    if i % 8 == 0:
                        release_all()
                        steer(Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU), 1.0)
                        for action: StringName in [&"interact", &"fire", &"aim"]:
                            if rng.randi() % 3 == 0: tap(action)
                        if rng.randi() % 4 == 0: Input.action_press(&"aim")
                    await tick()
                release_all()
    func _forget() -> void:
        judge.once.clear()
        brain.tried.clear(); brain.fails.clear(); brain.pending.clear(); brain.visits.clear()
    func _die(at: String) -> void:
        var hud: Node = tree.get_first_node_in_group("hud")
        for i in 60 * 9:
            await tick()
            if not is_instance_valid(hud) or hud.death_screen.visible: break
        if not is_instance_valid(hud): return
        if not hud.death_screen.visible:
            judge.blame("murió en %s y no sale la pantalla de muerte" % at)
        var old := main()
        var how: String = ["Retry", "title", "reward"][rng.randi() % 3]
        if how == "title":
            hud.title_requested.emit()
            await _title()
        elif how == "reward": hud.rewarded_continue_requested.emit()
        else: (hud.get_node("DeathScreen/Retry") as Button).pressed.emit()
        for i in 60 * 5:
            await tick()
            if main() != null and main() != old: break
        if not await wait_free(90.0) and main() != null: judge.blame("murió en %s, %s, y no vuelve (%s)" % [at, how, _now()])
    func _reopen() -> void:
        await brain.tricks.reboot()
        await _title()
    func _title() -> void:
        for i in 60 * 15:
            if main() != null: return
            var scene: Node = tree.current_scene
            if scene != null and scene.scene_file_path.ends_with("title_screen.tscn"):
                var button := scene.get_node("Menu/Continue") as Button
                if button.disabled: judge.blame("en el título no hay partida para continuar")
                button.pressed.emit()
                await tree.process_frame
                await tree.process_frame
                await tree.process_frame
                return
            await tick()

class Terca extends "res://tests/bot/bot_brain.gd":
    func _choose() -> Dictionary:   # lo que una maldad cortó a medias no cuenta como probado
        var plan := super()
        if plan.is_empty():
            tried.clear(); fails.clear(); pending.clear(); visits.clear()
            visits[body.room_name()] = 1
            look_around()
            plan = super()
        return plan

func _play(way: String) -> void:
    print("== ", way, " semilla ", OS.get_environment("SEMILLA"))
    SaveSystem.save_path = "user://caos.json"
    SaveSystem.delete_save()
    preload("res://systems/session_resume.gd").clear_session()
    _judge = JUDGE.new()
    var body := Caos.new(self, _judge)
    body.rng.seed = int(OS.get_environment("SEMILLA"))
    if OS.has_environment("CADA"): body.every = int(OS.get_environment("CADA"))
    _body = body
    _brain = Terca.new(_body, _judge, {"saves": true} if body.rng.randi() % 2 == 0 else {"hurried": true, "flees": true})
    body.brain = _brain
    change_scene_to_file("res://ui/title/title_screen.tscn")
    await _wait_scene("title_screen.tscn")
    (current_scene.get_node("Menu/NewGame") as Button).pressed.emit()
    await _wait_scene("main.tscn")
    for chapter: int in [1, 2]:
        if not await _brain.play_chapter(200.0): break
        print("  capítulo %d terminado, %.1f min; %s" % [chapter, _body.frames / 3600.0, body.count])
        if not await _end_of(chapter): break
    failures.assign(_judge.problems)
    if not _finished: print("  NO TERMINÓ: ", _judge.said.slice(-3))
