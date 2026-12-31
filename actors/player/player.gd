class_name Player
extends CharacterBody3D
## Isabella. Movimiento relativo a la cámara fija activa, al estilo de los RE
## modernos con cámaras fijas. Al cortar la cámara, la dirección anterior se
## mantiene mientras el stick siga apuntando más o menos igual (así Isabella no da
## media vuelta); apenas el jugador corrige el stick, manda la cámara nueva.
## El arma vive en el nodo hijo Combat (player_combat.gd).

signal health_changed(health: int, max_health: int)
signal damaged(amount: int)
signal died

const FACE_LOOK := preload("res://actors/shared/face_look.gd")
const FOOTSTEPS := preload("res://actors/player/footsteps.gd")
const POSTURE := preload("res://actors/player/player_posture.gd")
const QUICK_TURN := preload("res://actors/player/player_quick_turn.gd")
const KNOCKDOWN := preload("res://actors/player/player_knockdown.gd")
const WALK_SPEED := 1.5
const JOG_SPEED := 3.8
## Clip de carrera (UAL Sprint, cadencia ~170 pasos/min). Su velocidad natural se mide con el PIE APOYADO
## (no promediando todo el ciclo): 4,2 m/s. A 3,8 m/s el clip va a 0,9× y el pie de apoyo no patina.
## (Jog_Fwd a 2,7 m/s se veía «esquiando»: su pie apoyado retrocede a ~5,4 m/s.)
const JOG_CLIP := "Sprint"
## El trote despega las dos suelas hasta 23 cm del piso y ella parecía flotar: desde HOP_FREE metros, el cuerpo baja esta parte del salto.
const HOP_FREE := 0.03
const HOP_CUT := 0.65
const JOG_NATURAL_SPEED := 4.2
## Con «Peligro» (cojea) el trote baja de este ritmo de clip: se queda en 0,8× como mínimo.
const JOG_MIN_SCALE := 0.8
## Velocidad a la que está hecha la animación de caminar (medida con los pies apoyados: ~1,0 m/s). Con
## anim.speed_scale = velocidad / este valor los pies no patinan sobre el suelo.
const WALK_NATURAL_SPEED := 1.0
## Arranque y frenada: la velocidad sube y baja en vez de saltar (se ve más natural y evita el patinaje).
const ACCELERATION := 13.0
const DECELERATION := 14.0
## En "Peligro" Isabella cojea: todo más lento.
const DANGER_SPEED_FACTOR := 0.7
## Bajo este empuje del stick camina; sobre él, trota.
const JOG_THRESHOLD := 0.75
## Fracción de la velocidad con la que avanza mientras el cuerpo aún está de espaldas al stick.
const TURN_SPEED_FLOOR := 0.25
## Cuánto hay que girar el stick tras un corte para tomar la cámara nueva.
const RELOCK_ANGLE := deg_to_rad(30.0)
const TURN_SPEED := 10.0
const AIM_STICK_TURN_SPEED := 3.5
## Al recibir un golpe se gira hacia el atacante rápido, pero no de golpe en un cuadro.
const HIT_TURN_SPEED := 18.0
const GRAVITY := 18.0
const ANIM_BLEND := 0.12
const MAX_HEALTH := 100
const HURT_TIME := 0.3
const INVULNERABLE_TIME := 0.9
const WEAPON_HOLD := preload("res://actors/player/weapon_hold.gd")
const ANIMATIONS := preload("res://actors/player/cony_animations.res")
## Modelo de Ignacia (misma biblioteca de animaciones: ambos esqueletos son humanoides de Godot).
const IGNACIA_MODEL := preload("res://assets/characters/ignacia/ignacia.glb")
## Capa física de lo que ocupa el cuerpo de un enemigo enorme (Skull): solo ella choca ahí.
const BIG_BODIES := 16
## Mochila de Isabella que sigue la espalda al agacharse (tools/bake_backpack.gd); la del modelo es rígida.
const KNEEL := "Kneel_Idle"   # junto a un herido
const SOFT_PACK := preload("res://assets/characters/isabella/mochila_juego.res")
const FOOT_SHADOW := preload("res://actors/shared/foot_shadow.gd")

@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var combat: PlayerCombat = $Combat
@onready var interaction: PlayerInteraction = $Interaction

