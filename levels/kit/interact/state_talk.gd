extends Interactable
## Conversación con Paz en el atrio: cambia según cuántas alas ya entregaron su llave de paso y añade una pista por cada ala pendiente.

@export var count_flags: PackedStringArray = []
@export var lines_0: PackedStringArray = []
@export var lines_1: PackedStringArray = []
@export var lines_2: PackedStringArray = []
@export var lines_3: PackedStringArray = []
## Una pista vaga por ala, que se dice solo mientras esa bandera siga sin activarse.
@export var hint_flags: PackedStringArray = []
@export var hints: PackedStringArray = []


func _init() -> void:
    prompt = "HABLAR CON PAZ"
    reach = 1.6


func interact(_player: Player) -> void:
    var count := 0
    for flag: String in count_flags:
        if GameState.has_flag(flag):
            count += 1
    var pool: Array[PackedStringArray] = [lines_0, lines_1, lines_2, lines_3]
    var said: Array = Array(pool[clampi(count, 0, 3)])
    for i in hint_flags.size():
        if i < hints.size() and not GameState.has_flag(hint_flags[i]):
            said.append(hints[i])
    GameState.set_flag("talked:paz_nos")
    await Dialogue.say(said)
