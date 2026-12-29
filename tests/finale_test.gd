extends "res://tests/test_case.gd"
## El fin del capítulo 2 y los créditos que suben: silencio, música, CONTINUARÁ…, botones, créditos solos (o con el botón) y vuelta al título.
## Uso: godot --headless --path . -s res://tests/finale_test.gd

const END := "res://ui/chapter_end/chapter_end.tscn"
const TITLE := "res://ui/title/title_screen.tscn"
const TEXT := preload("res://ui/chapter_end/credits_text.gd")
const SPEED := 6.0


func _run() -> void:
    SaveSystem.save_path = "user://finale_test.json"
    _texts()
    await _first_chapter()
    await _whole()
    await _button_and_skip()
    await _back()
    _finish()


## Lo que obligan a nombrar las licencias, en los que suben y en la lista completa.
func _texts() -> void:
    var roll := ""
    for line: Array in TEXT.LINES:
        roll += line[1] + "\n"
    var full := FileAccess.get_file_as_string("res://CREDITS.md")
    for required in ["Kevin MacLeod", "Ossuary 1 - A Beginning", "Dark Fog", "Unseen Horrors", "Hidden Past", "Heartbreaking", "Lightless Dawn",
            "creativecommons.org/licenses/by/4.0", "vinish.dev", "Pixelhouse", "2020 Microsoft", "CMU Graphics Lab", "mocap.cs.cmu.edu", "NSF EIA-0196217",
            "Josefin Sans", "A Lurking Evil", "congusbongus", "Godot Engine"]:
        _check(required in roll, "créditos que suben: nombran %s" % required)
        _check(required in full, "CREDITS.md: nombra %s" % required)
    _check(not "arabiner" in roll and not "arabiner" in full, "créditos: solo milicia")


func _open(chapter: int) -> Control:
    GameState.new_game()
    GameState.set_flag("last_chapter_done", chapter)
    change_scene_to_file(END)
    for i in 60:
        await process_frame
        if current_scene != null and current_scene.scene_file_path == END and current_scene.is_node_ready():
            break
    return current_scene as Control


func _first_chapter() -> void:
    var screen := await _open(1)
    _check(not screen.has_node("Finale") and not screen.get_node("Line").visible, "fin del capítulo 1: igual que siempre")
    _check(screen.modulate.a == 1.0 and screen.get_node("Background").modulate.a == 1.0, "fin del capítulo 1: el fondo es negro desde el primer cuadro")


func _whole() -> void:
    var screen := await _open(2)
    var finale := screen.get_node("Finale")
    var music := finale.get("music") as AudioStreamPlayer
    _check(screen.modulate.a == 1.0, "final: negro desde el primer cuadro")
    _check(not music.playing and not screen.get_node("Buttons").visible, "final: parte en silencio y sin botones")
    Engine.time_scale = SPEED
    await _seconds(3.0)
    _check(music.playing and music.bus == &"Music", "final: después suena la música, con el volumen de la música")
    _check(screen.get_node("Title").modulate.a > 0.95 and screen.get_node("Next").modulate.a < 0.05, "final: primero el título, CONTINUARÁ… todavía no")
    await _seconds(5.0)
    _check(screen.get_node("Next").modulate.a > 0.95 and screen.get_node("Buttons").visible, "final: CONTINUARÁ… y los botones")
    _check(not screen.has_node("CreditsRoll"), "final: los créditos esperan")
    await _seconds(6.0)
    _check(screen.has_node("CreditsRoll"), "final: los créditos suben solos")
    if not screen.has_node("CreditsRoll"):
        return
    var roll := screen.get_node("CreditsRoll")
    var column := roll.get_node("Column") as Control
    var best := {}
    var wide := 0
    var rooms := {}
    while is_instance_valid(roll) and roll.get("_clock") < 52.0:
        for label: Label in roll.get_node("Column/Text").get_children():
            best[label] = maxf(best.get(label, 0.0), label.modulate.a)
            if label.size.x > column.size.x + 1.0:
                wide += 1
        rooms[(roll.get("_front") as TextureRect).texture] = true
        await process_frame
    var unread := best.keys().filter(func(label: Label) -> bool: return best[label] < 0.99)
    _check(best.size() == TEXT.LINES.size() and unread.is_empty(), "créditos: cada línea llega a verse entera (%d de %d)" % [best.size() - unread.size(), TEXT.LINES.size()])
    _check(wide == 0, "créditos: ninguna línea se sale de su columna")
    _check(rooms.size() == 7 and not rooms.has(null), "créditos: pasan las siete salas (%d)" % rooms.size())
    _check(music.playing, "créditos: la música sigue")
    await _seconds(4.0)
    _check(roll.get_node("Closing").modulate.a > 0.9 and not roll.get_node("Skip").visible, "créditos: cierran con el nombre del juego")
    await _until_title(14.0)
    _check(_at_title(), "créditos: al terminar se vuelve al título")
    Engine.time_scale = 1.0


func _button_and_skip() -> void:
    var screen := await _open(2)
    Engine.time_scale = SPEED
    await _seconds(7.5)
    Engine.time_scale = 1.0
    screen.get_node("Buttons/Continue").pressed.emit()
    screen.get_node("Buttons/Continue").pressed.emit()
    await _frames(5)
    var rolls := screen.get_children().filter(func(node: Node) -> bool: return node.name.begins_with("CreditsRoll")).size()
    _check(rolls == 1, "CRÉDITOS: los abre una sola vez (%d)" % rolls)
    Engine.time_scale = SPEED
    await _seconds(6.0)   # pasa la hora en que salen solos
    Engine.time_scale = 1.0
    rolls = screen.get_children().filter(func(node: Node) -> bool: return node.name.begins_with("CreditsRoll")).size()
    _check(rolls == 1, "CRÉDITOS: después no se abren de nuevo encima (%d)" % rolls)
    screen.get_node("CreditsRoll/Skip").pressed.emit()
    await _until_title(3.0)
    _check(_at_title(), "SALTAR: vuelve al título")


func _back() -> void:
    var screen := await _open(2)
    screen.get_node("Finale").call("roll")
    await _frames(5)
    root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
    await _until_title(3.0)
    _check(_at_title(), "«Atrás» en los créditos: vuelve al título")


func _at_title() -> bool:
    return current_scene != null and current_scene.scene_file_path == TITLE


func _until_title(limit: float) -> void:
    for i in int(limit / 0.25):
        if _at_title():
            return
        await _seconds(0.25)
