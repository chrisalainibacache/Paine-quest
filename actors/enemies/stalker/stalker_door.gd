extends Node3D
## La puerta por la que entra Skull: suena detrás (pasos, cadena, golpes), revienta hacia adentro dejando el hueco a oscuras y después se
## cierra sola. Sirve en cualquier sala, tenga la puerta dibujada en el fondo o no: el hueco y la hoja se ponen encima.

const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")
const DEFAULT_SIZE := Vector2(1.25, 2.3)
const OPEN_TIME := 0.16
const CLOSE_AFTER := 2.6
## Hasta dónde se busca el muro detrás del punto de llegada.
const WALL_SEARCH := 1.6
## Lo que sobresalen del muro los barrotes de un portón dibujado.
const BARS := 0.12

## Hacia adentro de la sala (local -Z del marcador de llegada).
var inward := Vector3.FORWARD
var _size := DEFAULT_SIZE
## Piezas de la puerta de la sala (hoja, ventanilla, manija; el marco no): se esconden mientras la hoja está abierta.
var _parts: Array[Node3D] = []
var _stays := false
var _hinge: Node3D
var _gap: MeshInstance3D
var _next_step := 0.0
var _side := 1.0


## Se ubica en el muro que hay detrás del marcador por el que llegó Isabella. Con `size`, tapa un portón de ese tamaño que está dibujado en el
## fondo (la reja del patio): el hueco y la hoja van delante de sus barrotes, y el fondo toma el color del humo (`haze`).
static func at_marker(room: Node3D, marker: Transform3D, size := Vector2.ZERO, haze := Color.BLACK) -> Node3D:
    var door: Node3D = load("res://actors/enemies/stalker/stalker_door.gd").new()
    room.get_node("Interactables").add_child(door)
    var into := -marker.basis.z
    into.y = 0.0
    into = into.normalized()
    var from := marker.origin + Vector3.UP * 1.0
    var query := PhysicsRayQueryParameters3D.create(from, from - into * WALL_SEARCH, 1)
    var hit := room.get_world_3d().direct_space_state.intersect_ray(query)
    var wall: Vector3 = marker.origin - into * 0.9 if hit.is_empty() else (hit.position as Vector3) - Vector3.UP * 1.0
    door.inward = into
    if size == Vector2.ZERO:
        wall = door._match_panel(room, marker.origin, wall)
    else:
        door._size = size
        wall += into * BARS
    door.global_transform = Transform3D(Basis(Vector3.UP.cross(into), Vector3.UP, into), Vector3(wall.x, marker.origin.y - 0.05, wall.z))
    if size == Vector2.ZERO:
        door._build()
    else:
        door._build(haze)
    return door


## Si la sala tiene la puerta como pieza (roomkit door_frame), usa su lugar, su ancho y su material.
func _match_panel(room: Node3D, from: Vector3, wall: Vector3) -> Vector3:
    for panel: Node3D in room.find_children("*Panel", "StaticBody3D", true, false):
        var to := panel.global_position - from
        if absf(to.y - 1.05) > 0.5 or to.dot(inward) > 0.0 or Vector2(to.x, to.z).length() > 2.0 or absf(to.dot(Vector3.UP.cross(inward))) > 0.6:
            continue
        var prefix := String(panel.name).trim_suffix("Panel")
        for node: Node3D in panel.get_parent().get_children():
            var part := String(node.name).trim_prefix(prefix)
            if part != String(node.name) and node.visible and not (part.begins_with("Frame") or part in ["Lintel", "Sill"]):
                _parts.append(node)
        var size: Vector3 = panel.get("size")
        _size = Vector2(maxf(size.x, size.z), size.y)
        return Vector3(panel.global_position.x, wall.y, panel.global_position.z)
    return wall


func _build(depth := Color(0.012, 0.01, 0.009)) -> void:
    var dark := StandardMaterial3D.new()
    dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    dark.albedo_color = depth
    var metal := StandardMaterial3D.new()
    metal.albedo_color = Color(0.2, 0.17, 0.15).lerp(depth, 0.0 if _size == DEFAULT_SIZE else 0.5)
    metal.metallic = 0.4
    metal.roughness = 0.75
    _gap = _panel(Vector3(_size.x, _size.y, 0.02), dark)
    _gap.position = Vector3(0, _size.y * 0.5, 0.06 if _parts.is_empty() else -0.025)
    add_child(_gap)
    _hinge = Node3D.new()
    _hinge.position = Vector3(-_size.x * 0.5, 0, 0.09 if _parts.is_empty() else 0.0)
    add_child(_hinge)
    if _parts.is_empty():
        var leaf := _panel(Vector3(_size.x, _size.y, 0.05), metal)
        leaf.position = Vector3(_size.x * 0.5, _size.y * 0.5, 0)
        _hinge.add_child(leaf)
        for y: float in [0.45, 1.15, 1.85]:
            var rib := _panel(Vector3(_size.x - 0.12, 0.07, 0.03), metal)
            rib.position = Vector3(_size.x * 0.5, y, 0.035)
            _hinge.add_child(rib)
    # La hoja es la misma puerta de la sala (tablero, molduras y manilla) puesta en la bisagra: al cambiar una por otra no se nota.
    for part in _parts:
        var copy := _panel(part.get("size"), part.get("surface"))
        _hinge.add_child(copy)
        copy.global_transform = part.global_transform
    _gap.visible = false
    _hinge.visible = false


