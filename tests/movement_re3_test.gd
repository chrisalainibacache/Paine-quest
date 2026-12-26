extends "res://tests/test_case.gd"
## Movimiento de Isabella al estilo RE3: giro rápido, pose armada, apuntar arriba/abajo, golpe en la cabeza,
## giro suave al recibir un golpe y postura en Precaución/Peligro (player_quick_turn.gd, player_posture.gd).
## Uso: godot --headless --path . -s res://tests/movement_re3_test.gd

const QUICK_TURN := preload("res://actors/player/player_quick_turn.gd")

var player: Player
var posture: Node
var _limp_max := 0.0
var _limp_min := 1.0
var _drop_max := 0.0


func _run() -> void:
    await _start_game("user://test_movement_re3.json")
    player = main.player
    var room: Room = main.room
    for enemy in room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()
    await _frames(5)
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    for child in (skeleton.get_children() if skeleton else []):
        if child.get_script() == Player.POSTURE:
            posture = child
    _check(posture != null, "Isabella tiene el modificador de postura")
    if posture == null:
        _finish()
        return

    await _armed_idle()
    await _quick_turn(room)
    await _jog_no_quick_turn(room)
    await _hit_reaction()
    await _aim_poses(room)
    await _conditions()
    _finish()


func _release_all() -> void:
    for action in [&"move_left", &"move_right", &"move_forward", &"move_back", &"aim", &"fire"]:
        Input.action_release(action)


func _place(yaw: float) -> void:
    _release_all()
    player.global_position = Vector3(1.0, 0.05, 2.2)   # lugar despejado del andén (el mismo de smoke_test)
    player.reset_motion()
    player._speed = 0.0
    player.model.rotation.y = yaw


## Vector del stick que mueve hacia `world_dir` con la cámara activa.
func _stick_toward(world_dir: Vector3) -> Vector2:
    var basis := Player._flat_basis(player._camera.global_basis)
    return Vector2(basis.x.dot(world_dir), basis.z.dot(world_dir)).normalized()


# M4: quieta, con pistola o sin ella, espera con los brazos abajo; el arma se ve solo al apuntar (dev-47: «Isabella siempre está apuntando»).
func _armed_idle() -> void:
    _place(0.0)
    await _seconds(0.5)
    _check(player.get_current_animation() == "Idle" and not player.combat.aiming, "M4: con pistola y quieta no parece que apunta (está: %s)" % player.get_current_animation())
    _check(player.combat.held != null and not player.combat.held.visible, "M4: sin apuntar, la pistola no está en la mano")
    Input.action_press(&"aim")
    await _seconds(0.3)
    _check(player.combat.aiming and player.combat.held.visible and player.get_current_animation() == "Pistol_Aim_Neutral", "M4: con APUNTAR apretado, apunta")
    Input.action_release(&"aim")
    await _seconds(0.4)
    _check(not player.combat.aiming and not player.combat.held.visible and player.get_current_animation() == "Idle", "M4: al soltar APUNTAR baja el arma")
    var item := GameState.equipped
    GameState.equipped = null
    player.combat.sync_from_state()
    await _seconds(0.4)
    _check(player.get_current_animation() == "Idle", "M4: sin arma vuelve a Idle (está: %s)" % player.get_current_animation())
    _check(player.combat.held == null or not player.combat.held.visible, "M4: sin arma no se ve ninguna")
    GameState.equipped = item
    player.combat.sync_from_state()
    await _seconds(0.3)


# M2: desde quieta, stick hacia atrás: gira en ~0,22 s y casi no avanza.
func _quick_turn(room: Room) -> void:
    _place(0.0)
    await _seconds(0.2)
    var back := -player.get_forward()
    var start := player.global_position
    _press_vector(_stick_toward(back))
    var saw_turn := false
    var t0 := Time.get_ticks_msec()
    while Time.get_ticks_msec() - t0 < 250:
        await physics_frame
        saw_turn = saw_turn or player.quick_turn_progress() >= 0.0
    var angle := rad_to_deg(player.get_forward().angle_to(back))
    var moved := Vector2(player.global_position.x - start.x, player.global_position.z - start.z).length()
    _release_all()
    _check(saw_turn, "M2: el stick hacia atrás dispara el giro rápido")
    _check(angle < 15.0, "M2: a los 0,25 s ya mira hacia atrás (faltan %.1f°)" % angle)
    _check(moved < 0.1, "M2: durante el giro casi no avanza (%.3f m)" % moved)
    _check(QUICK_TURN.TIME <= 0.25, "M2: el giro dura %.2f s" % QUICK_TURN.TIME)
    await _seconds(0.3)

    # Caminando (stick a medias) también gira rápido.
    _place(0.0)
    await _seconds(0.2)
    var fwd := player.get_forward()
    _press_vector(_stick_toward(fwd) * 0.5)
    await _seconds(0.6)
    _check(player.get_speed() > 1.0, "caminando antes del giro (%.2f m/s)" % player.get_speed())
    saw_turn = false
    _press_vector(_stick_toward(-fwd) * 0.5)
    for i in 18:
        await physics_frame
        saw_turn = saw_turn or player.quick_turn_progress() >= 0.0
    _release_all()
    _check(saw_turn, "M2: caminando, el stick hacia atrás también da el giro rápido")
    await _seconds(0.3)


