extends SceneTree
## Capturas limpias de una sala (sin NPC, sin HUD, sin franjas ni subtítulos) con Isabella y Leo en su marca, desde cada cámara pedida.
## Sirve de referencia de sala para los prompts de video de Nano Banana (docs/NANOBANANA_PERSONAJES_PROMPTS.md).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tools/capture_sala_limpia.gd -- <prefijo> <sala> <spawn> <ix,iz> <mirax,mirax_z> <lx,lz> <Cam1,Cam2,...>
##   p. ej.: ... -- docs/capturas_escenas/sala_anden levels/station/platform.tscn start -4.2,3.1 -2.3,3.1 -4.8,3.8 Cam4,Cam1
const DIRECTOR := preload("res://levels/kit/encounter/encounter_director.gd")


func _init() -> void:
    _run.call_deferred()


func _pt(text: String) -> Vector2:
    var p := text.split(",")
    return Vector2(float(p[0]), float(p[1]))


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var prefix: String = args[0]
    var room_path := "res://" + args[1]
    var spawn: String = args[2]
    var iso := _pt(args[3])
    var look := _pt(args[4])   # adonde mira Isabella (donde estará la persona)
    var leo_xz := _pt(args[5])
    var cams: PackedStringArray = String(args[6]).split(",")
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    load("res://actors/companion/leo.gd").guide_enabled = false
    SaveSystem.save_path = "user://captura_sala.json"
    GameState.new_game()
    DIRECTOR.enabled = false   # sin la persona de la escena
    change_scene_to_file("res://main.tscn")
    await create_timer(1.2).timeout
    SceneLoader.go_to(room_path, spawn)
    await create_timer(1.5).timeout
    var scene := current_scene
    var player: Node3D = scene.player
    var leo: Node3D = scene.leo
    for node in [player, leo]:
        node.set_physics_process(false)
        node.set_process(false)
    player.global_position = Vector3(iso.x, 0.05, iso.y)
    player.model.rotation.y = atan2(look.x - iso.x, look.y - iso.y)
    leo.global_position = Vector3(leo_xz.x, 0.05, leo_xz.y)
    leo.model.rotation.y = atan2(look.x - leo_xz.x, look.y - leo_xz.y)
    for layer in ["HUD", "InventoryMenu", "Dialogue"]:
        var n := scene.get_node_or_null(layer)
        if n != null:
            n.visible = false
    for c in get_nodes_in_group("letterbox"):
        c.visible = false
    await create_timer(0.6).timeout
    for cam_name in cams:
        var cam: Camera3D = scene.room.get_node("Cameras/" + cam_name + "/Camera")
        cam.make_current()
        await create_timer(0.6).timeout
        await process_frame
        var file := "%s_%s.png" % [prefix, cam_name.to_lower()]
        root.get_viewport().get_texture().get_image().save_png(file)
        print("guardada ", file)
    quit()
