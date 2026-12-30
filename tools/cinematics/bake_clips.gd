extends SceneTree
## Convierte los .bin de choreo.py en animaciones de Godot (.res), una por persona y escena.
## Uso: godot --headless --path . -s res://tools/cinematics/bake_clips.gd -- <carpeta de .bin> <carpeta res:// de salida>


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    DirAccess.make_dir_recursive_absolute(args[1])
    for file in DirAccess.get_files_at(args[0]):
        if file.ends_with(".bin"):
            _bake(args[0].path_join(file), args[1].path_join(file.get_basename() + ".res"))
    quit()


func _bake(source: String, out: String) -> void:
    var f := FileAccess.open(source, FileAccess.READ)
    var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
    var frames := int(head["frames"])
    var fps := float(head["fps"])
    var animation := Animation.new()
    animation.length = (frames - 1) / fps
    for bone: String in head["rot"]:
        var data := f.get_buffer(frames * 16).to_float32_array()
        var track := animation.add_track(Animation.TYPE_ROTATION_3D)
        animation.track_set_path(track, NodePath(".:" + bone))
        for i in frames:
            animation.rotation_track_insert_key(track, i / fps, Quaternion(data[i * 4], data[i * 4 + 1], data[i * 4 + 2], data[i * 4 + 3]).normalized())
    for bone: String in head["pos"]:
        var data := f.get_buffer(frames * 12).to_float32_array()
        var track := animation.add_track(Animation.TYPE_POSITION_3D)
        animation.track_set_path(track, NodePath(".:" + bone))
        for i in frames:
            animation.position_track_insert_key(track, i / fps, Vector3(data[i * 3], data[i * 3 + 1], data[i * 3 + 2]))
    for shape: String in head.get("shapes", []):   # gestos de la cara
        var data := f.get_buffer(frames * 4).to_float32_array()
        var track := animation.add_track(Animation.TYPE_BLEND_SHAPE)
        animation.track_set_path(track, NodePath("Cara:" + shape))
        for i in frames:
            animation.blend_shape_track_insert_key(track, i / fps, data[i])
    for node: String in head.get("nodes", []):
        var turns := f.get_buffer(frames * 16).to_float32_array()
        var places := f.get_buffer(frames * 12).to_float32_array()
        var turn := animation.add_track(Animation.TYPE_ROTATION_3D)
        var place := animation.add_track(Animation.TYPE_POSITION_3D)
        animation.track_set_path(turn, NodePath(node))
        animation.track_set_path(place, NodePath(node))
        for i in frames:
            animation.rotation_track_insert_key(turn, i / fps, Quaternion(turns[i * 4], turns[i * 4 + 1], turns[i * 4 + 2], turns[i * 4 + 3]).normalized())
            animation.position_track_insert_key(place, i / fps, Vector3(places[i * 3], places[i * 3 + 1], places[i * 3 + 2]))
    animation.optimize(0.001, 0.002, 4)
    ResourceSaver.save(animation, out, ResourceSaver.FLAG_COMPRESS)
    print("clip: %s %.2f s, %d pistas" % [out, animation.length, animation.get_track_count()])
