class_name Infected
extends CharacterBody3D
## Infectado. Lento y persistente: camina hacia Isabella, la ataca de cerca y se
## tambalea con los disparos. Puede empezar de pie, comiendo o tirado en el
## suelo haciéndose el muerto. "corpse" es un cadáver de verdad (decorado).

signal died(infected: Infected)

enum State { IDLE, FEEDING, LYING, RISING, CHASE, ATTACK, STAGGER, DEAD, THROW, CHARGE, DYING, SCREAM }

const ANIMATIONS := preload("res://actors/enemies/infected_animations.res")
const SKULL_KIT := preload("res://actors/enemies/infected_skull_kit.gd")
const SKULL_CHARGE := preload("res://actors/enemies/skull_charge.gd")
const FOOTSTEPS := preload("res://actors/player/footsteps.gd")
const THROWER := preload("res://actors/enemies/infected_thrower.gd")
const TOOL := preload("res://actors/enemies/infected_tool.gd")
const TOOL_BLOW := preload("res://actors/enemies/tool_blow.gd")
const SOLDIER_KIT := preload("res://actors/enemies/infected_soldier_kit.gd")
const RETARGET := preload("res://actors/enemies/infected_retarget.gd")
const FIREFIGHTER_KIT := preload("res://actors/enemies/infected_firefighter_kit.gd")
const STAIN_SCENE := preload("res://levels/kit/props/stain.tscn")
const CORPSE_POSE := preload("res://actors/enemies/corpse_pose.gd")
const CIVILIAN := preload("res://levels/kit/civilian_look.gd")
const RISE := preload("res://actors/enemies/infected_rise.gd")
const HURT := preload("res://actors/enemies/infected_hurt.gd")
const CLIPS := preload("res://actors/enemies/infected_clips.gd")
const CLOTH := preload("res://actors/enemies/cloth_tint.gd")
const STEERING := preload("res://actors/enemies/infected_steering.gd")
const GAIT := preload("res://actors/enemies/infected_gait.gd")
const LIBRARY := preload("res://actors/enemies/infected_library.gd")
const GRAVITY := 18.0
const MELT := preload("res://actors/enemies/infected_melt.gd")
## Velocidad a la que avanza un clip de caminar que no trae la suya.
const WALK_ANIM_SPEED := 0.9
## Correspondencia entre los nombres UAL de las animaciones y el perfil humanoide
## usado por los modelos Mixamo de infectados.
const BIPED_NAMES := preload("res://actors/shared/biped_names.gd")
const FLOOR_CONTACT := preload("res://actors/enemies/infected_floor.gd")
const FOOT_SHADOW := preload("res://actors/shared/foot_shadow.gd")
const UAL_TO_HUMANOID_BONES := {
    "pelvis": "Hips",
    "spine_01": "Spine",
    "spine_02": "Chest",
    "spine_03": "UpperChest",
    "neck_01": "Neck",
    "Head": "Head",
    "clavicle_l": "LeftShoulder",
    "upperarm_l": "LeftUpperArm",
    "lowerarm_l": "LeftLowerArm",
    "hand_l": "LeftHand",
    "thigh_l": "LeftUpperLeg",
    "calf_l": "LeftLowerLeg",
    "foot_l": "LeftFoot",
    "ball_l": "LeftToes",
    "thumb_01_l": "LeftThumbMetacarpal",
    "thumb_02_l": "LeftThumbProximal",
    "thumb_03_l": "LeftThumbDistal",
    "index_01_l": "LeftIndexProximal",
    "index_02_l": "LeftIndexIntermediate",
    "index_03_l": "LeftIndexDistal",
    "middle_01_l": "LeftMiddleProximal",
    "middle_02_l": "LeftMiddleIntermediate",
    "middle_03_l": "LeftMiddleDistal",
    "ring_01_l": "LeftRingProximal",
    "ring_02_l": "LeftRingIntermediate",
    "ring_03_l": "LeftRingDistal",
    "pinky_01_l": "LeftLittleProximal",
    "pinky_02_l": "LeftLittleIntermediate",
    "pinky_03_l": "LeftLittleDistal",
    "clavicle_r": "RightShoulder",
    "upperarm_r": "RightUpperArm",
    "lowerarm_r": "RightLowerArm",
    "hand_r": "RightHand",
    "thigh_r": "RightUpperLeg",
    "calf_r": "RightLowerLeg",
    "foot_r": "RightFoot",
    "ball_r": "RightToes",
    "thumb_01_r": "RightThumbMetacarpal",
    "thumb_02_r": "RightThumbProximal",
    "thumb_03_r": "RightThumbDistal",
    "index_01_r": "RightIndexProximal",
    "index_02_r": "RightIndexIntermediate",
    "index_03_r": "RightIndexDistal",
    "middle_01_r": "RightMiddleProximal",
    "middle_02_r": "RightMiddleIntermediate",
    "middle_03_r": "RightMiddleDistal",
    "ring_01_r": "RightRingProximal",
    "ring_02_r": "RightRingIntermediate",
    "ring_03_r": "RightRingDistal",
    "pinky_01_r": "RightLittleProximal",
    "pinky_02_r": "RightLittleIntermediate",
    "pinky_03_r": "RightLittleDistal",
}
## Distancia a la que se levanta si estaba tirado.
const LYING_WAKE_RANGE := 3.2
## Distancia a la que deja de comer.
const FEEDING_WAKE_RANGE := 4.0

