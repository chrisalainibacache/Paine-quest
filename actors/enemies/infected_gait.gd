extends SkeletonModifier3D
## Andar de zombi (E2, complementa Z2, Z3 y Z4). Un SkeletonModifier3D hijo del esqueleto: corre DESPUÉS del
## AnimationPlayer y le suma un perfil individual de andar sin tocar los clips. Solo mueve cadera, columna, cuello,
## cabeza, hombros, brazos y (arrastre) un muslo y una pantorrilla.
##  - 4 perfiles (PROFILES) con semilla estable `hash(get_path())`: cada infectado tiene perfil, lado, magnitudes,
##    fase y velocidad de clip propios (Z3).
##  - Giro con velocidad angular constante y pausa de 0,2–0,5 s si debe girar más de 60° (Z2): `turn()`.
##  - `arms_down` de infected_steering.gd (E1) mezcla los brazos hacia la pose de brazos caídos del perfil.
##  - Solo anima en IDLE/CHASE/SCREAM/ATTACK; en el resto (muerto, tirado, golpeado, cinemática) se apaga y deja
##    los huesos como estaban. Sin asignaciones por cuadro.

const PROFILES := preload("res://actors/enemies/infected_gait_profiles.gd")
## Huesos tocados (SLOT_*).
const BONES := ["Hips", "Spine", "Chest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm",
    "LeftLowerArm", "RightLowerArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"]
const HIPS := 0
const SPINE := 1
const CHEST := 2
const NECK := 3
const HEAD := 4
const BODY := 0   # índices de peso
const ARMS := 1
const LEGS := 2
const SHOULDER := 5   # +0 izquierdo, +1 derecho (igual en los demás pares)
const UPPER_ARM := 7
const LOWER_ARM := 9
const THIGH := 11
const CALF := 13

const HANG_ANGLE := 1.0   # rad que baja el brazo con hang = 1
const ARM_ADDUCT := 0.25
const FOREARM_BEND := 0.3
const HEAD_NECK_SHARE := 0.6   # del ladeo de la cabeza, parte va al cuello
const SWAY := 0.04   # balanceo lateral del cuerpo (m)
const CLIP_VARIATION := 0.12   # ±12 % de velocidad de clip (Z3)
## Andares capturados de personas (tools/bake_infected_mocap.gd) y cuánto toca cada uno. Los dos últimos cojean: son también los de un herido.
const WALKS: Array[String] = ["Walk_Zombie", "Walk_Drunk", "Walk_HurtLeg", "Walk_Wounded"]
const LIMPS: Array[String] = ["Walk_HurtLeg", "Walk_Wounded"]
const WALK_WEIGHTS: Array[float] = [0.35, 0.2, 0.25, 0.2]
const WALK_FALLBACK := "Zombie_Walk_Fwd"
## Las capturas ya traen el cuerpo entero: el perfil solo le suma un poco de torso y de cabeza, y nada a brazos ni piernas.
const WALK_BODY := 0.5
const BLEND_RATE := 5.0
const TURN_PAUSE_ANGLE := deg_to_rad(60.0)
const PAUSE_MIN := 0.2
const PAUSE_MAX := 0.5
const TURN_DONE := 0.14

var profile := 0   # índice en PROFILES.TABLE
var clip_scale := 1.0   # multiplica la velocidad del clip de caminar
var phase := 0.0   # fase inicial (0..1) en el ciclo del clip
var walk := WALKS[0]
var limp_side := 1.0   # +1 izquierda, −1 derecha
var pause_left := 0.0
var _body: Infected
var _skeleton: Skeleton3D
var _bone := PackedInt32Array()
var _ax := PackedVector3Array()   # 3 ejes del modelo (x, y, z) por hueso, en el marco de su padre
var _base: Array[Quaternion] = []
var _written: Array[Quaternion] = []
var _dirty := false
var _t := 0.0
var _head_side := 1.0
var _mag := 1.0
var _v: Dictionary = {}   # valores del individuo en radianes (PROFILES.values)
var _model_base := Vector3.ZERO
var _w := PackedFloat32Array([0.0, 0.0, 0.0])   # peso actual (suavizado): cuerpo, brazos, piernas
var _goal := PackedFloat32Array([0.0, 0.0, 0.0])
var _turning := false
var _lead := 0.0
var _rng := RandomNumberGenerator.new()


