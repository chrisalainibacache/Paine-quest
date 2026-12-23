extends Interactable
## Objeto que solo se examina: muestra uno o más mensajes.

@export_multiline var lines: PackedStringArray = []
## Si falta esta bandera dice `unknown_lines` (p. ej. el cadáver de alguien que Isabella nunca conoció).
@export var known_flag: String = ""
@export_multiline var unknown_lines: PackedStringArray = []
## Bandera que queda al mirarlo (p. ej. Isabella ya sabe que don Arturo murió).
@export var sets_flag: String = ""


func _init() -> void:
    # Cerca de una nota, un ítem o una puerta, esos mandan sobre "examinar".
    focus_penalty = 1.1


func interact(_player: Player) -> void:
    var known := known_flag.is_empty() or unknown_lines.is_empty() or GameState.has_flag(known_flag)
    if not sets_flag.is_empty():
        GameState.set_flag(sets_flag)
    await Dialogue.say(lines if known else unknown_lines)
