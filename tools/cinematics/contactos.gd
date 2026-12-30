extends SceneTree
## Dónde van los pies, las rodillas y las manos de cada uno en una escena hecha de planos, 30 veces por segundo: de ahí salen los segundos en que
## suena cada pisada (tools/audio/build_scene_foley.py), en vez de ponerlos a ojo.
##   godot --headless --path . -s res://tools/cinematics/contactos.gd -- <id> <salida.json>
const REEL := preload("res://levels/kit/live/live_reel.gd")
const BONES := ["Foot", "foot", "Toe", "ball", "Calf", "calf", "Hand", "hand", "Head", "head", "Pelvis", "pelvis"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var data: Dictionary = REEL.read(args[0])
    LiveCue.enabled = false
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    SaveSystem.save_path = "user://contactos_%d.json" % OS.get_process_id()
    GameState.new_game()
    GameState.room_path = data["sala"]
    for flag: String in data.get("banderas", []):
        GameState.set_flag(flag)
    change_scene_to_file("res://main.tscn")
    for i in 20:
        await process_frame
    var scene := REEL.new()
    scene.set("id", args[0])
    (current_scene.get("room") as Node3D).get_node("Interactables").add_child(scene)
    scene.call("start", get_first_node_in_group("player"))
    scene.set_process(false)
    var out := []
    for k in int(float(data["length"]) * 30.0):
        scene.call("_show", k / 30.0)
        var now := {}
        for skeleton: Skeleton3D in scene.get_node("Elenco").find_children("*", "Skeleton3D", true, false):
            if not skeleton.is_visible_in_tree():
                continue
            var who := str(scene.get_node("Elenco").get_path_to(skeleton)).get_slice("/", 0)
            for i in skeleton.get_bone_count():
                var bone := skeleton.get_bone_name(i)
                if BONES.any(func(part: String) -> bool: return bone.contains(part)) and not bone.contains("Nub"):
                    var at := (scene as Node3D).to_local(skeleton.to_global(skeleton.get_bone_global_pose(i).origin))
                    now[who + "/" + bone] = [snappedf(at.x, 0.001), snappedf(at.y, 0.001), snappedf(at.z, 0.001)]
        out.append(now)
    var file := FileAccess.open(args[1], FileAccess.WRITE)
    file.store_string(JSON.stringify(out))
    file.close()
    print("CONTACTOS ", out.size())
    quit()
