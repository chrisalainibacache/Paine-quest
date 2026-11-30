extends Interactable
## Palanca de compuerta de la sala de aislamiento: una sola vez por palanca, hiere al jefe (cierra una compuerta sobre él) si está en pie.

@export var damage := 18
@export var boss_group := "final_boss"

var _used := false


func _init() -> void:
    prompt = "ACCIONAR COMPUERTA"
    reach = 1.4


func can_interact() -> bool:
    return not _used


func interact(_player: Player) -> void:
    _used = true
    Sfx.play("gate_chain", global_position, -2.0)
    var boss := get_tree().get_first_node_in_group(boss_group) as Infected
    if boss == null or not boss.is_alive():
        await Dialogue.say(["Las compuertas bajan y suben en el vacío. No hay nada que atrapar todavía."])
        return
    boss.take_hit(damage, boss.global_position + Vector3.BACK, boss.global_position + Vector3.UP, 1.0)
    Sfx.play("creature_door_smash", boss.global_position, 0.0)
    await Dialogue.say(["La compuerta cae sobre la criatura. Se tambalea."])
