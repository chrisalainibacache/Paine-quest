extends Node3D
## Lo que se ve y se oye de Skull: el modelo con sus movimientos, la brasa del vientre, los pasos con cadena y la vibración del teléfono.
## No decide nada: stalker.gd le dice qué hacer. Cada clip va a la velocidad real para que los pies no patinen.

const SCENE_PATH := "res://assets/characters/maquinista/maquinista.glb"
const POSE := preload("res://actors/enemies/stalker/stalker_pose.gd")
const SHADOW := preload("res://shaders/blob_shadow.gdshader")
const FOOT_SHADOW := preload("res://actors/shared/foot_shadow.gd")
## Metros por segundo que cubre cada clip a ritmo normal, medidos con el pie apoyado.
const NATURAL := {"andar": 1.21, "correr": 3.195, "arrastrar": 0.776}
## Segundos del clip en que cada bota toca el piso.
const STEPS := {"andar": [0.03, 0.8], "correr": [0.02, 0.48], "arrastrar": [0.048, 0.9]}
const LOOPS := ["quieto", "correr", "arrastrar"]
## El paso lento y el grito: capturas aparte del modelo (tools/bake_skull_moves.gd).
const MOVES := preload("res://assets/characters/maquinista/skull_moves.res")
## Bajo este ritmo camina; sobre él, corre.
const RUN_FROM := 2.5
## Punta del gancho y brasa, en el espacio del hueso en reposo.
const HOOK_TIP := Vector3(0.787, 0.456, 0.028)
const EMBER := Vector3(0.039, 1.60, 0.42)
const HALO := Vector3(0.039, 1.60, 0.74)
const HALL_SHAKE_RANGE := 9.0
## Segundos en que grita y en que ya bajó los brazos, en cada clip que ruge. «caida» trae el salto, el golpe contra el suelo y el grito.
const SCREAM_AT := {"grito": 0.62, "caida": 1.74}
const ROAR_END := {"grito": 3.35, "caida": 4.45}
## En «caida» las botas tocan el suelo aquí.
const LANDS_AT := 0.58

static var _scene: PackedScene

var anim: AnimationPlayer
var skeleton: Skeleton3D
var pose: SkeletonModifier3D
var _model: Node3D
var _clip := ""
var _rate := 1.0
var _last_time := 0.0
var _materials: Array[BaseMaterial3D] = []
var _halo: OmniLight3D
var _glow: MeshInstance3D
var _time := randf() * 10.0
var _scream_at := INF
## 0..1: la brasa se aviva al correr y al gritar.
var heat := 0.4


static func preload_scene() -> void:
    if _scene == null:
        _scene = load(SCENE_PATH) as PackedScene


func _ready() -> void:
    preload_scene()
    _model = _scene.instantiate() as Node3D
    add_child(_model)
    skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
    anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
    anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
    var library := anim.get_animation_library(&"")
    for clip: String in MOVES.get_animation_list():
        if not library.has_animation(clip):
            library.add_animation(clip, MOVES.get_animation(clip))
    for clip: String in LOOPS:
        anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    pose = POSE.new().setup(skeleton, anim)
    skeleton.add_child(pose)
    pose.stomped.connect(_step.bind(-7.0))   # los pasos que da para darse vuelta
    for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
        mesh.extra_cull_margin = 1.5
        for i in mesh.mesh.get_surface_count():
            var material := mesh.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
            material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
            material.metallic_specular = 0.28
            material.normal_scale = 0.65
            material.albedo_color = Color(0.97, 0.91, 0.83)
            # Pegado a la cámara fija se desvanece: si no, el lente queda adentro del cuerpo y no se ve nada.
            material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
            material.distance_fade_min_distance = 0.7
            material.distance_fade_max_distance = 1.5
            mesh.set_surface_override_material(i, material)
            _materials.append(material)
    _build_ember()
    _build_shadow()
    play("quieto")


func _build_ember() -> void:
    _halo = OmniLight3D.new()
    _halo.light_color = Color(1.0, 0.42, 0.14)
    _halo.omni_range = 2.8
    _halo.light_specular = 0.3
    add_child(_halo)
    _glow = MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(0.55, 0.55)
    _glow.mesh = quad
    var material := ShaderMaterial.new()
    material.shader = preload("res://shaders/ember_glow.gdshader")
    _glow.material_override = material
    _glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_glow)


func _build_shadow() -> void:
    var shadow := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(1.9, 1.9)
    shadow.mesh = plane
    var material := ShaderMaterial.new()
    material.shader = SHADOW
    shadow.material_override = material
    shadow.position.y = 0.025
    shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(shadow)
    FOOT_SHADOW.attach(shadow, skeleton, ["foot_l", "", "foot_r", ""] as Array[String], 0.075)


## Cambia de clip (o solo de ritmo si ya va). `from`: segundo del clip en que parte.
func play(clip: String, rate := 1.0, blend := 0.2, from := -1.0) -> void:
    _rate = rate
    if _clip != clip or from >= 0.0:
        _clip = clip
        anim.play(clip, blend)
        if from >= 0.0:
            anim.seek(from, false)
        _last_time = maxf(from, 0.0)
    anim.speed_scale = rate


