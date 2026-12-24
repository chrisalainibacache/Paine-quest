extends Interactable
## Persona que se queda en la sala después de su escena (live_cue.gd la destapa con `reveals`): sigue con la misma actuación, ida y vuelta, y
## conversa. Cada vez que se le habla dice lo siguiente; la última se repite. Si la escena es de una visita anterior, ya se fue.

## Animación de data/live/<escena>/, en coordenadas de la sala.
@export var clip := ""
@export var model := ""
@export var gone_flag := ""
@export var talks: Array[PackedStringArray] = []

var _said := 0
var _body: Node3D


func _ready() -> void:
    super()
    if GameState.has_flag(gone_flag):
        queue_free()
        return
    visibility_changed.connect(_show_body)
    _show_body.call_deferred()


func can_interact() -> bool:
    return is_visible_in_tree() and not talks.is_empty()


func interact(_player: Player) -> void:
    var lines := talks[mini(_said, talks.size() - 1)]
    _said += 1
    await Dialogue.say(Array(lines))


## El cuerpo se arma recién cuando se va a ver: antes no pesa.
func _show_body() -> void:
    if _body != null or not is_visible_in_tree():
        return
    _body = (load(model) as PackedScene).instantiate() as Node3D
    add_child(_body)
    _body.top_level = true   # la actuación ya viene en metros de la sala
    _body.global_transform = (get_parent() as Node3D).global_transform
    var skeleton := _body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    skeleton.motion_scale = 1.0
    for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
        mesh.extra_cull_margin = 30.0
        mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    var library := AnimationLibrary.new()
    var loop := (load(clip) as Animation).duplicate() as Animation
    loop.loop_mode = Animation.LOOP_PINGPONG
    library.add_animation(&"quieto", loop)
    var player := AnimationPlayer.new()
    _body.add_child(player)
    player.root_node = player.get_path_to(skeleton)
    player.add_animation_library(&"", library)
    player.play(&"quieto")
