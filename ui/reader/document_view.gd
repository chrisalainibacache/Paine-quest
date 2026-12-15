extends Control
## Papel del lector: dibuja el fondo de cada tipo de documento (libreta, agenda, boleto, nota
## adhesiva...) con primitivas de Control y muestra el texto en un RichTextLabel con scroll táctil.
## No carga ni crea fuentes o recursos al abrir: todo sale de document_styles.gd (precargado).

const Styles := preload("res://ui/reader/document_styles.gd")
const HANDWRITING := ["apurada", "molde", "temblorosa", "elegante", "marcador"]
const DEFAULT_PAD := 10.0
const LEDGER_FIRST_COLUMN := 128.0

@onready var scroll: ScrollContainer = $Scroll
@onready var content: MarginContainer = $Scroll/Content
@onready var body: RichTextLabel = $Scroll/Content/Body

var style: Dictionary = {}
var style_id := ""
var _hand_id := ""
var _font: Font
var _font_size := 25
var _doc_id := ""
var _header := ""
var _footer := ""
var _rng := RandomNumberGenerator.new()
var _poly := PackedVector2Array()
var _tilt := 0.0
var _pad := DEFAULT_PAD
# Recursos que se crean una sola vez (no por apertura).
var _phone_box := StyleBoxFlat.new()
var _phone_bar := StyleBoxFlat.new()
var _pill := StyleBoxFlat.new()
var _strip_tags := RegEx.new()
var _ledger_row := RegEx.new()


func _ready() -> void:
    _strip_tags.compile("\\[/?[a-z_]+[^\\]]*\\]")
    _ledger_row.compile("^(\\d{1,2}[:.]\\d{2})\\s+—\\s+(.*)$")
    _phone_box.set_corner_radius_all(34)
    _phone_box.set_border_width_all(4)
    _phone_bar.set_corner_radius_all(0)
    _phone_bar.corner_radius_top_left = 30
    _phone_bar.corner_radius_top_right = 30
    _pill.set_corner_radius_all(20)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    body.bbcode_enabled = true
    body.fit_content = true
    body.scroll_active = false
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.mouse_filter = Control.MOUSE_FILTER_IGNORE
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.mouse_filter = Control.MOUSE_FILTER_IGNORE
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    scroll.mouse_filter = Control.MOUSE_FILTER_STOP   # el dedo arrastra el texto


## Prepara papel, letra y márgenes del documento para el estilo dado.
func apply_style(document: DocumentData, new_style_id: String, page_index: int = 0) -> void:
    var new_header := _per_page(document.header, page_index)
    var new_footer := _per_page(document.footer, page_index)
    var changed := new_style_id != style_id or document.id != _doc_id or new_header != _header or new_footer != _footer
    style_id = new_style_id if Styles.has_style(new_style_id) else Styles.DEFAULT_STYLE
    style = Styles.get_style(style_id)
    _doc_id = document.id
    _header = new_header
    _footer = new_footer
    var default_hand := String(style.get("hand", ""))
    _hand_id = default_hand
    if default_hand in HANDWRITING and document.hand in HANDWRITING:
        _hand_id = document.hand
    _font = Styles.font_of(_hand_id)
    _font_size = int(style["size"])
    if _hand_id != default_hand and Styles.FONTS.has(_hand_id):
        _font_size = int(Styles.FONTS[_hand_id]["size"])
    var ink: Color = style["ink"]
    for font_name in ["normal_font", "bold_font", "italics_font", "bold_italics_font", "mono_font"]:
        if _font != null:
            body.add_theme_font_override(font_name, _font)
        else:
            body.remove_theme_font_override(font_name)
    for size_name in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size", "mono_font_size"]:
        body.add_theme_font_size_override(size_name, _font_size)
    body.add_theme_color_override("default_color", ink)
    var lead := float(style["lead"])
    var natural := _line_height_natural()
    if lead <= 0.0:
        lead = natural
    body.add_theme_constant_override("line_separation", int(maxf(lead - natural, 0.0)) + (0 if _font == null else 0))
    _pad = float(style.get("pad", DEFAULT_PAD))
    # Papel y zona de texto (el papel está centrado en la vista).
    var sheet: Vector2 = style["sheet"]
    var m := _margin()
    var origin := (size - sheet) * 0.5
    scroll.position = origin + Vector2(0.0, m.y)
    scroll.size = Vector2(sheet.x, sheet.y - m.y - m.w)
    content.add_theme_constant_override("margin_left", int(m.x))
    content.add_theme_constant_override("margin_right", int(m.z))
    content.add_theme_constant_override("margin_top", int(_pad))
    content.add_theme_constant_override("margin_bottom", int(DEFAULT_PAD))
    content.custom_minimum_size = Vector2(0.0, scroll.size.y)
    var rule_dy := 0.0
    if _font != null:
        rule_dy = _font.get_ascent(_font_size) + _font.get_descent(_font_size) * 0.2
    var grid_size := 24.0
    content.configure(String(style["lines"]), lead, rule_dy, _pad, style.get("rule", Color.TRANSPARENT), grid_size)
    _tilt = float(style["tilt"])
    if changed:
        _rng.seed = hash(_doc_id) + hash(style_id)
        # La inclinación cambia de lado según el documento, pero es siempre leve.
        if _rng.randi() % 2 == 0:
            _tilt = -_tilt
        _build_outline()
        queue_redraw()


