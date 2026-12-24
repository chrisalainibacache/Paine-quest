extends "res://tests/test_case.gd"
## Prueba automática (headless): movimiento, cámaras, Leo y combate.
## Uso: godot --headless --path . -s res://tests/smoke_test.gd
## Sale con código 1 si algo falla (así GitHub no publica un APK roto).


func _run() -> void:
    await _start_game("user://test_smoke.json")
    var player: Player = main.player
    var room: Room = main.room
    _check(room.get_tree().get_nodes_in_group("enemies").size() == 5, "la sala trae 5 infectados (2 + la horda)")
    # Las pruebas de movimiento se hacen sin infectados; el combate se prueba aparte.
    for enemy in room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()

    _check(room != null and player != null, "la sala y Isabella se cargan")
    _check(room.get_active_camera() != null, "hay una cámara fija activa al empezar")
    _check(player.get_current_animation() == player.idle_clip(), "Isabella empieza en reposo (está: %s)" % player.get_current_animation())

    # Caminar: la animación cambia y Isabella se desplaza.
    var start := player.global_position
    Input.action_press(&"move_left", 1.0)
    await _seconds(1.0)
    _check(player.global_position.distance_to(start) > 1.5, "Isabella trota con el stick a fondo (avanzó %.2f m)" % player.global_position.distance_to(start))
    _check(player.get_current_animation() == Player.JOG_CLIP, "animación de trote (está: %s)" % player.get_current_animation())
    Input.action_release(&"move_left")
    await _seconds(0.3)
    _check(player.get_current_animation() == player.idle_clip(), "vuelve al reposo al soltar (está: %s)" % player.get_current_animation())

    # Leo la sigue con animación (no una pose fija).
    var leo: Node3D = main.leo
    player.global_position = leo.global_position + Vector3(4.0, 0.0, 0.0)
    await _seconds(0.4)
    _check(leo._current in ["Walk", "Trot", "Gallop"], "Leo camina/corre al seguirla (está: %s)" % leo._current)

    # Corte de cámara con el stick sostenido: la dirección se mantiene...
    var cameras: Array = room.find_children("*", "CameraZone", true, false)
    # Lugar despejado del andén (sin bancas ni columnas cerca): la prueba mide la
    # dirección elegida, no choques con muebles.
    player.global_position = Vector3(1.0, 0.05, 2.2)
    _look_from(cameras[0])
    Input.action_press(&"move_right", 1.0)
    await _seconds(0.3)
    var before := Vector3(player.velocity.x, 0, player.velocity.z).normalized()
    _look_from(cameras[1])
    await _seconds(0.2)
    var after := Vector3(player.velocity.x, 0, player.velocity.z).normalized()
    _check(before.dot(after) > 0.95, "tras el corte, la dirección se mantiene con el stick quieto")
    # ...y al girar el stick manda la cámara nueva.
    Input.action_release(&"move_right")
    # La cámara «nueva» es la que está activa al girar el stick; se mide enseguida para que una zona
    # de cámara no la cambie a mitad de la prueba (depende de cuánto alcanzó a avanzar).
    var expected := -Player._flat_basis(player._camera.global_basis).z
    Input.action_press(&"move_forward", 1.0)
    await _seconds(0.1)
    # M1: Isabella avanza hacia donde mira el cuerpo, así que la dirección nueva se ve en la base de referencia y, cuando el
    # cuerpo termina de girar, en la velocidad.
    _check((-player._reference.z).dot(expected) > 0.95, "al corregir el stick, se usa la cámara nueva")
    await _seconds(0.6)
    var now := Vector3(player.velocity.x, 0, player.velocity.z).normalized()
    _check(now.dot(expected) > 0.95, "al corregir el stick, el cuerpo gira y avanza hacia la cámara nueva")
    Input.action_release(&"move_forward")
    await _seconds(0.3)

    # M1: desde quieta, con el stick a 90° del cuerpo, no se desliza de lado: la velocidad sigue siempre hacia donde mira el cuerpo,
    # y mientras gira va más lenta.
    player.global_position = Vector3(1.0, 0.05, 2.2)
    player.reset_motion()
    player.model.rotation.y = 0.0
    _look_from(cameras[0])
    await _seconds(0.2)
    var side_start := player.global_position
    Input.action_press(&"move_right", 1.0)
    var worst_side := 0.0
    var first_speed := 0.0
    for i in 9:
        await physics_frame
        var flat := Vector3(player.velocity.x, 0.0, player.velocity.z)
        if flat.length() > 0.05:
            worst_side = maxf(worst_side, absf(flat.dot(player.get_forward().cross(Vector3.UP))))
        if i == 3:
            first_speed = flat.length()
    Input.action_release(&"move_right")
    _check(worst_side < 0.05, "M1: con el stick a 90° la velocidad lateral al cuerpo es 0 (%.3f m/s)" % worst_side)
    _check(first_speed < Player.JOG_SPEED * 0.6, "M1: mientras gira avanza más lento (%.2f m/s)" % first_speed)
    await _seconds(0.3)

    # Corte de cámara al cruzar a la otra mitad del andén.
    # Se va de una zona al centro de otra zona lejana: la cámara tiene que cambiar.
    var zone_a: CameraZone = cameras[0]
    var zone_b: CameraZone = cameras[0]
    for zone: CameraZone in cameras:
        if zone.global_position.distance_to(zone_a.global_position) > zone_b.global_position.distance_to(zone_a.global_position):
            zone_b = zone
    player.global_position = Vector3(zone_a.global_position.x, 0.05, zone_a.global_position.z)
    await _frames(6)
    var first_camera := room.get_active_camera()
    player.global_position = Vector3(zone_b.global_position.x, 0.05, zone_b.global_position.z)
    await _frames(6)
    _check(room.get_active_camera() != first_camera, "corte de cámara al cruzar a otra zona")
    _check(room.get_active_camera() == root.get_viewport().get_camera_3d(), "la cámara activa es la que se ve")

    # Incluso si la física todavía no registró ninguna zona, siempre hay cámara.
    var position_before_fallback := player.global_position
    player.global_position = Vector3(100.0, 0.05, 100.0)
    room.pick_camera_for(player)
    _check(room.get_active_camera() != null, "hay cámara de respaldo si Isabella aparece fuera de las zonas")
    _check(room.get_active_camera() == root.get_viewport().get_camera_3d(), "la cámara de respaldo queda activa en el viewport")
    player.global_position = position_before_fallback
    room.pick_camera_for(player)
    await _frames(2)

    # Isabella no puede caer a la vía.
    player.global_position = Vector3(0.0, 0.05, -0.4)
    var cam_basis := Player._flat_basis(room.get_active_camera().global_basis)
    # Empuja el stick en la dirección que, para esta cámara, apunta a la vía.
    var to_tracks := Vector2(cam_basis.x.dot(Vector3.FORWARD), cam_basis.z.dot(Vector3.FORWARD)).normalized()
    _press_vector(to_tracks)
    await _seconds(1.5)
    _press_vector(Vector2.ZERO)
    _check(player.global_position.z > -1.4, "el borde del andén bloquea el paso (z=%.2f)" % player.global_position.z)

    # Ninguna cámara ve el vacío: todo rayo hacia abajo u horizontal choca con algo.
    for zone: CameraZone in room.find_children("*", "CameraZone", true, false):
        var misses := await _count_void_rays(zone.get_camera())
        _check(misses == 0, "la cámara %s no ve huecos (rayos perdidos: %d)" % [zone.name, misses])

    await _combat_tests(player, room)

    _finish()