# Trotando no hay giro rápido: frena y gira con el giro normal.
func _jog_no_quick_turn(room: Room) -> void:
    _place(0.0)
    await _seconds(0.2)
    var fwd := player.get_forward()
    _press_vector(_stick_toward(fwd))
    await _seconds(0.6)
    _check(player.get_speed() > QUICK_TURN.MAX_SPEED, "trotando (%.2f m/s)" % player.get_speed())
    var saw_turn := false
    _press_vector(_stick_toward(-fwd))
    for i in 6:
        await physics_frame
        saw_turn = saw_turn or player.quick_turn_progress() >= 0.0
    _release_all()
    _check(not saw_turn, "trotando, el stick hacia atrás no dispara el giro rápido al tiro")
    await _seconds(0.5)


# M7 y giro al golpe: un golpe alto usa Hit_Head; se gira hacia el atacante rápido, no en un solo cuadro.
func _hit_reaction() -> void:
    _place(0.0)
    await _seconds(0.3)
    player._invulnerable_time = 0.0
    var from := player.global_position + Vector3(-2.0, 0.0, 0.0)   # de costado, a 90° de donde mira
    var before := player.get_forward()
    player.take_damage(1, from, true)
    _check(player.get_current_animation() == "Hit_Head", "M7: golpe alto -> Hit_Head (está: %s)" % player.get_current_animation())
    _check(player.get_forward().dot(before) > 0.99, "el golpe no la gira de golpe en el mismo cuadro")
    await _frames(2)
    var mid := rad_to_deg(player.get_forward().angle_to(from - player.global_position))
    _check(mid > 5.0, "a los 2 cuadros todavía está girando (faltan %.1f°)" % mid)
    await _seconds(0.3)
    var to_attacker := from - player.global_position
    to_attacker.y = 0.0
    var angle := rad_to_deg(player.get_forward().angle_to(to_attacker))
    _check(angle < 15.0, "tras el golpe queda mirando al atacante (faltan %.1f°)" % angle)
    await _seconds(0.7)
    player._invulnerable_time = 0.0
    player.take_damage(1, from, false)
    _check(player.get_current_animation() == "Hit_Chest", "golpe normal -> Hit_Chest (está: %s)" % player.get_current_animation())
    player.heal(Player.MAX_HEALTH)
    await _seconds(1.0)


# M6: el cañón y la cara van al blanco, esté tendido lejos, tendido cerca, de pie o en alto, y no se van a otra parte al disparar.
# Antes apuntaba siempre al techo o a sus propios pies, y en cada tiro se enderezaba de golpe.
func _aim_poses(room: Room) -> void:
    for weapon: String in ["pistol", "shotgun"]:
        var item := load("res://data/items/%s.tres" % weapon) as ItemData
        GameState.inventory.add(item)
        GameState.inventory.add(item.weapon.ammo_item, 6)
        GameState.equip(item)
        player.combat.sync_from_state()
        for place: Array in [["tendido a 4 m", 4.0, 0.0, true], ["tendido a 1,5 m", 1.5, 0.0, true], ["de pie a 3 m", 3.0, 0.0, false], ["en alto a 3 m", 3.0, 1.75, false]]:
            await _aim_at(room, "%s, %s" % [weapon, place[0]], place[1], place[2], place[3])
    GameState.equip(load("res://data/items/pistol.tres"))
    player.combat.sync_from_state()
    await _aim_at_rising(room)


## Mientras se levanta, el arma sube con él: ni al aire por encima del que sigue tirado, ni al suelo cuando ya está de pie.
func _aim_at_rising(room: Room) -> void:
    _release_all()
    player.global_position = Vector3(-4.0, 0.05, 2.5)
    player.reset_motion()
    player.model.rotation.y = PI / 2.0
    var infected: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    infected.start_state = "lying"
    room.add_child(infected)
    infected.global_position = player.global_position + Vector3(3.0, 0.0, 0.0)
    await _frames(2)
    infected._enter(Infected.State.RISING)
    var body := infected.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    var chest := body.find_bone("Chest")
    Input.action_press(&"aim")
    var low := INF
    var worst := 0.0
    var last := infected.get_aim_point().y
    var jump := 0.0
    var until := Time.get_ticks_msec() + 9000
    while infected.state == Infected.State.RISING and Time.get_ticks_msec() < until:
        await physics_frame
        var at := infected.get_aim_point().y
        low = minf(low, at - infected.global_position.y)
        worst = maxf(worst, absf(at - (body.global_transform * body.get_bone_global_pose(chest)).origin.y))
        jump = maxf(jump, absf(at - last))
        last = at
    _check(infected.state == Infected.State.CHASE, "M6: el tendido se levanta")
    _check(low < 0.45, "M6: mientras sigue tirado le apunta al suelo (lo más bajo, %.2f m)" % low)
    _check(worst < 0.3, "M6: al levantarse le apunta al cuerpo (se aparta %.2f m del pecho)" % worst)
    _check(jump < 0.2, "M6: el blanco sube de a poco (salto de %.2f m)" % jump)
    Input.action_release(&"aim")
    infected.free()
    await _seconds(0.3)


