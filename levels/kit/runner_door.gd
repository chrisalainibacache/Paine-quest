extends RefCounted
## Hoja de puerta que se abre un instante para que salga la gente que huye (dev-7: Arturo «atravesaba la puerta sin abrirla»).
## La hoja es una pieza viva (KitBlock en Interactables, sin colisión): gira sobre su canto hacia la sala y, detrás, un hueco
## oscuro tapa el muro del fondo prerenderizado. Luego se cierra sola y queda como estaba.

const OPEN_ANGLE := 1.6   # rad (~92°)
const OPEN_TIME := 0.25
const HOLD_TIME := 0.7
const CLOSE_TIME := 0.35

var _panel: Node3D
var _rest: Transform3D
var _hinge: Vector3
var _sign := 1.0
var _gap: MeshInstance3D
var _tween: Tween
var opened := false


## `panel`: la hoja (con `size` como KitBlock). `inside`: un punto de la sala (hacia allá se abre).
func _init(panel: Node3D, inside: Vector3) -> void:
    _panel = panel
    _rest = panel.transform
    var size: Vector3 = panel.get("size") if panel.get("size") != null else Vector3(0.06, 2.2, 1.0)
    # Bisagra en un canto vertical del lado largo de la hoja.
    var half := Vector3(0.0, 0.0, -size.z * 0.5) if size.z >= size.x else Vector3(-size.x * 0.5, 0.0, 0.0)
    _hinge = _rest * half
    # Sentido del giro: el canto libre debe ir hacia la sala, no hacia el muro.
    var free_end := _rest * (-half)
    var parent_inside := (panel.get_parent() as Node3D).to_local(inside) if panel.get_parent() is Node3D else inside
    var test := _hinge + Basis(Vector3.UP, 0.5) * (free_end - _hinge)
    _sign = 1.0 if test.distance_to(parent_inside) < free_end.distance_to(parent_inside) else -1.0
    _gap = MeshInstance3D.new()
    _gap.name = "DoorGap"
    var mesh := BoxMesh.new()
    mesh.size = Vector3(size.x * 0.5, size.y, size.z) if size.z >= size.x else Vector3(size.x, size.y, size.z * 0.5)
    _gap.mesh = mesh
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_color = Color(0.015, 0.012, 0.01)
    _gap.material_override = material
    _gap.transform = _rest
    _gap.visible = false
    panel.get_parent().add_child.call_deferred(_gap)


## Abre la hoja, la mantiene y la cierra (todo en ~1,3 s).
func swing() -> void:
    if opened or _panel == null or not is_instance_valid(_panel):
        return
    opened = true
    _gap.visible = true
    _tween = _panel.create_tween()
    _tween.tween_method(_set_angle, 0.0, OPEN_ANGLE, OPEN_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
    _tween.tween_interval(HOLD_TIME)
    _tween.tween_method(_set_angle, OPEN_ANGLE, 0.0, CLOSE_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
    _tween.tween_callback(_closed)


## Ángulo actual de la hoja (0 = cerrada).
func angle() -> float:
    if _panel == null or not is_instance_valid(_panel):
        return 0.0
    return absf(_panel.transform.basis.get_euler().y - _rest.basis.get_euler().y)


func _set_angle(value: float) -> void:
    var turn := Basis(Vector3.UP, value * _sign)
    _panel.transform = Transform3D(turn * _rest.basis, _hinge + turn * (_rest.origin - _hinge))


func _closed() -> void:
    _panel.transform = _rest
    _gap.visible = false
