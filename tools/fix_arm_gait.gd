extends SceneTree
## Corrige los brazos de Walk y Jog de Isabella en cony_animations.res:
## caminata con los brazos sueltos a los costados (balanceo suave) y trote con los codos
## doblados pero separados del cuerpo (no los puños juntos al pecho). Las piernas no se tocan.
## Cada brazo se balancea al contrario de la pierna del mismo lado. Se puede repetir sin problema.
## Uso (tras bake_animations.gd): xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/fix_arm_gait.gd

const LIBRARY := "res://actors/player/cony_animations.res"
const SAMPLES := 96
## Por animación: balanceo del brazo (grados), flexión del codo base y extra con el brazo adelante,
## apertura lateral del brazo y del antebrazo.
const PARAMS := {
    "Walk": {"cycles": 1, "swing": 28.0, "flex": 14.0, "flex_extra": 12.0, "abd_up": 7.0, "abd_low": 5.0},
    "Jog": {"cycles": 3, "swing": 42.0, "flex": 66.0, "flex_extra": 10.0, "abd_up": 12.0, "abd_low": 8.0},
}

var _skeleton: Skeleton3D
var _player: AnimationPlayer


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var library := load(LIBRARY) as AnimationLibrary
    var model := (load("res://assets/characters/ignacia/ignacia.glb") as PackedScene).instantiate() as Node3D
    root.add_child(model)
    _skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
    _player = AnimationPlayer.new()
    model.add_child(_player)
    _player.root_node = _player.get_path_to(model)
    _player.add_animation_library(&"cony", library)
    for anim_name: String in PARAMS:
        var anim := library.get_animation(anim_name)
        # Jog viene de un archivo aparte (Mixamo): se incrusta una copia en la biblioteca para que el cambio se guarde.
        if anim.resource_path != "" and not anim.resource_path.begins_with(LIBRARY):
            anim = anim.duplicate(true) as Animation
            library.remove_animation(anim_name)
            library.add_animation(anim_name, anim)
        _fix(anim, anim_name, PARAMS[anim_name])
    var err := ResourceSaver.save(library, LIBRARY, ResourceSaver.FLAG_COMPRESS)
    print("fix_arm_gait: ", error_string(err))
    quit(0 if err == OK else 1)


func _fix(anim: Animation, anim_name: String, p: Dictionary) -> void:
    var hips := _skeleton.find_bone("Hips")
    # Sin una animación activa, seek() no mueve el esqueleto (y las dos fases salían iguales).
    _player.play("cony/" + anim_name)
    _player.pause()
    # Pasada 1: posición adelante/atrás de cada pie en el ciclo (para saber hacia dónde va cada brazo).
    var foot_z := {}
    foot_z["Left"] = []
    foot_z["Right"] = []   # dos arrays distintos (un literal repetido compartía la misma instancia)
    for i in SAMPLES:
        _player.seek(anim.length * i / SAMPLES, true)
        _player.advance(0.0)
        var hip_z := _skeleton.get_bone_global_pose(hips).origin.z
        for side: String in foot_z:
            foot_z[side].append(_skeleton.get_bone_global_pose(_skeleton.find_bone(side + "Foot")).origin.z - hip_z)
    # Fase de cada pie dentro del ciclo (Fourier a la frecuencia de la marcha): el brazo de cada lado se mueve como un
    # coseno opuesto a su pierna. Así el balanceo es siempre completo, aunque los pies queden casi siempre detrás de la
    # cadera en el trote (con la señal cruda los brazos quedaban adelantados todo el ciclo: parecía esposado).
    var cycles := float(p["cycles"])
    var phase := {}
    for side: String in foot_z:
        var mean := 0.0
        for z: float in foot_z[side]:
            mean += z / SAMPLES
        var a := 0.0
        var b := 0.0
        for i in SAMPLES:
            var w := TAU * cycles * i / SAMPLES
            a += (foot_z[side][i] - mean) * cos(w)
            b += (foot_z[side][i] - mean) * sin(w)
        phase[side] = atan2(b, a)
    # Pasada 2: nuevas rotaciones de brazo y antebrazo en cada muestra.
    var keys := {}
    for side: String in ["Left", "Right"]:
        keys[side + "UpperArm"] = []
        keys[side + "LowerArm"] = []
    for i in SAMPLES:
        _player.seek(anim.length * i / SAMPLES, true)
        _player.advance(0.0)
        for side: String in ["Left", "Right"]:
            var sig: float = -cos(TAU * cycles * i / SAMPLES - phase[side])
            var q := _arm_rotations(side, sig, p)
            keys[side + "UpperArm"].append(q[0])
            keys[side + "LowerArm"].append(q[1])
    for bone_name: String in keys:
        var track := anim.find_track(NodePath("%GeneralSkeleton:" + bone_name), Animation.TYPE_ROTATION_3D)
        if track < 0:
            push_error("sin pista para " + bone_name)
            continue
        while anim.track_get_key_count(track) > 0:
            anim.track_remove_key(track, 0)
        for i in SAMPLES:
            anim.rotation_track_insert_key(track, anim.length * i / SAMPLES, keys[bone_name][i])
        anim.rotation_track_insert_key(track, anim.length, keys[bone_name][0])
    print("fix_arm_gait: ", anim_name, " listo")


## Rotaciones locales nuevas [brazo, antebrazo] para el instante en que el esqueleto ya está posado.
func _arm_rotations(side: String, sig: float, p: Dictionary) -> Array:
    var sign_x := 1.0 if side == "Left" else -1.0
    var shoulder := _skeleton.find_bone(side + "Shoulder")
    var upper := _skeleton.find_bone(side + "UpperArm")
    var lower := _skeleton.find_bone(side + "LowerArm")
    var hand := _skeleton.find_bone(side + "Hand")
    var swing := deg_to_rad(float(p["swing"])) * sig
    var flex := deg_to_rad(float(p["flex"]) + float(p["flex_extra"]) * sig)
    var abd_up := deg_to_rad(float(p["abd_up"]))
    var abd_low := deg_to_rad(float(p["abd_low"]))
    var upper_dir := _dir(sign_x, swing, abd_up)
    var lower_dir := _dir(sign_x, swing + flex, abd_low)
    var parent_basis := _skeleton.get_bone_global_pose(shoulder).basis
    var upper_q := _aim(parent_basis, _skeleton.get_bone_pose_rotation(upper),
        _skeleton.get_bone_rest(lower).origin, upper_dir)
    var lower_q := _aim(parent_basis * Basis(upper_q), _skeleton.get_bone_pose_rotation(lower),
        _skeleton.get_bone_rest(hand).origin, lower_dir)
    return [upper_q, lower_q]


## Dirección deseada (adelante = +Z, izquierda = +X, abajo = -Y): ángulo hacia adelante y apertura lateral.
func _dir(sign_x: float, forward: float, abduction: float) -> Vector3:
    return Vector3(sign_x * sin(abduction), -cos(forward), sin(forward)).normalized()


## Gira el hueso por el camino más corto hasta que apunte a «desired» y devuelve su rotación local.
func _aim(parent_basis: Basis, local_q: Quaternion, child_offset: Vector3, desired: Vector3) -> Quaternion:
    var current := parent_basis * Basis(local_q)
    var from_dir := (current * child_offset).normalized()
    var turned := Basis(Quaternion(from_dir, desired)) * current
    return (parent_basis.inverse() * turned).get_rotation_quaternion()