## `skeleton` puede ser null (modelo sin esqueleto): entonces solo sirve para girar. `profiled` = false (jefe): sin perfil.
func setup(body: Infected, skeleton: Skeleton3D, profiled := true) -> Node:
    _body = body
    _rng.seed = _mix(hash(String(body.get_path())))
    _pick_profile()
    _skeleton = skeleton
    set_active(false)
    if skeleton == null or not profiled:
        return self
    _model_base = body.model.position
    _cache_bones(skeleton)
    return self


## Mezcla los bits de la semilla: rutas casi iguales («@CharacterBody3D@40», «…@51») darían sorteos casi iguales.
static func _mix(x: int) -> int:
    x = (x ^ (x >> 30)) * -4658895280553007687
    x = (x ^ (x >> 27)) * -7723592293110705685
    return x ^ (x >> 31)


func _pick_profile() -> void:
    profile = PROFILES.roll(_rng, _body.data.gait_weights)
    clip_scale = 1.0 + _rng.randf_range(-CLIP_VARIATION, CLIP_VARIATION)
    phase = _rng.randf()
    var pick := _rng.randf()
    limp_side = 1.0 if _rng.randf() < 0.5 else -1.0
    _head_side = 1.0 if _rng.randf() < 0.5 else -1.0
    _mag = _rng.randf_range(0.8, 1.2)
    walk = WALKS[0]
    if _body.data.sprint_speed <= 0.0:   # el que se apura no cojea
        for i in WALKS.size():
            pick -= WALK_WEIGHTS[i]
            if pick <= 0.0:
                walk = WALKS[i]
                break
    force_profile(profile)


## Fija un perfil (capturas y pruebas): conserva la semilla, los lados y la magnitud del individuo.
func force_profile(index: int) -> void:
    profile = index
    _v = PROFILES.values(index, _mag, limp_side, _head_side)


## Guarda, por hueso, los ejes del modelo (X lateral, Y arriba, Z al frente) vistos desde el marco de su padre en reposo.
func _cache_bones(skeleton: Skeleton3D) -> void:
    var frame := Basis.IDENTITY   # giro del esqueleto respecto al modelo
    var node: Node3D = skeleton
    while node != null and node != _body.model:
        frame = node.transform.basis.orthonormalized() * frame
        node = node.get_parent() as Node3D
    var to_skeleton := frame.get_rotation_quaternion().inverse()
    for name: String in BONES:
        var i := skeleton.find_bone(name)
        _bone.append(i)
        var parent_q := Quaternion.IDENTITY
        if i >= 0 and skeleton.get_bone_parent(i) >= 0:
            parent_q = skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.orthonormalized().get_rotation_quaternion()
        var inverse := parent_q.inverse() * to_skeleton
        _ax.append((inverse * Vector3.RIGHT).normalized())
        _ax.append((inverse * Vector3.UP).normalized())
        _ax.append((inverse * Vector3.BACK).normalized())
        _base.append(Quaternion.IDENTITY)
        _written.append(Quaternion.IDENTITY)


## Cambio de estado del infectado: cuánto del perfil aplica en cuerpo, brazos y piernas (0..1).
func on_state(state: int) -> void:
    pause_left = 0.0
    _turning = false
    match state:
        Infected.State.IDLE:
            _set_goal(0.7, 0.0, 0.0)
        Infected.State.CHASE:
            _set_goal(WALK_BODY, 0.0, 0.0)
        Infected.State.SCREAM, Infected.State.ATTACK:
            _set_goal(0.4, 0.0, 0.0)
        Infected.State.STAGGER, Infected.State.THROW, Infected.State.CHARGE, Infected.State.FEEDING:
            _set_goal(0.0, 0.0, 0.0)
        _:   # tirado, levantándose, moribundo, muerto: se apaga ya y los huesos quedan como los dejó el clip
            _set_goal(0.0, 0.0, 0.0)
            _w.fill(0.0)
            _restore()
            set_active(false)
            return
    if not _bone.is_empty() and (_goal[BODY] > 0.0 or _w[BODY] > 0.0):
        set_active(true)


func _set_goal(body: float, arms: float, legs: float) -> void:
    _goal[BODY] = body
    _goal[ARMS] = arms
    _goal[LEGS] = legs


