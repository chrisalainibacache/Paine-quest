extends RefCounted
## Cabeza del jugador automático: no se sabe el camino. En cada sala mira qué hay, prueba lo que todavía no probó y sale por
## las puertas que quedan. Si ya no le queda nada que cambie algo y el capítulo no terminó, el juego lo dejó pegado.
## `style` lo hace jugar distinto (ver tests/playthrough_test.gd).

const BODY := preload("res://tests/bot/bot_body.gd")
const TRICKS := preload("res://tests/bot/bot_tricks.gd")
## Orden en que le interesan las cosas (menos = antes). `hurried` = el que va corriendo a la salida.
const CURIOUS := {"urgent": -50.0, "typewriter": 4.0, "talk": 8.0, "loot": 10.0, "read": 12.0, "voice": 14.0, "look": 20.0, "code": 30.0, "bar": 40.0, "door": 50.0, "exit": 90.0}
const HURRIED := {"urgent": -50.0, "exit": 0.0, "bar": 20.0, "door": 30.0, "search": 60.0, "loot": 75.0, "pistol": 85.0, "talk": 95.0}

var body: BODY
var judge: RefCounted
var tricks: TRICKS
var style := {}
var order := CURIOUS
var visits := {}   # sala -> veces
var tried := {}   # "sala:objeto" -> estado del mundo en que se probó
var pending := {}   # sala -> {objeto: {kind, target}}
var fails := {}
var _died := false
var _danger := {}   # sala -> veces que un infectado le cortó el paso sin que pudiera pelear


func _init(new_body: BODY, new_judge: RefCounted, new_style: Dictionary) -> void:
    body = new_body
    judge = new_judge
    style = new_style
    order = HURRIED if style.get("hurried", false) else CURIOUS
    body.fights = not style.get("flees", false)
    tricks = TRICKS.new(self)


## Juega hasta que el capítulo termina. Falso si se queda pegado, si el juego se traba o si pasa el límite de minutos.
func play_chapter(minutes: float) -> bool:
    var deadline := body.frames + int(minutes * 3600.0)
    var last_room := ""
    _died = false
    while body.frames < deadline and not judge.frozen:
        if not await body.wait_free(60.0):
            if body.main() == null:
                return true   # pantalla de fin de capítulo
            if body.player() != null and not body.player().is_alive():
                await tricks.retry()
                continue
            judge.blame("%s: pasó un minuto sin poder moverse (%s)" % [body.room_name(), body.why_stuck()])
            return false
        if body.room_name() != last_room:
            last_room = body.room_name()
            await _arrive(last_room)
            continue
        look_around()
        var plan := _choose()
        if plan.is_empty():
            judge.blame("%s: PEGADO, no queda nada por hacer y el capítulo no termina (%s)" % [body.room_name(), state()])
            return false
        await _do(plan)
    if body.main() == null:
        return true
    judge.blame("%s: el capítulo no termina en %d minutos de juego" % [body.room_name(), int(minutes)])
    return false


# --- Mirar y elegir ----------------------------------------------------------------------------------------------------

## Lo que cambia qué se puede hacer (si no cambia, repetir una acción no sirve).
func state() -> String:
    var parts := PackedStringArray()
    for flag: String in GameState.flags:
        for prefix: String in ["unlocked:", "one_way_open:", "found:", "talked:", "train:", "stalker:nudged"]:
            if flag.begins_with(prefix) or flag.ends_with(":code_solved"):
                parts.append(flag)
                break
    for slot: Dictionary in GameState.inventory.key_items:
        parts.append("llave:" + (slot.item as ItemData).id)
    parts.sort()
    return ", ".join(parts)


