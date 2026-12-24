extends RefCounted
## El fierro con que Isabella traba la puerta del vagón: una barra con la punta doblada, tendida a lo largo de X (la punta va en +X).

const LENGTH := 1.42
const RADIUS := 0.017


static func make() -> Node3D:
    var bar := Node3D.new()
    bar.name = "IronBar"
    _piece(bar, Vector3(-LENGTH * 0.5, 0, 0), Vector3(LENGTH * 0.5 - 0.06, 0, 0))
    _piece(bar, Vector3(LENGTH * 0.5 - 0.07, 0, 0), Vector3(LENGTH * 0.5, 0.045, 0))
    _piece(bar, Vector3(LENGTH * 0.5, 0.035, 0), Vector3(LENGTH * 0.5 - 0.02, 0.12, 0))
    _piece(bar, Vector3(LENGTH * 0.5 - 0.015, 0.11, 0), Vector3(LENGTH * 0.5 - 0.11, 0.125, 0))
    return bar


static func _piece(bar: Node3D, from: Vector3, to: Vector3) -> void:
    var tube := CylinderMesh.new()
    tube.top_radius = RADIUS
    tube.bottom_radius = RADIUS
    tube.height = from.distance_to(to)
    tube.radial_segments = 8
    tube.rings = 1
    var piece := MeshInstance3D.new()
    piece.mesh = tube
    piece.material_override = _iron()
    piece.position = (from + to) * 0.5
    piece.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
    bar.add_child(piece)


static func _iron() -> StandardMaterial3D:
    var iron := StandardMaterial3D.new()
    iron.albedo_color = Color(0.5, 0.45, 0.4)
    iron.metallic = 0.55
    iron.roughness = 0.42
    return iron


## Aguanta el golpe: salta en los soportes y vuelve.
static func shake(bar: Node3D, rest: Vector3) -> void:
    var tween := bar.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    tween.tween_property(bar, "global_position", rest + Vector3(0.02, 0.012, 0.0), 0.05)
    tween.tween_property(bar, "global_position", rest, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
