extends CharacterBody3D
## Leo, la gatita de Isabella. La sigue a una distancia cómoda, camina o corre
## según qué tan lejos quedó, y se queda sentada mirando cuando Isabella se detiene.
## Si hay un infectado cerca (aunque se esté haciendo el muerto), Leo lo mira
## y le bufa: es el aviso para el jugador.
## Ayuda escalonada: primero mira y maúlla hacia la pista, luego da una frase vaga
## tras 40 s sin progreso; la explicación explícita solo sale con el botón AYUDA.

const FOLLOW_DISTANCE := 1.3
const FLEE_DISTANCE := 3.6
## Velocidades naturales de cada marcha (m/s): salen de medir los pies apoyados en
## tools/bake_leo_animations.gd, así el speed_scale queda cerca de 1 y los pies no patinan.
const WALK_SPEED := 0.6
const TROT_SPEED := 1.3
const RUN_SPEED := 3.2
const TURN_SPEED := 8.0
const GRAVITY := 18.0
## Distancia a la que Leo nota a un infectado.
const WARN_RANGE := 5.5
const HISS_INTERVAL := 2.8
const SCAN_INTERVAL := 0.3
## Segundos quieta antes de sentarse y de echarse; cada cuánto se lame una pata sentada.
const SIT_AFTER := 2.5
const LIE_AFTER := 25.0
const GROOM_EVERY := Vector2(9.0, 16.0)
const ANIMATIONS := preload("res://assets/characters/leo/leo_animations.res")
const LeoLook := preload("res://actors/companion/leo_look.gd")
const LeoBody := preload("res://actors/companion/leo_body.gd")
## Segundos sin progreso antes de la señal no verbal de Leo.
const LOOK_HINT_DELAY := 6.0
## Segundos sin progreso antes de la pista vaga.
const VAGUE_HINT_DELAY := 40.0

## Guiando a Isabella por un camino (levels/kit/way_out.gd): cuántos metros va adelante, a qué velocidad y cada cuánto la llama
## (si Isabella se queda, cada vez menos: hasta cuatro veces más espaciado).
const LEAD_AHEAD := 3.0
const LEAD_SPEED := 4.6
const LEAD_CALL := 2.6

## Las pruebas automáticas lo apagan (los diálogos pausan el juego).
static var guide_enabled := true

@onready var model: Node3D = $Model

var target: Node3D
var _anim: AnimationPlayer
var _current := ""
## Infectado al que Leo le está bufando (null = tranquila).
var threat: Node3D
var _scan_timer := 0.0
var _hiss_timer := 0.0
var _hiss_anim_time := 0.0
## Pista a la que Leo mira (no camina hasta ella).
var _point_hint: Node3D
var _last_progress_revision := -1
var _no_progress_time := 0.0
var _vague_requested := false
var _vague_speaking := false
var _explaining := false
var _body: Node
var _speed := 0.0
## Segundos que lleva quieta (decide si se sienta o se echa) y estado de reposo actual.
var idle_time := 0.0
var _rest_state := "stand"
var _groom_timer := 10.0
## Quien le dice por dónde guiarla (way_out.gd); null = la sigue.
var _guide: Node3D
var _call_timer := 0.0
var _calls := 0


func _ready() -> void:
    add_to_group("leo")
    _last_progress_revision = GameState.progress_revision
    collision_layer = 4
    collision_mask = 1
    Player._make_textures_crisp(model)
    _anim = model.find_children("*", "AnimationPlayer", true, false)[0]
    # Las animaciones propias (galope, trote, sentada...) reemplazan a las del modelo.
    _anim.remove_animation_library(&"")
    _anim.add_animation_library(&"", ANIMATIONS)
    _anim.playback_default_blend_time = 0.2
    var skeletons := model.find_children("*", "Skeleton3D", true, false)
    if not skeletons.is_empty():
        var skeleton := skeletons[0] as Skeleton3D
        LeoLook.apply_fur(model)
        _body = LeoBody.new()
        skeleton.add_child(_body)
        _body.eye_material = LeoLook.add_eyes(skeleton)
        LeoLook.add_whiskers(skeleton)
    _play("Idle")


func is_alert() -> bool:
    return threat != null


