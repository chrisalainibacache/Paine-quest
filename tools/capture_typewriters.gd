extends SceneTree
## Captura cada máquina de escribir con Isabella de pie junto a ella (revisar su posición).
## Uso: xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/capture_typewriters.gd -- <carpeta>

const ROOMS := {"station": ["waiting_room", "south_platform"], "tracks": ["sala_locomotora", "switch_house"],
    "buin": ["checkpoint", "station", "shed"], "maestranza": ["maestranza_acceso", "maestranza_puesto_sanitario"],
    "centro_nos": ["nos_atrio", "nos_preaislamiento"]}


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var out_dir := OS.get_cmdline_user_args()[0]
    DirAccess.make_dir_recursive_absolute(out_dir)
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://captura.json"
    GameState.new_game()
    GameState.give_pistol()
    change_scene_to_file("res://main.tscn")
    await create_timer(1.2).timeout
    for dir_name: String in ROOMS:
        for room_name: String in ROOMS[dir_name]:
            var path := "res://levels/%s/%s.tscn" % [dir_name, room_name]
            var probe := (load(path) as PackedScene).instantiate()
            var spawn: String = probe.get_node("Spawns").get_child(0).name
            probe.free()
            SceneLoader.go_to(path, spawn)
            await create_timer(1.3).timeout
            var room: Room = current_scene.room
            var tw: Node3D = room.get_node("Interactables/Typewriter")
            var p: Vector3 = tw.global_position + Vector3(0.0, 0.0, 0.9)
            p.y = 0.05
            current_scene.player.global_position = p
            current_scene.leo.global_position = p + Vector3(0.8, 0.0, 0.5)
            await create_timer(0.8).timeout
            root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(room_name + ".png"))
            print("captura: ", room_name)
    quit()
