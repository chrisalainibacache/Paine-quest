extends SkeletonModifier3D
## Cómo toma Isabella cada arma. Los movimientos bajados son de pistola: con una escopeta dejaban las dos manos juntas y nadie
## sujetaba la madera de adelante. Este modificador corre al final (después de postura y culatazo) y, con el arma a la vista:
## - apoya la culata en el hombro derecho (armas con `butt`), con la mano derecha en la empuñadura y el índice en el gatillo;
## - lleva la mano izquierda a `support`: la madera por abajo, una empuñadura parada o el puño de la pistola;
## - al recargar un arma larga, la izquierda va al cinturón y vuelve a la recámara;
## - apunta de verdad: el cañón y la cara van al blanco, esté parado, tendido o arriba, también mientras dispara.
## Los puntos viven en WeaponData, medidos en el espacio de la empuñadura (z hacia el cañón, y hacia arriba).

const PALM_RIGHT := Vector3(-0.010, 0.074, 0.028)   # centro del puño cerrado, en el espacio de la mano (y dedos, z palma)
const PALM_LEFT := {"forend": Vector3(0.008, 0.070, 0.020), "vertical": Vector3(0.010, 0.074, 0.030), "cup": Vector3(0.010, 0.070, 0.034)}
## Cuánto dobla cada articulación (grados): nudillo, media, punta.
const CURL := {"grip": [72.0, 62.0, 34.0], "trigger": [14.0, 40.0, 30.0], "forend": [46.0, 56.0, 36.0], "vertical": [66.0, 60.0, 34.0], "cup": [58.0, 52.0, 30.0]}
const FINGERS: PackedStringArray = ["Index", "Middle", "Ring", "Little"]
const MAX_TOUCH := 0.75   # rad
const BLEND := 9.0   # por segundo
## Con culata, el torso se perfila (grados): el hombro derecho atrás, la cara al frente. Así la izquierda alcanza la madera.
const TWIST := {"Spine": -9.0, "Chest": -12.0, "UpperChest": -12.0, "Neck": 14.0, "Head": 17.0}
const INWARD := 0.10   # el cañón cruza un poco hacia el centro
## Al subir o bajar el arma, qué parte pone la espalda; el resto lo ponen los hombros. Cuello y cabeza siguen la mirada aparte.
const LEAN := {"Spine": 0.10, "Chest": 0.12, "UpperChest": 0.13}
const LEAN_ALL := 0.35
const LOOK := {"Neck": 0.25, "Head": 0.75}
const MAX_PITCH := 0.95   # rad
const MAX_YAW := 0.45     # rad que corrige la muñeca hacia el blanco; más que eso lo gira el cuerpo
const FACE_REST := 0.17   # rad: al apuntar de frente ya mira por la mira, un poco hacia abajo
const FOLLOW := 13.0      # qué tan rápido sigue al blanco (resorte sin rebote)
const POCKET := Vector3(-0.035, -0.015, 0.03)   # hueco del hombro respecto de la articulación: hacia adentro, abajo y adelante
const ROLL := 0.85   # cuánto gira el brazo hacia el plano en que se dobla el codo
const MAX_BEND := 1.05   # rad: más que esto no dobla una muñeca
const BELT := Vector3(0.17, 0.04, 0.10)   # respecto de la cadera

var _player: Player
var _skeleton: Skeleton3D
var _right: Vector3   # ejes de Isabella en el espacio del esqueleto
var _up: Vector3
var _front: Vector3
var _unit := 1.0
var _weight := 0.0
var _reload := 0.0
var _pitch := Vector2.ZERO   # [ángulo del arma sobre la horizontal, velocidad]
var _look := Vector2.ZERO    # [lo que suman cuello y cabeza, velocidad]
var _grip := Vector3.INF     # dónde quedó la empuñadura en el cuadro anterior: desde ahí se mide la altura del blanco
var _sight := 0.0            # cuánto manda el blanco sobre la dirección del cañón
var _ids := {}


## Pone el arma en la mano: el centro de la empuñadura cae en el centro del puño.
static func fit(held: Node3D, weapon: WeaponData) -> void:
    var grip := held.get_node("Grip") as Node3D
    grip.position = PALM_RIGHT - grip.transform.basis * weapon.handle