## Qué clase de cosa es y si todavía le interesa ("" = no).
func _kind(item: Interactable) -> String:
    if item is Door:
        return "door" if not (item as Door).target_room.is_empty() else ""
    if item is Pickup:
        if (item as Pickup).sets_flag == "found:pistol" and style.get("hurried", false):
            return "pistol"
        return "loot" if item.visible else ""
    if item is SearchContainer:
        return ("search" if style.get("hurried", false) else "loot") if (item as SearchContainer).has_contents() else ""
    if item is CodeLock:
        return "code" if GameState.has_flag("read:station_safe_note") and GameState.has_flag("read:ticket_log") else ""
    match item.get_script().resource_path.get_file().get_basename():
        "note":
            return "read" if not GameState.has_flag("read:" + item.document.id) else ""
        "dying_survivor", "take_sheet":   # la hoja de Salinas: esperando los 8 s nunca apretaba el botón y no vio que quitaba los controles (dev-49)
            return "talk"
        "voice_door":
            return "voice" if not GameState.has_flag(item.sets_flag) else ""
        "bar_latch":
            return "bar" if not GameState.has_flag("unlocked:" + item.lock_id) else ""
        "stalker_train":
            return "bar"
        "stalker_siege":   # Skull empujando la puerta: trabarla es lo primero; sacar el fierro después, cuando le toque
            return "urgent" if not GameState.has_flag("train:barred") else "bar"
        "chapter_exit":
            return "exit"
        "typewriter":
            return "typewriter" if style.get("saves", false) else ""
        "examine_spot":
            return "look"
    return ""


func look_around() -> void:
    var here := body.room_name()
    var found := {}
    for node in body.tree.get_nodes_in_group("interactables"):
        var item := node as Interactable
        if item == null or not item.is_inside_tree() or item.is_queued_for_deletion() or not item.can_interact():
            continue
        var kind := _kind(item)
        if order.has(kind):
            found[str(body.room().get_path_to(item))] = {"kind": kind, "target": (item as Door).target_room.get_file().get_basename() if item is Door else ""}
    pending[here] = found


func _choose() -> Dictionary:
    var here := body.room_name()
    var state := state()
    var routes := _routes(here, state)
    var best := {}
    var best_cost := INF
    for place: String in pending:
        if not routes.has(place):
            continue
        for item: String in pending[place]:
            var info: Dictionary = pending[place][item]
            var key := place + ":" + item
            if tried.get(key, "?") == state or int(fails.get(key, 0)) >= 3:
                continue
            if info.kind in ["look", "typewriter"] and tried.has(key):
                continue
            if info.kind == "door" and visits.has(info.target):
                continue   # a las salas conocidas se va solo si allá queda algo
            var cost: float = order[info.kind] + (routes[place] as Array).size() * 4.0 + int(_danger.get(place, 0)) * 60.0
            if place == here:
                cost += minf(body.distance_to(body.room().get_node(item)), 40.0) * 0.05
            if cost < best_cost:
                best_cost = cost
                best = {"room": place, "item": item, "kind": info.kind, "route": routes[place]}
    return best


## Puertas que hay que cruzar para llegar a cada sala conocida, sin las que están cerradas ahora.
func _routes(from: String, state: String) -> Dictionary:
    var out := {from: []}
    var queue: Array[String] = [from]
    while not queue.is_empty():
        var place: String = queue.pop_front()
        for item: String in pending.get(place, {}):
            var info: Dictionary = pending[place][item]
            if info.kind != "door" or out.has(info.target) or not visits.has(info.target) or tried.get(place + ":" + item, "?") == state:
                continue
            out[info.target] = (out[place] as Array) + [item]
            queue.append(info.target)
    return out


# --- Hacer -------------------------------------------------------------------------------------------------------------

func _do(plan: Dictionary) -> void:
    if OS.has_environment("PASOS"):
        print("    %5.1f min  %s: %s %s" % [body.frames / 3600.0, body.room_name(), plan.kind, plan.item if plan.room == body.room_name() else "(va a %s)" % plan.room])
    if plan.room != body.room_name():
        await cross(plan.route[0])
        return
    if plan.kind == "door":
        await cross(plan.item)
        return
    var key: String = plan.room + ":" + plan.item
    var item: Interactable = body.room().get_node_or_null(plan.item)
    if item == null:
        pending[plan.room].erase(plan.item)
        return
    var state := state()
    var promised := _promised(item)
    if style.get("full_bag", false) and not promised.is_empty():
        tricks.fill_bag()
    if not await use(item, plan.kind):
        if body.main() != null and body.room_name() == plan.room:
            failed(key, "no logra usar")
        return
    await body.wait_free()
    if body.main() == null or body.room_name() != plan.room:
        return
    tried[key] = state
    var left := received(plan, promised)
    if not left.is_empty():
        await tricks.again_with_space(plan, left)
    if style.get("runs_and_returns", false) and body.fight.threats(20.0).size() >= 2:
        await tricks.run_and_return()


