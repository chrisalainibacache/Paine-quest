extends SceneTree
## Captura el mapa de la mochila de una zona con varios estados de visita marcados a mano.
## Uso: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1600x720 -s res://tools/capture_map.gd -- <carpeta> [zona]
## zona: station (por defecto), tracks, buin, maestranza o centro_nos.

var out_dir := "user://screenshots"


func _init() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() > 0:
        out_dir = args[0]
    DirAccess.make_dir_recursive_absolute(out_dir)
    _run.call_deferred()


func _run() -> void:
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://captura_mapa.json"
    GameState.new_game()
    change_scene_to_file("res://main.tscn")
    await create_timer(1.5).timeout
    var main := current_scene
    var loader: Node = main.get_node("SceneLoader")
    var player: Player = main.player
    var args := OS.get_cmdline_user_args()
    var zone_id := String(args[1]) if args.size() > 1 else "station"
    var plan: Dictionary = {
        "station": {"here": "ticket_office", "spawn": "", "visited": ["platform", "waiting_room", "ticket_office", "banos", "oficina_jefe"]},
        "tracks": {"here": "derailed_train", "spawn": "", "visited": ["track_north", "derailed_train", "wagon_interior", "convoy_side"]},
        "buin": {"here": "field", "visited": ["field", "checkpoint", "bridge"]},
        "maestranza": {"here": "patio_herramientas", "visited": ["patio_herramientas", "maestranza_acceso"]},
        "centro_nos": {"here": "nos_atrio", "visited": ["nos_atrio", "nos_laboratorio_humedo"]},
    }[zone_id]
    var path: String = "res://levels/%s/%s.tscn" % [zone_id, plan.here]
    var spawn_id: String = ""
    for m in (load(path) as PackedScene).instantiate().find_children("*", "Marker3D", true, false):
        if m.get_parent().name == "Spawns":
            spawn_id = String(m.name)
            break
    loader._place_room(path, spawn_id, false)
    await create_timer(0.5).timeout
    for room_id: String in plan.visited:
        GameState.set_flag("visited:" + room_id)
    # Algo pendiente: un objeto sin recoger en la sala visitada (los pickups ya cuentan solos);
    # si no hay, se marca la nota como sin leer por defecto.
    for enemy in main.room.get_tree().get_nodes_in_group("enemies"):
        enemy.queue_free()
    var menu: Node = main.get_node("InventoryMenu")
    menu.open(player)
    await create_timer(0.4).timeout
    menu._show_map()
    await create_timer(0.6).timeout
    var image := root.get_viewport().get_texture().get_image()
    image.save_png(out_dir.path_join("s6_map_%s.png" % zone_id))
    print("captura: ", zone_id)
    SaveSystem.delete_save()
    quit()
