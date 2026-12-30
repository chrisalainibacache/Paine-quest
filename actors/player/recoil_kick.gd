extends SkeletonModifier3D
## Culatazo visible en Isabella. Un SkeletonModifier3D hijo del esqueleto: corre DESPUÉS del AnimationPlayer y le suma un
## giro a cadera, torso, cuello, cabeza, hombros y brazos (el arma sube y el cuerpo se echa hacia atrás). No toca el clip de
## disparo, el movimiento ni la cámara: solo los huesos, y los deja como los dejó la animación al terminar.
##  - kick(strength, time, step) lo llama PlayerCombat en cada bala. Un resorte amortiguado (ζ = 0,85) da el impulso
##    rápido (pico a ~16 % de `time`) y el retorno suave; las ráfagas suman, con tope de 1,6× la fuerza del arma.
##  - `step` (m): la cadera da un paso corto hacia atrás (escopeta).
##  - Sin efecto en cinemáticas (cinematic_immune / controls_locked) ni con Isabella muerta. Sin asignaciones por cuadro.

## Huesos tocados y cabeceo (rad por unidad de fuerza; negativo = hacia atrás/arriba, sobre el eje lateral del modelo).
const BONES := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm"]
const PITCH := [-0.016, -0.033, -0.038, -0.022, -0.038, -0.016, -0.038, -0.047, -0.085]
const HIPS := 0
const DAMPING := 0.85
const CAP_FACTOR := 1.6
const KICK_GAIN := 2.44   # impulso inicial / (fuerza · ω) para que el pico del resorte valga la fuerza
const REST_EPSILON := 0.002

var _player: Player
var _skeleton: Skeleton3D
var _bone := PackedInt32Array()
var _axis := PackedVector3Array()   # eje lateral del modelo visto desde el marco del padre de cada hueso
var _base: Array[Quaternion] = []
var _written: Array[Quaternion] = []
var _hips_back := Vector3.ZERO   # «hacia atrás» de Isabella en el marco del esqueleto (por metro)
var _hips_base := Vector3.ZERO
var _hips_written := Vector3.ZERO
var _x := 0.0   # desplazamiento del resorte (en unidades de fuerza)
var _v := 0.0
var _omega := 30.0
var _cap := 0.0
var _step_per_unit := 0.0
var _dirty := false


func setup(player: Player, skeleton: Skeleton3D) -> Node:
    _player = player
    _skeleton = skeleton
    set_active(false)
    var frame := Basis.IDENTITY   # giro del esqueleto respecto al modelo
    var node: Node3D = skeleton
    while node != null and node != player.model:
        frame = node.transform.basis.orthonormalized() * frame
        node = node.get_parent() as Node3D
    var to_skeleton := frame.get_rotation_quaternion().inverse()
    for bone_name: String in BONES:
        var i := skeleton.find_bone(bone_name)
        _bone.append(i)
        var parent_q := Quaternion.IDENTITY
        if i >= 0 and skeleton.get_bone_parent(i) >= 0:
            parent_q = skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized().get_rotation_quaternion()
        _axis.append((parent_q.inverse() * to_skeleton * Vector3.RIGHT).normalized())
        _base.append(Quaternion.IDENTITY)
        _written.append(Quaternion.IDENTITY)
    var hips_scale := maxf(skeleton.global_transform.basis.get_scale().x, 0.0001)
    _hips_back = (to_skeleton * Vector3.FORWARD).normalized() / hips_scale   # el modelo mira a +Z: atrás es -Z
    return self


## Un disparo: `strength` (WeaponData.recoil), `time` s de retorno, `step` m que da la cadera hacia atrás.
func kick(strength: float, time: float, step: float) -> void:
    if _skeleton == null or strength <= 0.0 or _player == null or not _player.is_alive() \
            or _player.cinematic_immune or _player.controls_locked:
        return
    _omega = 6.5 / maxf(time, 0.05)
    _cap = strength * CAP_FACTOR
    _step_per_unit = step / strength
    _v += strength * _omega * KICK_GAIN
    _dirty = true
    set_active(true)


## Cuánto se está empujando ahora (0 = en reposo), en unidades de fuerza.
func current() -> float:
    return _x


func _process_modification_with_delta(delta: float) -> void:
    if _player == null or not _player.is_alive() or _player.cinematic_immune:
        _stop()
        return
    # Resorte subamortiguado en forma cerrada: igual a cualquier velocidad de cuadros.
    var dt := minf(delta, 1.0 / 30.0)
    var decay := exp(-DAMPING * _omega * dt)
    var wd := _omega * sqrt(1.0 - DAMPING * DAMPING)
    var cs := cos(wd * dt)
    var sn := sin(wd * dt)
    var nx := decay * (_x * cs + (_v + DAMPING * _omega * _x) / wd * sn)
    _v = decay * (_v * cs - (DAMPING * _omega * _v + _omega * _omega * _x) / wd * sn)
    _x = nx
    if _x > _cap:
        _x = _cap
        _v = minf(_v, 0.0)
    if absf(_x) < REST_EPSILON and absf(_v) < 0.02:
        _stop()
        return
    for slot in _bone.size():
        _apply(slot)


func _apply(slot: int) -> void:
    var bone := _bone[slot]
    if bone < 0:
        return
    var current := _skeleton.get_bone_pose_rotation(bone)
    if current != _written[slot]:
        _base[slot] = current   # la animación reescribió el hueso: nueva base
    var out := Quaternion(_axis[slot], PITCH[slot] * _x) * _base[slot]
    _skeleton.set_bone_pose_rotation(bone, out)
    _written[slot] = out
    if slot == HIPS and _step_per_unit > 0.0:
        var pos := _skeleton.get_bone_pose_position(bone)
        if pos != _hips_written:
            _hips_base = pos
        _hips_written = _hips_base + _hips_back * (_step_per_unit * _x)
        _skeleton.set_bone_pose_position(bone, _hips_written)


## Termina el culatazo: cada hueso vuelve a lo que dejó la animación (se reescribe siempre para que el esqueleto se actualice).
func _stop() -> void:
    _x = 0.0
    _v = 0.0
    if _dirty:
        _dirty = false
        for slot in _bone.size():
            var bone := _bone[slot]
            if bone < 0:
                continue
            var current := _skeleton.get_bone_pose_rotation(bone)
            _skeleton.set_bone_pose_rotation(bone, _base[slot] if current == _written[slot] else current)
        if _step_per_unit > 0.0 and _bone[HIPS] >= 0:
            var pos := _skeleton.get_bone_pose_position(_bone[HIPS])
            _skeleton.set_bone_pose_position(_bone[HIPS], _hips_base if pos == _hips_written else pos)
    set_active(false)
