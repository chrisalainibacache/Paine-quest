class_name GameState
extends RefCounted
## Progreso de la partida: mochila, notas leídas, banderas (ítems recogidos,
## infectados muertos, puertas abiertas), salud, munición y sala actual.
## Fuente única de verdad: las salas consultan aquí qué ya pasó.
## Todo es estático para poder usarlo desde cualquier script (y desde las
## pruebas headless, que no ven los autoloads al compilar).

const START_ROOM := "res://levels/station/platform.tscn"
const START_SPAWN := "start"
const PISTOL := preload("res://data/items/pistol.tres")
const AMMO_9MM := preload("res://data/items/ammo_9mm.tres")
static var inventory := Inventory.new()
## Baúl común de 24 casillas, compartido por todas las salas seguras.
static var chest := Inventory.new(24)
## Arma equipada (null = sin arma).
static var equipped: ItemData
## Rutas de los DocumentData leídos, en orden.
static var documents: Array[String] = []
## Banderas de progreso: "taken:<sala>:<nodo>", "dead:...", "unlocked:<id>"...
static var flags: Dictionary = {}
## true cuando ya hay una partida en curso (nueva o cargada).
static var started := false
## Solo se activa al iniciar una partida cooperativa; individual permanece falso.
static var cooperative: bool = false
static var health := 100
static var clip := 0
## Balas que quedaron en el cargador de cada arma guardada (id del ítem → balas).
static var clips: Dictionary = {}
static var room_path := START_ROOM
static var spawn_id := START_SPAWN
## Al cargar una partida, Isabella aparece exactamente donde guardó.
static var spawn_transform: Transform3D
static var use_spawn_transform := false
## Segundos jugados (se muestra en la máquina de escribir).
static var play_time := 0.0
## Cambia cuando Isabella recoge, lee, abre o resuelve algo relevante.
static var progress_revision := 0
## Punto de reintento de ESTA partida: inicio, entrada de la última sala o última máquina de escribir.
## Evita que morir cargue un guardado viejo de otra partida.
static var run_checkpoint: Dictionary = {}


static func new_game() -> void:
    inventory.clear()
    chest.clear()
    documents.clear()
    flags.clear()
    health = 100
    room_path = START_ROOM
    spawn_id = START_SPAWN
    use_spawn_transform = false
    play_time = 0.0
    progress_revision = 0
    started = true
    cooperative = false
    # Partida nueva: se mostrará la cinemática de apertura (una sola vez; no al continuar).
    set_flag("cinematic:intro_pending")
    clips.clear()
    # La partida empieza sin armas ni munición; se encuentran durante el recorrido.
    equipped = null
    clip = 0
    mark_checkpoint()


## Asegura la pistola equipada y balas extra (pruebas y capturas).
static func give_pistol(ammo: int = 20) -> void:
    if not inventory.has_id(PISTOL.id):
        inventory.add(PISTOL)
    inventory.add(AMMO_9MM, ammo)
    equip(PISTOL)
    clip = PISTOL.weapon.clip_size
    set_flag("found:pistol")


## Cambia el arma equipada guardando las balas que quedaron en el cargador.
static func equip(item: ItemData) -> void:
    if equipped and equipped != item:
        clips[equipped.id] = clip
    equipped = item
    if item and item.weapon:
        clip = int(clips.get(item.id, item.weapon.clip_size))


static func set_flag(flag: String, value: Variant = true) -> void:
    var previous: Variant = flags.get(flag, null)
    flags[flag] = value
    if previous != value and _is_progress_flag(flag):
        register_progress()


static func register_progress() -> void:
    progress_revision += 1


static func _is_progress_flag(flag: String) -> bool:
    for prefix: String in ["left:", "read:", "found:", "unlocked:", "puzzle:",
            "dead:", "visited:", "one_way_open:", "chapter_done:"]:
        if flag.begins_with(prefix):
            return true
    return false


static func has_flag(flag: String) -> bool:
    return flags.has(flag)


static func get_flag(flag: String, default: Variant = null) -> Variant:
    return flags.get(flag, default)


## Identificador estable de un nodo dentro de su sala (para banderas).
static func node_key(node: Node) -> String:
    var room: Node = node
    while room and not room is Room:
        room = room.get_parent()
    if room == null:
        return str(node.get_path())
    return "%s:%s" % [room.scene_file_path.get_file().get_basename(), room.get_path_to(node)]


static func add_document(document: DocumentData) -> bool:
    if documents.has(document.resource_path):
        return false
    documents.append(document.resource_path)
    # Bandera "read:<id>" (las pistas de Leo la usan para saber qué ya se leyó).
    set_flag("read:" + document.id)
    return true


## Fija el estado actual como punto de reintento al morir.
static func mark_checkpoint() -> void:
    run_checkpoint = to_data()


## Vuelve al punto de reintento. Falso si no hay ninguno.
static func restore_checkpoint() -> bool:
    if run_checkpoint.is_empty():
        return false
    # Lo ya visto completo (apertura, cinemáticas, intros, escenas con personas) no se repite al reintentar:
    # el video de apertura dejaba la pantalla negra y los controles bloqueados ~10 s, y el de Arturo dura otros 10.
    var seen: Array[String] = []
    for flag: String in flags:
        if flag != "cinematic:intro_pending" and (flag.begins_with("cinematic:") or flag.begins_with("intro:") or flag.begins_with("met:")):
            seen.append(flag)
    from_data(run_checkpoint)
    flags.erase("cinematic:intro_pending")
    for flag in seen:
        flags[flag] = true
    return true


static func to_data() -> Dictionary:
    return {
        "version": 1,
        "cooperative": cooperative,
        "inventory": inventory.to_data(),
        "chest": chest.to_data(),
        "equipped": equipped.resource_path if equipped else "",
        "documents": documents.duplicate(),
        "flags": flags.duplicate(),
        "health": health,
        "clip": clip,
        "clips": clips.duplicate(),
        "room_path": room_path,
        "spawn_transform": var_to_str(spawn_transform),
        "spawn_id": spawn_id,
        "use_spawn_transform": use_spawn_transform,
        "play_time": play_time,
    }


static func from_data(data: Dictionary) -> void:
    cooperative = bool(data.get("cooperative", false))
    inventory.from_data(data.get("inventory", []))
    chest.from_data(data.get("chest", []))
    var equipped_path: String = data.get("equipped", "")
    equipped = load(equipped_path) as ItemData if ResourceLoader.exists(equipped_path) else null
    documents.clear()
    for path: String in data.get("documents", []):
        documents.append(path)
    flags = (data.get("flags", {}) as Dictionary).duplicate()
    # Partidas de antes del 22-12: la llave del maquinista abría la reja del paso; ahora abre el galpón.
    if flags.has("unlocked:underpass_gate"):
        flags["unlocked:shed_gate"] = true
        flags["one_way_open:underpass_gate"] = true
    progress_revision = 0
    health = int(data.get("health", 100))
    clip = int(data.get("clip", 0))
    clips = (data.get("clips", {}) as Dictionary).duplicate()
    room_path = data.get("room_path", START_ROOM)
    spawn_id = data.get("spawn_id", START_SPAWN)
    spawn_transform = str_to_var(data.get("spawn_transform", "Transform3D()"))
    use_spawn_transform = bool(data.get("use_spawn_transform", true))
    play_time = float(data.get("play_time", 0.0))
    started = true
