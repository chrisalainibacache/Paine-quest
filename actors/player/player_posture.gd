extends SkeletonModifier3D
## Postura de Isabella según su estado, al estilo de Jill en RE3. Un SkeletonModifier3D hijo del esqueleto (como
## recoil_kick.gd): corre DESPUÉS del AnimationPlayer y suma giros encima del clip, sin clips nuevos.
##  - «Precaución»: se encorva un poco y lleva el brazo izquierdo hacia el costado.
##  - «Peligro»: más encorvada, brazo apretado al estómago y cojera de la pierna derecha: cuando apoya ese pie
##    la cadera baja y el torso se carga hacia la derecha. El pie apoyado se detecta por la altura de los pies
##    del clip, así que sirve con Walk y con Sprint.
##  - Giro rápido: se agacha un poco al pivotar.
## Los brazos se sueltan al apuntar, recargar, en una acción (disparo, golpe) o en la pose armada. Sin efecto en cinemáticas ni muerta.

const BONES := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftUpperArm", "LeftLowerArm"]
enum { HIPS, SPINE, CHEST, NECK, HEAD, L_UPPER_ARM, L_LOWER_ARM }
## Todos los giros se hacen en ejes del modelo (lateral, adelante, vertical), medidos con la pose actual del padre.
## Cabeceo (rad; positivo = torso hacia adelante; en brazos colgando, negativo = mano hacia adelante).
const CAUTION_PITCH := [0.0, 0.07, 0.07, -0.06, -0.03, -0.15, -1.10]
const DANGER_PITCH := [0.0, 0.13, 0.11, -0.10, -0.05, -0.20, -1.35]
## Brazo izquierdo hacia el centro: el brazo se cierra (giro sobre el eje adelante) y el antebrazo cruza el
## estómago (giro sobre el eje vertical). Negativo = hacia adentro (medido con tools/capture_posture.gd).
const CAUTION_ARM_IN := -0.12
const DANGER_ARM_IN := -0.20
const CAUTION_FOREARM_IN := -0.80
const DANGER_FOREARM_IN := -1.10
## Cojera: cuánto baja la cadera (m) y cuánto se carga el torso a la derecha (rad) con el pie derecho apoyado.
const LIMP_DROP := 0.035
const LIMP_ROLL_HIPS := 0.06
const LIMP_ROLL_SPINE := 0.10
## Diferencia de altura entre pies (m) que cuenta como «pie derecho apoyado del todo».
const FOOT_GAP := 0.06
## Giro rápido: se agacha (m) e inclina el torso (rad) a mitad del giro.
const TURN_DROP := 0.03
const TURN_PITCH := 0.08
## Velocidad con que entra y sale cada postura (por segundo).
const BLEND_RATE := 2.5
const ARM_RATE := 8.0
const EPSILON := 0.001

var _player: Player
var _skeleton: Skeleton3D
var _bone := PackedInt32Array()
var _parent := PackedInt32Array()
## Ejes del modelo vistos desde el esqueleto: lateral (cabeceo), adelante (ladeo) y vertical (giro).
var _pitch_axis := Vector3.RIGHT
var _roll_axis := Vector3.BACK
var _yaw_axis := Vector3.UP
var _base: Array[Quaternion] = []
var _written: Array[Quaternion] = []
var _down := Vector3.ZERO   # «hacia abajo» en el marco del esqueleto (por metro)
var _up_skeleton := Vector3.UP
var _hips_base := Vector3.ZERO
var _hips_written := Vector3.ZERO
var _left_foot := -1
var _right_foot := -1
var _caution := 0.0
var _danger := 0.0
var _arms := 0.0
var _limp := 0.0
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
    _pitch_axis = (to_skeleton * Vector3.RIGHT).normalized()
    _roll_axis = (to_skeleton * Vector3.BACK).normalized()   # el modelo mira a +Z
    _yaw_axis = (to_skeleton * Vector3.UP).normalized()
    for bone_name: String in BONES:
        var i := skeleton.find_bone(bone_name)
        _bone.append(i)
        _parent.append(skeleton.get_bone_parent(i) if i >= 0 else -1)
        _base.append(Quaternion.IDENTITY)
        _written.append(Quaternion.IDENTITY)
    var sk_scale := maxf(skeleton.global_transform.basis.get_scale().x, 0.0001)
    _up_skeleton = (to_skeleton * Vector3.UP).normalized()
    _down = -_up_skeleton / sk_scale
    _left_foot = skeleton.find_bone("LeftFoot")
    _right_foot = skeleton.find_bone("RightFoot")
    return self


## Solo procesa huesos cuando hace falta (como recoil_kick.gd): con salud llena y sin giro rápido queda apagado.
func _process(_delta: float) -> void:
    if _player == null:
        return
    var needed: bool = _caution + _danger > EPSILON or _player.quick_turn_progress() >= 0.0 \
            or (_player.is_alive() and not _player.cinematic_immune and _player.get_condition() != "Bien")
    if needed != active:
        set_active(needed)


