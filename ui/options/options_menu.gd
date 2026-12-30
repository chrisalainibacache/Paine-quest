class_name OptionsMenu
extends Control
## Ajustes de audio, créditos y acceso a la política de privacidad.

const CREDITS_SCENE := preload("res://ui/title/credits_screen.tscn")
const STORE_LINKS_PATH := "res://data/store_links.tres"
const TITLE_SCENE := "res://ui/title/title_screen.tscn"
const SESSION_RESUME := preload("res://systems/session_resume.gd")
const SOLUTION_PANEL := preload("res://ui/options/solucion_panel.gd")

@onready var sfx_slider: HSlider = $Panel/Layout/SfxRow/Slider
@onready var music_slider: HSlider = $Panel/Layout/MusicRow/Slider
@onready var ambience_slider: HSlider = $Panel/Layout/AmbienceRow/Slider
@onready var message: Label = $Panel/Layout/Message

var _syncing := false
var _credits_screen: Control


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    visible = false
    _sync_sliders()
    sfx_slider.value_changed.connect(_set_sfx_volume)
    music_slider.value_changed.connect(_set_music_volume)
    ambience_slider.value_changed.connect(_set_ambience_volume)
    $Panel/Layout/Character.pressed.connect(_toggle_character)
    # Ignacia solo existe en el cooperativo (en pausa): se oculta el selector.
    $Panel/Layout/Character.visible = false
    $Panel/Layout/DoorMarkers.pressed.connect(_toggle_door_markers)
    $Panel/Layout/Vibration.pressed.connect(_toggle_vibration)
    $Panel/Layout/Buttons/Credits.pressed.connect(_show_credits)
    $Panel/Layout/Buttons/Privacy.pressed.connect(_open_privacy)
    $Panel/Layout/Buttons/Terms.pressed.connect(_open_terms)
    $Panel/Layout/Buttons/Close.pressed.connect(close)
    # TEMPORAL (pruebas): hoja de soluciones de los puzles.
    var solution: Control = SOLUTION_PANEL.new()
    add_child(solution)
    var solution_button := Button.new()
    solution_button.text = "SOLUCIÓN DE LOS PUZLES (PRUEBA)"
    solution_button.custom_minimum_size = Vector2(0, 56)
    solution_button.focus_mode = Control.FOCUS_NONE
    solution_button.pressed.connect(solution.call.bind("open"))
    $Panel/Layout.add_child(solution_button)
    $Panel/Layout.move_child(solution_button, $Panel/Layout/DoorMarkers.get_index() + 1)
    var title_button := Button.new()
    title_button.text = "VOLVER AL TÍTULO"
    title_button.custom_minimum_size = Vector2(0, 56)
    title_button.focus_mode = Control.FOCUS_NONE
    title_button.pressed.connect(_back_to_title)
    $Panel/Layout.add_child(title_button)
    $Panel/Layout.move_child(title_button, $Panel/Layout/Buttons.get_index())


## Sale de la partida al menú principal (el avance sin guardar se pierde).
func _back_to_title() -> void:
    var choice: int = await Dialogue.ask("¿Volver al título? CONTINUAR te devuelve a la entrada de esta sala.", ["Volver al título", "Cancelar"])
    if choice != 0:
        return
    SESSION_RESUME.clear_session()
    get_tree().paused = false
    get_tree().change_scene_to_file(TITLE_SCENE)


func open() -> void:
    _sync_sliders()
    _refresh_character()
    _refresh_door_markers()
    _refresh_vibration()
    message.text = ""
    visible = true
    Sfx.play("menu", null, -6.0)


## Prueba de Ignacia (jugadora 2): hasta el modo cooperativo, se puede elegir con quién jugar. Se aplica al cargar la siguiente sala.
func _toggle_character() -> void:
    GameSettings.set_character("isabella" if GameSettings.get_character() == "ignacia" else "ignacia")
    _refresh_character()
    message.text = "Cambia al cargar la siguiente sala."
    Sfx.play("menu", null, -6.0)


func _refresh_character() -> void:
    var character := $Panel/Layout/Character as Button
    character.text = "PERSONAJE: IGNACIA (PRUEBA)" if GameSettings.get_character() == "ignacia" else "PERSONAJE: ISABELLA"


## Flechas y letreros sobre las puertas: apagados por defecto.
func _toggle_door_markers() -> void:
    GameSettings.set_door_markers(not GameSettings.get_door_markers())
    _refresh_door_markers()
    Sfx.play("menu", null, -6.0)


func _refresh_door_markers() -> void:
    ($Panel/Layout/DoorMarkers as Button).text = "FLECHAS EN LAS PUERTAS: " + ("SÍ" if GameSettings.get_door_markers() else "NO")


## Al encenderla vibra un instante: así se sabe cómo se siente.
func _toggle_vibration() -> void:
    GameSettings.set_vibration(not GameSettings.get_vibration())
    _refresh_vibration()
    Sfx.play("menu", null, -6.0)
    Sfx.vibrate(80, true)


func _refresh_vibration() -> void:
    ($Panel/Layout/Vibration as Button).text = "VIBRACIÓN: " + ("SÍ" if GameSettings.get_vibration() else "NO")


func close() -> void:
    visible = false
    Sfx.play("menu", null, -8.0)


func _sync_sliders() -> void:
    _syncing = true
    sfx_slider.value = GameSettings.get_volume_percent("Sfx")
    music_slider.value = GameSettings.get_volume_percent("Music")
    ambience_slider.value = GameSettings.get_volume_percent("Ambience")
    _syncing = false


func _set_sfx_volume(value: float) -> void:
    if not _syncing:
        GameSettings.set_volume_percent("Sfx", value)


func _set_music_volume(value: float) -> void:
    if not _syncing:
        GameSettings.set_volume_percent("Music", value)


func _set_ambience_volume(value: float) -> void:
    if not _syncing:
        GameSettings.set_volume_percent("Ambience", value)


func _show_credits() -> void:
    if _credits_screen == null:
        _credits_screen = CREDITS_SCENE.instantiate() as Control
        _credits_screen.set("embedded", true)
        add_child(_credits_screen)
        _credits_screen.connect("closed", _on_credits_closed)
    _credits_screen.visible = true
    Sfx.play("menu", null, -6.0)


func _on_credits_closed() -> void:
    Sfx.play("menu", null, -8.0)


func _open_privacy() -> void:
    var links := load(STORE_LINKS_PATH) as StoreLinks
    _open_link(links.privacy_policy_url if links != null else "", "la política de privacidad")


func _open_terms() -> void:
    var links := load(STORE_LINKS_PATH) as StoreLinks
    _open_link(links.terms_url if links != null else "", "los términos y condiciones")


func _open_link(url: String, what: String) -> void:
    if not (url.begins_with("https://") or url.begins_with("http://")):
        message.text = "La dirección de %s está pendiente de confirmar." % what
        return
    if OS.shell_open(url) != OK:
        message.text = "No se pudo abrir %s." % what
