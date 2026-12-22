extends SceneTree
## Biblioteca de animaciones de los infectados: zombi (Quaternius UAL2) más
## reacciones y muerte (UAL1), más carrera, grito, mordida, muerte B (Z4) y el andar arrastrado `Zombie_Walk_Shamble` (E2), y el segundo ataque `Zombie_Attack` y el golpe recibido `Zombie_Hit` de los modelos vinish.
## Todo ya reasignado al esqueleto humanoide. Los clips vinish se reorientan en ejecución (infected_retarget.gd).
## Uso: godot --headless --path . -s res://tools/bake_infected_animations.gd

const SOURCES := {
    "res://assets/characters/animations/ual2_zombie.glb": ["Zombie_Idle", "Zombie_Walk_Fwd", "Zombie_Scratch", "Hit_Knockback", "LayToIdle", "Consume"],
    "res://assets/characters/animations/ual_humanoid.glb": ["Hit_Chest", "Hit_Head", "Death01"],
    "res://assets/characters/infected/vinish/zombie_woman.glb": ["Run", "Scream", "Bite", "Death", "Walk", "Attack", "Hit"],
}
## Nombre del clip en el archivo fuente -> nombre en la biblioteca.
const RENAMES := {"Run": "Zombie_Run", "Scream": "Zombie_Scream", "Bite": "Zombie_Bite", "Death": "Death02", "Walk": "Zombie_Walk_Shamble",
    "Attack": "Zombie_Attack", "Hit": "Zombie_Hit"}
const TARGET := "res://actors/enemies/infected_animations.res"
const LOOPING := ["Zombie_Idle", "Zombie_Walk_Fwd", "Consume", "Zombie_Run", "Zombie_Walk_Shamble"]


func _init() -> void:
    var library := AnimationLibrary.new()
    for source: String in SOURCES:
        var scene := (load(source) as PackedScene).instantiate()
        var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
        for anim_name: String in SOURCES[source]:
            var animation := player.get_animation(anim_name).duplicate(true) as Animation
            var final_name: String = RENAMES.get(anim_name, anim_name)
            animation.loop_mode = Animation.LOOP_LINEAR if final_name in LOOPING else Animation.LOOP_NONE
            library.add_animation(final_name, animation)
        scene.free()
    var err := ResourceSaver.save(library, TARGET, ResourceSaver.FLAG_COMPRESS)
    print("bake_infected_animations: ", library.get_animation_list(), " (", error_string(err), ")")
    quit(0 if err == OK else 1)
