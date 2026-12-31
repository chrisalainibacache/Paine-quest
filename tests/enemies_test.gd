extends "res://tests/test_case.gd"
## Prueba (headless) de los infectados: brazos al frente al caminar en todos los modelos y
## modos gráficos, y objetos arrojadizos (botella, piedra, fierro, ladrillo): daño, munición y efectos.
## Uso: godot --headless --path . -s res://tests/enemies_test.gd

const TYPES := ["infected", "infected_pale", "infected_worker", "infected_burnt", "infected_heavy", "infected_fast", "infected_soldier"]


var stage: Node3D


func _run() -> void:
    GameState.new_game()
    stage = Node3D.new()
    root.add_child(stage)
    var previous := GraphicsSettings.is_modern()
    for modern in [true, false]:
        GraphicsSettings.set_modern(modern)
        for type_name: String in TYPES:
            await _arms_forward(type_name, modern)
    GraphicsSettings.set_modern(previous)
    await _throwing("infected_pale", 6)
    await _throwing("infected_worker", 10)
    await _other_floor()
    await _shotgun_spread()
    await _blast_reaction()
    await _ambush()
    await _rise_clumsy()
    await _wounds_cap()
    await _blood_pool()
    await _hurt_state()
    await _no_clip()
    await _clips_and_scream()
    await _gait()
    await _dying()
    await _sitting_dead_rise()
    _safe_rooms()
    await _library_thread()
    await _skull_boss()
    await _boss_encounter()
    _finish()


## Andar de zombi (E2, infected_gait.gd): perfiles, variación por individuo, giro con velocidad constante,
## brazos caídos con arms_down, y que no anime en cinemática ni muerto.
func _gait() -> void:
    var profiles := load("res://actors/enemies/infected_gait_profiles.gd")
    _check(profiles.TABLE.size() == 4, "andar: hay 4 perfiles (%d)" % profiles.TABLE.size())
    var rng := RandomNumberGenerator.new()
    var seen := {}
    var heavy_seen := {}
    var heavy_weights := (load("res://data/enemies/infected_heavy.tres") as EnemyData).gait_weights
    for i in 300:
        rng.seed = i * 7919
        seen[profiles.roll(rng, PackedFloat32Array([1, 1, 1, 1]))] = true
        heavy_seen[profiles.roll(rng, heavy_weights)] = true
    _check(seen.size() == 4, "andar: el sorteo con pesos iguales produce los 4 perfiles (%s)" % [seen.keys()])
    _check(not heavy_seen.has(2) and heavy_seen.has(0), "andar: el pesado nunca sale sonámbulo (gait_weights)")
    # Variación por individuo: semilla = ruta del nodo.
    var walkers: Array[Infected] = []
    for i in 8:
        var one := _spawn_named("infected_pale", "Andar%d" % i)   # la semilla sale de la ruta: el nombre debe estar puesto antes de entrar al árbol
        one.set_physics_process(false)
        walkers.append(one)
    await _frames(2)
    var scales := {}
    var phases := {}
    var kinds := {}
    var inside := true
    for one in walkers:
        scales[snappedf(one._gait.clip_scale, 0.0001)] = true
        phases[snappedf(one._gait.phase, 0.0001)] = true
        kinds[one._gait.profile] = true
        inside = inside and absf(one._gait.clip_scale - 1.0) <= 0.12 + 0.0001
    _check(scales.size() == 8 and phases.size() == 8, "andar: 8 infectados del mismo tipo tienen velocidad de clip y fase distintas (%d, %d)" % [scales.size(), phases.size()])
    _check(kinds.size() >= 2 and inside, "andar: perfiles distintos (%d) y clip dentro de ±12 %%" % kinds.size())
    var old_profile: int = walkers[7]._gait.profile
    var old_phase: float = walkers[7]._gait.phase
    walkers[7].free()
    walkers[7] = _spawn_named("infected_pale", "Andar7")   # misma ruta: mismo andar
    walkers[7].set_physics_process(false)
    _check(walkers[7]._gait.profile == old_profile and is_equal_approx(walkers[7]._gait.phase, old_phase),
        "andar: la semilla es estable (mismo nombre, mismo andar)")
    # Giro con velocidad angular constante (Z2) y pausa.
    var turner := walkers[0]
    var rate := deg_to_rad(turner.data.turn_deg_per_s)
    var yaw := 0.0
    var time := 0.0
    var step_max := 0.0
    while absf(angle_difference(yaw, PI)) > 0.02 and time < 5.0:
        var before := yaw
        yaw = turner._gait.turn(yaw, PI, 1.0 / 60.0, rate, turner.data.turn_speed)
        step_max = maxf(step_max, absf(angle_difference(before, yaw)))
        time += 1.0 / 60.0
    _check(step_max <= rate / 60.0 + 0.0001, "andar: el giro no pasa del máximo por cuadro (%.2f°)" % rad_to_deg(step_max))
    _check(time >= 1.1 and time < 2.5, "andar: 180° a %.0f°/s tardan %.2f s (≥ 1,1 s)" % [turner.data.turn_deg_per_s, time])
    turner._gait.on_state(Infected.State.CHASE)
    yaw = 0.0
    time = 0.0
    var waited := 0.0
    var stood := false
    while absf(angle_difference(yaw, PI)) > 0.02 and time < 5.0:
        var before := yaw
        yaw = turner._gait.turn(yaw, PI, 1.0 / 60.0, rate, turner.data.turn_speed, true)
        if yaw == before and absf(angle_difference(yaw, PI)) > 0.5:
            waited += 1.0 / 60.0
            stood = stood or turner._gait.standing_turn()
        time += 1.0 / 60.0
    _check(waited >= 0.19 and waited <= 0.52, "andar: pausa de %.2f s antes de un giro grande (0,2–0,5 s)" % waited)
    _check(stood and not turner._gait.standing_turn(), "andar: durante la pausa y el giro grande no avanza; al terminar sí")
    var small: float = turner._gait.turn(0.0, deg_to_rad(40.0), 1.0 / 60.0, rate, turner.data.turn_speed, true)
    _check(small > 0.0, "andar: un giro de 40° no hace pausa")
    var rates := {}
    for type_name in ["infected", "infected_fast", "infected_heavy", "skull"]:
        rates[type_name] = (load("res://data/enemies/%s.tres" % type_name) as EnemyData).turn_deg_per_s
    _check(rates == {"infected": 150.0, "infected_fast": 300.0, "infected_heavy": 90.0, "skull": 120.0}, "andar: velocidades angulares por tipo (%s)" % [rates])
    # El giro del infectado (_face) respeta el máximo por cuadro.
    var facer := walkers[1]
    facer.model.rotation.y = 0.0
    var worst := 0.0
    for i in 20:
        var before := facer.model.rotation.y
        facer._face(Vector3(0, 0, -1), 1.0 / 60.0)
        worst = maxf(worst, absf(angle_difference(before, facer.model.rotation.y)))
    _check(worst <= deg_to_rad(facer.data.turn_deg_per_s) / 60.0 + 0.0001 and worst > 0.0, "andar: _face gira %.2f°/cuadro como máximo" % rad_to_deg(worst))
    # Andares capturados: a cada uno le toca uno, con los pies a la velocidad del cuerpo; con un tiro en la pierna, cojea.
    var ways := {}
    for who: Infected in walkers:
        who._enter(Infected.State.CHASE)
        ways[who._anim.current_animation.trim_prefix("z/")] = true
        var covers: float = who._clips.pace(who._walk_clip()) * who._hip_height * who._anim.speed_scale
        _check(who._walk_clip() in who._gait.WALKS and absf(covers - who._walk_speed() * who._gait.clip_scale) < 0.02,
            "andar: %s cubre %.2f m/s y el cuerpo avanza %.2f" % [who._walk_clip(), covers, who._walk_speed() * who._gait.clip_scale])
    _check(ways.size() >= 2, "andar: no caminan todos igual (%s)" % [ways.keys()])
    var arm := walkers[2]
    arm.model.rotation.y = 0.0
    arm._gait.walk = "Walk_Zombie"
    arm._enter(Infected.State.CHASE)
    arm.health = 99
    arm._hurt.on_hit(arm, arm.global_position + Vector3(0, 0.3, 0))
    arm._apply_clip_speed()
    _check(arm._anim.current_animation in ["z/Walk_HurtLeg", "z/Walk_Wounded"], "andar: con un tiro en la pierna cojea (%s)" % arm._anim.current_animation)
    # No anima congelado en una cinemática, ni muerto, ni tirado.
    var frozen := walkers[4]
    frozen._enter(Infected.State.CHASE)
    var frozen_skeleton := frozen._find_model_skeleton(frozen.model)
    var head := frozen_skeleton.find_bone("Head")
    var rest_head := frozen_skeleton.get_bone_pose_rotation(head)
    var w_before: float = frozen._gait._w[0]
    frozen.process_mode = Node.PROCESS_MODE_DISABLED
    frozen._gait._process_modification_with_delta(1.0)
    _check(frozen._gait._w[0] == w_before and frozen_skeleton.get_bone_pose_rotation(head) == rest_head, "andar: congelado en una cinemática no se anima")
    frozen.process_mode = Node.PROCESS_MODE_INHERIT
    frozen._gait._process_modification_with_delta(1.0)
    _check(frozen._gait._w[0] > 0.45 and frozen_skeleton.get_bone_pose_rotation(head) != rest_head, "andar: en CHASE sí se anima")
    frozen._enter(Infected.State.DEAD)
    _check(not frozen._gait.active and frozen._gait._w[0] == 0.0, "andar: muerto no usa el modificador")
    _check(frozen_skeleton.get_bone_pose_rotation(head) == rest_head, "andar: al morir la cabeza vuelve a la pose del clip")
    var lying := walkers[5]
    lying._enter(Infected.State.CHASE)
    lying._gait._process_modification_with_delta(1.0)
    lying._enter(Infected.State.LYING)
    _check(not lying._gait.active, "andar: tirado no usa el modificador")
    # Costo: 6 infectados animados (µs por infectado y por cuadro).
    for one in walkers:
        one._enter(Infected.State.CHASE)
        one._gait.set_active(true)
    var start := Time.get_ticks_usec()
    for i in 200:
        for one in walkers.slice(0, 6):
            if one._gait.active:
                one._gait._process_modification_with_delta(1.0 / 60.0)
    var micros := float(Time.get_ticks_usec() - start) / (200.0 * 6.0)
    print("  costo del modificador de andar: %.1f µs por infectado y cuadro (cuenta como info)" % micros)
    _check(micros < 100.0, "andar: costo < 0,1 ms por infectado (%.1f µs)" % micros)
    for one in walkers:
        one.queue_free()
    await _frames(1)


