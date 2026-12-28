extends Node3D
## Elenco de una escena en vivo: arma los modelos al cargar la sala y los pone en el cuadro que pide el reloj de live_scene.gd.
## Isabella actúa con una copia de su propio modelo (mismo cuerpo y misma ropa); la del juego queda oculta mientras dura la escena.

const ISABELLA := preload("res://assets/characters/isabella/isabella.glb")
const SOFT_PACK := preload("res://assets/characters/isabella/mochila_juego.res")   # sigue la espalda al inclinarse
const SALINAS := preload("res://assets/characters/salinas/salinas.glb")
const SALINAS_CORTADO := preload("res://assets/characters/salinas/salinas_cortado.glb")
const VIEJA := preload("res://assets/characters/vieja/vieja.glb")   # solo la mano y la manga: nunca se le ve la cara
const FACE_BLOOD := preload("res://assets/characters/isabella/isabella_cabeza_sangre.jpg")
const SOAK := preload("res://shaders/blood_soak.gdshader")
const HEADS := {&"salinas": "Bip01 Head", &"isabella": "Head"}

## Animaciones por nombre: «salinas_lista», «isabella_lista», «objetos_lista»…
@export var clips: Dictionary[StringName, Animation] = {}
## Objetos que se mueven con la escena (hoja, lápiz): nodos hijos de este.

var _soak := ShaderMaterial.new()
var _skeletons: Dictionary[StringName, Skeleton3D] = {}
var _players: Dictionary[StringName, AnimationPlayer] = {}
var _player: Player
var _leo: Node3D
var _playing: Dictionary = {}


func _ready() -> void:
    _add_person(&"salinas", SALINAS)
    _add_person(&"isabella", ISABELLA)
    IsabellaLook.close_up(person(&"isabella"))
    (person(&"isabella").find_child("Mochila", true, false) as MeshInstance3D).mesh = SOFT_PACK
    _add_person(&"vieja", VIEJA)
    person(&"vieja").visible = false
    _add_half(&"torso", "Piernas")
    _add_half(&"piernas", "Torso")
    _soak.shader = SOAK
    person(&"isabella").visible = false
    var props := AnimationPlayer.new()
    add_child(props)
    props.root_node = props.get_path_to(self)
    _players[&"objetos"] = props
    for who: StringName in _players:
        var library := AnimationLibrary.new()
        var source := "salinas" if who == &"torso" else String(who)   # el torso repite la actuación del cuerpo entero
        for clip: StringName in clips:
            if String(clip).begins_with(source + "_"):
                library.add_animation(clip, clips[clip])
        _players[who].add_animation_library(&"", library)


func _add_person(who: StringName, scene: PackedScene) -> void:
    var model := scene.instantiate() as Node3D
    model.name = String(who).capitalize()
    add_child(model)
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        mesh.extra_cull_margin = 16.0   # el cuerpo se mueve lejos del origen del modelo
    var player := AnimationPlayer.new()
    model.add_child(player)
    player.root_node = player.get_path_to(skeleton)
    skeleton.motion_scale = 1.0   # las posiciones ya vienen en metros de la sala
    _skeletons[who] = skeleton
    _players[who] = player


## Una mitad del teniente («El tope»): mismo esqueleto, sin la otra mitad y con la ropa del cuerpo entero.
func _add_half(who: StringName, other: String) -> void:
    _add_person(who, SALINAS_CORTADO)
    var whole := person(&"salinas").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var clothes := {}
    for i in whole.mesh.get_surface_count():
        clothes[whole.mesh.surface_get_material(i).resource_name] = whole.mesh.surface_get_material(i)
    for mesh: MeshInstance3D in person(who).find_children("*", "MeshInstance3D", true, false):
        if String(mesh.name) == other:
            mesh.free()
            continue
        for i in mesh.mesh.get_surface_count():
            mesh.set_surface_override_material(i, clothes.get(mesh.mesh.surface_get_material(i).resource_name))
    person(who).visible = false


## Cambia el cuerpo entero por las dos mitades (o al revés).
func split(cut: bool) -> void:
    person(&"salinas").visible = not cut
    person(&"torso").visible = cut
    person(&"piernas").visible = cut


