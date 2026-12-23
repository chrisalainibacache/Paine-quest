extends RefCounted
## Mañas del jugador automático: lo que hace una persona que no juega «como se debe» (arrancar y volver, andar con la mochila
## llena, cerrar la app, morir y reintentar) y lo que el juego tiene que cumplir después. Las usa bot_brain.gd.

const FILLERS: Array[ItemData] = [preload("res://data/items/handroll.tres"), preload("res://data/items/sushi.tres")]

var brain: RefCounted
var body: RefCounted


func _init(new_brain: RefCounted) -> void:
    brain = new_brain
    body = brain.body


# --- Volver a una sala -----------------------------------------------------------------------------------------------------

## Al volver a una sala nadie espera pegado a la puerta ni pega antes de poder reaccionar.
func check_reentry(name: String) -> void:
    if body.player() == null or body.fight.threats(20.0).is_empty():
        return
    for enemy in body.fight.threats(2.5):
        brain.judge.blame("%s: al volver hay un infectado a %.1f m (%s)" % [name, enemy.global_position.distance_to(body.player().global_position), enemy.name])
    var hits: int = brain.judge.hits
    await body.seconds(1.2)
    if brain.judge.hits > hits:
        brain.judge.blame("%s: al volver la golpean antes de 1,2 segundos" % name)


## Arranca por la puerta más cercana, respira y vuelve a entrar.
func run_and_return() -> void:
    var here: String = body.room_name()
    var state: String = brain.state()
    var best := ""
    var best_distance := INF
    for item: String in brain.pending[here]:
        var info: Dictionary = brain.pending[here][item]
        if info.kind == "door" and brain.tried.get(here + ":" + item, "?") != state and body.distance_to(body.room().get_node(item)) < best_distance:
            best_distance = body.distance_to(body.room().get_node(item))
            best = item
    if best.is_empty():
        return
    var fought: bool = body.fights
    body.fights = false
    await brain.cross(best)
    var outside: String = body.room_name()
    if outside == here or outside.is_empty():
        body.fights = fought
        return
    brain.visits[outside] = int(brain.visits.get(outside, 0)) + 1
    brain.look_around()
    for item: String in brain.pending[outside]:
        if brain.pending[outside][item].target == here:
            await brain.cross(item)
            break
    body.fights = true
    if body.room_name() == here:
        brain.visits[here] += 1
        await check_reentry(here)
    body.fights = fought


# --- Mochila llena -------------------------------------------------------------------------------------------------------

## Rellena los espacios libres con comida (de la que el objeto no entrega, para que no se junten).
func fill_bag(promised: Dictionary) -> void:
    var filler: ItemData = FILLERS[1] if promised.has(FILLERS[0].id) else FILLERS[0]
    GameState.inventory.add(filler, Inventory.SIZE * filler.max_stack)


## No cupo: bota algo (comida primero, después balas) y lo intenta de nuevo. Tiene que entregar todo lo que quedó.
func again_with_space(plan: Dictionary, left: Dictionary) -> void:
    var bag := GameState.inventory
    var dropped := 0
    for food: bool in [true, false]:
        for i in bag.slots.size():
            var thing := bag.get_item(i)
            if dropped < left.size() + 1 and thing != null and thing.weapon == null and (thing.heal_amount > 0) == food:
                bag.remove_at(i, bag.get_count(i))
                dropped += 1
    var item: Interactable = body.room().get_node_or_null(plan.item)
    if item == null or not await brain.use(item, plan.kind):
        brain.failed(plan.room + ":" + plan.item, "con espacio en la mochila no logra usar")
        return
    await body.wait_free()
    if body.main() != null and body.room_name() == plan.room and not brain.received(plan, left).is_empty():
        brain.judge.blame("%s:%s con espacio en la mochila no entregó todo" % [plan.room, plan.item])


# --- Cerrar, morir, reintentar -------------------------------------------------------------------------------------------

## Android cierra la app en segundo plano y el jugador la vuelve a abrir: tiene que estar todo igual.
func close_and_reopen(when: String) -> void:
    if not await body.wait_free():
        return
    GameState.room_path = body.room().scene_file_path
    var before: Dictionary = brain.judge.photo()
    var at: Vector3 = body.player().global_position
    body.main().notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    await reboot()
    if not await body.wait_free():
        brain.judge.blame("%s: no vuelve a la partida" % when)
        return
    brain.judge.nothing_lost(before, when)
    if body.player().global_position.distance_to(at) > 0.6:
        brain.judge.blame("%s: Isabella aparece a %.1f m de donde estaba" % [when, body.player().global_position.distance_to(at)])


## Mata el proceso (la memoria se borra) y abre el juego desde el logo.
func reboot() -> void:
    body.tree.paused = false
    GameState.new_game()
    GameState.started = false
    GameState.run_checkpoint = {}
    preload("res://systems/session_resume.gd").pending_session = {}
    body.tree.change_scene_to_file("res://ui/splash/studio_splash.tscn")
    for i in 60 * 12:
        await body.tick()
        var scene: Node = body.tree.current_scene
        if body.main() != null or (scene != null and scene.scene_file_path.ends_with("title_screen.tscn")):
            break


## Murió: espera la pantalla de muerte y toca REINTENTAR. Tiene que volver al último guardado, con todo.
func retry() -> void:
    var checkpoint := GameState.run_checkpoint.duplicate(true)
    var hud: Node = body.tree.get_first_node_in_group("hud")
    for i in 60 * 8:
        await body.tick()
        if hud.death_screen.visible:
            break
    if not hud.death_screen.visible:
        brain.judge.blame("%s: murió y no aparece la pantalla de muerte" % body.room_name())
    var old: Node = body.main()
    (hud.get_node("DeathScreen/Retry") as Button).pressed.emit()
    for i in 60 * 5:
        await body.tick()
        if body.main() != null and body.main() != old:
            break
    if not await body.wait_free():
        brain.judge.blame("al reintentar no vuelve a la partida")
        return
    if GameState.room_path != str(checkpoint.room_path):
        brain.judge.blame("al reintentar aparece en %s y el último guardado era %s" % [GameState.room_path.get_file(), str(checkpoint.room_path).get_file()])
    for flag: String in checkpoint.flags:
        if not GameState.has_flag(flag) and flag != "cinematic:intro_pending":
            brain.judge.blame("al reintentar se olvidó %s" % flag)
    # El mundo volvió atrás: lo que probó y oyó después del guardado cuenta de nuevo.
    brain.judge.once.clear()
    brain.tried.clear()
    brain.fails.clear()
    brain.pending.clear()
    brain.visits.clear()


## Muere a propósito aquí mismo.
func die() -> void:
    body.assisted = false
    body.player().take_damage(999, body.player().global_position + Vector3.FORWARD)
    await retry()
    body.assisted = true