## Altura (m, sobre los pies) de la mano izquierda tras aplicar el modificador de andar al máximo.
func _hand_height(body: Infected, skeleton: Skeleton3D) -> float:
    body._gait._w.fill(0.0)
    body._gait._process_modification_with_delta(1.0)
    skeleton.force_update_all_bone_transforms()
    var hand := skeleton.get_bone_global_pose(skeleton.find_bone("LeftHand")).origin
    return (body.model.global_transform * (skeleton.transform * hand)).y - body.global_position.y


## Altura (m, sobre los pies del cuerpo) del pie o dedo más bajo a lo largo del clip.
func _lowest_foot(body: Infected, clip: String) -> float:
    var skeleton: Skeleton3D = body.model.find_children("*", "Skeleton3D", true, false)[0]
    var length := body._anim.get_animation("z/" + clip).length
    var lowest := INF
    for i in 9:
        body._anim.play("z/" + clip)
        body._anim.seek(length * i / 8.0, true)
        body._anim.pause()
        skeleton.force_update_all_bone_transforms()
        for foot in ["LeftFoot", "RightFoot", "LeftToes", "RightToes"]:
            var bone := skeleton.find_bone(foot)
            if bone >= 0:
                lowest = minf(lowest, (skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin).y - body.global_position.y)
    return lowest


## Clips propios de zombi (Z4): respaldo cuando falta el clip, clips presentes en todos los modelos y grito de una sola vez.
func _clips_and_scream() -> void:
    var clips_script := load("res://actors/enemies/infected_clips.gd")
    # Respaldo: una biblioteca sin los clips nuevos devuelve los de antes.
    var bare := AnimationPlayer.new()
    var library := AnimationLibrary.new()
    for clip in ["Zombie_Walk_Fwd", "Zombie_Idle", "Zombie_Scratch", "Death01"]:
        library.add_animation(clip, Animation.new())
    bare.add_animation_library(&"z", library)
    var clips = clips_script.new().setup(bare)
    _check(clips.clip_for("run") == "Zombie_Walk_Fwd" and clips.clip_for("scream") == "Zombie_Idle"
        and clips.clip_for("bite") == "Zombie_Scratch" and clips.clip_for("death_b") == "Death01",
        "clips: sin los clips nuevos, clip_for devuelve el respaldo")
    _check(not clips.can_scream(), "clips: sin clip de grito no hay grito")
    _check(clips.attack_clip(0.9) == "Zombie_Scratch" and clips.body_hit_clip("Hit_Chest", 0.1) == "Hit_Chest",
        "clips: sin zarpazo ni golpe de vinish, ataque y reacción usan los de antes")
    library.add_animation("Walk_Hurry", Animation.new())
    library.add_animation("Fall_Back", Animation.new())
    _check(clips.clip_for("run") == "Walk_Hurry" and clips.clip_for("death_b") == "Fall_Back",
        "clips: con el clip presente, clip_for devuelve el pedido")
    _check(clips.death_clip(0.1) == "Fall_Back" and clips.death_clip(0.9) == "Death01", "clips: la muerte se sortea entre dos variantes")
    library.add_animation("Zombie_Bite", Animation.new())
    library.add_animation("Zombie_Attack", Animation.new())
    library.add_animation("Zombie_Hit", Animation.new())
    _check(clips.attack_clip(0.1) == "Zombie_Bite" and clips.attack_clip(0.9) == "Zombie_Attack",
        "clips: el ataque se sortea entre mordida y zarpazo")
    _check(clips.body_hit_clip("Hit_Chest", 0.1) == "Zombie_Hit" and clips.body_hit_clip("Hit_Chest", 0.9) == "Hit_Chest"
        and clips.body_hit_clip("Hit_Head", 0.1) == "Hit_Head" and clips.body_hit_clip("Hit_Knockback", 0.1) == "Hit_Knockback",
        "clips: el tiro al cuerpo alterna Hit_Chest y Zombie_Hit; cabeza y empujón no cambian")
    bare.free()
    # Todos los modelos traen los cuatro clips y las poses de la cadera quedan a su altura.
    var previous := GraphicsSettings.is_modern()
    for modern in [true, false]:
        GraphicsSettings.set_modern(modern)
        for type_name: String in TYPES:
            var sample := _spawn(type_name)
            await _frames(1)
            var all_present := true
            for action in ["run", "scream", "bite", "idle", "fall", "attack_alt", "hit_body"]:
                all_present = all_present and sample._clips.has_wanted(action)
            _check(all_present, "clips: %s (%s) trae carrera, grito, mordida, espera, caída, zarpazo y golpe" % [type_name, "moderno" if modern else "retro"])
            sample.queue_free()
    GraphicsSettings.set_modern(previous)
    # Los clips vinish pisan el suelo igual que Zombie_Idle en todos los modelos (antes el brute quedaba ~25 cm en el aire).
    for type_name in ["infected_laborer", "infected_office", "infected"]:
        var grounded := _spawn(type_name)
        await _frames(1)
        grounded.set_physics_process(false)
        var idle_floor := _lowest_foot(grounded, "Zombie_Idle")
        for clip in ["Zombie_Scream", "Zombie_Attack", "Zombie_Hit", "Zombie_Bite"]:
            var gap := _lowest_foot(grounded, clip) - idle_floor
            _check(absf(gap) < 0.06, "clips: %s pisa el suelo con %s (%.2f m respecto de Idle)" % [type_name, clip, gap])
        grounded.queue_free()
    # El rápido se apura en su ráfaga, sin parecer cámara rápida (dev-46: «corren como si fueran Usain Bolt»).
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(40, 1, 60)
    ground_shape.shape = ground_box
    ground_shape.position = ORIGIN + Vector3(0, -0.5, 400)
    ground.add_child(ground_shape)
    stage.add_child(ground)
    var victim := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(victim)
    victim.global_position = ORIGIN + Vector3(0, 0.05, 405)
    var fast := _spawn("infected_fast")
    fast.global_position = ORIGIN + Vector3(0, 0.05, 396)
    await _frames(2)
    fast._enter(Infected.State.CHASE)
    fast._sprinting = true
    fast._play_gait(0.0)
    _check(fast._anim.current_animation == "z/Walk_Hurry", "rápido: en la ráfaga se apura (clip %s)" % fast._anim.current_animation)
    _check(fast._anim.speed_scale > 1.0 and fast._anim.speed_scale <= fast._clips.STEP_SCALE_MAX + 0.001 and fast.data.sprint_speed < Player.JOG_SPEED * 0.6, "rápido: velocidad del clip de carrera acotada (%.2f)" % fast._anim.speed_scale)
    fast._sprinting = false
    fast._play_gait(0.0)
    _check(fast._anim.current_animation == "z/Walk_Zombie", "rápido: en la pausa vuelve a caminar")
    fast.queue_free()
    # Grito: una sola vez, sin moverse ni dañar, y no durante una cinemática.
    var zombie := _spawn("infected")
    zombie.global_position = ORIGIN + Vector3(0, 0.05, 398)
    zombie.process_mode = Node.PROCESS_MODE_DISABLED   # congelado como en CinematicGuard
    await _frames(2)
    var health_before := victim.health
    await _seconds(0.4)
    _check(zombie.state == Infected.State.IDLE and not zombie._clips.screamed, "grito: congelado en una cinemática no grita")
    zombie.process_mode = Node.PROCESS_MODE_INHERIT
    await _seconds(0.3)
    _check(zombie.state == Infected.State.SCREAM and zombie._clips.screamed, "grito: al descubrir a Isabella pasa por SCREAM (estado %d)" % zombie.state)
    var start := zombie.global_position
    await _seconds(0.5)
    _check(zombie.global_position.distance_to(start) < 0.05 and victim.health == health_before,
        "grito: gritando no se mueve ni hace daño")
    await _seconds(0.9)
    _check(zombie.state in [Infected.State.CHASE, Infected.State.ATTACK], "grito: al terminar persigue (estado %d)" % zombie.state)
    zombie._enter(Infected.State.IDLE)
    var screamed_again := false
    for i in 12:
        await _frames(5)
        screamed_again = screamed_again or zombie.state == Infected.State.SCREAM
    _check(not screamed_again, "grito: una sola vez por infectado")
    zombie.queue_free()
    victim.queue_free()
    ground.queue_free()


