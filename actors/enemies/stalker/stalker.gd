class_name Stalker
extends CharacterBody3D
## Skull, el perseguidor del capítulo 2. Camina detrás de Isabella, lento y sin parar; pega con el gancho, donde hay espacio se detiene,
## abre los brazos, grita y se le va encima, y cae de rodillas si recibe mucho daño seguido, pero no muere. De entrar y salir de las salas se encarga
## systems/pursuit.gd; de cómo llega, stalker_entrance.gd; de lo que se ve y se oye, stalker_look.gd; de caminar, stalker_walk.gd; de pegar,
## stalker_attacks.gd; de apurar y de los latidos, stalker_pressure.gd; de los cuerpos que engancha, stalker_grab.gd; de no dejarla encerrada, stalker_way_out.gd; de no
## taparla en pantalla, stalker_lens.gd.

signal fell_to_knees
signal roared
signal landed

## SCENE: lo maneja una escena de la sala (stalker_arrival.gd, stalker_train.gd).
enum Phase { WAIT, ENTER, FALL, SCAN, ROAR, HUNT, STRIKE, RECOVER, WARN, CHARGE, STUNNED, KNEEL, GRAB, SCENE }

const LOOK := preload("res://actors/enemies/stalker/stalker_look.gd")
const GRAB := preload("res://actors/enemies/stalker/stalker_grab.gd")
const MOVES := preload("res://actors/enemies/stalker/stalker_moves.gd")
const WALK := preload("res://actors/enemies/stalker/stalker_walk.gd")
const ATTACKS := preload("res://actors/enemies/stalker/stalker_attacks.gd")
const ENTRANCE := preload("res://actors/enemies/stalker/stalker_entrance.gd")
const WAY_OUT := preload("res://actors/enemies/stalker/stalker_way_out.gd")
const PRESSURE := preload("res://actors/enemies/stalker/stalker_pressure.gd")
const LENS := preload("res://actors/enemies/stalker/stalker_lens.gd")
const DATA := preload("res://data/enemies/stalker.tres")
const GRAVITY := 18.0
const RADIUS := 0.45
const HEIGHT := 2.2
## Lo que ocupa de verdad (hombros y brazos): Isabella choca aquí y no contra el cilindro angosto con que él pasa por las puertas.
const BODY_RADIUS := 0.62
## Con más desnivel que esto no se tocan (escalera, altillo).
const LEVEL := 0.95

var data: Resource = DATA
var player: Player
var nav: RefCounted
var look: Node3D
var grab: RefCounted
var walk: RefCounted
var attacks: RefCounted
var entrance: RefCounted
var way_out: RefCounted
var lens: RefCounted
var pressure: RefCounted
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
var _bulk: AnimatableBody3D
var _hurt := 0.0
var _immune := 0.0
## Segundos para volver a abrir los brazos y gritar al llegar.
var _roar_wait := 0.0


func _init() -> void:
    name = "Stalker"
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = RADIUS
    capsule.height = HEIGHT
    shape.shape = capsule
    shape.position.y = HEIGHT * 0.5 + 0.02
    add_child(shape)
    _bulk = AnimatableBody3D.new()
    _bulk.sync_to_physics = false
    _bulk.collision_mask = 0
    var wide := CollisionShape3D.new()
    var cylinder := CylinderShape3D.new()
    cylinder.radius = BODY_RADIUS
    cylinder.height = HEIGHT
    wide.shape = cylinder
    wide.position.y = HEIGHT * 0.5
    _bulk.add_child(wide)
    add_child(_bulk)


func _ready() -> void:
    add_to_group("enemies")
    look = LOOK.new()
    add_child(look)
    grab = GRAB.new(self)
    walk = WALK.new(self)
    attacks = ATTACKS.new(self)
    entrance = ENTRANCE.new(self)
    way_out = WAY_OUT.new(self)
    lens = LENS.new(self)
    pressure = PRESSURE.new(self)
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


## El pecho donde está de verdad (de rodillas queda más abajo): hacia ahí van el arma y la cara de ella.
func get_aim_point() -> Vector3:
    return Vector3(global_position.x, look.bone_transform("spine_03").origin.y, global_position.z)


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
    if _immune > 0.0 or phase in [Phase.ENTER, Phase.FALL]:
        return
    _hurt += damage * (data.heavy_factor if impact == "heavy" else 1.0)
    if _hurt >= data.kneel_damage:
        kneel()


func kneel() -> void:
    _hurt = 0.0
    _enter(Phase.KNEEL)
    way_out.plan()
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
    Sfx.vibrate(160)


# --- Llegadas (las pide el director) ---------------------------------------------------------------------------------

## Entra caminando por una puerta: `points` va del otro lado del muro al interior.
func enter_by_door(points: Array[Vector3], rest: float) -> void:
    entrance.by_door(points, rest)


