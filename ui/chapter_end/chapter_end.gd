extends Control
## Pantalla de fin de capítulo. Si existe el capítulo siguiente se puede seguir
## (punto de control: guarda la partida al empezar el capítulo).

const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const GAME_SCENE := "res://main.tscn"
## Primera sala de cada capítulo (desde el 2).
const CHAPTER_STARTS := {
    2: "res://levels/tracks/track_north.tscn",
    3: "res://levels/buin/bridge.tscn",
    4: "res://levels/maestranza/maestranza_acceso.tscn",
    5: "res://levels/centro_nos/nos_atrio.tscn",
}

const TEXTS := {
    1: ["FIN DEL CAPÍTULO 1", "La estación",
        "No va a pasar ningún tren. Isabella y Leo bajan a la vía y caminan hacia el norte, hacia Santiago, hacia Paz.\nDetrás queda la estación de Paine, en silencio.",
        "Continuará en el Capítulo 2: Las vías"],
    2: ["FIN DEL CAPÍTULO 2", "Las vías",
        "El tren de las 6:30 quedó atrás, volcado en el desvío. Isabella y Leo siguen por la vía hacia el norte.\nEmpieza a amanecer. Más allá del río está Buin.",
        "Continuará en el Capítulo 3: Buin"],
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
    $Buttons/Continue.visible = CHAPTER_STARTS.has(chapter + 1)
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


## Empieza el capítulo siguiente y guarda ahí (punto de control).
func continue_to_next_chapter() -> void:
    var next := chapter + 1
    if not CHAPTER_STARTS.has(next):
        return
    GameState.room_path = CHAPTER_STARTS[next]
    GameState.spawn_id = "start"
    GameState.use_spawn_transform = false
    GameState.spawn_transform = Transform3D.IDENTITY
    GameState.set_flag("chapter_started:%d" % next)
    SaveSystem.save_game()
    # Al cargar se vuelve a la primera sala del capítulo por su punto de inicio.
    GameState.use_spawn_transform = false
    get_tree().change_scene_to_file(GAME_SCENE)
