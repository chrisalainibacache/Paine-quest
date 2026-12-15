extends "res://tests/test_case.gd"
## Todas las líneas de los capítulos 1 y 2 (salas de station/ y tracks/, y documentos) pasan por la caja de diálogo nueva
## (hablante, color, texto) y por el lector de documentos sin tardar más de 50 ms cada una (dev-7: «se cuelga al leer»).
const DIRS := ["res://levels/station/", "res://levels/tracks/"]
const LIMIT_MS := 50.0


func _run() -> void:
    await _start_game("user://lines_test.json")
    var dialogue: Dialogue = Dialogue._instance
    var lines := PackedStringArray()
    for dir in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") or file.ends_with(".tscn.remap"):
                _collect_scene(load(dir + file.trim_suffix(".remap")) as PackedScene, lines)
    _check(lines.size() > 200, "hay líneas para revisar (%d)" % lines.size())
    var worst := 0.0
    var worst_line := ""
    for line in lines:
        var t0 := Time.get_ticks_usec()
        Dialogue.speaker_of(line)
        dialogue._show_text(line)
        var ms := (Time.get_ticks_usec() - t0) / 1000.0
        if ms > worst:
            worst = ms
            worst_line = line
        if ms > LIMIT_MS:
            _check(false, "línea en %.1f ms: %s" % [ms, line.left(60)])
    _check(worst <= LIMIT_MS, "%d líneas por la caja de diálogo; la peor %.2f ms («%s»)" % [lines.size(), worst, worst_line.left(40)])
    dialogue.box.visible = false
    # Documentos: se paginan y se muestran página por página.
    var docs := 0
    for file in DirAccess.get_files_at("res://data/documents/"):
        if not (file.ends_with(".tres") or file.ends_with(".tres.remap")):
            continue
        var doc := load("res://data/documents/" + file.trim_suffix(".remap")) as DocumentData
        if doc == null:
            continue
        docs += 1
        var t0 := Time.get_ticks_usec()
        Dialogue.read(doc)   # sin await: la prueba hojea y cierra mientras está abierto
        await _frames(2)
        _check(Dialogue.is_open(), "documento %s: se abre" % file)
        while dialogue._reader_page_index < dialogue._reader_pages.size() - 1:
            dialogue._next_reader_page()
            await _frames(1)
        var ms := (Time.get_ticks_usec() - t0) / 1000.0
        dialogue._close_reader()
        await _frames(3)
        _check(not Dialogue.is_open(), "documento %s: se cierra" % file)
        # 2 + páginas cuadros a ~16 ms en headless; más que eso es trabajo de más.
        var budget := LIMIT_MS + 20.0 * (2 + dialogue._reader_pages.size())
        _check(ms <= budget, "documento %s: abrir y hojear %d págs. en %.1f ms (máx %.0f)" % [file, dialogue._reader_pages.size(), ms, budget])
    _check(docs > 5, "hay documentos (%d)" % docs)
    _finish()


## Junta los PackedStringArray / String con texto de diálogo de todos los nodos de una escena.
func _collect_scene(scene: PackedScene, out: PackedStringArray) -> void:
    if scene == null:
        return
    var state := scene.get_state()
    for n in state.get_node_count():
        for p in state.get_node_property_count(n):
            var value: Variant = state.get_node_property_value(n, p)
            if value is PackedStringArray:
                for line: String in value:
                    if line.length() > 3:
                        out.append(line)