var health := MAX_HEALTH
## Bloquea los controles (puertas, menús, mensajes).
var controls_locked := false
## Verdadero durante una cinemática (ver CinematicGuard): no recibe daño.
var cinematic_immune := false
## Conversando con alguien (begin_talk): sin el arma en las manos y sin congelarse aunque el mensaje pause el juego.
var at_ease := false
var _talk_clip := "Idle"
var _gaze: Node
var _camera: Camera3D
## Base de referencia congelada mientras el stick está empujado.
var _reference: Basis = Basis.IDENTITY
var _reference_locked := false
## Stick en el momento del último corte de cámara (mientras se mantiene).
var _input_at_cut := Vector2.ZERO
var _cut_pending := false
var _last_input := Vector2.ZERO
var _current_anim := ""
## Animación de acción en curso (disparo, recarga, golpe) y cuánto le queda.
var _action_anim := ""
var _action_time := 0.0
var _hurt_time := 0.0
var _invulnerable_time := 0.0
var _danger_breath_timer := 0.0
## Velocidad real actual y dirección en la que se mueve (para frenar suave al soltar el stick).
var _speed := 0.0
var _move_direction := Vector3.ZERO
var _wants_jog := false
## Giro rápido de 180° (player_quick_turn.gd).
var quick_turn = QUICK_TURN.new()
## Hacia dónde se gira tras un golpe (cero = nada).
var _hit_face := Vector3.ZERO
## Botada por Skull (player_knockdown.gd).
var knockdown = KNOCKDOWN.new()
## Segundos entre morir y la pantalla de muerte: más largo si la muerte se tiene que ver (Skull se la lleva).
var death_delay := 1.8
## En manos de Skull: él mueve su cuerpo (actors/enemies/stalker/stalker_grab.gd).
var seized := false
## Pies y sombra (foot_shadow.gd), y cuánto va hundido el cuerpo por el salto del trote (m).
var _feet: Node
var _hop := 0.0


func _enter_tree() -> void:
    # Antes de _ready, para que el arma y las animaciones se monten sobre el modelo definitivo.
    if GameSettings.get_character() == "ignacia":
        var old := get_node_or_null("Model") as Node3D
        if old != null:
            var fresh := IGNACIA_MODEL.instantiate() as Node3D
            fresh.name = "NewModel"
            fresh.transform = old.transform
            remove_child(old)
            old.free()
            add_child(fresh)
            fresh.name = "Model"


func _ready() -> void:
    add_to_group("player")
    add_child(FOOTSTEPS.new().setup(self, -9.0))  # pasos según el piso
    collision_layer = 2
    collision_mask = 1 | 8 | BIG_BODIES
    anim.add_animation_library(&"cony", ANIMATIONS)
    knockdown.setup(anim)
    var pack := model.find_child("Mochila", true, false) as MeshInstance3D
    if pack != null:
        pack.mesh = SOFT_PACK
    _make_textures_crisp(model)
    _play("Idle")
    _attach_posture.call_deferred()


func _settle_jog(delta: float) -> void:
    if _feet == null:
        return
    var jogging: bool = anim.current_animation == "cony/" + JOG_CLIP
    if not jogging and _hop <= 0.0:
        return
    _hop = maxf(_feet.gap + _hop - HOP_FREE, 0.0) * HOP_CUT if jogging else move_toward(_hop, 0.0, delta * 0.8)
    model.position.y = -_hop


func _attach_posture() -> void:
    var skeleton := model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    if skeleton != null:
        skeleton.add_child(POSTURE.new().setup(self, skeleton))
        skeleton.add_child(WEAPON_HOLD.new().setup(self, skeleton))   # al final: las manos mandan sobre postura y culatazo
        _feet = FOOT_SHADOW.attach($BlobShadow, skeleton)


func set_camera(camera: Camera3D) -> void:
    _camera = camera
    if _reference_locked:
        _input_at_cut = _last_input
        _cut_pending = true


## Olvida la referencia de cámara (al entrar a otra sala).
func reset_motion() -> void:
    _reference_locked = false
    _cut_pending = false
    _action_anim = ""
    quick_turn.cancel()


## Linterna para salas a oscuras (apagón).
func set_flashlight(on: bool) -> void:
    var light := model.get_node_or_null("Flashlight") as SpotLight3D
    if light == null:
        if not on:
            return
        light = SpotLight3D.new()
        light.name = "Flashlight"
        light.position = Vector3(0.15, 1.3, 0.25)
        # El SpotLight alumbra hacia -Z; el modelo mira hacia +Z.
        light.rotation = Vector3(-0.12, PI, 0)
        light.light_color = Color(1.0, 0.95, 0.82)
        light.light_energy = 4.5
        light.spot_range = 13.0
        light.spot_angle = 38.0
        light.spot_attenuation = 0.8
        model.add_child(light)
    light.visible = on


