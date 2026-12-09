extends SceneTree
## Revisión de arte del acercamiento al carabinero (bodega): plano de sala, zoom y plano final.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_corpse_closeup.gd -- <carpeta>


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out: String = OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out)
    SaveSystem.save_path = "user://cap_corpse.json"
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
    var player: Player = main.player
    var corpse: Node3D = room.get_node("Interactables/CorpseShotgun")
    player.global_position = Vector3(-1.9, 0.05, -0.7)
    await create_timer(0.5).timeout
    root.get_viewport().get_texture().get_image().save_png(out + "/0_sala.png")
    for d: Decal in room.find_children("*", "Decal", true, false):
        print("decal ", d.get_parent().name, " ", d.global_position, " size ", d.size, " tex ", d.texture_albedo.resource_path.get_file() if d.texture_albedo else "-", " vis ", d.is_visible_in_tree())
    var z := room.get_node("Enemies/Carabinero")
    print("zombie ", z.global_position, " rend ", RenderingServer.get_current_rendering_method() if false else "")
    SceneLoader.cinematics_enabled = true
    corpse.interact(player)
    var shots := [[1.0, "1_zoom"], [1.6, "2_final"], [1.2, "3_final2"]]
    for s: Array in shots:
        await create_timer(s[0]).timeout
        root.get_viewport().get_texture().get_image().save_png(out + "/%s.png" % s[1])
    SaveSystem.delete_save()
    quit()
