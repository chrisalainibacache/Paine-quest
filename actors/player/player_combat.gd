class_name PlayerCombat
extends Node
## Arma de Isabella: apuntar (mantener), disparar, munición y recarga.
## Como en RE: mientras apunta no camina; el auto-apuntado elige al infectado
## más cercano frente a ella que esté a la vista. El arma equipada y las balas
## de reserva vienen de la mochila (GameState).

signal ammo_changed(clip: int, reserve: int)
signal aiming_changed(aiming: bool)
signal target_changed(target: Node3D)

const HELD_WEAPON_SCENE := preload("res://actors/player/held_weapon.tscn")
const FOOTSTEPS := preload("res://actors/player/footsteps.gd")
const HEARING := preload("res://actors/enemies/infected_hearing.gd")
const RELOAD_ARMS := preload("res://actors/player/reload_arms.gd")
const RECOIL_KICK := preload("res://actors/player/recoil_kick.gd")
const WEAPON_HOLD := preload("res://actors/player/weapon_hold.gd")
const AIM_TURN_SPEED := 16.0
const RETARGET_INTERVAL := 0.2

## Arma equipada (null = Isabella no tiene arma y no puede apuntar).
var weapon: WeaponData
var clip := 0
## Balas de reserva: las que hay en la mochila.
var reserve: int:
    get:
        if weapon == null or weapon.ammo_item == null:
            return 0
        return GameState.inventory.count_of(weapon.ammo_item)
var aiming := false
var target: Node3D
var reloading := false

@onready var player: Player = get_parent()
## Arma visible en la mano derecha (cambia al equipar otra).
var held: Node3D
var _hand: BoneAttachment3D
## Culatazo visible en el cuerpo (recoil_kick.gd, hijo del esqueleto).
var _recoil: SkeletonModifier3D
var _held_weapon: WeaponData
var _fire_timer := 0.0
var _reload_timer := 0.0
var _retarget_timer := 0.0

func _ready() -> void:
    GameState.inventory.changed.connect(_emit_ammo)
    sync_from_state()
    _attach_hand.call_deferred()

## Toma el arma equipada y la munición del cargador desde GameState.
func sync_from_state() -> void:
    var previous_weapon := weapon
    var item := GameState.equipped
    weapon = item.weapon if item else null
    if previous_weapon != weapon:
        cancel_actions()
    clip = clampi(GameState.clip, 0, weapon.clip_size) if weapon else 0
    GameState.clip = clip
    _reload_timer = 0.0
    _emit_ammo()
    _refresh_held()

## Cancela apuntado y recarga al morir o cambiar de arma.
func cancel_actions() -> void:
    var was_aiming := aiming
    aiming = false
    _cancel_reload()
    _set_target(null)
    if held:
        held.visible = false
    if was_aiming:
        aiming_changed.emit(false)

## Interrumpe una recarga sin consumir munición.
func cancel_reload() -> void:
    _cancel_reload()

func _cancel_reload() -> void:
    reloading = false
    _reload_timer = 0.0
    if held:
        held.visible = aiming

func has_weapon() -> bool:
    return weapon != null

func _emit_ammo() -> void:
    ammo_changed.emit(clip, reserve)

func _attach_hand() -> void:
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    if skeleton == null:
        push_warning("No se encontró GeneralSkeleton para montar el arma.")
        return
    skeleton.add_child(RELOAD_ARMS.new().setup(player, skeleton))   # primero: lo demás se suma encima
    _recoil = RECOIL_KICK.new().setup(player, skeleton)
    skeleton.add_child(_recoil)
    const RIGHT_HAND_BONE := "RightHand"
    if skeleton.find_bone(RIGHT_HAND_BONE) < 0:
        push_warning("El esqueleto no tiene el hueso %s." % RIGHT_HAND_BONE)
        return
    _hand = BoneAttachment3D.new()
    _hand.name = "WeaponHandAttachment"
    _hand.bone_name = RIGHT_HAND_BONE
    skeleton.add_child(_hand)
    _refresh_held()

## Pone en la mano el modelo del arma equipada.
func _refresh_held() -> void:
    if _hand == null or _held_weapon == weapon:
        return
    if held:
        held.queue_free()
        held = null
    _held_weapon = weapon
    if weapon == null:
        return
    if weapon.held_scene:
        held = weapon.held_scene.instantiate()
        _hand.add_child(held)
    else:
        held = HELD_WEAPON_SCENE.instantiate()
        _hand.add_child(held)
        held.setup(weapon)
    WEAPON_HOLD.fit(held, weapon)
    held.visible = aiming or reloading


