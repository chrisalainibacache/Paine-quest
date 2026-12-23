extends SceneTree
## Caída y levantada de Isabella (golpe de Skull): copia dos clips de la segunda biblioteca Quaternius (CC0), ya reasignados al
## esqueleto humanoide al importar. Uso: godot --headless --path . -s res://tools/bake_fall.gd

const SOURCE := "res://assets/characters/animations/ual2_zombie.glb"
const TARGET := "res://actors/player/cony_fall.res"
const CLIPS := {"Hit_Knockback": "Fall", "LayToIdle": "GetUp"}


func _init() -> void:
    var scene := (load(SOURCE) as PackedScene).instantiate()
    var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
    print(player.get_animation_list())
    var library := AnimationLibrary.new()
    for clip: String in CLIPS:
        var animation := player.get_animation(clip).duplicate(true) as Animation
        animation.loop_mode = Animation.LOOP_NONE
        library.add_animation(CLIPS[clip], animation)
        print(clip, " ", animation.length, " ", animation.track_get_path(0), " ", animation.get_track_count())
    var err := ResourceSaver.save(library, TARGET, ResourceSaver.FLAG_COMPRESS)
    print("bake_fall -> ", TARGET, " (", error_string(err), ")")
    scene.free()
    quit(0 if err == OK else 1)
