class_name Stalker
extends CharacterBody3D
## Skull, el perseguidor del capítulo 2. Busca a Isabella por la sala, corre más que ella en línea recta y dobla mal; pega con el gancho,
## embiste donde hay espacio y cae de rodillas si recibe mucho daño seguido, pero no muere. De entrar y salir de las salas se encarga
## systems/pursuit.gd; de lo que se ve y se oye, stalker_look.gd; de caminar, stalker_walk.gd; de pegar, stalker_attacks.gd; de los cuerpos
## que engancha, stalker_grab.gd.

signal fell_to_knees
signal landed

## SCENE: lo maneja una escena de la sala (stalker_arrival.gd, stalker_train.gd).
enum Phase { WAIT, ENTER, DROP, SCAN, HUNT, STRIKE, RECOVER, WARN, CHARGE, STUNNED, KNEEL, GRAB, SCENE }

const LOOK := preload("res://actors/enemies/stalker/stalker_look.gd")
const GRAB := preload("res://actors/enemies/stalker/stalker_grab.gd")
const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")
const WALK := preload("res://actors/enemies/stalker/stalker_walk.gd")
const ATTACKS := preload("res://actors/enemies/stalker/stalker_attacks.gd")
const DATA := preload("res://data/enemies/stalker.tres")
const GRAVITY := 18.0
const RADIUS := 0.45
const HEIGHT := 2.2
## Con más desnivel que esto no se tocan (escalera, altillo).
const LEVEL := 0.95

var data: Resource = DATA
var player: Player
var nav: RefCounted
var look: Node3D
var grab: RefCounted
var walk: RefCounted
var attacks: RefCounted
var phase := Phase.WAIT
var speed := 0.0
## Puede embestir en esta sala (hay largo y ancho).
var can_charge := false
## Metros que le faltan para llegar a Isabella (los usa el director para saber cuánto tarda en seguirla).
var path_left := 0.0
var phase_time := 0.0
var grace := 0.0
## Segundos que le faltan para poder pegar de nuevo.
var cooldown := 0.0
## El golpe en curso ya bajó.
var landed_blow := false
var _hurt := 0.0
var _immune := 0.0
var _heading := Vector3.ZERO
var _entry: Array[Vector3] = []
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
    walk = WALK.new(self)
    attacks = ATTACKS.new(self)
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
    cooldown = seconds
    speed = 0.0
    look.play("quieto", 1.6, 0.25)


func _enter(next: Phase) -> void:
    phase = next
    phase_time = 0.0
    landed_blow = false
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
    cooldown = maxf(cooldown - delta, 0.0)
    attacks.charge_wait = maxf(attacks.charge_wait - delta, 0.0)
    _hurt = maxf(_hurt - data.damage_decay * delta, 0.0)
    look.heat = move_toward(look.heat, clampf(speed / data.run_speed, 0.3, 1.0), delta)
    look.pose.gaze = player.global_position + Vector3.UP * 1.4 if phase in [Phase.SCAN, Phase.HUNT, Phase.RECOVER, Phase.WARN] else Vector3.INF
    look.pose.stride = speed if phase in [Phase.STRIKE, Phase.WARN, Phase.RECOVER, Phase.KNEEL, Phase.STUNNED] else 0.0
    match phase:
        Phase.ENTER: _tick_enter(delta)
        Phase.DROP: _tick_drop(delta)
        Phase.SCAN: _tick_scan(delta)
        Phase.HUNT: _tick_hunt(delta)
        Phase.STRIKE: attacks.tick_strike(delta)
        Phase.RECOVER: _tick_recover(delta)
        Phase.WARN: attacks.tick_warn(delta)
        Phase.CHARGE: attacks.tick_charge(delta)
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
    cooldown = 1.2
    landed.emit()


func _tick_scan(delta: float) -> void:
    walk.turn_to(player.global_position - global_position, data.turn_standing * 0.6, delta)
    walk.settle(delta)
    if cooldown <= 0.0:
        Sfx.play("creature_scream_far", global_position + Vector3.UP * 2.2, 0.0, 0.05, 0.8)
        look.pose.mouth = 1.0
        _enter(Phase.HUNT)


func _tick_hunt(delta: float) -> void:
    if phase_time > 0.7:
        look.pose.mouth = 0.0
    var to := player.global_position - global_position
    var gap := Vector2(to.x, to.z).length()
    var level := absf(to.y) < LEVEL
    var spent := player.get_condition() == "Peligro"   # en las últimas: él corre menos y no embiste
    if attacks.try_start(to, gap, spent):
        return
    var top: float = data.run_speed
    var close: bool = level and gap < 1.6 and attacks.sees_player()
    if player.is_down() or not player.is_alive() or (level and gap < 1.5):
        top = data.walk_speed if gap > 1.2 or not close else 0.0
    if spent:
        top *= data.mercy_factor
    MOVES.shove(self)
    walk.advance(delta, to if close else walk.wish(delta, to), top)   # encima de ella la mira a ella, no al camino
    look.pose.stoop = 1.0 if nav.ready and nav.headroom(global_position) < 2.62 else 0.0


func _tick_recover(delta: float) -> void:
    walk.settle(delta)
    if phase_time > 0.75:
        walk.turn_to(player.global_position - global_position, data.turn_standing * 0.45, delta)
        look.play("quieto", 1.4, 0.35)
    if cooldown <= 0.0:
        _enter(Phase.HUNT)


func _tick_down(delta: float, seconds: float) -> void:
    if attacks.tick_down(delta, seconds):
        _immune = data.kneel_immunity
        _hurt = 0.0
        scan(0.35)
