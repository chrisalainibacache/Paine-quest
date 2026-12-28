class_name StoryBeat
extends Node3D
## Pieza de historia de una sala: unas líneas que suenan una sola vez.
## Normal: SceneLoader reproduce la primera que cumpla las condiciones al entrar a la sala
## (una por entrada). Con play_now suena en cuanto se cumplen (emboscadas dentro de la sala).
## Si tiene un hijo SoundCues, sus sonidos van antes de las líneas (o a la vez, con `shout_only`).

## Solo suena si esta bandera ya existe (vacío = sin condición).
@export var requires_flag := ""
## Otra bandera que también tiene que existir (vacío = basta con `requires_flag`).
@export var also_requires := ""
## Solo suena si Isabella lleva este ítem en la mochila (vacío = sin condición).
@export var requires_item := ""
## Bandera única: se marca antes de hablar y evita que se repita.
@export var once_flag := ""
@export var lines: PackedStringArray = []
## Revisa las condiciones cada 0,25 s en vez de esperar a entrar a la sala.
@export var play_now := false
## Llega un mensaje: el celular zumba dos veces (y el teléfono del jugador vibra con él) antes de las líneas.
@export var phone := false
## Líneas como gritos (Dialogue.shout): no pausan el juego ni quitan el control. Para sustos en plena acción.
@export var shout_only := false

var _busy := false


func _ready() -> void:
    add_to_group("story_beats")
    if play_now:
        var timer := Timer.new()
        timer.name = "PollTimer"
        timer.wait_time = 0.25
        if shout_only:
            timer.process_mode = Node.PROCESS_MODE_ALWAYS   # con el mensaje abierto el juego está en pausa: igual hay que cortar la música
        add_child(timer)
        timer.timeout.connect(_poll)
        timer.start()


func is_ready_to_play() -> bool:
    if lines.is_empty():
        return false
    if not once_flag.is_empty() and GameState.has_flag(once_flag):
        return false
    if not requires_flag.is_empty() and not GameState.has_flag(requires_flag):
        return false
    if not also_requires.is_empty() and not GameState.has_flag(also_requires):
        return false
    if not requires_item.is_empty() and not GameState.inventory.has_id(requires_item):
        return false
    return true


## Marca la bandera antes de hablar (si se cierra el juego a medias, no se repite) y dice las líneas.
func play() -> void:
    if not once_flag.is_empty():
        GameState.set_flag(once_flag)
    var cues := _sound_cues()
    if shout_only:
        if cues != null:
            cues.play()
        Dialogue.shout(Array(lines))
        return
    if phone:
        await _buzz()
    if cues != null:
        await cues.play()
        # Durante los sonidos Isabella se mueve: pudo abrir un mensaje o salir de la sala.
        while Dialogue.is_open() or SceneLoader.is_busy():
            await get_tree().process_frame
    await Dialogue.say(Array(lines))


func _buzz() -> void:
    Sfx.play("phone_buzz", null, -8.0, 0.0)
    await get_tree().create_timer(0.75).timeout
    while Dialogue.is_open() or SceneLoader.is_busy():
        await get_tree().process_frame
    Sfx.play("phone_buzz", null, -8.0, 0.0)   # el segundo zumbido suena con el mensaje ya abierto


func _sound_cues() -> SoundCues:
    for child in get_children():
        if child is SoundCues:
            return child
    return null


func _poll() -> void:
    if _busy or not SceneLoader.intros_enabled or not is_ready_to_play():
        return
    # Espera a que termine lo que se esté diciendo (p. ej. «Encontré: …») o el cambio de sala.
    if Dialogue.is_open() or SceneLoader.is_busy():
        if shout_only and Dialogue.is_open():
            AudioDirector.hush(0.6)   # el silencio parte con el mensaje abierto; el golpe llega al cerrarlo
        return
    if get_tree().paused:
        return
    # Con una escena en curso (Isabella sin control) las líneas esperan: la de la muchacha salía encima del final de su video.
    var player := get_tree().get_first_node_in_group("player") as Player
    if not shout_only and player != null and player.controls_locked:
        return
    _busy = true
    await play()
    _busy = false
