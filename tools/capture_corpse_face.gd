extends SceneTree
## Revisión del rostro y el equipo del carabinero: plano del rostro, torso y cadera con la luz del acercamiento.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_corpse_face.gd -- <carpeta>
const FX := preload("res://levels/kit/interact/corpse_closeup_fx.gd")


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    SaveSystem.save_path = "user://cap_face.json"
    SaveSystem.delete_save()
    GameState.new_game()
    GraphicsSettings.set_modern(true)
    SceneLoader.cinematics_enabled = false
    SceneLoader.intros_enabled = false
    var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    await create_timer(0.5).timeout
    SceneLoader.go_to("res://levels/station/storeroom.tscn", "from_south_platform")
    for i in 60:
        await create_timer(0.25).timeout
        if main.room != null and main.room.get_node_or_null("Interactables/CorpseShotgun") != null:
            break
    await create_timer(1.0).timeout
    var room: Node = main.room
    main.player.model.visible = false
    var zombie: Node3D = room.get_node("Enemies/Carabinero")
    var skeleton: Skeleton3D = zombie._skeleton_of_model()
    var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))
    var away := Vector3(0.8, 0, 0.55).normalized()
    var fx := FX.new()
    room.add_child(fx)
    fx.setup(zombie.global_position + Vector3(0, 0.4, 0), away, room)
    fx.fade_in(0.01)
    var cam := Camera3D.new()
    room.add_child(cam)
    cam.make_current()
    var shots := [
        ["face", head.origin + Vector3(0, 0.1, 0), 0.75, 0.05, 30.0],
        ["torso", zombie.global_position + Vector3(0, 0.55, 0), 1.5, 0.15, 30.0],
        ["hip", zombie.global_position + Vector3(0, 0.25, 0), 1.3, 0.35, 34.0],
    ]
    for s: Array in shots:
        cam.fov = s[4]
        cam.global_position = (s[1] as Vector3) + away * s[2] + Vector3(0, s[3], 0)
        cam.look_at(s[1])
        await create_timer(0.8).timeout
        root.get_viewport().get_texture().get_image().save_png(out + "/%s.png" % s[0])
    SaveSystem.delete_save()
    quit()
