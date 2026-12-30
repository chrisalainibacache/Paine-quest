extends RefCounted
## Control externo de Isabella durante una escena de encuentro, SIN tocar actors/player/player.gd. Con CinematicGuard activo el jugador
## ya no recibe entrada y queda en Idle; este componente (que mueve el director cada cuadro de física, DESPUÉS de Isabella)
## la hace caminar a una marca con move_and_collide (respeta muros y muebles), usa los clips Walk/Idle de siempre (play_action),
## hace sonar sus pasos, la gira hacia su interlocutor y le añade un GestureRig (mirada, respiración, gestos). `end()` lo deshace todo.
##   · Camina a 0,85 m/s (la velocidad natural medida del clip Walk a 1,0×: los pies no patinan).
##   · Gira como máximo 180°/s; solo avanza cuando ya mira (≤ 60°) hacia donde va. Nunca se teletransporta.
##   · Si choca durante 0,3 s seguidos se queda donde está (`blocked`): la conversación tolera ±0,5 m.

const RIG_SCRIPT := preload("res://actors/shared/gesture_rig.gd")
const WALK_SPEED := 0.85
const ARRIVE_DISTANCE := 0.08
const TURN_RATE := PI
const MOVE_ANGLE := deg_to_rad(60.0)
const BLOCKED_TIME := 0.3
const WALK_CLIP := "cony/Walk"
const MAX_WALK_TIME := 600.0

var player: Player
var rig: Node
var walking := false
var blocked := false
var steps_played := 0
var _target := Vector3.ZERO
var _speed := WALK_SPEED
var _face_point := Vector3.ZERO
var _facing := false
var _footsteps: Node
var _step_every := 0.5
var _step_left := 0.0
var _blocked_time := 0.0


func begin(isabella: Player) -> void:
    player = isabella
    _footsteps = player.get_node_or_null("Footsteps")
    var clip := player.anim.get_animation(WALK_CLIP) if player.anim.has_animation(WALK_CLIP) else null
    if clip != null and clip.length > 0.2:
        _step_every = clip.length / 2.0   # dos pasos por ciclo de caminar
    var skeletons := player.model.find_children("*", "Skeleton3D", true, false)
    if not skeletons.is_empty():
        rig = RIG_SCRIPT.new()
        rig.name = "GestureRig"
        (skeletons[0] as Skeleton3D).add_child(rig)
        rig.setup(player.model, skeletons[0] as Skeleton3D, 1)
        rig.set_life(true)


## Camina hasta `point` (plano XZ del mundo) a `speed` m/s. La llegada se lee en `walking` / `blocked`.
func walk_to(point: Vector3, speed: float = WALK_SPEED) -> void:
    _target = point
    _speed = speed
    walking = true
    blocked = false
    _blocked_time = 0.0
    _step_left = _step_every * 0.5
    player.play_action("Walk", MAX_WALK_TIME)
    player.anim.speed_scale = speed / WALK_SPEED


## Gira hacia un punto del mundo y se queda mirando de ese lado (el cuerpo; la mirada de la cabeza va con el rig).
func face_point(point: Vector3) -> void:
    _face_point = point
    _facing = true


func look_at_node(target: Node3D) -> void:
    if rig != null:
        rig.look_at_node(target)


func look_at_point(point: Vector3) -> void:
    if rig != null:
        rig.look_at_point(point)


func look_clear() -> void:
    if rig != null:
        rig.look_clear()


func gesture(gesture_name: String, side: int = 1, arg: Variant = null, hold: float = NAN) -> void:
    if rig != null:
        rig.play(gesture_name, side, arg, hold)


## ¿Está parada y mirando hacia su punto (±10°)? Para el estado SETTLING.
func is_settled() -> bool:
    if walking:
        return false
    if not _facing:
        return true
    return absf(angle_difference(player.model.rotation.y, _yaw_to(_face_point))) < deg_to_rad(10.0)


## Cada cuadro de física, después de Isabella (el director tiene process_physics_priority 10).
func step(delta: float) -> void:
    if player == null or not is_instance_valid(player):
        return
    if walking:
        _walk(delta)
    elif _facing:
        _turn_to(_yaw_to(_face_point), delta)


func _walk(delta: float) -> void:
    var to := _target - player.global_position
    to.y = 0.0
    var distance := to.length()
    if distance <= ARRIVE_DISTANCE:
        _stop_walking()
        return
    var dir := to / distance
    var yaw := atan2(dir.x, dir.z)
    _turn_to(yaw, delta)
    if absf(angle_difference(player.model.rotation.y, yaw)) > MOVE_ANGLE:
        return
    var wanted := minf(_speed * delta, distance)
    var hit := player.move_and_collide(dir * wanted)
    if hit != null and hit.get_travel().length() < wanted * 0.3:
        _blocked_time += delta
        if _blocked_time >= BLOCKED_TIME:
            blocked = true
            _stop_walking()
            return
    else:
        _blocked_time = 0.0
    _step_left -= delta
    if _step_left <= 0.0:
        _step_left = _step_every
        steps_played += 1
        if _footsteps != null and _footsteps.has_method("step"):
            _footsteps.call("step")


func _stop_walking() -> void:
    walking = false
    player.play_action("Idle", 0.05)


func _turn_to(yaw: float, delta: float) -> void:
    var diff := angle_difference(player.model.rotation.y, yaw)
    player.model.rotation.y += clampf(diff, -TURN_RATE * delta, TURN_RATE * delta)


func _yaw_to(point: Vector3) -> float:
    var d := point - player.global_position
    return atan2(d.x, d.z)


## Devuelve a Isabella a su control normal: sin caminar, sin gestos y con los huesos como los dejó la animación.
func end() -> void:
    if rig != null and is_instance_valid(rig):
        rig.disable()
        rig.queue_free()
    rig = null
    if player != null and is_instance_valid(player):
        if walking:
            player.play_action("Idle", 0.05)
        player.anim.speed_scale = 1.0
    walking = false
    _facing = false