func is_alive() -> bool:
    return health > 0


func is_hurt() -> bool:
    return _hurt_time > 0.0 or knockdown.active()


## En el suelo tras un golpe de Skull.
func is_down() -> bool:
    return knockdown.active()


## ¿Le entraría un golpe ahora?
func can_be_hit() -> bool:
    return is_alive() and _invulnerable_time <= 0.0 and not cinematic_immune and not knockdown.active() and not SceneLoader.is_busy()


## Golpe que la bota: pierde vida (0 = solo el empujón, la puerta que revienta), sale despedida hacia atrás y se para sola.
func knock_down(amount: int, from_position: Vector3, force := 1.0) -> void:
    if not can_be_hit():
        return
    combat.cancel_actions()
    quick_turn.cancel()
    if amount > 0:
        _lose_health(amount)
    _speed = 0.0
    _hit_face = Vector3.ZERO
    _action_anim = ""
    _invulnerable_time = KNOCKDOWN.FALL_TIME + KNOCKDOWN.LIE_TIME + KNOCKDOWN.GET_UP_TIME + KNOCKDOWN.AFTER_SAFE
    knockdown.start(self, from_position, true, force)


## Con poca vida, Skull la bota y se la lleva: muere, y la pantalla de muerte espera a que se vea.
func seize(from_position: Vector3, seconds: float) -> void:
    if not is_alive():
        return
    combat.cancel_actions()
    quick_turn.cancel()
    death_delay = seconds
    seized = true
    _action_anim = ""
    _lose_health(health)
    knockdown.start(self, from_position, false)
    Sfx.play("isabella_death", null, -4.0)
    died.emit()


func _lose_health(amount: int) -> void:
    health = maxi(health - amount, 0)
    GameState.health = health
    _play_hurt_sound()
    if get_condition() == "Peligro":
        _danger_breath_timer = 2.5
    Sfx.vibrate(180)
    health_changed.emit(health, MAX_HEALTH)
    damaged.emit(amount)


## Pose de una biblioteca que no es la suya (caída, levantada).
func play_clip(clip: String, rate: float, blend: float) -> void:
    _current_anim = clip
    anim.speed_scale = rate
    anim.play(clip, blend)


## "Bien", "Precaución" o "Peligro" (como el electrocardiograma de RE).
func get_condition() -> String:
    if health > 60:
        return "Bien"
    if health > 25:
        return "Precaución"
    return "Peligro"


## `high` = golpe alto (corredor, pesado, embestida u objeto lanzado): reacciona con la cabeza.
func take_damage(amount: int, from_position: Vector3, high: bool = false) -> void:
    if not is_alive() or _invulnerable_time > 0.0 or cinematic_immune or SceneLoader.is_busy():   # ya cruzó la puerta: un golpe en el fundido la dejaba muerta en la sala siguiente
        return
    health = maxi(health - amount, 0)
    GameState.health = health
    _invulnerable_time = INVULNERABLE_TIME
    _play_hurt_sound()
    if get_condition() == "Peligro":
        _danger_breath_timer = 2.5
    Sfx.vibrate(180)
    if not combat.aiming and not combat.reloading:
        quick_turn.cancel()
        if health <= 0:
            face_direction(from_position - global_position, 1.0)   # cae mirando al atacante
        else:
            _hit_face = from_position - global_position
    health_changed.emit(health, MAX_HEALTH)
    damaged.emit(amount)
    if health <= 0:
        combat.cancel_actions()
        _action_anim = ""
        _play("Death01")
        Sfx.play("fall", global_position, -2.0)
        Sfx.play("isabella_death", null, -4.0)
        died.emit()
    else:
        # Un golpe no interrumpe la recarga ni el apuntado (acorralada, Isabella debe poder
        # recargar y disparar); solo la frena un instante si no está en combate.
        if not combat.reloading:
            _hurt_time = HURT_TIME
            play_action("Hit_Head" if high else "Hit_Chest", HURT_TIME)


func _play_hurt_sound() -> void:
    Sfx.play("hurt_low" if get_condition() == "Peligro" else "hurt", null, -2.0)


func _update_danger_breath(delta: float) -> void:
    if not is_alive() or controls_locked or get_condition() != "Peligro":
        _danger_breath_timer = 0.0
        return
    _danger_breath_timer -= delta
    if _danger_breath_timer <= 0.0:
        _danger_breath_timer = 5.5
        Sfx.play("breath_low", global_position, -12.0, 0.03)


