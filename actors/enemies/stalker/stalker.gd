class_name Stalker
extends CharacterBody3D
## Skull, el perseguidor del capítulo 2. Busca a Isabella por la sala, corre más que ella en línea recta y dobla mal; pega con el gancho,
## embiste donde hay espacio y cae de rodillas si recibe mucho daño seguido, pero no muere. De entrar y salir de las salas se encarga
## systems/pursuit.gd; de lo que se ve y se oye, stalker_look.gd; de los cuerpos que engancha, stalker_grab.gd.

signal fell_to_knees
signal landed

## SCENE: lo maneja una escena de la sala (stalker_arrival.gd, stalker_train.gd).
enum Phase { WAIT, ENTER, DROP, SCAN, HUNT, STRIKE, RECOVER, WARN, CHARGE, STUNNED, KNEEL, GRAB, SCENE }

const LOOK := preload("res://actors/enemies/stalker/stalker_look.gd")
const GRAB := preload("res://actors/enemies/stalker/stalker_grab.gd")
const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")
const DATA := preload("res://data/enemies/stalker.tres")
const GRAVITY := 18.0
const RADIUS := 0.45
const HEIGHT := 2.2
## Con más desnivel que esto no se tocan (escalera, altillo).
const LEVEL := 0.95
const REPATH := 0.28
const LOOK_AHEAD := 5.0

var data: Resource = DATA
var player: Player
var nav: RefCounted
var look: Node3D
var grab: RefCounted
var phase := Phase.WAIT
var speed := 0.0
## Puede embestir en esta sala (hay largo y ancho).
var can_charge := false
## Metros que le faltan para llegar a Isabella (los usa el director para saber cuánto tarda en seguirla).
var path_left := 0.0
var phase_time := 0.0
var grace := 0.0
var _path := PackedVector3Array()
var _index := 0
var _repath := 0.0
var _hurt := 0.0
var _immune := 0.0
var _cooldown := 0.0
var _charge_wait := 0.0
var _heading := Vector3.ZERO
var _entry: Array[Vector3] = []
var _stuck := 0.0
var _landed := false
var _spot := Vector3.ZERO


func _init() -> void:
    name = "Stalker"
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = RADIUS
    capsule.height = HEIGHT
    shape.shape = capsule
    shape.position.y = HEIGHT * 0.5 + 0.02
    add_child(shape)


func _ready() -> void:
    add_to_group("enemies")
    look = LOOK.new()
    add_child(look)
    grab = GRAB.new(self)
    floor_max_angle = deg_to_rad(50.0)
    floor_snap_length = 0.35
    _set_solid(false)


# --- Lo que usan el arma, Leo y el director --------------------------------------------------------------------------

func is_alive() -> bool:
    return visible and phase not in [Phase.WAIT, Phase.KNEEL, Phase.GRAB, Phase.SCENE]


## Persiguiendo de verdad (música, anuncios).
func is_chasing() -> bool:
    return visible and phase != Phase.WAIT


## No puede seguirla por la puerta: está en el suelo o aturdido.
func is_out() -> bool:
    return phase == Phase.KNEEL or phase == Phase.STUNNED


func get_aim_point() -> Vector3:
    return global_position + Vector3.UP * 1.65


func facing() -> Vector3:
    return Vector3(sin(look.rotation.y), 0.0, cos(look.rotation.y))


func face(direction: Vector3) -> void:
    if Vector2(direction.x, direction.z).length() > 0.01:
        look.rotation.y = atan2(direction.x, direction.z)


## Cada tiro suma; mucho seguido lo pone de rodillas. Nunca muere.
func take_hit(damage: int, from: Vector3, point: Vector3, _stagger: float, _pellets := 1, _rapid := false, impact := "pistol") -> void:
    if not is_alive():
        return
    BloodBurst.spurt(get_parent(), point, point - from, false)
    Sfx.play_varied("hit_" + impact, point, -2.0)
    speed *= 0.75
    if _immune > 0.0 or phase in [Phase.ENTER, Phase.DROP]:
        return
    _hurt += damage * (data.heavy_factor if impact == "heavy" else 1.0)
    if _hurt >= data.kneel_damage:
        kneel()


