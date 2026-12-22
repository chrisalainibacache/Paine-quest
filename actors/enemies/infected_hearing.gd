extends RefCounted
## Oído de los infectados: un disparo despierta a los que están cerca, aunque no vean a Isabella.
## No reaccionan todos en el mismo cuadro: cada uno tarda según su distancia. Los que se hacen los muertos
## solo oyen de cerca, para que todavía haya sorpresas. Isabella dispara con player_combat.gd.

const LEVEL_TOLERANCE := 1.3
## Los tendidos oyen a esta fracción del alcance.
const LYING_FACTOR := 0.5
const BASE_DELAY := 0.25
const DELAY_PER_METER := 0.09
const DELAY_SPREAD := 0.35

var _delay := 0.0


## Avisa del disparo a los infectados vivos del mismo piso.
static func shot_fired(tree: SceneTree, from: Vector3, radius: float) -> void:
    for enemy: Node in tree.get_nodes_in_group("enemies"):
        var infected := enemy as Infected
        if infected == null or absf(infected.global_position.y - from.y) > LEVEL_TOLERANCE:
            continue
        var offset := infected.global_position - from
        offset.y = 0.0
        infected.hear_shot(offset.length(), radius)


func listen(distance: float, radius: float, lying: bool, can_wake: bool) -> void:
    if not can_wake or _delay > 0.0 or distance > radius * (LYING_FACTOR if lying else 1.0):
        return
    _delay = BASE_DELAY + distance * DELAY_PER_METER + randf() * DELAY_SPREAD


## Verdadero en el cuadro en que reacciona.
func tick(delta: float) -> bool:
    if _delay <= 0.0:
        return false
    _delay -= delta
    return _delay <= 0.0