func heal(amount: int) -> void:
    health = mini(health + amount, MAX_HEALTH)
    GameState.health = health
    health_changed.emit(health, MAX_HEALTH)


## Animación de una acción (disparar, recibir golpe) por encima del
## movimiento; al terminar se vuelve sola a la pose que corresponda.
## Corta la pose de disparo al bajar el arma (no esperar a que termine la animación).
func end_shoot_action() -> void:
    if _action_anim == "Pistol_Shoot":
        _action_anim = ""
        _action_time = 0.0


func play_action(anim_name: String, duration: float) -> void:
    _action_anim = anim_name
    _action_time = duration
    _current_anim = ""
    _play(anim_name)


## Gira a Isabella hacia una dirección (weight 1 = de golpe).
func face_direction(direction: Vector3, weight: float) -> void:
    direction.y = 0.0
    if direction.length() < 0.01:
        return
    model.rotation.y = lerp_angle(model.rotation.y, atan2(direction.x, direction.z), clampf(weight, 0.0, 1.0))


## Hacia dónde mira Isabella (horizontal).
func get_forward() -> Vector3:
    return Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))


## Velocidad horizontal actual (m/s).
func get_speed() -> float:
    return _speed


## Camina, trota o se está dando vuelta.
func is_going_somewhere() -> bool:
    return _speed >= 0.05 or quick_turn.active()


## Verdadero mientras dura una animación de acción (disparo, golpe).
func is_in_action() -> bool:
    return _action_anim != ""


## Avance del giro rápido (0 a 1), o -1 si no está girando.
func quick_turn_progress() -> float:
    return quick_turn.progress()


## Pose de reposo, con o sin arma: los brazos abajo. La «pose armada» (Pistol_Idle) llevaba la pistola al frente con las dos manos, igual que
## al apuntar: quieta parecía que apuntaba siempre (Christopher, dev-47). El arma se ve solo al apuntar, disparar o recargar.
func idle_clip() -> String:
    return _talk_clip if at_ease else "Idle"


## Va a hablar con una persona: baja el arma y sigue respirando mientras dura el diálogo (que pausa el árbol). `kneel`: se agacha junto a
## quien está en el suelo o sentado. `eyes`: dónde está la cara del otro (sin él mira como trae la animación). Lo termina PlayerInteraction.
func begin_talk(kneel := false, eyes := Vector3.INF) -> void:
    at_ease = true
    _talk_clip = KNEEL if kneel else "Idle"
    _action_anim = ""
    if combat.held:
        combat.held.visible = false
    anim.process_mode = Node.PROCESS_MODE_ALWAYS
    _play(_talk_clip, 1.0, 0.35)
    var skeleton := model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    if skeleton != null and eyes.is_finite():
        _gaze = FACE_LOOK.of(skeleton, model)
        _gaze.look_at_point(eyes)


func end_talk() -> void:
    if not at_ease:
        return
    at_ease = false
    anim.process_mode = Node.PROCESS_MODE_INHERIT
    if is_instance_valid(_gaze):
        _gaze.release()