func _process_modification_with_delta(delta: float) -> void:
    if _bone.is_empty() or _body == null or not _body.can_process():
        return
    _t += delta
    for i in 3:
        _w[i] = move_toward(_w[i], _goal[i], BLEND_RATE * delta)
    if _w[BODY] <= 0.001 and _goal[BODY] <= 0.0:
        _w[BODY] = 0.0
        _restore()
        set_active(false)
        return
    var cycle := _cycle()
    var w := _w[BODY]
    var limp_extra := 0.05 if _body._hurt.limp else 0.0   # Z13: el herido suma cojera a su perfil
    var step := sin(cycle * 2.0) * _w[LEGS]   # dos pasos por ciclo del clip
    _pose(HIPS, 0.0, 0.0, (_v.hips + limp_extra) * limp_side * (1.0 + 0.6 * step) * w)
    var lean: float = _v.lean + 0.02 * sin(cycle)
    _pose(SPINE, _v.pitch * 0.6 * w, _v.twist * 0.5 * w, lean * 0.6 * w)
    _pose(CHEST, _v.pitch * 0.4 * w, _v.twist * 0.5 * w, _v.lean * 0.4 * w)
    # Cabeza: ladeo fijo, mecido lento y adelanto hacia donde va a girar.
    var roll: float = _v.head_roll + _v.bob * sin(_t * 0.9 + phase * TAU)
    var yaw: float = _v.bob * 0.6 * sin(_t * 0.6 + phase * 5.0) + clampf(_lead, -0.6, 0.6) * 0.7
    _pose(NECK, _v.head_pitch * 0.4 * w, yaw * 0.3 * w, roll * HEAD_NECK_SHARE * w)
    _pose(HEAD, _v.head_pitch * 0.6 * w, yaw * 0.7 * w, roll * (1.0 - HEAD_NECK_SHARE) * w)
    # Hombro caído de un lado (en el izquierdo, un ladeo negativo baja el lado).
    _pose(SHOULDER if _head_side > 0.0 else SHOULDER + 1, 0.0, 0.0, -_head_side * _v.shoulder * w)
    _arms(cycle)
    _legs()
    _sway(cycle)
    _dirty = true


## Brazos: bajan según el perfil y según `arms_down` (guarda contra muros de infected_steering.gd).
func _arms(cycle: float) -> void:
    var down: float = _body._steer.arms_down if _body._steer != null else 0.0
    for side in 2:
        var sign := 1.0 if side == 0 else -1.0
        var hang: float = lerpf(_v.hang_l if side == 0 else _v.hang_r, 1.0, down) * _w[ARMS]
        var swing: float = _v.swing * hang * sin(cycle + (0.0 if side == 0 else PI))
        _pose(UPPER_ARM + side, hang * HANG_ANGLE + swing, 0.0, -sign * ARM_ADDUCT * hang)
        _pose(LOWER_ARM + side, hang * FOREARM_BEND, 0.0, 0.0)


## Pierna arrastrada (perfil Arrastre o herido): el muslo y la pantorrilla del lado cojo pierden parte de su vaivén.
func _legs() -> void:
    var amount: float = clampf((_v.drag + (0.35 if _body._hurt.limp else 0.0)) * _w[LEGS], 0.0, 0.85)
    var side := 0 if limp_side > 0.0 else 1
    for slot: int in [THIGH + side, CALF + side]:
        var bone := _bone[slot]
        if bone < 0:
            continue
        var current := _skeleton.get_bone_pose_rotation(bone)
        if current != _written[slot]:
            _base[slot] = current
        var out := _base[slot].slerp(_skeleton.get_bone_rest(bone).basis.get_rotation_quaternion(), amount)
        _skeleton.set_bone_pose_rotation(bone, out)
        _written[slot] = out


## Balanceo lateral del modelo a la frecuencia del paso.
func _sway(cycle: float) -> void:
    var yaw := _body.model.rotation.y
    var offset: float = SWAY * sin(cycle) * _w[LEGS] * (1.0 + 0.5 * _v.drag)
    _body.model.position.x = _model_base.x + cos(yaw) * offset
    _body.model.position.z = _model_base.z - sin(yaw) * offset