## Clip y ritmo que corresponden a esta velocidad: caminar, correr o quieto.
func move(speed: float) -> void:
    if speed < 0.12:
        play("quieto", 1.0, 0.25)
        return
    var running := speed > (RUN_FROM - 0.25 if _clip == "correr" else RUN_FROM)
    var clip := "correr" if running else "andar"
    play(clip, speed / float(NATURAL[clip]), 0.3)


## Cuánto avanza ahora respecto de la velocidad media: el paso lento carga el peso y después empuja. Así la bota apoyada no se mueve.
func pace() -> float:
    if _clip != "andar" or anim.current_animation != "andar":
        return 1.0
    var steps: PackedFloat32Array = anim.get_animation("andar").get_meta("pace")
    var at := anim.current_animation_position / anim.current_animation_length * steps.size()
    var i := int(at) % steps.size()
    return lerpf(steps[i], steps[(i + 1) % steps.size()], at - floorf(at))


## Se encoge, abre los brazos y grita. El rugido parte cuando abre, no antes.
func roar(rate: float) -> void:
    play("grito", rate, 0.3, 0.0)
    _scream_at = SCREAM_AT["grito"]


## Cae de arriba, aterriza agachado, se endereza y grita.
func fall() -> void:
    play("caida", 1.0, 0.0, 0.0)
    _scream_at = SCREAM_AT["caida"]


func roar_over() -> bool:
    return not ROAR_END.has(_clip) or clip_time() >= ROAR_END[_clip]


## Lo muestra la cámara (con margen, por los brazos).
func on_screen() -> bool:
    var camera := get_viewport().get_camera_3d()
    if camera == null or not is_visible_in_tree():
        return false
    for height: float in [0.3, 1.3, 2.3]:
        if camera.is_position_in_frustum(global_position + Vector3.UP * height):
            return true
    return camera.global_position.distance_to(global_position) < 2.5


func clip() -> String:
    return _clip


func clip_time() -> float:
    return anim.current_animation_position if anim.is_playing() else anim.current_animation_length if not anim.current_animation.is_empty() else 0.0


func bone_transform(bone: String) -> Transform3D:
    return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))


func _on_bone(bone: String, rest_point: Vector3) -> Vector3:
    return bone_transform(bone) * skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * rest_point


## Punta del gancho, en el mundo.
func hook() -> Vector3:
    return _on_bone("gancho", HOOK_TIP)


func _physics_process(delta: float) -> void:
    _time += delta
    _update_ember(delta)
    _update_steps()
    if SCREAM_AT.has(_clip) and clip_time() >= _scream_at:
        _scream_at = INF
        Sfx.play("creature_scream_far", global_position + Vector3.UP * 2.2, 6.0, 0.02, 0.8)
        Sfx.play("creature_roar_far", global_position + Vector3.UP * 2.0, 5.0, 0.02, 0.85)
        Sfx.vibrate(400)


func _update_ember(_delta: float) -> void:
    var breath := 0.5 + 0.5 * sin(_time * TAU / 2.5)
    var strength := (0.7 + 0.45 * breath + 0.06 * sin(_time * 23.0) * sin(_time * 9.1)) * lerpf(0.75, 1.45, heat)
    for material in _materials:
        material.emission_energy_multiplier = 0.95 * strength
    _halo.light_energy = 0.55 * strength
    _halo.global_position = _on_bone("spine_01", HALO)
    _glow.global_position = _on_bone("spine_01", EMBER)
    (_glow.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
    # De espaldas no se ve la brasa a través del cuerpo.
    var camera := get_viewport().get_camera_3d()
    _glow.visible = camera != null and to_local(camera.global_position).z > 0.0


## Un paso cada vez que el clip cruza el instante en que la bota toca el piso.
func _update_steps() -> void:
    if not STEPS.has(_clip) or not anim.is_playing():
        return
    var now := anim.current_animation_position
    for at: float in STEPS[_clip]:
        var crossed := (_last_time < at and now >= at) if now >= _last_time else (at > _last_time or at <= now)
        if crossed:
            _step(1.0 if _clip == "correr" else -4.0)
    _last_time = now


func _step(loud: float) -> void:
    Sfx.play("heavy_step", global_position, loud, 0.06, 0.8)
    Sfx.play("gate_chain", global_position + Vector3.UP, loud - 15.0, 0.15, 1.15)
    var camera := get_viewport().get_camera_3d()
    if camera != null and camera.global_position.distance_to(global_position) < HALL_SHAKE_RANGE and is_visible_in_tree():
        Sfx.vibrate(25 if _clip == "correr" else 12)


## Triángulos del cuerpo (lo vigila la prueba de la persecución).
func triangles() -> int:
    var total := 0
    for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
        for i in mesh.mesh.get_surface_count():
            total += mesh.mesh.surface_get_array_index_len(i) / 3
    return total
