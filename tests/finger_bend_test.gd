extends SceneTree
## Ningún dedo se dobla al revés en las escenas en vivo. Recorre todas las actuaciones de data/live y mide, en cada articulación,
## cuánto dobla hacia la palma (+) o hacia el dorso (−). Una mano real apenas pasa de derecha; el nudillo es el que más se va hacia atrás.
## Uso: godot --headless --path . -s res://tests/finger_bend_test.gd
const BODIES := {
    "isabella": "res://assets/characters/isabella/isabella.glb", "cerca": "res://assets/characters/isabella/isabella.glb", "primera": "res://assets/characters/isabella/isabella.glb",
    "vieja": "res://assets/characters/vieja/vieja.glb",
    "salinas": "res://assets/characters/salinas/salinas.glb", "escribe": "res://assets/characters/salinas/salinas.glb", "fuentes": "res://assets/characters/milicia/fuentes.glb",
    "arturo": "res://assets/characters/arturo/arturo.glb", "muchacha": "res://assets/characters/muchacha/muchacha.glb",
    "hernan": "res://assets/characters/hernan/hernan.glb", "senora": "res://assets/characters/senora/senora.glb",
    "rojas": "res://assets/characters/milicia/rojas.glb", "muerto": "res://assets/characters/milicia/rojas.glb", "soldado": "res://assets/characters/milicia/soldado.glb", "pasajero": "res://assets/characters/pasajero/pasajero.glb"}
const SKIP: PackedStringArray = ["objetos", "piernas"]   # cosas y piernas sueltas
const NAMES := {"Thumb": ["Metacarpal", "Proximal"], "Index": ["Proximal", "Intermediate"], "Middle": ["Proximal", "Intermediate"], "Ring": ["Proximal", "Intermediate"], "Little": ["Proximal", "Intermediate"]}
const BACK := {"nudillo": -30.0, "media": -8.0, "punta": -12.0}   # lo más hacia atrás que llega cada una
const SHUT := {"nudillo": 100.0, "media": 118.0, "punta": 92.0}
const STEP := 3   # un cuadro de cada tres
var _failures := 0


func _init() -> void:
    var clips := 0
    for scene in DirAccess.get_directories_at("res://data/live"):
        var folder := "res://data/live/" + scene
        for file in DirAccess.get_files_at(folder):
            var who := file.get_basename().get_slice("_", 0)
            if not file.ends_with(".res") or who in SKIP:
                continue
            if not BODIES.has(who):
                _fail("%s/%s: no sé qué cuerpo es «%s»; agrégalo a BODIES" % [scene, file, who])
                continue
            clips += 1
            _check(scene + "/" + file, load(folder.path_join(file)) as Animation, BODIES[who])
    if clips < 20:
        _fail("solo encontré %d actuaciones" % clips)
    print("%d actuaciones revisadas" % clips)
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "FALLA", _failures])
    quit(1 if _failures > 0 else 0)


func _fail(text: String) -> void:
    _failures += 1
    print("FALLA: ", text)


func _check(label: String, clip: Animation, body: String) -> void:
    var model := (load(body) as PackedScene).instantiate()
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var tracks := {}
    for i in clip.get_track_count():
        if clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
            tracks[String(clip.track_get_path(i).get_concatenated_subnames())] = i
    var worst := {}
    var frames := int(clip.length * 30.0)
    for f in range(0, frames + 1, STEP):
        var pose := {}
        for side: String in ["L", "R"]:
            for finger: String in NAMES:
                var bones := _bones(skeleton, side, finger)
                var g: Array[Basis] = []
                for b in bones:
                    g.append(_basis(skeleton, clip, tracks, b, f / 30.0, pose))
                var z := g[3].z   # biped: la punta dobla sobre su eje Z y crece por su X
                var d: Array[Vector3] = [g[0] * skeleton.get_bone_rest(bones[1] if finger == "Thumb" else _bone(skeleton, side, "Middle", 0)).origin, g[1] * skeleton.get_bone_rest(bones[2]).origin, g[2] * skeleton.get_bone_rest(bones[3]).origin, g[3].x]
                for k in 3:
                    if finger == "Thumb" and k == 0:
                        continue   # la base del pulgar gira libre
                    var angle := _signed(d[k], d[k + 1], z)
                    var joint: String = ["nudillo", "media", "punta"][k]
                    var over := maxf(BACK[joint] - angle, angle - SHUT[joint])
                    var key := "%s %s %s" % [side, finger, joint]
                    if over > 0.0 and over > worst.get(key, [0.0])[0]:
                        worst[key] = [over, angle, f / 30.0]
    for key: String in worst:
        _fail("%s: %s dobla %.0f° en el segundo %.1f" % [label, key, worst[key][1], worst[key][2]])
    model.free()


func _signed(a: Vector3, b: Vector3, z: Vector3) -> float:
    var y := b.normalized()
    var axis := (z - y * z.dot(y)).normalized()
    return rad_to_deg(atan2(a.normalized().cross(y).dot(axis), a.normalized().dot(y)))


## Mano y las tres falanges de un dedo, con los nombres de Godot o los de la captura.
func _bones(skeleton: Skeleton3D, side: String, finger: String) -> Array[int]:
    var out: Array[int] = []
    for k in [-1, 0, 1, 2]:
        out.append(_bone(skeleton, side, finger, k))
    return out


func _bone(skeleton: Skeleton3D, side: String, finger: String, k: int) -> int:
    var long := "Left" if side == "L" else "Right"
    var n := NAMES.keys().find(finger)
    var candidates: Array = [long + "Hand", "Bip01 %s Hand" % side] if k < 0 else ["Bip01 %s Finger%d%s" % [side, n, "" if k == 0 else str(k)]] + ([long + finger + NAMES[finger][k]] if k < 2 else [])
    for name: String in candidates:
        var i := skeleton.find_bone(name)
        if i >= 0:
            return i
    push_error("falta el hueso %s" % [candidates])
    return 0


## Giro de un hueso respecto del esqueleto en el segundo `t` (reposo donde la actuación no lo mueve).
func _basis(skeleton: Skeleton3D, clip: Animation, tracks: Dictionary, bone: int, t: float, pose: Dictionary) -> Basis:
    if bone < 0:
        return Basis.IDENTITY
    if not pose.has(bone):
        var name := skeleton.get_bone_name(bone)
        var local := Basis(clip.rotation_track_interpolate(tracks[name], t)) if tracks.has(name) else skeleton.get_bone_rest(bone).basis.orthonormalized()
        pose[bone] = _basis(skeleton, clip, tracks, skeleton.get_bone_parent(bone), t, pose) * local
    return pose[bone]