func _spawn_named(type_name: String, node_name: String) -> Infected:
    var infected := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    infected.name = node_name
    infected.data = load("res://data/enemies/%s.tres" % type_name)
    stage.add_child(infected)
    return infected


func _spawn(type_name: String) -> Infected:
    var infected := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    infected.data = load("res://data/enemies/%s.tres" % type_name)
    stage.add_child(infected)
    return infected


## Emboscada en vivo (appear_flag) y apagado de procesos con requires_flag (L3).
func _ambush() -> void:
    GameState.flags.erase("test:ambush")
    var scene := load("res://actors/enemies/infected.tscn") as PackedScene
    # Un blanco vivo: sin él, el infectado en persecución vuelve a IDLE.
    var victim := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(victim)
    victim.global_position = Vector3(8.0, 0.05, 0.0)
    var ambusher := scene.instantiate() as Infected
    ambusher.appear_flag = "test:ambush"
    stage.add_child(ambusher)
    await _frames(3)
    _check(not ambusher.visible and ambusher.collision_layer == 0 and ambusher.collision_mask == 0,
        "emboscada: sin la bandera está oculto y sin colisión")
    _check(not ambusher.is_physics_processing() and not ambusher.is_in_group("enemies"),
        "emboscada: sin la bandera no tiene procesos ni cuenta como enemigo")
    GameState.set_flag("test:ambush")
    await _seconds(0.6)
    _check(ambusher.visible and ambusher.collision_layer == 8 and ambusher.is_in_group("enemies"),
        "emboscada: con la bandera aparece, con colisión y como enemigo")
    _check(ambusher.state == Infected.State.CHASE and ambusher.is_physics_processing(),
        "emboscada: aparece en persecución")
    ambusher.queue_free()
    # Una sala cargada con la bandera ya puesta: persigue desde el primer cuadro.
    var late := scene.instantiate() as Infected
    late.appear_flag = "test:ambush"
    stage.add_child(late)
    await _frames(2)
    _check(late.visible and late.state == Infected.State.CHASE, "emboscada: con la bandera ya puesta empieza persiguiendo")
    late.queue_free()
    victim.queue_free()
    GameState.flags.erase("test:ambush")
    # requires_flag ausente: se borra sin dejar correr su física (antes daba SCRIPT ERROR).
    var absent := scene.instantiate() as Infected
    absent.requires_flag = "test:never"
    stage.add_child(absent)
    await _frames(3)
    _check(not is_instance_valid(absent) or absent.is_queued_for_deletion(), "requires_flag ausente: el infectado se borra")


## Al caminar, el brazo y el antebrazo apuntan hacia delante (+Z del modelo), no hacia atrás.
## El hilo que arma las animaciones al abrir el juego solo hace cuentas: los modelos los instancia y los libera el hilo principal. Instanciar la
## misma escena en dos hilos a la vez (reabrir la app en una sala con infectados) puede cerrar el juego.
func _library_thread() -> void:
    var library := load("res://actors/enemies/infected_library.gd")
    library._cache = {}
    library._task = -1
    var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
    library.precache_async()
    _check(library._waiting.size() >= 10, "los modelos se instancian antes de partir el hilo (%d)" % library._waiting.size())
    _check(library._waiting.all(func(entry: Array) -> bool: return entry[1] is Node3D), "el hilo recibe modelos, no escenas")
    var model := (load("res://assets/characters/infected/vinish/zombie_woman.glb") as PackedScene).instantiate() as Node3D
    var mine: AnimationLibrary = library.get_for(model, library._find_skeleton(model))   # el principal pide una mientras el hilo trabaja
    _check(mine != null and mine.has_animation("Zombie_Throw"), "la sala recibe su biblioteca aunque el hilo no haya terminado")
    for i in 60 * 30:
        await process_frame
        if library._waiting.is_empty():
            break
    _check(library.get_for(model, library._find_skeleton(model)) == mine, "queda una sola biblioteca por modelo")
    model.free()
    await _frames(2)
    _check(library._waiting.is_empty() and Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= nodes, "al terminar, los modelos del hilo se liberan")


func _arms_forward(type_name: String, modern: bool) -> void:
    var infected := _spawn(type_name)
    infected.set_physics_process(false)
    infected.model.rotation.y = 0.0
    infected._play("Zombie_Walk_Fwd", 0.0)
    var label := "%s (%s)" % [type_name, "moderno" if modern else "retro"]
    var skeleton := infected._find_model_skeleton(infected.model)
    var worst := 1.0
    for t in [0.0, 0.3, 0.6, 0.9, 1.2]:
        infected._anim.seek(t, true)
        skeleton.force_update_all_bone_transforms()
        for side in ["Left", "Right"]:
            var upper := skeleton.find_bone(side + "UpperArm")
            var lower := skeleton.find_bone(side + "LowerArm")
            var hand := skeleton.find_bone(side + "Hand")
            var basis := infected.model.global_transform.basis * skeleton.transform.basis
            var arm: Vector3 = basis * (skeleton.get_bone_global_pose(lower).origin - skeleton.get_bone_global_pose(upper).origin).normalized()
            var forearm: Vector3 = basis * (skeleton.get_bone_global_pose(hand).origin - skeleton.get_bone_global_pose(lower).origin).normalized()
            worst = minf(worst, minf(arm.z, forearm.z))
    _check(worst > 0.2, "%s: los brazos van al frente al caminar (peor z = %.2f)" % [label, worst])
    infected.queue_free()
    await _frames(1)


## El infectado lanza su objeto: el daño llega a Isabella una sola vez, gasta munición y suena.
func _throwing(type_name: String, damage: int) -> void:
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(player)
    player.global_position = Vector3(0, 0.05, -2.5)
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(30, 1, 30)
    shape.shape = box
    shape.position = Vector3(0, -0.5, 0)
    ground.add_child(shape)
    stage.add_child(ground)
    var infected := _spawn(type_name)
    infected.global_position = Vector3(0, 0.05, 2.5)
    infected.model.rotation.y = PI
    await _frames(2)
    _check(infected._thrower != null and infected._thrower.ammo > 0, "%s: trae un objeto para lanzar" % type_name)
    var ammo_before: int = infected._thrower.ammo
    var health_before := player.health
    var kind: String = infected._thrower.kind
    var sound: String = load("res://actors/enemies/thrown_object.gd").KINDS[kind]["break_sound"]
    Sfx.reset_play_counts()
    infected._thrower._cooldown = 0.0
    for i in 90:
        await _frames(3)
        if player.health < health_before:
            break
    _check(player.health == health_before - damage, "%s: el %s le hace %d de daño a Isabella (vida %d)" % [type_name, kind, damage, player.health])
    _check(infected._thrower.ammo == ammo_before - 1, "%s: lanzar gasta munición" % type_name)
    _check(Sfx.play_count(sound) >= 1 and Sfx.play_count("thrown_hit") >= 1, "%s: suena el impacto (%s)" % [type_name, sound])
    # Sin visión/distancia correcta no lanza: de cerca ataca en vez de lanzar.
    _check(not infected._thrower.wants_throw(1.0), "%s: de cerca no lanza" % type_name)
    infected.queue_free()
    player.queue_free()
    ground.queue_free()
    await _frames(2)


