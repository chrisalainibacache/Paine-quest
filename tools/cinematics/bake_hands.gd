extends SceneTree
## Guarda como recursos las mallas con manos más finas (manos.py) usando los huesos que ya importó el juego.
## Uso: godot --headless --path . -s res://tools/cinematics/bake_hands.gd -- <carpeta con primera.glb, cerca.glb y salinas.glb>


func _init() -> void:
    var folder := OS.get_cmdline_user_args()[0]
    _bake(folder.path_join("primera.glb"), "isabella", "Ropa", "primera")
    _bake(folder.path_join("cerca.glb"), "isabella", "Ropa", "cerca")
    _bake(folder.path_join("salinas.glb"), "salinas", "SalinasBody", "cerca")
    var skin := StandardMaterial3D.new()
    skin.resource_name = "isa_manos"
    skin.albedo_texture = load("res://assets/characters/isabella/manos/isabella_manos.jpg")
    skin.normal_enabled = true
    skin.normal_texture = load("res://assets/characters/isabella/manos/isabella_manos_n.jpg")
    skin.normal_scale = 0.8
    skin.roughness = 0.56
    skin.metallic_specular = 0.42
    ResourceSaver.save(skin, "res://assets/characters/isabella/manos/piel_manos.tres")
    quit()


## Nombres de las juntas de la piel de `mesh`, en su orden, leídos del archivo.
func _joints(path: String, mesh: String) -> Array:
    var file := FileAccess.open(path, FileAccess.READ)
    file.seek(12)
    var size := file.get_32()
    file.get_32()
    var doc: Dictionary = JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
    for node: Dictionary in doc["nodes"]:
        if node.get("name", "") == mesh and node.has("skin"):
            return doc["skins"][int(node["skin"])]["joints"].map(func(k: float) -> String: return doc["nodes"][int(k)]["name"])
    return []


func _bake(source: String, who: String, mesh_name: String, out: String) -> void:
    var game_path := "res://assets/characters/%s/%s.glb" % [who, who]
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    doc.append_from_file(source, state)
    var fine := doc.generate_scene(state).find_children(mesh_name, "MeshInstance3D", true, false)[0] as MeshInstance3D
    var game := (load(game_path) as PackedScene).instantiate().find_children(mesh_name, "MeshInstance3D", true, false)[0] as MeshInstance3D
    var names := _joints(source, mesh_name)
    var known := _joints(ProjectSettings.globalize_path(game_path), mesh_name)
    var skin := Skin.new()
    for bone: String in names:
        var k := known.find(bone)
        if k < 0:
            push_error("hueso perdido: " + bone)
            continue
        if String(game.skin.get_bind_name(k)) != "":
            skin.add_named_bind(game.skin.get_bind_name(k), game.skin.get_bind_pose(k))
        else:
            skin.add_bind(game.skin.get_bind_bone(k), game.skin.get_bind_pose(k))
    var clean := ArrayMesh.new()   # sin texturas: la escena pone los materiales del juego
    for i in fine.mesh.get_surface_count():
        clean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, fine.mesh.surface_get_arrays(i))
        var tag := StandardMaterial3D.new()
        tag.resource_name = fine.mesh.surface_get_material(i).resource_name
        clean.surface_set_material(i, tag)
    var base := "res://assets/characters/%s/manos/%s" % [who, out]
    ResourceSaver.save(clean, base + "_malla.res", ResourceSaver.FLAG_COMPRESS)
    ResourceSaver.save(skin, base + "_piel.res", ResourceSaver.FLAG_COMPRESS)
    print(who, " ", out, ": ", clean.get_surface_count(), " superficies, ", skin.get_bind_count(), " huesos")
