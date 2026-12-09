extends "res://tests/test_case.gd"
## Prueba (headless) de la verticalidad: se sube la escalera del entrepiso del taller y la pasarela del acceso,
## se camina arriba y la baranda impide caer. Uso: godot --headless --path . -s res://tests/vertical_test.gd


func _run() -> void:
    GameState.new_game()
    # Taller: escalera desde el este hasta el entrepiso (2,8 m); se camina hacia el oeste; la baranda sur detiene.
    var top := await _walk("res://levels/maestranza/maestranza_taller.tscn", Vector3(5.6, 0.05, -3.85), Vector3(-1, 0, 0))
    _check(absf(top.y - 2.8) < 0.15 and top.x < -3.0, "taller: se sube la escalera y se camina por el entrepiso (y=%.2f x=%.2f)" % [top.y, top.x])
    var rail := await _walk("res://levels/maestranza/maestranza_taller.tscn", Vector3(-3.0, 2.9, -3.5), Vector3(0, 0, 1))
    _check(rail.y > 2.5, "taller: la baranda impide caer del entrepiso (y=%.2f)" % rail.y)
    # Acceso: pasarela de vigilancia a 2,6 m.
    var walkway := await _walk("res://levels/maestranza/maestranza_acceso.tscn", Vector3(7.0, 0.05, -3.05), Vector3(-1, 0, 0))
    _check(absf(walkway.y - 2.6) < 0.15 and walkway.x < 0.0, "acceso: se sube a la pasarela (y=%.2f x=%.2f)" % [walkway.y, walkway.x])
    # Caseta de combustible: la pasarela (2,1 m) tiene techo de sobra y se llega arriba.
    var loco := await _walk("res://levels/tracks/sala_locomotora.tscn", Vector3(-3.0, 0.05, -2.6), Vector3(1, 0, 0))
    _check(absf(loco.y - 2.1) < 0.15 and loco.x > 0.6, "caseta de combustible: se sube a la pasarela (y=%.2f x=%.2f)" % [loco.y, loco.x])
    _headroom()
    _finish()


## En TODAS las salas, entre cada entrepiso/pasarela y el techo cabe Isabella de pie (1,7 m + margen).
func _headroom() -> void:
    var checked := 0
    for dir in ["station", "tracks", "buin", "maestranza", "centro_nos"]:
        for file in DirAccess.get_files_at("res://levels/%s/" % dir):
            if not file.ends_with(".tscn"):
                continue
            var room := (load("res://levels/%s/%s" % [dir, file]) as PackedScene).instantiate()
            var balcony := room.get_node_or_null("Balcony")
            var ceiling := room.get_node_or_null("Shell/Ceiling") as Node3D
            if balcony != null and ceiling != null:
                for slab in balcony.get_children():
                    if slab.name.ends_with("Slab"):
                        var clearance := ceiling.position.y - 0.05 - ((slab as Node3D).position.y + 0.11)
                        checked += 1
                        _check(clearance >= 1.85, "%s/%s: techo a %.2f m sobre la pasarela (mín. 1,85)" % [file, slab.name, clearance])
            room.free()
    _check(checked > 20, "se revisó el techo de %d pasarelas" % checked)


## Carga la sala, pone una cápsula como Isabella y la empuja 6,5 s; devuelve dónde queda.
func _walk(scene: String, start: Vector3, direction: Vector3) -> Vector3:
    var room := (load(scene) as PackedScene).instantiate()
    root.add_child(room)
    var body := CharacterBody3D.new()
    body.collision_layer = 2
    body.collision_mask = 1
    var shape := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.28
    capsule.height = 1.7
    shape.shape = capsule
    shape.position = Vector3(0, 0.85, 0)
    body.add_child(shape)
    room.add_child(body)
    body.global_position = start
    for i in 400:
        await physics_frame
        body.velocity.x = direction.x * 2.0
        body.velocity.z = direction.z * 2.0
        body.velocity.y = 0.0 if body.is_on_floor() else body.velocity.y - 18.0 / 60.0
        body.move_and_slide()
    var end := body.global_position
    room.queue_free()
    await physics_frame
    return end
