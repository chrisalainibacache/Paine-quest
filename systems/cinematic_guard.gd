class_name CinematicGuard
extends RefCounted
## Protege a Isabella durante cualquier cinemática: sin daño, sin control y con los
## enemigos congelados (no avanzan ni golpean). Al terminar, todo vuelve como estaba.

const META_MODE := &"_cinematic_prev_mode"


static func begin(tree: SceneTree, player: Player) -> void:
    player.controls_locked = true
    player.cinematic_immune = true
    for node: Node in tree.get_nodes_in_group("enemies"):
        if node.has_meta(META_MODE):
            continue
        node.set_meta(META_MODE, node.process_mode)
        node.process_mode = Node.PROCESS_MODE_DISABLED


static func end(tree: SceneTree, player: Player) -> void:
    player.cinematic_immune = false
    for node: Node in tree.get_nodes_in_group("enemies"):
        if is_instance_valid(node) and node.has_meta(META_MODE):
            node.process_mode = node.get_meta(META_MODE)
            node.remove_meta(META_MODE)