## Toda sala con máquina de escribir es segura: ningún infectado vivo (los cadáveres de decorado sí valen).
func _safe_rooms() -> void:
    var safe := 0
    for dir in ["station", "tracks", "buin", "maestranza", "centro_nos"]:
        for file in DirAccess.get_files_at("res://levels/%s/" % dir):
            if not file.ends_with(".tscn"):
                continue
            var room := (load("res://levels/%s/%s" % [dir, file]) as PackedScene).instantiate()
            var has_typewriter := false
            for node in room.find_children("*", "Node3D", true, false):
                var script: Script = node.get_script()
                if script != null and script.resource_path.ends_with("typewriter.gd"):
                    has_typewriter = true
            if has_typewriter:
                safe += 1
                var alive := 0
                for enemy in room.find_children("*", "Infected", true, false):
                    if (enemy as Infected).start_state != "corpse":
                        alive += 1
                _check(alive == 0, "%s: sala con máquina de escribir sin infectados vivos (%d)" % [file, alive])
            room.free()
    _check(safe >= 10, "se revisaron %d salas seguras" % safe)


## Un infectado no puede morder a Isabella si ella está en otro piso (pasarela a 2 m): se queda abajo; en el mismo piso sí muerde.
## La escopeta alcanza a los infectados agrupados dentro del cono, no a los que están de lado ni lejos.
func _shotgun_spread() -> void:
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(player)
    player.global_position = Vector3(8, 0.05, 0)
    var gun := load("res://data/weapons/shotgun.tres") as WeaponData
    _check(gun.spread_degrees > 0.0, "la escopeta tiene dispersión en cono")
    var pistol := load("res://data/weapons/pistol.tres") as WeaponData
    _check(pistol.spread_degrees == 0.0, "la pistola no tiene dispersión")
    var main_target := _spawn("infected_worker")
    main_target.global_position = Vector3(8, 0.05, 4.0)
    var beside := _spawn("infected_worker")
    beside.global_position = Vector3(9.0, 0.05, 4.2)
    var side := _spawn("infected_worker")
    side.global_position = Vector3(14.0, 0.05, 1.0)
    for e: Infected in [main_target, beside, side]:
        e.set_physics_process(false)
    await _frames(2)
    player.combat.target = main_target
    var origin := player.global_position + Vector3.UP * 1.35
    var hp_beside := beside.health
    var hp_side := side.health
    player.combat._spread_hit(origin, main_target.get_aim_point(), gun)
    _check(beside.health < hp_beside, "el perdigón alcanza al infectado agrupado junto al blanco")
    _check(side.health == hp_side, "no alcanza al que está de lado, fuera del cono")
    for e: Node in [main_target, beside, side, player]:
        e.queue_free()
    await _frames(2)


## Z7: tres infectados en abanico reciben la misma descarga y reaccionan distinto (dirección, clip, retraso); el que está a menos de
## 3 m con 4 perdigones o más cae y se levanta torpe; los de ráfaga solo trastabillan cada 3 impactos.
func _blast_reaction() -> void:
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(player)
    player.global_position = Vector3(30, 0.05, 0)
    var gun := load("res://data/weapons/shotgun.tres") as WeaponData
    _check(gun.pellets > 1, "la escopeta dispara varios perdigones (%d)" % gun.pellets)
    _check(gun.pellets_at(2.0, 0.0) >= 4 and gun.pellets_at(2.0, 0.0) > gun.pellets_at(8.0, 15.0), "más perdigones de cerca y al centro del cono")
    _check(load("res://data/weapons/pistol.tres").pellets_at(2.0, 0.0) == 1, "una bala simple es 1 perdigón")
    seed(11)
    var fan: Array[Infected] = []
    var origin := player.global_position + Vector3.UP * 1.35
    for spec: Array in [[-14.0, 2.2], [0.0, 3.4], [14.0, 4.6]]:
        var inf := _spawn("infected_worker")
        inf.global_position = player.global_position + Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(spec[0])) * float(spec[1])
        inf.health = 100
        fan.append(inf)
    await _frames(3)
    for inf: Infected in fan:
        inf.target = player
        inf._enter(Infected.State.CHASE)
    player.combat.target = fan[1]
    var mid_distance := origin.distance_to(fan[1].get_aim_point())
    fan[1].take_hit(gun.damage_at(mid_distance), origin, fan[1].get_aim_point(), gun.stagger_chance, gun.pellets_at(mid_distance, 0.0))
    player.combat._spread_hit(origin, fan[1].get_aim_point(), gun)
    await _seconds(0.2)
    var directions: Array[Vector3] = []
    var clips := {}
    var falls := 0
    for inf: Infected in fan:
        _check(not inf.last_blast.is_empty(), "%s: reaccionó a la descarga" % inf.name)
        if inf.last_blast.is_empty():
            continue
        directions.append(inf.last_blast.direction)
        clips[inf.last_blast.clip] = true
        falls += 1 if inf.last_blast.fall else 0
        _check(inf.last_blast.delay <= 0.08 and absf(inf.last_blast.clip_scale - 1.0) <= 0.15, "%s: retraso y velocidad de clip dentro de rango" % inf.name)
    var widest := 0.0
    for i in directions.size():
        for j in range(i + 1, directions.size()):
            widest = maxf(widest, rad_to_deg(directions[i].angle_to(directions[j])))
    _check(widest > 5.0, "las direcciones de golpe no son todas iguales (máx. %.1f° entre dos)" % widest)
    _check(clips.size() >= 2 or falls == 1, "los clips o la caída no son todos iguales (%s, caen %d)" % [clips.keys(), falls])
    _check(fan[0].last_blast.get("fall", false) and not fan[1].last_blast.get("fall", true) and not fan[2].last_blast.get("fall", true),
        "solo cae el que está a menos de 3 m con 4 perdigones o más")
    # El derribado pasa por STAGGER -> LYING -> RISING y vuelve a perseguir; los otros solo trastabillan.
    var states_seen := {}
    var waited := 0.0
    var stood := false
    while waited < 9.0 and fan[0].state != Infected.State.CHASE:
        states_seen[fan[0].state] = true
        await _seconds(0.1)
        waited += 0.1
    states_seen[fan[0].state] = true
    _check(states_seen.has(Infected.State.LYING) and states_seen.has(Infected.State.RISING) and fan[0].state == Infected.State.CHASE,
        "el derribado pasa por LYING y RISING y vuelve a CHASE (%.1f s)" % waited)
    _check(not fan[1].state == Infected.State.LYING and not fan[2].state == Infected.State.LYING, "los lejanos no caen al suelo")
    # Ráfaga: micro-stagger cada 3 impactos.
    var rifle := _spawn("infected_worker")
    rifle.global_position = player.global_position + Vector3(0, 0, 6)
    rifle.health = 100
    await _frames(2)
    rifle.target = player
    rifle._enter(Infected.State.CHASE)
    var staggered_at := []
    for i in range(1, 7):
        rifle.take_hit(1, origin, rifle.global_position + Vector3(0, 1.0, 0), 0.0, 1, true)
        if rifle.state == Infected.State.STAGGER:
            staggered_at.append(i)
            rifle._enter(Infected.State.CHASE)
    _check(staggered_at == [3, 6], "ráfaga: trastabilla cada 3 impactos (%s)" % [staggered_at])
    for node: Node in fan + [rifle, player]:
        node.queue_free()
    await _frames(2)


func _other_floor() -> void:
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(30, 1, 30)
    shape.shape = box
    shape.position = Vector3(0, -0.5, 0)
    ground.add_child(shape)
    stage.add_child(ground)
    var deck := StaticBody3D.new()
    deck.collision_layer = 1
    var deck_shape := CollisionShape3D.new()
    var deck_box := BoxShape3D.new()
    deck_box.size = Vector3(3, 0.2, 3)
    deck_shape.shape = deck_box
    deck_shape.position = Vector3(0, 2.0, 0)
    deck.add_child(deck_shape)
    stage.add_child(deck)
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(player)
    player.global_position = Vector3(0, 2.2, 0)
    var infected := _spawn("infected")
    infected.global_position = Vector3(0, 0.05, 1.4)
    await _frames(2)
    var health_before := player.health
    infected._enter(Infected.State.CHASE)
    for i in 60:
        await _frames(3)
    _check(player.health == health_before, "infectado abajo no muerde a Isabella en la pasarela (vida %d)" % player.health)
    deck.queue_free()
    await _frames(30)
    player.global_position = Vector3(0, 0.05, 0.0)
    infected.global_position = Vector3(0, 0.05, 1.2)
    infected._enter(Infected.State.CHASE)
    for i in 60:
        await _frames(3)
        if player.health < health_before:
            break
    _check(player.health < health_before, "en el mismo piso el infectado sí muerde (vida %d)" % player.health)
    infected.queue_free()
    player.queue_free()
    ground.queue_free()
    await _frames(2)


