extends Node
## Lo que viene después de la última escena publicada (El vagón): silencio, y con el primer golpe de la música el fin del capítulo,
## CONTINUARÁ… y los créditos, que suben solos. Lo pone chapter_end.gd en su pantalla.

const ROLL := preload("res://ui/chapter_end/credits_roll.tscn")
const STYLE := preload("res://ui/chapter_end/credits_roll.gd")
const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const SILENCE := 1.2
const BAR := 3.757
const MUSIC_DB := 7.0   # va sola: unos 3 dB bajo El vagón
## Dónde queda cada texto: [arriba, tamaño, peso, separación de letras, color].
const LAYOUT := {
    "Title": [206.0, 54, 400, 7, Color(0.94, 0.9, 0.82)],
    "Subtitle": [304.0, 27, 450, 3, Color(0.78, 0.74, 0.68)],
    "Next": [396.0, 36, 450, 8, Color(0.85, 0.68, 0.42)],
    "Summary": [500.0, 22, 450, 0, Color(0.66, 0.63, 0.58)],
}

## Archivo de assets/audio/music/.
var track := "final"
var music: AudioStreamPlayer
var _screen: Control
var _rolling := false


func _ready() -> void:
    _screen = get_parent() as Control
    _dress()
    music = AudioStreamPlayer.new()
    music.bus = &"Music"
    music.stream = load(AudioDirector.MUSIC_DIR + track + ".ogg")
    (music.stream as AudioStreamOggVorbis).loop = true
    music.volume_db = MUSIC_DB
    add_child(music)
    var line := _screen.get_node("Line") as Control
    line.pivot_offset = line.size * 0.5
    line.scale.x = 0.0
    var tween := create_tween()
    tween.tween_interval(SILENCE)
    tween.tween_callback(music.play)
    tween.tween_property(_screen.get_node("Title"), "modulate:a", 1.0, 0.35)
    tween.parallel().tween_property(line, "scale:x", 1.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.parallel().tween_property(_screen.get_node("Subtitle"), "modulate:a", 1.0, 0.9).set_delay(0.9)
    tween.parallel().tween_property(_screen.get_node("Next"), "modulate:a", 1.0, 0.5).set_delay(BAR)
    tween.parallel().tween_callback(_show_buttons).set_delay(5.2)
    tween.parallel().tween_callback(roll).set_delay(BAR * 3.0)


func _dress() -> void:
    for node_name: String in LAYOUT:
        var look: Array = LAYOUT[node_name]
        var label := _screen.get_node(node_name) as Label
        label.position.y = look[0]
        label.add_theme_font_size_override("font_size", look[1])
        label.add_theme_font_override("font", STYLE.font_of(look[2], look[3]))
        label.add_theme_color_override("font_color", look[4])
        label.modulate.a = 0.0
    (_screen.get_node("Line") as Control).show()
    (_screen.get_node("Buttons") as Control).hide()


func _show_buttons() -> void:
    var buttons := _screen.get_node("Buttons") as Control
    buttons.modulate.a = 0.0
    buttons.show()
    var tween := create_tween()
    tween.tween_property(buttons, "modulate:a", 1.0, 0.8)
    tween.parallel().tween_property(_screen.get_node("Summary"), "modulate:a", 1.0, 0.8)


## Los créditos, solos o con el botón. La música sigue: no parte de nuevo.
func roll() -> void:
    if _rolling:
        return
    _rolling = true
    var credits := ROLL.instantiate() as Control
    credits.modulate.a = 0.0
    _screen.add_child(credits)
    credits.connect("ending", _quiet)
    credits.connect("finished", _to_title)
    create_tween().tween_property(credits, "modulate:a", 1.0, 0.8)


func _quiet(seconds: float) -> void:
    create_tween().tween_property(music, "volume_db", -60.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _to_title() -> void:
    _quiet(0.5)
    var tween := create_tween()
    tween.tween_property(_screen, "modulate", Color.BLACK, 0.5)
    tween.tween_callback(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
