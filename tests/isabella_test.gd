extends SceneTree
## La Isabella que se juega es la nueva y sus manos se mueven como manos: revisa cada movimiento de cony_animations.res en su cuerpo,
## que con cada arma la derecha esté en la empuñadura, el índice en el gatillo y la izquierda sujetando (la madera en las armas largas),
## y que ninguna escena del juego cargue todavía el modelo anterior.
## Uso: godot --headless --path . -s res://tests/isabella_test.gd
const HOLD := preload("res://actors/player/weapon_hold.gd")
const WEAPONS: PackedStringArray = ["pistol", "mauser", "shotgun", "assault_rifle", "sniper_rifle", "grenade_launcher", "bazooka"]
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
    for id in WEAPONS:
        await _check_weapon(player, skeleton, id)
    _expect(_users_of_old(["res://actors", "res://levels", "res://ui", "res://core", "res://game"]).is_empty(), "nadie en el juego carga a la Isabella anterior")
    print("%d movimientos revisados" % library.get_animation_list().size())
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "FALLA", _failures])
    quit(1 if _failures > 0 else 0)


## Apunta, dispara y recarga con el arma, y mide las manos sobre el esqueleto ya resuelto.
func _check_weapon(player: Player, skeleton: Skeleton3D, id: String) -> void:
    var item := load("res://data/items/%s.tres" % id) as ItemData
    var weapon := item.weapon
    GameState.inventory.clear()
    GameState.inventory.add(item)
    GameState.equip(item)
    var combat := player.combat
    combat.set_physics_process(false)
    combat.sync_from_state()
    combat.aiming = true
    combat.held.visible = true
    for clip: String in ["Pistol_Aim_Neutral", "Pistol_Aim_Up", "Pistol_Aim_Down"]:
        player.anim.play("cony/" + clip, 0.0)
        for i in 40:
            await process_frame
        var first: Array = (await _measure(skeleton, combat, weapon))
        _expect(first[0] < 0.045, "%s, %s: la izquierda sujeta el arma (%.1f cm)" % [id, clip, first[0] * 100.0])
        _expect(first[1] < 0.02, "%s, %s: la derecha en la empuñadura (%.1f cm)" % [id, clip, first[1] * 100.0])
        if weapon.trigger != Vector3.ZERO:
            _expect(first[2] < 0.03, "%s, %s: el índice en el gatillo (%.1f cm)" % [id, clip, first[2] * 100.0])
        if weapon.butt != Vector3.ZERO:
            _expect(first[3] < 0.09, "%s, %s: el arma apoyada en el hombro (%.1f cm)" % [id, clip, first[3] * 100.0])
        for i in 40:
            await process_frame
        var later: Array = (await _measure(skeleton, combat, weapon))
        _expect(first[4].distance_to(later[4]) < 0.02, "%s, %s: las manos quietas al seguir apuntando (%.1f cm)" % [id, clip, first[4].distance_to(later[4]) * 100.0])
    if weapon.butt != Vector3.ZERO:   # recarga: sale de la madera, y al terminar vuelve
        combat.reloading = true
        combat._reload_timer = weapon.reload_time * 0.8
        for i in 40:
            await process_frame
        _expect((await _measure(skeleton, combat, weapon))[0] > 0.15, id + ": al recargar la izquierda va por munición")
        combat._reload_timer = 0.0
        combat.reloading = false
        for i in 40:
            await process_frame
        _expect((await _measure(skeleton, combat, weapon))[0] < 0.045, id + ": después de recargar vuelve a sujetar")
    combat.aiming = false
    combat.held.visible = false
    player.anim.play("cony/Idle", 0.0)
    for i in 10:
        await process_frame


## [izquierda al punto de apoyo, derecha a la empuñadura, yema al gatillo, culata al hombro, muñeca izquierda], en metros.
## Se mide al terminar los modificadores: fuera de ese momento Godot devuelve la pose de la animación sola.
func _measure(skeleton: Skeleton3D, combat: PlayerCombat, weapon: WeaponData) -> Array:
    await skeleton.skeleton_updated
    var at := func(bone: String) -> Transform3D: return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))
    var grip := (combat.held.get_node("Grip") as Node3D).global_transform
    var left: Transform3D = at.call("LeftHand")
    var right: Transform3D = at.call("RightHand")
    var tip: Transform3D = at.call("Bip01 R Finger12")
    return [(left * (HOLD.PALM_LEFT[weapon.support_kind] as Vector3)).distance_to(grip * weapon.support), (right * HOLD.PALM_RIGHT).distance_to(grip * weapon.handle),
            (tip * Vector3(0.014, 0.0, 0.0)).distance_to(grip * weapon.trigger), (at.call("RightUpperArm") as Transform3D).origin.distance_to(grip * weapon.butt), left.origin]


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