func setup(player: Player, skeleton: Skeleton3D) -> Node:
    _player = player
    _skeleton = skeleton
    var frame := Basis.IDENTITY   # giro del esqueleto respecto al modelo
    var node: Node3D = skeleton
    while node != null and node != player.model:
        frame = node.transform.basis.orthonormalized() * frame
        node = node.get_parent() as Node3D
    var to_skeleton := frame.inverse()
    _right = to_skeleton * Vector3.LEFT   # el modelo mira a +Z: su derecha es -X
    _up = to_skeleton * Vector3.UP
    _front = to_skeleton * Vector3.BACK
    _unit = 1.0 / maxf(skeleton.global_transform.basis.get_scale().x, 0.0001)
    for i in skeleton.get_bone_count():
        _ids[skeleton.get_bone_name(i)] = i
    set_active(false)
    return self


func _process(_delta: float) -> void:
    if _player != null and (_holding() or _weight > 0.0) != active:
        set_active(not active)


func _holding() -> bool:
    var combat := _player.combat
    return combat.held != null and combat.held.visible and _player.is_alive()


func _process_modification_with_delta(delta: float) -> void:
    var combat := _player.combat
    if not _holding():
        _weight = 0.0
        _reload = 0.0
        _pitch = Vector2.ZERO
        _look = Vector2.ZERO
        _grip = Vector3.INF
        _sight = 0.0
        return
    var weapon := combat.weapon
    if weapon == null:
        return
    # Al subir el arma los brazos ya vienen con el movimiento: se entra casi de inmediato.
    _weight = move_toward(_weight, 1.0, BLEND * minf(delta, 0.05))
    var long := weapon.butt != Vector3.ZERO
    _reload = move_toward(_reload, 1.0 if combat.reloading else 0.0, 5.0 * minf(delta, 0.05))
    var grip := combat.held.get_node("Grip") as Node3D
    var hold := grip.transform   # arma respecto de la mano derecha
    if long:
        for bone: String in TWIST:
            var b := _pose(bone).basis.orthonormalized()
            _turn(bone, Basis(_up.normalized(), deg_to_rad(TWIST[bone]) * _weight) * b)
    _follow_target(minf(delta, 0.05))
    var hand := _pose("RightHand")
    hand.basis = hand.basis.orthonormalized()
    if long:
        hand = _shoulder_hand(hand, hold, weapon)
        _reach("Right", hand, _weight)
    elif _sight > 0.0:   # el movimiento de pistola apunta unos 12 grados hacia un lado: lo endereza la muñeca
        var barrel := hand.basis * hold.basis.orthonormalized().z
        var off := (barrel - _up * barrel.dot(_up)).signed_angle_to(_heading(hand.origin), _up)
        _turn("RightHand", Basis(_up.normalized(), clampf(off, -MAX_YAW, MAX_YAW) * _sight * _weight) * hand.basis)
    hand = _pose("RightHand")
    var gun := Transform3D(hand.basis.orthonormalized() * hold.basis, hand.origin + hand.basis.orthonormalized() * hold.origin * _unit)
    _grip = gun.origin
    var has_trigger := weapon.trigger != Vector3.ZERO
    for finger in FINGERS:
        _curl("Right", finger, CURL["trigger" if finger == "Index" and has_trigger else "grip"], _weight)
    if has_trigger:
        _touch(gun * (weapon.trigger * _unit), _weight)
    var left := _support_hand(gun, weapon)
    var w := _weight
    if combat.reloading or _reload > 0.0:
        if long:
            left = _reload_hand(left, gun, weapon, combat.reload_progress())
        else:
            w *= 1.0 - _reload   # la pistola se recarga con el movimiento de siempre
    _reach("Left", left, w)
    _share("Right")
    _share("Left")
    for finger in FINGERS:
        _curl("Left", finger, CURL[weapon.support_kind], w)
    _thumb(weapon.support_kind, w)


