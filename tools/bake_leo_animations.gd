extends SceneTree
## Hornea las animaciones de Leo (galope, trote, sentarse, echarse, bufido, acicalarse)
## con keyframes sobre los huesos del esqueleto de leo.glb y las guarda en un .res.
## Uso: godot --headless --path . -s res://tools/bake_leo_animations.gd
## Los ángulos se dan en el espacio del esqueleto: X adelante, Y a la izquierda, Z arriba.
## Giro sobre Y positivo = la punta va hacia atrás/abajo (pata atrás, nariz abajo).
## Cada pose es un diccionario hueso -> Quaternion que se ACUMULA hacia los hijos (como FK en ejes del mundo).
## Al final mide la velocidad natural de cada ciclo (pies apoyados) y ajusta la duración para
## que coincida con la velocidad de juego: así los pies no patinan con speed_scale = 1.

const SRC := "res://assets/characters/leo/leo.glb"
const OUT := "res://assets/characters/leo/leo_animations.res"
const PREFIX := "Body/CatArmature/Skeleton3D:"
const FPS := 30.0
const BONES := 20
# Índices de hueso (los hijos siempre van después del padre).
const HIPS := 0
const SPINE := 1
const NECK := 2
const HEAD := 3
const FRONT_R := [4, 5, 6]
const FRONT_L := [7, 8, 9]
const TAIL := [10, 11, 12, 13]
const HIND_L := [14, 15, 16]
const HIND_R := [17, 18, 19]
const PAWS := [6, 9, 16, 19]
## Velocidades de juego (m/s) para las que se ajusta cada ciclo: ver leo.gd.
const WALK_SPEED := 0.6
const TROT_SPEED := 1.3
const GALLOP_SPEED := 3.2
## Marchas: fracción de ciclo con el pie en el suelo, desfase de cada pata en el orden de PAWS
## (delantera derecha, delantera izquierda, trasera izquierda, trasera derecha), amplitud (grados
## adelante/atrás) y flexión máxima al levantar, delanteras y traseras.
## Poses de reposo que se apoyan solas en el suelo: margen (m) del hueso más bajo.
const GROUNDED := {"SitDown": 0.02, "SitIdle": 0.02, "LieDown": 0.002, "LieIdle": 0.002, "Groom": 0.02}
## Echada: panza en el suelo, codos y pies apoyados y la cola recogida. Calculada sobre la malla (no sobre los huesos: con ellos quedaba 8 cm en el aire).
const LIE_POSE := {   # hueso: giro acumulado
    0: Quaternion(-0.00000, -0.04362, -0.00000, 0.99905),
    1: Quaternion(-0.00000, -0.06105, -0.00000, 0.99813),
    2: Quaternion(0.00000, 0.06976, 0.00000, 0.99756),
    3: Quaternion(0.00000, 0.06976, 0.00000, 0.99756),
    4: Quaternion(-0.04984, 0.60729, 0.03473, 0.79216),
    5: Quaternion(-0.16135, 0.98327, -0.00194, 0.08449),
    6: Quaternion(-0.08452, 0.84766, -0.05338, 0.52105),
    7: Quaternion(-0.00560, 0.87498, 0.00047, 0.48412),
    8: Quaternion(0.00855, 0.98180, -0.00738, 0.18957),
    9: Quaternion(0.00424, 0.62007, 0.01645, 0.78437),
    10: Quaternion(0.04872, -0.86278, -0.10865, 0.49136),
    11: Quaternion(0.25582, -0.00252, -0.20860, 0.94395),
    12: Quaternion(0.19257, 0.43699, -0.44026, 0.76035),
    13: Quaternion(0.64218, 0.76629, 0.01757, 0.01014),
    14: Quaternion(-0.03964, -0.69274, 0.06412, 0.71724),
    15: Quaternion(0.05151, 0.82676, -0.12261, 0.54661),
    16: Quaternion(0.02513, -0.14983, 0.08615, 0.98463),
    17: Quaternion(0.01344, -0.84110, -0.09602, 0.53212),
    18: Quaternion(-0.02216, 0.83719, 0.13903, 0.52849),
    19: Quaternion(-0.02645, -0.15215, -0.03248, 0.98747),
}
const LIE_DROP := Vector3(0.0000, 0.0, -0.1450)
const GAITS := {
    "Walk": {"duty": 0.66, "off": [0.75, 0.25, 0.0, 0.5], "amp": [34.0, 36.0], "lift": [34.0, 38.0]},
    "Trot": {"duty": 0.52, "off": [0.0, 0.5, 0.0, 0.5], "amp": [36.0, 38.0], "lift": [40.0, 46.0]},
    "Gallop": {"duty": 0.34, "off": [0.53, 0.47, 0.0, 0.07], "amp": [52.0, 56.0], "lift": [62.0, 70.0]},
}

