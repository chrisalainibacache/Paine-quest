extends SkeletonModifier3D
## Ajustes de pose de Skull sobre cualquier clip: se agacha donde el techo es bajo (altillo, puertas), busca a Isabella con la cabeza y
## abre la boca al gritar. Cuelga de su esqueleto.

const MAX_YAW := deg_to_rad(48.0)
const MAX_PITCH := deg_to_rad(26.0)
## Lo que baja la cabeza con el torso doblado del todo (m).
const STOOP_ANGLE := deg_to_rad(38.0)
const EASE := 5.0

## 0 = derecho, 1 = doblado.
var stoop := 0.0
## Punto que mira (INF = al frente).
var gaze := Vector3.INF
## 0..1
var mouth := 0.0
var _stoop := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _mouth := 0.0
var _bones := {}


func setup(skeleton: Skeleton3D) -> SkeletonModifier3D:
    name = "StalkerPose"
    for bone in ["spine_01", "spine_03", "neck_01", "head", "jaw"]:
        _bones[bone] = skeleton.find_bone(bone)
    return self


func _process_modification_with_delta(delta: float) -> void:
    var skeleton := get_skeleton()
    if skeleton == null:
        return
    var k := 1.0 - exp(-EASE * delta)
    _stoop = lerpf(_stoop, stoop, k)
    _mouth = lerpf(_mouth, mouth, 1.0 - exp(-12.0 * delta))
    if _stoop > 0.005:
        _turn(skeleton, "spine_01", Basis(Vector3.RIGHT, STOOP_ANGLE * 0.55 * _stoop))
        _turn(skeleton, "spine_03", Basis(Vector3.RIGHT, STOOP_ANGLE * 0.45 * _stoop))
        _turn(skeleton, "neck_01", Basis(Vector3.RIGHT, -STOOP_ANGLE * 0.75 * _stoop))
    var yaw := 0.0
    var pitch := 0.0
    if gaze.is_finite():
        var eye := skeleton.global_transform * skeleton.get_bone_global_pose(_bones.head).origin
        var to := skeleton.global_basis.inverse() * (gaze - eye)
        var flat := Vector2(to.x, to.z).length()
        if flat > 0.4 and to.z > -0.2 * flat:
            yaw = clampf(atan2(to.x, to.z), -MAX_YAW, MAX_YAW)
            pitch = clampf(-atan2(to.y, flat), -MAX_PITCH, MAX_PITCH)
    _yaw = lerpf(_yaw, yaw, k)
    _pitch = lerpf(_pitch, pitch, k)
    if absf(_yaw) + absf(_pitch) > 0.005:
        _turn(skeleton, "neck_01", Basis(Vector3.UP, _yaw * 0.45) * Basis(Vector3.RIGHT, _pitch * 0.4))
        _turn(skeleton, "head", Basis(Vector3.UP, _yaw * 0.55) * Basis(Vector3.RIGHT, _pitch * 0.6))
    if _mouth > 0.01:
        _turn(skeleton, "jaw", Basis(Vector3.RIGHT, deg_to_rad(22.0) * _mouth))


## Gira un hueso alrededor de su propio origen, con el giro dado en el espacio del modelo.
func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
    var index: int = _bones[bone]
    if index < 0:
        return
    var pose := skeleton.get_bone_global_pose(index)
    pose.basis = by * pose.basis
    skeleton.set_bone_global_pose(index, pose)
