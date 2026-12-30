extends SkeletonModifier3D
## Ajustes de pose de Skull sobre cualquier clip: se agacha donde el techo es bajo (altillo, puertas), busca a Isabella con la cabeza y
## abre la boca al gritar. Si pega mientras todavía viene avanzando, las piernas siguen dando pasos. Cuelga de su esqueleto.

const MAX_YAW := deg_to_rad(48.0)
const MAX_PITCH := deg_to_rad(26.0)
## Lo que baja la cabeza con el torso doblado del todo (m).
const STOOP_ANGLE := deg_to_rad(38.0)
const EASE := 5.0
const LEGS := ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
## Metros que avanza en un ciclo completo de cada clip.
const WALK_METERS := 2.0
const RUN_METERS := 2.97

## 0 = derecho, 1 = doblado.
var stoop := 0.0
## Punto que mira (INF = al frente).
var gaze := Vector3.INF
## 0..1
var mouth := 0.0
## Metros por segundo que lleva con un clip de parado (el golpe): las piernas caminan a ese ritmo. Negativo: retrocede.
var stride := 0.0
var _tracks := {}   # hueso -> [giro caminando, giro corriendo]
var _hips := [-1, -1]   # pistas de posición de la cadera
var _clips: Array[Animation] = []
var _anim: AnimationPlayer
var _phase := 0.0
var _walking := 0.0
var _stoop := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _mouth := 0.0
var _bones := {}


func setup(skeleton: Skeleton3D, anim: AnimationPlayer) -> SkeletonModifier3D:
    name = "StalkerPose"
    for bone in ["spine_01", "spine_03", "neck_01", "head", "jaw"]:
        _bones[bone] = skeleton.find_bone(bone)
    _anim = anim
    _clips = [anim.get_animation("andar"), anim.get_animation("correr")]
    for which in 2:
        for i in _clips[which].get_track_count():
            var bone := String(_clips[which].track_get_path(i).get_concatenated_subnames())
            if not bone in LEGS:
                continue
            if _clips[which].track_get_type(i) == Animation.TYPE_ROTATION_3D:
                if not _tracks.has(skeleton.find_bone(bone)):
                    _tracks[skeleton.find_bone(bone)] = [i, i]
                _tracks[skeleton.find_bone(bone)][which] = i
            elif bone == "pelvis" and _clips[which].track_get_type(i) == Animation.TYPE_POSITION_3D:
                _hips[which] = i
    _bones["pelvis"] = skeleton.find_bone("pelvis")
    return self


func _process_modification_with_delta(delta: float) -> void:
    var skeleton := get_skeleton()
    if skeleton == null:
        return
    var k := 1.0 - exp(-EASE * delta)
    _stoop = lerpf(_stoop, stoop, k)
    _mouth = lerpf(_mouth, mouth, 1.0 - exp(-12.0 * delta))
    _step_along(skeleton, delta)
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


## De la cadera para abajo sigue andando, con el paso y el pie en que venía: así pega en carrera sin resbalar.
func _step_along(skeleton: Skeleton3D, delta: float) -> void:
    if _anim.current_animation in ["andar", "correr"]:
        _phase = _anim.current_animation_position / _anim.current_animation_length
        _walking = 1.0
        return
    _walking = move_toward(_walking, clampf(absf(stride) / 0.5, 0.0, 1.0), delta * 5.0)
    if _walking <= 0.0:
        return
    var run := smoothstep(2.3, 2.7, stride)
    _phase = fposmod(_phase + delta * stride / lerpf(WALK_METERS, RUN_METERS, run), 1.0)
    var at := [_phase * _clips[0].length, _phase * _clips[1].length]
    for bone: int in _tracks:
        var goal: Quaternion = _clips[0].rotation_track_interpolate(_tracks[bone][0], at[0]).slerp(_clips[1].rotation_track_interpolate(_tracks[bone][1], at[1]), run)
        skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(goal, _walking))
    if _hips[0] >= 0 and _hips[1] >= 0:
        var hips: Vector3 = _clips[0].position_track_interpolate(_hips[0], at[0]).lerp(_clips[1].position_track_interpolate(_hips[1], at[1]), run)
        skeleton.set_bone_pose_position(_bones.pelvis, skeleton.get_bone_pose_position(_bones.pelvis).lerp(hips, _walking))


## Gira un hueso alrededor de su propio origen, con el giro dado en el espacio del modelo.
func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
    var index: int = _bones[bone]
    if index < 0:
        return
    var pose := skeleton.get_bone_global_pose(index)
    pose.basis = by * pose.basis
    skeleton.set_bone_global_pose(index, pose)
