extends RefCounted
## Aspecto de una persona viva (no infectada) a partir de un modelo vinish: piel normal, ojos oscuros, ropa lisa de un color propio,
## maletín opcional y biblioteca de clips UAL reasignados a su esqueleto. Lo comparten fleeing_survivor.gd (corre) y
## encounter_actor.gd (camina, conversa). Salió de fleeing_survivor.gd sin cambio de conducta; la biblioteca ahora admite varios clips.

const UAL_ANIMATIONS := "res://assets/characters/animations/ual_humanoid.glb"
const RETARGET := preload("res://actors/enemies/infected_retarget.gd")
const SKIN := Color(0.86, 0.66, 0.55)
const EYES := Color(0.42, 0.34, 0.3)
## Color liso de la ropa que `cloth_names` no menciona (camisas, corbatas, zapatos…).
const PLAIN_CLOTH := {
    "Shirt_White": Color(0.9, 0.9, 0.86), "Tee_White": Color(0.9, 0.9, 0.86), "Blouse": Color(0.9, 0.9, 0.9), "Tie": Color(0.35, 0.08, 0.1),
    "Lapel": Color(0.3, 0.3, 0.33), "Suit": Color(0.35, 0.35, 0.38), "Leather": Color(0.16, 0.1, 0.07), "Skirt": Color(0.12, 0.13, 0.3),
    "Scrub": Color(0.2, 0.45, 0.5), "Orange": Color(0.9, 0.4, 0.1), "Sneaker_Dark": Color(0.12, 0.12, 0.13), "Belt": Color(0.1, 0.07, 0.05),
    "Denim_Dark": Color(0.14, 0.18, 0.3), "Tank_Grey": Color(0.4, 0.4, 0.4),
}

static var _library_cache: Dictionary = {}


## Instancia assets/characters/infected/vinish/zombie_<kind>.glb bajo `parent`, con texturas nítidas y vestido de persona. null si no existe.
static func build_model(parent: Node3D, kind: String, cloth_names: PackedStringArray, cloth_colors: PackedColorArray) -> Node3D:
    var path := "res://assets/characters/infected/vinish/zombie_%s.glb" % kind
    var scene := load(path) as PackedScene
    if scene == null:
        push_warning("civilian_look: no existe el modelo %s" % path)
        return null
    var model := scene.instantiate() as Node3D
    model.name = "Model"
    parent.add_child(model)
    Player._make_textures_crisp(model)
    dress(model, cloth_names, cloth_colors)
    return model


## Piel normal, ojos oscuros (nada de ojos lechosos), sin manchas ni tinte gris, y la ropa lisa del color de esta persona. Las texturas del
## modelo traen sangre y rasgaduras pintadas (textura, mapa de normales y color de vértice): se quitan en piel y ropa; el pelo conserva su textura.
static func dress(model: Node3D, cloth_names: PackedStringArray, cloth_colors: PackedColorArray) -> void:
    for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var source := mi.get_active_material(i) as StandardMaterial3D
            if source == null:
                continue
            var material := source.duplicate() as StandardMaterial3D
            var material_name := String(source.resource_name)
            material.vertex_color_use_as_albedo = false   # la sangre y las heridas de estos modelos van pintadas en el color de vértice
            if material_name.begins_with("Skin"):
                material.albedo_texture = null
                material.normal_enabled = false
                material.albedo_color = SKIN
            elif material_name == "Eye":
                material.albedo_color = EYES
            elif material_name.begins_with("Hair") or material_name in ["Teeth", "Gum", "Sole", "Sole_Dark", "Lace", "Button", "Buckle"]:
                continue
            else:
                var at := cloth_names.find(material_name)
                material.albedo_texture = null
                material.normal_enabled = false
                if at >= 0 and at < cloth_colors.size():
                    material.albedo_color = cloth_colors[at]
                else:
                    material.albedo_color = PLAIN_CLOTH.get(material_name, Color(0.55, 0.52, 0.48))
            mi.set_surface_override_material(i, material)


static func attach_briefcase(skeleton: Skeleton3D) -> void:
    var bone := skeleton.find_bone("RightHand")
    if bone < 0:
        return
    var holder := BoneAttachment3D.new()
    holder.bone_name = "RightHand"
    skeleton.add_child(holder)
    var box := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.05, 0.3, 0.42)
    box.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.22, 0.13, 0.08)
    material.roughness = 0.6
    box.material_override = material
    box.position = Vector3(0, -0.12, 0.0)
    holder.add_child(box)


