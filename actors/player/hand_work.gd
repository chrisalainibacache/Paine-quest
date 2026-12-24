extends "res://actors/player/weapon_hold.gd"
## Isabella trabaja con las manos sobre algo que se mueve (cierra una puerta, pone un fierro): cada mano sigue un punto del mundo y el cuerpo se
## inclina hacia allá. Va encima del movimiento que traiga (caminar, estar parada). Lo maneja la escena que la hace trabajar.

## Cómo queda la mano: palma apoyada en una hoja, o cerrada sobre una barra.
const FLAT := "flat"
const BAR := "bar"
const PALM := {FLAT: Vector3(0.0, 0.075, 0.012), BAR: Vector3(0.0, 0.082, 0.026)}
const FINGERS_OF := {FLAT: [8.0, 10.0, 8.0], BAR: [70.0, 66.0, 38.0]}

## Grados que se inclina hacia adelante.
var lean := 0.0
var _hands := {"Left": {"weight": 0.0}, "Right": {"weight": 0.0}}


static func of(player: Player) -> SkeletonModifier3D:
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    var work: SkeletonModifier3D = skeleton.get_node_or_null("HandWork")
    if work == null:
        work = load("res://actors/player/hand_work.gd").new()
        work.name = "HandWork"
        skeleton.add_child(work)
        work.setup(player, skeleton)
    return work


## `at`: dónde va el centro de la palma. `fingers` y `palm`: hacia dónde apuntan los dedos y la palma (mundo).
func hand(side: String, at: Vector3, fingers: Vector3, palm: Vector3, kind: String, weight: float) -> void:
    _hands[side] = {"at": at, "fingers": fingers, "palm": palm, "kind": kind, "weight": clampf(weight, 0.0, 1.0)}


func drop() -> void:
    for side: String in _hands:
        _hands[side]["weight"] = 0.0
    lean = 0.0


func _holding() -> bool:
    return lean != 0.0 or _hands["Left"]["weight"] > 0.0 or _hands["Right"]["weight"] > 0.0


func _process(_delta: float) -> void:
    if _holding() != active:
        set_active(not active)


func _process_modification_with_delta(_delta: float) -> void:
    if lean != 0.0:
        var side_axis := _right.normalized()
        for bone: String in ["Spine", "Chest"]:
            _turn(bone, Basis(side_axis, deg_to_rad(-lean * 0.5)) * _pose(bone).basis.orthonormalized())
        _turn("Neck", Basis(side_axis, deg_to_rad(lean * 0.6)) * _pose("Neck").basis.orthonormalized())
    var to_skeleton := _skeleton.global_transform.affine_inverse()
    for side: String in _hands:
        var goal: Dictionary = _hands[side]
        var weight: float = goal["weight"]
        if weight <= 0.0:
            continue
        var y := (to_skeleton.basis * (goal["fingers"] as Vector3)).normalized()
        var palm := (to_skeleton.basis * (goal["palm"] as Vector3)).normalized()
        var z := (palm - y * palm.dot(y)).normalized()
        var frame := Basis(y.cross(z), y, z)
        var kind: String = goal["kind"]
        _reach(side, Transform3D(frame, to_skeleton * (goal["at"] as Vector3) - frame * (PALM[kind] * _unit)), smoothstep(0.0, 1.0, weight))
        for finger in FINGERS:
            _curl(side, finger, FINGERS_OF[kind], weight)