func kneel() -> void:
    _hurt = 0.0
    _enter(Phase.KNEEL)
    look.play("enganchar", 2.2, 0.15, 0.0)
    look.pose.mouth = 1.0
    Sfx.play("creature_roar_far", global_position + Vector3.UP * 2.0, 2.0, 0.04, 0.85)
    fell_to_knees.emit()


## Aturdido por el muro: queda agachado como de rodillas, pero menos rato.
func stun() -> void:
    _enter(Phase.STUNNED)
    look.play("enganchar", 2.6, 0.12, 0.2)
    Sfx.play("brick_thud", global_position + Vector3.UP, 4.0, 0.03, 0.75)
    Sfx.play("impact_metal", global_position + Vector3.UP, 0.0, 0.05, 0.6)
    MOVES.dust(get_parent(), global_position + facing() * 0.6 + Vector3.UP * 1.2, 1.2)
    Input.vibrate_handheld(160)


# --- Llegadas (las pide el director) ---------------------------------------------------------------------------------

## Entra caminando por una puerta: `points` va del otro lado del muro al interior.
func enter_by_door(points: Array[Vector3], rest: float) -> void:
    _entry = points
    global_position = points[0]
    face(points[1] - points[0])
    look.pose.stoop = 1.0
    visible = true
    grace = rest
    speed = 1.4
    _enter(Phase.ENTER)
    look.play("caminar", 1.45, 0.0)


## Cae desde el techo de un vagón.
func drop_from(top: Vector3, landing: Vector3, direction: Vector3) -> void:
    global_position = top
    _spot = landing
    _heading = Vector3(landing.x - top.x, 0.0, landing.z - top.z) / maxf(sqrt(2.0 * maxf(top.y - landing.y, 0.1) / GRAVITY), 0.1)
    velocity = Vector3.ZERO
    face(direction)
    visible = true
    _enter(Phase.DROP)
    look.play("enganchar", 0.001, 0.0, 1.5)


## Ya estaba en la sala (ella volvió sobre sus pasos): lo piensa un segundo y sigue.
func appear_at(spot: Vector3, rest := 1.0) -> void:
    global_position = spot
    visible = true
    _set_solid(true)
    face(player.global_position - spot)
    grace = rest
    scan(rest)


## Se detiene, la busca con la cabeza y ruge. Después persigue.
func scan(seconds: float) -> void:
    _enter(Phase.SCAN)
    _cooldown = seconds
    speed = 0.0
    look.play("quieto", 1.6, 0.25)


func _enter(next: Phase) -> void:
    phase = next
    phase_time = 0.0
    _landed = false
    look.pose.mouth = 0.0


## Queda en manos de una escena de la sala: no decide nada hasta que lo suelten con scan() o lo mande a enganchar un cuerpo.
func hold_for_scene() -> void:
    _enter(Phase.SCENE)
    speed = 0.0


func _set_solid(on: bool) -> void:
    collision_layer = 8 if on else 0
    collision_mask = (1 | 2) if on else 0


