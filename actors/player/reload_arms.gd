extends SkeletonModifier3D
## La recarga solo de la cintura para arriba: las piernas las lleva el movimiento de siempre (quieta o caminando), así puede arrancar
## mientras recarga sin que los pies patinen. Copia los giros de «Pistol_Reload» del pecho hacia arriba, al ritmo de la recarga del arma: el
## movimiento termina justo cuando entran las balas. Corre primero, antes del culatazo, la postura y las manos (weapon_hold.gd).

const CLIP := "cony/Pistol_Reload"
## Lo que manda el movimiento de abajo. En este esqueleto los muslos cuelgan de «Spine», así que se parte en el pecho.
const LOWER: PackedStringArray = ["Hips", "Spine", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "LeftToes", "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes"]
const EASE := 8.0   # por segundo: cuánto demora en tomar y soltar los brazos

var _player: Player
var _clip: Animation
var _chest := -1
var _trunk := PackedInt32Array()   # pistas de cadera y espalda: dicen hacia dónde mira el pecho en el movimiento original
var _tracks := {}   # hueso -> pista
var _weight := 0.0
var _progress := 1.0


func setup(player: Player, skeleton: Skeleton3D) -> Node:
    _player = player
    _clip = player.anim.get_animation(CLIP)
    _chest = skeleton.find_bone("Chest")
    for i in _clip.get_track_count():
        if _clip.track_get_type(i) != Animation.TYPE_ROTATION_3D:
            continue
        var bone := String(_clip.track_get_path(i).get_concatenated_subnames())
        if bone in LOWER:
            if bone == "Hips":
                _trunk.insert(0, i)
            elif bone == "Spine":
                _trunk.append(i)
        elif skeleton.find_bone(bone) >= 0:
            _tracks[skeleton.find_bone(bone)] = i
    set_active(false)
    return self


func _process(_delta: float) -> void:
    if (_player.combat.reloading or _weight > 0.0) != active:
        set_active(not active)


func _process_modification_with_delta(delta: float) -> void:
    var skeleton := get_skeleton()
    var on: bool = _player.combat.reloading and _player.is_alive()
    _weight = move_toward(_weight, 1.0 if on else 0.0, EASE * minf(delta, 0.05))
    if on:
        _progress = _player.combat.reload_progress()
    elif not _player.is_alive() or _player.is_down():
        _weight = 0.0
    if _weight <= 0.0:
        return
    var at := _progress * _clip.length
    var w := smoothstep(0.0, 1.0, _weight)
    for bone: int in _tracks:
        var turn := _clip.rotation_track_interpolate(_tracks[bone], at)
        if bone == _chest:   # el pecho queda mirando a donde mira en la recarga, aunque la cadera se mueva con el paso
            var trunk := Quaternion.IDENTITY
            for i in _trunk:
                trunk *= _clip.rotation_track_interpolate(i, at)
            turn = skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion().inverse() * trunk * turn
        skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(turn, w))
