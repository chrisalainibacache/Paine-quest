extends Node3D
## Gente viva que huye (S5): espera una bandera, aparece en el primer punto, cruza corriendo la sala gritándole algo a Isabella y
## desaparece en el último punto (siempre fuera de cámara). NUNCA bloquea a Isabella: no tiene colisión y sus gritos salen como
## subtítulos (Dialogue.shout) que no pausan el juego. No es un infectado (no cuenta como enemigo): Scene.save no la guarda viva.
## Se arma con roomkit `k.runner(...)`. Aspecto de persona: piel normal, ojos oscuros, ropa de un color propio.

const UAL_ANIMATIONS := "res://assets/characters/animations/ual_humanoid.glb"
const RETARGET := preload("res://actors/enemies/infected_retarget.gd")
const RUN_CLIP := "Sprint"
## Metros por segundo que cubre el clip Sprint a velocidad 1 (para que los pies no patinen).
const RUN_NATURAL_SPEED := 5.2
const TURN_RATE := 14.0
const SKIN := Color(0.86, 0.66, 0.55)
const EYES := Color(0.42, 0.34, 0.3)
## Color liso de la ropa que `cloth_names` no menciona (camisas, corbatas, zapatos…).
const PLAIN_CLOTH := {
    "Shirt_White": Color(0.9, 0.9, 0.86), "Tee_White": Color(0.9, 0.9, 0.86), "Blouse": Color(0.9, 0.9, 0.9), "Tie": Color(0.35, 0.08, 0.1),
    "Lapel": Color(0.3, 0.3, 0.33), "Suit": Color(0.35, 0.35, 0.38), "Leather": Color(0.16, 0.1, 0.07), "Skirt": Color(0.12, 0.13, 0.3),
    "Scrub": Color(0.2, 0.45, 0.5), "Orange": Color(0.9, 0.4, 0.1), "Sneaker_Dark": Color(0.12, 0.12, 0.13), "Belt": Color(0.1, 0.07, 0.05),
    "Denim_Dark": Color(0.14, 0.18, 0.3), "Tank_Grey": Color(0.4, 0.4, 0.4),
}

## Modelo civil de assets/characters/infected/vinish/zombie_<kind>.glb.
@export var kind := "woman"
## Recorrido (en el espacio de la sala). El último punto queda fuera de cámara.
@export var points: PackedVector3Array = []
@export var lines: PackedStringArray = []
## Bandera que dispara la carrera (una zona flag_zone.gd o una bandera de progreso).
@export var trigger_flag := ""
## Condición extra (p. ej. «found:pistol»): sin ella no corre aunque se cruce la zona.
@export var requires_flag := ""
## Se marca al llegar al último punto: no vuelve a correr.
@export var once_flag := ""
## 3 s después de salir suena este efecto (grito lejano) y se dicen las `after_lines`.
@export var after_sfx := ""
@export var after_pitch := 1.0
@export var after_lines: PackedStringArray = []
## Si no está vacío, 2 s después de salir marca esta bandera: un infectado con appear_flag sale detrás y persigue a Isabella.
@export var chaser_flag := ""
@export var speed := 4.5
## Colores de ropa propios: material -> color (listas paralelas).
@export var cloth_names: PackedStringArray = []
@export var cloth_colors: PackedColorArray = []
## Maletín en la mano derecha.
@export var briefcase := false

static var _library_cache: Dictionary = {}

var running := false
var finished := false
var _model: Node3D
var _anim: AnimationPlayer
var _next := 1
var _poll := 0.0


func _ready() -> void:
    add_to_group("fleeing_survivors")
    visible = false
    if not once_flag.is_empty() and GameState.has_flag(once_flag):
        finished = true
        set_physics_process(false)
        return
    _build_model()


func _physics_process(delta: float) -> void:
    if finished:
        return
    if not running:
        _poll -= delta
        if _poll <= 0.0:
            _poll = 0.25
            if _can_start():
                _start()
        return
    _run(delta)


func _can_start() -> bool:
    if points.size() < 2 or trigger_flag.is_empty() or not GameState.has_flag(trigger_flag):
        return false
    return requires_flag.is_empty() or GameState.has_flag(requires_flag)


func _start() -> void:
    running = true
    visible = true
    position = points[0]
    _next = 1
    _face((points[1] - points[0]), 1.0)
    if _anim != null:
        _anim.play("z/" + RUN_CLIP)
    if not lines.is_empty():
        Dialogue.shout(lines)


func _run(delta: float) -> void:
    var goal := points[_next]
    var to_goal := goal - position
    var step := speed * delta
    if to_goal.length() <= step:
        position = goal
        _next += 1
        if _next >= points.size():
            _exit()
        return
    var direction := to_goal.normalized()
    position += direction * step
    _face(direction, minf(TURN_RATE * delta, 1.0))


func _face(direction: Vector3, weight: float) -> void:
    if _model == null or Vector2(direction.x, direction.z).length() < 0.001:
        return
    _model.rotation.y = lerp_angle(_model.rotation.y, atan2(direction.x, direction.z), weight)


