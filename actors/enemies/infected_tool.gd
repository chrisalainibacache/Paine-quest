extends SkeletonModifier3D
## Herramienta en la mano derecha de un infectado (hacha, tijera de podar; datos en data/enemies/tools/). Corre al final, sobre el movimiento
## capturado: caminando, el brazo cae con el peso y la herramienta cuelga del puño; al golpear manda la captura y, si es de dos manos, la
## izquierda toma el mango. Cierra los dedos alrededor. Si el infectado cae o muere, la suelta y ya no la recoge.

const GRIP := preload("res://actors/enemies/hand_grip.gd")
## Caminando: hacia dónde cae el brazo (derecha, arriba, frente) y cuánto manda eso sobre el vaivén de la captura.
const HANG_UPPER := Vector3(0.36, -1.0, -0.06)
const HANG_LOWER := Vector3(0.16, -1.0, 0.24)
const HANG := 0.82
const TO_STRIKE := 4.5   # por segundo
const TO_HANG := 2.6
const SHRUG := 0.5       # rad que adelanta a lo más el hombro izquierdo para alcanzar el mango
const SIDEWAYS := 0.35   # de lo que se separan los puños hacia los lados, cuánto cuenta
const MAX_FOLLOW := 0.9  # rad que dobla a lo más la muñeca derecha para seguir el mango
const MAX_BEND := 1.0    # rad: más que esto no dobla una muñeca
const FALL := 0.42       # segundos que tarda en caer al suelo

var held: Node3D
var _data: Resource
var _body: Node3D
var _skeleton: Skeleton3D
var _attachment: BoneAttachment3D
var _right: Vector3   # ejes del infectado en el espacio del esqueleto
var _up: Vector3
var _front: Vector3
var _palm: Vector3
var _strike := 0.0
var _hang := 1.0
var _ids := {}


func setup(body: Node3D, data: Resource, skeleton: Skeleton3D) -> Node:
    _body = body
    _data = data
    _skeleton = skeleton
    var frame := Basis.IDENTITY   # giro del esqueleto respecto al modelo
    var node: Node3D = skeleton
    while node != null and node != body.model:
        frame = node.transform.basis.orthonormalized() * frame
        node = node.get_parent() as Node3D
    var to_skeleton := frame.inverse()
    _right = to_skeleton * Vector3.LEFT   # el modelo mira a +Z: su derecha es -X
    _up = to_skeleton * Vector3.UP
    _front = to_skeleton * Vector3.BACK
    for i in skeleton.get_bone_count():
        _ids[skeleton.get_bone_name(i)] = i
    _palm = GRIP.palm(skeleton)
    _attachment = BoneAttachment3D.new()
    _attachment.bone_name = "RightHand"
    skeleton.add_child(_attachment)
    held = data.model.instantiate() as Node3D
    _attachment.add_child(held)
    held.scale = Vector3.ONE / skeleton.global_transform.basis.get_scale().x   # tamaño real, sea cual sea el del cuerpo
    _place(0.0)
    return self


## Cuánto avanza el cuerpo en este cuadro del golpe (alturas de cadera, frente en Y): lo que avanzó la persona de la captura al cargarle el
## peso. Sin esto los pies patinan.
func lunge(animation: Animation, at: float, delta: float) -> Vector2:
    var root: PackedVector2Array = animation.get_meta("root", PackedVector2Array())
    if root.size() < 2:
        return Vector2.ZERO
    return _root_at(root, at * _data.rate / animation.length) - _root_at(root, (at - delta) * _data.rate / animation.length)


static func _root_at(root: PackedVector2Array, fraction: float) -> Vector2:
    var f := clampf(fraction, 0.0, 1.0) * (root.size() - 1)
    var i := mini(int(f), root.size() - 2)
    return root[i].lerp(root[i + 1], f - i)


func is_armed() -> bool:
    return held != null


## La herramienta en el puño: inclinada `tilt` grados hacia el antebrazo, con el filo por delante de los nudillos.
func _place(strike: float) -> void:
    var tilt := deg_to_rad(lerpf(_data.hang_tilt, _data.strike_tilt, strike))
    var along := Vector3.RIGHT * cos(tilt) + Vector3.UP * sin(tilt)
    var edge := Vector3.UP * cos(tilt) - Vector3.RIGHT * sin(tilt)
    held.transform = Transform3D(Basis(Vector3.BACK, along, edge).scaled(held.scale), _palm)


