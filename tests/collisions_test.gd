extends "res://tests/test_case.gd"
## Regresión de colisiones del primer capítulo: bancos del andén y muros sólidos.

const WAITING_ROOM := "res://levels/station/waiting_room.tscn"

func _has_active_collision(node: Node) -> bool:
    for candidate: Node in node.find_children("*", "CollisionShape3D", true, false):
        var shape_node := candidate as CollisionShape3D
        if shape_node.shape != null and not shape_node.disabled:
            return true
    return false


func _run() -> void:
    await _start_game("user://test_collisions.json")

    var player := get_first_node_in_group("player") as Player
    _check(player != null, "colisiones: Isabella está registrada como jugador")
    if player != null:
        _check((player.collision_mask & 1) != 0,
            "colisiones: Isabella detecta la capa física del escenario")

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

    for wall_name in ["Facade", "RetainingWall"]:
        var wall := platform.get_node_or_null("Walls/" + wall_name) as StaticBody3D
        var wall_shape_active := false
        if wall != null:
            for child: Node in wall.get_children(true):
                if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
                    wall_shape_active = not (child as CollisionShape3D).disabled
        _check(wall_shape_active, "colisiones: %s tiene una forma física activa" % wall_name)

    var query := PhysicsShapeQueryParameters3D.new()
    var probe := BoxShape3D.new()
    probe.size = Vector3(0.25, 1.8, 0.2)
    query.shape = probe
    query.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 5.45))
    query.collision_mask = 1
    var hits := platform.get_world_3d().direct_space_state.intersect_shape(query, 8)
    _check(not hits.is_empty(), "colisiones: la fachada bloquea físicamente el paso")

    var waiting_scene := load(WAITING_ROOM) as PackedScene
    var waiting := waiting_scene.instantiate() as Room
    root.add_child(waiting)
    await _frames(2)
    var desk := waiting.find_child("Desk", true, false)
    _check(desk != null,
        "guardado: sigue presente el escritorio de la máquina")
    if desk != null:
        var desk_top := desk.get_node_or_null("Top") as StaticBody3D
        var desk_shape: CollisionShape3D
        if desk_top != null:
            desk_shape = desk_top.get_node_or_null("Shape") as CollisionShape3D
        _check(desk_shape != null and desk_shape.shape != null and not desk_shape.disabled,
            "colisiones: la cubierta del escritorio tiene collider activo")
        if desk_top != null:
            var desk_probe := PhysicsShapeQueryParameters3D.new()
            var desk_box := BoxShape3D.new()
            desk_box.size = Vector3(0.2, 0.1, 0.2)
            desk_probe.shape = desk_box
            desk_probe.transform = Transform3D(Basis.IDENTITY, desk_top.global_position)
            desk_probe.collision_mask = 1
            var desk_hits := waiting.get_world_3d().direct_space_state.intersect_shape(desk_probe, 4)
            _check(not desk_hits.is_empty(), "colisiones: el escritorio bloquea físicamente su cubierta")
    _check(waiting.get_node_or_null("Interactables/Typewriter") != null,
        "guardado: sigue presente el interactuable de guardado")
    waiting.queue_free()
    await _frames(2)

    # La escalera decorativa de la sala de máquinas también debe bloquear el paso.
    var ladder_scene := load("res://levels/kit/props/ladder.tscn") as PackedScene
    var ladder := ladder_scene.instantiate() as Node3D
    root.add_child(ladder)
    await _frames(2)
    var ladder_body := ladder.get_node_or_null("Col") as StaticBody3D
    var ladder_shape := ladder.get_node_or_null("Col/Shape") as CollisionShape3D
    _check(ladder_body != null and ladder_shape != null and ladder_shape.shape != null and not ladder_shape.disabled,
        "colisiones: la escalera tiene un collider físico activo")
    if ladder_body != null:
        var ladder_probe := PhysicsShapeQueryParameters3D.new()
        var ladder_box := BoxShape3D.new()
        ladder_box.size = Vector3(0.2, 0.4, 0.1)
        ladder_probe.shape = ladder_box
        ladder_probe.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -0.2))
        ladder_probe.collision_mask = 1
        var ladder_hits := ladder.get_world_3d().direct_space_state.intersect_shape(ladder_probe, 4)
        _check(not ladder_hits.is_empty(), "colisiones: la escalera bloquea físicamente su volumen")
    ladder.queue_free()
    await _frames(2)


    # Props sólidos usados en ambos capítulos: ningún mueble debe quedar solo visual.
    for prop_name in ["crate", "vending_machine", "park_bench", "shelf_unit", "filing_cabinet", "locker_row", "oil_barrel", "workbench", "cot", "train_wagon_half_wrecked"]:
        var prop_path := "res://levels/kit/props/%s.tscn" % prop_name
        var packed_prop := load(prop_path) as PackedScene
        _check(packed_prop != null, "colisiones: %s se puede cargar" % prop_name)
        if packed_prop != null:
            var prop_instance := packed_prop.instantiate()
            root.add_child(prop_instance)
            await _frames(2)
            _check(_has_active_collision(prop_instance), "colisiones: %s tiene al menos un collider activo" % prop_name)
            prop_instance.queue_free()
            await _frames(1)

    _finish()