# --- Cada cuadro -----------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
    if phase in [Phase.WAIT, Phase.SCENE] or player == null:
        return
    phase_time += delta
    grace = maxf(grace - delta, 0.0)
    _immune = maxf(_immune - delta, 0.0)
    _cooldown = maxf(_cooldown - delta, 0.0)
    _charge_wait = maxf(_charge_wait - delta, 0.0)
    _hurt = maxf(_hurt - data.damage_decay * delta, 0.0)
    look.heat = move_toward(look.heat, clampf(speed / data.run_speed, 0.3, 1.0), delta)
    look.pose.gaze = player.global_position + Vector3.UP * 1.4 if phase in [Phase.SCAN, Phase.HUNT, Phase.RECOVER, Phase.WARN] else Vector3.INF
    look.pose.stride = speed if phase in [Phase.STRIKE, Phase.WARN, Phase.RECOVER, Phase.KNEEL, Phase.STUNNED] else 0.0
    match phase:
        Phase.ENTER: _tick_enter(delta)
        Phase.DROP: _tick_drop(delta)
        Phase.SCAN: _tick_scan(delta)
        Phase.HUNT: _tick_hunt(delta)
        Phase.STRIKE: _tick_strike(delta)
        Phase.RECOVER: _tick_recover(delta)
        Phase.WARN: _tick_warn(delta)
        Phase.CHARGE: _tick_charge(delta)
        Phase.STUNNED: _tick_down(delta, data.stun_time)
        Phase.KNEEL: _tick_down(delta, data.kneel_time)
        Phase.GRAB: grab.tick(delta)


func _tick_enter(delta: float) -> void:
    var goal := _entry[1]
    var to := goal - global_position
    var step := speed * delta
    if to.length() > step:
        global_position += to.normalized() * step
        look.pose.stoop = clampf((to.length() - 0.5) / 0.8, 0.0, 1.0)
        return
    global_position = goal
    look.pose.stoop = 0.0
    _set_solid(true)
    scan(maxf(grace, 0.4))


func _tick_drop(delta: float) -> void:
    velocity.y -= GRAVITY * delta
    global_position += Vector3(_heading.x, velocity.y, _heading.z) * delta
    if global_position.y > _spot.y:
        return
    global_position = _spot
    velocity = Vector3.ZERO
    look.play("enganchar", 1.0, 0.0, 1.5)
    _set_solid(true)
    Sfx.play("brick_thud", global_position, 5.0, 0.02, 0.6)
    Sfx.play("heavy_step", global_position, 4.0, 0.02, 0.6)
    Sfx.play("gate_chain", global_position + Vector3.UP, -2.0, 0.05, 0.9)
    MOVES.dust(get_parent(), global_position + Vector3.UP * 0.2, 1.6)
    Input.vibrate_handheld(260)
    _enter(Phase.RECOVER)
    _cooldown = 1.2
    landed.emit()


func _tick_scan(delta: float) -> void:
    _turn_to(player.global_position - global_position, data.turn_standing * 0.6, delta)
    _settle(delta)
    if _cooldown <= 0.0:
        Sfx.play("creature_scream_far", global_position + Vector3.UP * 2.2, 0.0, 0.05, 0.8)
        look.pose.mouth = 1.0
        _enter(Phase.HUNT)


func _tick_hunt(delta: float) -> void:
    if phase_time > 0.7:
        look.pose.mouth = 0.0
    var to := player.global_position - global_position
    var gap := Vector2(to.x, to.z).length()
    var off := absf(angle_difference(look.rotation.y, atan2(to.x, to.z)))
    var level := absf(to.y) < LEVEL
    if level and gap < data.strike_start + speed * 0.1 and off < deg_to_rad(38.0) and _may_attack() and _sees_player():
        _enter(Phase.STRIKE)
        look.play("golpe", 1.15, 0.1, 0.0)
        Sfx.play("throw_whoosh", global_position + Vector3.UP * 2.0, -4.0, 0.05, 0.55)
        Sfx.play("creature_breath", global_position + Vector3.UP * 2.0, 2.0, 0.06, 0.9)
        return
    var spent := player.get_condition() == "Peligro"   # en las últimas: él corre menos y no embiste
    if can_charge and not spent and level and _charge_wait <= 0.0 and off < deg_to_rad(16.0) and gap > data.charge_min and gap < data.charge_max \
            and speed > 2.0 and _may_attack() and _sees_player() and nav.ready and nav.clear_line(global_position, player.global_position, false):
        _enter(Phase.WARN)
        look.play("golpe", 0.42, 0.2, 0.05)
        look.pose.mouth = 1.0
        Sfx.play("creature_roar_far", global_position + Vector3.UP * 2.0, 5.0, 0.03, 1.0)
        return
    var top: float = data.run_speed
    var close := level and gap < 1.6 and _sees_player()
    if player.is_down() or not player.is_alive() or (level and gap < 1.5):
        top = data.walk_speed if gap > 1.2 or not close else 0.0
    if spent:
        top *= data.mercy_factor
    MOVES.shove(self)
    _advance(delta, to if close else _wish(delta, to), top)   # encima de ella la mira a ella, no al camino
    look.pose.stoop = 1.0 if nav.ready and nav.headroom(global_position) < 2.62 else 0.0


