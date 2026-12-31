extends Node
## Levantada torpe del infectado (Z10). Primero queda tirado un rato con espasmos en la cadera y recién
## después se levanta: se sienta, apoya las manos, junta los pies y se endereza. Son capturas de una persona levantándose del suelo
## (tools/bake_infected_mocap.gd); con el clip anterior subía sin apoyarse, como sentado en el aire (dev-46). Mientras no pase los 2/3 del
## levantarse, un disparo lo vuelve a botar. Vive como hijo del infectado y lo maneja infected.gd (begin/tick).

## Tiempo tirado antes de levantarse (según la semilla del infectado).
const LIE_MIN := 0.4
const LIE_MAX := 1.0
## Velocidad del clip al levantarse (≈3,8 s).
const RISE_SPEED := 1.15
## En qué segundo del clip ya está sentado: de ahí parte quien estaba sentado contra una pared.
const SITTING_AT := 1.55
## Cuánto antes del final del clip está a la altura de una banca, inclinado y con los pies juntos: de ahí parte quien estaba en un asiento.
const SEAT_BEFORE_END := 1.1
## Hasta qué fracción del levantarse un disparo lo vuelve a botar.
const KNOCK_WINDOW := 2.0 / 3.0
const SPASM_ANGLE := 4.0
const SPASM_TIME := 0.22
const ANIMS: Array[String] = ["z/Rise_Back_A", "z/Rise_Back_B"]
const FALLBACK := "z/LayToIdle"
## Tendido, la cadera queda por lo menos a esta altura del piso: el clip hunde a los cuerpos más altos que el infectado común.
const HIP_FLOOR := 0.13
## Altura de la muñeca con la palma apoyada.
const PALM := 0.03

var delay := 1.0
## Clip de este infectado: siempre el mismo.
var clip := FALLBACK
var _start := 0.0
var _root := PackedVector2Array()
var _body: Infected
var _skeleton: Skeleton3D
var _hips := -1
## Hueso del pie → altura en reposo: con los pasos capturados, sin esto, los infectados andaban entre 5 y 12 cm en el aire.
var _soles: Dictionary[int, float] = {}
var _palms: Array[int] = []
var _sole_gap := 0.0
var _palm_gap := 0.0
var _sink := 0.0
var _chest := -1
var _base := Quaternion.IDENTITY
var _anim: AnimationPlayer
var _time := 0.0
var _rising := false
var _spasms: Array[float] = []
var _rise_count := 0