@export var data: EnemyData = preload("res://data/enemies/infected.tres")
## «dying» = mordido que todavía habla (ver dying_survivor.gd, nodo hijo «Survivor»): sin ataque, sin daño, respira y tose;
## después de hablar muere y se levanta con turn().
@export_enum("idle", "feeding", "lying", "corpse", "dying") var start_state: String = "idle"
## Pose del cadáver decorativo (start_state «corpse»): tendido (muerte normal) o sentado contra la pared.
@export_enum("lying", "sit_wall", "sit_seat", "sit_leg", "prone") var corpse_pose: String = "lying"
## Solo aparece si esta bandera de GameState ya existe (p. ej. "found:pistol").
@export var requires_flag: String = ""
## Emboscada en vivo: si no está vacía, empieza oculto, sin colisión ni procesos hasta que
## exista esta bandera; entonces aparece en su sitio, en CHASE, con un gruñido.
@export var appear_flag: String = ""
## Ropa de un color propio (material del modelo -> color; listas paralelas): chaqueta de Hernán, abrigo rojo de su esposa.
@export var cloth_names: PackedStringArray = []
@export var cloth_colors: PackedColorArray = []
## Herramienta con la que pega (data/enemies/tools/: hacha, tijera de podar). Vacío = a mordidas y zarpazos.
@export var tool: Resource
## Cadáver que todavía aprieta su maletín en la mano derecha (don Arturo).
@export var corpse_briefcase := false

var health := 1
var state := State.IDLE
var target: Node3D
var model: Node3D
var _anim: AnimationPlayer
var _state_time := 0.0
var _cooldown := 0.0
var _halted := false   # parado frente a ella, entre un golpe y otro
var _attack_landed := false
## Diferencia de altura máxima para poder tocar a Isabella (más que eso: está en otro piso).
const LEVEL_TOLERANCE := 1.3
var _groan_timer := 0.0
var _sprinting := false
var _sprint_timer := 0.0
var _step_timer := 0.0


## Último impacto recibido (lo usa InfectedGore) y reacción en curso.
var _last_hit := Vector3.ZERO
var _last_from := Vector3.ZERO
var _last_damage := 0
var _stagger_anim := "Hit_Chest"
var _knock := Vector3.ZERO
## Descarga de escopeta (Z7, infected_blast.gd): plan de reacción pendiente, giro del cuerpo que falta, si cae al suelo y
## el último plan aplicado (para las pruebas). `_rapid_hits` cuenta los impactos de armas de ráfaga (micro-stagger cada 3).
const BLAST := preload("res://actors/enemies/infected_blast.gd")
const SPIN_RATE := 6.0
var _blast := {}
var _blast_delay := 0.0
var _spin_left := 0.0
var _fall_after := false
var _force_rise := false
var _rapid_hits := 0
var last_blast := {}
const FALL_SPEED := 1.25
## Del asiento del coche al pasillo: adelante y hacia el lado libre. Entre los dos asientos el cuerpo no cabe y salía por arriba, flotando.
const SEAT_AHEAD := 0.45
const SEAT_ASIDE := 0.85
const SEAT_TIME := 1.1
## Vida del infectado en segundos, si estaba sentado antes de levantarse y con qué clip cayó muerto.
var _state_time_total := 0.0
var _rise_from := ""   # pose de moribundo de la que se levanta
var _fell_with := "Death01"
## Lanzador de objetos (botellas, ladrillos); null si este tipo no lanza.
var _thrower: Node
var _thrown := false
## Embestida (solo Skull) y aturdimiento: mientras `_stun_extra` > 0 recibe doble daño.
var _charger: Node
var _charge_hit := false
var _stun_extra := 0.0
## Levantada torpe (Z10) y tiempo mínimo que queda tirado tras un derribo.
var _rise: Node
## Estado herido (Z13): cojera, trompicón y tambaleo.
var _hurt: Node
var _clips: RefCounted   # clips propios de zombi con respaldo (infected_clips.gd)
## Esquivar muebles, separarse de otros infectados y frenar ante muros (E1, infected_steering.gd).
var _steer: Node
## Oído (infected_hearing.gd): los disparos cercanos lo despiertan.
var _hearing: RefCounted = preload("res://actors/enemies/infected_hearing.gd").new()
## Tirado o muerto, manos y pies no atraviesan el piso (infected_floor.gd).
var _floor_contact: RefCounted
## Andar propio de cada infectado (E2, infected_gait.gd): perfil, giro con pausa y clip de caminar; es hijo del esqueleto.
var _gait: SkeletonModifier3D
var _melt: SkeletonModifier3D
var _tool: SkeletonModifier3D   # herramienta en la mano (infected_tool.gd); null si nunca llevó
var _hit_time := 0.0   # segundo del golpe en curso en que llega
var _hip_height := 0.92
var _attack_length := 1.0
var _daze_hold := 0.0   # tiempo extra tambaleando tras un tiro en la cabeza
var _lie_hold := 0.0
## Componente del moribundo (nodo hijo «Survivor»), si lo hay.
var _survivor: Node


