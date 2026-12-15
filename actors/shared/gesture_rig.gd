extends SkeletonModifier3D
## Capa de gestos por hueso encima de cualquier animación (Isabella, civiles de encuentro, moribundos). Un SkeletonModifier3D hijo
## del esqueleto: corre DESPUÉS del AnimationPlayer. Mismo método que infected_gait.gd y recoil_kick.gd: por hueso guarda los ejes
## del modelo vistos desde el marco de su padre (`_ax`), detecta cuándo la animación reescribió el hueso (`_base`/`_written`) y
## al apagarse deja cada hueso como lo dejó el clip. Sin asignaciones por cuadro (los gestos se crean al llamar a play()).
##  - Cabeza/cuello/pecho/cadera/hombros: giros relativos a la animación (rad en ejes del modelo).
##  - Brazos: se les pide una DIRECCIÓN en el modelo (brazo y antebrazo) y se gira el hueso por el arco más corto desde la
##    dirección que tiene la animación; sirve igual con un clip de brazos caídos que con otro (los 3 rigs son T-pose).
##  - Mirada: objetivo en el mundo, repartida 20 % pecho / 30 % cuello / 50 % cabeza, con tope ±70° y ±25°.
##  - Vida en reposo (`set_life`): respiración, cambio de peso y micro-mirada.
## Los gestos y sus datos están en gesture_catalog.gd.

const CATALOG := preload("res://actors/shared/gesture_catalog.gd")
const BONES := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm",
    "LeftLowerArm", "RightLowerArm"]
const HANDS := ["LeftHand", "RightHand"]
const COUNT := 11
const LOOK_SHARE := [0.0, 0.0, 0.2, 0.3, 0.5]   # cadera, columna, pecho, cuello, cabeza
const MAX_YAW := deg_to_rad(70.0)
const MAX_PITCH := deg_to_rad(25.0)
const LOOK_RATE := 6.0
const EYE_HEIGHT := 1.55
const BREATH := 0.02
const BREATH_HZ := 0.25
const SHIFT_ROLL := 0.03
const SHIFT_SWAY := 0.02
const MICRO_LOOK := deg_to_rad(4.0)
const MAX_ACTIVE := 8
const EPSILON := 0.0005


class Active:
    var name := ""
    var side := 1
    var def: Dictionary
    var t := 0.0
    var attack := 0.3
    var hold := 0.5
    var release := 0.4

    ## Peso 0..1 del gesto ahora (entra, sostiene, sale). Fuera del tiempo total: -1 (terminó).
    func weight() -> float:
        if t < attack:
            return smoothstep(0.0, attack, t)
        if hold < 0.0 or t < attack + hold:
            return 1.0
        var out := t - attack - hold
        return -1.0 if out >= release else 1.0 - smoothstep(0.0, release, out)


var _model: Node3D
var _skeleton: Skeleton3D
var _bone := PackedInt32Array()
var _child := PackedInt32Array()   # hueso que sigue (antebrazo / mano) para apuntar un brazo
var _child_dir := PackedVector3Array()   # dirección del hijo en el marco del hueso
var _ax := PackedVector3Array()   # 3 ejes del modelo por hueso, en el marco de su padre en reposo
var _base: Array[Quaternion] = []
var _written: Array[Quaternion] = []
var _chain: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]   # de la raíz al hombro de cada lado
var _to_skeleton := Quaternion.IDENTITY
var _off := PackedFloat32Array()   # cabeceo, guiñada, ladeo por hueso
var _arm_w := PackedFloat32Array([0.0, 0.0])
var _arm_dir := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])   # [lado*2 + (0 brazo, 1 antebrazo)]
var _active: Array[Active] = []
var _model_base := Vector3.ZERO
var _t := 0.0
var _phase := 0.0
var _life := false
var _look_node: Node3D
var _look_point := Vector3.ZERO
var _has_look := false
var _look_yaw := 0.0
var _look_pitch := 0.0
var _micro_left := 0.0
var _micro_yaw := 0.0
var _micro_pitch := 0.0
var _rng := RandomNumberGenerator.new()
var _dirty := false


