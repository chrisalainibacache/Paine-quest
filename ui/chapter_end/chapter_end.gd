extends Control
## Pantalla de fin de capítulo. Si existe el capítulo siguiente, la partida queda guardada en su
## comienzo apenas se abre: volver al título o cerrar la app aquí no pierde el capítulo terminado.

const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const FINALE := preload("res://ui/chapter_end/chapter_finale.gd")
const GAME_SCENE := "res://main.tscn"
## Último capítulo jugable en la versión publicada (Google Play: capítulos 1 y 2).
## Subir a 5 para volver a ofrecer el resto.
const RELEASE_LAST_CHAPTER := 2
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
        "",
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
    $Buttons/Continue.pressed.connect(continue_to_next_chapter)
    if chapter == 5 or chapter == release_last_chapter:
        # Último capítulo que se juega: después vienen los créditos, solos o con el botón.
        var finale := FINALE.new()
        finale.name = "Finale"
        if chapter == 5:
            finale.track = "leo"
        add_child(finale)
        $Buttons/Continue.visible = true
        $Buttons/Continue.text = "CRÉDITOS"
        $Buttons/Continue.pressed.disconnect(continue_to_next_chapter)
        $Buttons/Continue.pressed.connect(finale.roll)
    $Buttons/Back.pressed.connect(func() -> void: get_tree().change_scene_to_file(TITLE_SCENE))
    if not has_node("Finale"):
        _open_from_black()


## Se aclara desde negro. Antes aparecía la pantalla entera, también su fondo, y debajo se veía un segundo y medio el gris del motor (dev-51).
func _open_from_black() -> void:
    var cover := ColorRect.new()
    cover.color = Color.BLACK
    cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cover.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(cover)
    var tween := create_tween()
    tween.tween_property(cover, "color:a", 0.0, 1.5)
    tween.tween_callback(cover.queue_free)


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
