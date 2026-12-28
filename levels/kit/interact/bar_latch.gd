class_name BarLatch
extends Interactable
## Retira una barra caída que bloquea un paso; no consume llave.

@export var lock_id: String = "station_latch_removed"
## Sin esta bandera la barra no se mueve y se dicen `blocked_lines` (vacío = sin condición).
@export var requires_flag: String = ""
@export var blocked_lines: PackedStringArray = []
## Pickup que hace de barra (con `held_by`): se lo queda al retirarla, sin tener que encontrarlo.
@export var holds: NodePath
## Desde dónde se mira la barra al usarla (posición en la sala): Isabella y los demás salen del cuadro. Cero = sigue la cámara de la sala.
@export var view_from: Vector3 = Vector3.ZERO
## Tamaño del bulto que cierra el paso mientras la barra está puesta. Sin él ella atravesaba las tablas y, con la barra a la espalda, el
## botón ya no la ofrecía. Cero = no cierra nada.
@export var blocks: Vector3 = Vector3.ZERO
## Lo que se dice al retirarla. Si traía algo y cupo en la mochila: `held_line` mirándolo, lo recoge, y `took_line` en vez de `clear_line`.
@export var clear_line: String = "Aparté la barra caída. El paso entre el pasillo y la bodega queda libre desde ambos lados."
@export var held_line: String = ""
@export var took_line: String = ""

const VIEW_FOV := 50.0
var _wall: StaticBody3D
var _view: Camera3D
var _room_camera: Camera3D
var _out_of_frame: Array[Node3D] = []
var _frozen: Array[Node] = []

func _init() -> void:
    prompt = "RETIRAR BARRA"
    reach = 1.3


func _ready() -> void:
    super()
    if not holds.is_empty() and _held() == null:   # ya se la llevó en otra partida
        prompt = "RETIRAR BARRA"
    if blocks != Vector3.ZERO and can_interact():
        _wall = StaticBody3D.new()
        var shape := CollisionShape3D.new()
        shape.shape = BoxShape3D.new()
        (shape.shape as BoxShape3D).size = blocks
        shape.position.y = blocks.y * 0.5
        _wall.add_child(shape)
        add_child(_wall)


func can_interact() -> bool:
    return not lock_id.strip_edges().is_empty() and not GameState.has_flag("unlocked:" + lock_id)


func nearest_point(to: Vector3) -> Vector3:
    var half := blocks * 0.5
    var local := to_local(to)
    return to_global(Vector3(clampf(local.x, -half.x, half.x), 0.0, clampf(local.z, -half.z, half.z)))


func interact(player: Player) -> void:
    var flag_name: String = "unlocked:" + lock_id
    if GameState.has_flag(flag_name):
        await Dialogue.say(["La barra ya está apartada."])
        return
    await _look_close(player)
    if not requires_flag.is_empty() and not GameState.has_flag(requires_flag):
        await Dialogue.say(Array(blocked_lines))
        _look_back()
        return
    var held := _held()
    var fits := held != null and GameState.inventory.space_for(held.item) > 0
    if held != null:
        await Dialogue.say([held_line])
    if fits:
        await held.interact(player)
    GameState.set_flag(flag_name)
    if _wall != null:
        _wall.queue_free()
    Sfx.play("unlock", global_position, -5.0)
    if _view != null:   # lo que muestra la barra (flag_toggle.gd) la quita al rato: se ve la puerta libre antes de la última línea
        await get_tree().create_timer(0.5).timeout
    await Dialogue.say([took_line if fits else clear_line])
    _look_back()
    if held != null and not fits:   # mochila llena: queda suelto al lado y se elige qué dejar
        held.let_loose()
        await held.interact(player)


func _held() -> Pickup:
    var item := get_node_or_null(holds) as Pickup if not holds.is_empty() else null
    return null if item == null or item.is_queued_for_deletion() else item


func _look_close(player: Player) -> void:
    if view_from == Vector3.ZERO or not SceneLoader.cinematics_enabled:
        return
    var target := _held() as Node3D if _held() != null else self as Node3D
    _out_of_frame.assign(get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("leo") + [player.model])
    _out_of_frame = _out_of_frame.filter(func(node: Node3D) -> bool: return node.visible)
    for node in _out_of_frame:
        node.visible = false
    for enemy in get_tree().get_nodes_in_group("enemies"):   # nadie ataca a quien no se ve
        if enemy.process_mode != Node.PROCESS_MODE_DISABLED:
            enemy.process_mode = Node.PROCESS_MODE_DISABLED
            _frozen.append(enemy)
    _room_camera = get_viewport().get_camera_3d()
    _view = Camera3D.new()
    _view.fov = VIEW_FOV
    get_parent().add_child(_view)
    _view.look_at_from_position(get_parent().to_global(view_from), target.global_position)
    var lamp := OmniLight3D.new()
    lamp.light_color = Color(1.0, 0.86, 0.66)
    lamp.light_energy = 1.1
    lamp.omni_range = 4.0
    _view.add_child(lamp)
    _view.make_current()
    await get_tree().process_frame   # el fondo pintado se entera de la cámara nueva antes de que el mensaje pause el juego
    await get_tree().process_frame


func _look_back() -> void:
    if _view == null:
        return
    for node in _out_of_frame:
        if is_instance_valid(node):
            node.visible = true
    _out_of_frame.clear()
    for enemy in _frozen:
        if is_instance_valid(enemy):
            enemy.process_mode = Node.PROCESS_MODE_INHERIT
    _frozen.clear()
    _view.queue_free()
    _view = null
    if is_instance_valid(_room_camera):
        _room_camera.make_current()