func _ready() -> void:
    if not requires_flag.is_empty() and not GameState.has_flag(requires_flag):
        # Apagar los procesos: si no, _physics_process alcanza a correr un cuadro sin modelo.
        set_physics_process(false)
        set_process(false)
        queue_free()
        return
    add_to_group("enemies")
    collision_layer = 8
    collision_mask = 1 | 2
    if not data.heavy:  # los pesados ya tienen su paso propio
        add_child(FOOTSTEPS.new().setup(self, -17.0))  # pasos por piso, más suaves que los de Isabella
    health = clampi(int(GameState.get_flag(_wound_flag(), data.health)), 1, data.health)   # un herido sigue herido al volver
    var modern := GraphicsSettings.is_modern() and data.modern_model_scene != null
    var scene: PackedScene = data.model_scene
    if modern:
        # Con variantes, se usan solo ellas (el modelo moderno antiguo queda para tipos sin variantes).
        var looks: Array[PackedScene] = data.modern_variants.duplicate()
        if looks.is_empty():
            looks.append(data.modern_model_scene)
        scene = looks[absi(hash(String(get_path()))) % looks.size()]   # estable: el mismo infectado siempre tiene la misma cara
    model = scene.instantiate() as Node3D
    BIPED_NAMES.humanize(model)
    model.name = "Model"
    model.scale *= data.body_scale
    # El giro con que se colocó en la sala pasa al modelo: así el cuerpo queda
    # sin rotar y "hacia adelante" del modelo coincide con el avance global
    # (si no, un infectado girado en el editor camina de espaldas).
    model.rotation.y = global_rotation.y
    global_rotation = Vector3.ZERO
    add_child(model)
    Player._make_textures_crisp(model)
    if modern:
        _enable_specular()
    _vary_look()
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false) if not data.skins.is_empty() else []:
        for i in mesh.mesh.get_surface_count():
            var painted := mesh.get_active_material(i) as BaseMaterial3D
            if painted != null and data.skins.has(painted.resource_name):
                painted = painted.duplicate()
                painted.albedo_texture = data.skins[painted.resource_name]
                mesh.set_surface_override_material(i, painted)
    if not cloth_names.is_empty():
        CLOTH.apply(model, cloth_names, cloth_colors)
    InfectedGore.dress(self)  # GORE: manchas de sangre propias de este infectado
    if data.helmet and not "/vinish/" in model.scene_file_path:   # el soldado nuevo ya trae casco
        var gear_skeleton := _find_model_skeleton(model)
        if gear_skeleton != null:
            SOLDIER_KIT.dress(model, gear_skeleton)
    if data.kit == "firefighter":
        var fire_skeleton := _find_model_skeleton(model)
        if fire_skeleton != null:
            FIREFIGHTER_KIT.dress(fire_skeleton)
    if data.kit == "skull":
        var boss_skeleton := _find_model_skeleton(model)
        if boss_skeleton != null:
            SKULL_KIT.dress(model, boss_skeleton)
        set_meta("gibbed", true)  # el cráneo es parte del cuerpo: no sale volando
        _charger = SKULL_CHARGE.new()
        add_child(_charger)
    _anim = AnimationPlayer.new()
    _anim.name = "AnimationPlayer"
    add_child(_anim)
    _anim.root_node = _anim.get_path_to(model)
    var skeleton := _find_model_skeleton(model)
    if skeleton:
        _anim.add_animation_library(&"z", _retarget_animation_library(skeleton))
    else:
        var model_nodes: Array[String] = []
        for child: Node in model.find_children("*", "", true, false):
            model_nodes.append("%s (%s)" % [str(model.get_path_to(child)), child.get_class()])
        push_warning("El modelo %s no contiene Skeleton3D. Jerarquía: %s" % [data.display_name, str(model_nodes)])
        _anim.add_animation_library(&"z", ANIMATIONS)
    _clips = CLIPS.new().setup(_anim)
    _hurt = HURT.new()
    add_child(_hurt)
    _steer = STEERING.new().setup(self)
    add_child(_steer)
    _rise = RISE.new()
    add_child(_rise)
    _rise.setup(self, skeleton)
    _floor_contact = FLOOR_CONTACT.new()
    _floor_contact.setup(self, skeleton, _anim)
    if data.throw_kind != "" and data.throw_ammo > 0 and skeleton != null and tool == null:
        _thrower = THROWER.new()
        add_child(_thrower)
        _thrower.setup(self, data, skeleton)
    # Andar (E2): cuelga del esqueleto. El jefe y los cadáveres lo llevan sin perfil (solo gira): `_face` nunca ve null.
    var profiled := skeleton != null and data.kit != "skull" and start_state != "corpse"
    _gait = GAIT.new()
    (skeleton if profiled else self).add_child(_gait)
    _gait.setup(self, skeleton, profiled)
    if skeleton != null:
        FOOT_SHADOW.attach($BlobShadow, skeleton)
        _melt = MELT.new()
        skeleton.add_child(_melt)
        var hips := skeleton.find_bone("Hips")
        if hips >= 0:
            _hip_height = maxf((skeleton.global_transform * skeleton.get_bone_global_rest(hips)).origin.y - global_position.y, 0.5)
        if tool != null and start_state != "corpse" and not GameState.has_flag(_dead_flag()) and skeleton.find_bone("RightMiddleProximal") >= 0:
            _tool = TOOL.new()
            skeleton.add_child(_tool)
            _tool.setup(self, tool, skeleton)
    _groan_timer = randf_range(2.0, 6.0)
    if start_state == "corpse" or GameState.has_flag(_dead_flag()):
        _lie_dead()
        return
    _survivor = get_node_or_null("Survivor")
    if start_state == "dying" and _survivor != null:
        if _survivor.has_talked():
            _enter(State.LYING)   # ya habló y pasó el tiempo: se hace el muerto y se levanta al acercarse
        else:
            _enter_dying()
        return
    if not appear_flag.is_empty():
        if GameState.has_flag(appear_flag):
            _enter(State.CHASE)   # la sala se cargó con la emboscada ya activa
        else:
            _wait_to_appear()
        return
    match start_state:
        "feeding": _enter(State.FEEDING)
        "lying": _enter(State.LYING)
        _: _enter(State.IDLE)


## Emboscada: oculto, sin colisión ni procesos; revisa la bandera cada 0,25 s.
func _wait_to_appear() -> void:
    remove_from_group("enemies")
    visible = false
    collision_layer = 0
    collision_mask = 0
    set_physics_process(false)
    set_process(false)
    var timer := Timer.new()
    timer.name = "AppearTimer"
    timer.wait_time = 0.25
    add_child(timer)
    timer.timeout.connect(_check_appear)
    timer.start()


func _check_appear() -> void:
    if not GameState.has_flag(appear_flag) or not _steer.appear_ready():
        return
    var timer := get_node_or_null("AppearTimer")
    if timer:
        timer.queue_free()
    visible = true
    collision_layer = 8
    collision_mask = 1 | 2
    add_to_group("enemies")
    set_physics_process(true)
    set_process(true)
    _enter(State.CHASE)
    Sfx.play("groan_short", global_position + Vector3.UP * 1.5, -2.0, 0.1)


## Cada infectado se ve un poco distinto: tono, brillo y estatura al azar.

func _skeleton_of_model() -> Skeleton3D:
    return _find_model_skeleton(model) if model != null else null