func _physics_process(delta: float) -> void:
    _hurt_time = maxf(_hurt_time - delta, 0.0)
    _invulnerable_time = maxf(_invulnerable_time - delta, 0.0)
    _action_time = maxf(_action_time - delta, 0.0)
    _update_danger_breath(delta)
    if knockdown.active():
        knockdown.step(self, delta)
        return
    if _action_time <= 0.0:
        _action_anim = ""
    if _hit_face != Vector3.ZERO:
        face_direction(_hit_face, HIT_TURN_SPEED * delta)
        if not is_hurt():
            _hit_face = Vector3.ZERO

    var input := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
    var strength := minf(input.length(), 1.0)
    if not is_alive() or is_hurt() or controls_locked:
        input = Vector2.ZERO
        strength = 0.0
    _update_reference(input, strength)

    var direction := Vector3.ZERO
    if strength >= 0.15:
        direction = (_reference.x * input.x + _reference.z * input.y).normalized()

    var target_speed := 0.0
    _wants_jog = false
    var aiming := combat.is_planted()
    if aiming or not is_alive():
        quick_turn.cancel()
    else:
        quick_turn.try_start(model.rotation.y, get_forward(), direction, _speed)
    var turning: bool = quick_turn.active()
    if turning:
        # Giro rápido: pivota sin avanzar (frena enseguida si venía caminando).
        model.rotation.y = quick_turn.step(delta)
        _speed = move_toward(_speed, 0.0, QUICK_TURN.BRAKE * delta)
    elif aiming:
        # Apuntando no camina: se planta al tiro (aun corriendo) y el stick sólo la gira (si no hay blanco).
        _speed = 0.0
        if direction != Vector3.ZERO and combat.target == null:
            face_direction(direction, AIM_STICK_TURN_SPEED * delta)
    elif strength >= 0.15:
        _wants_jog = strength >= JOG_THRESHOLD and not combat.reloading   # recargando camina, no trota
        target_speed = JOG_SPEED if _wants_jog else WALK_SPEED
        if get_condition() == "Peligro":
            target_speed *= DANGER_SPEED_FACTOR
        face_direction(direction, TURN_SPEED * delta)
        # M1: avanza hacia donde mira el cuerpo, no hacia donde apunta el stick; mientras gira va más lento (no se desliza de lado).
        var align := maxf(0.0, get_forward().dot(direction))
        target_speed *= lerpf(TURN_SPEED_FLOOR, 1.0, align * align)
        _move_direction = get_forward()
    if not turning:
        _speed = move_toward(_speed, target_speed, (ACCELERATION if target_speed > _speed else DECELERATION) * delta)
    velocity.x = _move_direction.x * _speed
    velocity.z = _move_direction.z * _speed
    velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
    move_and_slide()
    _settle_jog(delta)
    _update_animation(_speed, aiming)


func _update_reference(input: Vector2, strength: float) -> void:
    if strength < 0.15:
        _reference_locked = false
        _cut_pending = false
        _use_seen_camera()
    elif not _reference_locked:
        _use_seen_camera()
        if _camera:
            _reference = _flat_basis(_camera.global_basis)
            _reference_locked = true
    elif _cut_pending and absf(input.angle_to(_input_at_cut)) > RELOCK_ANGLE:
        # El jugador corrigió el stick: ahora manda la cámara nueva.
        _use_seen_camera()
        _reference = _flat_basis(_camera.global_basis)
        _cut_pending = false
    _last_input = input


## El stick va con la cámara que se está viendo: una escena o una vista prestada pueden devolver otra sin avisar con set_camera().
func _use_seen_camera() -> void:
    var seen := get_viewport().get_camera_3d()
    if seen != null:
        _camera = seen


func _update_animation(speed: float, aiming: bool) -> void:
    if not is_alive() or _action_anim != "":
        return
    if aiming or (combat.reloading and not is_going_somewhere()):   # los brazos de la recarga: reload_arms.gd
        _play("Pistol_Aim_Neutral", 1.0, 0.12)   # hacia arriba o abajo la lleva weapon_hold.gd
    elif speed < 0.05 or quick_turn.active():
        _play(idle_clip(), 1.0, 0.2 if _current_anim == "Idle" else ANIM_BLEND)
    elif _wants_jog and speed > WALK_SPEED * 0.9:
        _play(JOG_CLIP, maxf(speed / JOG_NATURAL_SPEED, JOG_MIN_SCALE))
    else:
        # La velocidad de la animación sigue a la velocidad real: los pies no patinan.
        _play("Walk", maxf(speed / WALK_NATURAL_SPEED, 0.5))


func get_current_animation() -> String:
    return _current_anim


func _play(anim_name: String, speed_scale: float = 1.0, blend: float = ANIM_BLEND) -> void:
    anim.speed_scale = speed_scale
    if _current_anim == anim_name:
        return
    _current_anim = anim_name
    anim.play("cony/" + anim_name, blend)


## Base horizontal de la cámara (sin inclinación): adelante = hacia donde mira.
static func _flat_basis(camera_basis: Basis) -> Basis:
    var forward := -camera_basis.z
    forward.y = 0.0
    if forward.length() < 0.01:
        forward = camera_basis.y
        forward.y = 0.0
    forward = forward.normalized()
    var right := Vector3(-forward.z, 0.0, forward.x)
    # Stick hacia abajo (+y) = hacia la cámara.
    return Basis(right, Vector3.UP, -forward)


## Texturas pixeladas (PS1): sin filtro bilineal.
static func _make_textures_crisp(root: Node) -> void:
    for mesh_instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
        for i in mesh_instance.mesh.get_surface_count():
            var material := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
            if material:
                material = material.duplicate() as BaseMaterial3D
                material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
                material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
                mesh_instance.set_surface_override_material(i, material)
