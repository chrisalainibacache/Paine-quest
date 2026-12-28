class_name SearchContainer
extends Interactable
## Casillero o cajón registrable. El contenido se entrega una sola vez y el
## estado se conserva aunque se descargue la sala o se cierre el juego.

@export var puzzle: PuzzleData
@export var content_item_ids: PackedStringArray = []
@export var counts: PackedInt32Array = []
@export var required_flag: String = ""
@export var key_item: ItemData
@export var lock_id: String = ""
## Lo que dice si falta la bandera `required_flag` (vacío = texto genérico).
@export_multiline var locked_text: String = ""
## Si lo que guarda se ve sin registrarlo (un cajón a medio abrir): dónde descansa el primer ítem, con el destello de los recogibles. Vacío = no se ve.
@export var shows_at := Vector3.ZERO
@export var shows_rotation := Vector3.ZERO
@export var shows_scale := 1.0

var _shown: Node3D
var _glint: MeshInstance3D
var _time := 0.0


func _init() -> void:
    prompt = "REGISTRAR"
    reach = 1.2


func _ready() -> void:
    super()
    set_process(false)
    if shows_at == Vector3.ZERO or not has_contents() or content_item_ids.is_empty():
        return
    var item := load("res://data/items/%s.tres" % content_item_ids[0]) as ItemData
    _shown = Node3D.new()
    _shown.name = "Shown"
    add_child(_shown)
    _shown.position = shows_at
    var model := item.model.instantiate() as Node3D
    model.rotation = shows_rotation
    model.scale = Vector3.ONE * shows_scale
    _shown.add_child(model)
    _glint = Pickup.make_glint()
    _shown.add_child(_glint)
    set_process(true)


func _process(delta: float) -> void:
    _time += delta
    Pickup.flash(_glint, _time)
    if not has_contents():
        _shown.queue_free()
        prompt = "REGISTRAR"
        set_process(false)


func can_interact() -> bool:
    return puzzle != null and puzzle.is_valid() and puzzle.puzzle_type == PuzzleData.PuzzleType.CONTAINER


## ¿Queda algo adentro? (sin registrar, o registrado con la mochila llena)
func has_contents() -> bool:
    return puzzle != null and (not PuzzleState.is_container_searched(puzzle.id) or GameState.has_flag(_rest_flag()))


## Un cajón ya vaciado no le gana a lo que haya al lado (ítems, puertas).
func focus_cost() -> float:
    if puzzle != null and not has_contents():
        return focus_penalty + 2.0
    return focus_penalty


func interact(_player: Player) -> void:
    if not can_interact():
        await Dialogue.say(["No encuentro nada que registrar."])
        return
    if not required_flag.is_empty() and not GameState.has_flag(required_flag):
        await Dialogue.say([locked_text if not locked_text.is_empty() else "Todavía no puedo abrir este contenedor; falta resolver el mecanismo que lo protege."])
        return
    if key_item != null and not GameState.has_flag("unlocked:" + _container_lock_id()):
        if not GameState.inventory.has_id(key_item.id):
            await Dialogue.say(["El contenedor está cerrado con llave."])
            return
        GameState.set_flag("unlocked:" + _container_lock_id())
        if _all_key_locks_unlocked(key_item):
            GameState.inventory.take(key_item, 1)
            await Dialogue.say(["Usé: %s." % key_item.display_name, "Ya no necesito esta llave."])
        else:
            await Dialogue.say(["Usé: %s." % key_item.display_name])
    if not has_contents():
        await Dialogue.say(["Ya revisé este lugar. No queda nada."])
        return

    var amounts: Array[int] = []
    var loaded_items: Array[ItemData] = []
    for index in content_item_ids.size():
        var amount: int = counts[index] if index < counts.size() else 1
        amounts.append(maxi(amount, 1))
        var item_path := "res://data/items/%s.tres" % content_item_ids[index]
        if not ResourceLoader.exists(item_path):
            await Dialogue.say(["No reconozco uno de los objetos guardados aquí."])
            return
        var item: ItemData = load(item_path) as ItemData
        if item == null:
            await Dialogue.say(["No puedo identificar uno de los objetos."])
            return
        loaded_items.append(item)
    # Se prueba todo junto en una copia de la mochila: revisar ítem por ítem dejaba pasar
    # dos objetos distintos con una sola casilla libre y el segundo se perdía.
    # Las llaves no ocupan casilla: se entregan igual (el cajón cuenta como registrado) y lo demás espera adentro.
    var keys := _give_keys(loaded_items, amounts)
    if not _fits_all(loaded_items, amounts):
        if keys.is_empty():
            await Dialogue.say(["No me cabe todo en la mochila. Primero tengo que hacer espacio."])
        else:
            GameState.set_flag(_rest_flag())
            PuzzleState.mark_container_searched(puzzle.id)
            Sfx.play("pickup", global_position, -4.0)
            await Dialogue.say(["Encontré: %s." % ", ".join(keys), "Lo demás no me cabe. Primero tengo que hacer espacio."])
        return

    var found: Array[String] = keys
    for index in loaded_items.size():
        var item: ItemData = loaded_items[index]
        var amount: int = amounts[index]
        var left: int = GameState.inventory.add(item, amount)
        if left > 0:
            push_error("Contenedor %s: no cupieron %d de %s" % [puzzle.id, left, item.id])
        found.append(item.display_name + (" ×%d" % amount if amount > 1 else ""))

    GameState.flags.erase(_rest_flag())
    PuzzleState.mark_container_searched(puzzle.id)
    Sfx.play("pickup", global_position, -4.0)
    if found.is_empty():
        await Dialogue.say(["El cajón está vacío."])
    else:
        var lines := PackedStringArray(["Encontré:"])
        for entry: String in found:
            lines.append("— " + entry)
        await Dialogue.say(lines)


func _rest_flag() -> String:
    return "rest_in:" + puzzle.id


## Entrega las llaves del contenedor (una sola vez), las saca de las listas y devuelve sus nombres.
func _give_keys(items: Array[ItemData], amounts: Array[int]) -> Array[String]:
    var names: Array[String] = []
    for index in range(items.size() - 1, -1, -1):
        if items[index].kind != ItemData.Kind.KEY:
            continue
        if not PuzzleState.is_container_searched(puzzle.id):
            GameState.inventory.add(items[index], amounts[index])
            names.push_front(items[index].display_name)
        items.remove_at(index)
        amounts.remove_at(index)
    return names


## ¿Cabe todo el contenido a la vez en la mochila?
func _fits_all(items: Array[ItemData], amounts: Array[int]) -> bool:
    var trial := Inventory.new(GameState.inventory.capacity)
    trial.from_data(GameState.inventory.to_data())
    for index in items.size():
        if trial.add(items[index], amounts[index]) > 0:
            return false
    return true


func _container_lock_id() -> String:
    if not lock_id.is_empty():
        return lock_id
    return puzzle.id if puzzle != null else ""


func _all_key_locks_unlocked(item: ItemData) -> bool:
    if item == null or item.lock_ids.is_empty():
        return true
    for required_lock: String in item.lock_ids:
        if not GameState.has_flag("unlocked:" + required_lock):
            return false
    return true
