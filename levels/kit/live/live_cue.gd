class_name LiveCue
extends Node3D
## Parte sola una escena hecha de planos (live_reel.gd) cuando se cumplen sus condiciones, una vez por partida. Es la pieza que las conecta con
## el juego: va en `Interactables` de la sala, sin moverla (la escena trae coordenadas de la sala). Los encuentros con persona usan
## encounter_director.gd, que ya sabe hacer lo mismo; otra pieza puede pedirla con `play()` (el moribundo, la hoja del teniente).

signal finished(completed: bool)

const REEL := preload("res://levels/kit/live/live_reel.gd")
const LOCK := preload("res://levels/kit/encounter/scene_lock.gd")
const POLL := 0.2

## Las pruebas y capturas lo apagan (como SceneLoader.intros_enabled).
static var enabled := true

## Carpeta de data/live/.
@export var id := ""
## Parte cuando existen todas estas banderas…
@export var requires_flags: PackedStringArray = []
## … Isabella lleva este ítem (vacío = no importa) …
@export var requires_item := ""
## … y está en este rectángulo del piso [x0, z0, x1, z1] (vacío = en cualquier parte de la sala).
@export var area: PackedFloat32Array = []
## No parte si existe alguna de estas.
@export var forbid_flags: PackedStringArray = []
## Se marca al terminar. Vacía = «cinematic:<id>».
@export var once_flag := ""
## Otras banderas que quedan puestas al terminar, antes que `once_flag`.
@export var sets_flags: PackedStringArray = []
## Segundos que las condiciones tienen que seguir cumpliéndose.
@export var delay := 0.6
## Solo la pide otra pieza con `play()`.
@export var by_hand := false
## Es la llegada a la sala: la corre SceneLoader antes de mostrarla (y no parte sola).
@export var on_arrival := false
## Con infectados vivos en la sala no parte (falso = no importa: la escena los esconde y los congela).
@export var needs_calm := true

## Lo que queda en la sala después de la escena (el infectado que cayó) y antes no está. `hides`: lo contrario.
@export var reveals: Array[NodePath] = []
@export var hides: Array[NodePath] = []

var scene: Node3D
var _poll := 0.0
var _ready_for := 0.0


func _ready() -> void:
    if once_flag.is_empty():
        once_flag = "cinematic:" + id
    if was_seen() or by_hand or on_arrival:
        set_process(false)
    _change_room()
    if not was_seen() and enabled:
        REEL.preload_async(id)


func was_seen() -> bool:
    return GameState.has_flag(once_flag)


func is_running() -> bool:
    return is_instance_valid(scene) and bool(scene.get("running"))


func _process(delta: float) -> void:
    _poll -= delta
    if _poll > 0.0:
        return
    _poll = POLL
    if was_seen():
        set_process(false)
        return
    _ready_for = _ready_for + POLL if _can_start() else 0.0
    if _ready_for >= delay:
        _ready_for = 0.0
        play()


## Falta verla y están sus banderas.
func is_due() -> bool:
    if not enabled or is_running() or was_seen() or GameState.cooperative:
        return false
    for flag in requires_flags:
        if not GameState.has_flag(flag):
            return false
    for flag in forbid_flags:
        if GameState.has_flag(flag):
            return false
    return true


func _can_start() -> bool:
    var player := get_tree().get_first_node_in_group("player") as Player
    if not is_due() or player == null or not is_free(player):
        return false
    if not requires_item.is_empty() and not GameState.inventory.has_id(requires_item):
        return false
    if area.size() == 4:
        var at := to_local(player.global_position)
        if at.x < area[0] or at.x > area[2] or at.z < area[1] or at.z > area[3]:
            return false
    return not needs_calm or LOCK.living_enemies(get_tree(), _room()) == 0


## Isabella está viva, en pie, con el control y sin nada abierto.
static func is_free(player: Player) -> bool:
    return player.is_alive() and not player.controls_locked and not player.cinematic_immune and not player.is_hurt() and not player.interaction.busy \
            and not SceneLoader.is_busy() and not SceneLoader.is_arriving() and not Dialogue.is_open() and not player.get_tree().paused


## Corre la escena entera. Devuelve si terminó (falso = se cortó: murió o cambió de sala).
func play() -> bool:
    if not enabled or is_running() or not REEL.exists(id):
        return false
    var player := get_tree().get_first_node_in_group("player") as Player
    if player == null:
        return false
    set_process(false)
    Pursuit.hold("escena")   # nadie entra persiguiéndola mientras corre
    scene = REEL.new()
    scene.set("id", id)
    scene.set("on_arrival", on_arrival)
    scene.name = "Planos"
    add_child(scene)
    scene.call("start", player)
    var completed: bool = await scene.finished
    Pursuit.release("escena")
    if not is_inside_tree():
        return false
    scene.queue_free()
    scene = null
    if completed:
        for flag in sets_flags:
            GameState.set_flag(flag)
        GameState.set_flag(once_flag)
        _change_room()
    elif not by_hand and not on_arrival:
        set_process(true)
    finished.emit(completed)
    return completed


func _change_room() -> void:
    for path in reveals:
        (get_node(path) as Node3D).visible = was_seen()
    for path in hides:
        (get_node(path) as Node3D).visible = not was_seen()


func _room() -> Node:
    var node := get_parent()
    while node != null and not node is Room:
        node = node.get_parent()
    return node