## Salpicaduras en la cara de Isabella.
func stain(on: bool) -> void:
    for mesh: MeshInstance3D in person(&"isabella").find_children("Cara", "MeshInstance3D", true, false):
        for i in mesh.mesh.get_surface_count():
            var clean := mesh.mesh.surface_get_material(i) as BaseMaterial3D
            if clean.resource_name == "isa_cabeza":
                (mesh.get_surface_override_material(i) as BaseMaterial3D).albedo_texture = FACE_BLOOD if on else clean.albedo_texture


## Con la lámpara rasante, los mechones de Isabella se hacen sombra dentada entre ellos: en esos planos su cabeza no da sombra.
func head_shadow(on: bool) -> void:
    for mesh: MeshInstance3D in person(&"isabella").find_children("Cara", "MeshInstance3D", true, false):
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func person(who: StringName) -> Node3D:
    return get_node(String(who).capitalize())


func begin(player: Player, acting: Dictionary) -> void:
    _player = player
    _playing = acting
    for who: StringName in acting:
        _players[who].play(acting[who])
        _players[who].pause()
    person(&"isabella").visible = true
    person(&"vieja").visible = acting.has(&"vieja")
    player.model.visible = false
    _leo = get_tree().get_first_node_in_group("leo") as Node3D
    if _leo != null:
        _leo.visible = false


func pose(t: float) -> void:
    for who: StringName in _playing:
        _players[who].seek(minf(t, clips[_playing[who]].length), true)


## Fuera de escena: el teniente (y sus cosas) sigue en el segundo `t` de una actuación.
func rest(clip: StringName, props: StringName, t: float) -> void:
    _playing = {&"salinas": clip, &"objetos": props}
    for who: StringName in _playing:
        _players[who].play(_playing[who])
        _players[who].pause()
    pose(t)


## Todos en el segundo `t`, sin jugador ni escena; Isabella y la mano no se ven.
func show_bodies(acting: Dictionary, t: float) -> void:
    _playing = acting
    for who: StringName in acting:
        _players[who].play(acting[who])
        _players[who].pause()
    pose(t)
    person(&"isabella").visible = false
    person(&"vieja").visible = false


## Sangre que sube por la ropa del teniente hasta la altura `level` (0 = limpio; la capa ni se dibuja).
## `upright_at`: segundo de la actuación en que estaba de pie (menos de 0 = ahora): la mancha sigue a la ropa desde ahí.
func soak(level: float, center: Vector3, upright_at := -1.0) -> void:
    var turn := Projection(Transform3D.IDENTITY)
    if upright_at >= 0.0:
        var body: Skeleton3D = _skeletons[&"torso"]
        var clip: Animation = clips[_playing[&"torso"]]
        var path := NodePath(".:" + body.get_bone_name(0))
        var stood := Transform3D(Basis(clip.rotation_track_interpolate(clip.find_track(path, Animation.TYPE_ROTATION_3D), upright_at)), clip.position_track_interpolate(clip.find_track(path, Animation.TYPE_POSITION_3D), upright_at))
        turn = Projection(body.global_transform * stood * (body.global_transform * body.get_bone_global_pose(0)).affine_inverse())
    _soak.set_shader_parameter("upright", turn)
    _soak.set_shader_parameter("level_y", level)
    _soak.set_shader_parameter("center", to_global(center))
    for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return person(&"salinas").is_ancestor_of(m) or person(&"torso").is_ancestor_of(m)):
        if (mesh.material_overlay != null) != (level > 0.0):
            mesh.material_overlay = _soak if level > 0.0 else null


func skeletons_of(who: String) -> Array:
    return [_skeletons[&"salinas"], _skeletons[&"torso"]] if who == "salinas" else []


func head_of(who: StringName) -> Vector3:
    var skeleton := _skeletons[who]
    return to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(HEADS[who])).origin)


func end() -> void:
    person(&"vieja").visible = false
    person(&"isabella").visible = false
    stain(false)
    if is_instance_valid(_player):
        _player.model.visible = true
    if is_instance_valid(_leo):
        _leo.visible = true
