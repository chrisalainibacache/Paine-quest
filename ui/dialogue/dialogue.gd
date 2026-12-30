class_name Dialogue
extends CanvasLayer
## Mensajes en pantalla (caja de texto abajo), preguntas con opciones y lector
## de documentos. Mientras está abierto, el juego queda en pausa.
## Uso desde cualquier script: await Dialogue.say([...]),
## var opcion := await Dialogue.ask("¿...?", ["SÍ", "NO"]), await Dialogue.read(doc).

const DocStyles := preload("res://ui/reader/document_styles.gd")

signal _advanced
signal _chosen(index: int)
signal _reader_closed

const CHARS_PER_SECOND := 55.0
## Tiempo en que se ignoran toques (evita saltarse un mensaje con el mismo toque que lo abrió).
const INPUT_GRACE := 0.18

static var _instance: Dialogue

@onready var blocker: Control = $Blocker
@onready var box: Control = $Box
@onready var text: Label = $Box/Margin/Text
@onready var next_mark: Label = $Box/Next
@onready var speaker: Label = $Box/Speaker
@onready var choices: VBoxContainer = $Choices
@onready var reader: Control = $Reader
@onready var reader_title: Label = $Reader/Caption
@onready var reader_view: Control = $Reader/View
@onready var reader_body: RichTextLabel = $Reader/View/Scroll/Content/Body
@onready var reader_page: Label = $Reader/Page
@onready var reader_previous: Button = $Reader/Previous
@onready var reader_next: Button = $Reader/Next
@onready var reader_close: Button = $Reader/Close

var _depth := 0
## Escenas sin pausa (encuentros con franjas): cuentan como «diálogo abierto» para Leo, StoryBeat y el guardado de Android.
var _holds := 0
var _paused_before := false
var _grace := 0.0
var _asking := false
var _reveal := 0.0
var _reader_document: DocumentData
## Páginas ya ajustadas al papel (una página larga se parte en varias).
var _reader_pages := PackedStringArray()
## Estilo de papel de cada página ya ajustada (el boleto tiene un frente y un reverso).
var _reader_page_styles := PackedStringArray()
## Página original de la que sale cada página ajustada (para su encabezado y pie).
var _reader_page_sources := PackedInt32Array()
var _reader_page_index := 0


func _ready() -> void:
    _instance = self
    process_mode = Node.PROCESS_MODE_ALWAYS
    box.visible = false
    choices.visible = false
    reader.visible = false
    reader_previous.pressed.connect(_previous_reader_page)
    reader_next.pressed.connect(_next_reader_page)
    reader_close.pressed.connect(_close_reader)
    blocker.visible = false


static func is_open() -> bool:
    return _instance != null and (_instance._depth > 0 or _instance._holds > 0)


## Diálogo realmente abierto (el árbol está en pausa), sin contar las escenas que solo hacen `hold()`.
static func is_speaking() -> bool:
    return _instance != null and _instance._depth > 0


## Marca «hay una escena en curso» SIN pausar el juego: Leo no habla, los StoryBeat esperan y Android no guarda sesión.
## Cada `hold()` se cancela con un `release()`; sobrar un release no baja de 0.
static func hold() -> void:
    if _instance:
        _instance._holds += 1


static func release() -> void:
    if _instance and _instance._holds > 0:
        _instance._holds -= 1


## Cuántas escenas sin pausa mantienen abierto el diálogo (pruebas).
static func holds() -> int:
    return _instance._holds if _instance else 0


static func say(lines: Variant) -> void:
    if _instance:
        await _instance._say(lines)
    else:
        Diag.log("say: NO HAY Dialogue")


## Subtítulos que NO pausan el juego ni bloquean a Isabella (gritos de gente que huye): cada línea se ve SHOUT_SECONDS abajo.
static func shout(lines: Variant) -> void:
    if _instance:
        _instance._shout(lines)


## Hay un subtítulo de grito en pantalla.
static func is_shouting() -> bool:
    return _instance != null and _instance._shout_label != null and _instance._shout_label.visible