## Busca cualquier esqueleto, aunque el importador cambie el nombre del nodo.
func _find_model_skeleton(root_node: Node) -> Skeleton3D:
    if root_node is Skeleton3D:
        return root_node as Skeleton3D
    for child: Node in root_node.get_children():
        var found := _find_model_skeleton(child)
        if found:
            return found
    return null


## Biblioteca de animaciones reasignada a este modelo: compartida por modelo y armada de antemano en un hilo
## (infected_library.gd), para no trabar el cuadro al cargar la sala.
func _retarget_animation_library(skeleton: Skeleton3D) -> AnimationLibrary:
    return LIBRARY.get_for(model, skeleton)


## El modelo moderno tiene relieve y rugosidad: necesita brillos.
func _enable_specular() -> void:
    for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        for i in mesh_instance.get_surface_override_material_count():
            var material := mesh_instance.get_surface_override_material(i) as BaseMaterial3D
            if material:
                material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX


func _vary_look() -> void:
    var shade := randf_range(0.85, 1.08)
    var tint := data.tint * Color(shade * randf_range(0.95, 1.05), shade, shade * randf_range(0.92, 1.02))
    for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        for i in mesh_instance.mesh.get_surface_count():
            var material := mesh_instance.get_surface_override_material(i) as BaseMaterial3D
            if material:
                material.albedo_color = material.albedo_color * tint
    model.scale *= randf_range(0.94, 1.06)


func is_alive() -> bool:
    return state != State.DEAD


## Punto al que apunta Isabella (pecho).
func get_aim_point() -> Vector3:
    var height := 1.25
    if state == State.LYING:
        height = 0.3
    elif state == State.RISING:   # sube con el cuerpo: tarda varios segundos en quedar de pie
        height = clampf(_rise.chest_height(height) * 1.2, 0.3, height)   # se para encorvado
    return global_position + Vector3(0, height, 0)


## `pellets` > 1: descarga de escopeta, cuántos perdigones le dieron en este disparo (todos juntos, en el mismo cuadro).
## `rapid`: arma de ráfaga; solo hace trastabillar cada 3 impactos para que no queden congelados.
## `impact`: clase del sonido en carne según el arma (WeaponData.impact): pistol, light o heavy.
func take_hit(damage: int, from_position: Vector3, hit_point: Vector3, stagger_chance: float, pellets := 1, rapid := false, impact := "pistol") -> void:
    if state == State.DEAD or state == State.DYING:
        return
    if _stun_extra > 0.0:
        damage *= 2  # aturdido tras chocar: punto débil
    health -= damage
    _last_hit = hit_point
    _last_from = from_position
    _last_damage = damage
    BloodBurst.spurt(get_parent(), hit_point, hit_point - from_position, hit_point.y - global_position.y > 1.45)  # chorro del pool de la sala (Z12)
    InfectedGore.wound(self, hit_point, from_position)  # GORE: herida en el cuerpo donde pegó el tiro
    var head_shot := hit_point.y - global_position.y > 1.45 and state not in [State.LYING, State.RISING]
    Sfx.play_varied(("head_" if head_shot else "hit_") + impact, hit_point, -2.0)   # capas de carne; la cabeza suma el chasquido de hueso
    if health <= 0:
        _die()
        return
    GameState.set_flag(_wound_flag(), health)
    var zone: int = _hurt.on_hit(self, hit_point)   # Z13: ¿herido? ¿pierna? ¿cabeza?
    if state == State.CHASE:
        _apply_clip_speed()   # recién herido: el clip baja a −20 %
    match state:
        State.LYING:
            if _state_time >= _lie_hold:
                _enter(State.RISING)
        State.RISING:
            if _rise.can_knock_down():  # todavía no se para: el disparo lo vuelve a botar
                _rise.cancel()
                _lie_hold = 1.2
                _enter(State.LYING)
        State.IDLE, State.FEEDING:
            _alert()
        State.CHASE, State.ATTACK, State.THROW, State.CHARGE, State.SCREAM:
            if pellets > 1:
                _blast = BLAST.plan(global_position, from_position, hit_point, pellets, _blast_clips())
                _blast_delay = _blast.delay   # cada uno reacciona con su propio retraso (0–0,08 s)
                return
            if rapid:
                _rapid_hits += 1
            var rapid_stagger := _rapid_hits % 3 == 0
            if zone == _hurt.Zone.HEAD or (rapid_stagger if rapid else randf() < stagger_chance) or damage >= 5:
                if zone == _hurt.Zone.HEAD:
                    _daze_hold = _hurt.DAZE_TIME
                _stagger_anim = InfectedGore.reaction(hit_point, global_position.y, damage)  # GORE: reacción según el lugar del impacto
                _stagger_anim = _clips.body_hit_clip(_stagger_anim, randf())
                var away := global_position - from_position
                away.y = 0.0
                _knock = away.normalized() * (2.2 if _stagger_anim == "Hit_Knockback" else 0.6)
                _enter(State.STAGGER)