## Skull (jefe del capítulo 4): más alto que un humano, embiste, y si choca con una pared queda aturdido (doble daño).
func _skull_boss() -> void:
    GraphicsSettings.set_modern(true)
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(40, 1, 40)
    shape.shape = box
    shape.position = Vector3(0, -0.5, 0)
    ground.add_child(shape)
    stage.add_child(ground)
    var wall := StaticBody3D.new()
    wall.collision_layer = 1
    var wall_shape := CollisionShape3D.new()
    var wall_box := BoxShape3D.new()
    wall_box.size = Vector3(10, 4, 1)
    wall_shape.shape = wall_box
    wall.add_child(wall_shape)
    wall.position = Vector3(0, 2, 6)
    stage.add_child(wall)
    var skull := _spawn("skull")
    skull.global_position = Vector3(0, 0.05, 0)
    skull.model.rotation.y = 0.0
    await _frames(3)
    _check(skull.health == 120 and skull._charger != null, "Skull: jefe con 120 de vida y embestida")
    var top := 0.0
    for mesh_instance: MeshInstance3D in skull.model.find_children("*", "MeshInstance3D", true, false):
        top = maxf(top, (mesh_instance.global_transform * mesh_instance.get_aabb()).end.y)
    _check(top > 2.1, "Skull: mide más de 2,1 m (%.2f)" % top)
    # Embiste contra la pared (sin Isabella en medio): queda aturdido.
    skull.target = null
    skull._charger.direction = Vector3.BACK
    skull._enter(Infected.State.CHARGE)
    skull._charger.direction = Vector3.BACK
    for i in 200:
        await _frames(2)
        if skull.state == Infected.State.STAGGER:
            break
    _check(skull.state == Infected.State.STAGGER and skull._stun_extra > 0.0, "Skull: al chocar con la pared queda aturdido")
    var before := skull.health
    skull.take_hit(1, Vector3(0, 1, -3), Vector3(0, 1.5, 0), 0.0)
    _check(before - skull.health == 2, "Skull: aturdido recibe doble daño (%d)" % (before - skull.health))
    skull.queue_free()
    wall.queue_free()
    ground.queue_free()
    await _frames(2)


## Arena del jefe: al acercarse Isabella aparece Skull con su barra; al caer se anota la bandera.
func _boss_encounter() -> void:
    GameState.new_game()
    var room := (load("res://levels/test/skull_arena.tscn") as PackedScene).instantiate()
    stage.add_child(room)
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    room.add_child(player)
    player.global_position = Vector3(-9.0, 0.05, 0.0)
    await _frames(10)
    var encounter := room.get_node("BossEncounter")
    _check(encounter.boss == null, "arena: el jefe no aparece con Isabella lejos")
    player.global_position = Vector3(0.0, 0.05, 0.0)
    for i in 30:
        await _frames(2)
        if encounter.boss != null:
            break
    _check(encounter.boss != null and encounter._bar != null, "arena: al acercarse aparece el jefe con su barra de vida")
    if encounter.boss != null:
        encounter.boss.take_hit(9999, Vector3.ZERO, Vector3(8, 1.5, 0), 0.0)
        await _frames(4)
        _check(GameState.has_flag("boss:skull:dead"), "arena: al caer el jefe se anota la bandera")
    GameState.flags.erase("boss:skull:dead")
    room.queue_free()
    await _frames(2)


## Lejos del resto de las pruebas (que dejan muros y suelos en la escena).
const ORIGIN := Vector3(500, 0, 0)


## Z10: levantada torpe. Tirado entre 0,4 y 1 s y luego se para como una persona (captura): con el cuerpo siempre apoyado y sin que los pies
## patinen. Se puede volver a botar en los primeros 2/3. Muerto en el suelo, ahí se queda.
func _rise_clumsy() -> void:
    GameState.new_game()
    for old: Node in stage.get_children():
        old.queue_free()   # restos de pruebas anteriores (muros, suelos, jugadores): arena limpia
    await _frames(2)
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(40, 1, 40)
    ground_shape.shape = ground_box
    ground_shape.position = Vector3(ORIGIN.x, -0.5, 0)
    ground.add_child(ground_shape)
    stage.add_child(ground)
    var victim := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(victim)
    victim.global_position = ORIGIN + Vector3(12.0, 0.05, 0.0)   # lejos: no lo despierta, solo le da un blanco
    var zombie := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    zombie.start_state = "lying"
    stage.add_child(zombie)
    zombie.global_position = ORIGIN + Vector3(0, 0.05, 0)
    zombie.health = 99
    await _frames(3)
    _check(zombie.state == Infected.State.LYING, "levantada: empieza tirado")
    zombie.take_hit(1, Vector3(0, 1, 4), Vector3(0, 0.3, 0), 0.0)
    _check(zombie.state == Infected.State.RISING, "levantada: el disparo lo hace empezar a levantarse")
    var rise: Node = zombie._rise
    _check(rise.delay >= 0.4 and rise.delay <= 1.0, "levantada: queda tirado entre 0,4 y 1 s (%.2f)" % rise.delay)
    var total: float = rise.total_time()
    _check(total - rise.delay > 3.0 and total - rise.delay < 4.5, "levantada: pararse toma entre 3 y 4,5 s (%.2f)" % (total - rise.delay))
    var bones := zombie._find_model_skeleton(zombie.model)
    var height := func(bone: String) -> float: return (bones.global_transform * bones.get_bone_global_pose(bones.find_bone(bone))).origin.y - zombie.global_position.y
    _check(height.call("Head") < 0.35 and height.call("Hips") < 0.25, "levantada: tendido, la cabeza y la cadera van en el suelo (%.2f y %.2f m)" % [height.call("Head"), height.call("Hips")])
    var last_time := 0.0
    var hanging := 0.0
    var slid := 0.0
    var foot_before := Vector3.INF
    for i in 900:
        await _frames(1)
        if zombie.state != Infected.State.RISING:
            break
        last_time = zombie._state_time
        # Sentado en el aire: la cadera ya subió y ni los pies ni las manos están bajo ella.
        var hips: float = height.call("Hips")
        var lowest := 9.0
        for bone in ["LeftFoot", "RightFoot", "LeftHand", "RightHand"]:
            lowest = minf(lowest, height.call(bone))
        if hips > 0.25:
            hanging = maxf(hanging, lowest)
        if hips > 0.5:   # ya va sobre sus pies: el más bajo no se mueve del sitio
            var low := "LeftFoot" if height.call("LeftFoot") < height.call("RightFoot") else "RightFoot"
            var foot: Vector3 = (bones.global_transform * bones.get_bone_global_pose(bones.find_bone(low))).origin
            if foot_before != Vector3.INF and foot.distance_to(foot_before) < 0.2:
                slid += Vector2(foot.x - foot_before.x, foot.z - foot_before.z).length()
            foot_before = foot
    _check(hanging < 0.2, "levantada: siempre hay un pie o una mano en el suelo (%.2f m)" % hanging)
    _check(slid < 0.35, "levantada: los pies no patinan (%.2f m)" % slid)
    _check(zombie.state == Infected.State.CHASE and last_time >= 3.2,
        "levantada: del disparo a CHASE pasan >= 3,2 s (%.2f)" % last_time)
    # Un golpe fuerte sin caída no lo deja tendido (después se paraba girando sobre los talones), y con caída termina en el suelo.
    zombie._stagger_anim = "Hit_Knockback"
    zombie._fall_after = false
    zombie._enter(Infected.State.STAGGER)
    _check(zombie._anim.current_animation == "z/Zombie_Hit", "golpe: sin caída, tambalea de pie (%s)" % zombie._anim.current_animation)
    zombie._stagger_anim = "Hit_Knockback"
    zombie._fall_after = true
    zombie._enter(Infected.State.STAGGER)
    _check(zombie._anim.current_animation == "z/Fall_Back", "golpe: con caída, cae de espaldas (%s)" % zombie._anim.current_animation)
    for i in 300:
        await _frames(1)
        if zombie.state == Infected.State.LYING:
            break
    # Morir tendido: el cadáver no se para para volver a caer (dev-46: «cuando mueren se levantan como si levitaran»).
    await _frames(5)
    zombie._die()
    var highest := 0.0
    for i in 90:
        await _frames(1)
        highest = maxf(highest, height.call("Head"))
    _check(zombie.state == Infected.State.DEAD and highest < 0.45, "muerte: tendido, ahí se queda (la cabeza sube a %.2f m)" % highest)
    GameState.flags.erase(zombie._dead_flag())   # los siguientes se llaman igual
    zombie.queue_free()
    # Un disparo durante los primeros 2/3 lo vuelve a botar; ya parado del todo, no.
    var second := _spawn("infected")
    second.health = 99
    second.global_position = ORIGIN + Vector3(3, 0.05, 0)
    await _frames(2)
    second._enter(Infected.State.LYING)
    second.take_hit(1, Vector3(3, 1, 4), Vector3(3, 0.3, 0), 0.0)
    var second_rise: Node = second._rise
    var knock_at: float = second_rise.delay + (second_rise.total_time() - second_rise.delay) * 0.4
    while second._state_time < knock_at:
        await _frames(1)
    _check(second.state == Infected.State.RISING, "levantada: sigue levantándose a los 40 %")
    second.take_hit(1, Vector3(3, 1, 4), Vector3(3, 1.0, 0), 0.0)
    _check(second.state == Infected.State.LYING, "levantada: un disparo a los 40 % lo vuelve a botar")
    await _frames(3)
    _check(second.state == Infected.State.LYING, "levantada: tras el derribo se queda tirado un rato")
    second.queue_free()
    victim.queue_free()
    ground.queue_free()
    await _frames(2)