## Encabezado o pie de la página `index`: "a¦b" da "a" en la primera y "b" en la segunda.
func _per_page(value: String, index: int) -> String:
    var parts := value.split("¦")
    return parts[mini(index, parts.size() - 1)]


## Márgenes del estilo; sin encabezado se recupera el espacio de la cabecera.
func _margin() -> Vector4:
    if _header.is_empty() and style.has("margin_plain"):
        return style["margin_plain"]
    return style["margin"]


func _line_height_natural() -> float:
    var f: Font = _font if _font != null else body.get_theme_default_font()
    return f.get_height(_font_size)


## Texto de la página con el formato propio del estilo (tabla del libro, burbujas del celular).
func format_page(page_text: String) -> String:
    match style_id:
        "ledger":
            return _format_ledger(page_text)
        "chat":
            return _format_chat(page_text)
    return page_text


func set_page_text(page_text: String) -> void:
    body.text = format_page(page_text)
    scroll.scroll_vertical = 0


func _format_ledger(page_text: String) -> String:
    var rule: Color = style["rule"]
    var border := rule.to_html(false)
    var band := Color(0.78, 0.8, 0.68).to_html(false)
    var titles := (_header if not _header.is_empty() else "HORA|ANOTACIÓN").split("|")
    # La tabla no se estira sola: un relleno invisible en el encabezado la lleva casi hasta el ancho del papel.
    var second := titles[1] if titles.size() > 1 else ""
    var font: Font = _font if _font != null else body.get_theme_default_font()
    var m := _margin()
    var first_w := font.get_string_size("00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x + 16.0
    var second_w := font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 16.0
    var nbsp_w := maxf(font.get_string_size("\u00A0", HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 1.0)
    var spacer_count := maxi(0, int(((scroll.size.x - m.x - m.z) * 0.95 - first_w - second_w) / nbsp_w))
    var head := "[cell expand=1 border=#%s bg=#%s padding=8,4,6,4][font_size=17]%s[/font_size][/cell][cell expand=6 border=#%s bg=#%s padding=8,4,8,4][font_size=17]%s[color=#00000000]%s[/color][/font_size][/cell]" % [
        border, band, titles[0], border, band, second, "\u00A0".repeat(spacer_count)]
    var out := ""
    var rows := ""
    for paragraph in page_text.split("\n\n"):
        var match_row := _ledger_row.search(paragraph.strip_edges())
        if match_row != null:
            rows += "[cell expand=1 border=#%s padding=8,5,6,5]%s[/cell][cell expand=6 border=#%s padding=8,5,8,5]%s[/cell]" % [
                border, match_row.get_string(1), border, match_row.get_string(2).replace("\n", " ")]
            continue
        if not rows.is_empty():
            out += "[table=2]%s%s[/table]\n" % [head, rows]
            rows = ""
        out += paragraph + "\n\n"
    if not rows.is_empty():
        out += "[table=2]%s%s[/table]" % [head, rows]
    return out.strip_edges(false, true)


func _format_chat(page_text: String) -> String:
    var accent: Color = style["accent"]
    var bubble := accent.to_html(false)
    var out := ""
    for paragraph in page_text.split("\n"):
        if paragraph.strip_edges().is_empty():
            continue
        out += "[table=1][cell bg=#%s padding=14,9,14,9]%s[/cell][/table]\n" % [bubble, paragraph]
    return out.strip_edges(false, true)


## ¿Cabe la página sin scroll? Mide con la letra del estilo (el scroll cubre lo que no quepa).
func fits(page_text: String) -> bool:
    if style.is_empty():
        return true
    var font: Font = _font if _font != null else body.get_theme_default_font()
    var font_h := font.get_height(_font_size)
    var line_h := font_h + float(body.get_theme_constant("line_separation"))
    var m := _margin()
    var width := (scroll.size.x - m.x - m.z) * 0.97
    if style_id == "ledger":
        width *= 0.8
    elif style_id == "chat":
        width *= 0.88
    var plain := _strip_tags.sub(page_text, "", true)
    var measured := font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, width, _font_size)
    var lines := maxi(1, roundi(measured.y / font_h))
    return lines * line_h <= scroll.size.y - _pad - DEFAULT_PAD


# ---------------------------------------------------------------- dibujo

func _build_outline() -> void:
    _poly = PackedVector2Array()
    var sheet: Vector2 = style["sheet"]
    var half := sheet * 0.5
    match String(style["bg"]):
        "crumpled":
            _poly = _jagged_rect(half, 26.0, 3.5, true, true, true, true)
        "school":
            _poly = _jagged_rect(half, 14.0, 2.0, false, false, false, true)
        "ticket", "ticket_back":
            _poly = _ticket_outline(half)
        "sticky":
            _poly = _jagged_rect(half, 60.0, 0.8, false, false, false, false)


## Rectángulo con bordes irregulares (papel arrugado, arrancado del cuaderno).
func _jagged_rect(half: Vector2, step: float, amp: float, top: bool, right: bool, bottom: bool, left: bool) -> PackedVector2Array:
    var pts := PackedVector2Array()
    var x := -half.x
    while x < half.x:
        pts.append(Vector2(x, -half.y + (_rng.randf_range(-amp, amp) if top else 0.0)))
        x += step
    var y := -half.y
    while y < half.y:
        pts.append(Vector2(half.x + (_rng.randf_range(-amp, amp) if right else 0.0), y))
        y += step
    x = half.x
    while x > -half.x:
        pts.append(Vector2(x, half.y + (_rng.randf_range(-amp, amp) if bottom else 0.0)))
        x -= step
    y = half.y
    var tooth := false
    while y > -half.y:
        var dx := 0.0
        if left:
            dx = amp * (2.5 if tooth else 0.0) + _rng.randf_range(0.0, amp)
        pts.append(Vector2(-half.x + dx, y))
        tooth = not tooth
        y -= step
    return pts


## Boleto: esquinas cortadas y una muesca de perforación en cada lado.
func _ticket_outline(half: Vector2) -> PackedVector2Array:
    var pts := PackedVector2Array()
    var c := 16.0
    var r := 18.0
    pts.append(Vector2(-half.x + c, -half.y))
    pts.append(Vector2(half.x - c, -half.y))
    pts.append(Vector2(half.x, -half.y + c))
    for i in 13:
        var t := float(i) / 12.0
        pts.append(Vector2(half.x - r * sin(t * PI), -r + 2.0 * r * t))
    pts.append(Vector2(half.x, half.y - c))
    pts.append(Vector2(half.x - c, half.y))
    pts.append(Vector2(-half.x + c, half.y))
    pts.append(Vector2(-half.x, half.y - c))
    for i in range(12, -1, -1):
        var t := float(i) / 12.0
        pts.append(Vector2(-half.x + r * sin(t * PI), -r + 2.0 * r * t))
    pts.append(Vector2(-half.x, -half.y + c))
    return pts


func _draw() -> void:
    if style.is_empty():
        return
    var sheet: Vector2 = style["sheet"]
    var half := sheet * 0.5
    var base := Transform2D(deg_to_rad(_tilt), size * 0.5)
    draw_set_transform_matrix(base)
    _draw_shadow(half)
    match String(style["bg"]):
        "plain": _draw_plain(half)
        "spiral": _draw_spiral(half)
        "agenda": _draw_agenda(half)
        "school": _draw_school(half)
        "book": _draw_book(half)
        "letter": _draw_letter(half)
        "form": _draw_form(half, base)
        "crumpled": _draw_crumpled(half)
        "ticket": _draw_ticket(half, base, true)
        "ticket_back": _draw_ticket(half, base, false)
        "sticky": _draw_sticky(half)
        "chat": _draw_chat(half)
        "ledger": _draw_ledger(half)
    draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_shadow(half: Vector2) -> void:
    for i in 5:
        var grow := float(i) * 2.5
        draw_rect(Rect2(-half + Vector2(5.0 + grow * 0.5, 8.0 + grow * 0.6) - Vector2(grow, grow) * 0.5, half * 2.0 + Vector2(grow, grow)), Color(0, 0, 0, 0.1))


func _paper(half: Vector2) -> Rect2:
    var rect := Rect2(-half, half * 2.0)
    draw_rect(rect, style["paper"])
    return rect


func _outline(color: Color, width: float) -> void:
    if _poly.size() < 3:
        return
    var closed := _poly.duplicate()
    closed.append(_poly[0])
    draw_polyline(closed, color, width, true)


func _text_centered(font: Font, center_x: float, y: float, text: String, font_size: int, color: Color, width: float = -1.0) -> void:
    draw_string(font, Vector2(center_x - (width * 0.5 if width > 0.0 else 0.0), y), text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)


func _draw_plain(half: Vector2) -> void:
    var rect := _paper(half)
    draw_rect(rect, style["edge"], false, 3.0)


func _draw_spiral(half: Vector2) -> void:
    var rect := _paper(half)
    var m: Vector4 = style["margin"]
    # Sombra de la encuadernación.
    for i in 8:
        draw_rect(Rect2(rect.position.x + float(i) * 3.0, rect.position.y, 3.0, rect.size.y), Color(0.2, 0.15, 0.08, 0.16 * (1.0 - float(i) / 8.0)))
    var accent: Color = style["accent"]
    draw_line(Vector2(rect.position.x + m.x - 18.0, rect.position.y), Vector2(rect.position.x + m.x - 18.0, rect.end.y), accent, 2.0)
    draw_line(Vector2(rect.position.x + m.x - 14.0, rect.position.y), Vector2(rect.position.x + m.x - 14.0, rect.end.y), accent, 1.0)
    var x0 := rect.position.x
    var y := rect.position.y + 24.0
    while y < rect.end.y - 10.0:
        draw_circle(Vector2(x0 + 24.0, y), 8.0, Color(0.04, 0.04, 0.06, 0.85))
        draw_line(Vector2(x0 - 14.0, y + 1.0), Vector2(x0 + 34.0, y - 1.0), Color(0.38, 0.4, 0.46), 6.0)
        draw_line(Vector2(x0 - 14.0, y - 1.0), Vector2(x0 + 34.0, y - 3.0), Color(0.82, 0.84, 0.9), 2.0)
        y += 34.0
    draw_rect(rect, style["edge"], false, 2.0)


func _draw_agenda(half: Vector2) -> void:
    var rect := _paper(half)
    var accent: Color = style["accent"]
    var edge: Color = style["edge"]
    # Tapa de cuero a la izquierda con costura.
    draw_rect(Rect2(rect.position, Vector2(26.0, rect.size.y)), Color(0.27, 0.17, 0.1))
    draw_dashed_line(Vector2(rect.position.x + 18.0, rect.position.y + 6.0), Vector2(rect.position.x + 18.0, rect.end.y - 6.0), Color(0.75, 0.6, 0.4, 0.7), 1.5, 6.0)
    # Banda del día.
    var band := Rect2(rect.position.x + 26.0, rect.position.y, rect.size.x - 26.0, 76.0)
    draw_rect(band, Color(0.84, 0.77, 0.6))
    draw_line(Vector2(band.position.x, band.end.y), Vector2(band.end.x, band.end.y), edge, 2.0)
    if not _header.is_empty() and _font != null:
        draw_string(_font, Vector2(band.position.x + 36.0, band.position.y + 52.0), _header, HORIZONTAL_ALIGNMENT_LEFT, band.size.x - 200.0, 40, style["ink"])
    # Columna de margen a la derecha.
    var m: Vector4 = style["margin"]
    var col_x := rect.end.x - m.z + 10.0
    draw_line(Vector2(col_x, band.end.y), Vector2(col_x, rect.end.y), Color(0.5, 0.42, 0.3, 0.7), 1.5)
    if not _footer.is_empty() and _font != null:
        draw_multiline_string(_font, Vector2(col_x + 12.0, band.end.y + 34.0), _footer, HORIZONTAL_ALIGNMENT_LEFT, m.z - 28.0, 23, -1, Color(0.3, 0.22, 0.3, 0.9))
    # Cinta marcadora.
    var rx := rect.end.x - 62.0
    draw_rect(Rect2(rx, rect.position.y, 20.0, 104.0), accent)
    draw_colored_polygon(PackedVector2Array([Vector2(rx, rect.position.y + 104.0), Vector2(rx + 10.0, rect.position.y + 90.0), Vector2(rx + 20.0, rect.position.y + 104.0)]), Color(0.84, 0.77, 0.6))
    draw_rect(rect, edge, false, 3.0)


func _draw_school(half: Vector2) -> void:
    if _poly.size() > 2:
        draw_colored_polygon(_poly, style["paper"])
    var rect := Rect2(-half, half * 2.0)
    var m: Vector4 = style["margin"]
    var accent: Color = style["accent"]
    draw_line(Vector2(rect.position.x + m.x - 22.0, rect.position.y), Vector2(rect.position.x + m.x - 22.0, rect.end.y), accent, 2.0)
    draw_line(Vector2(rect.position.x + m.x - 17.0, rect.position.y), Vector2(rect.position.x + m.x - 17.0, rect.end.y), accent, 1.0)
    # Restos de la espiral arrancada.
    var y := rect.position.y + 28.0
    while y < rect.end.y - 10.0:
        draw_circle(Vector2(rect.position.x + 14.0, y), 3.5, Color(0.2, 0.2, 0.2, 0.3))
        y += 34.0
    _outline(style["edge"], 1.5)


func _draw_book(half: Vector2) -> void:
    var rect := _paper(half)
    var accent: Color = style["accent"]
    # Canto de las hojas (abajo y a la derecha) y sombra del lomo.
    for i in 3:
        var o := float(i + 1) * 3.0
        draw_line(Vector2(rect.position.x + o, rect.end.y + o), Vector2(rect.end.x + o, rect.end.y + o), Color(0.45, 0.4, 0.3, 0.7), 1.5)
        draw_line(Vector2(rect.end.x + o, rect.position.y + o), Vector2(rect.end.x + o, rect.end.y + o), Color(0.45, 0.4, 0.3, 0.7), 1.5)
    for i in 12:
        draw_rect(Rect2(rect.position.x + float(i) * 4.0, rect.position.y, 4.0, rect.size.y), Color(0.25, 0.18, 0.08, 0.2 * (1.0 - float(i) / 12.0)))
    var font := Styles.font_of("imprenta")
    if not _header.is_empty():
        _text_centered(font, 0.0, rect.position.y + 32.0, _header.to_upper(), 14, accent, rect.size.x)
        draw_line(Vector2(rect.position.x + 76.0, rect.position.y + 42.0), Vector2(rect.end.x - 52.0, rect.position.y + 42.0), accent, 1.0)
    if not _footer.is_empty():
        _text_centered(font, 0.0, rect.end.y - 20.0, _footer, 15, accent, rect.size.x)
    draw_rect(rect, style["edge"], false, 1.5)


func _draw_letter(half: Vector2) -> void:
    var rect := _paper(half)
    var accent: Color = style["accent"]
    var font := Styles.font_of("imprenta")
    if _header.is_empty():
        draw_rect(rect, style["edge"], false, 1.5)
        return
    draw_rect(Rect2(rect.position, Vector2(rect.size.x, 78.0)), Color(0.9, 0.88, 0.8))
    var lines := _header.split("\n")
    if lines.size() > 0 and not lines[0].is_empty():
        _text_centered(font, 0.0, rect.position.y + 36.0, lines[0].to_upper(), 19, accent, rect.size.x)
    if lines.size() > 1:
        _text_centered(font, 0.0, rect.position.y + 58.0, lines[1], 13, Color(accent, 0.8), rect.size.x)
    var y := rect.position.y + 80.0
    draw_line(Vector2(rect.position.x + 36.0, y), Vector2(rect.end.x - 36.0, y), accent, 2.0)
    draw_line(Vector2(rect.position.x + 36.0, y + 4.0), Vector2(rect.end.x - 36.0, y + 4.0), accent, 1.0)
    # Pliegue de carta doblada en tres.
    draw_line(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.52), Vector2(rect.end.x, rect.position.y + rect.size.y * 0.52), Color(0, 0, 0, 0.06), 3.0)
    draw_line(Vector2(rect.position.x, rect.position.y + rect.size.y * 0.52 + 2.0), Vector2(rect.end.x, rect.position.y + rect.size.y * 0.52 + 2.0), Color(1, 1, 1, 0.25), 1.5)
    if not _footer.is_empty():
        _text_centered(font, 0.0, rect.end.y - 8.0, _footer, 12, Color(accent, 0.8), rect.size.x)
    draw_rect(rect, style["edge"], false, 1.5)


