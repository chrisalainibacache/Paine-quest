extends Node
## Pega la sombra a los pies: le pasa a blob_shadow.gdshader dónde está cada suela y cuánto pisa. Sirve para Isabella, los infectados y Skull.
## Uso: FOOT_SHADOW.attach(sombra, esqueleto, huesos, medio ancho de la suela). `bones`: tobillo y punta izquierdos, tobillo y punta derechos;
## una punta «» es la de un pie de un solo hueso (Skull): queda a LONG metros del tobillo, hacia adelante.

const HUMAN: Array[String] = ["LeftFoot", "LeftToes", "RightFoot", "RightToes"]
## Desde qué altura del pie (m sobre su reposo) la suela ya no deja sombra.
const OFF_FLOOR := 0.10
const LONG := 0.20

var _shadow: MeshInstance3D
var _skeleton: Skeleton3D
var _bones: Array[int] = []
var _rest: Array[float] = []
## Punto de cada hueso que se sigue (cero: su origen).
var _points: Array[Vector3] = []
var _material: ShaderMaterial
## Lo que la suela sobresale del hueso de la punta y del tobillo hacia el talón, en metros.
var _toe := 0.06
var _heel := 0.05
## Cuánto va en el aire la suela más baja (m).
var gap := 0.0


static func attach(shadow: MeshInstance3D, skeleton: Skeleton3D, bones: Array[String] = HUMAN, sole := 0.05) -> Node:
    if shadow == null or skeleton == null:
        return null
    var node: Node = new()
    var last := -1
    for bone in bones:
        var index := last if bone.is_empty() else skeleton.find_bone(bone)
        if index < 0:
            node.free()
            return null
        last = index
        var rest := skeleton.get_bone_global_rest(index)
        var point := rest.affine_inverse() * (rest.origin + Vector3(0, 0, LONG)) if bone.is_empty() else Vector3.ZERO
        node._bones.append(index)
        node._points.append(point)
        node._rest.append((skeleton.global_transform * rest * point).y - shadow.global_position.y)
    node.name = "FootShadow"
    node._shadow = shadow
    node._skeleton = skeleton
    node._material = shadow.material_override.duplicate()   # cada cuerpo tiene sus pies
    node._material.set_shader_parameter("size", (shadow.mesh as PlaneMesh).size)
    node._material.set_shader_parameter("sole", sole)
    node._toe = sole * 1.1
    node._heel = sole * 0.9
    shadow.material_override = node._material
    shadow.add_child(node)
    skeleton.skeleton_updated.connect(node._follow)
    return node


## Con la pose que se dibuja: después de los ajustes de cadera, postura y brazos (los SkeletonModifier3D), que no quedan guardados en los huesos.
func _follow() -> void:
    if not _shadow.is_visible_in_tree():
        return
    var to_plane := _shadow.global_transform.affine_inverse()
    var press := Vector2.ZERO
    gap = INF
    for side in 2:
        var ankle := to_plane * _point(side * 2)
        var toe := to_plane * _point(side * 2 + 1)
        var lift := minf(ankle.y - _rest[side * 2], toe.y - _rest[side * 2 + 1])
        gap = minf(gap, lift)
        press[side] = 1.0 - smoothstep(0.02, OFF_FLOOR, lift)
        var from := Vector2(ankle.x, ankle.z)
        var to := Vector2(toe.x, toe.z)
        var ahead := (to - from).normalized()
        from -= ahead * _heel
        to += ahead * _toe
        _material.set_shader_parameter("right_foot" if side else "left_foot", Vector4(from.x, from.y, to.x, to.y))
    _material.set_shader_parameter("press", press)


func _point(i: int) -> Vector3:
    return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_bones[i]) * _points[i])