## Z11: las heridas se dibujan con un shader en el material_overlay (no con Decal) y no pasan de 8 por infectado.
func _wounds_cap() -> void:
    var before := GraphicsSettings.is_modern()
    for modern in [true, false]:
        GraphicsSettings.set_modern(modern)
        var zombie := _spawn("infected")
        zombie.set_physics_process(false)
        zombie.global_position = ORIGIN + Vector3(0, 0.05, 30)
        zombie.health = 999
        await _frames(2)
        for i in 12:
            zombie.take_hit(1, zombie.global_position + Vector3(0, 1.2, 4), zombie.global_position + Vector3(0.05 * i - 0.3, 0.9 + 0.04 * i, 0.1), 0.0)
        var wounds := zombie.get_node_or_null("Wounds")
        var label := "moderno" if modern else "retro"
        _check(wounds != null and wounds.count == 8, "heridas (%s): 12 tiros dejan 8 heridas (máximo)" % label)
        var decals := zombie.find_children("*", "Decal", true, false)
        _check(decals.is_empty(), "heridas (%s): ya no usa Decal (Compatibility no los dibuja)" % label)
        var shaded := 0
        for mi: MeshInstance3D in zombie.model.find_children("*", "MeshInstance3D", true, false):
            var overlay := mi.material_overlay
            while overlay != null:
                if overlay is ShaderMaterial:
                    shaded += 1
                overlay = overlay.next_pass
        _check(shaded > 0, "heridas (%s): el cuerpo lleva el shader de heridas en material_overlay" % label)
        zombie.queue_free()
        await _frames(2)
    GraphicsSettings.set_modern(before)


## Z12: el chorro de sangre sale de un pool de 4 emisores por sala (no uno por infectado ni uno por tiro).
func _blood_pool() -> void:
    var room := Node3D.new()
    stage.add_child(room)
    var zombies: Array[Infected] = []
    for i in 3:
        var zombie := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
        room.add_child(zombie)
        zombie.set_physics_process(false)
        zombie.global_position = ORIGIN + Vector3(i * 2.0, 0.05, 50)
        zombie.health = 999
        zombies.append(zombie)
    await _frames(2)
    for k in 5:
        for zombie in zombies:
            zombie.take_hit(1, zombie.global_position + Vector3(0, 1.2, 4), zombie.global_position + Vector3(0, 1.1 + 0.4 * (k % 2), 0.1), 0.0)
    var emitters := 0
    var emitting := 0
    for child in room.get_children():
        if child is BloodBurst:
            emitters += 1
            if (child as BloodBurst).emitting:
                emitting += 1
    _check(emitters == 4, "chorros: 15 tiros a 3 infectados usan solo 4 emisores en la sala (%d)" % emitters)
    _check(emitting >= 1, "chorros: los emisores del pool están disparando")
    var first := room.get_child(3) as BloodBurst
    _check(first != null and first.amount == 12 and absf(first.lifetime - 0.35) < 0.001, "chorros: 12 partículas y 0,35 s")
    room.queue_free()
    await _frames(2)


## Z13: el daño se nota. Con la mitad de la vida avanza más lento, un tiro en la pierna activa la cojera y frena,
## y un tiro en la cabeza que no mata lo tambalea con Hit_Head.
func _hurt_state() -> void:
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(40, 1, 200)
    ground_shape.shape = ground_box
    ground_shape.position = ORIGIN + Vector3(0, -0.5, 100)
    ground.add_child(ground_shape)
    stage.add_child(ground)
    var victim := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(victim)
    victim.global_position = ORIGIN + Vector3(0, 0.05, 190)   # lejos: los dos caminan hacia ella sin llegar
    var healthy := _spawn("infected")
    var wounded := _spawn("infected")
    healthy.global_position = ORIGIN + Vector3(-3, 0.05, 60)
    wounded.global_position = ORIGIN + Vector3(3, 0.05, 60)
    await _frames(2)
    healthy._enter(Infected.State.CHASE)
    wounded._enter(Infected.State.CHASE)
    for i in 4:   # 7 de vida -> 3: por debajo de la mitad
        wounded.take_hit(1, wounded.global_position + Vector3(0, 1.2, -4), wounded.global_position + Vector3(0, 1.0, 0.1), 0.0)
    _check(wounded._hurt.hurt and not healthy._hurt.hurt, "herido: con la mitad de la vida o menos pasa a «herido»")
    var wounded_speed: float = wounded._clips.pace(wounded._walk_clip()) * wounded._anim.speed_scale / wounded._gait.clip_scale   # sin la variación individual del andar (E2)
    var healthy_speed: float = healthy._clips.pace(healthy._walk_clip()) * healthy._anim.speed_scale / healthy._gait.clip_scale
    _check(wounded_speed < healthy_speed * 0.9, "herido: el clip de caminar va más lento (%.2f vs %.2f)" % [wounded_speed, healthy_speed])
    healthy._state_time = 0.0
    var healthy_start := healthy.global_position
    var wounded_start := wounded.global_position
    await _seconds(4.0)
    var healthy_distance := healthy.global_position.distance_to(healthy_start)
    var wounded_distance := wounded.global_position.distance_to(wounded_start)
    _check(wounded_distance < healthy_distance * 0.97 and healthy_distance > 1.5,
        "herido: a la mitad de la vida avanza más lento (%.2f m vs %.2f m en 4 s)" % [wounded_distance, healthy_distance])
    healthy.queue_free()
    wounded.queue_free()
    # Los que cojean con las manos en las rodillas iban igual de rápido que los sanos, con la captura acelerada casi al doble (dev-49).
    for walk: String in ["Walk_HurtLeg", "Walk_Wounded"]:
        var sound := _spawn("infected")
        var lame := _spawn("infected")
        sound.global_position = ORIGIN + Vector3(-3, 0.05, 60)
        lame.global_position = ORIGIN + Vector3(3, 0.05, 60)
        await _frames(2)
        for pair: Array in [[sound, "Walk_Zombie"], [lame, walk]]:
            pair[0]._gait.walk = pair[1]
            pair[0]._gait.clip_scale = 1.0
            pair[0]._enter(Infected.State.CHASE)
        _check(lame._anim.speed_scale <= 1.02, "cojo: %s no va en cámara rápida (%.2f)" % [walk, lame._anim.speed_scale])
        var sound_start := sound.global_position
        var lame_start := lame.global_position
        await _seconds(8.0)   # varios pasos enteros: en un rato corto la vuelta de la cojera pesa mucho
        var ratio := lame.global_position.distance_to(lame_start) / sound.global_position.distance_to(sound_start)
        _check(ratio > 0.35 and ratio < 0.7, "cojo: con %s avanza bastante menos que uno sano (%.0f %%)" % [walk, ratio * 100.0])
        sound.queue_free()
        lame.queue_free()
    # El que corre a ratos deja de correr cuando queda cojo.
    var runner := _spawn("infected_fast")
    runner.global_position = ORIGIN + Vector3(0, 0.05, 60)
    await _frames(2)
    runner._enter(Infected.State.CHASE)
    runner._sprinting = true
    runner._sprint_timer = 60.0
    runner._hurt.limp = true
    _check(runner._chase_speed(0.016) < runner.data.walk_speed and not runner._running(), "cojo: el rápido ya no corre")
    runner.queue_free()
    # Tiro en la pierna: cojera al tiro y freno de 0,5 s. Con la vida casi intacta.
    var legged := _spawn("infected")
    legged.global_position = ORIGIN + Vector3(0, 0.05, 100)
    legged.health = 99
    await _frames(2)
    legged._enter(Infected.State.CHASE)
    _check(not legged._hurt.limp, "pierna: antes del tiro no cojea")
    var speed_before: float = legged._anim.speed_scale
    legged.take_hit(1, legged.global_position + Vector3(0, 1.2, -4), legged.global_position + Vector3(0, 0.4, 0.1), 0.0)
    _check(legged._hurt.limp and legged._hurt.brake > 0.0, "pierna: un tiro en la pierna activa la cojera y lo frena")
    _check(legged._hurt.advance_factor(0.0) < 0.5, "pierna: mientras está frenado avanza menos de la mitad (%.2f)" % legged._hurt.advance_factor(0.0))
    await _seconds(0.7)
    _check(legged._hurt.brake == 0.0 and legged._hurt.pace_factor() < 1.0, "pierna: el freno dura 0,5 s y la cojera queda")
    legged.queue_free()
    # Tiro en la cabeza sin matar: Hit_Head y tambaleo de 0,8 s extra.
    var headshot := _spawn("infected")
    headshot.global_position = ORIGIN + Vector3(5, 0.05, 100)
    headshot.health = 99
    await _frames(2)
    headshot._enter(Infected.State.CHASE)
    headshot.take_hit(1, headshot.global_position + Vector3(0, 1.2, -4), headshot.global_position + Vector3(0, 1.7, 0.1), 0.0)
    _check(headshot.state == Infected.State.STAGGER and headshot._stagger_anim == "Hit_Head", "cabeza: un tiro sin matar lo echa atrás con Hit_Head")
    _check(absf(headshot._daze_hold - 0.8) < 0.001, "cabeza: queda tambaleando 0,8 s")
    headshot.queue_free()
    victim.queue_free()
    ground.queue_free()
    await _frames(2)


