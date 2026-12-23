extends Interactable
## Puerta cerrada con alguien adentro que habla (Rosa en el galpón). La primera
## vez dice todo y deja una bandera; después, una línea corta.

@export var lines: PackedStringArray = []
@export var repeat_lines: PackedStringArray = []
@export var sets_flag: String = ""
## La primera vez, si Isabella ya lleva este ítem, dice `known_lines` en vez de `lines`.
@export var known_item: String = ""
@export var known_lines: PackedStringArray = []


func _init() -> void:
    prompt = "LLAMAR"


func interact(player: Player) -> void:
    if player != null:
        player.begin_talk()   # a quien está al otro lado no se le habla con el arma en alto
    Sfx.play("door", global_position, -14.0)
    var first := sets_flag.is_empty() or not GameState.has_flag(sets_flag)
    var known := not known_lines.is_empty() and GameState.inventory.has_id(known_item)
    await Dialogue.say(Array((known_lines if known else lines) if first or repeat_lines.is_empty() else repeat_lines))
    if not sets_flag.is_empty():
        GameState.set_flag(sets_flag)