func _process_modification_with_delta(delta: float) -> void:
    if held == null or _body == null:
        return
    var state: int = _body.state
    var striking := state == Infected.State.ATTACK
    _strike = move_toward(_strike, 1.0 if striking else 0.0, (TO_STRIKE if striking else TO_HANG) * delta)
    # Un tiro o el grito mueven el brazo: ahí manda el movimiento, no el peso.
    var loose := state in [Infected.State.CHASE, Infected.State.IDLE]
    _hang = move_toward(_hang, 1.0 if loose else 0.35, 4.0 * delta)
    var s := smoothstep(0.0, 1.0, _strike)
    var weight := HANG * _hang * (1.0 - s)
    if weight > 0.001:
        _aim("RightUpperArm", HANG_UPPER, weight)
        _aim("RightLowerArm", HANG_LOWER, weight)
    var bent := _pose("RightLowerArm").basis.orthonormalized() * _rest("RightHand") * Basis(Vector3.BACK, deg_to_rad(lerpf(_data.hang_wrist, _data.strike_wrist, s)))
    _turn("RightHand", _pose("RightHand").basis.orthonormalized().slerp(bent, 0.85))
    _close("Right", 1.0)
    if _data.support == Vector3.ZERO or s < 0.001:
        _place(s)
        return
    _place(0.0)
    _follow_hands(s)
    _support(s)


## A dos manos el mango va por donde lo llevaba la persona de la captura: de un puño al otro, con el filo hacia donde baja el golpe. La muñeca
## derecha lo acompaña lo que puede y el resto gira dentro del puño.
func _follow_hands(weight: float) -> void:
    var right := _pose("RightHand")
    var left := _pose("LeftHand")
    var handle := right * _palm - left * Vector3(-_palm.x, _palm.y, _palm.z)
    # Los puños van uno a cada lado del mango: lo que se separan hacia los lados no es inclinación.
    handle = (handle - _right * handle.dot(_right) * (1.0 - SIDEWAYS)).normalized()
    var hand := right.basis.orthonormalized()
    var tilt := deg_to_rad(_data.strike_tilt)
    var grip := hand * (Vector3.RIGHT * cos(tilt) + Vector3.UP * sin(tilt))
    var bend := Quaternion(grip, handle)
    hand = Basis(Quaternion(bend.get_axis(), minf(bend.get_angle(), MAX_FOLLOW) * weight)) * hand if bend.get_angle() > 0.001 else hand
    _turn("RightHand", hand)
    var edge := handle.cross(_right).normalized()
    var goal := hand.inverse() * Basis(handle.cross(edge), handle, edge)
    held.basis = Basis(held.basis.orthonormalized().get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), weight)).scaled(held.scale)


## Brazo colgando: el hueso apunta hacia `direction` (derecha, arriba, frente) girado como en reposo, así la palma queda hacia el muslo.
func _aim(bone: String, direction: Vector3, weight: float) -> void:
    var to := (_right * direction.x + _up * direction.y + _front * direction.z).normalized()
    var rest := _skeleton.get_bone_global_rest(_ids[bone]).basis.orthonormalized()
    var goal := Basis(Quaternion(rest.y.normalized(), to)) * rest
    _turn(bone, _pose(bone).basis.orthonormalized().slerp(goal, weight))


## La izquierda en el mango: gira la mano lo mínimo para que el puño lo rodee, y dobla codo y hombro lo justo para llegar.
func _support(weight: float) -> void:
    var hand := _pose("RightHand")
    hand.basis = hand.basis.orthonormalized()
    var unit := 1.0 / _skeleton.global_transform.basis.get_scale().x
    var tool := hand * Transform3D(held.transform.basis.orthonormalized(), held.transform.origin)
    var point: Vector3 = tool * (_data.support * unit)
    var fist := Vector3(-_palm.x, _palm.y, _palm.z)
    var from := _pose("LeftHand")
    from.basis = from.basis.orthonormalized()
    var turn := Quaternion((-from.basis.x).normalized(), tool.basis.y.normalized())   # en la izquierda el pulgar queda hacia -X
    var goal := Basis(Quaternion.IDENTITY.slerp(turn, weight)) * from.basis
    # Tres vueltas: la muñeca no dobla más de la cuenta y, con la mano ya corregida, el puño vuelve a caer en el mango.
    for i in 3:
        _reach(from.origin.lerp(point - goal * fist, weight))
        var forearm := _pose("LeftLowerArm").basis.y.normalized()
        var bend := goal.y.normalized().angle_to(forearm)
        if bend > MAX_BEND:
            goal = Basis(goal.y.cross(forearm).normalized(), bend - MAX_BEND) * goal
    _turn("LeftHand", goal)
    _close("Left", weight)


