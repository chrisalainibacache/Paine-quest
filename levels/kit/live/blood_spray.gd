extends MultiMeshInstance3D
## Salpicadura de un golpe: gotas con caída propia. Depende solo de los segundos desde el golpe (`splash`), igual que el resto de la escena.

const COUNT := 220
@export var drop: Mesh

var _speed: PackedVector3Array = []
var _size: PackedFloat32Array = []


func _ready() -> void:
    var random := RandomNumberGenerator.new()
    random.seed = 11
    for i in COUNT:
        _speed.append(Vector3(random.randfn(-1.5, 1.1), random.randfn(1.7, 0.9), random.randfn(0.0, 1.0)))
        _size.append(random.randf_range(0.002, 0.008) * (1.0 if i % 6 else 1.7))
    var wet := StandardMaterial3D.new()
    wet.albedo_color = Color(0.20, 0.004, 0.004)
    wet.roughness = 0.35
    material_override = wet
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = drop if drop != null else _bead()
    multimesh.instance_count = COUNT
    visible = false


## Una gota redonda, para quien no trae la suya.
func _bead() -> Mesh:
    var bead := SphereMesh.new()
    bead.radius = 1.0
    bead.height = 2.0
    bead.radial_segments = 6
    bead.rings = 3
    return bead


## Como lo piden los planos (live_troupe.gd).
func burst(since: float) -> void:
    splash(since)


func splash(since: float) -> void:
    visible = since > 0.0 and since < 1.2
    if not visible:
        return
    for i in COUNT:
        var at := _speed[i] * since + Vector3(0.0, -4.9 * since * since, 0.0)
        var going := _speed[i] + Vector3(0.0, -9.8 * since, 0.0)
        var turn := Basis(Quaternion(Vector3.UP, going.normalized()))
        multimesh.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(_size[i], _size[i] * (1.0 + going.length() * 1.5), _size[i])), at))
