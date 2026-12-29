extends "res://tests/test_case.gd"
## Sustos que se oyen y no pausan el juego, e infectados que oyen los disparos (pedido de Chris, 2026-12-22).

const STATION := "res://levels/station/"
const TRACKS := "res://levels/tracks/"
const HEARING := preload("res://actors/enemies/infected_hearing.gd")


func _run() -> void:
    await _start_game("user://scares_test.json")
    _cue_data()
    await _hush()
    await _burst(STATION + "storeroom.tscn", "from_corridor", "puzzle:station_gate_locker:container_searched", "creature_door_smash", 1)
    await _burst(TRACKS + "wagon_interior.tscn", "from_derailed", "puzzle:cap2_tool_case:container_searched", "impact_metal", 4)
    await _roof_waiting_room()
    await _roof_underpass()
    await _hearing()
    _finish()


## Todas las secuencias de las salas: sonidos que existen como muestra, tiempos en orden y lugar de la sala bien escrito.
func _cue_data() -> void:
    var seen := 0
    for path: String in [STATION + "waiting_room.tscn", STATION + "storeroom.tscn", TRACKS + "wagon_interior.tscn", TRACKS + "underpass.tscn"]:
        var room := (load(path) as PackedScene).instantiate()
        for node: Node in room.find_children("*", "Node3D", true, false):
            var cues := node as SoundCues
            if cues == null:
                continue
            seen += 1
            var last := 0.0
            var ok := not cues.cues.is_empty()
            for cue: String in cues.cues:
                var sound := cue.get_slice(":", 1)
                ok = ok and cue.get_slice_count(":") == 5 and cue.get_slice(":", 4).split(",").size() == 3 and float(cue.get_slice(":", 0)) >= last
                ok = ok and (ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % sound) or ResourceLoader.exists("res://assets/audio/sfx/%s_1.ogg" % sound))
                last = float(cue.get_slice(":", 0))
            _check(ok, "%s/%s: secuencia de sonidos válida" % [path.get_file(), cues.name])
        room.free()
    _check(seen == 4, "las cuatro salas de susto tienen sonidos (%d)" % seen)


func _hush() -> void:
    AudioDirector.hush(0.4)
    _check(AudioDirector.is_hushed(), "silencio: la música se corta antes del susto")
    await _seconds(0.8)
    _check(not AudioDirector.is_hushed(), "silencio: la música vuelve sola")
    var room_db := AudioDirector.ambience_db()
    AudioDirector.dead_silence(0.3)
    await create_timer(0.55).timeout
    var silent_db := AudioDirector.ambience_db()
    await create_timer(1.3).timeout
    _check(room_db > -40.0 and silent_db < -55.0 and AudioDirector.ambience_db() > -40.0, "silencio total: se apaga también el ambiente y vuelve solo (%.0f, %.0f, %.0f dB)" % [room_db, silent_db, AudioDirector.ambience_db()])


## Emboscada: con el mensaje del botín abierto solo se corta la música; al cerrarlo suena el golpe y NO se pausa el juego.
func _burst(path: String, spawn: String, flag: String, sound: String, count: int) -> void:
    var title := path.get_file().get_basename()
    SceneLoader.go_to(path, spawn)
    await _seconds(1.5)
    main.player.health = 100
    Sfx.reset_play_counts()
    SceneLoader.intros_enabled = true
    Dialogue.say(["Encontré: una prueba."])
    GameState.set_flag(flag)
    await _seconds(0.7)
    _check(Dialogue.is_open() and AudioDirector.is_hushed() and Sfx.play_count(sound) == 0,
        "%s: con el mensaje abierto hay silencio y todavía no suena el golpe" % title)
    await _close_dialogues()
    await _seconds(1.4)
    _check(Sfx.play_count(sound) >= count, "%s: el golpe suena (%d)" % [title, Sfx.play_count(sound)])
    _check(not Dialogue.is_open() and not paused, "%s: la emboscada no pausa el juego" % title)
    var label := Dialogue._instance._shout_label as Label
    _check(label != null and label.visible, "%s: los gritos salen como subtítulos" % title)
    var x: float = main.player.global_position.x
    var z: float = main.player.global_position.z
    _press_vector(Vector2(1, 0))
    await _seconds(0.4)
    _press_vector(Vector2.ZERO)
    _check(Vector2(main.player.global_position.x - x, main.player.global_position.z - z).length() > 0.1, "%s: Isabella se mueve durante la emboscada" % title)
    SceneLoader.intros_enabled = false