func _physics_process(delta: float) -> void:
    if target == null:
        target = get_tree().get_first_node_in_group("player") as Node3D
    _state_time += delta
    _state_time_total += delta
    _tick_blast(delta)
    _hurt.tick(delta, self)
    _cooldown = maxf(_cooldown - delta, 0.0)
    var to_target := Vector3.ZERO
    var distance := INF
    var level_gap := 0.0
    if target and is_instance_valid(target):
        to_target = target.global_position - global_position
        level_gap = absf(to_target.y)
        to_target.y = 0.0
        distance = to_target.length()
    # En otro piso (pasarela, entrepiso) no puede morder ni cargar: se queda abajo gruñendo.
    var same_level: bool = level_gap < LEVEL_TOLERANCE
    var target_alive: bool = target != null and target.has_method("is_alive") and target.is_alive()

    if _hearing.tick(delta):
        _wake_by_noise()
    _rise.keep_on_floor(state in [State.LYING, State.RISING], delta)
    if state in [State.IDLE, State.CHASE, State.ATTACK, State.STAGGER, State.SCREAM]:
        _rise.plant_feet(delta)

    var move := Vector3.ZERO
    match state:
        State.IDLE:
            if target_alive and distance < data.notice_range and _can_see_target():
                _alert()
        State.FEEDING:
            if target_alive and distance < FEEDING_WAKE_RANGE:
                _alert()
        State.LYING:
            if target_alive and (distance < LYING_WAKE_RANGE or _force_rise) and _state_time >= _lie_hold:
                _enter(State.RISING)
            elif _force_rise:
                move = _knock   # derribado por la escopeta: todavía se desliza un poco
                _knock = _knock.move_toward(Vector3.ZERO, 6.0 * delta)
        State.RISING:
            var done: bool = _rise.tick(delta)
            var gone: Vector2 = _rise.advance(delta, _hip_height)
            move = Vector3(gone.x, 0.0, gone.y).rotated(Vector3.UP, model.rotation.y) / maxf(delta, 0.0001)
            if done:
                _enter(State.CHASE)
        State.SCREAM:
            # Grita de frente a Isabella: no avanza ni muerde hasta terminar.
            if not target_alive:
                _enter(State.IDLE)
            else:
                _face(to_target, delta)
                if _state_time >= _clips.SCREAM_TIME:
                    _enter(State.CHASE)
        State.CHASE:
            if not target_alive:
                _enter(State.IDLE)
            else:
                _face(_steer.heading(to_target), delta, not _steer.detouring())
                if same_level and distance <= _reach() and _cooldown <= 0.0:
                    _enter(State.ATTACK)
                elif same_level and _charger != null and _charger.wants_charge(distance) and _can_see_target():
                    _enter(State.CHARGE)
                elif _thrower != null and _thrower.wants_throw(distance) and _can_see_target():
                    _enter(State.THROW)
                elif distance > _reach() * (0.95 if _halted else 0.8) or not same_level:
                    _halt(false)
                    move = _forward() * _chase_speed(delta) * _hurt.advance_factor(_walk_phase()) * _gait.advance_factor() * _gait.clip_scale
                    move = _steer.adjust(move, delta, same_level, distance)
                else:
                    _halt(true)
        State.ATTACK:
            if not is_armed() or _state_time < tool.commit_at / tool.rate:   # ya bajando el hacha no corrige: quien se corre a un lado se salva
                _face(to_target, delta * 0.5)
            if is_armed():
                var gone: Vector2 = _tool.lunge(_anim.get_animation("z/" + tool.clip), _state_time, delta) * _hip_height
                move = Vector3(gone.x, 0.0, gone.y).rotated(Vector3.UP, model.rotation.y) / maxf(delta, 0.0001)
            var length := _attack_length
            if not _attack_landed and _state_time > _hit_time:
                _attack_landed = true
                if target_alive and same_level and target.has_method("take_damage"):
                    if is_armed():
                        _strike_with_tool(to_target, distance)
                    elif distance < data.attack_range + 0.35:
                        target.take_damage(data.attack_damage, global_position, data.sprint_speed > 0.0 or data.heavy)
                        Sfx.play("bite", target.global_position + Vector3.UP * 1.4)
            if is_armed():
                _swing_sounds(delta)
            if _state_time > length:
                _cooldown = tool.cooldown if is_armed() else data.attack_cooldown
                _enter(State.CHASE)
        State.THROW:
            _face(to_target, delta)
            if not _thrown and _state_time > _thrower.RELEASE_TIME:
                _thrown = true
                if target_alive:
                    _thrower.release(target)
            if _state_time > _anim_length("Zombie_Throw"):
                _enter(State.CHASE)
        State.CHARGE:
            if _state_time < _charger.WINDUP:
                _face(to_target, delta)
                _charger.direction = to_target.normalized()
            else:
                move = _charger.direction * _charger.DASH_SPEED
                if _state_time > _charger.WINDUP + _charger.DASH_TIME:
                    _enter(State.CHASE)
        State.STAGGER:
            move = _knock
            _knock = _knock.move_toward(Vector3.ZERO, 6.0 * delta)
            if _spin_left != 0.0:
                var spin := clampf(_spin_left, -SPIN_RATE * delta, SPIN_RATE * delta)
                model.rotation.y += spin   # el golpe en un hombro lo gira
                _spin_left -= spin
            if _state_time > _anim_length(_stagger_anim) * 0.9 + _stun_extra + _daze_hold:
                _stun_extra = 0.0
                _daze_hold = 0.0
                _spin_left = 0.0
                if _fall_after:
                    _fall_after = false   # cae al suelo y se levanta torpe (infected_rise.gd)
                    _force_rise = true
                    _lie_hold = 1.2
                    _enter(State.LYING)
                else:
                    _enter(State.CHASE)
        State.DEAD:
            pass

    velocity.x = move.x
    velocity.z = move.z
    velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
    move_and_slide()
    if state == State.CHARGE and _state_time >= _charger.WINDUP:
        _resolve_charge_collisions()

    if state == State.CHASE and move.length() > 0.1 and data.heavy:
        _step_timer -= delta
        if _step_timer <= 0.0:
            _step_timer = 0.72
            _play_heavy_step()
    else:
        _step_timer = 0.0

    if state in [State.CHASE, State.IDLE, State.FEEDING]:
        _groan_timer -= delta
        if _groan_timer <= 0.0:
            _groan_timer = randf_range(4.0, 9.0)
            _play_groan(_is_offscreen())


## Pegado a ella y esperando para volver a golpear se queda parado: antes seguía dando pasos en el mismo lugar.
func _halt(on: bool) -> void:
    if on == _halted:
        return
    _halted = on
    if on:
        _play(_clips.clip_for("idle"), 0.35, _gait.clip_scale)
    else:
        _play_gait(0.3)


## ¿Lleva todavía la herramienta en la mano?
func is_armed() -> bool:
    return _tool != null and _tool.is_armed()


## A qué distancia empieza a pegar.
func _reach() -> float:
    return tool.start_range if is_armed() else data.attack_range


