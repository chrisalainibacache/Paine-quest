extends RefCounted
## Las personas de las escenas (Rocketbox) traen huesos «Bip01 …», y las escenas los usan así. Para que uno de ellos sea además cadáver,
## moribundo o infectado en la sala, aquí se le cambian los nombres a los de siempre (Hips, LeftUpperArm…): mismo modelo, sin repetir archivos.

const MAP := preload("res://assets/characters/bone_maps/biped_bone_map.tres")


static func is_biped(skeleton: Skeleton3D) -> bool:
    return skeleton != null and skeleton.find_bone("Bip01 Pelvis") >= 0


static func humanize(model: Node3D) -> void:
    for skeleton: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
        if not is_biped(skeleton):
            continue
        var names := {}
        for i in MAP.profile.bone_size:
            var human := MAP.profile.get_bone_name(i)
            var biped := MAP.get_skeleton_bone_name(human)
            if not biped.is_empty() and skeleton.find_bone(biped) >= 0:
                names[biped] = human
        var skins := {}
        for mesh: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
            if mesh.skin == null:
                continue
            if not skins.has(mesh.skin):
                var skin := mesh.skin.duplicate() as Skin
                for i in skin.get_bind_count():
                    if names.has(skin.get_bind_name(i)):
                        skin.set_bind_name(i, names[skin.get_bind_name(i)])
                skins[mesh.skin] = skin
            mesh.skin = skins[mesh.skin]
        for biped: StringName in names:
            skeleton.set_bone_name(skeleton.find_bone(biped), names[biped])
        skeleton.set_meta("biped", true)
