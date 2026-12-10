class_name StoryBeat
extends Node3D
## Pieza de historia de una sala: unas líneas que suenan una sola vez.
## Normal: SceneLoader reproduce la primera que cumpla las condiciones al entrar a la sala
## (una por entrada). Con play_now suena en cuanto se cumplen (emboscadas dentro de la sala).

## Solo suena si esta bandera ya existe (vacío = sin condición).
@export var requires_flag := ""
## Solo suena si Isabella lleva este ítem en la mochila (vacío = sin condición).
@export var requires_item := ""
## Bandera única: se marca antes de hablar y evita que se repita.
@export var once_flag := ""
@export var lines: PackedStringArray = []
## Revisa las condiciones cada 0,25 s en vez de esperar a entrar a la sala.
@export var play_now := false

var _busy := false


func _ready() -> void:
    add_to_group("story_beats")
    if play_now:
        var timer := Timer.new()
        timer.name = "PollTimer"
        timer.wait_time = 0.25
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
    if not requires_item.is_empty() and not GameState.inventory.has_id(requires_item):
        return false
    return true


## Marca la bandera antes de hablar (si se cierra el juego a medias, no se repite) y dice las líneas.
func play() -> void:
    if not once_flag.is_empty():
        GameState.set_flag(once_flag)
    await Dialogue.say(Array(lines))


func _poll() -> void:
    if _busy or not SceneLoader.intros_enabled or not is_ready_to_play():
        return
    # Espera a que termine lo que se esté diciendo (p. ej. «Encontré: …») o el cambio de sala.
    if Dialogue.is_open() or SceneLoader.is_busy():
        return
    _busy = true
    await play()
    _busy = false