func _draw_form(half: Vector2, base: Transform2D) -> void:
    var rect := _paper(half)
    var rule: Color = style["rule"]
    var font := Styles.font_of("maquina")
    if not _header.is_empty():
        draw_multiline_string(font, Vector2(rect.position.x + 46.0, rect.position.y + 30.0), _header.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 92.0, 17, -1, style["ink"])
        draw_line(Vector2(rect.position.x + 40.0, rect.position.y + 66.0), Vector2(rect.end.x - 40.0, rect.position.y + 66.0), rule, 2.0)
        draw_line(Vector2(rect.position.x + 40.0, rect.position.y + 70.0), Vector2(rect.end.x - 40.0, rect.position.y + 70.0), rule, 1.0)
    # Perforaciones del archivador.
    draw_circle(Vector2(rect.position.x + 14.0, rect.position.y + 110.0), 6.0, Color(0, 0, 0, 0.35))
    draw_circle(Vector2(rect.position.x + 14.0, rect.end.y - 110.0), 6.0, Color(0, 0, 0, 0.35))
    if not _footer.is_empty():
        var accent: Color = style["accent"]
        draw_set_transform_matrix(base * Transform2D(deg_to_rad(-9.0), Vector2(rect.end.x - 150.0, rect.end.y - 54.0)))
        draw_rect(Rect2(-112.0, -22.0, 224.0, 44.0), accent, false, 3.0)
        _text_centered(font, 0.0, 8.0, _footer.to_upper(), 24, accent, 224.0)
        draw_set_transform_matrix(base)
    draw_rect(rect, style["edge"], false, 1.5)


