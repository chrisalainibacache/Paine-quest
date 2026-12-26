extends "res://tests/test_case.gd"
## Documentos y notas: cada tipo de papel (style) se dibuja sin errores y sin crear recursos al abrir,
## la letra declarada existe y cubre todo el texto, los documentos «sin fecha» no empiezan con fecha u hora,
## las claves y pistas de los capítulos 1 y 2 siguen escritas igual y el lector abre, hojea y cierra todos.

const Styles := preload("res://ui/reader/document_styles.gd")
const DOC_DIR := "res://data/documents/"
## Zona útil 1280×720 centrada en la pantalla (en headless la ventana mide otra cosa, por eso se mide desde el centro).
const SAFE := Rect2(-640, -360, 1280, 720)
const BOOK_STYLES := ["book"]
const DATE_START := "^\\s*((lunes|martes|mi[eé]rcoles|jueves|viernes|s[aá]bado|domingo)\\b|\\d{1,2}[:.]\\d{2}|\\d{1,2}/\\d{1,2}\\b)"

## Documentos de los capítulos 1 y 2 y lo que NO puede faltar en su texto (claves, pistas, hechos del canon).
## Sacado del estado de origin/desarrollo antes de reescribirlos; los tachones [s] no cuentan como texto válido.
const CAP12 := {
    "platform_note": ["6:30", "Alameda", "Linderos", "El jefe dice que esperemos adentro", "hombre tirado en el andén", "curado", "me siguió con los ojos", "No se le acerquen"],
    "station_notice": ["servicios a Santiago", "tren de evacuación", "Son las once", "cerraron la línea en Buin", "La pistola del guardia quedó en la boletería", "llave de la reja de la rampa", "en la bodega, al fondo del pasillo de servicio", "Rosa"],
    "ticket_log": ["6:55", "7:05", "7:12", "6:30", "seis veces", "7:20", "7:40", "bodega", "escritorio", "Su pistola y unas balas", "con su arma larga, atravesada", "Rosa, boletería"],
    "station_safe_note": ["Raúl", "la pistola de don Héctor quedó en el escritorio", "El arma larga está atrancando la puerta de la bodega", "en su casillero, el H. SOTO", "la hora que usted dijo", "6:30", "está en el libro", "el reloj de la sala se paró ahí mismo", "Rosa"],
    "stationmaster_diary": ["El 6:30 quedó volcado en el desvío, antes de Linderos", "Jorge, el maquinista", "coche 3", "miliciano", "bodega", "escopeta", "candado a la reja de la rampa", "La llave queda en el cajón de esta mesa", "Don Héctor", "me voy a la of"],
    "carabinero_notebook": ["6:30", "coche 3", "Rojas", "Linderos", "22:30", "alto, mucho más alto que un hombre", "Arrastra un fierro", "gato", "bodega", "cinco cartuchos", "Cabo Fuentes, Milicia de Buin"],
    "passenger_ticket": ["Boleto Paine – Alameda, 6:30. Coche 3, asiento 14.", "El caballero del asiento 15 subió en Paine con la mano vendada", "Al rato empezó a toser sangre", "Le avisé al conductor y se rió", "Ahora ya nadie se ríe."],
    "conductor_log": ["6:30", "D-16008", "Jorge Muñoz", "212", "6:41", "coche 3", "milicia en Buin", "6:44", "6:45", "llave del maquinista en el estuche, bajo mi", "asiento", "candados de EFE", "6:46", "6:47", "desvío", "6:48"],
    "engineer_note": ["desvío a propósito", "coche 3", "Alameda", "Santiago", "calavera", "no se cansa", "212", "el frío", "cuarto de relés", "Si golpeo, no abran", "Jorge Muñoz, maquinista del D-16008"],
    "walkway_note": ["patio entero", "Jorge", "vía norte libre", "muy alto", "drenaje", "L."],
    "loco_driver_report": ["6:52", "cañería del estanque", "petróleo prendió la locomotora", "válvulas", "radio tres veces", "Nadie respondió", "J. M."],
    "cargo_manifest": ["D-16008", "CARGA DE SERVICIO", "destacamento de Buin", "cartuchos de caza decomisados", "estiba alta del galpón, junto a la pasarela", "próximo servicio"],
}
## Documentos nuevos de la cabina de señales (libro de turnos y manual): sin pistas de puzle, solo ambiente.
## El boleto del asiento 15 se conserva palabra por palabra (decisión de dirección): tiene 5 frases.
const LENGTH_EXCEPTIONS := {"passenger_ticket": 5}
const CAP12_NEW := ["signal_shift_book", "signal_manual"]

var _tags := RegEx.new()
var _date := RegEx.new()
var _sentence_end := RegEx.new()
var _theme_font: Font