## El silbido al empezar a bajar y, si termina en el piso, el filo que se entierra.
func _swing_sounds(delta: float) -> void:
    var now: float = _state_time * tool.rate
    var before: float = now - delta * tool.rate
    if before < tool.commit_at and now >= tool.commit_at:
        Sfx.play(tool.swing_sound, global_position + Vector3.UP * 1.4 + _forward() * 0.6, 1.0, 0.05, tool.swing_pitch)
    if tool.floor_at > 0.0 and before < tool.floor_at and now >= tool.floor_at:
        TOOL_BLOW.sink(self, tool, _tool.held)


func _strike_with_tool(to_target: Vector3, distance: float) -> void:
    var off := absf(angle_difference(model.rotation.y, atan2(to_target.x, to_target.z)))
    if distance < tool.reach and off < deg_to_rad(tool.half_angle):
        TOOL_BLOW.land(self, tool)


## Velocidad de persecución. Los rápidos alternan carreras cortas y pausas.
func _chase_speed(delta: float) -> float:
    if data.sprint_speed <= 0.0 or _hurt.limp:   # cojo ya no corre
        _sprinting = false
        return _walk_speed()
    _sprint_timer -= delta
    if _sprint_timer <= 0.0:
        _sprinting = not _sprinting
        _sprint_timer = data.sprint_time if _sprinting else data.rest_time * randf_range(0.7, 1.3)
        _play_gait(0.35)   # se apura en la ráfaga, camina en la pausa
        if _sprinting:
            _play_chase_sound()
    return data.sprint_speed if _sprinting else _walk_speed()


## Paso de caminar. El que cojea va como mucho a la velocidad con que cojeó la persona capturada: antes todos iban a `walk_speed` y su
## captura corría casi al doble, así que avanzaba igual que un sano (dev-49).
func _walk_speed() -> float:
    var speed := data.walk_speed
    var clip: String = _gait.walk_clip(_clips)
    if clip in GAIT.LIMPS:
        speed = minf(speed, _clips.pace(clip) * _hip_height)
    return speed * _hurt.pace_factor()


## Velocidad del clip `clip` para avanzar a `speed` m/s sin que patinen los pies.
func _clip_speed(speed: float, clip: String) -> float:
    var pace: float = _clips.pace(clip) * _hip_height
    return minf(speed / (pace if pace > 0.0 else WALK_ANIM_SPEED) * _gait.clip_scale, _clips.STEP_SCALE_MAX)


func _apply_clip_speed() -> void:
    if _halted:
        return
    if _walk_clip() != _anim.current_animation.trim_prefix("z/"):
        _play_gait(0.35)   # recién herido: pasa a cojear
    _anim.speed_scale = _gait_scale()


## ¿El paso actual es carrera (ráfaga de un rápido con su clip)?
func _running() -> bool:
    return _sprinting and not _hurt.limp and data.sprint_speed > 0.0 and _clips.has_wanted("run")


func _walk_clip() -> String:
    return _clips.clip_for("run") if _running() else _gait.walk_clip(_clips)


func _gait_scale() -> float:
    return _clip_speed(data.sprint_speed if _running() else _walk_speed(), _walk_clip())


## Reproduce el clip de avance (carrera o caminar) a la velocidad que corresponde.
func _play_gait(blend: float, new_stride := false) -> void:
    _play(_walk_clip(), blend, _gait_scale())
    if new_stride:
        _gait.start_phase(_anim)   # cada uno arranca en otro punto del paso (Z3)


## Primer aviso (IDLE/FEEDING): grita una sola vez y luego persigue; sin clip de grito, persigue directo.
func _alert() -> void:
    _enter(State.SCREAM if _clips.can_scream() and data.kit != "skull" else State.CHASE)


## Llamado por infected_hearing.gd: un disparo sonó a `distance` metros, en su mismo piso.
func hear_shot(distance: float, radius: float) -> void:
    _hearing.listen(distance, radius, state == State.LYING, state in [State.IDLE, State.FEEDING, State.LYING])


func _wake_by_noise() -> void:
    match state:
        State.IDLE, State.FEEDING:
            _alert()
        State.LYING:
            if _state_time >= _lie_hold:
                _enter(State.RISING)


## Fase del paso (dos pasos por ciclo del clip de caminar) para el trompicón al avanzar.
func _walk_phase() -> float:
    if _hurt.stumble <= 0.0:
        return 0.0
    var length := _anim.current_animation_length
    return TAU * 2.0 * (_anim.current_animation_position / length) if length > 0.0 else 0.0


## Clips de reacción que existen en la biblioteca de este infectado.
func _blast_clips() -> Array[String]:
    var clips: Array[String] = []
    for clip: String in BLAST.CLIPS:
        if _anim.has_animation("z/" + clip):
            clips.append(clip)
    return clips


## Cuenta el retraso de la reacción a la escopeta y la aplica (si sigue en pie y en combate).
func _tick_blast(delta: float) -> void:
    if _blast.is_empty():
        return
    _blast_delay -= delta
    if _blast_delay > 0.0:
        return
    var plan := _blast
    _blast = {}
    if state not in [State.CHASE, State.ATTACK, State.THROW, State.CHARGE, State.SCREAM]:
        return
    last_blast = plan
    _stagger_anim = plan.clip
    _knock = plan.direction * plan.speed
    _spin_left = plan.spin
    _fall_after = plan.fall
    _daze_hold = 0.0
    _stun_extra = 0.0
    _enter(State.STAGGER)
    _anim.speed_scale *= plan.clip_scale