func _physics_process(delta: float) -> void:
    _update_threat(delta)
    _update_hint_behavior(delta)
    var move := Vector3.ZERO
    if target:
        var to_target := target.global_position - global_position
        to_target.y = 0.0
        var distance := to_target.length()
        if target is Player and (target as Player).seized:   # Skull la tiene: Leo se aparta, no se queda al lado
            _speed = move_toward(_speed, RUN_SPEED if distance < FLEE_DISTANCE else 0.0, 9.0 * delta)
            move = -to_target / maxf(distance, 0.01) * _speed
        elif is_leading():
            move = _lead(delta)
        elif distance > FOLLOW_DISTANCE:
            var speed := WALK_SPEED
            if distance > FOLLOW_DISTANCE + 1.6:
                speed = RUN_SPEED
            elif distance > FOLLOW_DISTANCE + 0.5:
                speed = TROT_SPEED
            _speed = move_toward(_speed, minf(speed, (distance - FOLLOW_DISTANCE) * 4.0), 7.0 * delta)
            move = to_target / distance * _speed
        else:
            _speed = 0.0
    velocity.x = move.x
    velocity.z = move.z
    velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
    move_and_slide()

    var horizontal := Vector2(velocity.x, velocity.z).length()
    if horizontal > 0.1:
        model.rotation.y = lerp_angle(model.rotation.y, atan2(velocity.x, velocity.z), minf(TURN_SPEED * delta, 1.0))
    elif threat:
        var to_threat := threat.global_position - global_position
        model.rotation.y = lerp_angle(model.rotation.y, atan2(to_threat.x, to_threat.z), minf(TURN_SPEED * delta, 1.0))
    elif _point_hint and is_instance_valid(_point_hint):
        var to_hint := _point_hint.global_position - global_position
        model.rotation.y = lerp_angle(model.rotation.y, atan2(to_hint.x, to_hint.z), minf(TURN_SPEED * delta, 1.0))
    elif target:
        var to_cony := target.global_position - global_position
        model.rotation.y = lerp_angle(model.rotation.y, atan2(to_cony.x, to_cony.z), minf(TURN_SPEED * delta, 1.0))
    _update_animation(horizontal, delta)
    _update_body(horizontal)


## Va adelante de Isabella por el camino de `guide` hasta que la suelten (null). Lo que se corre por ahí lo dice way_out.gd.
func lead_by(guide: Node3D) -> void:
    _guide = guide


func is_leading() -> bool:
    return is_instance_valid(_guide)


## Corre por el camino hasta quedar unos metros más allá que Isabella; ahí la espera mirándola y la llama.
func _lead(delta: float) -> Vector3:
    var mine: float = _guide.along(global_position)
    var goal: float = minf(_guide.along(target.global_position) + LEAD_AHEAD, _guide.length())
    var to: Vector3 = _guide.at(mine) - global_position
    to.y = 0.0
    if to.length() < 0.5:   # ya está en el camino: sigue por él
        if mine >= goal - 0.2:
            _speed = 0.0
            _call_timer -= delta
            if _call_timer <= 0.0:
                _calls = mini(_calls + 1, 4)
                _call_timer = LEAD_CALL * _calls
                Sfx.play("meow", global_position + Vector3.UP * 0.3, -3.0, 0.08)
            return Vector3.ZERO
        to = _guide.at(minf(mine + 0.9, goal)) - global_position
        to.y = 0.0
        _calls = 0
    _speed = move_toward(_speed, LEAD_SPEED, 14.0 * delta)
    return to.normalized() * _speed


## Elige la animación: marcha según la velocidad real, o postura de reposo si está quieta.
func _update_animation(horizontal: float, delta: float) -> void:
    if horizontal > 0.15:
        idle_time = 0.0
        _rest_state = "stand"
        if horizontal > (TROT_SPEED + RUN_SPEED) * 0.5:
            _play("Gallop", clampf(horizontal / RUN_SPEED, 0.7, 1.25))
        elif horizontal > (WALK_SPEED + TROT_SPEED) * 0.5:
            _play("Trot", clampf(horizontal / TROT_SPEED, 0.7, 1.25))
        else:
            _play("Walk", clampf(horizontal / WALK_SPEED, 0.5, 1.6))
        return
    if threat:
        idle_time = 0.0
    else:
        idle_time += delta
    var wanted := "stand"
    if idle_time > LIE_AFTER:
        wanted = "lie"
    elif idle_time > SIT_AFTER:
        wanted = "sit"
    if wanted != _rest_state:
        _rest_state = wanted
        _groom_timer = randf_range(GROOM_EVERY.x, GROOM_EVERY.y)
        match wanted:
            "sit":
                _play_then("SitDown", "SitIdle")
            "lie":
                _play_then("LieDown", "LieIdle")
            _:
                _play("Idle")
        return
    if _hiss_anim_time > 0.0:
        _play("Hiss")
    elif _rest_state == "stand":
        _play("Idle")
    elif _rest_state == "sit":
        _groom_timer -= delta
        if _groom_timer <= 0.0:
            start_groom()
        else:
            _play("SitIdle")


## Se lame la pata (solo sentada) y vuelve a quedarse quieta.
func start_groom() -> void:
    _groom_timer = randf_range(GROOM_EVERY.x, GROOM_EVERY.y)
    if _rest_state != "sit" or _anim.current_animation == "Groom":
        return
    _current = "SitIdle"
    _anim.speed_scale = 1.0
    _anim.play("Groom", 0.3)
    _anim.queue("SitIdle")