## Plantada: apuntando no camina. Mientras recarga sí, aunque siga apretado APUNTAR.
func is_planted() -> bool:
    return aiming and not reloading


## Avance de la recarga (0 a 1).
func reload_progress() -> float:
    return clampf(1.0 - _reload_timer / weapon.reload_time, 0.0, 1.0) if reloading and weapon != null else 1.0

func _physics_process(delta: float) -> void:
    _fire_timer = maxf(_fire_timer - delta, 0.0)
    var can_act := weapon != null and player.is_alive() and not player.controls_locked and not player.is_down()

    if reloading:
        if not can_act:
            _cancel_reload()
        else:
            _reload_timer -= delta
            if _reload_timer <= 0.0:
                _finish_reload()

    var want_aim := can_act and Input.is_action_pressed(&"aim")
    if want_aim != aiming:
        aiming = want_aim
        if aiming:
            _retarget_timer = 0.0
        else:
            _set_target(null)
            player.end_shoot_action()
        aiming_changed.emit(aiming)
    if held:
        held.visible = aiming or reloading

    if not aiming:
        return
    _retarget_timer -= delta
    if _retarget_timer <= 0.0 or (target and not target.is_alive()):
        _retarget_timer = RETARGET_INTERVAL
        _set_target(_find_target())
    if target and not (reloading and player.is_going_somewhere()):   # recargando puede arrancar: mira hacia donde camina
        var to_target := target.global_position - player.global_position
        player.face_direction(to_target, AIM_TURN_SPEED * delta)

    if Input.is_action_just_pressed(&"fire") and _fire_timer <= 0.0 and not reloading:
        _fire()

func _fire() -> void:
    if weapon == null or not player.is_alive() or not aiming or reloading:
        return
    var firing_weapon := weapon
    _fire_timer = firing_weapon.fire_interval
    if clip <= 0:
        if reserve > 0:
            _start_reload()
        else:
            Sfx.play("click", null, -4.0)
        return
    for shot in firing_weapon.burst:
        if not _can_fire_burst(firing_weapon):
            break
        if shot > 0:
            await get_tree().create_timer(0.09).timeout
        if not _can_fire_burst(firing_weapon) or not _fire_one(firing_weapon):
            break
    if weapon == firing_weapon and clip == 0 and reserve > 0:
        get_tree().create_timer(0.35).timeout.connect(func() -> void:
            if weapon == firing_weapon and player.is_alive():
                _start_reload()
        )

func _can_fire_burst(firing_weapon: WeaponData) -> bool:
    return weapon == firing_weapon and clip > 0 and aiming and not reloading \
            and player.is_alive() and not player.controls_locked

func _fire_one(used_weapon: WeaponData) -> bool:
    if used_weapon == null or weapon != used_weapon or clip <= 0 or not aiming \
            or reloading or not player.is_alive() or player.controls_locked:
        return false
    clip = maxi(clip - 1, 0)
    GameState.clip = clip
    _emit_ammo()
    Sfx.play(used_weapon.sound, player.global_position + Vector3.UP * 1.3, 2.0)
    HEARING.shot_fired(get_tree(), player.global_position, used_weapon.noise_range)
    player.play_action("Pistol_Shoot", 0.35)
    if _recoil:
        _recoil.kick(used_weapon.recoil, used_weapon.recoil_time, used_weapon.recoil_step)
    if held and held.has_method("flash"):
        held.flash()
    var origin := player.global_position + Vector3.UP * 1.35
    if used_weapon.explosive_radius > 0.0:
        _launch(origin, used_weapon)
        return true
    if target and is_instance_valid(target) and target.is_alive() \
            and _has_line_of_sight(origin, target.get_aim_point()):
        var point: Vector3 = target.get_aim_point() + Vector3(randf_range(-0.1, 0.1), randf_range(-0.15, 0.1), randf_range(-0.1, 0.1))
        var distance := origin.distance_to(point)
        target.take_hit(used_weapon.damage_at(distance), origin, point, used_weapon.stagger_chance,
                used_weapon.pellets_at(distance, 0.0), used_weapon.burst > 1, used_weapon.impact)
        if used_weapon.spread_degrees > 0.0:
            _spread_hit(origin, point, used_weapon)
    else:
        FOOTSTEPS.shot_impact(player, origin, player.get_forward())  # sin blanco: rebote en el muro
    return true