var sk: Skeleton3D
var rest_pos0: Vector3
## Salida de medición: {nombre: velocidad natural m/s con la duración base}.
var measured := {}


static func pitch(deg: float) -> Quaternion:
    return Quaternion(Vector3(0, 1, 0), deg_to_rad(deg))


static func yaw(deg: float) -> Quaternion:
    return Quaternion(Vector3(0, 0, 1), deg_to_rad(deg))


static func roll(deg: float) -> Quaternion:
    return Quaternion(Vector3(1, 0, 0), deg_to_rad(deg))


func _init() -> void:
    var scene := (load(SRC) as PackedScene).instantiate()
    sk = scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    rest_pos0 = sk.get_bone_rest(HIPS).origin
    var lib := AnimationLibrary.new()
    # Trote y galope: primero a duración 1 s para medir la velocidad natural; luego se ajusta.
    for gait in ["Walk", "Trot", "Gallop"]:
        var base := _bake(gait, 1.0, true)
        var v1 := _stance_speed(base, gait)
        var target: float = {"Walk": WALK_SPEED, "Trot": TROT_SPEED, "Gallop": GALLOP_SPEED}[gait]
        var length := v1 / target
        var anim := _bake(gait, length, true)
        lib.add_animation(gait, anim)
        print(gait, ": velocidad natural a 1 s = ", snappedf(v1, 0.01), " m/s; duración final ", length, " s -> ", snappedf(_stance_speed(anim, gait), 0.01), " m/s")
    lib.add_animation("SitDown", _bake("SitDown", 0.8, false))
    lib.add_animation("SitIdle", _bake("SitIdle", 3.0, true))
    lib.add_animation("LieDown", _bake("LieDown", 1.1, false))
    lib.add_animation("LieIdle", _bake("LieIdle", 3.0, true))
    lib.add_animation("Hiss", _bake("Hiss", 0.9, true))
    lib.add_animation("Groom", _bake("Groom", 2.4, false))
    # Idle y Walk del glb, copiados con pistas de escala (para que no quede la cola erizada al mezclar).
    var src_player := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    for n in ["Idle"]:
        var copy := src_player.get_animation(n).duplicate(true) as Animation
        copy.loop_mode = Animation.LOOP_LINEAR
        for b in TAIL:
            var t := copy.add_track(Animation.TYPE_SCALE_3D)
            copy.track_set_path(t, NodePath(PREFIX + sk.get_bone_name(b)))
            copy.scale_track_insert_key(t, 0.0, Vector3.ONE)
        var pt := copy.add_track(Animation.TYPE_POSITION_3D)
        copy.track_set_path(pt, NodePath(PREFIX + sk.get_bone_name(HIPS)))
        copy.position_track_insert_key(pt, 0.0, rest_pos0)
        lib.add_animation(n, copy)
    var err := ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
    print("bake_leo_animations: ", lib.get_animation_list().size(), " animaciones -> ", OUT, " (", error_string(err), ")")
    quit(0 if err == OK else 1)


# ---------------------------------------------------------------------------
# Horneado