func _enter(new_state: State) -> void:
    if _steer != null:
        _steer.reset()
    if _gait != null:
        _gait.on_state(new_state)
    var was_down := _is_down()
    state = new_state
    _halted = false
    if _tool != null and new_state in [State.LYING, State.DEAD]:
        _tool.drop()   # al caer la suelta: si se vuelve a parar, sigue a mordidas
    _state_time = 0.0
    match new_state:
        State.IDLE:
            _play(_clips.clip_for("idle"), 0.4, _gait.clip_scale)
        State.FEEDING:
            _play("Consume", 0.3)
        State.LYING:
            _soften(0.45)
            _rise.lay(_anim)
        State.RISING:
            _lie_hold = 0.0
            _force_rise = false
            _soften(0.6)
            _rise.begin(_anim, _rise_from)   # tirado con espasmos y luego se levanta
            _rise_from = ""
        State.CHASE:
            _play_gait(0.35, true)
            if randf() < 0.5:
                Sfx.play("groan_short", global_position + Vector3.UP * 1.5, -4.0, 0.15)
        State.ATTACK:
            _attack_landed = false
            if is_armed():
                _attack_length = _anim.get_animation("z/" + tool.clip).length / tool.rate
                _hit_time = tool.hit_at / tool.rate
                _play(tool.clip, 0.25, tool.rate)
                Sfx.play("groan_short", global_position + Vector3.UP * 1.5, -2.0, 0.1)   # se oye antes de que baje
                return
            # Mordida o zarpazo, con la misma duración que el rasguño: el daño y el enfriamiento no cambian.
            var bite: String = _clips.attack_clip(randf())
            _attack_length = _anim.get_animation("z/Zombie_Scratch").length
            _hit_time = _attack_length * 0.45
            _play(bite, 0.15, _clips.speed_to_last(bite, _attack_length))
        State.THROW:
            _thrown = false
            _play("Zombie_Throw", 0.15)
        State.CHARGE:
            _charge_hit = false
            _charger.begin(global_position, target.global_position if target else global_position + _forward())
            _play("Zombie_Idle", 0.15, 1.8)
            Sfx.play("creature_roar_far", global_position + Vector3.UP * 2.0, 4.0, 0.0)
        State.STAGGER:
            # Hit_Knockback deja al cuerpo tendido: quien no iba a caer quedaba de espaldas y volvía a pararse girando sobre los talones (dev-46).
            if _stagger_anim == "Hit_Knockback":
                _stagger_anim = _clips.clip_for("fall" if _fall_after else "hit_body")
            _play(_stagger_anim, 0.1, FALL_SPEED if _fall_after else 1.0)
        State.SCREAM:
            _play(_clips.clip_for("scream"), 0.15, _clips.begin_scream())
            Sfx.play("creature_roar_far", global_position + Vector3.UP * 2.0, 0.0, 0.1)
        State.DEAD:
            # Ya estaba en el suelo: se queda ahí. Antes la muerte partía de pie y el cadáver se paraba solo para volver a caer.
            if was_down:
                _soften(0.5)
                _rise.lay(_anim)
                _fell_with = _rise.clip
            else:
                _fell_with = _clips.death_clip(randf())
                _play(_fell_with, 0.15)


## En el suelo: tendido, a medio levantar o terminando de caer.
func _is_down() -> bool:
    match state:
        State.LYING, State.DYING:
            return true
        State.RISING:
            return _rise.can_knock_down()
        State.STAGGER:
            return _fall_after and _state_time > 0.5
    return false


## Funde la postura de ahora con la que viene, cuando no son del mismo clip.
func _soften(seconds: float) -> void:
    if _melt != null and is_inside_tree() and _state_time_total > 0.1:   # recién creado no hay de qué venir
        _melt.start(seconds)


## Embestida de Skull: pega a Isabella si la alcanza; si choca con el entorno queda aturdido (doble daño).
func _resolve_charge_collisions() -> void:
    for i in get_slide_collision_count():
        var collider := get_slide_collision(i).get_collider() as Node
        if collider == null:
            continue
        if collider.has_method("take_damage"):
            if not _charge_hit:
                _charge_hit = true
                collider.take_damage(data.attack_damage + _charger.HIT_BONUS, global_position, true)
            _enter(State.CHASE)
            return
        _stun_extra = _charger.STUN_TIME
        _stagger_anim = "Hit_Knockback"
        _knock = -_forward() * 1.5
        Sfx.play("creature_door_smash", global_position + Vector3.UP, 2.0, 0.05)
        _enter(State.STAGGER)
        return


## Moribundo: sin colisión de disparo ni de cuerpo, fuera del grupo de enemigos (nadie lo apunta) y quieto en su pose.
func _enter_dying() -> void:
    state = State.DYING
    _state_time = 0.0
    remove_from_group("enemies")
    collision_layer = 0
    collision_mask = 1
    var posed := _skeleton_of_model()
    _anim.stop()
    if posed != null and corpse_pose == "sit_wall":
        CORPSE_POSE.sit_wall(posed, model)
        CORPSE_POSE.dress_sitting.call_deferred(self, posed, true)
    elif posed != null and corpse_pose == "sit_seat":
        CORPSE_POSE.sit_seat(posed, model)
        collision_mask = 0   # la banca lo empujaba hacia arriba: moría sentado en el aire, a 40 cm del asiento
        axis_lock_linear_y = true
    elif posed != null and corpse_pose == "sit_leg":
        CORPSE_POSE.sit_leg(posed, model)
    else:
        _anim.play("z/Death01")
        _anim.seek(_anim_length("Death01"), true)
        _anim.pause()
    _survivor.begin(self, posed)


## El moribundo muere y se transforma: se levanta con la caída torpe de Z10 (RISING) y persigue a Isabella.
func turn() -> void:
    if state != State.DYING:
        return
    _state_time_total = 1.0
    _soften(0.6)   # antes de finish(), que deja el cuerpo en reposo: si no, el moribundo aparecía de pie un instante y se volvía a sentar
    _survivor.finish()
    collision_layer = 8
    collision_mask = 1 | 2
    _rise_from = corpse_pose
    if corpse_pose == "sit_seat":
        axis_lock_linear_y = false
        _leave_seat()
    add_to_group("enemies")
    InfectedGore.dress(self)   # quita las manchas de la pose sentada
    Sfx.play("groan", global_position + Vector3.UP * 1.0, -2.0, 0.1)
    _enter(State.RISING)


