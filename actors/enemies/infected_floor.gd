extends RefCounted
## En el suelo (tirado, levantándose o muerto) ningún brazo ni pierna atraviesa el piso. Los clips son de otros cuerpos: con uno de piernas o
## brazos más largos la mano quedaba 4 cm bajo el piso y la punta del pie 8. Después de cada cuadro de la animación se sube lo justo la
## articulación que se pasó, girando el hueso del que cuelga; lo que no toca el piso queda como lo dejó el clip.

## Cada hueso que gira → el que tiene que quedar sobre el piso y a qué altura (m): el grosor de la carne bajo la articulación.
const JOINTS: Array = [
    ["LeftUpperArm", "LeftLowerArm", 0.045], ["LeftLowerArm", "LeftHand", 0.03], ["LeftHand", "LeftMiddleDistal", 0.012],
    ["RightUpperArm", "RightLowerArm", 0.045], ["RightLowerArm", "RightHand", 0.03], ["RightHand", "RightMiddleDistal", 0.012],
    ["LeftUpperLeg", "LeftLowerLeg", 0.055], ["LeftLowerLeg", "LeftFoot", 0.05], ["LeftFoot", "LeftToes", 0.03],
    ["RightUpperLeg", "RightLowerLeg", 0.055], ["RightLowerLeg", "RightFoot", 0.05], ["RightFoot", "RightToes", 0.03],
]

var _body: Infected
var _skeleton: Skeleton3D
var _joints: Array = []


func setup(body: Infected, skeleton: Skeleton3D, anim: AnimationPlayer) -> void:
    _body = body
    _skeleton = skeleton
    if skeleton == null or anim == null:
        return
    for joint: Array in JOINTS:
        var bone := skeleton.find_bone(joint[0])
        var tip := skeleton.find_bone(joint[1])
        if bone >= 0 and tip >= 0:
            _joints.append([bone, tip, joint[2]])
    anim.mixer_applied.connect(_touch)


func _touch() -> void:
    if _body.state in [Infected.State.LYING, Infected.State.RISING, Infected.State.DEAD]:
        lift(_skeleton, _joints, _body.global_position.y)


## Sube cada articulación que quedó bajo `floor_y`, del hombro (o la cadera) hacia la punta.
static func lift(skeleton: Skeleton3D, joints: Array, floor_y: float) -> void:
    var to_floor := skeleton.global_transform.affine_inverse()
    var up := (to_floor.basis * Vector3.UP).normalized()
    var scale := skeleton.global_transform.basis.get_scale().y
    for joint: Array in joints:
        var bone_pose := skeleton.get_bone_global_pose(joint[0])
        var tip := skeleton.get_bone_global_pose(joint[1]).origin
        var missing := floor_y + float(joint[2]) - (skeleton.global_transform * tip).y
        if missing <= 0.001:
            continue
        var arm := tip - bone_pose.origin
        var length := arm.length()
        var rise := arm.dot(up)
        var flat := arm - up * rise
        if length < 0.01 or flat.length() < 0.001:
            continue
        rise = clampf(rise + missing / scale, -length, length * 0.95)
        var aimed := flat.normalized() * sqrt(length * length - rise * rise) + up * rise
        bone_pose.basis = Basis(Quaternion(arm / length, aimed.normalized())) * bone_pose.basis
        var parent := skeleton.get_bone_parent(joint[0])
        var above := skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
        skeleton.set_bone_pose_rotation(joint[0], (above.orthonormalized().inverse() * bone_pose.basis.orthonormalized()).get_rotation_quaternion())