func _run() -> void:
    _tags.compile("\\[/?(s|i|b|u|font_size(=\\d+)?)\\]")
    _date.compile(DATE_START)
    _sentence_end.compile("[.!?]+(\\s+|$)")
    _theme_font = (load("res://ui/theme/paine_theme.tres") as Theme).default_font
    await _start_game("user://documents_test.json")
    var docs := _all_documents()
    _check(docs.size() >= 45, "hay documentos (%d)" % docs.size())
    _declarations(docs)
    _styles_exist()
    _fonts_cover_text(docs)
    _undated_start(docs)
    _cap12_keys(docs)
    _cap12_length(docs)
    _no_sync_loads()
    await _open_everything(docs)
    await _styles_render()
    await _no_new_resources(docs)
    await _long_text_scrolls()
    _finish()


func _all_documents() -> Dictionary:
    var out := {}
    for file in DirAccess.get_files_at(DOC_DIR):
        if file.ends_with(".tres") or file.ends_with(".tres.remap"):
            var doc := load(DOC_DIR + file.trim_suffix(".remap")) as DocumentData
            if doc != null:
                out[doc.id] = doc
    return out


## Texto tal como se lee: sin etiquetas BBCode y con los corchetes escapados.
func _plain(text: String) -> String:
    return _tags.sub(text, "", true).replace("[lb]", "[").replace("[rb]", "]")


func _declarations(docs: Dictionary) -> void:
    for id: String in docs:
        var doc: DocumentData = docs[id]
        _check(Styles.has_style(doc.style), "%s: estilo «%s» existe" % [id, doc.style])
        for page_style in doc.page_styles:
            _check(Styles.has_style(page_style), "%s: estilo de página «%s» existe" % [id, page_style])
        _check(doc.page_styles.is_empty() or doc.page_styles.size() == doc.pages.size(), "%s: un estilo por página" % id)
        _check(doc.hand.is_empty() or Styles.FONTS.has(doc.hand), "%s: la letra «%s» existe" % [id, doc.hand])
        # BBCode balanceado: cada [s], [i], [b] y [font_size] se cierra y no quedan corchetes sueltos.
        for page in doc.pages:
            var opens := 0
            for tag in ["[s]", "[i]", "[b]", "[u]"]:
                opens += page.count(tag) - page.count(tag.replace("[", "[/"))
            opens += page.count("[font_size=") - page.count("[/font_size]")
            _check(opens == 0 and _only_escaped(page), "%s: BBCode cerrado y sin corchetes sueltos" % id)
    _check(Styles.STYLES.size() >= 8, "hay al menos 8 tipos de papel (%d)" % Styles.STYLES.size())


func _only_escaped(page: String) -> bool:
    var cleaned := _tags.sub(page, "", true).replace("[lb]", "").replace("[rb]", "")
    return "[" not in cleaned and "]" not in cleaned


func _styles_exist() -> void:
    for style_id: String in Styles.STYLES:
        var st: Dictionary = Styles.STYLES[style_id]
        var hand := String(st["hand"])
        _check(hand.is_empty() or Styles.font_of(hand) != null, "estilo %s: su letra «%s» está precargada" % [style_id, hand])
        _check(Vector2(st["sheet"]).x <= 800.0 and Vector2(st["sheet"]).y <= 510.0, "estilo %s: cabe en el visor 800×510" % style_id)


## Letra efectiva de la página `index`: la del autor o la del estilo; "" = fuente del tema.
func _font_for(doc: DocumentData, index: int) -> Font:
    var st := Styles.get_style(Styles.style_id_for_page(doc, index))
    var hand := Styles.hand_for(st, doc.hand if String(st["hand"]) in ["apurada", "molde", "temblorosa", "elegante", "marcador"] else "")
    return Styles.font_of(hand) if not hand.is_empty() else _theme_font


func _missing_chars(font: Font, text: String) -> String:
    var missing := ""
    for i in text.length():
        var c := text.unicode_at(i)
        if c in [10, 13, 32, 9]:
            continue
        if not font.has_char(c) and not missing.contains(text[i]):
            missing += text[i]
    return missing


func _fonts_cover_text(docs: Dictionary) -> void:
    for id: String in docs:
        var doc: DocumentData = docs[id]
        for index in doc.pages.size():
            var font := _font_for(doc, index)
            var missing := _missing_chars(font, _plain(doc.pages[index]))
            _check(missing.is_empty(), "%s p.%d: la letra cubre todo el texto (faltan «%s»)" % [id, index + 1, missing])
        # Encabezado y pie se dibujan con la letra impresa de cada estilo (o la del autor).
        var header_chars := (doc.header + doc.footer).replace("¦", "").replace("|", "").replace("\n", "")
        var header_font: Font = _font_for(doc, 0)
        match Styles.get_style(doc.style)["bg"]:
            "form": header_font = Styles.font_of("maquina")
            "letter", "book": header_font = Styles.font_of("imprenta")
            "ticket", "ticket_back": header_font = Styles.font_of("boleto")
            "chat": header_font = _theme_font
        _check(_missing_chars(header_font, header_chars).is_empty(), "%s: la letra cubre su encabezado y pie" % id)


