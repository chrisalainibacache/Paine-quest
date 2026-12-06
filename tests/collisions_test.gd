extends "res://tests/test_case.gd"
## Regresión de colisiones del primer capítulo: bancos del andén y muros sólidos.

const WAITING_ROOM := "res://levels/station/waiting_room.tscn"


func _run() -> void:
    await _start_game("user://test_collisions.json")

    var platform: Room = main.room
    _check(platform.scene_file_path == GameState.START_ROOM, "colisiones: se cargó Andén norte")
    for bench_name in ["BenchA", "BenchB"]:
        var bench_collision := platform.get_node_or_null(bench_name + "AutoCollision") as StaticBody3D
        _check(bench_collision != null,
            "colisiones: %s recibe una caja completa porque sus tablas no cubren todo el banco" % bench_name)
        if bench_collision != null:
            var active_shape := false
            for child: Node in bench_collision.get_children():
                if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
                    active_shape = not (child as CollisionShape3D).disabled
            _check(active_shape, "colisiones: la caja automática de %s está activa" % bench_name)

    var facade := platform.get_node_or_null("Walls/Facade") as StaticBody3D
    var facade_shape_active := false
    if facade != null:
        for child: Node in facade.get_children(true):
            if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
                facade_shape_active = not (child as CollisionShape3D).disabled
    _check(facade_shape_active, "colisiones: la fachada del andén tiene una forma física activa")

    var query := PhysicsShapeQueryParameters3D.new()
    var probe := BoxShape3D.new()
    probe.size = Vector3(0.25, 1.8, 0.2)
    query.shape = probe
    query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 5.45))
    query.collision_mask = 1
    var hits := platform.get_world_3d().direct_space_state.intersect_shape(query, 8)
    _check(not hits.is_empty(), "colisiones: la fachada bloquea físicamente el paso")

    SceneLoader.go_to(WAITING_ROOM, "from_platform")
    await _seconds(1.4)
    await _frames(3)
    var waiting: Room = main.room
    _check(waiting.scene_file_path == WAITING_ROOM, "colisiones: se cargó la sala de espera")
    _check(waiting.get_node_or_null("Props/Desk") != null,
        "guardado: sigue presente el escritorio de la máquina")
    _check(waiting.get_node_or_null("Interactables/Typewriter") != null,
        "guardado: sigue presente el interactuable de guardado")

    _finish()