## Pesos actuales (para pruebas): precaución, peligro, cojera y brazos.
func weights() -> Dictionary:
    return {"caution": _caution, "danger": _danger, "limp": _limp, "arms": _arms}


func _process_modification_with_delta(delta: float) -> void:
    if _player == null:
        return
    var dt := minf(delta, 1.0 / 30.0)
    var alive := _player.is_alive() and not _player.cinematic_immune
    var condition := _player.get_condition() if alive else "Bien"
    _caution = move_toward(_caution, 1.0 if condition == "Precaución" else 0.0, BLEND_RATE * dt)
    _danger = move_toward(_danger, 1.0 if condition == "Peligro" else 0.0, BLEND_RATE * dt)
    # Con el arma en las manos (apuntar, recargar o una acción) el brazo izquierdo sigue al clip.
    var busy: bool = _player.combat.aiming or _player.combat.reloading or _player.is_in_action()
    _arms = move_toward(_arms, 0.0 if busy else 1.0, ARM_RATE * dt)
    var moving: bool = _player.get_speed() > 0.2 and not _player.is_in_action()   # también cojea si camina recargando
    _limp = move_toward(_limp, _danger * (_right_foot_planted() if moving else 0.0), ARM_RATE * dt)
    var turn := _player.quick_turn_progress()
    var turn_w := sin(PI * turn) if turn >= 0.0 else 0.0
    if _caution + _danger + turn_w < EPSILON:
        _stop()
        return
    _dirty = true
    for slot in _bone.size():
        if slot == HIPS:
            continue
        var pitch: float = CAUTION_PITCH[slot] * _caution + DANGER_PITCH[slot] * _danger
        var roll := 0.0
        var yaw := 0.0
        if slot == SPINE:
            pitch += TURN_PITCH * turn_w
            roll = LIMP_ROLL_SPINE * _limp
        if slot == L_UPPER_ARM or slot == L_LOWER_ARM:
            pitch *= _arms
            if slot == L_UPPER_ARM:
                roll = (CAUTION_ARM_IN * _caution + DANGER_ARM_IN * _danger) * _arms
            else:
                yaw = (CAUTION_FOREARM_IN * _caution + DANGER_FOREARM_IN * _danger) * _arms
        _apply(slot, pitch, roll, yaw)
    _apply(HIPS, 0.0, LIMP_ROLL_HIPS * _limp, 0.0)
    _apply_hips_drop(LIMP_DROP * _limp + TURN_DROP * turn_w)


## 0 = pie derecho en el aire, 1 = pie derecho apoyado (el izquierdo más alto).
func _right_foot_planted() -> float:
    if _left_foot < 0 or _right_foot < 0:
        return 0.0
    var left := _skeleton.get_bone_global_pose(_left_foot).origin.dot(_up_skeleton)
    var right := _skeleton.get_bone_global_pose(_right_foot).origin.dot(_up_skeleton)
    var sk_scale := maxf(_skeleton.global_transform.basis.get_scale().x, 0.0001)
    return clampf((left - right) * sk_scale / FOOT_GAP, 0.0, 1.0)


func _apply(slot: int, pitch: float, roll: float, yaw: float) -> void:
    var bone := _bone[slot]
    if bone < 0:
        return
    var current := _skeleton.get_bone_pose_rotation(bone)
    if current != _written[slot]:
        _base[slot] = current   # la animación reescribió el hueso: nueva base
    # Giro en ejes del modelo (marco del esqueleto), pasado al marco actual del padre.
    var turn := Quaternion(_yaw_axis, yaw) * Quaternion(_roll_axis, roll) * Quaternion(_pitch_axis, pitch)
    var parent_q := Quaternion.IDENTITY
    if _parent[slot] >= 0:
        parent_q = _skeleton.get_bone_global_pose(_parent[slot]).basis.orthonormalized().get_rotation_quaternion()
    var out := (parent_q.inverse() * turn * parent_q) * _base[slot]
    _skeleton.set_bone_pose_rotation(bone, out)
    _written[slot] = out


func _apply_hips_drop(meters: float) -> void:
    var bone := _bone[HIPS]
    if bone < 0:
        return
    var pos := _skeleton.get_bone_pose_position(bone)
    if pos != _hips_written:
        _hips_base = pos
    _hips_written = _hips_base + _down * meters
    _skeleton.set_bone_pose_position(bone, _hips_written)


## Sin postura: cada hueso vuelve a lo que dejó la animación.
func _stop() -> void:
    _limp = 0.0
    set_active(false)
    if not _dirty:
        return
    _dirty = false
    for slot in _bone.size():
        var bone := _bone[slot]
        if bone < 0:
            continue
        var current := _skeleton.get_bone_pose_rotation(bone)
        _skeleton.set_bone_pose_rotation(bone, _base[slot] if current == _written[slot] else current)
    if _bone[HIPS] >= 0:
        var pos := _skeleton.get_bone_pose_position(_bone[HIPS])
        _skeleton.set_bone_pose_position(_bone[HIPS], _hips_base if pos == _hips_written else pos)
