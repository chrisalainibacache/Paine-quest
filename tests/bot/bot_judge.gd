extends RefCounted
## Árbitro del jugador automático: mira cada cuadro y cada texto, y anota lo que está mal.
## Mide lógica, no puntería: si a Isabella le queda poca vida la repone y lo cuenta.

const RULES := preload("res://tests/bot/text_rules.gd")
## Segundos sin control, sin mensaje y sin escena que cuentan como juego trabado.
const FROZEN_SECONDS := 30.0
const LOW_HEALTH := 45

var problems: Array[String] = []
var said: PackedStringArray = []   # lo que se fue diciendo, para leerlo si algo falla
var rescues := 0
var hits := 0
var frozen := false
## Skull: golpes que alcanzó a dar, salas en que entró y cuánto lleva en esta.
var skull_hits := 0
var skull_visits := 0
var _skull_frames := 0
var _frozen_frames := 0
var _health := 100
var _hint_key := ""
var once := {}   # frase de una sola vez -> veces que salió


func blame(text: String) -> void:
    if not problems.has(text):
        problems.append(text)
        print("    !! ", text)


func watch(body: RefCounted) -> void:
    var isabella: Player = body.player()
    if isabella == null or body.room() == null:
        _frozen_frames = 0
        return
    _watch_skull(isabella, body)
    if isabella.health < _health:
        hits += 1
    _health = isabella.health
    if isabella.is_alive() and isabella.health < LOW_HEALTH and body.assisted:
        rescues += 1
        isabella.heal(Player.MAX_HEALTH)
        _health = isabella.health
    # Una escena en curso (franjas o video) también quita el control: hold() la marca.
    var waiting: bool = isabella.is_alive() and isabella.controls_locked and not Dialogue.is_open() and not SceneLoader.is_busy() \
            and not isabella.cinematic_immune
    _frozen_frames = _frozen_frames + 1 if waiting else 0
    if _frozen_frames > FROZEN_SECONDS * 60.0:
        frozen = true
        blame("%s: Isabella quedó sin controles %d segundos" % [body.room_name(), int(FROZEN_SECONDS)])
    _check_hint(body)


## Tiene que avisar: nunca entra encima de ella ni pega apenas llega, y no la puede bajar de un golpe si no está en las últimas.
func _watch_skull(isabella: Player, body: RefCounted) -> void:
    var skull: Stalker = body.evade.stalker()
    if skull == null:
        _skull_frames = 0
        return
    if _skull_frames == 0:
        skull_visits += 1
        var gap := skull.global_position.distance_to(isabella.global_position)
        # Si ella se queda pegada a la puerta aunque él la golpee avisando, la hoja la bota sin quitarle vida (pursuit.gd): ahí sí entra cerca.
        if gap < 2.2 and not isabella.is_down():
            blame("%s: Skull aparece a %.1f m de ella" % [body.room_name(), gap])
    _skull_frames += 1
    if isabella.health < _health and isabella.is_down():
        skull_hits += 1
        if _skull_frames < 90:
            blame("%s: Skull pega a los %.1f s de aparecer" % [body.room_name(), _skull_frames / 60.0])


func heard(line: String, body: RefCounted) -> void:
    said.append("%s | %s" % [body.room_name(), line])
    if OS.has_environment("PASOS"):
        print("        «%s»" % line)
    for condition in RULES.broken(line):
        blame("%s: dice «%s» y no calza con %s" % [body.room_name(), line, condition])
    for phrase: String in RULES.ONCE:
        if phrase in line:
            once[phrase] = int(once.get(phrase, 0)) + 1
            if once[phrase] > 1:
                blame("%s: «%s» sale %d veces en la misma partida" % [body.room_name(), phrase, once[phrase]])


## Las pistas de Leo activas tienen que ser verdad, y la que esté mostrando, apuntar a algo que todavía sirva.
func _check_hint(body: RefCounted) -> void:
    if Dialogue.is_speaking() or SceneLoader.is_busy():
        return
    var key := "%s|%d|%d" % [body.room_name(), GameState.flags.size(), GameState.inventory.key_items.size()]
    if key == _hint_key:
        return
    _hint_key = key
    var leo: Node = body.tree.get_first_node_in_group("leo")
    var hint: Node3D = leo.active_hint() if leo != null else null
    if hint == null:
        return
    # Una pista corta delante de otra con explicación dejaba al jugador sin el botón AYUDA.
    var explained: Array = body.tree.get_nodes_in_group("leo_hints").filter(func(h: Node) -> bool: return h.is_active() and not h.was_heard() and h.has_explicit_help())
    if not explained.is_empty() and not leo.has_news():
        blame("%s: el botón AYUDA no sale: la pista %s, sin explicación, tapa a %s" % [body.room_name(), hint.name, explained[0].name])
    for other: Node3D in body.tree.get_nodes_in_group("leo_hints"):
        if not other.is_active():
            continue
        for i in range(1, other.lines.size()):   # la primera línea no se muestra
            for condition in RULES.broken(other.lines[i]):
                blame("%s: la pista %s de Leo («%s») no calza con %s" % [body.room_name(), other.name, other.lines[i].trim_prefix("Leo: "), condition])
    var nearest: Interactable = null
    for node in body.tree.get_nodes_in_group("interactables"):
        var item := node as Interactable
        if item != null and item.global_position.distance_to(hint.global_position) < 0.8 \
                and (nearest == null or item.global_position.distance_to(hint.global_position) < nearest.global_position.distance_to(hint.global_position)):
            nearest = item
    if nearest is SearchContainer and not (nearest as SearchContainer).has_contents():
        blame("%s: la pista %s de Leo apunta a %s, que ya está vacío" % [body.room_name(), hint.name, nearest.name])


# --- Avance ------------------------------------------------------------------------------------------------------------

## Foto de lo que el jugador lleva ganado.
func photo() -> Dictionary:
    var items := {}
    for slot: Dictionary in GameState.inventory.slots:
        if not slot.is_empty():
            var item := slot.item as ItemData
            items[item.id] = int(items.get(item.id, 0)) + int(slot.count)
    for slot: Dictionary in GameState.inventory.key_items:
        items[(slot.item as ItemData).id] = int(slot.count)
    var flags := {}
    for flag: String in GameState.flags:
        flags[flag] = true
    return {"items": items, "documents": GameState.documents.duplicate(), "flags": flags, "room": GameState.room_path,
        "equipped": GameState.equipped.id if GameState.equipped != null else "", "clip": GameState.clip}


## Nada de lo que había en `before` puede faltar ahora.
func nothing_lost(before: Dictionary, when: String) -> void:
    var now := photo()
    for id: String in before.items:
        if int(now.items.get(id, 0)) < int(before.items[id]):
            blame("%s: se perdió %s (%d de %d)" % [when, id, int(before.items[id]) - int(now.items.get(id, 0)), before.items[id]])
    for path: String in before.documents:
        if not now.documents.has(path):
            blame("%s: se perdió la nota %s" % [when, path.get_file()])
    for flag: String in before.flags:
        if not now.flags.has(flag) and flag != "cinematic:intro_pending":
            blame("%s: se olvidó %s" % [when, flag])
    if now.room != before.room:
        blame("%s: estaba en %s y aparece en %s" % [when, str(before.room).get_file(), str(now.room).get_file()])
    if now.equipped != before.equipped or now.clip != before.clip:
        blame("%s: tenía %s con %d balas y quedó con %s y %d" % [when, before.equipped, before.clip, now.equipped, now.clip])