func _bake(anim_name: String, length: float, loop: bool) -> Animation:
    var anim := Animation.new()
    anim.length = length
    anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
    anim.step = 1.0 / FPS
    var rot_tracks: Array[int] = []
    for i in BONES:
        var t := anim.add_track(Animation.TYPE_ROTATION_3D)
        anim.track_set_path(t, NodePath(PREFIX + sk.get_bone_name(i)))
        rot_tracks.append(t)
    var pos_track := anim.add_track(Animation.TYPE_POSITION_3D)
    anim.track_set_path(pos_track, NodePath(PREFIX + sk.get_bone_name(HIPS)))
    var scale_tracks: Dictionary = {}
    for b in TAIL:  # el grosor se hereda: solo la base de la cola lleva escala
        var t := anim.add_track(Animation.TYPE_SCALE_3D)
        anim.track_set_path(t, NodePath(PREFIX + sk.get_bone_name(b)))
        scale_tracks[b] = t
    var frames := maxi(int(round(length * FPS)), 24 if loop else 1)
    var prev: Array[Quaternion] = []
    prev.resize(BONES)
    for k in range(frames + 1):
        var phase := float(k) / frames if loop else minf(float(k) / frames, 1.0)
        if loop and k == frames:
            phase = 1.0
        var pose := _pose(anim_name, phase, length)
        _apply(pose["rot"], pose["pos"])
        if GROUNDED.has(anim_name):
            _ground(GROUNDED[anim_name] if loop else GROUNDED[anim_name] * _ease(phase))
        for i in BONES:
            var q := sk.get_bone_pose_rotation(i)
            if k > 0 and q.dot(prev[i]) < 0.0:
                q = -q
            prev[i] = q
            anim.rotation_track_insert_key(rot_tracks[i], phase * length, q)
        anim.position_track_insert_key(pos_track, phase * length, sk.get_bone_pose_position(HIPS))
        var puff: float = pose["puff"]
        for b in TAIL:
            var sc := puff if b == TAIL[0] else 1.0
            anim.scale_track_insert_key(scale_tracks[b], phase * length, Vector3(sc, 1.0, sc))
    return anim


## Baja o sube la cadera para que el hueso más bajo (sin la cola) quede apoyado en el suelo
## (con un margen que crece con el grosor de la pose); evita sentadas y echadas flotando.
func _ground(margin: float) -> void:
    var fk := _fk_positions()
    var lowest := 1e9
    for i in BONES:
        if not TAIL.has(i):
            lowest = minf(lowest, fk[i].z)
    var pos := sk.get_bone_pose_position(HIPS)
    pos.z += (0.0043 + margin) - lowest
    sk.set_bone_pose_position(HIPS, pos)


## Pone el esqueleto en reposo y aplica rotaciones acumuladas en ejes del esqueleto.
func _apply(rot: Dictionary, pos: Vector3) -> void:
    sk.reset_bone_poses()
    sk.set_bone_pose_position(HIPS, rest_pos0 + pos)
    var globals: Array[Quaternion] = []
    globals.resize(BONES)
    for i in BONES:
        var parent := sk.get_bone_parent(i)
        var pq := Quaternion.IDENTITY if parent < 0 else globals[parent]
        var local := sk.get_bone_pose_rotation(i)
        if rot.has(i):
            var d: Quaternion = rot[i]
            local = (pq.inverse() * d * pq) * local
            sk.set_bone_pose_rotation(i, local)
        globals[i] = pq * local


## Posiciones globales de todos los huesos (FK propia: Skeleton3D no las actualiza fuera del árbol).
func _fk_positions() -> Array[Vector3]:
    var globals: Array[Transform3D] = []
    var out: Array[Vector3] = []
    for i in BONES:
        var parent := sk.get_bone_parent(i)
        var g := sk.get_bone_pose(i)
        if parent >= 0:
            g = globals[parent] * g
        globals.append(g)
        out.append(g.origin)
    return out


# ---------------------------------------------------------------------------
# Poses

