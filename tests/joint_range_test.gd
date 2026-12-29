extends SceneTree
## Muñecas, codos, hombros, tronco y cadera de las escenas en vivo dentro de lo que puede una persona, y sin saltos entre un cuadro y el siguiente.
## Recorre todas las actuaciones de data/live cuadro por cuadro. Nació porque las muñecas se veían quebradas: el antebrazo no giraba y todo el giro
## caía en la mano (tools/cinematics/articulaciones.py lo resuelve al hornear; esta prueba avisa si vuelve a pasar).
## Uso: godot --headless --path . -s res://tests/joint_range_test.gd [-- <carpeta en data/live> …] · CARPETA=res://… mide otra copia
const BODIES := {
    "isabella": "res://assets/characters/isabella/isabella.glb", "cerca": "res://assets/characters/isabella/isabella.glb", "primera": "res://assets/characters/isabella/isabella.glb",
    "vieja": "res://assets/characters/vieja/vieja.glb",
    "salinas": "res://assets/characters/salinas/salinas.glb", "escribe": "res://assets/characters/salinas/salinas.glb", "fuentes": "res://assets/characters/milicia/fuentes.glb",
    "arturo": "res://assets/characters/arturo/arturo.glb", "muchacha": "res://assets/characters/muchacha/muchacha.glb",
    "hernan": "res://assets/characters/hernan/hernan.glb", "senora": "res://assets/characters/senora/senora.glb",
    "rojas": "res://assets/characters/milicia/rojas.glb", "muerto": "res://assets/characters/milicia/rojas.glb", "soldado": "res://assets/characters/milicia/soldado.glb", "pasajero": "res://assets/characters/pasajero/pasajero.glb"}
const SKIP: PackedStringArray = ["objetos", "piernas"]
const APPROVED: PackedStringArray = ["cumpli", "arturo"]   # Chris las aprobó como están (23-12-2026): se miden y se informan, pero no fallan
## {medida: [mínimo, máximo, qué es]} en grados.
const RANGE := {
    "flexion": [-72.0, 75.0, "la muñeca dobla (+ hacia la palma)"], "desvio": [-37.0, 32.0, "la muñeca se ladea (+ hacia el pulgar)"],
    "torsion": [-62.0, 62.0, "la mano gira sobre el antebrazo"], "codo": [0.0, 155.0, "el codo dobla"], "hombro": [-180.0, 62.0, "el brazo se va hacia atrás del pecho"],
    "pie": [-62.0, 62.0, "la cadera gira sin el pie"], "tronco": [-52.0, 52.0, "el tronco gira sin la cadera"], "cabeza": [-88.0, 88.0, "la cabeza gira sin el tronco"]}
## Lo más que gira cada hueso respecto del anterior en un cuadro (1/30 s).
const JUMP := {"UpperArm": 34.0, "LowerArm": 34.0, "Hand": 26.0, "UpperLeg": 24.0, "LowerLeg": 28.0, "Foot": 24.0, "Spine": 14.0, "Head": 22.0}
## Tramos en que el cuerpo no se mueve por su cuenta: {actuación: [[desde, hasta], …]}.
const HURT := {"salinas_tope": [[9.2, 9.75], [25.2, 40.0]], "soldado_8": [[1.53, 5.0]]}   # el vagón lo aplasta y cae; Skull lo arranca de la puerta (El vagón)
var _failures := 0
var _limit := {}


func _init() -> void:
    var root := OS.get_environment("CARPETA") if OS.has_environment("CARPETA") else "res://data/live"
    var only := OS.get_cmdline_user_args()
    var clips := 0
    for scene in DirAccess.get_directories_at(root):
        if not only.is_empty() and scene not in only:
            continue
        for file in DirAccess.get_files_at(root.path_join(scene)):
            var who := file.get_basename().get_slice("_", 0)
            if not file.ends_with(".res") or who in SKIP:
                continue
            if not BODIES.has(who):
                _fail("%s/%s: no sé qué cuerpo es «%s»; agrégalo a BODIES" % [scene, file, who])
                continue
            clips += 1
            _check(scene, file, load(root.path_join(scene).path_join(file)) as Animation, BODIES[who])
    if only.is_empty() and clips < 20:
        _fail("solo encontré %d actuaciones" % clips)
    print("%d actuaciones revisadas" % clips)
    for key: String in _limit:
        print("  %-9s lo más lejos que llega: %.0f a %.0f grados" % [key, _limit[key][0], _limit[key][1]])
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "FALLA", _failures])
    quit(1 if _failures > 0 else 0)