## `model`: el nodo que gira con el personaje (su +Z es el frente). `seed_value` desfasa la respiración de cada personaje.
func setup(model: Node3D, skeleton: Skeleton3D, seed_value: int = 0) -> Node:
    _model = model
    _skeleton = skeleton
    _rng.seed = seed_value + 7
    _phase = _rng.randf() * TAU
    set_active(false)
    if skeleton == null:
        return self
    _model_base = model.position
    var frame := Basis.IDENTITY   # giro del esqueleto respecto al modelo
    var node: Node3D = skeleton
    while node != null and node != model:
        frame = node.transform.basis.orthonormalized() * frame
        node = node.get_parent() as Node3D
    _to_skeleton = frame.get_rotation_quaternion().inverse()
    _off.resize(COUNT * 3)
    for slot in COUNT:
        var i := skeleton.find_bone(BONES[slot])
        _bone.append(i)
        var parent_q := Quaternion.IDENTITY
        if i >= 0 and skeleton.get_bone_parent(i) >= 0:
            parent_q = skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized().get_rotation_quaternion()
        var inverse := parent_q.inverse() * _to_skeleton
        _ax.append((inverse * Vector3.RIGHT).normalized())
        _ax.append((inverse * Vector3.UP).normalized())
        _ax.append((inverse * Vector3.BACK).normalized())
        _base.append(Quaternion.IDENTITY)
        _written.append(Quaternion.IDENTITY)
        _child.append(-1)
        _child_dir.append(Vector3.ZERO)
    for side in 2:
        var upper := CATALOG.UPPER_ARM + side
        var lower := CATALOG.LOWER_ARM + side
        _child[upper] = _bone[lower]
        _child[lower] = skeleton.find_bone(HANDS[side])
        for arm in [upper, lower]:
            if _bone[arm] >= 0 and _child[arm] >= 0:
                _child_dir[arm] = skeleton.get_bone_rest(_child[arm]).origin.normalized()
        var shoulder := _bone[CATALOG.SHOULDER + side]
        var chain := PackedInt32Array()
        while shoulder >= 0:
            chain.insert(0, shoulder)
            shoulder = skeleton.get_bone_parent(shoulder)
        _chain[side] = chain
    return self


# --- API ----------------------------------------------------------------------------------------------------------------

## Empieza un gesto del catálogo. `side` = brazo/lado que actúa (0 izquierdo, 1 derecho); `arg` según el gesto (point: dirección en el
## MODELO; count: veces). `hold` (s) cambia el sostén del catálogo (< 0 = hasta stop()). Devuelve false si no existe.
func play(gesture: String, side: int = 1, arg: Variant = null, hold: float = NAN) -> bool:
    var def := CATALOG.build(gesture, side, arg)
    if def.is_empty() or _bone.is_empty():
        return false
    stop(gesture, true)
    if _active.size() >= MAX_ACTIVE:
        _active.remove_at(0)
    var g := Active.new()
    g.name = gesture
    g.side = side
    g.def = def
    var times: Vector3 = def.t
    g.attack = maxf(times.x, 0.01)
    g.hold = times.y if is_nan(hold) else hold
    g.release = maxf(times.z, 0.01)
    _active.append(g)
    set_active(true)
    return true


## Apunta con el brazo hacia un punto del MUNDO (dirección horizontal/vertical desde el hombro del personaje).
func point_at(world_point: Vector3, side: int = 1, hold: float = NAN) -> void:
    var dir := world_to_model(world_point - (_model.global_position + Vector3.UP * 1.4))
    play("point", side, dir, hold)


## Termina un gesto (empieza su salida); con `instant` lo quita sin salida.
func stop(gesture: String, instant: bool = false) -> void:
    for i in range(_active.size() - 1, -1, -1):
        var g := _active[i]
        if g.name != gesture:
            continue
        if instant:
            _active.remove_at(i)
        else:
            g.hold = maxf(g.t - g.attack, 0.0)


func is_playing(gesture: String) -> bool:
    for g in _active:
        if g.name == gesture:
            return true
    return false


func look_at_node(target: Node3D) -> void:
    _look_node = target
    _has_look = target != null
    if _has_look:
        set_active(true)


func look_at_point(world_point: Vector3) -> void:
    _look_node = null
    _look_point = world_point
    _has_look = true
    set_active(true)


func look_clear() -> void:
    _look_node = null
    _has_look = false


func set_life(on: bool) -> void:
    _life = on
    if on:
        set_active(true)