func _undated_start(docs: Dictionary) -> void:
    var undated := 0
    for id: String in docs:
        var doc: DocumentData = docs[id]
        if doc.dated:
            continue
        undated += 1
        for index in doc.pages.size():
            var plain := _plain(doc.pages[index]).strip_edges()
            _check(_date.search(plain) == null, "%s p.%d: sin fecha ni hora al comienzo" % [id, index + 1])
    _check(undated >= 9, "los apuntes sin fecha son varios (%d)" % undated)
    # Los que sí llevan hora (libros de registro, boleto) son a propósito.
    for id in ["ticket_log", "conductor_log", "passenger_ticket"]:
        _check((docs[id] as DocumentData).dated, "%s lleva fecha/hora a propósito" % id)


func _cap12_keys(docs: Dictionary) -> void:
    for id: String in CAP12:
        _check(docs.has(id), "%s existe" % id)
        if not docs.has(id):
            continue
        var text := _plain(" ".join((docs[id] as DocumentData).pages)).replace("\n", " ")
        for token: String in CAP12[id]:
            _check(token in text, "%s: sigue diciendo «%s»" % [id, token])
        # Lo tachado no puede ser lo único que sostenga una pista: ninguna palabra clave va dentro de [s].
        for page in (docs[id] as DocumentData).pages:
            for struck in _struck_words(page):
                for token: String in CAP12[id]:
                    _check(struck.length() > token.length() or not struck.contains(token) or token.length() < 3, "%s: «%s» no queda tachado" % [id, token])
    for id in CAP12_NEW:
        _check(docs.has(id) and (docs[id] as DocumentData).pages.size() > 0, "%s existe (documento nuevo de la cabina)" % id)
    # La clave 0712 del candado se lee en el libro: la hora 7:12 sigue en su fila.
    _check("7:12 — Volvieron pasajeros del 6:30" in " ".join((docs["ticket_log"] as DocumentData).pages), "la hora 7:12 sigue en el libro de la boletería (clave 0712)")


func _struck_words(page: String) -> PackedStringArray:
    var out := PackedStringArray()
    var rest := page
    while true:
        var a := rest.find("[s]")
        if a < 0:
            break
        var b := rest.find("[/s]", a)
        if b < 0:
            break
        out.append(rest.substr(a + 3, b - a - 3))
        rest = rest.substr(b + 4)
    return out


## Notas de hasta 4 frases por página (libros y manuales hasta 6).
func _cap12_length(docs: Dictionary) -> void:
    for id: String in CAP12.keys() + CAP12_NEW:
        if not docs.has(id):
            continue
        var doc: DocumentData = docs[id]
        var limit: int = LENGTH_EXCEPTIONS.get(id, 6 if doc.style in BOOK_STYLES else 4)
        for index in doc.pages.size():
            var sentences := 0
            for paragraph in _plain(doc.pages[index]).replace("H. SOTO", "H SOTO").split("\n"):
                var line := paragraph.strip_edges()
                # Firmas, títulos en mayúsculas, filas de libro de horas y garabatos descritos no cuentan como frases.
                if line.is_empty() or line.begins_with("—") or line.begins_with("[") or line == line.to_upper():
                    continue
                var count := maxi(1, _sentence_end.search_all(line).size())
                if doc.style == "ledger":
                    count = 1 if count <= 3 else count - 2
                sentences += count
            _check(sentences <= limit + (2 if doc.style == "ledger" else 0), "%s p.%d: %d frases (máx %d)" % [id, index + 1, sentences, limit])


func _no_sync_loads() -> void:
    for path in ["res://ui/reader/document_view.gd", "res://ui/reader/ruled_content.gd", "res://ui/reader/document_styles.gd"]:
        var source := FileAccess.get_file_as_string(path)
        var clean := source.replace("preload(", "")
        _check(not clean.contains("load(") and not clean.contains("FontFile.new") and not clean.contains("FontVariation.new"),
            "%s no carga ni crea fuentes al abrir" % path.get_file())
    var dialogue_src := FileAccess.get_file_as_string("res://ui/dialogue/dialogue.gd")
    var read_part := dialogue_src.substr(dialogue_src.find("func _read("), dialogue_src.find("func _previous_reader_page") - dialogue_src.find("func _read("))
    _check(not read_part.replace("preload(", "").contains("load("), "el lector de Dialogue no carga nada del disco")