func _tick_strike(delta: float) -> void:
    var to := player.global_position - global_position
    if phase_time < data.strike_windup:
        _turn_to(to, 70.0, delta)
        speed = move_toward(minf(speed, 3.0), 0.7, 3.4 * delta)
        _slide(delta)
        return
    speed = move_toward(speed, 0.0, 10.0 * delta)
    _slide(delta)
    if not _landed:
        _landed = true
        if _blow_connects(to, data.strike_reach, data.strike_half_angle):
            MOVES.connect_blow(self)
            return
        Sfx.play("impact_metal", global_position + facing() * 1.4, 1.0, 0.06, 0.7)
        _cooldown = data.recover_miss
    if phase_time > data.strike_windup + 0.35:
        var wait := _cooldown
        _enter(Phase.RECOVER)
        _cooldown = maxf(wait, 0.3)


func _tick_recover(delta: float) -> void:
    _settle(delta)
    if phase_time > 0.75:
        _turn_to(player.global_position - global_position, data.turn_standing * 0.45, delta)
        look.play("quieto", 1.4, 0.35)
    if _cooldown <= 0.0:
        _enter(Phase.HUNT)


func _tick_warn(delta: float) -> void:
    _settle(delta)
    if phase_time < data.charge_warning * 0.7:
        _turn_to(player.global_position - global_position, 120.0, delta)
    if phase_time >= data.charge_warning:
        _heading = facing()
        _enter(Phase.CHARGE)
        speed = 2.5


func _tick_charge(delta: float) -> void:
    speed = move_toward(speed, data.charge_speed, 9.0 * delta)
    var before := global_position
    velocity = Vector3(_heading.x * speed, velocity.y - GRAVITY * delta, _heading.z * speed)
    MOVES.shove(self)
    move_and_slide()
    look.move(speed)
    var to := player.global_position - global_position
    if _blow_connects(to, 1.25, 75.0):
        _charge_wait = data.charge_cooldown
        MOVES.connect_blow(self)
        return
    var gone := Vector2(global_position.x - before.x, global_position.z - before.z).length()
    if phase_time > 0.15 and gone < speed * delta * 0.45:
        _charge_wait = data.charge_cooldown
        speed = 0.0
        stun()
    elif phase_time > 2.4 or to.dot(_heading) < -2.5:
        _charge_wait = data.charge_cooldown
        _enter(Phase.HUNT)


## De rodillas o aturdido: baja, se queda resollando y se para.
func _tick_down(delta: float, seconds: float) -> void:
    _settle(delta)
    var at: float = look.clip_time()
    if phase_time < seconds:
        if at >= 1.45:
            look.play("enganchar", 0.12 if fmod(phase_time, 1.6) < 0.8 else -0.12)
        if phase_time > 0.8:
            look.pose.mouth = 0.4 + 0.3 * sin(phase_time * 5.0)
    elif look.anim.speed_scale <= 0.2:
        look.play("enganchar", 1.7, 0.1, maxf(at, 1.9))
        Sfx.play("creature_breath", global_position + Vector3.UP * 2.0, 0.0, 0.05, 0.85)
    elif at >= 3.3:
        _immune = data.kneel_immunity
        _hurt = 0.0
        scan(0.35)


# --- Moverse ---------------------------------------------------------------------------------------------------------