func _draw_crumpled(half: Vector2) -> void:
    if _poly.size() > 2:
        draw_colored_polygon(_poly, style["paper"])
    var rect := Rect2(-half, half * 2.0)
    # Pliegues cruzados.
    for k in 2:
        var fx := rect.position.x + rect.size.x * (0.33 + 0.34 * float(k)) + _rng.randf_range(-14.0, 14.0)
        draw_line(Vector2(fx, rect.position.y + 4.0), Vector2(fx + _rng.randf_range(-20.0, 20.0), rect.end.y - 4.0), Color(0.2, 0.15, 0.08, 0.2), 2.0)
        draw_line(Vector2(fx + 2.0, rect.position.y + 4.0), Vector2(fx + 2.0 + _rng.randf_range(-20.0, 20.0), rect.end.y - 4.0), Color(1, 1, 0.9, 0.18), 1.5)
    var fy := rect.position.y + rect.size.y * 0.5 + _rng.randf_range(-20.0, 20.0)
    draw_line(Vector2(rect.position.x + 4.0, fy), Vector2(rect.end.x - 4.0, fy + _rng.randf_range(-12.0, 12.0)), Color(0.2, 0.15, 0.08, 0.18), 2.0)
    # Manchas de humedad o café: varios círculos desplazados y un borde apenas marcado.
    var stain: Color = style["accent"]
    for s in 2:
        var c := Vector2(_rng.randf_range(rect.position.x + 80.0, rect.end.x - 80.0), _rng.randf_range(rect.position.y + 70.0, rect.end.y - 60.0))
        var r := _rng.randf_range(24.0, 44.0)
        for k in 4:
            var o := Vector2(_rng.randf_range(-r, r), _rng.randf_range(-r, r)) * 0.35
            draw_circle(c + o, r * _rng.randf_range(0.7, 1.0), Color(stain, 0.07))
        draw_arc(c + Vector2(_rng.randf_range(-4.0, 4.0), 0.0), r * 0.9, 0.4, TAU - 0.5, 20, Color(stain, 0.2), 1.5)
    # Esquinas oscurecidas.
    draw_colored_polygon(PackedVector2Array([rect.position, rect.position + Vector2(54, 0), rect.position + Vector2(0, 54)]), Color(0.2, 0.14, 0.05, 0.1))
    draw_colored_polygon(PackedVector2Array([rect.end, rect.end - Vector2(70, 0), rect.end - Vector2(0, 70)]), Color(0.2, 0.14, 0.05, 0.12))
    _outline(style["edge"], 1.5)


