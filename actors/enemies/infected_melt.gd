extends SkeletonModifier3D
## Paso suave entre dos posturas que no vienen del mismo clip: del golpe a tendido, de sentado contra la pared a levantarse, de moribundo a
## muerto. Guarda la postura de ese instante y la va soltando sobre la que lleva la animación. Sin esto el cuerpo saltaba de una a otra en un
## cuadro. Cuelga del esqueleto, después del andar.

var _from: Array[Quaternion] = []
var _hips := -1
var _hips_from := Vector3.ZERO
var _t := 0.0
var _length := 0.5


func _init() -> void:
    active = false


func start(seconds: float) -> void:
    var skeleton := get_skeleton()
    if skeleton == null or (active and _t == 0.0):   # la de este mismo cuadro ya está guardada (antes de que finish() pusiera el cuerpo en reposo)
        return
    _hips = skeleton.find_bone("Hips")
    _from.resize(skeleton.get_bone_count())
    for i in _from.size():
        _from[i] = skeleton.get_bone_pose_rotation(i)
    if _hips >= 0:
        _hips_from = skeleton.get_bone_pose_position(_hips)
    _t = 0.0
    _length = seconds
    active = true


## El cuerpo cambió de lugar en este cuadro: la postura guardada sigue donde estaba (`offset` en el mundo) y llega en `seconds`.
func carry(offset: Vector3, seconds: float) -> void:
    _length = seconds
    if active and _hips >= 0:
        var parent := get_skeleton().get_bone_parent(_hips)
        var frame := get_skeleton().global_transform * (get_skeleton().get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY)
        _hips_from += frame.basis.inverse() * offset


func _process_modification_with_delta(delta: float) -> void:
    var skeleton := get_skeleton()
    _t += delta
    var keep := 1.0 - smoothstep(0.0, 1.0, _t / _length)
    if skeleton == null or keep <= 0.0:
        active = false
        return
    for i in _from.size():
        skeleton.set_bone_pose_rotation(i, skeleton.get_bone_pose_rotation(i).slerp(_from[i], keep))
    if _hips >= 0:
        skeleton.set_bone_pose_position(_hips, skeleton.get_bone_pose_position(_hips).lerp(_hips_from, keep))
