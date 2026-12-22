extends Control
## Pantalla de fin de capítulo. Si existe el capítulo siguiente, la partida queda guardada en su
## comienzo apenas se abre: volver al título o cerrar la app aquí no pierde el capítulo terminado.

const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const GAME_SCENE := "res://main.tscn"
## Último capítulo jugable en la versión publicada (Google Play: capítulos 1 y 2).
## Subir a 5 para volver a ofrecer el resto.
const RELEASE_LAST_CHAPTER := 2
## Finales en suspenso: fondo de estación y cartel con el nombre del lugar.
const SUSPENSE := {
    2: {"background": "res://assets/backgrounds/platform/Cam1.png", "sign": "BUIN"},
}
## Primera sala de cada capítulo (desde el 2).
const CHAPTER_STARTS := {
    2: "res://levels/tracks/track_north.tscn",
    3: "res://levels/buin/bridge.tscn",
    4: "res://levels/maestranza/maestranza_acceso.tscn",
    5: "res://levels/centro_nos/nos_atrio.tscn",
}

const TEXTS := {
    1: ["FIN DEL CAPÍTULO 1", "La estación",
        "Isabella baja a la vía. Leo va adelante, como si conociera el camino.\nLas siluetas de la vía se dan vuelta. Ya no miran la estación.",
        "Continuará en el Capítulo 2: Las vías"],
    2: ["FIN DEL CAPÍTULO 2", "Las vías",
        "Amanece. Al otro lado del río, el letrero dice BUIN. Nada se mueve.\nLa radio de Jorge se enciende sola. Una voz de hombre, muy cerca:\n«No bajen en Buin.»\n(Estática.) «…Ya los vimos.»",
        "CONTINUARÁ…"],
    3: ["FIN DEL CAPÍTULO 3", "Buin",
        "Rosa se quedó en la oficina del galpón, del otro lado de la puerta. Isabella ya no está segura de lo que había detrás.\nPor la radio, la voz de Paz: está en la Maestranza de San Bernardo. Isabella y Leo vuelven a la vía.",
        "Continuará en el Capítulo 4: La Maestranza"],
    4: ["FIN DEL CAPÍTULO 4", "La Maestranza",
        "El del patio cayó. Alguien lo vio caer, y aplaudió.\nIsabella tiene la credencial de Paz, que abre el camino hacia el Centro de Nos. El vagón sellado sigue siendo un misterio.",
        "El viaje hacia Santiago continúa."],
    5: ["FIN DEL CAPÍTULO 5", "Centro de Nos",
        "Terminó. O eso dijeron.",
        "Gracias por jugar."],
}

var chapter := 1
var release_last_chapter := RELEASE_LAST_CHAPTER


func _ready() -> void:
    get_tree().paused = false
    chapter = int(GameState.get_flag("last_chapter_done", 1))
    if chapter == 5:
        var epilogue_audio := AudioDirector.new()
        epilogue_audio.name = "EpilogueAudioDirector"
        add_child(epilogue_audio)
        AudioDirector.play_music("leo")
    var texts: Array = TEXTS.get(chapter, TEXTS[1])
    $Title.text = texts[0]
    $Subtitle.text = texts[1]
    $Story.text = texts[2]
    $Next.text = texts[3]
    var minutes := int(GameState.play_time) / 60
    var seconds := int(GameState.play_time) % 60
    $Summary.text = "Tiempo: %d:%02d     Notas encontradas: %d" % [minutes, seconds, GameState.documents.size()]
    $Buttons/Continue.visible = _has_next_chapter()
    if _save_next_chapter():
        $Summary.text += "     Partida guardada"
    if SUSPENSE.has(chapter):
        _build_suspense(SUSPENSE[chapter])
    $Buttons/Continue.pressed.connect(continue_to_next_chapter)
    if chapter == 5:
        # Fin del juego: el botón lleva a los créditos.
        $Buttons/Continue.visible = true
        $Buttons/Continue.text = "CRÉDITOS"
        $Buttons/Continue.pressed.disconnect(continue_to_next_chapter)
        $Buttons/Continue.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/title/credits_screen.tscn"))
    $Buttons/Back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
    modulate.a = 0.0
    create_tween().tween_property(self, "modulate:a", 1.0, 1.5)


## Final en suspenso: foto de la estación oscurecida, cartel con el nombre y texto inquietante.
func _build_suspense(cfg: Dictionary) -> void:
    var photo := TextureRect.new()
    photo.texture = load(cfg["background"])
    photo.set_anchors_preset(Control.PRESET_FULL_RECT)
    photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    photo.modulate = Color(0.38, 0.4, 0.5)
    add_child(photo)
    move_child(photo, 1)
    var shade := ColorRect.new()
    shade.set_anchors_preset(Control.PRESET_FULL_RECT)
    shade.color = Color(0, 0, 0, 0.45)
    add_child(shade)
    move_child(shade, 2)
    # Cartel de andén: placa azul oscura con borde claro.
    var plate := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.05, 0.09, 0.17)
    style.border_color = Color(0.88, 0.86, 0.8)
    style.set_border_width_all(6)
    style.set_corner_radius_all(6)
    style.content_margin_left = 70
    style.content_margin_right = 70
    style.content_margin_top = 14
    style.content_margin_bottom = 14
    plate.add_theme_stylebox_override("panel", style)
    plate.set_anchors_preset(Control.PRESET_CENTER_TOP)
    plate.offset_left = -190
    plate.offset_right = 190
    plate.offset_top = 215
    plate.offset_bottom = 355
    var name_label := Label.new()
    name_label.text = cfg["sign"]
    name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_label.add_theme_font_size_override("font_size", 96)
    name_label.add_theme_color_override("font_color", Color(0.93, 0.92, 0.88))
    plate.add_child(name_label)
    add_child(plate)
    $Subtitle.visible = false
    $Summary.visible = false
    $Story.offset_top = 385
    $Story.offset_bottom = 500
    $Next.offset_top = 515
    $Next.offset_bottom = 560


func _has_next_chapter() -> bool:
    return CHAPTER_STARTS.has(chapter + 1) and chapter < release_last_chapter


## Deja la partida en la primera sala del capítulo siguiente y la guarda (punto de control).
func _save_next_chapter() -> bool:
    if not _has_next_chapter():
        return false
    var next := chapter + 1
    GameState.room_path = CHAPTER_STARTS[next]
    GameState.spawn_id = "start"
    GameState.use_spawn_transform = false
    GameState.spawn_transform = Transform3D.IDENTITY
    GameState.set_flag("chapter_started:%d" % next)
    return SaveSystem.save_game()


## Empieza el capítulo siguiente.
func continue_to_next_chapter() -> void:
    if not _has_next_chapter():
        return
    _save_next_chapter()   # aunque el teléfono no deje guardar, se puede seguir jugando
    get_tree().change_scene_to_file(GAME_SCENE)