func _aim_at(room: Room, label: String, distance: float, height: float, lying: bool) -> void:
    _release_all()
    player.global_position = Vector3(-4.0, 0.05, 2.5)   # el mismo lugar del combate de smoke_test
    player.reset_motion()
    player.model.rotation.y = PI / 2.0
    player.combat.clip = player.combat.weapon.clip_size
    await _frames(3)
    var infected: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    if lying:
        infected.start_state = "lying"
    room.add_child(infected)
    infected.global_position = player.global_position + Vector3(distance, height, 0.0)
    infected._lie_hold = 999.0   # que no se levante durante la prueba (antes del primer cuadro de física)
    infected.health = 9999
    await _frames(2)
    infected.process_mode = Node.PROCESS_MODE_DISABLED
    Input.action_press(&"aim")
    await _seconds(0.7)
    _check(player.combat.target == infected, label + ": lo apunta")
    var off := await _off_target(infected)
    _check(off.x < 5.0, "M6 %s: el cañón va al blanco (se desvía %.0f grados)" % [label, off.x])
    _check(off.y < 25.0, "M6 %s: lo mira (la cara se desvía %.0f grados)" % [label, off.y])
    Input.action_press(&"fire")
    await _frames(2)
    Input.action_release(&"fire")
    var worst := 0.0
    var until := Time.get_ticks_msec() + 900
    while Time.get_ticks_msec() < until:
        worst = maxf(worst, (await _off_target(infected)).x)
    _check(worst > 1.5 and worst < 36.0, "M6 %s: al disparar el arma da el culatazo sin dejar de apuntarle (%.0f grados)" % [label, worst])
    Input.action_release(&"aim")
    infected.free()
    await _seconds(0.3)


## Cuántos grados se desvían del blanco [el cañón, la cara].
func _off_target(infected: Infected) -> Vector2:
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    await skeleton.skeleton_updated
    var at := infected.get_aim_point()
    var hand := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("RightHand"))
    var grip := hand.orthonormalized() * (player.combat.held.get_node("Grip") as Node3D).transform
    var head := skeleton.find_bone("Head")
    var turned := skeleton.global_basis.orthonormalized() * skeleton.get_bone_global_pose(head).basis.orthonormalized() * skeleton.get_bone_global_rest(head).basis.orthonormalized().inverse()
    var face := turned * (skeleton.global_basis.orthonormalized().inverse() * player.model.global_basis.z.normalized())
    var eyes := skeleton.global_transform * skeleton.get_bone_global_pose(head).origin
    return Vector2(rad_to_deg(grip.basis.z.normalized().angle_to(at - grip.origin)), rad_to_deg(face.angle_to(at - eyes)))


# Postura: Precaución encorvada, Peligro con cojera al caminar; los brazos se sueltan al apuntar.
func _conditions() -> void:
    _place(0.0)
    player.health = 50
    await _seconds(0.7)
    var w: Dictionary = posture.weights()
    _check(w["caution"] > 0.9 and w["danger"] < 0.1, "Precaución: postura encorvada (precaución %.2f)" % w["caution"])

    player.health = 15
    await _seconds(0.7)
    w = posture.weights()
    _check(w["danger"] > 0.9, "Peligro: postura de herida (peligro %.2f)" % w["danger"])
    _check(w["limp"] < 0.05, "quieta no cojea (%.2f)" % w["limp"])

    posture.modification_processed.connect(_sample_limp)
    var fwd := player.get_forward()
    _press_vector(_stick_toward(fwd) * 0.5)
    await _seconds(2.0)
    _release_all()
    posture.modification_processed.disconnect(_sample_limp)
    _check(_limp_max > 0.5, "Peligro: al caminar cojea al apoyar el pie derecho (máx %.2f)" % _limp_max)
    _check(_limp_min < 0.2, "la cojera sigue los pasos: se alivia con el pie izquierdo (mín %.2f)" % _limp_min)
    _check(_drop_max > 0.015, "la cadera baja al cojear (%.3f m)" % _drop_max)

    Input.action_press(&"aim")
    await _seconds(0.4)
    w = posture.weights()
    _check(w["arms"] < 0.1, "al apuntar suelta el brazo del estómago (%.2f)" % w["arms"])
    Input.action_release(&"aim")

    player.heal(Player.MAX_HEALTH)
    await _seconds(0.8)
    w = posture.weights()
    _check(w["caution"] < 0.05 and w["danger"] < 0.05, "con la salud llena vuelve a la postura normal")


func _sample_limp() -> void:
    var w: Dictionary = posture.weights()
    if player.get_speed() > 0.5:
        _limp_max = maxf(_limp_max, w["limp"])
        _limp_min = minf(_limp_min, w["limp"])
    _drop_max = maxf(_drop_max, (posture._hips_written - posture._hips_base).length() \
            * posture._skeleton.global_transform.basis.get_scale().x)