## Corta los subtítulos de grito en curso (quien gritó ya no está en la sala).
static func stop_shout() -> void:
    if _instance != null and _instance._shout_label != null:
        _instance._shout_token += 1
        _instance._shout_label.visible = false


static func ask(question: String, options: Array) -> int:
    if _instance == null:
        return -1
    return await _instance._ask(question, options)


static func read(document: DocumentData) -> void:
    if _instance:
        await _instance._read(document)
    else:
        Diag.log("read: NO HAY Dialogue")


## Para las pruebas: avanzar el mensaje o elegir una opción sin tocar la pantalla.
static func advance() -> void:
    if _instance:
        _instance._advance(true)


static func choose(index: int) -> void:
    if _instance and _instance._asking:
        _instance._chosen.emit(index)


func _say(lines: Variant) -> void:
    _begin()
    box.visible = true
    Diag.log("mensaje abierto (%d líneas)" % lines.size())
    for line: String in lines:
        _show_text(line)
        await _advanced
    Voices.stop()
    box.visible = false
    _end()


const SHOUT_SECONDS := 2.2
var _shout_label: Label
var _shout_token := 0


func _shout(lines: Variant) -> void:
    if _shout_label == null:
        _shout_label = Label.new()
        _shout_label.name = "Shout"
        _shout_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _shout_label.anchor_left = 0.15
        _shout_label.anchor_right = 0.85
        _shout_label.anchor_top = 0.74
        _shout_label.anchor_bottom = 0.86
        _shout_label.offset_left = 0.0
        _shout_label.offset_right = 0.0
        _shout_label.offset_top = 0.0
        _shout_label.offset_bottom = 0.0
        _shout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        _shout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        _shout_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _shout_label.add_theme_font_size_override("font_size", 30)
        _shout_label.add_theme_constant_override("outline_size", 8)
        _shout_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
        _shout_label.visible = false
        add_child(_shout_label)
    _shout_token += 1
    var token := _shout_token
    for line: String in lines:
        if token != _shout_token:
            return   # otro grito lo reemplazó
        var shout_who := speaker_of(line)
        _shout_label.add_theme_color_override("font_color", SPEAKERS[shout_who] if not shout_who.is_empty() else TEXT_COLOR)
        _shout_label.text = line
        _shout_label.visible = not box.visible
        await get_tree().create_timer(SHOUT_SECONDS, true).timeout
    if token == _shout_token:
        _shout_label.visible = false


func _ask(question: String, options: Array) -> int:
    _begin()
    box.visible = true
    _show_text(question)
    _reveal = 1.0
    text.visible_ratio = 1.0
    for child in choices.get_children():
        child.queue_free()
    for i in options.size():
        var button := Button.new()
        button.text = options[i]
        button.custom_minimum_size = Vector2(240, 70)
        button.add_theme_font_size_override("font_size", 28)
        button.pressed.connect(func() -> void: _chosen.emit(i))
        choices.add_child(button)
    choices.visible = true
    _asking = true
    var index: int = await _chosen
    _asking = false
    Sfx.play("menu", null, -8.0)
    choices.visible = false
    box.visible = false
    _end()
    return index


func _read(document: DocumentData) -> void:
    if document == null or document.pages.is_empty():
        push_warning("Se intentó abrir una nota sin contenido.")
        return
    _begin()
    _reader_document = document
    _reader_pages = fit_pages(document.pages, document)
    _reader_page_index = 0
    _grace = INPUT_GRACE
    _refresh_reader_page()
    reader.visible = true
    Diag.log("lector visible: %s, %d páginas" % [document.title, _reader_pages.size()])
    await _reader_closed
    reader.visible = false
    _reader_document = null
    _end()


func _refresh_reader_page() -> void:
    if _reader_document == null:
        return
    var total := _reader_pages.size()
    reader_title.text = _reader_document.title
    reader_view.apply_style(_reader_document, _reader_page_styles[_reader_page_index], _reader_page_sources[_reader_page_index])
    reader_view.set_page_text(_reader_pages[_reader_page_index])
    reader_page.text = "%d / %d" % [_reader_page_index + 1, total] if total > 1 else ""
    reader_previous.disabled = _reader_page_index == 0
    # En la última página queda solo CERRAR (antes salían dos).
    reader_next.visible = _reader_page_index < total - 1