## El moribundo sentado se levanta desde donde está: no aparece de pie un instante, y el del asiento del coche ni flota sobre la banca ni sube
## por ella (dev-46: «se levantan como si levitaran»).
func _sitting_dead_rise() -> void:
    var at := ORIGIN + Vector3(0, 0, 700)
    for box: Array in [[Vector3(0, -0.5, 0), Vector3(20, 1, 20)], [Vector3(0, 0.42, 0), Vector3(0.95, 0.12, 0.5)], [Vector3(0, 0.42, 1.1), Vector3(0.95, 0.12, 0.5)]]:
        var block := StaticBody3D.new()
        var shape := CollisionShape3D.new()
        shape.shape = BoxShape3D.new()
        (shape.shape as BoxShape3D).size = box[1]
        block.add_child(shape)
        stage.add_child(block)
        block.global_position = at + box[0]
    for pose: String in ["sit_wall", "sit_seat"]:
        var sitting := _spawn_dying("sen", at + Vector3(0 if pose == "sit_seat" else 4, 0.05, 0), 600.0, "", pose)
        await _frames(20)
        var hips := func() -> float:
            var skeleton: Skeleton3D = sitting._skeleton_of_model()
            return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Hips"))).origin.y - at.y
        var seated: float = hips.call()
        _check(sitting.global_position.y - at.y < 0.12, "%s: el cuerpo está en el piso, no empujado sobre la banca (%.2f m)" % [pose, sitting.global_position.y - at.y])
        sitting.turn()
        var from: float = (sitting._melt._hips_from as Vector3).y
        _check(from < 0.7 and seated < 0.75, "%s: parte sentado, no de pie (cadera a %.2f m)" % [pose, from])
        await _frames(30)
        _check(sitting.global_position.y - at.y < 0.12, "%s: se levanta en el piso (%.2f m)" % [pose, sitting.global_position.y - at.y])
        sitting.queue_free()
    for flag in ["rise_test", "talked:sen", "dying_gave:sen"]:
        GameState.flags.erase(flag)


## Moribundo con el componente «Survivor» (dying_survivor.gd) como lo arma roomkit.dying().
func _spawn_dying(survivor_id: String, at: Vector3, rise_after: float, rise_flag := "", pose := "lying") -> Infected:
    var infected := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    infected.start_state = "dying"
    infected.corpse_pose = pose
    var survivor := Node3D.new()
    survivor.set_script(load("res://actors/enemies/dying_survivor.gd"))
    survivor.name = "Survivor"
    survivor.set("survivor_id", survivor_id)
    survivor.set("lines", PackedStringArray(["Isabella: hola"]))
    survivor.set("death_lines", PackedStringArray(["Isabella: ¿Cabo?"]))
    survivor.set("gives_item", "ammo_9mm")
    survivor.set("gives_amount", 15)
    survivor.set("gives_flag", "test:gave_" + survivor_id)
    survivor.set("rise_after_s", rise_after)
    survivor.set("rise_flag", rise_flag)
    infected.add_child(survivor)
    stage.add_child(infected)
    infected.global_position = at
    return infected


## Moribundos (S5): sin daño antes de hablar, entrega el ítem una sola vez, rise_flag solo cuenta si ya habló, se levanta y
## persigue, y al recargar la sala aparece tirado.
func _dying() -> void:
    GameState.new_game()
    for old: Node in stage.get_children():
        old.queue_free()
    await _frames(2)
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var ground_shape := CollisionShape3D.new()
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(60, 1, 60)
    ground_shape.shape = ground_box
    ground_shape.position = ORIGIN + Vector3(0, -0.5, 0)
    ground.add_child(ground_shape)
    stage.add_child(ground)
    var victim := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(victim)
    victim.global_position = ORIGIN + Vector3(6.0, 0.05, 0.0)
    for flag in ["rise_test", "talked:tst", "dying_gave:tst", "talked:tre", "dying_gave:tre"]:
        GameState.flags.erase(flag)
    var ammo := load("res://data/items/ammo_9mm.tres") as ItemData
    var dying := _spawn_dying("tst", ORIGIN + Vector3(0, 0.05, 0), 1.2, "rise_test")
    await _frames(4)
    var survivor: Node = dying.get_node("Survivor")
    _check(dying.state == Infected.State.DYING and not dying.is_in_group("enemies") and dying.collision_layer == 0,
        "moribundo: empieza en DYING, fuera del grupo de enemigos y sin hurtbox")
    var health_before := dying.health
    dying.take_hit(5, ORIGIN + Vector3(0, 1.2, 3), ORIGIN + Vector3(0, 1.2, 0), 1.0)
    _check(dying.health == health_before and dying.state == Infected.State.DYING, "moribundo: no recibe daño antes de hablar")
    _check(survivor.can_interact() and survivor.prompt == "HABLAR", "moribundo: se puede HABLAR")
    # rise_flag sin haber hablado no lo levanta.
    GameState.set_flag("rise_test")
    await _seconds(0.7)
    _check(dying.state == Infected.State.DYING, "moribundo: rise_flag sin haber hablado no lo levanta")
    var ammo_before := GameState.inventory.count_of(ammo)
    await survivor.interact(null)
    _check(GameState.inventory.count_of(ammo) == ammo_before + 15, "moribundo: hablar entrega el ítem (+15)")
    _check(GameState.has_flag("test:gave_tst") and GameState.has_flag("talked:tst"), "moribundo: marca gives_flag y talked:<id>")
    await survivor.interact(null)
    _check(GameState.inventory.count_of(ammo) == ammo_before + 15, "moribundo: el ítem se entrega una sola vez")
    # Ya habló y el rise_flag existe: se levanta enseguida y persigue.
    await _seconds(0.5)
    _check(dying.state == Infected.State.RISING and dying.is_in_group("enemies") and dying.collision_layer == 8,
        "moribundo: con haber hablado, rise_flag lo levanta (RISING, de nuevo enemigo)")
    for i in 600:
        await _frames(1)
        if dying.state == Infected.State.CHASE:
            break
    _check(dying.state == Infected.State.CHASE, "moribundo: tras la levantada persigue")
    var start_x := dying.global_position.x
    await _seconds(1.5)
    _check(dying.global_position.x > start_x + 0.4, "moribundo: camina hacia Isabella")
    dying.queue_free()
    # Sin rise_flag: se levanta solo tras rise_after_s.
    GameState.flags.erase("rise_test")
    var timed := _spawn_dying("tre", ORIGIN + Vector3(-4, 0.05, 6), 1.0)
    await _frames(3)
    await timed.get_node("Survivor").interact(null)
    _check(timed.state == Infected.State.DYING, "moribundo: tras hablar sigue tirado hasta que pasa el tiempo")
    await _seconds(1.4)
    _check(timed.state == Infected.State.RISING or timed.state == Infected.State.CHASE, "moribundo: pasado rise_after_s se levanta")
    timed.queue_free()
    # Recarga de la sala: con talked:<id> aparece como infectado tirado (LYING); sin haber hablado sigue moribundo.
    var reloaded := _spawn_dying("tre", ORIGIN + Vector3(-4, 0.05, -6), 20.0)
    await _frames(3)
    _check(reloaded.state == Infected.State.LYING, "moribundo: al recargar la sala, si ya habló aparece tirado (LYING)")
    reloaded.queue_free()
    var fresh := _spawn_dying("nuevo", ORIGIN + Vector3(-8, 0.05, -6), 20.0)
    await _frames(3)
    _check(fresh.state == Infected.State.DYING, "moribundo: si no habló sigue moribundo al recargar")
    fresh.queue_free()
    for flag in ["rise_test", "talked:tst", "dying_gave:tst", "talked:tre", "dying_gave:tre", "test:gave_tst", "test:gave_tre"]:
        GameState.flags.erase(flag)
    victim.queue_free()
    ground.queue_free()
    await _frames(2)


## Suelo plano grande para las pruebas de E1 (lejos del resto de la escena).
func _flat_ground() -> StaticBody3D:
    var ground := StaticBody3D.new()
    ground.collision_layer = 1
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(60, 1, 120)
    shape.shape = box
    shape.position = ORIGIN + Vector3(0, -0.5, 40)
    ground.add_child(shape)
    stage.add_child(ground)
    return ground


