extends SkeletonModifier3D
## Ajustes de pose de Skull sobre cualquier clip: se agacha donde el techo es bajo (altillo, puertas), busca a Isabella con la cabeza y
## abre la boca al gritar. Si pega mientras todavía viene avanzando, las piernas siguen dando pasos. Parado, se da vuelta con pasos: cada bota
## queda clavada hasta que le toca (stalker_feet.gd). Cuelga de su esqueleto.

signal stomped

const MAX_YAW := deg_to_rad(48.0)
const MAX_PITCH := deg_to_rad(26.0)
## Lo que baja la cabeza con el torso doblado del todo (m).
const STOOP_ANGLE := deg_to_rad(38.0)
const EASE := 5.0
const LEGS := ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
## Metros que avanza en un ciclo completo de cada clip.
const WALK_METERS := 2.0
const RUN_METERS := 2.97
const FEET := preload("res://actors/enemies/stalker/stalker_feet.gd")
## Movimientos en que está parado: ahí manda dónde quedaron las botas.
const STANDING := ["quieto", "grito"]
## Cuánto le puede faltar a una bota antes de dar el paso (rad y m), dándose vuelta y ya detenido; y con cuánto se da por mudado de lugar.
const STEP_FROM := deg_to_rad(22.0)
const SETTLE_FROM := deg_to_rad(8.0)
const STEP_AWAY := 0.12
const JUMPED := 0.5

## 0 = derecho, 1 = doblado.
var stoop := 0.0
## Punto que mira (INF = al frente).
var gaze := Vector3.INF
## 0..1
var mouth := 0.0
## Metros por segundo que lleva con un clip de parado (el golpe): las piernas caminan a ese ritmo. Negativo: retrocede.
var stride := 0.0
## Falso: una escena lo empuja de un lado a otro sin que se le vean los pies (embistiendo la puerta del vagón).
var on_his_feet := true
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
var _feet := FEET.new()
var _clock := 0.0
var _planted := 0.0   # cuánto mandan las botas clavadas sobre el movimiento
var _last_yaw := 0.0
var _spin := 0.0   # rad/s con que gira el cuerpo
var _left := 0.0   # lo que le falta para quedar mirando adonde quiere (rad)
var _left_at := -1.0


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
    _step_around(skeleton, delta)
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


## Cuánto le falta por girar (rad): así el último paso cae justo donde va a quedar mirando.
func turn_left(radians: float) -> void:
    _left = radians
    _left_at = _clock


## Parado y dándose vuelta: una bota por vez, primero la del lado hacia donde gira.
func _step_around(skeleton: Skeleton3D, delta: float) -> void:
    _clock += delta
    var body := skeleton.global_transform.orthonormalized()
    var yaw := body.basis.get_euler().y
    _spin = lerpf(_spin, angle_difference(_last_yaw, yaw) / maxf(delta, 0.001), 1.0 - exp(-14.0 * delta))
    _last_yaw = yaw
    var on: bool = on_his_feet and _anim.current_animation in STANDING and absf(stride) < 0.1
    if on and not _feet.steps.is_empty() and (_feet.steps[-1][5] as Vector3).distance_to(body.origin) > JUMPED:
        _feet.steps.clear()
        _planted = 0.0
    _planted = move_toward(_planted, 1.0 if on else 0.0, delta * 6.0)
    if _planted <= 0.0:
        _feet.steps.clear()
        return
    if _feet.steps.is_empty():
        for side in 2:
            _feet.add(_clock - 9.0, _clock - 8.0, side, body.origin, yaw, body.origin, yaw)
    if on:
        _next_step(body.origin, yaw)
    _feet.apply(skeleton, body, _clock, _planted)


func _next_step(at: Vector3, yaw: float) -> void:
    var last: Array = _feet.steps[-1]
    if last.size() < 8 and _clock >= last[1]:
        last.append(true)   # ya pisó
        if last[0] > _clock - 5.0:
            stomped.emit()
    if _clock < last[1] + 0.07:
        return
    var left := _left if _clock - _left_at < 0.1 else 0.0
    var turning := absf(_spin) > deg_to_rad(12.0)
    var time := lerpf(0.52, 0.38, clampf((absf(_spin) - deg_to_rad(50.0)) / deg_to_rad(70.0), 0.0, 1.0))
    var ahead := clampf(_spin * (time + 0.2), -absf(left), absf(left)) if turning else 0.0
    var goal := yaw + clampf(ahead, deg_to_rad(-48.0), deg_to_rad(48.0))
    var pick := -1
    var most := STEP_FROM if turning else SETTLE_FROM
    for side: int in ([1, 0] if _spin < 0.0 else [0, 1]):   # a igual distancia, la del lado hacia donde gira
        var foot := _feet.foot(side, _clock)
        if foot.is_empty():
            continue
        var off := absf(angle_difference(foot[1], goal)) + (foot[0] as Vector3).slide(Vector3.UP).distance_to(at.slide(Vector3.UP)) / STEP_AWAY * SETTLE_FROM
        if off > most + 0.001:
            most = off
            pick = side
    if pick < 0 or (not turning and _clock < last[1] + 0.18):
        return
    var from := _feet.foot(pick, _clock)
    _feet.add(_clock, _clock + time, pick, from[0], from[1], at, from[1] + angle_difference(from[1], goal))
    # Basta con lo que está haciendo cada bota y lo último que hizo.
    while _feet.steps.size() > 8:
        _feet.steps.pop_front()


## Gira un hueso alrededor de su propio origen, con el giro dado en el espacio del modelo.
func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
    var index: int = _bones[bone]
    if index < 0:
        return
    var pose := skeleton.get_bone_global_pose(index)
    pose.basis = by * pose.basis
    skeleton.set_bone_global_pose(index, pose)
