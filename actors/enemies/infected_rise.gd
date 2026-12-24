extends Node
## Levantada torpe del infectado (Z10). Primero queda tirado un rato con espasmos en la cadera y recién
## después se levanta con el clip LayToIdle a cámara lenta. Mientras no pase los 2/3 del levantarse,
## un disparo lo vuelve a botar. Vive como hijo del infectado y lo maneja infected.gd (begin/tick).

## Tiempo tirado antes de levantarse (según la semilla del infectado).
const LIE_MIN := 0.6
const LIE_MAX := 1.4
## Velocidad del clip LayToIdle al levantarse (≈3,4 s).
const RISE_SPEED := 0.45
## Hasta qué fracción del levantarse un disparo lo vuelve a botar.
const KNOCK_WINDOW := 2.0 / 3.0
const SPASM_ANGLE := 4.0
const SPASM_TIME := 0.22
const ANIM := "z/LayToIdle"
## Tendido, la cadera queda por lo menos a esta altura del piso: el clip hunde a los cuerpos más altos que el infectado común.
const HIP_FLOOR := 0.13

var delay := 1.0
var _body: Node3D
var _skeleton: Skeleton3D
var _hips := -1
## Hueso del pie → altura en reposo, solo en los cuerpos de las escenas: con los pasos del infectado común andaban a 9 cm del piso.
var _soles: Dictionary[int, float] = {}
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
        if skeleton.has_meta("biped"):
            for bone in ["LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
                if skeleton.find_bone(bone) >= 0:
                    _soles[skeleton.find_bone(bone)] = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin.y
        _chest = skeleton.find_bone("Chest")
    set_physics_process(false)


## Empieza a levantarse: queda tirado en el primer cuadro del clip y programa los espasmos.
func begin(anim: AnimationPlayer) -> void:
    _anim = anim
    _time = 0.0
    _rising = false
    _rise_count += 1
    var seed_value := fposmod(float(absi(hash(String(_body.get_path()))) % 1000) / 1000.0 + 0.37 * _rise_count, 1.0)
    delay = lerpf(LIE_MIN, LIE_MAX, seed_value)
    _spasms.clear()
    var spasm_count := 2 + (absi(hash(String(_body.get_path()))) + _rise_count) % 2
    for i in spasm_count:
        _spasms.append(delay * (float(i) + 0.5) / float(spasm_count) - SPASM_TIME * 0.5)
    anim.speed_scale = 1.0
    anim.play(ANIM)
    anim.seek(0.0, true)
    anim.pause()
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
            _anim.play(ANIM, 0.1)
            _body.call("_play_rise_sound")
        else:
            _shake()
        return false
    return _time - delay > _anim.get_animation(ANIM).length / RISE_SPEED * 0.95


## ¿Un disparo todavía lo puede volver a botar? Sí mientras está tirado y durante los primeros 2/3 del levantarse.
func can_knock_down() -> bool:
    if not _rising:
        return true
    return _time - delay < _anim.get_animation(ANIM).length / RISE_SPEED * KNOCK_WINDOW


## Sube el cuerpo lo que el clip lo hunde en el piso; al levantarse, la cadera sube sola y esto llega a cero.
func keep_on_floor(down: bool) -> void:
    var model: Node3D = _body.get("model")
    if _hips < 0 or model == null:
        return
    var height := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_hips)).origin.y - _body.global_position.y - model.position.y
    if down:
        _sink = 0.0
        model.position.y = clampf(HIP_FLOOR - height, 0.0, 0.2)
        return
    model.position.y = 0.0


## De pie: baja hasta que el pie de apoyo toca el piso.
func plant_feet(delta: float) -> void:
    if _soles.is_empty():
        return
    var gap := 0.12
    for bone in _soles:
        gap = minf(gap, _skeleton.get_bone_global_pose(bone).origin.y - _soles[bone])
    _sink = maxf(gap, 0.0) if gap < _sink else move_toward(_sink, gap, delta * 0.3)
    (_body.get("model") as Node3D).position.y = -_sink


## A qué altura del suelo va el pecho mientras se levanta; de pie si el modelo no trae ese hueso.
func chest_height(standing: float) -> float:
    if _chest < 0:
        return standing
    return (_skeleton.global_transform * _skeleton.get_bone_global_pose(_chest)).origin.y - _body.global_position.y


## Duración total de la levantada actual (tirado + clip lento).
func total_time() -> float:
    return delay + _anim.get_animation(ANIM).length / RISE_SPEED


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