## Sube o baja el arma hacia el blanco. Se inclina un poco la espalda y los dos brazos giran juntos desde los hombros, así las manos no se separan; por eso sirve
## igual al apuntar, al disparar y con el culatazo encima.
func _follow_target(dt: float) -> void:
    var combat := _player.combat
    var at := _target_point()
    var pitch := 0.0
    var look := 0.0
    if at.is_finite():
        pitch = clampf(_height_angle(at - (_grip if _grip.is_finite() else _pose("RightUpperArm").origin)), -MAX_PITCH, MAX_PITCH)
        look = clampf(_height_angle(at - _pose("Head").origin) + FACE_REST - pitch * LEAN_ALL, -0.6, 0.75)
    _pitch = _spring(_pitch, pitch, dt)
    _look = _spring(_look, look, dt)
    _sight = move_toward(_sight, 1.0 if combat.aiming and not combat.reloading else 0.0, 6.0 * dt)
    if is_zero_approx(_pitch.x) and is_zero_approx(_look.x):
        return
    var arms := {}
    for bone: String in ["LeftUpperArm", "RightUpperArm"]:
        arms[bone] = _pose(bone).basis.orthonormalized()
    for bone: String in LEAN:
        _turn(bone, Basis(_right.normalized(), _pitch.x * LEAN[bone] * _weight) * _pose(bone).basis.orthonormalized())
    for bone: String in LOOK:
        _turn(bone, Basis(_right.normalized(), _look.x * LOOK[bone] * _weight) * _pose(bone).basis.orthonormalized())
    # En este esqueleto las clavículas cuelgan del cuello: los brazos se fijan al final, para que la mirada no mueva el arma.
    for bone: String in arms:
        _turn(bone, Basis(_right.normalized(), _pitch.x * _weight) * arms[bone])


## El blanco en el espacio del esqueleto; infinito si no apunta a nadie.
func _target_point() -> Vector3:
    var combat := _player.combat
    if not combat.aiming or combat.reloading or not is_instance_valid(combat.target):
        return Vector3.INF
    return _skeleton.global_transform.affine_inverse() * (combat.target.get_aim_point() as Vector3)


## Hacia dónde queda el blanco en el plano, visto desde `from`; al frente si no hay.
func _heading(from: Vector3) -> Vector3:
    var at := _target_point()
    if not at.is_finite():
        return _front
    var flat := at - from
    flat -= _up * flat.dot(_up)
    return flat.normalized() if flat.length() > 0.2 * _unit and flat.dot(_front) > 0.0 else _front


func _height_angle(to: Vector3) -> float:
    var rise := to.dot(_up)
    return atan2(rise, (to - _up * rise).length())


## Resorte con amortiguación crítica: parte y llega suave, sin pasarse, a cualquier velocidad de cuadros.
static func _spring(now: Vector2, goal: float, dt: float) -> Vector2:
    var x := now.x - goal
    var t := (now.y + FOLLOW * x) * dt
    var decay := exp(-FOLLOW * dt)
    return Vector2(goal + (x + t) * decay, (now.y - FOLLOW * t) * decay)


## Muñeca derecha para que la culata caiga en el hombro; al recargar, el arma baja y levanta el cañón.
func _shoulder_hand(hand: Transform3D, hold: Transform3D, weapon: WeaponData) -> Transform3D:
    var gun := (hand.basis * hold.basis).orthonormalized()
    var pocket := _pose("RightUpperArm").origin + (-_right * -POCKET.x + _up * POCKET.y + _front * POCKET.z) * _unit
    var flat := (_front - _right * INWARD).normalized().slerp(_heading(pocket), _sight)
    var kick := clampf(asin(clampf(gun.z.dot(_up), -1.0, 1.0)) - _pitch.x * _weight, -0.5, 0.5)   # del movimiento queda solo cuánto se levanta
    var rise := _pitch.x * _weight + kick
    var aim := flat * cos(rise) + _up * sin(rise)
    var side := _up.cross(aim).normalized()
    gun = Basis(side, aim.cross(side), aim)
    if _reload > 0.0:
        var z := (_front + _up * 0.38 - _right * 0.32).normalized()
        var x := _up.cross(z).normalized()
        gun = gun.slerp(Basis(x, z.cross(x), z), smoothstep(0.0, 1.0, _reload))
    pocket -= _up * 0.10 * _unit * smoothstep(0.0, 1.0, _reload)
    var basis := gun * hold.basis.inverse()
    return Transform3D(basis, pocket - (gun * weapon.butt + basis * hold.origin) * _unit)