## Llega caminando desde un punto fuera de la vista hasta `goal`; ahí se detiene y grita.
func walk_in(from: Vector3, goal: Vector3) -> void:
    var points: Array[Vector3] = [from, goal]
    entrance.by_door(points, data.entry_grace)
    look.pose.stoop = 0.0


## Cae de arriba en `spot`. Con `roars`, se endereza y grita (parte detrás de ella recién al bajar los brazos).
func fall_in(spot: Vector3, roars := true) -> void:
    entrance.from_above(spot, roars)


## Ya estaba en la sala (ella volvió sobre sus pasos): lo piensa un segundo y sigue.
func appear_at(spot: Vector3, rest := 1.0) -> void:
    global_position = spot
    visible = true
    _set_solid(true)
    face(player.global_position - spot)
    grace = rest
    scan(rest)


## Se planta, abre los brazos y grita. Después parte detrás de ella.
func roar(rate := 1.12) -> void:
    _enter(Phase.ROAR)
    speed = 0.0
    _roar_wait = 25.0
    look.roar(rate)


## Se detiene y la busca con la cabeza. Después persigue.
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
    _bulk.collision_layer = Player.BIG_BODIES if on else 0


# --- Cada cuadro -----------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
    if phase in [Phase.WAIT, Phase.SCENE] or player == null:
        lens.back()
        return
    phase_time += delta
    if phase != Phase.GRAB:
        lens.tick(delta)
    grace = maxf(grace - delta, 0.0)
    _immune = maxf(_immune - delta, 0.0)
    cooldown = maxf(cooldown - delta, 0.0)
    pressure.tick(delta)
    attacks.charge_wait = maxf(attacks.charge_wait - delta, 0.0)
    _roar_wait = maxf(_roar_wait - delta, 0.0)
    _hurt = maxf(_hurt - data.damage_decay * delta, 0.0)
    look.heat = move_toward(look.heat, 1.0 if phase in [Phase.FALL, Phase.ROAR, Phase.WARN, Phase.CHARGE] else 0.4, delta * 1.5)
    look.pose.gaze = player.global_position + Vector3.UP * 1.4 if phase in [Phase.SCAN, Phase.HUNT, Phase.RECOVER] else Vector3.INF
    look.pose.stride = speed if phase in [Phase.STRIKE, Phase.WARN, Phase.RECOVER, Phase.KNEEL, Phase.STUNNED] else 0.0
    match phase:
        Phase.ENTER: entrance.tick_walk(delta)
        Phase.FALL: entrance.tick_fall(delta)
        Phase.SCAN: _tick_scan(delta)
        Phase.ROAR: _tick_roar(delta)
        Phase.HUNT: _tick_hunt(delta)
        Phase.STRIKE: attacks.tick_strike(delta)
        Phase.RECOVER: _tick_recover(delta)
        Phase.WARN: attacks.tick_warn(delta)
        Phase.CHARGE: attacks.tick_charge(delta)
        Phase.STUNNED: _tick_down(delta, data.stun_time)
        Phase.KNEEL: _tick_down(delta, data.kneel_time)
        Phase.GRAB: grab.tick(delta)


func _tick_scan(delta: float) -> void:
    walk.turn_to(player.global_position - global_position, data.turn_standing * 0.6, delta)
    walk.settle(delta)
    if cooldown <= 0.0:
        Sfx.play("creature_breath", global_position + Vector3.UP * 2.2, 2.0, 0.05, 0.8)
        _enter(Phase.HUNT)


func _tick_roar(delta: float) -> void:
    if phase_time < 0.9:
        walk.turn_to(player.global_position - global_position, data.turn_standing * 0.5, delta)
    walk.settle(delta)
    if look.roar_over():
        attacks.charge_wait = maxf(attacks.charge_wait, data.charge_cooldown * 0.4)   # recién gritó: no vuelve a gritar pegado para embestir
        roared.emit()
        if phase == Phase.ROAR:
            _enter(Phase.HUNT)


func _tick_hunt(delta: float) -> void:
    var to := player.global_position - global_position
    var gap := Vector2(to.x, to.z).length()
    var level := absf(to.y) < LEVEL
    var spent := player.get_condition() == "Peligro"   # en las últimas: no se le va encima
    if attacks.try_start(to, gap, spent):
        return
    var top: float = pressure.pace(gap)
    var close: bool = level and gap < 1.6 and attacks.sees_player()
    if close and gap < 1.2:
        top = 0.0
    elif path_left > data.unseen_from and not look.on_screen():
        top = maxf(top, data.unseen_speed)
    MOVES.shove(self)
    walk.advance(delta, to if close else walk.wish(delta, to), top)   # encima de ella la mira a ella, no al camino
    look.pose.stoop = 1.0 if nav.ready and nav.headroom(global_position) < 2.62 else 0.0


func _tick_recover(delta: float) -> void:
    if phase_time > 0.45:
        way_out.step(delta)
    else:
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
        scan(0.7)