## Fase del ciclo de caminar (0..TAU): sale del clip en marcha; si no, de un reloj lento.
func _cycle() -> float:
    var anim := _body._anim
    if _body.state == Infected.State.CHASE and anim != null and anim.current_animation_length > 0.0:
        return TAU * anim.current_animation_position / anim.current_animation_length
    return _t * 1.6 + phase * TAU


## Suma un giro (cabeceo alrededor de X, guiñada en Y, ladeo en Z, del modelo) a la pose que dejó la animación.
func _pose(slot: int, pitch: float, yaw: float, roll: float) -> void:
    var bone := _bone[slot]
    if bone < 0:
        return
    var current := _skeleton.get_bone_pose_rotation(bone)
    if current != _written[slot]:
        _base[slot] = current   # la animación reescribió el hueso: nueva base
    var offset := Quaternion.IDENTITY
    if pitch != 0.0:
        offset = Quaternion(_ax[slot * 3], pitch)
    if yaw != 0.0:
        offset = Quaternion(_ax[slot * 3 + 1], yaw) * offset
    if roll != 0.0:
        offset = Quaternion(_ax[slot * 3 + 2], roll) * offset
    var out := offset * _base[slot]
    _skeleton.set_bone_pose_rotation(bone, out)
    _written[slot] = out


## Deja cada hueso tocado como lo dejó la animación y el modelo en su sitio.
func _restore() -> void:
    if not _dirty:
        return
    _dirty = false
    for slot in _bone.size():
        if _bone[slot] >= 0 and _skeleton.get_bone_pose_rotation(_bone[slot]) == _written[slot]:
            _skeleton.set_bone_pose_rotation(_bone[slot], _base[slot])
    if _body != null and _body.model != null:
        _body.model.position.x = _model_base.x
        _body.model.position.z = _model_base.z


## Pone el clip recién iniciado en el punto del paso de este individuo.
func start_phase(anim: AnimationPlayer) -> void:
    if anim.current_animation_length > 0.0:
        anim.seek(phase * anim.current_animation_length, true)


## Clip de caminar de este individuo; herido o con un tiro en la pierna, cojea de verdad.
func walk_clip(clips: RefCounted) -> String:
    var wanted := walk
    if _body._hurt.limp and not walk in LIMPS:
        wanted = LIMPS[0 if limp_side > 0.0 else 1]
    return wanted if clips.has_clip(wanted) else WALK_FALLBACK


## ¿Está parado girando? Solo durante la pausa (0,2–0,5 s). Antes también se quedaba quieto mientras le faltaran más de 60°:
## con Isabella moviéndose, un giro de 180° lo dejaba parado ~1,3 s («se paran de la nada», dev-7).
func standing_turn() -> bool:
    return pause_left > 0.0


## Cuánto del avance aplica: 0 en la pausa, TURN_ADVANCE mientras le faltan más de 60° (avanza hacia donde mira, en arco,
## nunca de espaldas a Isabella) y 1 el resto del tiempo.
const TURN_ADVANCE := 0.4

func advance_factor() -> float:
    if pause_left > 0.0:
        return 0.0
    if _turning and absf(_lead) > TURN_PAUSE_ANGLE:
        return TURN_ADVANCE
    return 1.0


## Giro limitado por velocidad angular (Z2): avanza `diff * smooth` rad/s (el suavizado de siempre, `turn_speed`) pero nunca más de `rate`,
## así un giro grande va a velocidad constante y uno chico no se mueve a tirones (audit_chase depende de ese suavizado).
## Con `pausable`, si faltan más de 60° espera 0,2–0,5 s antes de girar (la cabeza se adelanta mientras tanto). Devuelve el nuevo rumbo.
func turn(yaw: float, goal: float, delta: float, rate: float, smooth := 3.0, pausable := false) -> float:
    var diff := angle_difference(yaw, goal)
    _lead = diff
    if pausable and not _turning and absf(diff) > TURN_PAUSE_ANGLE:
        _turning = true
        pause_left = _rng.randf_range(PAUSE_MIN, PAUSE_MAX)
    if pause_left > 0.0:
        pause_left -= delta
        return yaw
    if absf(diff) < TURN_DONE:
        _turning = false
    return yaw + clampf(diff * minf(smooth * delta, 1.0), -rate * delta, rate * delta)
