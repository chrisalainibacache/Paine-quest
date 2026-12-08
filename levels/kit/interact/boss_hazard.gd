extends Interactable
## Peligro de entorno contra un jefe (compuerta, palanca de desvío, barril de combustible): una sola vez por objeto,
## hiere al jefe si está en pie. Los textos y sonidos se configuran por instancia.

@export var damage := 18
@export var boss_group := "final_boss"
@export var prompt_text := "ACCIONAR COMPUERTA"
@export var sfx_use := "gate_chain"
@export var sfx_hit := "creature_door_smash"
@export var miss_text := "Las compuertas bajan y suben en el vacío. No hay nada que atrapar todavía."
@export var hit_text := "La compuerta cae sobre la criatura. Se tambalea."

var _used := false


func _init() -> void:
    reach = 1.4


func _ready() -> void:
    super._ready()
    prompt = prompt_text


func can_interact() -> bool:
    return not _used


func interact(_player: Player) -> void:
    _used = true
    Sfx.play(sfx_use, global_position, -2.0)
    var boss := get_tree().get_first_node_in_group(boss_group) as Infected
    if boss == null or not boss.is_alive():
        await Dialogue.say([miss_text])
        return
    boss.take_hit(damage, boss.global_position + Vector3.BACK, boss.global_position + Vector3.UP, 1.0)
    Sfx.play(sfx_hit, boss.global_position, 0.0)
    await Dialogue.say([hit_text])