## La hoja queda en la bisagra mientras viva la sala (asedio del vagón): es siempre la misma, nada aparece ni desaparece. El hueco se ve de
## verdad, sin el paño negro.
func stay(angle := 0.0) -> void:
    _show_open(true)
    _stays = true
    _gap.visible = false
    open_to(angle)


## Cuánto está abierta (radianes).
func open_to(angle: float) -> void:
    _hinge.rotation.y = -angle


## Un punto de la hoja, esté como esté: `along` desde la bisagra (0 a 1), `height` en metros, `out` hacia adentro de la sala.
func on_leaf(along: float, height: float, out := 0.0) -> Vector3:
    return _hinge.global_transform * Vector3(_size.x * along, height, out)


## Hacia dónde mira la cara de adentro de la hoja.
func leaf_normal() -> Vector3:
    return _hinge.global_basis.z


func _panel(size: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var panel := MeshInstance3D.new()
    panel.mesh = mesh
    panel.material_override = material
    panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return panel


## Punto al otro lado del muro y punto adentro: el recorrido de la entrada.
func entry_points(marker: Vector3) -> Array[Vector3]:
    var base := Vector3(global_position.x, marker.y, global_position.z)
    var inside := marker + inward * 0.25
    return [base - inward * 0.75, inside]


## Mientras viene: pasos que se acercan. `left`: segundos para que llegue a la puerta.
func approach(left: float, delta: float) -> void:
    _next_step -= delta
    if _next_step > 0.0:
        return
    _next_step = 0.42 * (1.0 if _side > 0.0 else 1.12)
    _side = -_side
    var near := clampf(1.0 - left / 6.0, 0.0, 1.0)
    var at := global_position - inward * lerpf(6.0, 1.0, near) + Vector3.UP * 0.3
    Sfx.play("heavy_step", at, lerpf(-9.0, 4.0, near), 0.05, 0.72)
    if _side > 0.0:
        Sfx.play("gate_chain", at, lerpf(-24.0, -8.0, near), 0.1, 1.0)
        if left < 2.6:
            Sfx.play("creature_breath", at + Vector3.UP * 1.6, lerpf(-8.0, 2.0, near), 0.06, 0.85)
    if near > 0.6:
        Input.vibrate_handheld(18)


## Un golpe contra la hoja cerrada.
func bang() -> void:
    Sfx.play("creature_door_smash", global_position + Vector3.UP, 2.0, 0.05, 0.9)
    Sfx.play("impact_metal", global_position + Vector3.UP, 0.0, 0.08, 0.55)
    MOVES.dust(get_parent(), global_position + inward * 0.15 + Vector3.UP * 1.5, 0.5)
    Input.vibrate_handheld(90)


## La hoja cede un poco y vuelve (asedio del vagón, stalker_siege.gd).
func rattle(amount: float) -> void:
    bang()
    _show_open(true)
    var tween := create_tween()
    tween.tween_property(_hinge, "rotation:y", -amount, 0.07).set_ease(Tween.EASE_OUT)
    tween.tween_property(_hinge, "rotation:y", 0.0, 0.28).set_ease(Tween.EASE_IN)
    tween.tween_callback(_show_open.bind(false))


## Se abre del todo o se cierra, y queda así.
func swing(open: bool, seconds: float) -> void:
    _show_open(true)
    var tween := create_tween()
    tween.tween_property(_hinge, "rotation:y", -1.75 if open else 0.0, seconds).set_ease(Tween.EASE_OUT)
    if not open:
        tween.tween_callback(_show_open.bind(false))


## Cede de golpe y queda abierta (hasta swing(false)).
func burst_open() -> void:
    Sfx.play("creature_door_smash", global_position + Vector3.UP, 6.0, 0.02, 0.8)
    MOVES.dust(get_parent(), global_position + inward * 0.4 + Vector3.UP * 0.9, 1.0)
    Input.vibrate_handheld(200)
    swing(true, OPEN_TIME)


func burst() -> void:
    Sfx.play("creature_door_smash", global_position + Vector3.UP, 6.0, 0.02, 0.8)
    Sfx.play("door_metal", global_position + Vector3.UP, 4.0, 0.04, 0.7)
    MOVES.dust(get_parent(), global_position + inward * 0.4 + Vector3.UP * 0.9, 1.4)
    Input.vibrate_handheld(220)
    _show_open(true)
    _hinge.rotation.y = 0.0
    var tween := create_tween()
    tween.tween_property(_hinge, "rotation:y", -1.9, OPEN_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
    tween.tween_interval(CLOSE_AFTER)
    tween.tween_property(_hinge, "rotation:y", 0.0, 0.5).set_ease(Tween.EASE_IN)
    tween.tween_callback(Sfx.play.bind("door_close", global_position + Vector3.UP, -4.0, 0.05, 0.8))
    tween.tween_callback(_show_open.bind(false))
    tween.tween_callback(queue_free)


func _show_open(open: bool) -> void:
    if _stays:
        return
    _gap.visible = open
    _hinge.visible = open
    for part in _parts:
        if is_instance_valid(part):
            part.visible = not open
