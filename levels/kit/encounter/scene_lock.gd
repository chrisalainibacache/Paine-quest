extends RefCounted
## Bloqueo de una escena de encuentro (franjas, sin pausa del árbol). Reúne todo lo que hay que apagar y, sobre todo, restaurar:
## controles de Isabella, inmunidad y enemigos congelados (CinematicGuard), HUD y stick virtual, y el «diálogo abierto» sin pausa
## (Dialogue.hold) con el que Leo, los StoryBeat y el guardado de sesión de Android esperan. `end()` es idempotente: se puede llamar
## desde cualquier camino (fin, aborto, cambio de sala, árbol que se borra) y deja todo como estaba al `begin()`.

var active := false
var _tree: SceneTree
var _player: Player
var _hud: CanvasLayer
var _stick: Control
var _was_locked := false
var _hud_was_visible := true


## Infectados vivos (ni muertos ni moribundos) que cuelgan de `room`; sin sala, cualquiera. Con uno vivo no empieza ninguna escena.
static func living_enemies(tree: SceneTree, room: Node) -> int:
    var count := 0
    for node: Node in tree.get_nodes_in_group("enemies"):
        if room != null and not room.is_ancestor_of(node):
            continue
        var state: Variant = node.get("state")
        if state != null and (int(state) == Infected.State.DEAD or int(state) == Infected.State.DYING):
            continue
        count += 1
    return count


func begin(tree: SceneTree, player: Player) -> void:
    if active:
        return
    active = true
    _tree = tree
    _player = player
    # Si la escena parte dentro de una acción (TOMAR LA HOJA), el bloqueo es de esa acción, que lo suelta sola: anotarlo dejaba a Isabella
    # sin controles para siempre al terminar la escena (dev-49).
    _was_locked = player.controls_locked and not player.interaction.busy
    _hud = tree.get_first_node_in_group("hud") as CanvasLayer
    _hud_was_visible = _hud.visible if _hud != null else true
    CinematicGuard.begin(tree, player)
    if _hud != null:
        _hud.visible = false
        _stick = _hud.get_node_or_null("VirtualStick") as Control
        if _stick != null and _stick.has_method("set_enabled"):
            _stick.call("set_enabled", false)
    Dialogue.hold()


## Cada cuadro: una interacción que termine a media escena no puede devolverle los controles a Isabella.
func reassert() -> void:
    if active and is_instance_valid(_player):
        _player.controls_locked = true
        _player.cinematic_immune = true


## Congela también a los enemigos que hayan aparecido después de begin() (poco frecuente: se llama cada medio segundo).
func refreeze() -> void:
    if active and is_instance_valid(_player):
        CinematicGuard.begin(_tree, _player)


func end() -> void:
    if not active:
        return
    active = false
    if is_instance_valid(_player):
        CinematicGuard.end(_tree, _player)
        _player.controls_locked = _was_locked
    Dialogue.release()
    if is_instance_valid(_hud):   # si estaba escondida por la llegada a la partida y esa ya terminó, se muestra igual
        _hud.visible = _hud_was_visible or (Dialogue.holds() == 0 and not SceneLoader.is_arriving())
    if is_instance_valid(_stick) and _stick.has_method("set_enabled"):
        _stick.call("set_enabled", true)