func use(item: Interactable, kind: String) -> bool:
    var used := await body.use(item)
    if used and kind == "code":
        for i in 30:
            await body.tick()
            var pad := body.tree.root.get_node_or_null("CodeLockPad")
            if pad != null:
                for digit in "0712":
                    (item as CodeLock)._on_pad_button(digit)
                (item as CodeLock)._pad_result.emit((item as CodeLock)._entered_code)
                break
    return used


func failed(key: String, what: String) -> void:
    if body.barred or not body.fight.threats(3.0).is_empty():
        # Un infectado en medio y sin con qué pelear: no es culpa de la sala. Prueba por otro lado y vuelve después.
        var place := key.get_slice(":", 0)
        _danger[place] = int(_danger.get(place, 0)) + 1
        if _danger[place] % 4 == 0:
            tried[key] = state()
        return
    fails[key] = int(fails.get(key, 0)) + 1
    if fails[key] == 3:
        judge.blame("%s: %s en 3 intentos" % [key, what])


## Cruza una puerta. Si no se abre, queda anotada como cerrada hasta que cambie algo.
func cross(item: String) -> void:
    var here := body.room_name()
    var door := body.room().get_node_or_null(item) as Door
    var key := here + ":" + item
    var state := state()
    if door == null or not await body.use(door):
        if body.room_name() == here and body.player() != null and body.player().is_alive():
            failed(key, "no logra llegar a la puerta")
            if int(fails.get(key, 0)) >= 3:
                tried[key] = state
        return
    await body.wait_free()
    if body.main() != null and body.room_name() == here:
        tried[key] = state


## Lo que el objeto promete entregar: {id: cantidad}.
func _promised(item: Interactable) -> Dictionary:
    var out := {}
    if item is Pickup:
        out[(item as Pickup).item.id] = (item as Pickup).count
    elif item is SearchContainer:
        var box := item as SearchContainer
        if PuzzleState.is_container_searched(box.puzzle.id):   # quedó a medias: la llave ya salió
            for i in box.content_item_ids.size():
                if (load("res://data/items/%s.tres" % box.content_item_ids[i]) as ItemData).kind != ItemData.Kind.KEY and box.has_contents():
                    out[box.content_item_ids[i]] = box.counts[i]
            return out
        for i in box.content_item_ids.size():
            out[box.content_item_ids[i]] = int(out.get(box.content_item_ids[i], 0)) + (box.counts[i] if i < box.counts.size() else 1)
    elif item.get("gives_item") is String and not str(item.gives_item).is_empty():
        out[item.gives_item] = item.gives_amount
    return out


## Lo prometido llegó o sigue en su lugar: nada se pierde por la mochila. Devuelve lo que falta por entregar.
func received(plan: Dictionary, promised: Dictionary) -> Dictionary:
    if promised.is_empty():
        return {}
    var now: Dictionary = judge.photo()
    var item: Interactable = body.room().get_node_or_null(plan.item)
    var left := _promised(item) if item != null and item.can_interact() and not _kind(item).is_empty() else {}
    for id: String in promised:
        var got := int(now.items.get(id, 0)) - int(body.at_tap.items.get(id, 0))
        if got + int(left.get(id, 0)) < int(promised[id]):
            judge.blame("%s:%s prometía %d de %s: entregó %d y quedan %d" % [plan.room, plan.item, promised[id], id, got, int(left.get(id, 0))])
    return left if item != null and not _is_locked(item) else {}


static func _is_locked(item: Interactable) -> bool:
    return item is SearchContainer and not (item as SearchContainer).required_flag.is_empty() and not GameState.has_flag((item as SearchContainer).required_flag)


# --- Llegar a una sala ---------------------------------------------------------------------------------------------------

func _arrive(name: String) -> void:
    var first := not visits.has(name)
    visits[name] = int(visits.get(name, 0)) + 1
    if not first:
        await tricks.check_reentry(name)
    if first and style.get("reopens", false):
        await tricks.close_and_reopen("%s: al cerrar la app y volver" % name)
    if first and style.get("dies", false) and not _died and visits.size() == 6:
        _died = true
        await tricks.die()