## Llegó al último punto (fuera de cámara): desaparece, marca la bandera y deja los avisos para después.
func _exit() -> void:
    running = false
    finished = true
    visible = false
    set_physics_process(false)
    if not once_flag.is_empty():
        GameState.set_flag(once_flag)
    if not chaser_flag.is_empty():
        get_tree().create_timer(2.0).timeout.connect(func() -> void: GameState.set_flag(chaser_flag))
    if not after_sfx.is_empty() or not after_lines.is_empty():
        get_tree().create_timer(3.0).timeout.connect(_after)


func _after() -> void:
    if not after_sfx.is_empty():
        Sfx.play(after_sfx, global_position, -2.0, 0.05, after_pitch)
    if not after_lines.is_empty():
        Dialogue.shout(after_lines)


# --- Aspecto -------------------------------------------------------------------------------------------------------

func _build_model() -> void:
    var path := "res://assets/characters/infected/vinish/zombie_%s.glb" % kind
    var scene := load(path) as PackedScene
    if scene == null:
        push_warning("fleeing_survivor: no existe el modelo %s" % path)
        return
    _model = scene.instantiate() as Node3D
    _model.name = "Model"
    add_child(_model)
    Player._make_textures_crisp(_model)
    _dress()
    var skeleton := _find_skeleton(_model)
    if skeleton == null:
        return
    if briefcase:
        _attach_briefcase(skeleton)
    _anim = AnimationPlayer.new()
    _anim.name = "AnimationPlayer"
    add_child(_anim)
    _anim.root_node = _anim.get_path_to(_model)
    _anim.add_animation_library(&"z", _library_for(skeleton))
    _anim.speed_scale = speed / RUN_NATURAL_SPEED
    _anim.play("z/" + RUN_CLIP)
    _anim.seek(0.0, true)
    _anim.pause()


## Piel normal, ojos oscuros (nada de ojos lechosos), sin manchas ni tinte gris, y la ropa lisa del color de esta persona. Las texturas del
## modelo traen sangre y rasgaduras pintadas (textura, mapa de normales y color de vértice): se quitan en piel y ropa; el pelo conserva su textura.
func _dress() -> void:
    for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var source := mi.get_active_material(i) as StandardMaterial3D
            if source == null:
                continue
            var material := source.duplicate() as StandardMaterial3D
            var material_name := String(source.resource_name)
            material.vertex_color_use_as_albedo = false   # la sangre y las heridas de estos modelos van pintadas en el color de vértice
            if material_name.begins_with("Skin"):
                material.albedo_texture = null
                material.normal_enabled = false
                material.albedo_color = SKIN
            elif material_name == "Eye":
                material.albedo_color = EYES
            elif material_name.begins_with("Hair") or material_name in ["Teeth", "Gum", "Sole", "Sole_Dark", "Lace", "Button", "Buckle"]:
                continue
            else:
                var at := cloth_names.find(material_name)
                material.albedo_texture = null
                material.normal_enabled = false
                if at >= 0 and at < cloth_colors.size():
                    material.albedo_color = cloth_colors[at]
                else:
                    material.albedo_color = PLAIN_CLOTH.get(material_name, Color(0.55, 0.52, 0.48))
            mi.set_surface_override_material(i, material)


func _attach_briefcase(skeleton: Skeleton3D) -> void:
    var bone := skeleton.find_bone("RightHand")
    if bone < 0:
        return
    var holder := BoneAttachment3D.new()
    holder.bone_name = "RightHand"
    skeleton.add_child(holder)
    var box := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.05, 0.3, 0.42)
    box.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.22, 0.13, 0.08)
    material.roughness = 0.6
    box.material_override = material
    box.position = Vector3(0, -0.12, 0.0)
    holder.add_child(box)


static func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child: Node in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null


## Clip Sprint de UAL reasignado al esqueleto de este modelo (mismo método que la biblioteca de los infectados).
func _library_for(skeleton: Skeleton3D) -> AnimationLibrary:
    var key := _model.scene_file_path
    if _library_cache.has(key):
        return _library_cache[key] as AnimationLibrary
    var library := AnimationLibrary.new()
    var source := (load(UAL_ANIMATIONS) as PackedScene).instantiate()
    var player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
    var clip := player.get_animation(RUN_CLIP).duplicate(true) as Animation
    clip.loop_mode = Animation.LOOP_LINEAR
    source.free()
    var skeleton_path := str(_model.get_path_to(skeleton))
    for track in range(clip.get_track_count() - 1, -1, -1):
        var track_path := clip.track_get_path(track)
        if track_path.get_subname_count() == 0:
            continue
        var source_bone := String(track_path.get_subname(0))
        var target_bone: String = Infected.UAL_TO_HUMANOID_BONES.get(source_bone, source_bone)
        if source_bone.to_lower() == "root" or clip.track_get_type(track) != Animation.TYPE_ROTATION_3D or skeleton.find_bone(target_bone) < 0:
            clip.remove_track(track)   # sin movimiento de raíz ni posiciones: el desplazamiento lo da el código
            continue
        clip.track_set_path(track, NodePath("%s:%s" % [skeleton_path, target_bone]))
    library.add_animation(RUN_CLIP, clip)
    RETARGET.apply(library, skeleton, _model, skeleton_path)
    _library_cache[key] = library
    return library