func _pose(anim_name: String, phase: float, length: float) -> Dictionary:
    var rot := {}
    var pos := Vector3.ZERO
    var puff := 1.0
    var tau := phase * TAU
    match anim_name:
        "Walk":
            _gait_legs(rot, "Walk", phase)
            rot[SPINE] = yaw(3.5 * sin(tau))
            rot[HEAD] = yaw(-2.0 * sin(tau)) * pitch(1.5 * sin(tau * 2.0))
            pos = Vector3(0, 0, 0.008 * sin(tau * 2.0))
            _tail(rot, tau, 0.0, 10.0, 1.0, 10.0)
        "Trot":
            _gait_legs(rot, "Trot", phase)
            rot[HIPS] = pitch(-2.0 * sin(tau * 2.0))
            rot[SPINE] = yaw(3.0 * sin(tau))
            rot[HEAD] = pitch(2.0 * sin(tau * 2.0))
            pos = Vector3(0, 0, 0.012 * absf(sin(tau)) - 0.006)
            _tail(rot, tau, 0.0, 12.0, 1.0, 14.0)
        "Gallop":
            # Patas traseras casi juntas, delanteras casi juntas; la espalda se estira y se encoge.
            _gait_legs(rot, "Gallop", phase)
            var wave := sin(tau + 0.9)
            rot[HIPS] = pitch(-9.0 * wave)
            rot[SPINE] = pitch(10.0 * wave)
            rot[NECK] = pitch(-5.0 * wave)
            rot[HEAD] = pitch(-3.0 * wave)
            pos = Vector3(0, 0, 0.045 * sin(tau * 2.0 + 0.5))
            _tail(rot, tau, 0.0, 14.0, 2.0, 22.0)
        "SitIdle":
            _sit_pose(rot, 1.0)
            pos = _sit_offset(1.0)
            rot[HEAD] = pitch(3.0 * sin(tau)) * yaw(5.0 * sin(tau * 2.0))
            _tail(rot, tau, -10.0, 10.0, 1.0, 12.0)
        "SitDown":
            var e := _ease(phase)
            _sit_pose(rot, e)
            pos = _sit_offset(e)
            _tail(rot, tau * 0.0, -10.0 * e, 6.0, 1.0, 8.0)
        "LieIdle":
            _lie_pose(rot, 1.0)
            pos = LIE_DROP
            rot[HEAD] = rot[HEAD] * yaw(4.0 * sin(tau))
            rot[TAIL[3]] = yaw(9.0 * sin(tau)) * rot[TAIL[3]]
        "LieDown":
            var e := _ease(phase)
            _lie_pose(rot, e)
            pos = LIE_DROP * e
        "Hiss":
            # Lomo arqueado, cola erizada y alzada, cabeza baja que se lanza hacia adelante.
            var thrust := maxf(sin(tau * 2.0), 0.0)
            rot[HIPS] = pitch(-14.0)
            rot[SPINE] = pitch(24.0)
            rot[NECK] = pitch(4.0 + 8.0 * thrust)
            rot[HEAD] = pitch(4.0 - 4.0 * thrust)
            for leg in [FRONT_L, FRONT_R]:
                rot[leg[0]] = pitch(-4.0) * pitch(-14.0)
                rot[leg[1]] = pitch(-10.0)
            for leg in [HIND_L, HIND_R]:
                rot[leg[0]] = pitch(-10.0)
                rot[leg[1]] = pitch(14.0)
            # Cola: sube y se curva (erizada).
            rot[TAIL[0]] = pitch(-60.0)
            rot[TAIL[1]] = pitch(-18.0) * yaw(6.0 * sin(tau * 3.0))
            rot[TAIL[2]] = pitch(24.0) * yaw(-6.0 * sin(tau * 3.0))
            rot[TAIL[3]] = pitch(30.0)
            puff = 1.6
            pos = Vector3(-0.02 * thrust, 0, 0.01)
            rot[SPINE] = rot[SPINE] * yaw(4.0 * sin(tau * 4.0))
        "Groom":
            # Sentada, con la pata delantera izquierda levantada y la cabeza bajando a lamerla.
            _sit_pose(rot, 1.0)
            pos = _sit_offset(1.0)
            var lick := 0.5 + 0.5 * sin(tau * 3.0)
            rot[NECK] = pitch(30.0 + 8.0 * lick)
            rot[HEAD] = pitch(22.0 + 14.0 * lick) * roll(-8.0)
            # La pata sube hacia la cara: parte de la vertical (+46 de la sentada) y se adelanta.
            rot[FRONT_L[0]] = pitch(-18.0) * yaw(-12.0)
            rot[FRONT_L[1]] = pitch(-88.0)
            _tail(rot, tau, -8.0, 4.0, 1.0, 8.0)
    return {"rot": rot, "pos": pos, "puff": puff}


static func _ease(x: float) -> float:
    return x * x * (3.0 - 2.0 * x)


## Aplica las 4 patas de una marcha de GAITS (orden: delantera D, delantera I, trasera I, trasera D).
func _gait_legs(rot: Dictionary, gait: String, phase: float) -> void:
    var g: Dictionary = GAITS[gait]
    var legs := [FRONT_R, FRONT_L, HIND_L, HIND_R]
    for j in 4:
        var front := j < 2
        _leg(rot, legs[j], phase + g["off"][j], g["duty"], g["amp"][0 if front else 1], g["lift"][0 if front else 1], front)