## Reparte el texto en páginas que caben en el papel, cortando entre párrafos.
## Con `document`, mide con el papel y la letra de cada página; sin él, con el estilo que haya puesto.
func fit_pages(pages: PackedStringArray, document: DocumentData = null) -> PackedStringArray:
    var fitted := PackedStringArray()
    _reader_page_styles = PackedStringArray()
    _reader_page_sources = PackedInt32Array()
    for index in pages.size():
        var style_id: String = DocStyles.style_id_for_page(document, index) if document != null else reader_view.style_id
        if document != null:
            reader_view.apply_style(document, style_id, index)
        var current := ""
        for paragraph in pages[index].split("\n\n"):
            var candidate := paragraph if current.is_empty() else current + "\n\n" + paragraph
            if current.is_empty() or _fits_on_paper(candidate):
                current = candidate
            else:
                fitted.append(current)
                _reader_page_styles.append(style_id)
                _reader_page_sources.append(index)
                current = paragraph
        fitted.append(current)
        _reader_page_styles.append(style_id)
        _reader_page_sources.append(index)
    return fitted


func _fits_on_paper(body: String) -> bool:
    return reader_view.fits(body)


func _previous_reader_page() -> void:
    if not reader.visible or _reader_document == null or _reader_page_index <= 0:
        return
    _reader_page_index -= 1
    _refresh_reader_page()
    Sfx.play("page", null, -10.0)


func _next_reader_page() -> void:
    if not reader.visible or _reader_document == null:
        return
    if _reader_page_index >= _reader_pages.size() - 1:
        _close_reader()
        return
    _reader_page_index += 1
    _refresh_reader_page()
    Sfx.play("page", null, -10.0)


func _close_reader() -> void:
    if not reader.visible:
        return
    Diag.log("lector cerrado")
    reader.visible = false
    _reader_closed.emit()


## El toque que abre un diálogo no puede cerrarlo: se ignoran los avances durante
## este tiempo REAL (ms, no tiempo de cuadro: en un celular lento un cuadro puede
## durar más que el margen) y hasta que se suelte el botón ACCIÓN.
const OPEN_GUARD_MS := 450
var _opened_ms := 0
var _wait_release := false


func _begin() -> void:
    if _depth == 0:
        _paused_before = get_tree().paused
        get_tree().paused = true
        _opened_ms = Time.get_ticks_msec()
        Diag.log("diálogo: pausa ON")
        _wait_release = Input.is_action_pressed(&"interact")
    _depth += 1
    blocker.visible = true


func _end() -> void:
    _depth -= 1
    if _depth == 0:
        get_tree().paused = _paused_before
        Diag.log("diálogo: pausa OFF")
        # Un cuadro después: el toque que cerró la nota no debe llegar a la mochila.
        _hide_blocker.call_deferred()


func _hide_blocker() -> void:
    if not is_inside_tree():   # la partida se cerró en este mismo cuadro
        return
    await get_tree().process_frame
    if _depth == 0:
        blocker.visible = false


## Una línea que empieza con "Nombre: " la dice ese personaje: sale con su nombre
## arriba y en su color (colores apagados, a tono con la gráfica oscura).
const SPEAKERS := {
    "Leo": Color(0.72, 0.93, 0.6),
    "Miliciano": Color(0.66, 0.7, 0.5),   # oliva
    "Rosa": Color(0.95, 0.78, 0.6),
    "Paz": Color(0.65, 0.8, 1.0),
    "Isabella": Color(0.86, 0.74, 0.54),   # arena cálido
    "Raúl": Color(0.8, 0.62, 0.3),   # ocre
    "Fuentes": Color(0.52, 0.6, 0.42),   # verde militar apagado
    "Rojas": Color(0.52, 0.6, 0.42),
    "Salinas": Color(0.62, 0.68, 0.48),   # verde milicia, algo más claro que Fuentes
    "Jorge": Color(0.6, 0.76, 0.86),   # celeste frío
    "Lucho": Color(0.75, 0.71, 0.65),   # gris cálido
    "Arturo": Color(0.93, 0.89, 0.74),   # crema
    "Hernán": Color(0.93, 0.89, 0.74),
    "Muchacha": Color(0.93, 0.89, 0.74),
    "Pasajero": Color(0.93, 0.89, 0.74),
}
## Hablantes que, además del nombre, tiñen el texto de la caja (como siempre hizo Leo).
const TINTED_TEXT := ["Leo", "Rosa", "Paz"]
const TEXT_COLOR := Color(0.92, 0.9, 0.84)