func _combat_tests(player: Player, room: Room) -> void:
    var combat := player.combat
    player.global_position = Vector3(-4.0, 0.05, 2.5)
    player.model.rotation.y = PI / 2.0  # mirando hacia +X
    await _frames(3)

    # Apuntar sin infectados: se planta con la pose de apuntar.
    Input.action_press(&"aim")
    Input.action_press(&"move_right", 1.0)
    var before := player.global_position
    await _seconds(0.5)
    _check(combat.aiming, "mantener APUNTAR activa la puntería")
    _check(player.get_current_animation() == "Pistol_Aim_Neutral", "pose de apuntar (está: %s)" % player.get_current_animation())
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    _check(skeleton != null and skeleton.find_bone("RightHand") >= 0,
        "el modelo de Isabella tiene el hueso RightHand")
    _check(combat.held != null, "la escena de la pistola queda montada en la mano")
    if combat.held != null:
        var attachment := combat.held.get_parent() as BoneAttachment3D
        _check(attachment != null and attachment.bone_name == "RightHand",
            "la pistola se ancla al hueso correcto")
        _check(combat.held.visible, "la pistola se muestra al apuntar")
    _check(player.global_position.distance_to(before) < 0.05, "apuntando no camina")
    Input.action_release(&"move_right")
    player.model.rotation.y = PI / 2.0

    # Un infectado de pie a 4 m: el auto-apuntado lo toma y 7 tiros lo matan.
    var infected: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    room.add_child(infected)
    infected.global_position = player.global_position + Vector3(4.0, 0.0, 0.0)
    await _seconds(0.4)
    _check(combat.target == infected, "el auto-apuntado elige al infectado")
    var zombie_skeleton := infected._find_model_skeleton(infected.model)
    var walk_animation := infected._anim.get_animation("z/Zombie_Walk_Fwd")
    var left_arm_mapped := false
    var right_arm_mapped := false
    var mapped_bones := 0
    if zombie_skeleton:
        for track in walk_animation.get_track_count():
            var track_path := walk_animation.track_get_path(track)
            if track_path.get_subname_count() == 0:
                continue
            var bone_name := String(track_path.get_subname(0))
            if zombie_skeleton.find_bone(bone_name) < 0:
                continue
            mapped_bones += 1
            left_arm_mapped = left_arm_mapped or bone_name == "LeftUpperArm"
            right_arm_mapped = right_arm_mapped or bone_name == "RightUpperArm"
    _check(zombie_skeleton != null and mapped_bones > 0,
        "la animación de caminar está vinculada al esqueleto del modelo")
    _check(left_arm_mapped and right_arm_mapped,
        "la animación de caminar incluye ambos brazos")
    if zombie_skeleton and left_arm_mapped and right_arm_mapped:
        infected._enter(Infected.State.CHASE)
        infected._anim.speed_scale = 1.0
        infected._anim.play("z/Zombie_Walk_Fwd")
        await _frames(1)
        var left_arm_index := zombie_skeleton.find_bone("LeftUpperArm")
        var right_arm_index := zombie_skeleton.find_bone("RightUpperArm")
        infected._anim.seek(0.0, true)
        var left_start := zombie_skeleton.get_bone_pose_rotation(left_arm_index)
        var right_start := zombie_skeleton.get_bone_pose_rotation(right_arm_index)
        infected._anim.seek(walk_animation.length * 0.5, true)
        var left_mid := zombie_skeleton.get_bone_pose_rotation(left_arm_index)
        var right_mid := zombie_skeleton.get_bone_pose_rotation(right_arm_index)
        _check(left_start.angle_to(left_mid) > 0.01,
            "el brazo izquierdo cambia de pose durante la caminata")
        _check(right_start.angle_to(right_mid) > 0.01,
            "el brazo derecho cambia de pose durante la caminata")
    var clip_before := combat.clip
    var shots_to_kill := ceili(float(infected.data.health) / combat.weapon.damage)
    # Dificultad pedida por Chris: 7 balazos de pistola el común (+2 sobre el original).
    _check(shots_to_kill == 7, "un infectado común aguanta 7 balazos de pistola (aguanta %d)" % shots_to_kill)
    var heavy_data := load("res://data/enemies/infected_heavy.tres") as EnemyData
    _check(ceili(float(heavy_data.health) / combat.weapon.damage) == 11,
        "un infectado pesado aguanta 11 balazos de pistola")
    for variant_name in ["infected_burnt", "infected_pale", "infected_worker"]:
        var variant_data := load("res://data/enemies/%s.tres" % variant_name) as EnemyData
        _check(ceili(float(variant_data.health) / combat.weapon.damage) >= 7,
            "%s aguanta al menos 7 balazos" % variant_data.display_name)
        var variant := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
        variant.data = variant_data
        room.add_child(variant)
        await _frames(2)
        var variant_skeleton := variant._find_model_skeleton(variant.model)
        var variant_walk := variant._anim.get_animation("z/Zombie_Walk_Fwd")
        var variant_left := false
        var variant_right := false
        for track in variant_walk.get_track_count():
            var path := variant_walk.track_get_path(track)
            if path.get_subname_count() == 0:
                continue
            var bone := String(path.get_subname(0))
            if variant_skeleton and variant_skeleton.find_bone(bone) >= 0:
                variant_left = variant_left or bone == "LeftUpperArm"
                variant_right = variant_right or bone == "RightUpperArm"
        _check(variant_skeleton != null and variant_left and variant_right,
            "%s tiene ambos brazos animados" % variant_data.display_name)
        variant.free()
    for i in shots_to_kill:
        if i == shots_to_kill - 1:
            _check(infected.is_alive(), "con %d balazos todavía sigue en pie" % i)
        # Espera la condición real (una bala menos), no un tiempo fijo: tras importar archivos nuevos el primer arranque va lento.
        var clip_now := combat.clip
        for attempt in 6:
            await _tap(&"fire")
            await _seconds(0.5)
            if combat.clip < clip_now:
                break
    _check(combat.clip == clip_before - shots_to_kill, "cada disparo gasta una bala (%d -> %d)" % [clip_before, combat.clip])
    _check(not infected.is_alive(), "%d tiros de pistola matan al infectado (vida: %d)" % [shots_to_kill, infected.health])
    await _seconds(0.3)
    _check(combat.target == null, "al morir, deja de ser blanco")

    # Recarga automática al vaciar el cargador.
    combat.clip = 1
    var reserve_before := combat.reserve
    await _tap(&"fire")
    await _seconds(0.5 + combat.weapon.reload_time)
    _check(combat.clip == combat.weapon.clip_size, "recarga automática (cargador: %d)" % combat.clip)
    _check(combat.reserve == reserve_before - combat.weapon.clip_size, "la recarga usa la munición de reserva")
    Input.action_release(&"aim")
    await _frames(3)

    # Un infectado pegado a Isabella la ataca y le quita vida.
    var biter: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    room.add_child(biter)
    biter.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
    await _seconds(3.0)
    _check(player.health < Player.MAX_HEALTH, "el infectado muerde a Isabella (vida: %d)" % player.health)
    biter.free()

    # Infectado haciéndose el muerto: se levanta al acercarse Isabella.
    var liar: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    liar.start_state = "lying"
    room.add_child(liar)
    liar.global_position = player.global_position + Vector3(2.5, 0.0, 0.0)
    await _frames(5)
    _check(liar.state == Infected.State.RISING, "el que se hace el muerto se levanta al acercarse")
    liar.free()

    # Un infectado colocado girado en la sala camina de frente hacia Isabella.
    var turned: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    turned.rotation.y = 2.2
    room.add_child(turned)
    turned.global_position = player.global_position + Vector3(3.5, 0.0, 0.0)
    await _frames(2)
    turned._enter(Infected.State.CHASE)
    var gap_before := turned.global_position.distance_to(player.global_position)
    await _seconds(2.6)   # E2: se queda 0,2–0,5 s y gira a 150°/s antes de caminar
    var to_player := player.global_position - turned.global_position
    to_player.y = 0.0
    _check(turned.global_position.distance_to(player.global_position) < gap_before - 0.3,
        "el infectado girado se acerca a Isabella")
    _check(turned._forward().dot(to_player.normalized()) > 0.9, "y la mira de frente (no camina de espaldas)")
    turned.free()

    # Muerte de Isabella y pantalla de reintentar.
    player.take_damage(1000, player.global_position + Vector3.RIGHT)
    _check(not player.is_alive(), "Isabella muere con daño suficiente")
    await _seconds(2.8)
    _check(main.get_node("HUD/DeathScreen").visible, "aparece la pantalla de muerte")


## Como en el juego: la cámara que se ve es la que manda en el stick.
func _look_from(zone: CameraZone) -> void:
    zone.get_camera().make_current()
    (main.player as Player).set_camera(zone.get_camera())