## Posiciones globales de las manos (huesos «hand», sin dedos) del modelo.
func _hand_positions(infected: Infected) -> Array[Vector3]:
    var hands: Array[Vector3] = []
    var skeleton := infected._skeleton_of_model()
    if skeleton == null:
        return hands
    for i in skeleton.get_bone_count():
        var bone_name := skeleton.get_bone_name(i).to_lower()
        if bone_name.ends_with("hand") or bone_name.begins_with("hand_"):
            hands.append(skeleton.global_transform * skeleton.get_bone_global_pose(i).origin)
    return hands


## E1 «No atravesar»: separación entre infectados, guarda de brazos contra un muro, otro piso y aparición fuera de cámara.
func _no_clip() -> void:
    GameState.new_game()
    var ground := _flat_ground()
    var victim := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    stage.add_child(victim)
    victim.global_position = ORIGIN + Vector3(0, 0.05, 90)   # lejos: los tres caminan hacia ella sin llegar
    # 1) Tres juntos (a 0,3 m unos de otros) persiguiendo: a los 3 s ya no se encimaban.
    var trio: Array[Infected] = []
    for offset: Vector3 in [Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), Vector3(0, 0, -0.3)]:
        var one := _spawn("infected")
        one.global_position = ORIGIN + Vector3(0, 0.05, 10) + offset
        trio.append(one)
    await _frames(2)
    for one: Infected in trio:
        one._enter(Infected.State.CHASE)
    await _seconds(3.0)
    var closest := INF
    for a in 3:
        for b in range(a + 1, 3):
            var gap := trio[a].global_position - trio[b].global_position
            gap.y = 0.0
            closest = minf(closest, gap.length())
    _check(closest > 0.45, "separación: 3 infectados juntos a los 3 s a más de 0,45 m (mínima %.2f m)" % closest)
    var advanced := trio[0].global_position.z - (ORIGIN.z + 10.0)
    _check(advanced > 0.8, "separación: siguen avanzando hacia Isabella (%.2f m)" % advanced)
    for one: Infected in trio:
        one.queue_free()
    # Un muerto no empuja ni se esquiva: el vivo no se aparta de un cadáver.
    var corpse := _spawn("infected")
    corpse.global_position = ORIGIN + Vector3(30, 0.05, 10)
    var walker := _spawn("infected")
    walker.global_position = ORIGIN + Vector3(30, 0.05, 10.2)
    await _frames(2)
    corpse.health = 1
    corpse.take_hit(5, corpse.global_position + Vector3(0, 1.2, -3), corpse.global_position + Vector3(0, 1.0, 0.1), 0.0)
    walker._enter(Infected.State.CHASE)
    walker._steer._separate()
    _check(corpse.state == Infected.State.DEAD and walker._steer.push == Vector3.ZERO, "separación: un muerto no empuja a los vivos")
    corpse.queue_free()
    walker.queue_free()
    # 2) Contra un muro: la mano nunca queda a menos de 0,1 m del plano (cara del muro en z = 16).
    var wall := StaticBody3D.new()
    wall.collision_layer = 1
    var wall_shape := CollisionShape3D.new()
    var wall_box := BoxShape3D.new()
    wall_box.size = Vector3(20, 4, 1)
    wall_shape.shape = wall_box
    wall.add_child(wall_shape)
    wall.position = ORIGIN + Vector3(-20, 2, 16.5)
    stage.add_child(wall)
    var wall_face := ORIGIN.z + 16.0
    victim.global_position = ORIGIN + Vector3(-20, 0.05, 20)   # del otro lado del muro
    var pusher := _spawn("infected")
    pusher.global_position = ORIGIN + Vector3(-20, 0.05, 12)
    await _frames(2)
    pusher._enter(Infected.State.CHASE)
    var min_gap := INF
    var hands_seen := 0
    for i in 360:   # 6 s
        await _frames(1)
        for hand: Vector3 in _hand_positions(pusher):
            hands_seen += 1
            min_gap = minf(min_gap, wall_face - hand.z)
    _check(hands_seen > 0, "muro: se pudieron medir las manos")
    _check(min_gap > 0.1, "muro: la mano nunca queda a menos de 0,1 m del plano (mínima %.2f m)" % min_gap)
    var wall_gap := wall_face - pusher.global_position.z
    _check(wall_gap > 0.3 and wall_gap < 1.5, "muro: queda frenado frente al muro, no atravesado (cuerpo a %.2f m)" % wall_gap)
    pusher.queue_free()
    wall.queue_free()
    # 3) Otro piso: queda debajo de Isabella, quieto, sin empujar, mirando hacia arriba y gruñendo.
    var deck := StaticBody3D.new()
    deck.collision_layer = 1
    var deck_shape := CollisionShape3D.new()
    var deck_box := BoxShape3D.new()
    deck_box.size = Vector3(3, 0.2, 3)
    deck_shape.shape = deck_box
    deck_shape.position = ORIGIN + Vector3(10, 2.0, 30)
    deck.add_child(deck_shape)
    stage.add_child(deck)
    victim.global_position = ORIGIN + Vector3(10, 2.2, 30)
    var below := _spawn("infected")
    below.global_position = ORIGIN + Vector3(10, 0.05, 32.5)
    await _frames(2)
    below._enter(Infected.State.CHASE)
    # Cada infectado tiene su paso (0,4 a 0,9 m/s): se espera a que llegue, y recién ahí se mira qué hace.
    await _seconds(2.0)
    for i in 50:
        await _seconds(0.2)
        if below.velocity.length() < 0.05:
            break
    await _seconds(2.5)
    var flat := victim.global_position - below.global_position
    flat.y = 0.0
    _check(flat.length() < 1.0, "otro piso: queda debajo de Isabella (a %.2f m)" % flat.length())
    _check(below.velocity.length() < 0.05 and below._steer.push == Vector3.ZERO, "otro piso: quieto y sin empujar (v %.2f)" % below.velocity.length())
    _check(below.model.rotation.x < -0.1, "otro piso: mira hacia arriba (%.2f rad)" % below.model.rotation.x)
    _check(below._steer.groans >= 1, "otro piso: gruñe (%d veces)" % below._steer.groans)
    below._enter(Infected.State.IDLE)
    _check(is_zero_approx(below.model.rotation.x), "otro piso: al cambiar de estado vuelve a mirar al frente")
    below.queue_free()
    deck.queue_free()
    victim.global_position = ORIGIN + Vector3(0, 0.05, 90)
    await _ambush_off_camera(victim)
    victim.queue_free()
    ground.queue_free()
    await _frames(2)


## Emboscada: si el punto de aparición se ve en cámara, espera (hasta 1 s); fuera de cámara o pegado a Isabella aparece en seguida.
func _ambush_off_camera(victim: Player) -> void:
    var camera := Camera3D.new()
    stage.add_child(camera)
    camera.global_position = ORIGIN + Vector3(0, 1.5, 70)
    camera.look_at(ORIGIN + Vector3(0, 1.0, 80))   # mira hacia +Z
    camera.current = true
    var scene := load("res://actors/enemies/infected.tscn") as PackedScene
    GameState.flags.erase("test:ambush_cam")
    var seen := scene.instantiate() as Infected
    seen.appear_flag = "test:ambush_cam"
    stage.add_child(seen)
    seen.global_position = ORIGIN + Vector3(0, 0.05, 76)   # a la vista
    await _frames(3)
    GameState.set_flag("test:ambush_cam")
    await _seconds(0.6)
    _check(not seen.visible, "aparición: a la vista de la cámara espera antes de aparecer")
    await _seconds(0.9)
    _check(seen.visible and seen.state == Infected.State.CHASE, "aparición: tras 1 s aparece igual")
    seen.queue_free()
    GameState.flags.erase("test:ambush_cam")
    var hidden := scene.instantiate() as Infected
    hidden.appear_flag = "test:ambush_cam"
    stage.add_child(hidden)
    hidden.global_position = ORIGIN + Vector3(0, 0.05, 60)   # detrás de la cámara
    await _frames(3)
    GameState.set_flag("test:ambush_cam")
    await _seconds(0.5)
    _check(hidden.visible, "aparición: fuera de cámara aparece en seguida")
    hidden.queue_free()
    GameState.flags.erase("test:ambush_cam")
    var near := scene.instantiate() as Infected
    near.appear_flag = "test:ambush_cam"
    stage.add_child(near)
    near.global_position = ORIGIN + Vector3(0, 0.05, 76)
    victim.global_position = ORIGIN + Vector3(0, 0.05, 76.6)   # a menos de 1 m del punto, a la vista
    await _frames(3)
    GameState.set_flag("test:ambush_cam")
    await _seconds(0.5)
    _check(near.visible, "aparición: a menos de 1 m de Isabella aparece en seguida aunque se vea")
    near.queue_free()
    GameState.flags.erase("test:ambush_cam")
    camera.queue_free()
