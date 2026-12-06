extends "res://tests/test_case.gd"
## Regresión de colisiones del primer capítulo: muebles completos y muros sólidos.

const WAITING_ROOM := "res://levels/station/waiting_room.tscn"


func _run() -> void:
    await _start_game("user://test_collisions.json")
    SceneLoader.go_to(WAITING_ROOM, "from_platform")
    await _seconds(1.4)
    await _frames(3)

    var room: Room = main.room
    _check(room.scene_file_path == WAITING_ROOM, "colisiones: se cargó la sala de espera")
    _check(room.get_node_or_null("Props/Desk") != null, "colisiones: sigue presente el escritorio de la máquina")
    _check(room.get_node_or_null("Interactables/Typewriter") != null,
        "colisiones: sigue presente el interactuable de guardado")

    var bench_collision := room.get_node_or_null("Bench0AutoCollision") as StaticBody3D
    _check(bench_collision != null, "colisiones: el banco con piezas parcialmente sólidas recibe una caja completa")
    if bench_collision != null:
        var shape_nodes := bench_collision.get_children()
        var active_shape := false
        for child: Node in shape_nodes:
            if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
                active_shape = not (child as CollisionShape3D).disabled
        _check(active_shape, "colisiones: la caja automática del banco está activa")

    var wall := room.get_node_or_null("Shell/NorthWall") as StaticBody3D
    var wall_shape_active := false
    if wall != null:
        for child: Node in wall.get_children(true):
            if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
                wall_shape_active = not (child as CollisionShape3D).disabled
    _check(wall_shape_active, "colisiones: el muro norte tiene una forma física activa")

    var query := PhysicsShapeQueryParameters3D.new()
    var probe := BoxShape3D.new()
    probe.size = Vector3(0.25, 1.8, 0.2)
    query.shape = probe
    query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -3.65))
    query.collision_mask = 1
    var hits := room.get_world_3d().direct_space_state.intersect_shape(query, 8)
    _check(not hits.is_empty(), "colisiones: el muro bloquea físicamente el paso")

    _finish()