func _support_hand(gun: Transform3D, weapon: WeaponData) -> Transform3D:
    var b := gun.basis
    var right := -b.x   # el costado derecho del arma
    var fingers: Vector3
    var palm: Vector3
    if weapon.support_kind == "forend":   # por abajo: la palma mira hacia arriba y los dedos cierran por el costado derecho
        fingers = right * 0.80 + b.z * 0.52 + b.y * 0.10
        palm = b.y - right * 0.12
    else:   # parada: la palma mira hacia el arma desde la izquierda y los dedos la rodean por delante
        fingers = b.z - b.y * (0.10 if weapon.support_kind == "vertical" else 0.28)
        palm = right
    var y := fingers.normalized()
    var z := (palm - y * palm.dot(y)).normalized()
    var hand := Basis(y.cross(z), y, z)
    return Transform3D(hand, gun * (weapon.support * _unit) - hand * (PALM_LEFT[weapon.support_kind] * _unit))


## La izquierda suelta la madera, saca munición del cinturón, la mete (dos veces) y vuelve.
func _reload_hand(support: Transform3D, gun: Transform3D, weapon: WeaponData, t: float) -> Transform3D:
    var y := (-_up + _right * 0.45 - _front * 0.1).normalized()
    var z := (_right - y * _right.dot(y)).normalized()
    var belt := Transform3D(Basis(y.cross(z), y, z), _pose("Hips").origin + (-_right * BELT.x + _up * BELT.y + _front * BELT.z) * _unit)
    var port := support
    port.origin = gun * (weapon.port * _unit) - support.basis * (Vector3(0.008, 0.10, 0.02) * _unit)
    var keys := [[0.0, support], [0.16, belt], [0.24, belt], [0.42, port], [0.50, port], [0.62, belt], [0.68, belt], [0.84, port], [0.90, port], [1.0, support]]
    for k in range(1, keys.size()):
        if t <= keys[k][0]:
            return (keys[k - 1][1] as Transform3D).interpolate_with(keys[k][1], smoothstep(keys[k - 1][0], keys[k][0], t))
    return support


## Lleva una mano a su lugar: dobla codo y hombro lo justo. El codo se dobla solo hacia donde puede; el giro que falta lo reparte _share.
func _reach(side: String, target: Transform3D, weight: float) -> void:
    if weight <= 0.001:
        return
    var upper := _pose(side + "UpperArm")
    var lower := _pose(side + "LowerArm")
    var hand := _pose(side + "Hand")
    target = Transform3D(hand.basis.orthonormalized().slerp(target.basis.orthonormalized(), weight), hand.origin.lerp(target.origin, weight))
    var a := upper.origin.distance_to(lower.origin)
    var b := lower.origin.distance_to(hand.origin)
    var to := target.origin - upper.origin
    var d := clampf(to.length(), absf(a - b) + 0.01 * _unit, (a + b) * 0.995)
    var dir := to.normalized()
    var outward := _right if side == "Right" else -_right
    var pole := outward * (0.75 if side == "Right" else 0.35) - _up
    pole = (pole - dir * pole.dot(dir)).normalized()
    var along := (a * a + d * d - b * b) / (2.0 * d)
    var elbow := upper.origin + dir * along + pole * sqrt(maxf(a * a - along * along, 0.0))
    var wrist := upper.origin + dir * d
    _point(side + "UpperArm", upper.basis, elbow - upper.origin)
    # El brazo gira sobre sí mismo hacia el plano en que se dobla el codo; no del todo, para no achicar el hombro.
    var arm := _pose(side + "UpperArm").basis.orthonormalized()
    var hinge := arm * (_skeleton.get_bone_global_rest(_ids[side + "UpperArm"]).basis.orthonormalized().inverse() * (_up if side == "Right" else -_up))
    var roll := (hinge - arm.y * hinge.dot(arm.y)).signed_angle_to(pole.cross(dir), arm.y)
    _turn(side + "UpperArm", Basis(arm.y.normalized(), roll * ROLL * weight) * arm)
    _point(side + "LowerArm", _pose(side + "UpperArm").basis.orthonormalized() * _rest(side + "LowerArm"), wrist - elbow)
    var along_arm := (wrist - elbow).normalized()
    var bend := target.basis.y.normalized().angle_to(along_arm)
    if bend > MAX_BEND:
        target.basis = Basis(target.basis.y.cross(along_arm).normalized(), bend - MAX_BEND) * target.basis
    _turn(side + "Hand", target.basis)