## Nombre del hablante de una línea ("Leo: ..." -> "Leo"), o "" si no declara hablante.
static func speaker_of(line: String) -> String:
    for who: String in SPEAKERS:
        if line.begins_with(who + ": "):
            return who
    return ""


func _show_text(line: String) -> void:
    var text_color := TEXT_COLOR
    speaker.visible = false
    Voices.stop()
    Voices.speak(line)
    var who := speaker_of(line)
    if not who.is_empty():
        var color: Color = SPEAKERS[who]
        speaker.text = who.to_upper()
        speaker.add_theme_color_override("font_color", color)
        speaker.visible = true
        line = line.substr(who.length() + 2)
        if who in TINTED_TEXT:
            text_color = color
    text.add_theme_color_override("font_color", text_color)
    text.text = line
    text.visible_ratio = 0.0
    _reveal = 0.0
    _grace = INPUT_GRACE
    next_mark.visible = false


## Si hay un diálogo "abierto" pero no se ve nada (error a medio camino), tras este
## tiempo se suelta la pausa en vez de dejar el juego congelado y sin cuadro.
const INVISIBLE_LIMIT := 1.2
var _invisible_time := 0.0


func _process(delta: float) -> void:
    if _shout_label != null and box.visible and _shout_label.visible:
        _shout_label.visible = false   # un diálogo de verdad tapa el subtítulo
    _watch_invisible(delta)
    _grace = maxf(_grace - delta, 0.0)
    if box.visible and _reveal < 1.0:
        var length := maxi(text.text.length(), 1)
        _reveal = minf(_reveal + delta * CHARS_PER_SECOND / length, 1.0)
        text.visible_ratio = _reveal
    next_mark.visible = box.visible and _reveal >= 1.0 and not _asking and fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.4
    if _wait_release and not Input.is_action_pressed(&"interact"):
        _wait_release = false
    if _depth > 0 and not _wait_release and (Input.is_action_just_pressed(&"interact") or Input.is_action_just_pressed(&"ui_accept")):
        _advance(false)


func _watch_invisible(delta: float) -> void:
    if _depth > 0 and not (box.visible or reader.visible or choices.visible):
        _invisible_time += delta
        if _invisible_time > INVISIBLE_LIMIT:
            Diag.log("WATCHDOG: diálogo abierto sin nada visible")
            push_warning("Dialogue: diálogo abierto sin nada visible; se libera la pausa.")
            _depth = 0
            _asking = false
            get_tree().paused = _paused_before
            blocker.visible = false
            _invisible_time = 0.0
    else:
        _invisible_time = 0.0


func _input(event: InputEvent) -> void:
    # Los mensajes aceptan toque en pantalla; el lector usa botones propios.
    # Así el manejador global no consume el evento antes de que llegue al botón.
    if _depth > 0 and box.visible and not _asking and event is InputEventScreenTouch and event.pressed \
            and Time.get_ticks_msec() - _opened_ms >= OPEN_GUARD_MS:
        _advance(false)
        get_viewport().set_input_as_handled()


func _advance(forced: bool) -> void:
    if _asking or _depth == 0:
        return
    if not forced and (_grace > 0.0 or Time.get_ticks_msec() - _opened_ms < OPEN_GUARD_MS):
        return
    if reader.visible:
        _next_reader_page()
        return
    if box.visible and _reveal < 1.0:
        # Primer toque: muestra el texto completo.
        _reveal = 1.0
        text.visible_ratio = 1.0
        _grace = INPUT_GRACE
        return
    _advanced.emit()