## Quita gestos y mirada y deja los huesos como los dejó la animación.
func disable() -> void:
    _active.clear()
    _has_look = false
    _look_node = null
    _life = false
    _look_yaw = 0.0
    _look_pitch = 0.0
    _restore()
    set_active(false)


## Dirección del mundo -> espacio del modelo (X izquierda, Y arriba, Z frente).
func world_to_model(world_dir: Vector3) -> Vector3:
    return (_model.global_basis.orthonormalized().inverse() * world_dir).normalized()


## Cuánto se está desviando el esqueleto de la animación ahora (suma de giros + peso de brazos; 0 = en reposo). Para pruebas.
func strength() -> float:
    var total := _arm_w[0] + _arm_w[1]
    for v in _off:
        total += absf(v)
    return total


func look_angles() -> Vector2:
    return Vector2(_look_yaw, _look_pitch)


# --- Proceso -------------------------------------------------------------------------------------------------------------

func _process_modification_with_delta(delta: float) -> void:
    if _bone.is_empty() or not is_instance_valid(_model):
        return
    _t += delta
    var dt := minf(delta, 1.0 / 20.0)
    for slot in COUNT:   # 1. cada hueso a lo que dejó la animación
        var bone := _bone[slot]
        if bone < 0:
            continue
        var current := _skeleton.get_bone_pose_rotation(bone)
        if current != _written[slot]:
            _base[slot] = current
        _skeleton.set_bone_pose_rotation(bone, _base[slot])
        _written[slot] = _base[slot]
    _off.fill(0.0)
    _arm_w[0] = 0.0
    _arm_w[1] = 0.0
    for i in 4:
        _arm_dir[i] = Vector3.ZERO
    var step := _gestures(dt)
    _look(dt)
    var sway := 0.0
    if _life:
        sway = _life_motion()
    if _active.is_empty() and not _life and not _has_look and absf(_look_yaw) + absf(_look_pitch) < 0.002:
        _restore()
        set_active(false)
        return
    for slot in CATALOG.UPPER_ARM:   # 2. cadera, columna, cuello, cabeza y hombros
        _apply(slot, _base[slot])
    for side in 2:   # 3. brazos
        _arms(side)
    _dirty = true
    if step != 0.0 or sway != 0.0:   # 4. el cuerpo avanza/retrocede un poco, o se carga sobre una pierna
        _model.position = _model_base + _model.transform.basis * Vector3(sway, 0.0, step)


## Suma el aporte de cada gesto activo; devuelve cuánto avanza el cuerpo (m).
func _gestures(dt: float) -> float:
    var step := 0.0
    for i in range(_active.size() - 1, -1, -1):
        var g := _active[i]
        g.t += dt
        var w := g.weight()
        if w < 0.0:
            _active.remove_at(i)
            continue
        var def := g.def
        var rot: PackedFloat32Array = def.rot
        for k in range(0, rot.size(), 4):
            var base := int(rot[k]) * 3
            _off[base] += rot[k + 1] * w
            _off[base + 1] += rot[k + 2] * w
            _off[base + 2] += rot[k + 3] * w
        var osc: PackedFloat32Array = def.osc
        for k in range(0, osc.size(), 4):
            _off[int(osc[k]) * 3 + int(osc[k + 1])] += osc[k + 2] * w * sin(TAU * osc[k + 3] * g.t)
        for arm: Array in def.arms:
            var side: int = arm[0]
            _arm_w[side] += w
            _arm_dir[side * 2] += (arm[1] as Vector3) * w
            _arm_dir[side * 2 + 1] += (arm[2] as Vector3) * w
        step += float(def.step) * w
    return step