## Capa procedural: mirada, cola y pupilas según lo que pasa alrededor.
func _update_body(horizontal: float) -> void:
    if _body == null:
        return
    _body.alert = threat != null
    _body.motion = clampf(horizontal / RUN_SPEED, 0.0, 1.0)
    _body.resting = horizontal <= 0.15
    if threat:
        _body.look_at_world = threat.global_position + Vector3.UP * 0.5
        _body.has_look = true
    elif _point_hint and is_instance_valid(_point_hint):
        _body.look_at_world = _point_hint.global_position + Vector3.UP * 0.5
        _body.has_look = true
    elif target:
        _body.look_at_world = target.global_position + Vector3.UP * 1.4
        _body.has_look = true
    else:
        _body.has_look = false


## Ayuda escalonada: señal visual/sonora, frase vaga y ayuda explícita manual.
func _update_hint_behavior(delta: float) -> void:
    if target == null or not guide_enabled:
        return
    if threat:
        _point_hint = null
        return
    if _last_progress_revision != GameState.progress_revision:
        _last_progress_revision = GameState.progress_revision
        _no_progress_time = 0.0
        _point_hint = null
        _vague_requested = false
        return
    _no_progress_time += delta
    var hint := active_hint()
    if hint == null:
        _point_hint = null
        return
    if not hint.was_looked() and _no_progress_time >= LOOK_HINT_DELAY:
        GameState.set_flag(hint.look_flag())
        _point_hint = hint
        Sfx.play("meow", global_position + Vector3.UP * 0.3, -4.0, 0.08)
    if not hint.was_vague() and not hint.vague_line_text().is_empty() \
            and _no_progress_time >= VAGUE_HINT_DELAY and not _vague_requested and not Dialogue.is_open():
        _vague_requested = true
        _say_vague.call_deferred(hint)


func _say_vague(hint: Node3D) -> void:
    if _vague_speaking or Dialogue.is_open() or not is_instance_valid(hint) or not hint.is_active():
        _vague_requested = false
        return
    var line: String = hint.vague_line_text()
    if line.is_empty() or hint.was_vague():
        _vague_requested = false
        return
    _vague_speaking = true
    GameState.set_flag(hint.vague_flag())
    Sfx.play("meow", global_position + Vector3.UP * 0.3, -3.0, 0.08)
    await Dialogue.say([line])
    _vague_speaking = false
    _vague_requested = false


## Primera pista activa de la sala (en el orden en que están en la escena).
func active_hint() -> Node3D:
    for hint: Node3D in get_tree().get_nodes_in_group("leo_hints"):
        if hint.is_inside_tree() and hint.is_active() and not hint.was_heard():
            return hint
    return null


## Primera pista activa con una tercera línea explícita: la que lee el botón AYUDA. Puede no ser la que Leo mira ahora
## (una pista corta delante de la del camino dejaba al jugador sin botón).
func help_hint() -> Node3D:
    for hint: Node3D in get_tree().get_nodes_in_group("leo_hints"):
        if hint.is_inside_tree() and hint.is_active() and not hint.was_heard() and hint.has_explicit_help():
            return hint
    return null


func has_news() -> bool:
    return help_hint() != null and not _explaining


func explain_news() -> void:
    var hint := help_hint()
    if hint:
        await explain(hint)


func explain(hint: Node3D) -> void:
    if _explaining or Dialogue.is_open() or SceneLoader.is_busy() or not hint.has_explicit_help():
        return
    _explaining = true
    _no_progress_time = 0.0
    _point_hint = null
    _vague_requested = false
    GameState.set_flag(hint.heard_flag())
    Sfx.play("meow", global_position + Vector3.UP * 0.3, -2.0, 0.05)
    await Dialogue.say([hint.explicit_line_text()])
    _explaining = false


func _update_threat(delta: float) -> void:
    _scan_timer -= delta
    _hiss_anim_time = maxf(_hiss_anim_time - delta, 0.0)
    if _scan_timer <= 0.0:
        _scan_timer = SCAN_INTERVAL
        var previous := threat
        threat = _find_threat()
        if threat and previous == null:
            _hiss_timer = 0.0
    if threat == null:
        return
    _hiss_timer -= delta
    if _hiss_timer <= 0.0:
        _hiss_timer = HISS_INTERVAL
        _hiss_anim_time = 1.2
        Sfx.play("hiss", global_position + Vector3.UP * 0.3, -3.0, 0.1)


func _find_threat() -> Node3D:
    var best: Node3D = null
    var best_distance := WARN_RANGE
    for enemy: Node3D in get_tree().get_nodes_in_group("enemies"):
        if not enemy.is_alive():
            continue
        var distance := global_position.distance_to(enemy.global_position)
        if distance < best_distance:
            best_distance = distance
            best = enemy
    return best


func _play(anim_name: String, speed_scale: float = 1.0) -> void:
    _anim.speed_scale = speed_scale
    if _current == anim_name:
        return
    _current = anim_name
    _anim.play(anim_name, 0.2)


## Una animación de transición (sentarse, echarse) y luego la quieta, encadenadas.
func _play_then(first: String, then: String) -> void:
    _anim.speed_scale = 1.0
    _current = then
    _anim.play(first, 0.25)
    _anim.queue(then)