## La muñeca de verdad casi no gira sobre sí misma: lo hacen los huesos del antebrazo. Sin huesos de giro en el modelo, la mitad va al codo.
func _share(side: String) -> void:
    var arm := _pose(side + "UpperArm").basis.orthonormalized() * _rest(side + "LowerArm")
    var lower := _pose(side + "LowerArm").basis.orthonormalized()
    var hand := _pose(side + "Hand").basis.orthonormalized()
    var at_wrist := _twist(lower * _rest(side + "Hand"), hand)
    var at_elbow := _twist(arm, lower)
    _turn(side + "LowerArm", Basis(lower.y.normalized(), (at_wrist - at_elbow) * 0.5) * lower)
    _turn(side + "Hand", hand)


## Cuánto gira `b` sobre el largo del hueso respecto de `a`, sin contar lo que se dobla (rad).
static func _twist(a: Basis, b: Basis) -> float:
    var straight := Basis(Quaternion(b.y.normalized(), a.y.normalized())) if b.y.dot(a.y) > -0.99 else Basis.IDENTITY
    return a.x.signed_angle_to(straight * b.x, a.y)


func _rest(bone: String) -> Basis:
    return _skeleton.get_bone_rest(_ids[bone]).basis.orthonormalized()


## Gira un hueso lo mínimo para que apunte (su eje Y) hacia `dir`.
func _point(bone: String, basis: Basis, dir: Vector3) -> void:
    var b := basis.orthonormalized()
    _turn(bone, Basis(Quaternion(b.y.normalized(), dir.normalized())) * b)


func _curl(side: String, finger: String, angles: Array, weight: float) -> void:
    var tip := "Bip01 %s Finger%d2" % [side.left(1), FINGERS.find(finger) + 1]
    var spread := 0.0
    if side == "Left" and finger == "Index":
        spread = -6.0
    for k in 3:
        var name: String = [side + finger + "Proximal", side + finger + "Intermediate", tip if _ids.has(tip) else side + finger + "Distal"][k]
        if not _ids.has(name):
            continue
        var bone: int = _ids[name]
        var bend := deg_to_rad(angles[k])
        var pose: Quaternion
        if name == tip:   # biped: dobla sobre su eje Z
            pose = _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion() * Quaternion(Vector3.BACK, bend)
        else:
            pose = Quaternion(Vector3.BACK, deg_to_rad(spread if k == 0 else 0.0)) * Quaternion(Vector3.RIGHT, bend)
        _skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(pose, weight))


## El índice apunta al gatillo: gira desde el nudillo hasta que la yema llega ahí.
func _touch(target: Vector3, weight: float) -> void:
    var knuckle := _pose("RightIndexProximal")
    var tip := _pose("Bip01 R Finger12" if _ids.has("Bip01 R Finger12") else "RightIndexDistal")
    var end := tip.origin + (tip.basis.x if _ids.has("Bip01 R Finger12") else tip.basis.y).normalized() * 0.014 * _unit
    var turn := Quaternion((end - knuckle.origin).normalized(), (target - knuckle.origin).normalized())
    if turn.get_angle() > MAX_TOUCH:
        turn = Quaternion(turn.get_axis(), MAX_TOUCH)
    _turn("RightIndexProximal", Basis(Quaternion.IDENTITY.slerp(turn, weight)) * knuckle.basis.orthonormalized())


## El pulgar izquierdo se abre para quedar al costado del arma.
func _thumb(kind: String, weight: float) -> void:
    var turn := Vector3(-28.0, 87.0, 28.0 if kind == "forend" else 0.0) * (PI / 180.0)
    var base: int = _ids["LeftThumbMetacarpal"]
    var middle: int = _ids["LeftThumbProximal"]
    _skeleton.set_bone_pose_rotation(base, _skeleton.get_bone_pose_rotation(base).slerp(Quaternion(turn.normalized(), turn.length()), weight))
    _skeleton.set_bone_pose_rotation(middle, _skeleton.get_bone_pose_rotation(middle).slerp(Quaternion.IDENTITY, weight))


func _pose(bone: String) -> Transform3D:
    return _skeleton.get_bone_global_pose(_ids[bone])


func _turn(bone: String, basis: Basis) -> void:
    var i: int = _ids[bone]
    var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.orthonormalized()
    _skeleton.set_bone_pose_rotation(i, (parent.inverse() * basis.orthonormalized()).get_rotation_quaternion())
