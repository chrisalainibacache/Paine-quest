@tool
class_name RailBar
extends Node3D
## Los dos rieles de una vía con su perfil entero (patín, alma y hongo) a lo largo del eje X local, para donde se ven de cerca: en `rail_track.gd`
## solo asoman 4 cm, porque en el patio se camina por encima. Aquí se anda entre ellos. En +X bajan hasta quedar a ras de los del patio.

@export var length := 10.0
@export var height := 0.13
## En cuántos metros baja el riel hasta quedar a ras, y cuántos sigue a ras hasta la punta (+X).
@export var ramp := 2.6
@export var flat := 0.7
## Metros finales (+X) con balasto y durmientes propios: tapan el umbral de la boca del túnel.
@export var bed := 0.0
@export var sleeper_material: Material

const GAUGE := RailTrack.GAUGE
const FLUSH := 0.04
const STEPS := 12

var _built: Array[Node] = []


func _ready() -> void:
    for node in _built:
        node.queue_free()
    _built.clear()
    var rust := StandardMaterial3D.new()
    rust.albedo_color = Color(0.23, 0.165, 0.125)
    rust.metallic = 0.3
    rust.roughness = 0.68
    var worn := StandardMaterial3D.new()   # la banda por donde pasan las ruedas: acero pulido, es lo que brilla con la linterna
    worn.albedo_color = Color(0.62, 0.61, 0.6)
    worn.metallic = 0.85
    worn.roughness = 0.24
    for side: float in [-1.0, 1.0]:
        _add(_bar(_profile(), rust), side)
        _add(_bar(PackedVector2Array([Vector2(0.024, 1.004), Vector2(-0.024, 1.004)]), worn), side)
    if bed > 0.0:
        _box(Vector3(bed, 0.03, GAUGE + 2.2), Vector3(length * 0.5 - bed * 0.5, 0.008, 0.0), RailTrack.BALLAST)
        _box(Vector3(0.24, 0.05, GAUGE + 0.9), Vector3(length * 0.5 - bed * 0.5, 0.008, 0.0), sleeper_material)


## Mitad derecha y mitad izquierda del perfil de un riel: x en metros, y como fracción del alto.
func _profile() -> PackedVector2Array:
    var half := [Vector2(0.066, 0.0), Vector2(0.066, 0.07), Vector2(0.018, 0.2), Vector2(0.010, 0.32), Vector2(0.010, 0.62), Vector2(0.034, 0.72), Vector2(0.035, 0.93), Vector2(0.026, 1.0)]
    var out := PackedVector2Array(half)
    for i in range(half.size() - 1, -1, -1):
        out.append(Vector2(-half[i].x, half[i].y))
    return out


func _bar(profile: PackedVector2Array, material: Material) -> MeshInstance3D:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var cuts := PackedFloat32Array([-length * 0.5])
    for i in STEPS + 1:
        cuts.append(length * 0.5 - flat - ramp + ramp * i / STEPS)
    cuts.append(length * 0.5)
    for k in cuts.size() - 1:
        for i in profile.size() - 1:
            var a := _point(profile[i], cuts[k])
            var b := _point(profile[i + 1], cuts[k])
            var c := _point(profile[i + 1], cuts[k + 1])
            var d := _point(profile[i], cuts[k + 1])
            tool.set_normal((b - a).cross(d - a).normalized())
            for v: Vector3 in [a, d, b, b, d, c]:
                tool.add_vertex(v)
    var bar := MeshInstance3D.new()
    bar.mesh = tool.commit()
    bar.material_override = material
    return bar


func _point(p: Vector2, x: float) -> Vector3:
    return Vector3(x, p.y * lerpf(height, FLUSH, smoothstep(length * 0.5 - flat - ramp, length * 0.5 - flat, x)), p.x)


func _box(size: Vector3, at: Vector3, material: Material) -> void:
    var box := MeshInstance3D.new()
    box.mesh = BoxMesh.new()
    (box.mesh as BoxMesh).size = size
    box.material_override = material
    box.position = at
    add_child(box, false, Node.INTERNAL_MODE_FRONT)
    _built.append(box)


func _add(bar: MeshInstance3D, side: float) -> void:
    bar.position.z = side * GAUGE * 0.5
    add_child(bar, false, Node.INTERNAL_MODE_FRONT)
    _built.append(bar)