## El mismo maletín tirado en el suelo, con la manilla dentro de la mano derecha: para un cadáver que no lo soltó (don Arturo).
static func lay_briefcase(body: Node3D, skeleton: Skeleton3D) -> void:
    var bone := skeleton.find_bone("RightHand")
    if bone < 0:
        return
    var hand := (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin
    var elbow := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))).origin
    var along := Vector3(hand.x - elbow.x, 0.0, hand.z - elbow.z).normalized()
    var case := Node3D.new()
    case.name = "Briefcase"
    body.add_child(case)
    var leather := StandardMaterial3D.new()
    leather.albedo_color = Color(0.3, 0.17, 0.1)
    leather.roughness = 0.6
    for part: Array in [[Vector3(0.42, 0.09, 0.3), Vector3.ZERO], [Vector3(0.14, 0.025, 0.02), Vector3(0.0, 0.0, -0.2)],
            [Vector3(0.02, 0.025, 0.06), Vector3(-0.06, 0.0, -0.17)], [Vector3(0.02, 0.025, 0.06), Vector3(0.06, 0.0, -0.17)]]:
        var piece := MeshInstance3D.new()
        var mesh := BoxMesh.new()
        mesh.size = part[0]
        piece.mesh = mesh
        piece.material_override = leather
        piece.position = part[1]
        case.add_child(piece)
    # La manilla (z = -0,2 del maletín) queda en la palma; el cuerpo del maletín sigue la línea del brazo.
    case.global_position = Vector3(hand.x, body.global_position.y + 0.09, hand.z) + along * 0.27
    case.global_rotation = Vector3(0.0, atan2(along.x, along.z), 0.0)


## Una foto en la mano derecha (Hernán): papel chico y claro, plano, hacia adelante.
static func attach_photo(skeleton: Skeleton3D) -> void:
    if skeleton.find_bone("RightHand") < 0:
        return
    var holder := BoneAttachment3D.new()
    holder.bone_name = "RightHand"
    skeleton.add_child(holder)
    var card := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.02, 0.16, 0.12)
    card.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.82, 0.78, 0.68)
    material.roughness = 0.9
    card.material_override = material
    card.position = Vector3(0, -0.1, 0.02)
    holder.add_child(card)


## Mochila escolar en la espalda (la muchacha): caja baja y ancha pegada al pecho, por detrás.
static func attach_backpack(skeleton: Skeleton3D) -> void:
    if skeleton.find_bone("Chest") < 0:
        return
    var holder := BoneAttachment3D.new()
    holder.bone_name = "Chest"
    skeleton.add_child(holder)
    var pack := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(0.28, 0.34, 0.14)
    pack.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.2, 0.26, 0.4)
    material.roughness = 0.8
    pack.material_override = material
    pack.position = Vector3(0, 0.02, -0.16)
    holder.add_child(pack)


static func find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child: Node in node.get_children():
        var found := find_skeleton(child)
        if found != null:
            return found
    return null


## Clips UAL (por nombre, p. ej. «Sprint», «Walk», «Idle») reasignados al esqueleto de este modelo, en bucle y sin movimiento de raíz
## (el desplazamiento lo da el código). Mismo método que la biblioteca de los infectados. Se guarda por modelo y lista de clips.
static func library_for(model: Node3D, skeleton: Skeleton3D, clips: PackedStringArray) -> AnimationLibrary:
    var key := model.scene_file_path + "|" + ",".join(clips)
    if _library_cache.has(key):
        return _library_cache[key] as AnimationLibrary
    var library := AnimationLibrary.new()
    var source := (load(UAL_ANIMATIONS) as PackedScene).instantiate()
    var player: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0]
    var skeleton_path := str(model.get_path_to(skeleton))
    for clip_name in clips:
        if not player.has_animation(clip_name):
            push_warning("civilian_look: UAL no tiene el clip %s" % clip_name)
            continue
        var clip := player.get_animation(clip_name).duplicate(true) as Animation
        clip.loop_mode = Animation.LOOP_LINEAR
        for track in range(clip.get_track_count() - 1, -1, -1):
            var track_path := clip.track_get_path(track)
            if track_path.get_subname_count() == 0:
                continue
            var source_bone := String(track_path.get_subname(0))
            var target_bone: String = Infected.UAL_TO_HUMANOID_BONES.get(source_bone, source_bone)
            if source_bone.to_lower() == "root" or clip.track_get_type(track) != Animation.TYPE_ROTATION_3D or skeleton.find_bone(target_bone) < 0:
                clip.remove_track(track)   # sin movimiento de raíz ni posiciones: el desplazamiento lo da el código
                continue
            clip.track_set_path(track, NodePath("%s:%s" % [skeleton_path, target_bone]))
        library.add_animation(clip_name, clip)
    source.free()
    RETARGET.apply(library, skeleton, model, skeleton_path)
    _library_cache[key] = library
    return library