## Ciclo de una pata. «adelante» es el ángulo con que el pie alcanza hacia adelante en el contacto.
## phase: 0..1; duty: fracción del ciclo en el suelo; amp: grados adelante/atrás; lift: flexión máxima.
func _leg(rot: Dictionary, leg: Array, phase: float, duty: float, amp: float, lift: float, front: bool) -> void:
    var ph := fposmod(phase, 1.0)
    var swing := 0.0
    var bend := 0.0
    if ph < duty:
        var u := ph / duty
        swing = amp - 2.0 * amp * u
        bend = 6.0 + 4.0 * sin(PI * u)
    else:
        var u := (ph - duty) / (1.0 - duty)
        swing = -amp + 2.0 * amp * _ease(u)
        bend = 6.0 + lift * sin(PI * u)
    # swing positivo = pie hacia adelante = giro negativo sobre Y.
    rot[leg[0]] = pitch(-swing)
    rot[leg[1]] = pitch(bend if front else bend * 1.1)
    # La pata (hueso del pie) se mantiene casi paralela al suelo: contra-giro suave.
    rot[leg[2]] = pitch(-0.35 * (-swing) - 0.25 * bend)


## Cola: base alta, mecida lateral con fase por hueso.
func _tail(rot: Dictionary, tau: float, base_pitch: float, sway: float, wave_speed: float, curl: float) -> void:
    for i in TAIL.size():
        var s := sway * sin(tau * wave_speed - i * 0.7)
        rot[TAIL[i]] = pitch(base_pitch * (1.0 if i == 0 else 0.0) + curl * 0.25 * (-1.0 if i > 0 else 0.0)) * yaw(s)


## Postura sentada mezclada con la de pie (e = 0..1).
func _sit_pose(rot: Dictionary, e: float) -> void:
    rot[HIPS] = pitch(-52.0 * e)
    rot[SPINE] = pitch(6.0 * e)
    rot[NECK] = pitch(10.0 * e)
    rot[HEAD] = pitch(6.0 * e)
    # Delanteras: contra-giro para quedar verticales.
    for leg in [FRONT_L, FRONT_R]:
        rot[leg[0]] = pitch(46.0 * e)
        rot[leg[1]] = pitch(-2.0 * e)
    # Traseras: muslo adelante y arriba, canilla horizontal sobre el suelo.
    for leg in [HIND_L, HIND_R]:
        rot[leg[0]] = pitch(-108.0 * e) * roll(14.0 * e * (1.0 if leg == HIND_L else -1.0))
        rot[leg[1]] = pitch(96.0 * e)
        rot[leg[2]] = pitch(-20.0 * e)
    for i in TAIL.size():
        rot[TAIL[i]] = pitch(0.0)


func _sit_offset(e: float) -> Vector3:
    return Vector3(-0.07 * e, 0.0, -0.105 * e)


## Echada («esfinge»), mezclada con la de pie (e = 0..1).
func _lie_pose(rot: Dictionary, e: float) -> void:
    for bone: int in LIE_POSE:
        rot[bone] = Quaternion.IDENTITY.slerp(LIE_POSE[bone], e)


# ---------------------------------------------------------------------------
# Medición

## Velocidad (m/s) a la que va el cuerpo respecto al suelo, medida con los pies apoyados: en el
## tramo central de la fase de apoyo de cada pata (según GAITS) el pie retrocede, en el espacio
## del esqueleto, a esa velocidad. Es lo que debe igualar la velocidad de juego para no patinar.
func _stance_speed(anim: Animation, gait: String) -> float:
    var g: Dictionary = GAITS[gait]
    var frames := 24
    var xs: Array = []
    for p in PAWS:
        xs.append([])
    for k in frames + 1:
        _sample(anim, float(k) / frames * anim.length)
        var fk := _fk_positions()
        for j in PAWS.size():
            xs[j].append(fk[PAWS[j]].x)
    var total := 0.0
    var count := 0
    for j in PAWS.size():
        for k in frames:
            var u: float = fposmod(float(k) / frames + g["off"][j], 1.0) / g["duty"]
            if u > 0.2 and u < 0.8:
                total += (xs[j][k] - xs[j][k + 1]) * frames / anim.length
                count += 1
    return total / maxf(count, 1)


## Pone el esqueleto en la pose de la animación a ese tiempo (lee las pistas hornedas).
func _sample(anim: Animation, time: float) -> void:
    sk.reset_bone_poses()
    for t in anim.get_track_count():
        var path := String(anim.track_get_path(t))
        var bone := sk.find_bone(path.get_slice(":", 1))
        if bone < 0:
            continue
        match anim.track_get_type(t):
            Animation.TYPE_ROTATION_3D:
                sk.set_bone_pose_rotation(bone, anim.rotation_track_interpolate(t, time))
            Animation.TYPE_POSITION_3D:
                sk.set_bone_pose_position(bone, anim.position_track_interpolate(t, time))