## Sala de espera: primero cruzan los pasos y recién después se habla.
func _roof_waiting_room() -> void:
    SceneLoader.go_to(STATION + "waiting_room.tscn", "from_ticket_office")
    await _seconds(1.5)
    GameState.set_flag("found:pistol")
    GameState.flags.erase("beat:techo")
    Sfx.reset_play_counts()
    SceneLoader.intros_enabled = true
    main.loader._play_story_beat()
    await _seconds(2.0)
    _check(Sfx.play_count("creature_step_far") >= 2 and not Dialogue.is_open(), "techo: se oyen los pasos antes de cualquier texto")
    await _seconds(3.6)
    _check(Sfx.play_count("creature_step_far") == 5 and Dialogue.is_open(), "techo: cinco pasos, silencio y recién ahí hablan")
    SceneLoader.intros_enabled = false
    await _close_dialogues()


## Paso bajo nivel: los pasos no atrasan la intro y siguen sonando con el juego en pausa.
func _roof_underpass() -> void:
    SceneLoader.go_to(TRACKS + "underpass.tscn", "from_convoy")
    await _seconds(1.5)
    GameState.flags.erase("intro:" + GameState.room_path)
    Sfx.reset_play_counts()
    SceneLoader.intros_enabled = true
    main.loader._play_intro()
    await _seconds(2.5)
    _check(Dialogue.is_open() and paused and Sfx.play_count("creature_step_far") >= 2, "paso bajo nivel: los pasos suenan mientras se lee la intro")
    SceneLoader.intros_enabled = false
    await _close_dialogues()


func _hearing() -> void:
    SceneLoader.go_to(STATION + "platform.tscn", "start")
    await _seconds(1.5)
    for e: Node in get_nodes_in_group("enemies"):
        e.remove_from_group("enemies")
    var origin: Vector3 = main.player.global_position
    var near := _spawn_infected(origin + Vector3(0.0, 0.0, 6.0), Infected.State.IDLE)
    var far := _spawn_infected(origin + Vector3(0.0, 0.0, 14.0), Infected.State.IDLE)
    var above := _spawn_infected(origin + Vector3(1.0, 3.0, 0.0), Infected.State.IDLE)
    var lying_near := _spawn_infected(origin + Vector3(0.0, 0.0, 4.0), Infected.State.LYING)
    var lying_far := _spawn_infected(origin + Vector3(0.0, 0.0, 6.0), Infected.State.LYING)
    HEARING.shot_fired(self, origin, 9.0)
    _check(near._hearing._delay > 0.0 and lying_near._hearing._delay > 0.0, "oído: el disparo llega a los de cerca (de pie a 6 m, tendido a 4 m)")
    _check(near._hearing._delay > HEARING.BASE_DELAY + 0.5, "oído: tardan según la distancia (%.2f s)" % near._hearing._delay)
    _check(far._hearing._delay <= 0.0 and lying_far._hearing._delay <= 0.0 and above._hearing._delay <= 0.0,
        "oído: no llega al de 14 m, al tendido de 6 m ni al de otro piso")
    var before: Infected.State = near.state
    near._wake_by_noise()
    _check(before == Infected.State.IDLE and near.state in [Infected.State.SCREAM, Infected.State.CHASE], "oído: el que oye se lanza")
    lying_near._state_time = 99.0
    lying_near._wake_by_noise()
    _check(lying_near.state == Infected.State.RISING, "oído: el que se hacía el muerto se levanta")
    # El arma avisa sola al disparar, y las ruidosas llegan más lejos.
    near.state = Infected.State.IDLE
    near._hearing._delay = 0.0
    var combat: PlayerCombat = main.player.combat
    combat.aiming = true
    combat.clip = maxi(combat.clip, 5)
    _check(combat._fire_one(combat.weapon), "oído: la pistola dispara en la prueba")
    _check(near._hearing._delay > 0.0, "oído: disparar la pistola avisa a los infectados")
    var pistol := load("res://data/weapons/pistol.tres") as WeaponData
    var shotgun := load("res://data/weapons/shotgun.tres") as WeaponData
    _check(shotgun.noise_range > pistol.noise_range, "oído: la escopeta se oye más lejos que la pistola")
    for e: Infected in [near, far, above, lying_near, lying_far]:
        e.queue_free()


func _spawn_infected(at: Vector3, state: Infected.State) -> Infected:
    var infected := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    main.room.add_child(infected)
    infected.set_physics_process(false)
    infected.global_position = at
    infected.state = state
    return infected