func _fail(text: String) -> void:
    _failures += 1
    print("FALLA: ", text)


func _check(scene: String, file: String, clip: Animation, body: String) -> void:
    var model := (load(body) as PackedScene).instantiate()
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var tracks := {}
    for i in clip.get_track_count():
        if clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
            tracks[String(clip.track_get_path(i).get_concatenated_subnames())] = i
    var rest := {}
    for b in skeleton.get_bone_count():
        rest[b] = skeleton.get_bone_global_rest(b)
    var bones := {"hips": _find(skeleton, ["Hips", "Bip01", "Bip01 Pelvis"]), "chest": _find(skeleton, ["UpperChest", "Bip01 Spine2"]), "head": _find(skeleton, ["Head", "Bip01 Head"])}
    var chains := {}
    for side: String in ["L", "R"]:
        var long := "Left" if side == "L" else "Right"
        chains[side] = {"UpperArm": _find(skeleton, [long + "UpperArm", "Bip01 %s UpperArm" % side]), "LowerArm": _find(skeleton, [long + "LowerArm", "Bip01 %s Forearm" % side]),
            "Hand": _find(skeleton, [long + "Hand", "Bip01 %s Hand" % side]), "Middle": _find(skeleton, [long + "MiddleProximal", "Bip01 %s Finger2" % side]),
            "Index": _find(skeleton, [long + "IndexProximal", "Bip01 %s Finger1" % side]), "Little": _find(skeleton, [long + "LittleProximal", "Bip01 %s Finger4" % side]),
            "UpperLeg": _find(skeleton, [long + "UpperLeg", "Bip01 %s Thigh" % side]), "LowerLeg": _find(skeleton, [long + "LowerLeg", "Bip01 %s Calf" % side]), "Foot": _find(skeleton, [long + "Foot", "Bip01 %s Foot" % side])}
    var moving := {}   # hueso -> [nombre para el aviso, tope del salto]
    for side: String in chains:
        for part: String in ["UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"]:
            moving[chains[side][part]] = ["%s %s" % [part, side], JUMP[part]]
    moving[bones["chest"]] = ["Spine", JUMP["Spine"]]
    moving[bones["head"]] = ["Head", JUMP["Head"]]
    var worst := {}
    var before := {}
    for f in int(clip.length * 30.0) + 1:
        var t := f / 30.0
        if (HURT.get(file.get_basename(), []) as Array).any(func(span: Array) -> bool: return t >= span[0] and t <= span[1]):
            before.clear()
            continue
        var pose := {}
        var turn := func(b: int) -> Basis: return _global(skeleton, clip, tracks, b, t, pose).basis * (rest[b] as Transform3D).basis.inverse()   # giro desde el reposo
        var at := func(b: int) -> Vector3: return _global(skeleton, clip, tracks, b, t, pose).origin
        var chest: Basis = turn.call(bones["chest"])
        var hips: Basis = turn.call(bones["hips"])
        var measured := {}
        for side: String in chains:
            var c: Dictionary = chains[side]
            var x := ((rest[c["Middle"]] as Transform3D).origin - (rest[c["Hand"]] as Transform3D).origin).normalized()
            var l := (rest[c["Index"]] as Transform3D).origin - (rest[c["Little"]] as Transform3D).origin
            l = (l - x * l.dot(x)).normalized()
            var n := x.cross(l) * (1.0 if side == "L" else -1.0)   # hacia donde mira la palma
            var hand: Basis = turn.call(c["Hand"])
            var shoulder: Vector3 = at.call(c["UpperArm"])
            var elbow: Vector3 = at.call(c["LowerArm"])
            var wrist: Vector3 = at.call(c["Hand"])
            var a := (wrist - elbow).normalized()
            var u := (elbow - shoulder).normalized()
            measured["flexion " + side] = rad_to_deg(atan2(-a.dot(hand * n), a.dot(hand * x)))
            measured["desvio " + side] = rad_to_deg(asin(clampf(-a.dot(hand * l), -1.0, 1.0)))
            var rest_a := ((rest[c["Hand"]] as Transform3D).origin - (rest[c["LowerArm"]] as Transform3D).origin).normalized()
            measured["torsion " + side] = _twist((turn.call(c["LowerArm"]) as Basis).inverse() * hand, rest_a)
            measured["codo " + side] = rad_to_deg(acos(clampf(a.dot(u), -1.0, 1.0)))
            measured["hombro " + side] = rad_to_deg(asin(clampf(-u.dot(chest * Vector3.BACK), -1.0, 1.0)))   # BACK es +Z: hacia donde miran los modelos
            var foot: Basis = turn.call(c["Foot"])
            if (hips * Vector3.UP).y > 0.85 and (foot * Vector3.UP).y > 0.6:   # con la planta hacia atrás (corriendo, de rodillas) no hay rumbo que medir
                measured["pie " + side] = _yaw(foot, hips)
        measured["tronco -"] = _twist(hips.inverse() * chest, Vector3.UP)
        measured["cabeza -"] = _twist(chest.inverse() * (turn.call(bones["head"]) as Basis), Vector3.UP)
        for key: String in measured:
            var kind := key.get_slice(" ", 0)
            var value: float = measured[key]
            if scene not in APPROVED:
                var seen: Array = _limit.get_or_add(kind, [value, value])
                seen[0] = minf(seen[0], value)
                seen[1] = maxf(seen[1], value)
            var over := maxf(float(RANGE[kind][0]) - value, value - float(RANGE[kind][1]))
            if over > 0.0 and over > worst.get(key, [0.0])[0]:
                worst[key] = [over, "%s: %.0f° en el segundo %.2f (%s)" % [key, value, t, RANGE[kind][2]]]
        for b: int in moving:
            var name := skeleton.get_bone_name(b)
            var now := clip.rotation_track_interpolate(tracks[name], t) if tracks.has(name) else skeleton.get_bone_rest(b).basis.get_rotation_quaternion()
            if before.has(b):
                var jump := rad_to_deg((before[b] as Quaternion).angle_to(now))
                var over := jump - float(moving[b][1])
                if over > 0.0 and over > worst.get("salto " + moving[b][0], [0.0])[0]:
                    worst["salto " + moving[b][0]] = [over, "%s salta %.0f° entre dos cuadros en el segundo %.2f" % [moving[b][0], jump, t]]
            before[b] = now
    for key: String in worst:
        if scene in APPROVED:
            print("(aprobada) %s/%s: %s" % [scene, file.get_basename(), worst[key][1]])
        else:
            _fail("%s/%s: %s" % [scene, file.get_basename(), worst[key][1]])
    model.free()


