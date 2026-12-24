extends SceneTree
## La Isabella que se juega es la nueva y sus manos se mueven como manos: revisa cada movimiento de cony_animations.res en su cuerpo,
## que con cada arma la derecha esté en la empuñadura, el índice en el gatillo y la izquierda sujetando (la madera en las armas largas),
## y que ninguna escena del juego cargue todavía el modelo anterior.
## Uso: godot --headless --path . -s res://tests/isabella_test.gd
const HOLD := preload("res://actors/player/weapon_hold.gd")
const SKIN := preload("res://tests/skin_points.gd")
const WEAPONS: PackedStringArray = ["pistol", "mauser", "shotgun", "assault_rifle", "sniper_rifle", "grenade_launcher", "bazooka"]
const LIBRARY := "res://actors/player/cony_animations.res"
const OLD_MODEL := "characters/cony/cony.glb"
const FINGERS := {"Thumb": ["Metacarpal", "Proximal"], "Index": ["Proximal", "Intermediate"], "Middle": ["Proximal", "Intermediate"], "Ring": ["Proximal", "Intermediate"], "Little": ["Proximal", "Intermediate"]}
const BACK := {"nudillo": -30.0, "media": -12.0, "punta": -12.0}   # lo más hacia atrás que llega cada una
const SHUT := {"nudillo": 115.0, "media": 118.0, "punta": 92.0}
const AIM_AT := {"de pie": Vector2(3.0, 1.25), "en alto": Vector2(2.5, 3.0), "tendido cerca": Vector2(1.2, 0.3)}   # [distancia, altura] del blanco
var _failures := 0


## Un blanco de prueba.
class Mark extends Node3D:
    func is_alive() -> bool:
        return true

    func get_aim_point() -> Vector3:
        return global_position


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
    await _check_backpack(player, skeleton)
    await _check_hood(player, skeleton)
    await _check_kneeling(player, skeleton)
    _expect(_users_of_old(["res://actors", "res://levels", "res://ui", "res://core", "res://game"]).is_empty(), "nadie en el juego carga a la Isabella anterior")
    print("%d movimientos revisados" % library.get_animation_list().size())
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "FALLA", _failures])
    quit(1 if _failures > 0 else 0)


## La mochila va apoyada en la espalda, a toda su altura y en cualquier postura: ni en el aire ni metida en el cuerpo.
func _check_backpack(player: Player, skeleton: Skeleton3D) -> void:
    _expect(_open_seam((skeleton.find_child("Mochila", true, false) as MeshInstance3D).mesh) == 0, "la mochila no tiene una rendija en la costura del medio")
    for clip: String in ["Idle", "Jog", "Sprint", "Pistol_Aim_Neutral", player.KNEEL]:
        player.anim.play("cony/" + clip, 0.0)
        for i in 10:
            await process_frame
        await skeleton.skeleton_updated
        var back := SKIN.filled(skeleton, "Chaqueta").filter(func(p: Array) -> bool: return p[0].z < 0.0 and absf(p[0].x) < 0.16)
        var pack := SKIN.of(skeleton, "Mochila").filter(func(p: Array) -> bool: return absf(p[0].x) < 0.09)
        var worst := 0.0
        for y: float in [1.08, 1.14, 1.2, 1.32, 1.37]:
            var gap := INF
            for p: Array in pack:
                if absf(p[0].y - y) < 0.03:
                    for q: Array in back:
                        gap = minf(gap, p[1].distance_to(q[1]))
            worst = maxf(worst, gap)
        _expect(worst < 0.02, "%s: la mochila toca la espalda de arriba abajo (se separa %.1f cm)" % [clip, worst * 100.0])


## La capucha tapa las correas y las puntas del pelo: vista de espalda no asoma nada por debajo de su borde. Antes se veía manchada.
func _check_hood(player: Player, skeleton: Skeleton3D) -> void:
    for clip: String in ["Idle", "Jog", "Sprint", "Pistol_Aim_Neutral", player.KNEEL]:
        player.anim.play("cony/" + clip, 0.0)
        for i in 10:
            await process_frame
        await skeleton.skeleton_updated
        var chest := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("UpperChest")) * skeleton.get_bone_global_rest(skeleton.find_bone("UpperChest")).affine_inverse()).affine_inverse()
        var under := func(p: Vector3) -> bool: return p.z < -0.1 and absf(p.x) < 0.1 and p.y > 1.34 and p.y < 1.42
        var hood := SKIN.triangles(skeleton, "Ropa").filter(func(t: Array) -> bool: return t.any(func(p: Array) -> bool: return under.call(p[0])))
        for piece: String in ["Correas", "Cara"]:
            var out := 0
            var seen := 0
            for t: Array in SKIN.triangles(skeleton, piece):
                var at: Vector3 = chest * ((t[0][1] + t[1][1] + t[2][1]) / 3.0)
                if not under.call(at) or (t[1][0] - t[0][0]).cross(t[2][0] - t[0][0]).length() < 1e-9:
                    continue
                seen += 1
                var from := Vector3(at.x, at.y, -1.0)
                var covered := hood.any(func(h: Array) -> bool:
                    var hit: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.BACK, chest * h[0][1], chest * h[1][1], chest * h[2][1])
                    return hit != null and hit.z < at.z)
                out += 0 if covered else 1
            _expect(out == 0, "%s: la capucha tapa %s por detrás (asoman %d de %d triángulos)" % [clip, "las correas" if piece == "Correas" else "el pelo", out, seen])


