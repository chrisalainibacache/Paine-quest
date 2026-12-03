extends Control
## TEMPORAL (pruebas): hoja de soluciones de los puzles, dentro del juego. Se abre desde Opciones.
## Se quita borrando este archivo, solucion_texto.gd y el botón de options_menu.gd.

const TEXTO := preload("res://ui/options/solucion_texto.gd")


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    visible = false
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var shade := ColorRect.new()
    shade.color = Color(0, 0, 0, 1.0)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(shade)
    var box := VBoxContainer.new()
    box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    box.offset_left = 40.0
    box.offset_right = -40.0
    box.offset_top = 20.0
    box.offset_bottom = -20.0
    add_child(box)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    var label := RichTextLabel.new()
    label.bbcode_enabled = true
    label.fit_content = true
    label.scroll_active = false
    label.mouse_filter = Control.MOUSE_FILTER_PASS
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    label.add_theme_font_size_override("normal_font_size", 22)
    label.add_theme_font_size_override("bold_font_size", 24)
    label.text = TEXTO.TEXTO
    scroll.add_child(label)
    var close := Button.new()
    close.text = "CERRAR"
    close.custom_minimum_size = Vector2(0, 64)
    close.add_theme_font_size_override("font_size", 26)
    close.focus_mode = Control.FOCUS_NONE
    close.pressed.connect(func() -> void: visible = false)
    box.add_child(close)


func open() -> void:
    visible = true
    move_to_front()