## Cuánto gira `b` sobre `axis`, en grados.
func _twist(b: Basis, axis: Vector3) -> float:
    var q := b.orthonormalized().get_rotation_quaternion()
    if q.w < 0.0:
        q = -q
    return rad_to_deg(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(axis), q.w))


## Rumbo de `a` respecto de `b`, visto desde arriba.
func _yaw(a: Basis, b: Basis) -> float:
    var f := a * Vector3.BACK
    var g := b * Vector3.BACK
    return rad_to_deg(Vector2(g.x, g.z).angle_to(Vector2(f.x, f.z)))


func _find(skeleton: Skeleton3D, names: Array) -> int:
    for name: String in names:
        var i := skeleton.find_bone(name)
        if i >= 0:
            return i
    push_error("falta el hueso %s" % [names])
    return 0


## Postura de un hueso respecto del esqueleto en el segundo `t` (reposo donde la actuación no lo mueve; el corrimiento de la cadera no importa).
func _global(skeleton: Skeleton3D, clip: Animation, tracks: Dictionary, bone: int, t: float, pose: Dictionary) -> Transform3D:
    if not pose.has(bone):
        var local := skeleton.get_bone_rest(bone)
        var name := skeleton.get_bone_name(bone)
        if tracks.has(name):
            local.basis = Basis(clip.rotation_track_interpolate(tracks[name], t))
        var parent := skeleton.get_bone_parent(bone)
        pose[bone] = _global(skeleton, clip, tracks, parent, t, pose) * local if parent >= 0 else local
    return pose[bone]
