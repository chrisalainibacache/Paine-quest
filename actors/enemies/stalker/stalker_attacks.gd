extends RefCounted
## Con qué hace daño Skull y qué lo bota: el golpe de gancho, la embestida (antes se para, abre los brazos y grita) y quedar de rodillas
## o aturdido.

const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")

## Desde aquí ya no avanza al pegar: se le metería encima.
const TOUCH := 1.05

## Segundos para poder embestir de nuevo.
var charge_wait := 0.0
var _stalker: Stalker
var _heading := Vector3.ZERO


func _init(stalker: Stalker) -> void:
    _stalker = stalker


func may_attack() -> bool:
    var player := _stalker.player
    return _stalker.grace <= 0.0 and _stalker.cooldown <= 0.0 and player.can_be_hit() and not player.controls_locked \
            and not SceneLoader.is_busy() and not Dialogue.is_open()


## Tres líneas (al centro y a cada hombro): un poste delgado entremedio no la esconde ni lo deja parado mirándola.
func sees_player() -> bool:
    var from := _stalker.global_position + Vector3.UP * 1.3
    var to := _stalker.player.global_position + Vector3.UP * 1.1
    var side := (to - from).cross(Vector3.UP).normalized() * 0.24
    for shift: Vector3 in [Vector3.ZERO, side, -side]:
        if _stalker.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + shift, to + shift, 1)).is_empty():
            return true
    return false


func blow_connects(to: Vector3, reach: float, half_angle: float) -> bool:
    return absf(to.y) < Stalker.LEVEL and Vector2(to.x, to.z).length() <= reach and _stalker.player.can_be_hit() and not SceneLoader.is_busy() \
            and absf(angle_difference(_stalker.look.rotation.y, atan2(to.x, to.z))) < deg_to_rad(half_angle) and sees_player()


## Empieza un golpe o una embestida si se puede. `spent`: ella está en las últimas y no la embiste.
func try_start(to: Vector3, gap: float, spent: bool) -> bool:
    var data := _stalker.data
    var look := _stalker.look
    var at := _stalker.global_position
    var off := absf(angle_difference(look.rotation.y, atan2(to.x, to.z)))
    if absf(to.y) >= Stalker.LEVEL:
        return false
    if gap < data.strike_start and off < deg_to_rad(38.0) and may_attack() and sees_player():
        _stalker._enter(Stalker.Phase.STRIKE)
        look.play("golpe", 1.15, 0.1, 0.0)
        Sfx.play("throw_whoosh", at + Vector3.UP * 2.0, -4.0, 0.05, 0.55)
        Sfx.play("creature_breath", at + Vector3.UP * 2.0, 2.0, 0.06, 0.9)
        return true
    if _stalker.can_charge and not spent and charge_wait <= 0.0 and off < deg_to_rad(16.0) and gap > data.charge_min and gap < data.charge_max \
            and may_attack() and sees_player() and _stalker.nav.ready and _stalker.nav.clear_line(at, _stalker.player.global_position, false):
        _stalker._enter(Stalker.Phase.WARN)
        look.roar(1.45)
        return true
    return false


func tick_strike(delta: float) -> void:
    var data := _stalker.data
    var to := _stalker.player.global_position - _stalker.global_position
    if _stalker.phase_time < data.strike_windup:
        _stalker.walk.turn_to(to, 70.0, delta)
        _stalker.speed = move_toward(_stalker.speed, 0.6 if Vector2(to.x, to.z).length() > TOUCH else 0.0, 3.4 * delta)
        _stalker.walk.slide(delta)
        return
    _stalker.speed = move_toward(_stalker.speed, 0.0, 10.0 * delta)
    _stalker.walk.slide(delta)
    if not _stalker.landed_blow:
        _stalker.landed_blow = true
        if blow_connects(to, data.strike_reach, data.strike_half_angle):
            MOVES.connect_blow(_stalker)
            return
        Sfx.play("impact_metal", _stalker.global_position + _stalker.facing() * 1.4, 1.0, 0.06, 0.7)
        _stalker.cooldown = data.recover_miss
    if _stalker.phase_time > data.strike_windup + 0.35:
        var wait := _stalker.cooldown
        _stalker._enter(Stalker.Phase.RECOVER)
        _stalker.cooldown = maxf(wait, 0.3)


func tick_warn(delta: float) -> void:
    var data := _stalker.data
    _stalker.walk.settle(delta)
    if _stalker.phase_time < data.charge_warning * 0.7:
        _stalker.walk.turn_to(_stalker.player.global_position - _stalker.global_position, 120.0, delta)
    if _stalker.phase_time >= data.charge_warning:
        _heading = _stalker.facing()
        _stalker._enter(Stalker.Phase.CHARGE)
        _stalker.speed = 0.8


func tick_charge(delta: float) -> void:
    var data := _stalker.data
    _stalker.speed = move_toward(_stalker.speed, data.charge_speed, 4.5 * delta)
    var speed := _stalker.speed
    var before := _stalker.global_position
    _stalker.velocity = Vector3(_heading.x * speed, _stalker.velocity.y - Stalker.GRAVITY * delta, _heading.z * speed)
    MOVES.shove(_stalker)
    _stalker.move_and_slide()
    _stalker.look.move(speed)
    var after := _stalker.global_position
    var to := _stalker.player.global_position - after
    if blow_connects(to, 1.25, 75.0):
        charge_wait = data.charge_cooldown
        MOVES.connect_blow(_stalker)
        return
    var gone := Vector2(after.x - before.x, after.z - before.z).length()
    if _stalker.phase_time > 0.15 and gone < speed * delta * 0.45:
        charge_wait = data.charge_cooldown
        _stalker.speed = 0.0
        _stalker.stun()
    elif _stalker.phase_time > data.charge_time or to.dot(_heading) < -1.5:
        charge_wait = data.charge_cooldown
        _stalker._enter(Stalker.Phase.HUNT)


## De rodillas o aturdido: baja, se queda resollando y se para. Verdadero cuando ya está de pie.
func tick_down(delta: float, seconds: float) -> bool:
    var look := _stalker.look
    if _stalker.phase_time < 1.6:
        _stalker.way_out.step(delta)   # el escopetazo lo manda hacia atrás antes de hincarse
    else:
        _stalker.walk.settle(delta)
    var at: float = look.clip_time()
    if _stalker.phase_time < seconds:
        if at >= 1.45:
            look.play("enganchar", 0.12 if fmod(_stalker.phase_time, 1.6) < 0.8 else -0.12)
        if _stalker.phase_time > 0.8:
            look.pose.mouth = 0.4 + 0.3 * sin(_stalker.phase_time * 5.0)
    elif look.anim.speed_scale <= 0.2:
        look.play("enganchar", 1.7, 0.1, maxf(at, 1.9))
        Sfx.play("creature_breath", _stalker.global_position + Vector3.UP * 2.0, 0.0, 0.05, 0.85)
    return look.anim.speed_scale > 0.2 and at >= 3.3
