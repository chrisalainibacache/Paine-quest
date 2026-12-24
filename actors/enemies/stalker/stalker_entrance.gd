extends RefCounted
## Cómo llega Skull a una sala (stalker.gd): caminando por una puerta, o cayendo de arriba con todo el peso (primer encuentro, en el tren).

const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")
## Altura desde la que se lo ve caer y con cuánta velocidad viene ya.
const DROP_HEIGHT := 5.6
const PULL := 9.8
## Sin grito: segundo del clip en que deja de levantarse y se pone a mirar.
const RISEN := 1.55
## Al entrar por una puerta: cuánto más camina antes de gritar, y desde qué distancia de ella.
const CLEAR_STEP := 0.9
const CLEAR_FROM := 2.8

var _s: Stalker
var _points: Array[Vector3] = []
var _spot := Vector3.ZERO
var _roars := true
var _down := false
var _cleared := false


func _init(stalker: Stalker) -> void:
    _s = stalker


func by_door(points: Array[Vector3], rest: float) -> void:
    _points = points
    _cleared = false
    _s.global_position = points[0]
    _s.face(points[1] - points[0])
    _s.look.pose.stoop = 1.0
    _s.visible = true
    _s.grace = rest
    _s.speed = _s.look.NATURAL["andar"]
    _s._enter(Stalker.Phase.ENTER)
    _s.look.play("andar", 1.0, 0.0)


func tick_walk(delta: float) -> void:
    var pose: SkeletonModifier3D = _s.look.pose
    var to := _points[1] - _s.global_position
    var step: float = _s.speed * _s.look.pace() * delta
    pose.stoop = move_toward(pose.stoop, 0.0, delta * 0.9) if to.length() < 0.7 else pose.stoop
    if to.length() > step:
        _s.global_position += to.normalized() * step
        return
    var roars: bool = _s._roar_wait <= 0.0 and _s.grace <= _s.data.entry_grace
    if roars and not _cleared:
        _cleared = true
        if _clear_the_door():
            return
    _s.global_position = _points[1]
    pose.stoop = 0.0
    _s._set_solid(true)
    if roars:
        _s.roar()
    else:
        _s.scan(maxf(_s.grace, 0.6))


## Antes de abrir los brazos sale del hueco de la puerta: con casi tres metros de punta a punta, los metía en el muro.
func _clear_the_door() -> bool:
    var way := (_points[1] - _points[0]).slide(Vector3.UP).normalized()
    var at := _points[1]
    if way == Vector3.ZERO or (_s.player.global_position - at).slide(Vector3.UP).length() < CLEAR_FROM:
        return false
    var chest := Vector3.UP * 1.0
    var ray := PhysicsRayQueryParameters3D.create(at + chest, at + chest + way * (CLEAR_STEP + 0.6), 1)
    if not _s.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
        return false
    _points[1] = at + way * CLEAR_STEP
    return true


func from_above(spot: Vector3, roars: bool) -> void:
    _spot = spot
    _roars = roars
    _down = false
    _s._enter(Stalker.Phase.FALL)
    _s.speed = 0.0
    _s._roar_wait = 25.0
    _s.look.pose.stoop = 0.0
    _s.face(_s.player.global_position - spot)
    _s.look.fall()
    _s.global_position = spot + Vector3.UP * DROP_HEIGHT
    _s.visible = true


## En el aire va acelerando; toca el suelo justo cuando el clip dobla las rodillas.
func tick_fall(_delta: float) -> void:
    var lands: float = _s.look.LANDS_AT
    var now: float = _s.look.clip_time()
    if now < lands:
        var left := lands - now
        var start := (DROP_HEIGHT - 0.5 * PULL * lands * lands) / lands
        _s.global_position = _spot + Vector3.UP * (start * left + 0.5 * PULL * (lands * lands - now * now))
        return
    if not _down:
        _land()
    if not _roars and now >= RISEN:
        _s.scan(0.9)
    elif _s.look.roar_over():
        _s.roared.emit()
        if _s.phase == Stalker.Phase.FALL:
            _s._enter(Stalker.Phase.HUNT)


func _land() -> void:
    _down = true
    _s.global_position = _spot
    _s._set_solid(true)
    var room := _s.get_parent()
    MOVES.dust(room, _spot + Vector3.UP * 0.25, 1.9)
    MOVES.dust(room, _spot + Vector3.UP * 0.1 + _s.facing() * 0.5, 1.4)
    MOVES.rocks(room, _spot + Vector3.UP * 0.1)
    Sfx.play("brick_thud", _spot, 6.0, 0.02, 0.6)
    Sfx.play("heavy_step", _spot, 7.0, 0.02, 0.55)
    Sfx.play("impact_metal", _spot, 2.0, 0.03, 0.45)
    Sfx.play("gate_chain", _spot + Vector3.UP, -2.0, 0.05, 0.9)
    Input.vibrate_handheld(260)
    _s.landed.emit()