func _draw_ticket(half: Vector2, base: Transform2D, front: bool) -> void:
    if _poly.size() > 2:
        draw_colored_polygon(_poly, style["paper"])
    var rect := Rect2(-half, half * 2.0)
    var accent: Color = style["accent"]
    var font := Styles.font_of("boleto")
    if front:
        draw_rect(Rect2(rect.position.x + 3.0, rect.position.y + 3.0, rect.size.x - 6.0, 50.0), accent)
        if not _header.is_empty():
            _text_centered(font, 0.0, rect.position.y + 36.0, _header.to_upper(), 20, Color(0.96, 0.92, 0.82), rect.size.x)
        # Talón perforado.
        var sx := rect.position.x + 116.0
        draw_dashed_line(Vector2(sx, rect.position.y + 56.0), Vector2(sx, rect.end.y - 8.0), Color(0.3, 0.2, 0.1, 0.55), 2.0, 7.0)
        if not _footer.is_empty():
            draw_set_transform_matrix(base * Transform2D(-PI * 0.5, Vector2(rect.position.x + 62.0, rect.position.y + 206.0)))
            _text_centered(font, 0.0, 0.0, _footer, 24, Color(0.25, 0.15, 0.12, 0.85), 220.0)
            draw_set_transform_matrix(base)
    else:
        var rule: Color = style["rule"]
        for i in 4:
            var fy := rect.end.y - 52.0 + float(i) * 8.0
            draw_line(Vector2(rect.position.x + 30.0, fy), Vector2(rect.end.x - 30.0 - float(i % 3) * 50.0, fy), Color(rule, 0.14), 2.0)
    _outline(style["edge"], 1.5)