func _reach(wrist: Vector3) -> void:
    var upper := _pose("LeftUpperArm")
    var lower := _pose("LeftLowerArm")
    var arm := upper.origin.distance_to(lower.origin) + lower.origin.distance_to(_pose("LeftHand").origin)
    var short := upper.origin.distance_to(wrist) - arm * 0.985
    if short > 0.0:   # no alcanza: adelanta el hombro
        var clavicle := _pose("LeftShoulder")
        var turn := Quaternion((upper.origin - clavicle.origin).normalized(), (wrist - clavicle.origin).normalized())
        var most := minf(SHRUG, 1.6 * short / upper.origin.distance_to(clavicle.origin))
        _turn("LeftShoulder", Basis(Quaternion(turn.get_axis(), minf(turn.get_angle(), most))) * clavicle.basis.orthonormalized())
        upper = _pose("LeftUpperArm")
        lower = _pose("LeftLowerArm")
    var a := upper.origin.distance_to(lower.origin)
    var b := lower.origin.distance_to(_pose("LeftHand").origin)
    var to := wrist - upper.origin
    var far := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.995)
    var dir := to.normalized()
    var pole := lower.origin - upper.origin   # el codo sigue saliendo por donde lo lleva la captura
    pole = (pole - dir * pole.dot(dir)).normalized()
    var along := (a * a + far * far - b * b) / (2.0 * far)
    var elbow := upper.origin + dir * along + pole * sqrt(maxf(a * a - along * along, 0.0))
    _point("LeftUpperArm", elbow - upper.origin)
    _point("LeftLowerArm", upper.origin + dir * far - elbow)


func _close(side: String, weight: float) -> void:
    GRIP.close(_skeleton, side, _data.curl, weight)


## La suelta: cae girando hasta quedar plana en el piso.
func drop() -> void:
    if held == null:
        return
    var tool := held
    held = null
    active = false
    var from := tool.global_transform.orthonormalized()
    var home := _body.get_parent() as Node3D
    if home == null or not _body.is_inside_tree():
        tool.queue_free()
        return
    tool.reparent(home)
    var along := Vector3(from.basis.y.x, 0.0, from.basis.y.z)
    along = along.normalized() if along.length() > 0.1 else Vector3.RIGHT
    var flat := Basis(Vector3.UP, along, Vector3.UP.cross(along))
    var spot := from.origin
    var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 0.3, spot + Vector3.DOWN * 3.0, 1)
    var hit := _body.get_world_3d().direct_space_state.intersect_ray(ray)
    var ground: float = hit.position.y if not hit.is_empty() else _body.global_position.y
    spot.y = ground + 0.025
    var move := func(t: float) -> void:
        var at := from.origin.lerp(spot, t)
        at.y = lerpf(from.origin.y, spot.y, t * t)   # cae cada vez más rápido
        tool.global_transform = Transform3D(from.basis.slerp(flat, smoothstep(0.0, 1.0, t)), at)
    var fall := tool.create_tween()
    fall.tween_method(move, 0.0, 1.0, FALL)
    fall.tween_callback(func() -> void: Sfx.play("impact_metal", spot, -3.0, 0.08, 0.8))


func _pose(bone: String) -> Transform3D:
    return _skeleton.get_bone_global_pose(_ids[bone])


func _rest(bone: String) -> Basis:
    return _skeleton.get_bone_rest(_ids[bone]).basis.orthonormalized()


## Gira un hueso lo mínimo para que apunte (su eje Y) hacia `to`.
func _point(bone: String, to: Vector3) -> void:
    var b := _pose(bone).basis.orthonormalized()
    _turn(bone, Basis(Quaternion(b.y.normalized(), to.normalized())) * b)


func _turn(bone: String, basis: Basis) -> void:
    var i: int = _ids[bone]
    var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.orthonormalized()
    _skeleton.set_bone_pose_rotation(i, (parent.inverse() * basis.orthonormalized()).get_rotation_quaternion())
