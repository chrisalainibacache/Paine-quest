extends SceneTree
## La Isabella que se juega es la nueva y sus manos se mueven como manos: revisa cada movimiento de cony_animations.res en su cuerpo,
## y que ninguna escena del juego cargue todavía el modelo anterior.
## Uso: godot --headless --path . -s res://tests/isabella_test.gd
const LIBRARY := "res://actors/player/cony_animations.res"
const OLD_MODEL := "characters/cony/cony.glb"
const FINGERS := {"Thumb": ["Metacarpal", "Proximal"], "Index": ["Proximal", "Intermediate"], "Middle": ["Proximal", "Intermediate"], "Ring": ["Proximal", "Intermediate"], "Little": ["Proximal", "Intermediate"]}
const BACK := {"nudillo": -30.0, "media": -12.0, "punta": -12.0}   # lo más hacia atrás que llega cada una
const SHUT := {"nudillo": 115.0, "media": 118.0, "punta": 92.0}
var _failures := 0


func _init() -> void:
    preload("res://tests/mix_wait.gd").every_frame(self)
    _run.call_deferred()


func _run() -> void:
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate()
    root.add_child(player)
    await process_frame
    player.set_physics_process(false)
    _expect(player.model.scene_file_path == "res://assets/characters/isabella/isabella.glb", "el jugador usa a la Isabella nueva")
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    var library := load(LIBRARY) as AnimationLibrary
    for clip in library.get_animation_list():
        _check_clip(clip, library.get_animation(clip), skeleton)
    _expect(_users_of_old(["res://actors", "res://levels", "res://ui", "res://core", "res://game"]).is_empty(), "nadie en el juego carga a la Isabella anterior")
    print("%d movimientos revisados" % library.get_animation_list().size())
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "FALLA", _failures])
    quit(1 if _failures > 0 else 0)


func _expect(ok: bool, text: String) -> void:
    print("  %s  %s" % ["ok" if ok else "XX", text])
    if not ok:
        _failures += 1


func _check_clip(label: String, clip: Animation, skeleton: Skeleton3D) -> void:
    var tracks := {}
    for i in clip.get_track_count():
        if clip.track_get_type(i) == Animation.TYPE_ROTATION_3D:
            tracks[String(clip.track_get_path(i).get_concatenated_subnames())] = i
    var worst := {}
    for f in range(0, int(clip.length * 30.0) + 1, 3):
        for side: String in ["Left", "Right"]:
            for finger: String in FINGERS:
                var b: Array[int] = [skeleton.find_bone(side + "Hand"), skeleton.find_bone(side + finger + FINGERS[finger][0]), skeleton.find_bone(side + finger + FINGERS[finger][1])]
                b.append(skeleton.find_bone("Bip01 %s Finger%d2" % [side.left(1), FINGERS.keys().find(finger)]))
                if b.min() < 0:
                    worst[side + finger] = "faltan huesos %s" % [b]
                    continue
                var g: Array[Basis] = []
                for bone in b:
                    g.append(_basis(skeleton, clip, tracks, bone, f / 30.0))
                var knuckle := b[1] if finger == "Thumb" else skeleton.find_bone(side + "MiddleProximal")
                var d: Array[Vector3] = [g[0] * skeleton.get_bone_rest(knuckle).origin, g[1] * skeleton.get_bone_rest(b[2]).origin, g[2] * skeleton.get_bone_rest(b[3]).origin, g[3].x]
                for k in 3:
                    if finger == "Thumb" and k == 0:
                        continue   # la base del pulgar gira libre
                    var angle := _signed(d[k], d[k + 1], g[3].z)
                    var joint: String = ["nudillo", "media", "punta"][k]
                    if angle < BACK[joint] or angle > SHUT[joint]:
                        worst["%s %s %s" % [side, finger, joint]] = "%.0f° en el segundo %.1f" % [angle, f / 30.0]
    _expect(worst.is_empty(), "%s: dedos %s" % [label, "bien" if worst.is_empty() else str(worst)])


func _signed(a: Vector3, b: Vector3, z: Vector3) -> float:
    var y := b.normalized()
    var axis := (z - y * z.dot(y)).normalized()
    return rad_to_deg(atan2(a.normalized().cross(y).dot(axis), a.normalized().dot(y)))


func _basis(skeleton: Skeleton3D, clip: Animation, tracks: Dictionary, bone: int, t: float) -> Basis:
    if bone < 0:
        return Basis.IDENTITY
    var name := skeleton.get_bone_name(bone)
    var local := Basis(clip.rotation_track_interpolate(tracks[name], t)) if tracks.has(name) else skeleton.get_bone_rest(bone).basis.orthonormalized()
    return _basis(skeleton, clip, tracks, skeleton.get_bone_parent(bone), t) * local


## Archivos del juego que nombran el modelo anterior.
func _users_of_old(folders: Array) -> Array[String]:
    var out: Array[String] = []
    for folder: String in folders:
        if not DirAccess.dir_exists_absolute(folder):
            continue
        for sub in DirAccess.get_directories_at(folder):
            out.append_array(_users_of_old([folder.path_join(sub)]))
        for file in DirAccess.get_files_at(folder):
            if file.get_extension() in ["gd", "tscn", "tres"] and FileAccess.get_file_as_string(folder.path_join(file)).contains(OLD_MODEL):
                out.append(folder.path_join(file))
    return out