## Abre, hojea y cierra cada documento con el visor real: sin errores, pausa y vuelve a como estaba.
func _open_everything(docs: Dictionary) -> void:
    var dialogue: Dialogue = Dialogue._instance
    var total_pages := 0
    for id: String in docs:
        var doc: DocumentData = docs[id]
        var paused_before := paused
        Dialogue.read(doc)
        await _frames(2)
        var ok := Dialogue.is_open() and dialogue.reader.visible and paused
        var pages := dialogue._reader_pages.size()
        total_pages += pages
        var inside := true
        for page in pages:
            inside = inside and not dialogue.reader_body.text.is_empty()
            inside = inside and _in_safe(dialogue.reader_view) and _in_safe(dialogue.reader_close) and _in_safe(dialogue.reader_next) \
                    and _in_safe(dialogue.reader_title) and _in_safe(dialogue.reader_page)
            if page < pages - 1:
                dialogue._next_reader_page()
                await _frames(1)
        dialogue._close_reader()
        await _frames(3)
        _check(ok and inside and not Dialogue.is_open() and paused == paused_before, "%s: abre, hojea (%d págs.) y cierra" % [id, pages])
    _check(total_pages >= docs.size(), "se recorrieron %d páginas" % total_pages)


func _in_safe(control: Control) -> bool:
    var center := root.get_visible_rect().size * 0.5
    var rect := control.get_global_rect()
    return SAFE.encloses(Rect2(rect.position - center, rect.size))


## Cada tipo de papel dibuja un texto de muestra con y sin encabezado.
func _styles_render() -> void:
    var dialogue: Dialogue = Dialogue._instance
    for style_id: String in Styles.STYLES:
        for header in ["", "Encabezado de prueba|Segunda columna"]:
            var doc := DocumentData.new()
            doc.id = "muestra_%s" % style_id
            doc.title = "Muestra"
            doc.style = style_id
            doc.header = header
            doc.footer = "N° 1"
            doc.pages = PackedStringArray(["6:55 — Texto de muestra con acentos: áéíóú ñ ¿qué? ¡no! «así».\n\n7:05 — [s]Tachado[/s] y [lb]garabato[rb]."])
            Dialogue.read(doc)
            await _frames(3)
            var view: Control = dialogue.reader_view
            _check(dialogue.reader.visible and view.style_id == style_id and not dialogue.reader_body.text.is_empty(), "estilo %s se dibuja (encabezado «%s»)" % [style_id, header.left(6)])
            dialogue._close_reader()
            await _frames(2)


## Abrir documentos otra vez no crea recursos nuevos (fuentes, estilos, texturas).
func _no_new_resources(docs: Dictionary) -> void:
    var dialogue: Dialogue = Dialogue._instance
    var ids: Array = docs.keys()
    ids.sort()
    for pass_index in 3:
        for id: String in ids:
            Dialogue.read(docs[id])
            await _frames(1)
            dialogue._next_reader_page()
            dialogue._close_reader()
            await _frames(1)
    # La sala prepara por su cuenta, en otro hilo, la escena de don Arturo y los movimientos de los infectados: se cuenta cuando ya terminó.
    var last := -1.0
    while Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT) != last:
        last = Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
        await _seconds(1.5)
    var before := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
    var nodes_before := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
    for id: String in ids:
        Dialogue.read(docs[id])
        await _frames(1)
        dialogue._next_reader_page()
        dialogue._close_reader()
        await _frames(1)
    var after := Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)
    _check(after <= before + 1, "abrir los %d documentos otra vez no crea recursos (antes %d, después %d)" % [ids.size(), before, after])
    _check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes_before + 2, "abrir documentos no deja nodos nuevos")


## Un texto larguísimo no se corta: queda con scroll táctil en el papel.
func _long_text_scrolls() -> void:
    var dialogue: Dialogue = Dialogue._instance
    var words := PackedStringArray()
    for i in 220:
        words.append("palabra%d" % i)
    for style_id: String in ["plain", "spiral", "crumpled", "sticky", "ticket", "book"]:
        var doc := DocumentData.new()
        doc.id = "largo_%s" % style_id
        doc.title = "Largo"
        doc.style = style_id
        doc.pages = PackedStringArray([" ".join(words)])
        Dialogue.read(doc)
        await _frames(4)
        var scroll: ScrollContainer = dialogue.reader_view.scroll
        var bar := scroll.get_v_scroll_bar()
        _check(bar.max_value > bar.page + 1.0 and scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and scroll.mouse_filter == Control.MOUSE_FILTER_STOP,
            "%s: el texto largo se desplaza con el dedo (%.0f > %.0f)" % [style_id, bar.max_value, bar.page])
        dialogue._close_reader()
        await _frames(2)
