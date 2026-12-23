extends BoneAttachment3D
## El fierro que Isabella lleva en la mano izquierda entre el tren y la puerta del vagón (stalker_train.gd, stalker_siege.gd). No es un
## ítem de la mochila: así nunca falta espacio para tomarlo. Se esconde mientras apunta.

const TAKEN := "train:bar"
const PLACED := "train:barred"
const LENGTH := 0.95

var _player: Player


## Una barra delgada, tendido a lo largo de X.
static func make_mesh() -> MeshInstance3D:
    var tube := CylinderMesh.new()
    tube.top_radius = 0.012
    tube.bottom_radius = 0.015
    tube.height = LENGTH
    tube.radial_segments = 7
    tube.rings = 1
    var bar := MeshInstance3D.new()
    bar.mesh = tube
    bar.material_override = load("res://levels/kit/materials/metal.tres")
    bar.rotation.z = PI / 2.0
    return bar


## Se lo pone en la mano si lo tomó y todavía no lo usa (también al cargar la partida).
static func sync(player: Player) -> void:
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    if skeleton == null:
        return
    var old := skeleton.get_node_or_null("HeldBar")
    var wanted := GameState.has_flag(TAKEN) and not GameState.has_flag(PLACED)
    player.hands_full = wanted
    if old != null and not wanted:
        old.queue_free()
    elif old == null and wanted:
        var held: BoneAttachment3D = load("res://levels/kit/held_bar.gd").new()
        held.name = "HeldBar"
        held.bone_name = "LeftHand"
        held._player = player
        skeleton.add_child(held)
        var bar := make_mesh()
        bar.position = Vector3(0.0, 0.085, 0.03)
        held.add_child(bar)


func _process(_delta: float) -> void:
    visible = _player != null and not _player.combat.aiming and not _player.is_down()