## Se para del asiento hacia el pasillo; el cuerpo que se ve llega de a poco (infected_melt.gd).
func _leave_seat() -> void:
    for side: float in [1.0, -1.0]:
        var step := _forward() * SEAT_AHEAD + _forward().rotated(Vector3.UP, PI * 0.5) * SEAT_ASIDE * side
        if not test_move(global_transform.translated(step + Vector3.UP * 0.02), Vector3.UP * 0.05):
            global_position += step
            if _melt != null:
                _melt.carry(-step, SEAT_TIME)
            return


func _die() -> void:
    InfectedGore.death_gore(self, _last_hit, _last_from, _last_damage)  # GORE: cabeza y miembros según el daño
    _enter(State.DEAD)
    remove_from_group("enemies")
    collision_layer = 0
    collision_mask = 1  # muerto: solo choca con el piso; Isabella ya no lo empuja ni lo arrastra
    # La bandera guarda dónde cayó (números sueltos: la partida se guarda en JSON). Al volver queda en la última pose de Death01, que termina
    # con la cadera más atrás que las otras caídas.
    var at := global_position + (Vector3.ZERO if _fell_with == "Death01" else _forward() * 0.6 * _hip_height)
    GameState.set_flag(_dead_flag(), [at.x, at.y, at.z, model.rotation.y])
    GameState.flags.erase(_wound_flag())
    _play_death_sound()
    died.emit(self)
    _spawn_stain()


## Ya había muerto antes (se volvió a la sala): queda tirado donde cayó.
func _lie_dead() -> void:
    state = State.DEAD
    remove_from_group("enemies")
    collision_layer = 0
    collision_mask = 1
    if _thrower != null:
        _thrower.hide_prop()
    var fell: Variant = GameState.get_flag(_dead_flag())
    if start_state != "corpse" and fell is Array and (fell as Array).size() == 4:
        global_position = Vector3(fell[0], fell[1], fell[2])
        model.rotation.y = fell[3]
        _lie_on_floor()
        return
    var posed := _skeleton_of_model()
    if corpse_pose == "sit_wall" and posed != null:
        _anim.stop()
        CORPSE_POSE.sit_wall(posed, model)
        CORPSE_POSE.dress_sitting.call_deferred(self, posed)
        return
    if corpse_pose == "prone" and posed != null:
        _anim.stop()
        CORPSE_POSE.prone(posed, model)
        _spawn_stain.call_deferred()
    else:
        _lie_on_floor()
    if corpse_briefcase and posed != null:
        CIVILIAN.lay_briefcase.call_deferred(self, posed)


## Último cuadro de la muerte, detenido, con su mancha.
func _lie_on_floor() -> void:
    _anim.play("z/Death01")
    _anim.seek(_anim_length("Death01"), true)
    _anim.pause()
    _spawn_stain.call_deferred()


## De pie y suelto (ni tendido, ni comiendo, ni moribundo, ni muerto).
func is_standing() -> bool:
    return state not in [State.FEEDING, State.LYING, State.RISING, State.DYING, State.DEAD]


## Lo cambia de lugar al volver a la sala y corta el ataque que hubiera alcanzado a empezar (reentry_guard.gd).
func relocate(to: Vector3) -> void:
    global_position = to
    velocity = Vector3.ZERO
    if state != State.IDLE:
        _enter(State.CHASE)


## No ataca hasta que pasen `seconds` (reentry_guard.gd).
func hold_attack(seconds: float) -> void:
    _cooldown = maxf(_cooldown, seconds)
    if state == State.ATTACK:
        _enter(State.CHASE)


func _play_chase_sound() -> void:
    Sfx.play("chase", global_position + Vector3.UP * 1.5, -3.0, 0.1)


func _play_rise_sound() -> void:
    Sfx.play("rise", global_position + Vector3.UP, -3.0)


func _play_death_sound() -> void:
    Sfx.play("death", global_position, -3.0)
    Sfx.play("fall", global_position, -2.0)


func _play_heavy_step() -> void:
    Sfx.play("heavy_step", global_position, -6.0, 0.08)


func _play_groan(offscreen: bool) -> void:
    var sound := "groan_far" if offscreen else ("groan" if randf() < 0.5 else "groan_short")
    Sfx.play(sound, global_position + Vector3.UP * 1.5, -6.0, 0.15)


func _is_offscreen() -> bool:
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return false
    var point := global_position + Vector3.UP * 1.5
    return camera.is_position_behind(point) or not get_viewport().get_visible_rect().has_point(camera.unproject_position(point))


## Mancha de sangre que queda en el piso.
func _spawn_stain() -> void:
    var stain := STAIN_SCENE.instantiate() as Node3D
    get_parent().add_child(stain)
    stain.global_position = global_position + Vector3(0, 0.013, 0) + _forward() * -0.6
    stain.scale = Vector3(1.6, 1, 1.6)
    stain.rotation.y = randf() * TAU


func _dead_flag() -> String:
    return "dead:" + GameState.node_key(self)


func _wound_flag() -> String:
    return "wound:" + GameState.node_key(self)


func _can_see_target() -> bool:
    var space := get_world_3d().direct_space_state
    var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, target.global_position + Vector3.UP * 1.2)
    query.collision_mask = 1
    return space.intersect_ray(query).is_empty()


## Gira hacia `direction` sin pasar de `turn_deg_per_s` (Z2); `pausable`: espera un instante antes de un giro grande.
func _face(direction: Vector3, delta: float, pausable := false) -> void:
    if direction.length() < 0.01:
        return
    var goal := atan2(direction.x, direction.z)
    model.rotation.y = _gait.turn(model.rotation.y, goal, delta, deg_to_rad(data.turn_deg_per_s), data.turn_speed, pausable)


func _forward() -> Vector3:
    return Vector3(sin(model.rotation.y), 0.0, cos(model.rotation.y))


func _play(anim_name: String, blend: float, speed: float = 1.0) -> void:
    _anim.speed_scale = speed
    _anim.play("z/" + anim_name, blend)


func _anim_length(anim_name: String) -> float:
    return _anim.get_animation("z/" + anim_name).length / maxf(_anim.speed_scale, 0.01)