func _may_attack() -> bool:
    return grace <= 0.0 and _cooldown <= 0.0 and player.can_be_hit() and not player.controls_locked \
            and not SceneLoader.is_busy() and not Dialogue.is_open()


## Tres líneas (al centro y a cada hombro): un poste delgado entremedio no la esconde ni lo deja parado mirándola.
func _sees_player() -> bool:
    var from := global_position + Vector3.UP * 1.3
    var to := player.global_position + Vector3.UP * 1.1
    var side := (to - from).cross(Vector3.UP).normalized() * 0.24
    for shift: Vector3 in [Vector3.ZERO, side, -side]:
        if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from + shift, to + shift, 1)).is_empty():
            return true
    return false


func _blow_connects(to: Vector3, reach: float, half_angle: float) -> bool:
    return absf(to.y) < LEVEL and Vector2(to.x, to.z).length() <= reach and player.can_be_hit() and not SceneLoader.is_busy() \
            and absf(angle_difference(look.rotation.y, atan2(to.x, to.z))) < deg_to_rad(half_angle) and _sees_player()


## Rumbo hacia Isabella: derecho si no hay nada entremedio, si no por el camino de la grilla.
func _wish(delta: float, to: Vector3) -> Vector3:
    if not nav.ready:
        path_left = to.length()
        return to
    _repath -= delta
    if _repath <= 0.0:
        _repath = REPATH
        _path = nav.path(global_position, player.global_position)
        path_left = 0.0
        for i in range(1, _path.size()):
            path_left += _path[i - 1].distance_to(_path[i])
        _index = MOVES.farthest_visible(nav, global_position, _path, LOOK_AHEAD)
    if _path.is_empty() or (path_left < 1.2 and absf(to.y) < LEVEL):
        return to
    while _index < _path.size() - 1 and Vector2(_path[_index].x - global_position.x, _path[_index].z - global_position.z).length() < 0.4:
        _index += 1
    return _path[_index] - global_position


func _turn_to(direction: Vector3, degrees_per_second: float, delta: float) -> float:
    if Vector2(direction.x, direction.z).length() < 0.05:
        return 0.0
    var target := atan2(direction.x, direction.z)
    var most := deg_to_rad(degrees_per_second) * delta
    look.rotation.y += clampf(angle_difference(look.rotation.y, target), -most, most)
    return absf(angle_difference(look.rotation.y, target))


## Avanza hacia donde mira el cuerpo y gira con límite: rápido en línea recta, torpe en las curvas.
func _advance(delta: float, wish: Vector3, top: float) -> void:
    var turn := lerpf(data.turn_standing, data.turn_running, clampf(speed / data.run_speed, 0.0, 1.0))
    var off := _turn_to(wish, turn, delta)
    var goal := top * clampf(1.0 - (off - 0.12) / deg_to_rad(70.0), 0.0, 1.0)
    speed = move_toward(speed, goal, (data.acceleration if goal > speed else data.brake) * delta)
    var before := global_position
    _slide(delta)
    var gone := Vector2(global_position.x - before.x, global_position.z - before.z).length() / delta
    if gone < 0.25 and off > 0.25:
        look.play("caminar", 1.2)   # gira en el sitio dando pasos
    else:
        look.move(minf(gone, speed + 0.05))
    # Trabado contra algo: camino nuevo y vuelta a partir.
    _stuck = _stuck + delta if top > 1.0 and gone < 0.3 and off < 0.4 else 0.0
    if _stuck > 0.7:
        _stuck = 0.0
        speed = 0.0
        _repath = 0.0
        MOVES.unstick(self)


func _slide(delta: float) -> void:
    var forward := facing()
    velocity = Vector3(forward.x * speed, 0.0 if is_on_floor() else velocity.y - GRAVITY * delta, forward.z * speed)
    move_and_slide()


## Frena donde está.
func _settle(delta: float) -> void:
    speed = move_toward(speed, 0.0, data.brake * delta)
    _slide(delta)