func setup(body: Node3D, skeleton: Skeleton3D) -> void:
    _body = body
    _skeleton = skeleton
    if skeleton != null:
        _hips = skeleton.find_bone("Hips")
        for bone in ["LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
            if skeleton.find_bone(bone) >= 0:
                _soles[skeleton.find_bone(bone)] = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin.y
        for bone in ["LeftHand", "RightHand"]:
            if skeleton.find_bone(bone) >= 0:
                _palms.append(skeleton.find_bone(bone))
        _chest = skeleton.find_bone("Chest")
        skeleton.skeleton_updated.connect(_measure)
    set_physics_process(false)


## Tendido: el primer cuadro de su levantada, detenido.
func lay(anim: AnimationPlayer, from := 0.0) -> void:
    _anim = anim
    var own := ANIMS[absi(hash(String(_body.get_path()))) % ANIMS.size()]
    clip = own if anim.has_animation(own) else FALLBACK
    _root = anim.get_animation(clip).get_meta("root", PackedVector2Array())
    _start = from if clip != FALLBACK else 0.0
    anim.speed_scale = 1.0
    anim.play(clip)
    anim.seek(_start, true)
    anim.pause()


## Empieza a levantarse: queda tirado en el primer cuadro del clip (o como estaba sentado: `pose` es su pose de moribundo) y programa los
## espasmos.
func begin(anim: AnimationPlayer, pose := "") -> void:
    _time = 0.0
    _rising = false
    _rise_count += 1
    var seed_value := fposmod(float(absi(hash(String(_body.get_path()))) % 1000) / 1000.0 + 0.37 * _rise_count, 1.0)
    delay = lerpf(LIE_MIN, LIE_MAX, seed_value)
    _spasms.clear()
    var spasm_count := 2 + (absi(hash(String(_body.get_path()))) + _rise_count) % 2
    for i in spasm_count:
        _spasms.append(delay * (float(i) + 0.5) / float(spasm_count) - SPASM_TIME * 0.5)
    lay(anim, SITTING_AT if pose.begins_with("sit") else 0.0)
    if pose == "sit_seat" and clip != FALLBACK:
        lay(anim, anim.get_animation(clip).length - SEAT_BEFORE_END)
    if _hips >= 0:
        _base = _skeleton.get_bone_pose_rotation(_hips)


## Avanza la levantada. Devuelve true cuando ya está de pie (el infectado pasa a CHASE).
func tick(delta: float) -> bool:
    _time += delta
    if not _rising:
        if _time >= delay:
            _rising = true
            _restore_hips()
            _anim.speed_scale = RISE_SPEED
            _anim.play(clip)
            _body.call("_play_rise_sound")
        else:
            _shake()
        return false
    return _time - delay > _up_time() * 0.97


func _up_time() -> float:
    return (_anim.get_animation(clip).length - _start) / RISE_SPEED


## Cuánto avanzó el cuerpo en este cuadro (m, con el frente en Z): al pararse, la persona de la captura pasa de estar tendida a quedar sobre
## sus pies, 70 cm más adelante. Sin esto los pies patinan hacia atrás.
func advance(delta: float, hip_height: float) -> Vector2:
    if not _rising or _root.size() < 2:
        return Vector2.ZERO
    var at := _start + (_time - delay) * RISE_SPEED
    return (_root_at(at) - _root_at(maxf(at - delta * RISE_SPEED, _start))) * hip_height


func _root_at(second: float) -> Vector2:
    var f := clampf(second / _anim.get_animation(clip).length, 0.0, 1.0) * (_root.size() - 1)
    var i := mini(int(f), _root.size() - 2)
    return _root[i].lerp(_root[i + 1], f - i)


## ¿Un disparo todavía lo puede volver a botar? Sí mientras está tirado y durante los primeros 2/3 del levantarse.
func can_knock_down() -> bool:
    if not _rising:
        return true
    return _time - delay < _up_time() * KNOCK_WINDOW


## Tirado o levantándose: sube el cuerpo lo que el clip lo hunde en el piso y, cuando ya no se apoya en la cadera, lo baja hasta que una mano o
## un pie toque el piso (los clips lo dejaban hasta 12 cm en el aire al pararse).
func keep_on_floor(down: bool, delta: float) -> void:
    var model: Node3D = _body.get("model")
    if _hips < 0 or model == null:
        return
    if not down:
        model.position.y = 0.0
        return
    var height := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_hips)).origin.y - _body.global_position.y - model.position.y
    if height <= HIP_FLOOR:
        _sink = 0.0
        model.position.y = minf(HIP_FLOOR - height, 0.2)
        return
    _settle(minf((height - HIP_FLOOR) / model.scale.y, _palm_gap), delta)


## De pie: baja hasta que el pie de apoyo toca el piso.
func plant_feet(delta: float) -> void:
    if not _soles.is_empty():
        _settle(0.30, delta)


## Altura de la suela y de la palma más bajas en la pose que se dibuja: el andar propio de cada infectado (infected_gait.gd) mueve la cadera
## después de la animación, y sin contarlo el pie quedaba hasta 3 cm corrido.
func _measure() -> void:
    if _body.state == Infected.State.DEAD:
        return
    _sole_gap = 0.30
    for bone in _soles:
        _sole_gap = minf(_sole_gap, _skeleton.get_bone_global_pose(bone).origin.y - _soles[bone])
    _palm_gap = 0.30
    for bone in _palms:
        _palm_gap = minf(_palm_gap, _skeleton.get_bone_global_pose(bone).origin.y - PALM)


func _settle(gap: float, delta: float) -> void:
    gap = minf(gap, _sole_gap)
    _sink = maxf(gap, 0.0) if gap < _sink else move_toward(_sink, gap, delta * 0.3)
    var model: Node3D = _body.get("model")
    model.position.y = -_sink * model.scale.y


## A qué altura del suelo va el pecho mientras se levanta; de pie si el modelo no trae ese hueso.
func chest_height(standing: float) -> float:
    if _chest < 0:
        return standing
    return (_skeleton.global_transform * _skeleton.get_bone_global_pose(_chest)).origin.y - _body.global_position.y


## Duración total de la levantada actual (tirado + clip lento).
func total_time() -> float:
    return delay + _up_time()


## Deja la cadera como la dejó la animación (al cortar la levantada).
func cancel() -> void:
    _restore_hips()


func _shake() -> void:
    if _hips < 0:
        return
    var angle := 0.0
    for start: float in _spasms:
        var u := (_time - start) / SPASM_TIME
        if u > 0.0 and u < 1.0:
            angle = deg_to_rad(SPASM_ANGLE) * sin(u * PI) * (1.0 if int(start * 10.0) % 2 == 0 else -1.0)
    _skeleton.set_bone_pose_rotation(_hips, _base * Quaternion(Vector3(0.3, 0.0, 1.0).normalized(), angle))


func _restore_hips() -> void:
    if _hips >= 0 and _skeleton != null:
        _skeleton.set_bone_pose_rotation(_hips, _base)