func _draw_sticky(half: Vector2) -> void:
    var rect := Rect2(-half, half * 2.0)
    var paper: Color = style["paper"]
    if _poly.size() > 2:
        draw_colored_polygon(_poly, paper)
    # Franja del adhesivo y sombra en la parte baja (el papel se despega).
    draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 30.0), Color(paper.darkened(0.05), 0.9))
    for i in 6:
        draw_rect(Rect2(rect.position.x, rect.end.y - 70.0 + float(i) * 11.0, rect.size.x, 11.0), Color(0.5, 0.35, 0.0, 0.025 * float(i + 1)))
    draw_colored_polygon(PackedVector2Array([rect.end, rect.end - Vector2(58, 0), rect.end - Vector2(0, 58)]), Color(0.45, 0.35, 0.05, 0.22))
    draw_line(Vector2(rect.position.x, rect.position.y + 30.0), Vector2(rect.end.x, rect.position.y + 30.0), Color(0.6, 0.45, 0.05, 0.25), 1.5)
    _outline(Color(style["edge"], 0.6), 1.0)


func _draw_chat(half: Vector2) -> void:
    var rect := Rect2(-half, half * 2.0)
    _phone_box.bg_color = style["paper"]
    _phone_box.border_color = style["edge"]
    draw_style_box(_phone_box, rect)
    var bar := Rect2(rect.position + Vector2(4.0, 4.0), Vector2(rect.size.x - 8.0, 72.0))
    _phone_bar.bg_color = Color(0.11, 0.14, 0.2)
    draw_style_box(_phone_bar, bar)
    draw_circle(Vector2(bar.position.x + 40.0, bar.position.y + 36.0), 22.0, Color(0.3, 0.45, 0.65))
    var who := _header if not _header.is_empty() else "Mensaje"
    var initial := who.substr(0, 1).to_upper()
    var ui_font := body.get_theme_default_font()
    _text_centered(ui_font, bar.position.x + 40.0, bar.position.y + 46.0, initial, 28, Color(0.95, 0.97, 1.0))
    draw_string(ui_font, Vector2(bar.position.x + 76.0, bar.position.y + 32.0), who, HORIZONTAL_ALIGNMENT_LEFT, bar.size.x - 100.0, 26, Color(0.94, 0.95, 0.98))
    draw_string(ui_font, Vector2(bar.position.x + 76.0, bar.position.y + 56.0), "sin señal", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.5, 0.56, 0.66))
    _pill.bg_color = Color(0.12, 0.14, 0.19)
    draw_style_box(_pill, Rect2(rect.position.x + 20.0, rect.end.y - 54.0, rect.size.x - 40.0, 40.0))


func _draw_ledger(half: Vector2) -> void:
    var rect := _paper(half)
    var accent: Color = style["accent"]
    draw_rect(Rect2(rect.position, Vector2(30.0, rect.size.y)), Color(0.14, 0.22, 0.18))
    for i in 6:
        draw_rect(Rect2(rect.position.x + 30.0 + float(i) * 3.0, rect.position.y, 3.0, rect.size.y), Color(0.1, 0.12, 0.06, 0.12 * (1.0 - float(i) / 6.0)))
    draw_line(Vector2(rect.position.x + 44.0, rect.end.y - 14.0), Vector2(rect.end.x - 22.0, rect.end.y - 14.0), accent, 2.0)
    draw_rect(rect, style["edge"], false, 3.0)
