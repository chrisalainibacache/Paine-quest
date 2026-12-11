extends SkeletonModifier3D
## Capa procedural de Leo, encima de la animación: la cola se mece sola (más rápido si está
## alerta), la cabeza mira al infectado más cercano o a Isabella, la cabeza se sacude a veces
## (el modelo no tiene huesos de orejas) y respira despacio cuando está quieta. También dilata
## las pupilas según la luz. Sin asignar memoria por cuadro: solo Quaternion/Vector3 por valor.

const HIPS := 0
const SPINE := 1
const NECK := 2
const HEAD := 3
const TAIL := [10, 11, 12, 13]
const LOOK_YAW_MAX := 1.0
const LOOK_PITCH_MAX := 0.3
const PUPIL_MIN := 0.07
const PUPIL_MAX := 0.42

## Qué mira (posición en el mundo); has_look = false mira al frente.
var look_at_world := Vector3.ZERO
var has_look := false
## Alerta (infectado cerca): cola nerviosa y pupilas grandes.
var alert := false
## 0 = quieta, 1 = corriendo: baja el peso de la mirada y la respiración.
var motion := 0.0
## Quieta (de pie, sentada o echada): respira más hondo.
var resting := false
var eye_material: ShaderMaterial

var _t := randf() * 10.0
var _look_yaw := 0.0
var _look_pitch := 0.0
var _look_weight := 0.0
var _tail_speed := 1.4
var _breath := 0.0
var _twitch := 0.0
var _twitch_timer := 2.0
var _light_timer := 0.0
var _pupil := 0.3
var _pupil_target := 0.3
var _last_pupil_sent := -1.0


func _process_modification_with_delta(delta: float) -> void:
    var sk := get_skeleton()
    if sk == null:
        return
    _t += delta
    var root_q := sk.get_bone_pose_rotation(HIPS)
    _tail(sk, root_q, delta)
    var spine_q := _breathe(sk, root_q, delta)
    _look(sk, spine_q, delta)
    _update_eyes(delta)


## Cola: mecido lateral con fase por hueso; alerta = más rápido y más nervioso.
func _tail(sk: Skeleton3D, parent_q: Quaternion, delta: float) -> void:
    _tail_speed = lerpf(_tail_speed, 5.5 if alert else 1.5, minf(delta * 3.0, 1.0))
    var amplitude := 0.20 if alert else 0.11
    var q := parent_q
    for i in TAIL.size():
        var s := amplitude * sin(_t * _tail_speed - i * 0.8) * (1.0 - 0.5 * motion)
        var lift := 0.04 * sin(_t * _tail_speed * 0.5 + i)
        q = _add(sk, TAIL[i], q, Quaternion(Vector3(0, 0, 1), s) * Quaternion(Vector3(0, 1, 0), lift))


## Respiración lenta (lomo sube y baja unos milímetros). Devuelve la rotación global del lomo.
func _breathe(sk: Skeleton3D, parent_q: Quaternion, delta: float) -> Quaternion:
    var target := 1.0 if resting else 0.35
    _breath = lerpf(_breath, target * (1.0 - motion), minf(delta * 2.0, 1.0))
    var wave := sin(_t * 1.7)
    sk.set_bone_pose_position(HIPS, sk.get_bone_pose_position(HIPS) + Vector3(0, 0, 0.0035 * wave * _breath))
    return _add(sk, SPINE, parent_q, Quaternion(Vector3(0, 1, 0), -0.018 * wave * _breath))


## Cabeza y cuello hacia el objetivo (con límites) y sacudida ocasional de la cabeza.
func _look(sk: Skeleton3D, parent_q: Quaternion, delta: float) -> Quaternion:
    var want_yaw := 0.0
    var want_pitch := 0.0
    if has_look:
        var local := sk.global_transform.affine_inverse() * look_at_world
        var d := local - sk.get_bone_global_rest(HEAD).origin
        want_yaw = clampf(atan2(d.y, d.x), -LOOK_YAW_MAX, LOOK_YAW_MAX)
        want_pitch = clampf(-atan2(d.z, Vector2(d.x, d.y).length()), -LOOK_PITCH_MAX, LOOK_PITCH_MAX)
    var follow := minf(delta * 6.0, 1.0)
    _look_yaw = lerpf(_look_yaw, want_yaw, follow)
    _look_pitch = lerpf(_look_pitch, want_pitch, follow)
    _look_weight = lerpf(_look_weight, (0.25 if motion > 0.7 else 1.0) if has_look else 0.0, minf(delta * 4.0, 1.0))
    _twitch_timer -= delta
    if _twitch_timer <= 0.0:
        _twitch_timer = randf_range(1.5, 5.0)
        _twitch = 1.0
    _twitch = move_toward(_twitch, 0.0, delta * 4.0)
    var yaw := _look_yaw * _look_weight
    var pitch := _look_pitch * _look_weight
    var neck := Quaternion(Vector3(0, 0, 1), yaw * 0.4) * Quaternion(Vector3(0, 1, 0), pitch * 0.4)
    var q := _add(sk, NECK, parent_q, neck)
    var roll := 0.12 * _twitch * sin(_twitch * 16.0)
    var head := Quaternion(Vector3(0, 0, 1), yaw * 0.6) * Quaternion(Vector3(0, 1, 0), pitch * 0.6) * Quaternion(Vector3(1, 0, 0), roll)
    return _add(sk, HEAD, q, head)


## Pupila: se achica con luz, se dilata en la oscuridad y con la alerta.
func _update_eyes(delta: float) -> void:
    if eye_material == null:
        return
    _light_timer -= delta
    if _light_timer <= 0.0:
        _light_timer = 0.5
        _pupil_target = _pupil_for_light(_ambient_level())
    var width := _pupil_target + (0.14 if alert else 0.0)
    _pupil = lerpf(_pupil, width, minf(delta * 2.5, 1.0))
    if absf(_pupil - _last_pupil_sent) > 0.004:
        _last_pupil_sent = _pupil
        eye_material.set_shader_parameter(&"pupil_width", clampf(_pupil, PUPIL_MIN, 0.5))


static func _pupil_for_light(level: float) -> float:
    return lerpf(PUPIL_MAX, PUPIL_MIN, sqrt(clampf(level, 0.0, 1.0)))


## Luz ambiente de la sala (0 = oscuro, 1 = claro), leída del Environment del mundo.
func _ambient_level() -> float:
    var world := get_viewport().world_3d if is_inside_tree() else null
    var env: Environment = world.environment if world else null
    if env == null:
        return 0.5
    return clampf(env.ambient_light_color.get_luminance() * env.ambient_light_energy * 1.6, 0.0, 1.0)


## Aplica una rotación en ejes del esqueleto al hueso y devuelve su rotación global.
static func _add(sk: Skeleton3D, bone: int, parent_q: Quaternion, d: Quaternion) -> Quaternion:
    var local := (parent_q.inverse() * d * parent_q) * sk.get_bone_pose_rotation(bone)
    sk.set_bone_pose_rotation(bone, local)
    return parent_q * local
