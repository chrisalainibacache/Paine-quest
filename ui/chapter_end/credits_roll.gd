extends Control
## Créditos de cine después del último capítulo: suben solos a la derecha mientras al fondo pasan las salas vacías, de vuelta hasta el andén
## donde partió todo. Cierran con el nombre del juego. Todo va al compás de la música, que la toca quien los abre (chapter_finale.gd).

signal finished
## El cierre se va apagando: en estos segundos tiene que irse también la música.
signal ending(seconds: float)

const TEXT := preload("res://ui/chapter_end/credits_text.gd")
const FONT := preload("res://assets/fonts/JosefinSans.ttf")
const WEIGHT_TAG := 0x77676874   # «wght», el peso de la fuente variable
const BAR := 3.757   # un compás de «A Lurking Evil»
const ROLL_BARS := 14
const CLOSING_BARS := 3
## Alto de la franja de arriba y de abajo donde el texto se va perdiendo.
const EDGE := 130.0
## [fondo de la sala, qué punto de la imagen queda al centro (0 izquierda, 1 derecha), hacia dónde se mueve]. Dura dos compases cada una.
const PICTURES := [
    ["wagon_interior/Cam2", 0.62, -1.0],
    ["convoy_side/Cam3", 0.56, 1.0],
    ["track_north/Cam3", 0.62, -1.0],
    ["storeroom/Cam1", 0.60, 1.0],
    ["ticket_office/Cam1", 0.42, -1.0],
    ["waiting_room/Cam1", 0.44, 1.0],
    ["platform/Cam2", 0.66, -1.0],
]
const PICTURE_FADE := 1.6
## Cuánto se corre cada imagen mientras se ve, en partes de su ancho.
const DRIFT := 0.035
## Aire extra sobre un nombre que viene después de una nota (otra persona del mismo grupo).
const NEXT_NAME := 16
## estilo: [tamaño, peso, separación de letras, color, aire arriba]
const STYLES := {
    "cargo": [22, 500, 1, Color(0.85, 0.68, 0.42), 46],
    "nombre": [31, 500, 1, Color(0.95, 0.92, 0.86), 6],
    "nota": [21, 450, 0, Color(0.74, 0.71, 0.66), 5],
    "cierre": [21, 450, 0, Color(0.74, 0.71, 0.66), 46],
}

@onready var _column: Control = $Column
@onready var _text: VBoxContainer = $Column/Text
@onready var _closing: Control = $Closing

var _clock := 0.0
var _front: TextureRect
var _back: TextureRect
var _picture := -1
var _closed := false


func _ready() -> void:
    get_viewport().gui_snap_controls_to_pixels = false   # si no, lo que se mueve lento avanza a saltitos de un pixel
    _front = $PictureA
    _back = $PictureB
    _front.modulate.a = 0.0
    _back.modulate.a = 0.0
    _closing.modulate.a = 0.0
    $Skip.pressed.connect(leave)
    var before := ""
    for line: Array in TEXT.LINES:
        _text.add_child(_label(line[0], line[1], NEXT_NAME if before == "nota" and line[0] == "nombre" else 0))
        before = line[0]
    for i in PICTURES.size():
        ResourceLoader.load_threaded_request(_path(i))
    _place()


func _exit_tree() -> void:
    get_viewport().gui_snap_controls_to_pixels = true


## «Atrás» del teléfono: como SALTAR.
func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
        leave()


static func font_of(weight: int, spacing: int) -> FontVariation:
    var font := FontVariation.new()
    font.base_font = FONT
    font.variation_opentype = {WEIGHT_TAG: weight}
    font.spacing_glyph = spacing
    return font


func _label(style: String, text: String, extra: int) -> Label:
    var look: Array = STYLES[style]
    var label := Label.new()
    label.text = text
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_override("font", font_of(look[1], look[2]))
    label.add_theme_font_size_override("font_size", look[0])
    label.add_theme_color_override("font_color", look[3])
    var air := StyleBoxEmpty.new()
    air.content_margin_top = look[4] + extra
    label.add_theme_stylebox_override("normal", air)
    return label


func _process(delta: float) -> void:
    _clock += delta
    _place()
    if not _closed and _clock >= BAR * ROLL_BARS:
        _close()


## Todo sale del reloj: dónde va el texto, qué sala se ve y cuánto se ha corrido.
func _place() -> void:
    var done := clampf(_clock / (BAR * ROLL_BARS), 0.0, 1.0)
    _text.size = Vector2(_column.size.x, 0.0)
    _text.position.y = lerpf(_column.size.y, -_text.get_combined_minimum_size().y, done)
    for label: Label in _text.get_children():   # aparece y se pierde en los bordes, sin cortarse
        var middle := _text.position.y + label.position.y + label.size.y * 0.5
        label.modulate.a = smoothstep(0.0, EDGE, middle) * smoothstep(0.0, EDGE, _column.size.y - middle)
    var index := mini(int(_clock / (BAR * 2.0)), PICTURES.size() - 1)
    if index != _picture:
        _change_picture(index)
    var since := _clock - BAR * 2.0 * _picture
    _aim(_front, _picture, since)
    _front.modulate.a = smoothstep(0.0, PICTURE_FADE, since)
    if _picture > 0:
        _aim(_back, _picture - 1, since + BAR * 2.0)


func _path(index: int) -> String:
    return "res://assets/backgrounds/%s.png" % PICTURES[index][0]


## La nueva aparece encima de la anterior.
func _change_picture(index: int) -> void:
    var freed := _back
    _back = _front
    _front = freed
    _picture = index
    _front.texture = ResourceLoader.load_threaded_get(_path(index))
    move_child(_front, $Shade.get_index() - 1)
    _back.modulate.a = 1.0 if index > 0 else 0.0


## Cubre la pantalla de alto a alto y se corre muy lento hacia un lado.
func _aim(rect: TextureRect, index: int, since: float) -> void:
    if rect.texture == null:
        return
    var picture: Array = PICTURES[index]
    var scale_to := maxf(size.y / rect.texture.get_height(), size.x * (1.0 + DRIFT) / rect.texture.get_width()) * 1.04
    rect.size = rect.texture.get_size() * scale_to
    var center := float(picture[1]) + float(picture[2]) * DRIFT * (since / (BAR * 2.0) - 0.5)
    rect.position.x = clampf(size.x * 0.5 - rect.size.x * center, size.x - rect.size.x, 0.0)
    rect.position.y = (size.y - rect.size.y) * 0.5


## El nombre del juego, sobre negro.
func _close() -> void:
    _closed = true
    $Skip.hide()
    var line := $Closing/Line as Control
    line.pivot_offset = line.size * 0.5
    line.scale.x = 0.0
    var tween := create_tween()
    tween.tween_property($Dark, "color:a", 1.0, 0.25)
    tween.tween_property(_closing, "modulate:a", 1.0, 0.5)
    tween.parallel().tween_property(line, "scale:x", 1.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_interval(BAR * CLOSING_BARS - 3.25)
    tween.tween_callback(ending.emit.bind(2.4))
    tween.tween_property(_closing, "modulate:a", 0.0, 1.4)
    tween.tween_interval(1.0)
    tween.tween_callback(leave)


func leave() -> void:
    if is_processing():
        set_process(false)
        finished.emit()
