extends CanvasLayer
## Franjas de cine para las escenas de encuentro (sin pausa del árbol). Capa 25: sobre el HUD (10), bajo Dialogue (30) y Fade (40).
##  - Dos franjas negras de BAR_FRACTION del alto visible cada una; entran y salen en `time` s (seno suave).
##  - El subtítulo vive DENTRO de la franja de abajo (nombre del hablante arriba, texto debajo): nunca tapa una cara.
##  - Los márgenes laterales respetan la zona segura (notch del teléfono).
##  - Un Control a pantalla completa se traga los toques: durante la escena no llegan a ninguna otra interfaz.
## Sin tweens: avanza en _process (PROCESS_MODE_ALWAYS), así que `close()` también funciona con el árbol en pausa.

const BAR_FRACTION := 0.12
const OPEN_TIME := 0.25
const NAME_SIZE := 20
const TEXT_SIZE := 26
const TEXT_SIZE_LONG := 22
const LONG_LINE := 70
const MIN_MARGIN := 48.0
const SAFE_EXTRA := 24.0

var _top: ColorRect
var _bottom: ColorRect
var _catcher: Control
var _name: Label
var _text: Label
var _progress := 0.0   # 0 = sin franjas, 1 = franjas completas
var _goal := 0.0
var _duration := OPEN_TIME
var _last_height := -1.0
var _used := false   # ya se abrió alguna vez (antes no se borra sola)
var _closed := false   # cerrada del todo: se borra


func _ready() -> void:
    layer = 25
    process_mode = Node.PROCESS_MODE_ALWAYS
    add_to_group("letterbox")
    _catcher = Control.new()
    _catcher.name = "Catcher"
    _catcher.mouse_filter = Control.MOUSE_FILTER_STOP
    _catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(_catcher)
    _top = _make_bar(true)
    _bottom = _make_bar(false)
    _name = _make_label(NAME_SIZE)
    _text = _make_label(TEXT_SIZE)
    _bottom.clip_contents = true
    _bottom.add_child(_name)
    _bottom.add_child(_text)
    _name.visible = false
    _text.visible = false
    _apply()


func _make_bar(top: bool) -> ColorRect:
    var bar := ColorRect.new()
    bar.name = "Top" if top else "Bottom"
    bar.color = Color.BLACK
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.anchor_left = 0.0
    bar.anchor_right = 1.0
    bar.anchor_top = 0.0 if top else 1.0
    bar.anchor_bottom = 0.0 if top else 1.0
    _catcher.add_child(bar)
    return bar


func _make_label(size: int) -> Label:
    var label := Label.new()
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size", size)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.anchor_right = 1.0
    return label


## Franjas hacia abajo/arriba en `time` s.
func open(time: float = OPEN_TIME) -> void:
    _goal = 1.0
    _duration = maxf(time, 0.01)
    _used = true
    _closed = false


## Las franjas se retiran; al terminar se borra solo el nodo. Llamarla dos veces, o con el dueño ya borrado, no rompe nada.
func close(time: float = OPEN_TIME) -> void:
    _goal = 0.0
    _duration = maxf(time, 0.01)
    clear_line()


## Alto actual de cada franja en píxeles lógicos (para las pruebas).
func bar_height() -> float:
    return get_viewport().get_visible_rect().size.y * BAR_FRACTION * sin(_progress * PI * 0.5)


## 0..1 de apertura (1 = franjas completas).
func amount() -> float:
    return _progress


func is_closed() -> bool:
    return _closed


## Muestra una línea «Nombre: texto» dentro de la franja de abajo (nombre y color del hablante como en Dialogue).
func show_line(line: String) -> void:
    var who := Dialogue.speaker_of(line)
    var body := line.substr(who.length() + 2) if not who.is_empty() else line
    _name.visible = not who.is_empty()
    _name.text = who.to_upper()
    if not who.is_empty():
        _name.add_theme_color_override("font_color", Dialogue.SPEAKERS[who])
    _text.add_theme_color_override("font_color", Dialogue.TEXT_COLOR)
    _text.add_theme_font_size_override("font_size", TEXT_SIZE_LONG if body.length() > LONG_LINE else TEXT_SIZE)
    _text.text = body
    _text.visible = true
    _last_height = -1.0   # recalcula la disposición
    Voices.speak(line)


func clear_line() -> void:
    if _text != null:
        _text.visible = false
        _name.visible = false


func _process(delta: float) -> void:
    if _progress != _goal:
        _progress = move_toward(_progress, _goal, delta / _duration)
    var height := bar_height()
    if height != _last_height:
        _last_height = height
        _apply()
    if _used and _goal == 0.0 and _progress == 0.0 and not _closed:
        _closed = true
        queue_free()


func _apply() -> void:
    var height := bar_height()
    _top.offset_top = 0.0
    _top.offset_bottom = height
    _bottom.offset_top = -height
    _bottom.offset_bottom = 0.0
    var margins := _side_margins()
    _name.offset_left = margins.x
    _name.offset_right = -margins.y
    _name.offset_top = 6.0
    _name.offset_bottom = 6.0 + NAME_SIZE + 6.0
    _text.offset_left = margins.x
    _text.offset_right = -margins.y
    _text.offset_top = 6.0 + NAME_SIZE + 4.0
    _text.offset_bottom = maxf(height - 4.0, _text.offset_top + 4.0)


## (izquierdo, derecho): al menos MIN_MARGIN y, si hay notch, el borde inseguro + SAFE_EXTRA, en píxeles lógicos.
func _side_margins() -> Vector2:
    var size := get_viewport().get_visible_rect().size
    var window := DisplayServer.window_get_size()
    var left := MIN_MARGIN
    var right := MIN_MARGIN
    if window.x > 0:
        var safe := DisplayServer.get_display_safe_area()
        var scale := size.x / float(window.x)
        if safe.size.x > 0:
            left = maxf(left, safe.position.x * scale + SAFE_EXTRA)
            right = maxf(right, (window.x - safe.end.x) * scale + SAFE_EXTRA)
    return Vector2(left, right)