## Perdigones: alcanza a los demás infectados dentro del cono, con el daño según su distancia.
func _spread_hit(origin: Vector3, aim_point: Vector3, used_weapon: WeaponData) -> void:
    var axis := aim_point - origin
    axis.y = 0.0
    if axis.length() < 0.01:
        return
    for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
        if enemy == target or not enemy.is_alive():
            continue
        var to_enemy: Vector3 = enemy.get_aim_point() - origin
        to_enemy.y = 0.0
        var distance := to_enemy.length()
        if distance < 0.01 or distance > used_weapon.max_range:
            continue
        var off_angle := rad_to_deg(axis.angle_to(to_enemy))
        if off_angle > used_weapon.spread_degrees:
            continue
        if absf(enemy.global_position.y - player.global_position.y) > 1.3 or not _has_line_of_sight(origin, enemy.get_aim_point()):
            continue
        # Los perdigones del centro del cono le pegan en el hombro que da hacia la línea de tiro: de ahí sale el giro del cuerpo.
        var toward_axis: Vector3 = -(to_enemy - axis.normalized() * to_enemy.dot(axis.normalized())).normalized()
        var shoulder: Vector3 = enemy.get_aim_point() + toward_axis * 0.25
        enemy.take_hit(used_weapon.damage_at(distance), origin, shoulder, used_weapon.stagger_chance,
                used_weapon.pellets_at(distance, off_angle), used_weapon.burst > 1, used_weapon.impact)

## Granada o cohete: vuela hasta el blanco (o hasta lo primero que choque) y explota.
func _launch(origin: Vector3, used_weapon: WeaponData) -> void:
    var muzzle: Vector3 = held.get_muzzle_position() if held and held.has_method("get_muzzle_position") else origin
    var aim: Vector3 = target.get_aim_point() if target else origin + player.get_forward() * used_weapon.max_range
    var query := PhysicsRayQueryParameters3D.create(muzzle, aim)
    query.collision_mask = 1
    var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
    var impact: Vector3 = hit.position if not hit.is_empty() else aim
    var is_rocket := used_weapon.explosive_radius >= 3.5
    Projectile.launch(player.get_parent(), muzzle, impact, used_weapon.projectile_speed, is_rocket, _explode.bind(used_weapon))

func _explode(at: Vector3, used: WeaponData) -> void:
    if not is_inside_tree():
        return
    Explosion.spawn(player.get_parent(), at, used.explosive_radius)
    for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
        if not enemy.is_alive():
            continue
        var distance: float = enemy.get_aim_point().distance_to(at)
        if distance > used.explosive_radius:
            continue
        var falloff: float = 1.0 - distance / used.explosive_radius * 0.6
        enemy.take_hit(maxi(roundi(used.damage * falloff), 1), at, enemy.get_aim_point(), 1.0, 1, false, "heavy")
    # Muy cerca, la explosión también alcanza a Isabella.
    if player.global_position.distance_to(at) < used.explosive_radius * 0.5:
        player.take_damage(25, at)

func _start_reload() -> void:
    if weapon == null or reloading or reserve <= 0 or clip >= weapon.clip_size \
            or not player.is_alive() or player.controls_locked:
        return
    reloading = true
    _reload_timer = weapon.reload_time
    Sfx.play("reload", null, -3.0)

func _finish_reload() -> void:
    if weapon == null or not player.is_alive():
        _cancel_reload()
        return
    var needed := maxi(weapon.clip_size - clip, 0)
    var loaded := GameState.inventory.take(weapon.ammo_item, needed)
    clip = clampi(clip + loaded, 0, weapon.clip_size)
    GameState.clip = clip
    _cancel_reload()
    _emit_ammo()

func _set_target(new_target: Node3D) -> void:
    if new_target == target:
        return
    target = new_target
    target_changed.emit(target)

## El infectado vivo más cercano frente a Isabella, a la vista y a distancia de tiro.
func _find_target() -> Node3D:
    var best: Node3D = null
    var best_score := INF
    var forward := player.get_forward()
    var origin := player.global_position + Vector3.UP * 1.35
    for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
        if not enemy.is_alive():
            continue
        var to_enemy := enemy.global_position - player.global_position
        to_enemy.y = 0.0
        var distance := to_enemy.length()
        if distance > weapon.max_range or distance < 0.01:
            continue
        var angle := rad_to_deg(forward.angle_to(to_enemy))
        # Al empezar a apuntar se acepta cualquier dirección (Isabella se gira hacia
        # él); ya apuntando, sólo cambia a otro dentro del cono frontal.
        if target != null and angle > weapon.aim_cone_degrees:
            continue
        if not _has_line_of_sight(origin, enemy.get_aim_point()):
            continue
        var score := distance + angle * 0.03
        if score < best_score:
            best_score = score
            best = enemy
    return best

func _has_line_of_sight(from: Vector3, to: Vector3) -> bool:
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.collision_mask = 1
    return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