## Puntos de la costura (x = 0) que una mitad tiene y la otra no: por ahí se abre al doblarse.
func _open_seam(mesh: Mesh) -> int:
    var a := mesh.surface_get_arrays(0)
    var halves := [{}, {}]
    for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
        var corner: Array[Vector3] = [a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][t]], a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][t + 1]], a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][t + 2]]]
        var on := corner.filter(func(p: Vector3) -> bool: return absf(p.x) < 0.001)
        if on.size() == 2:
            for p: Vector3 in on:
                halves[0 if corner[0].x + corner[1].x + corner[2].x < 0.0 else 1][p] = true
    var out := 0
    for h in 2:
        for p: Vector3 in halves[h]:
            if not halves[1 - h].keys().any(func(q: Vector3) -> bool: return q.distance_to(p) < 0.0005):
                out += 1
    return out


## Con un herido se arrodilla: rodilla derecha y las dos zapatillas en el suelo. Antes la rodilla iba en el aire y el pie, en punta.
func _check_kneeling(player: Player, skeleton: Skeleton3D) -> void:
    player.anim.play("cony/" + player.KNEEL, 0.0)
    for moment: float in [0.0, 1.0, 2.0]:
        player.anim.seek(moment, true)
        await skeleton.skeleton_updated
        var at := func(bone: String) -> Vector3: return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
        var lows := {"rodilla": INF, "zapatilla izquierda": INF, "zapatilla derecha": INF}
        for p: Array in SKIN.of(skeleton, "Piernas") + SKIN.of(skeleton, "Ropa") + SKIN.of(skeleton, "Zapatillas"):
            for spot: Array in [["rodilla", "RightLowerLeg", 0.16], ["zapatilla izquierda", "LeftFoot", 0.24], ["zapatilla derecha", "RightFoot", 0.24]]:
                if p[1].distance_to(at.call(spot[1])) < spot[2]:
                    lows[spot[0]] = minf(lows[spot[0]], p[1].y - player.global_position.y)
        for spot: String in lows:
            _expect(absf(lows[spot]) < 0.015, "arrodillada, segundo %.0f: %s en el suelo (%.1f cm)" % [moment, spot, lows[spot] * 100.0])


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
    var mark := Mark.new()
    root.add_child(mark)
    combat.target = mark
    player.anim.play("cony/Pistol_Aim_Neutral", 0.0)
    for clip: String in AIM_AT:
        mark.global_position = player.global_position + player.get_forward() * AIM_AT[clip].x + Vector3.UP * AIM_AT[clip].y
        await create_timer(0.7).timeout   # lo que tarda en llevar el arma al blanco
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
        _expect_arms(skeleton, "%s, %s" % [id, clip])
    for t: float in [0.2, 0.4, 0.6, 0.8]:
        combat.reloading = true
        combat._reload_timer = weapon.reload_time * (1.0 - t)
        player.anim.play("cony/Pistol_Reload", 0.0)
        player.anim.seek(player.anim.current_animation_length * t, true)
        player.anim.pause()
        for i in 25:
            await process_frame
        await skeleton.skeleton_updated
        _expect_arms(skeleton, "%s, recarga al %d %%" % [id, roundi(t * 100.0)])
    combat._reload_timer = 0.0
    combat.reloading = false
    combat.target = null
    mark.free()
    player.anim.play("cony/Pistol_Aim_Neutral", 0.0)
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


## Las muñecas y los codos no se tuercen como un trapo: el giro va repartido y la mano no dobla más de lo que puede. Antes la muñeca
## quedaba girada casi 100 grados y la manga se estrujaba.
func _expect_arms(skeleton: Skeleton3D, label: String) -> void:
    for side: String in ["Left", "Right"]:
        var wrist := _joint(skeleton, side + "LowerArm", side + "Hand")
        var elbow := _joint(skeleton, side + "UpperArm", side + "LowerArm")
        _expect(wrist.x < 72.0 and wrist.y < 65.0 and elbow.x < 72.0, "%s: brazo %s sin torcer (muñeca gira %.0f y dobla %.0f, codo gira %.0f grados)" % [label, "izquierdo" if side == "Left" else "derecho", wrist.x, wrist.y, elbow.x])


## [cuánto gira sobre su largo, cuánto dobla] un hueso respecto de su reposo, en grados.
func _joint(skeleton: Skeleton3D, parent: String, bone: String) -> Vector2:
    var i := skeleton.find_bone(bone)
    var rest := skeleton.get_bone_rest(i)
    var along := rest.origin.normalized()
    var now := skeleton.get_bone_global_pose(skeleton.find_bone(parent)).basis.orthonormalized().inverse() * skeleton.get_bone_global_pose(i).basis.orthonormalized()
    var turn := now.get_rotation_quaternion() * rest.basis.get_rotation_quaternion().inverse()
    return Vector2(absf(rad_to_deg(wrapf(2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(along), turn.w), -PI, PI))), rad_to_deg(along.angle_to(turn * along)))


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