## Mirada: yaw/pitch del objetivo respecto al frente del modelo, suavizado, repartido entre pecho, cuello y cabeza.
func _look(dt: float) -> void:
    var goal_yaw := 0.0
    var goal_pitch := 0.0
    if _has_look:
        var target := _look_point
        if _look_node != null:
            if not is_instance_valid(_look_node):
                _has_look = false
                _look_node = null
            else:
                target = _look_node.global_position + Vector3.UP * 1.4
        var d := world_to_model(target - (_model.global_position + Vector3.UP * EYE_HEIGHT))
        goal_yaw = clampf(atan2(d.x, d.z), -MAX_YAW, MAX_YAW)
        goal_pitch = clampf(atan2(-d.y, Vector2(d.x, d.z).length()), -MAX_PITCH, MAX_PITCH)
    if _life:
        _micro_left -= dt
        if _micro_left <= 0.0:
            _micro_left = _rng.randf_range(1.5, 3.0)
            _micro_yaw = _rng.randf_range(-MICRO_LOOK, MICRO_LOOK)
            _micro_pitch = _rng.randf_range(-MICRO_LOOK, MICRO_LOOK) * 0.5
        goal_yaw += _micro_yaw
        goal_pitch += _micro_pitch
    var k := 1.0 - exp(-LOOK_RATE * dt)
    _look_yaw += (goal_yaw - _look_yaw) * k
    _look_pitch += (goal_pitch - _look_pitch) * k
    for slot in LOOK_SHARE.size():
        _off[slot * 3] += _look_pitch * LOOK_SHARE[slot]
        _off[slot * 3 + 1] += _look_yaw * LOOK_SHARE[slot]


## Respiración y cambio de peso; devuelve el balanceo lateral del cuerpo (m).
func _life_motion() -> float:
    _off[CATALOG.CHEST * 3] += BREATH * sin(TAU * BREATH_HZ * _t + _phase)
    var shift := sin(TAU * _t / 4.3 + _phase)
    _off[CATALOG.HIPS * 3 + 2] += SHIFT_ROLL * shift
    return SHIFT_SWAY * shift


func _offset(slot: int) -> Quaternion:
    var b := slot * 3
    var pitch := _off[b]
    var yaw := _off[b + 1]
    var roll := _off[b + 2]
    var q := Quaternion.IDENTITY
    if absf(pitch) > EPSILON:
        q = Quaternion(_ax[b], pitch)
    if absf(yaw) > EPSILON:
        q = Quaternion(_ax[b + 1], yaw) * q
    if absf(roll) > EPSILON:
        q = Quaternion(_ax[b + 2], roll) * q
    return q


func _apply(slot: int, from: Quaternion) -> Quaternion:
    var bone := _bone[slot]
    if bone < 0:
        return from
    var out := _offset(slot) * from
    _skeleton.set_bone_pose_rotation(bone, out)
    _written[slot] = out
    return out


## Brazo y antebrazo de un lado: apuntan a la dirección pedida con el peso del gesto; el giro extra (oscilaciones) va encima.
func _arms(side: int) -> void:
    var upper := CATALOG.UPPER_ARM + side
    var lower := CATALOG.LOWER_ARM + side
    var w := clampf(_arm_w[side], 0.0, 1.0)
    if w <= 0.001:
        _apply(upper, _base[upper])
        _apply(lower, _base[lower])
        return
    var parent_q := Quaternion.IDENTITY   # giro global del hombro con lo que ya se escribió arriba
    for bone in _chain[side]:
        parent_q = parent_q * _skeleton.get_bone_pose_rotation(bone)
    var upper_out := _apply(upper, _aim(upper, parent_q, _arm_dir[side * 2], w))
    _apply(lower, _aim(lower, parent_q * upper_out, _arm_dir[side * 2 + 1], w))


## Giro de un hueso para que su hijo apunte a `dir_model` (mezclado con `w`), partiendo de la pose de la animación.
func _aim(slot: int, parent_q: Quaternion, dir_model: Vector3, w: float) -> Quaternion:
    var base := _base[slot]
    if _child_dir[slot] == Vector3.ZERO or dir_model.length_squared() < 0.0001:
        return base
    var goal := (_to_skeleton * dir_model).normalized()
    var current := (parent_q * base * _child_dir[slot]).normalized()
    var local := (parent_q.inverse() * Quaternion(current, goal) * parent_q) * base
    return base.slerp(local, w)


## Cada hueso tocado vuelve a lo que dejó la animación, y el cuerpo a su sitio.
func _restore() -> void:
    if not _dirty or _skeleton == null:
        return
    _dirty = false
    for slot in COUNT:
        var bone := _bone[slot]
        if bone >= 0 and _skeleton.get_bone_pose_rotation(bone) == _written[slot]:
            _skeleton.set_bone_pose_rotation(bone, _base[slot])
    if is_instance_valid(_model):
        _model.position = _model_base


func _exit_tree() -> void:
    if _dirty and is_instance_valid(_skeleton):
        _restore()
