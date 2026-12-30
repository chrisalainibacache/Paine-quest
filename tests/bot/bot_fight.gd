extends RefCounted
## Pelea del jugador automático: a quién tiene a la vista, apuntar y disparar. La usa bot_body.gd.

const FIGHT_RANGE := 7.5

var body: RefCounted


func _init(new_body: RefCounted) -> void:
    body = new_body


## Infectados sueltos a la vista (no los tendidos, ni los que comen, ni los moribundos que hablan).
func threats(distance: float) -> Array[Infected]:
    var out: Array[Infected] = []
    var isabella: Player = body.player()
    if isabella == null:
        return out
    var eye := isabella.global_position + Vector3.UP * 1.35
    for enemy: Node in body.tree.get_nodes_in_group("enemies"):
        var infected := enemy as Infected
        if infected == null or not infected.is_alive() or not infected.is_standing():
            continue
        if infected.global_position.distance_to(isabella.global_position) <= distance and isabella.combat._has_line_of_sight(eye, infected.get_aim_point()):
            out.append(infected)
    return out


## Si hay infectados cerca, planta los pies y dispara hasta que no queden. Verdadero si peleó.
func run() -> bool:
    var reach := FIGHT_RANGE if body.fights else 0.0
    if threats(reach).is_empty() or not arm():
        return false
    body.release_all()
    var here: Room = body.room()
    for i in 60 * 30:
        if body.room() != here or body.player() == null or not body.player().is_alive() or threats(reach).is_empty() or not arm():
            break
        if body.is_free():
            Input.action_press(&"aim")
            if i % 6 == 0:
                body.tap(&"fire")
        await body.tick()
    Input.action_release(&"aim")
    await body.tick()
    return true


## Deja equipada un arma con balas (la mejor que tenga). Falso si no le queda ninguna.
func arm() -> bool:
    var combat: PlayerCombat = body.player().combat
    if combat.weapon != null and combat.clip + combat.reserve > 0:
        return true
    for slot: Dictionary in GameState.inventory.slots:
        var item := slot.get("item") as ItemData
        if item == null or item.weapon == null or item.weapon.explosive_radius > 0.0:
            continue
        if GameState.inventory.count_of(item.weapon.ammo_item) + int(GameState.clips.get(item.id, item.weapon.clip_size)) > 0:
            GameState.equip(item)
            combat.sync_from_state()
            return true
    return false
