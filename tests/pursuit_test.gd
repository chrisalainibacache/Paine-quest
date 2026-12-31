extends "res://tests/test_case.gd"
## La persecución de Skull en el capítulo 2: por dónde entra, cómo se la pierde, qué lo frena, cómo mata y que nada de eso rompa el
## guardado ni deje a Isabella encerrada. Si se alcanza a arrancar lo mide pursuit_escape_test.gd.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/pursuit_test.gd

const TR := "res://levels/tracks/"
const KEY_FLAG := "puzzle:cap2_tool_case:container_searched"
const SHOTGUN := preload("res://data/items/shotgun.tres")
const TRAIN := preload("res://levels/kit/interact/stalker_train.gd")
const SIEGE := preload("res://levels/kit/interact/stalker_siege.gd")
const SESSION := preload("res://systems/session_resume.gd")
const ENTRIES := [["convoy_side", "from_shed"], ["convoy_side", "from_wagon"], ["convoy_side", "from_underpass"], ["galpon_carga", "from_convoy"],
    ["galpon_carga", "from_walkway"], ["pasarela_convoy", "from_shed"], ["pasarela_convoy", "from_drain"], ["cuarto_drenaje", "from_walkway"],
    ["cuarto_drenaje", "from_underpass"], ["underpass", "from_drain"], ["underpass", "from_convoy"], ["underpass", "from_switch"]]
const CALM := ["track_north", "sala_locomotora", "wagon_interior", "switch_house", "derailed_train"]

var player: Player:
    get: return main.player
var skull: Stalker:
    get: return Pursuit.body()


func _run() -> void:
    await _start_game("user://test_pursuit.json")
    _reading()
    await _enters_everywhere()
    await _calm_rooms()
    await _never_overlap()
    await _loses_her()
    await _what_stops_him()
    await _hits_and_kills()
    await _survives_saving()
    await _holds()
    await _train()
    await _siege_open()
    await _siege_barred()
    await _railwayman()
    await _never_hides_her()
    _budget()
    _finish()


# --- Utilidades ------------------------------------------------------------------------------------------------------------

func _reading() -> void:
    while true:
        await process_frame
        if Dialogue.is_speaking():
            Dialogue.advance()


## Partida limpia en una sala, sin infectados. `flags`: lo que ya pasó.
func _go(room: String, spawn: String, flags := {}) -> void:
    if main == null or not is_instance_valid(main) or not player.is_alive():
        await _restart()
    while SceneLoader.is_busy():
        await _frames(1)
    GameState.flags = {"visited:sala_locomotora": true, "unlocked:shed_gate": true,
        "salinas:muerto": true}   # mientras él vive, en el galpón Skull no entra (salinas_flow.gd)
    GameState.flags.merge(flags, true)
    player.health = 100
    GameState.health = 100
    player.controls_locked = false
    player.knockdown.stop(player)
    player._invulnerable_time = 0.0
    SceneLoader._instance._place_room(TR + room + ".tscn", spawn, false)
    await _frames(5)
    for enemy in get_nodes_in_group("enemies"):
        if enemy is Infected:
            enemy.free()


func _restart() -> void:
    if main != null and is_instance_valid(main):
        main.free()
    GameState.new_game()
    GameState.give_pistol()
    main = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    current_scene = main
    await _frames(10)


## Espera (en segundos de juego) hasta que algo se cumpla.
func _until(condition: Callable, limit: float) -> bool:
    for i in int(limit * 60.0):
        if condition.call():
            return true
        await _frames(1)
    return condition.call()


## Qué está haciendo, para el informe de una falla.
func _where_he_is() -> String:
    if not is_instance_valid(skull):
        return "sin cuerpo"
    return "%s en %s, ella en %s%s" % [Stalker.Phase.keys()[skull.phase], skull.global_position.snapped(Vector3.ONE * 0.1), player.global_position.snapped(Vector3.ONE * 0.1),
        "" if skull.attacks.may_attack() else ", sin poder pegar: descanso %.1f, golpeable %s, control %s, mensaje %s" % [skull.cooldown, player.can_be_hit(), not player.controls_locked, Dialogue.is_open()]]


func _out() -> bool:
    return is_instance_valid(skull) and skull.visible


## Deja a Isabella lejos de la puerta por la que él entra.
func _step_away(meters: float) -> void:
    await _until(func() -> bool: return main.get_node("Pursuit").nav.ready, 10.0)
    var entry: Vector3 = main.get_node("Pursuit")._marker().origin
    var best := INF
    var spot := player.global_position
    for at: Vector3 in main.get_node("Pursuit").nav.points():
        var off := absf(at.distance_to(entry) - meters) + absf(at.y - entry.y)
        if off < best:
            best = off
            spot = at
    player.global_position = spot + Vector3.UP * 0.05


# --- Llegar ----------------------------------------------------------------------------------------------------------------

func _enters_everywhere() -> void:
    for entry: Array in ENTRIES:
        await _go(entry[0], entry[1])
        await _step_away(5.0)
        Pursuit.start(0.5)
        var where := "%s %s" % entry
        var came := await _until(_out, 12.0)
        _check(came, "%s: entra" % where)
        if not came:
            continue
        var gap := skull.global_position.distance_to(player.global_position)
        _check(gap >= 2.4, "%s: aparece a %.1f m, no encima" % [where, gap])
        await _seconds(1.0)
        _check(player.health == 100, "%s: el primer segundo no pega" % where)
        var before := [100]
        var hit := await _until(func() -> bool:
            if player.is_down():
                return true
            before[0] = player.health   # en el paso bajo nivel hay agua que también quita
            return false, 30.0)
        _check(hit, "%s: si ella se queda quieta la alcanza (%s)" % [where, _where_he_is()])
        _check(player.health == before[0] - int(skull.data.strike_damage), "%s: el golpe quita un tercio (vida %d)" % [where, player.health])
    # Pegada a la puerta: golpea avisando, la corre de ahí sin quitarle vida y recién entonces entra.
    for entry: Array in [["convoy_side", "from_underpass"], ["underpass", "from_switch"], ["galpon_carga", "from_convoy"], ["cuarto_drenaje", "from_walkway"]]:
        await _go(entry[0], entry[1])
        Pursuit.start(0.5)
        await _until(_out, 14.0)
        await _seconds(1.2)
        var gap := skull.global_position.distance_to(player.global_position)
        _check(_out() and player.health == 100 and gap >= 1.7, "%s %s: pegada a la puerta la bota sin quitarle vida (a %.1f m)" % [entry[0], entry[1], gap])


## Ella nunca atraviesa a Skull ni él a ella, aunque corra derecho contra él. Mide de centro a centro: los hombros de él más el cuerpo de ella.
func _never_overlap() -> void:
    for entry: Array in [["convoy_side", "from_shed"], ["galpon_carga", "from_convoy"], ["pasarela_convoy", "from_shed"], ["cuarto_drenaje", "from_walkway"]]:
        await _go(entry[0], entry[1])
        await _step_away(6.0)
        Pursuit.start(0.2)
        await _until(func() -> bool: return _out() and skull.phase == Stalker.Phase.HUNT, 12.0)
        var closest := INF
        var pushed := 0
        for i in 60 * 14:
            await _frames(1)
            if not _out() or absf(skull.global_position.y - player.global_position.y) > 0.5:
                continue
            _run_to(skull.global_position)
            pushed += int(not player.is_down())
            closest = minf(closest, _gap_to(skull))
        _run_to(Vector3.INF)
        _check(pushed > 200 and closest >= Stalker.BODY_RADIUS + 0.2, "%s: corriendo derecho contra él no lo atraviesa (lo más cerca: %.2f m)" % [entry[0], closest])


func _gap_to(who: Stalker) -> float:
    var to := who.global_position - player.global_position
    return Vector2(to.x, to.z).length()


## Empuja el stick hacia un punto (INF = lo suelta).
func _run_to(point: Vector3) -> void:
    for action: String in ["move_left", "move_right", "move_forward", "move_back"]:
        Input.action_release(action)
    if not point.is_finite() or player._camera == null:
        return
    var to := point - player.global_position
    to = Vector3(to.x, 0.0, to.z).normalized()
    var basis: Basis = player._reference if player._reference_locked else Player._flat_basis(player._camera.global_basis)
    for push: Array in [["move_right", to.dot(basis.x)], ["move_left", -to.dot(basis.x)], ["move_back", to.dot(basis.z)], ["move_forward", -to.dot(basis.z)]]:
        if push[1] > 0.02:
            Input.action_press(push[0], push[1])


func _calm_rooms() -> void:
    for room: String in CALM:
        await _go(room, _first_spawn(room), {Pursuit.MODE: Pursuit.HUNT, TRAIN.STAGE: TRAIN.DONE, SIEGE.BARRED: true, SIEGE.OUT: true})
        _check(not Pursuit.is_hunting() and Pursuit.is_awake(), "%s: ahí no entra; se queda atrás y la busca después" % room)
        await _seconds(3.0)
        _check(get_nodes_in_group("enemies").all(func(e: Node) -> bool: return not (e is Stalker) or not e.visible), "%s: no aparece" % room)


func _first_spawn(room: String) -> String:
    var scene := (load(TR + room + ".tscn") as PackedScene).instantiate()
    var name := String(scene.get_node("Spawns").get_child(0).name)
    scene.free()
    return name


# --- Perderlo --------------------------------------------------------------------------------------------------------------

func _loses_her() -> void:
    await _go("convoy_side", "from_shed")
    await _step_away(6.0)
    Pursuit.start(0.2)
    await _until(_out, 10.0)
    await _walk_door("galpon_carga", "from_convoy")
    _check(Pursuit.is_hunting() and main.get_node("Pursuit").pending > 0.0, "Una puerta: la viene siguiendo a la sala de al lado")
    await _walk_door("pasarela_convoy", "from_shed")
    _check(not Pursuit.is_hunting(), "Dos puertas con ventaja: la pierde")
    var wait := float(GameState.get_flag(Pursuit.WAIT, 0.0))
    _check(wait >= skull.data.lost_min - 1.0, "Perdido: deja respirar %.0f s" % wait)
    await _seconds(3.0)
    _check(not _out() and float(GameState.get_flag(Pursuit.WAIT, 0.0)) < wait, "Perdido: no está en la sala y el reloj corre")
    GameState.set_flag(Pursuit.WAIT, 0.2)
    await _step_away(6.0)
    _check(await _until(_out, 16.0), "Perdido: después vuelve solo")
    # Volver a la sala donde él todavía estaba.
    await _go("convoy_side", "from_shed")
    await _step_away(6.0)
    Pursuit.start(0.2)
    await _until(_out, 10.0)
    await _walk_door("galpon_carga", "from_convoy")
    await _walk_door("convoy_side", "from_shed")
    await _seconds(0.5)
    _check(_out() and skull.global_position.distance_to(player.global_position) >= 4.0,
        "Volver sobre sus pasos: él queda lejos de la puerta (%.1f m)" % (skull.global_position.distance_to(player.global_position) if _out() else 0.0))


func _walk_door(room: String, spawn: String) -> void:
    SceneLoader.go_to(TR + room + ".tscn", spawn)
    await _frames(3)
    while SceneLoader.is_busy() or main.room.scene_file_path != TR + room + ".tscn":
        await _frames(1)
    for enemy in get_nodes_in_group("enemies"):
        if enemy is Infected:
            enemy.free()
    player.health = 100


# --- Frenarlo --------------------------------------------------------------------------------------------------------------

func _what_stops_him() -> void:
    await _go("convoy_side", "from_shed")
    await _step_away(6.0)
    Pursuit.start(0.2)
    await _until(func() -> bool: return _out() and skull.phase == Stalker.Phase.HUNT, 12.0)
    var weapon := SHOTGUN.weapon
    skull.take_hit(weapon.damage_at(4.5), player.global_position, skull.global_position, 1.0, weapon.pellets, false, weapon.impact)
    _check(skull.phase == Stalker.Phase.KNEEL, "Escopeta a 4,5 m: cae de rodillas")
    var at := skull.global_position
    await _seconds(3.0)
    _check(skull.phase == Stalker.Phase.KNEEL and skull.global_position.distance_to(at) < 0.05, "De rodillas se queda en el lugar")
    var chest := skull.get_aim_point().y - skull.global_position.y
    _check(chest > 0.5 and chest < 1.45, "De rodillas, el arma lo sigue más abajo (%.2f m)" % chest)
    skull.take_hit(50, player.global_position, skull.global_position, 1.0)
    await _until(func() -> bool: return skull.phase != Stalker.Phase.KNEEL, 6.0)
    _check(skull.is_alive() and skull.phase != Stalker.Phase.KNEEL, "Se para solo: no muere aunque le sigan disparando")
    skull.take_hit(5, player.global_position, skull.global_position, 1.0, 1, false, "heavy")
    _check(skull.phase != Stalker.Phase.KNEEL, "Recién parado no vuelve a caer al tiro (no se lo puede dejar pegado)")
    await _seconds(skull.data.kneel_immunity + 0.5)
    skull.take_hit(2, player.global_position, skull.global_position, 1.0)
    _check(skull.phase != Stalker.Phase.KNEEL, "Un tiro de pistola no lo frena")
    for i in 3:
        skull.take_hit(2, player.global_position, skull.global_position, 1.0)
    _check(skull.phase == Stalker.Phase.KNEEL, "Varios tiros seguidos de pistola sí")
    await _walk_door("galpon_carga", "from_convoy")
    _check(not Pursuit.is_hunting() or main.get_node("Pursuit").pending >= 3.0, "Salir mientras está en el suelo da ventaja")


# --- Golpe y muerte ----------------------------------------------------------------------------------------------------------

func _hits_and_kills() -> void:
    await _go("galpon_carga", "from_convoy")
    await _step_away(5.0)
    Pursuit.start(0.2)
    await _until(func() -> bool: return player.health < 100, 30.0)
    _check(player.is_down() and not player.can_be_hit(), "Primer golpe: la bota y en el suelo no le vuelve a pegar")
    var fell := player.health
    await _until(func() -> bool: return not player.is_down(), 5.0)
    _check(player.is_alive() and not player.is_down() and player.health == fell, "Se para sola")
    await _seconds(1.0)
    _check(player.health == fell, "Al pararse alcanza a correr antes de otro golpe")
    player.health = 30
    var hud := get_first_node_in_group("hud")
    var died := [false]
    player.died.connect(func() -> void: died[0] = true)
    await _until(func() -> bool: return died[0], 30.0)
    _check(died[0] and player.seized and skull.phase == Stalker.Phase.GRAB, "Con poca vida la agarra")
    _check(not hud.death_screen.visible, "La muerte se ve antes de la pantalla de muerte")
    await _seconds(3.0)
    var body: Vector3 = player.model.global_position
    await _seconds(1.6)
    _check(player.model.global_position.distance_to(body) > 0.3, "Se la lleva arrastrando (%.1f m en 1,6 s)" % player.model.global_position.distance_to(body))
    _check(await _until(func() -> bool: return hud.death_screen.visible, 5.0), "Después sale la pantalla de muerte")


# --- Guardar ---------------------------------------------------------------------------------------------------------------

func _survives_saving() -> void:
    await _restart()
    await _go("galpon_carga", "from_convoy")
    await _step_away(6.0)
    Pursuit.start(0.2)
    await _until(func() -> bool: return _out() and skull.phase == Stalker.Phase.HUNT, 12.0)
    GameState.room_path = TR + "galpon_carga.tscn"
    var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_data()))
    main.free()
    GameState.new_game()
    GameState.from_data(data)
    main = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    current_scene = main
    await _frames(10)
    for enemy in get_nodes_in_group("enemies"):
        if enemy is Infected:
            enemy.free()
    _check(Pursuit.is_hunting() and not _out(), "Cargar en plena persecución: parte sin él en la sala")
    await _seconds(3.0)
    _check(not _out(), "Cargar en plena persecución: hay unos segundos de respiro")
    await _step_away(6.0)
    _check(await _until(_out, 14.0), "Cargar en plena persecución: vuelve a entrar por la puerta")


## Mientras alguien habla con ella (Salinas) no puede aparecer ni pegar.
func _holds() -> void:
    await _go("galpon_carga", "from_convoy")
    await _step_away(6.0)
    Pursuit.start(0.2)
    await _until(_out, 12.0)
    Pursuit.hold("prueba")
    await _frames(2)
    _check(not _out(), "Suspendido: desaparece de la sala")
    GameState.set_flag(Pursuit.WAIT, 0.0)
    await _seconds(8.0)
    _check(not _out() and player.health == 100, "Suspendido: no vuelve mientras dure")
    Pursuit.release("prueba")
    _check(await _until(_out, 16.0), "Al soltarlo, vuelve")


# --- El tren ---------------------------------------------------------------------------------------------------------------

func _train() -> void:
    await _go("derailed_train", "from_track_north")
    GameState.flags.erase("visited:sala_locomotora")
    var first: Node3D = main.room.get_node("Interactables/FirstEncounter")
    var door := main.room.get_node("Interactables/ToWagon") as Door
    _check(first.can_interact() and not door.is_in_group("interactables"), "Tren: la puerta del coche la atiende la escena hasta que pasa")
    _check(not (main.room.get_node("Interactables/ToLocomotive") as Door).is_locked(), "Tren: a la caseta se entra antes de todo")
    player.global_position = first.global_position + Vector3(0.3, 0.05, -0.6)
    player.interaction.use(first)
    await _seconds(1.5)
    _check(not GameState.has_flag(TRAIN.STAGE) and not Dialogue.is_open(), "Tren: la primera vez Leo propone mirar la caseta")
    GameState.health = 20
    player.health = 20
    player.interaction.use(first)
    await _frames(3)
    _check(GameState.run_checkpoint.room_path == TR + "derailed_train.tscn" and int(GameState.run_checkpoint.health) >= 60 \
        and not GameState.run_checkpoint.flags.has(TRAIN.STAGE), "Tren: guarda el punto de reintento justo antes, con vida para pelearla")
    await _first_encounter(first, "desde la puerta")
    player.health = 100
    _check(await _until(func() -> bool: return player.health < 100, 20.0), "Tren: si se queda parada, la alcanza")
    # Volviendo de la caseta parte sola, y corriendo derecho a la puerta no se cruzan.
    await _go("derailed_train", "from_locomotive")
    first = main.room.get_node("Interactables/FirstEncounter")
    await _until(func() -> bool:
        _run_to(main.room.to_global(Vector3(-7.0, 0.05, 1.3)))
        return GameState.has_flag(TRAIN.STAGE), 8.0)
    _run_to(Vector3.INF)
    _check(GameState.has_flag(TRAIN.STAGE), "Tren: al volver de la caseta, la escena parte sola")
    await _first_encounter(first, "desde la caseta")
    door = main.room.get_node("Interactables/ToWagon")
    await _seconds(0.5)   # lo que se demora alguien en reaccionar
    var closest := [INF]
    var hunter: Stalker = first.skull
    _check(await _until(func() -> bool:
        closest[0] = minf(closest[0], _gap_to(hunter))
        _run_to(door.global_position + Vector3(0.0, 0.0, -0.5))
        return player.interaction.focus == door, 6.0), "Tren: corriendo derecho alcanza la puerta")
    _run_to(Vector3.INF)
    _check(player.health == 100 and closest[0] > 1.6, "Tren: llega sin cruzarse con él (lo más cerca: %.1f m)" % closest[0])
    # Se metió a la caseta y volvió: él cae otra vez, no la espera en la puerta.
    await _go("derailed_train", "from_locomotive", {TRAIN.STAGE: TRAIN.CHASE, TRAIN.SEEN: true})
    _check(not main.room.get_node("Interactables/FirstEncounter").skull.visible, "Tren: al volver de la caseta no está encima")
    _check(await _until(func() -> bool: return main.room.get_node("Interactables/FirstEncounter").skull.visible, 10.0), "Tren: al volver de la caseta cae de nuevo")


func _first_encounter(first: Node3D, from: String) -> void:
    _check(await _until(func() -> bool: return not player.controls_locked and not player.interaction.busy, 12.0), "Tren, %s: el control vuelve" % from)
    _check(Dialogue.holds() == 0 and not player.cinematic_immune and not paused, "Tren, %s: la escena no deja nada tomado" % from)
    var hunter: Stalker = first.skull
    var door: Vector3 = main.room.get_node("Interactables/ToWagon").global_position
    _check(hunter.visible and _gap_to(hunter) > 4.0, "Tren, %s: él queda lejos (%.1f m)" % [from, _gap_to(hunter)])
    _check(player.global_position.distance_to(door) + 2.0 < hunter.global_position.distance_to(door), "Tren, %s: ella queda más cerca de la puerta que él" % from)
    _check(hunter.phase == Stalker.Phase.FALL and hunter.global_position.y < 0.2, "Tren, %s: él sigue con los brazos abiertos cuando ella ya puede correr" % from)


func _wagon(flags := {}) -> Node3D:
    var all := {TRAIN.STAGE: TRAIN.CHASE, TRAIN.SEEN: true}
    all.merge(flags, true)
    await _go("wagon_interior", "from_derailed", all)
    return main.room.get_node("Interactables/Siege")


func _siege_open() -> void:
    var siege := await _wagon()
    _check(siege.step == SIEGE.Step.SHUT, "Vagón: entra y cierra la puerta sola")
    await _door_moves_smoothly(siege, 2.6)
    _check(siege.step == SIEGE.Step.OPEN and siege.can_interact() and not player.controls_locked, "Vagón: cerrada la puerta, puede tomar el fierro")
    await _seconds(4.0)
    _check(player.health == 100, "Vagón: hay cuatro segundos para trabar antes de que entre el gancho")
    _check(await _until(func() -> bool: return player.health < 100, 5.0), "Vagón: si no la traba, el gancho le pega")
    _check(player.health == 100 - int(preload("res://data/enemies/stalker.tres").strike_damage), "Vagón: un golpe, no la muerte")
    player.global_position = main.room.to_global(Vector3(2.0, 0.05, 0.0))
    player.health = 100
    _check(await _until(func() -> bool: return siege.step == SIEGE.Step.QUIET, 60.0), "Vagón: si se aleja, él termina dándose por vencido")
    _check(player.health == 100, "Vagón: lejos de la puerta el gancho no alcanza")
    _check(main.room.get_node("Interactables/ToDerailed").is_in_group("interactables"), "Vagón: nadie queda encerrado")
    siege = await _wagon()
    player.health = 30
    var died := [false]
    player.died.connect(func() -> void: died[0] = true)
    _check(await _until(func() -> bool: return died[0], 12.0), "Vagón: sin vida y sin trabar, el gancho la mata")
    await _restart()


## La puerta es una sola hoja que gira: nunca desaparece, y entre un cuadro y el siguiente no salta. El fierro tampoco.
func _door_moves_smoothly(siege: Node3D, seconds: float) -> void:
    var turn: float = siege._door._hinge.rotation.y
    var bar: Vector3 = siege._bar.global_position
    var jump := [0.0, 0.0, 0]
    for i in int(seconds * 60.0):
        await _frames(1)
        jump[0] = maxf(jump[0], absf(siege._door._hinge.rotation.y - turn))
        jump[1] = maxf(jump[1], siege._bar.global_position.distance_to(bar))
        jump[2] += int(not siege._door._hinge.is_visible_in_tree() or siege._door._gap.visible or not siege._bar.is_visible_in_tree())
        turn = siege._door._hinge.rotation.y
        bar = siege._bar.global_position
    _check(jump[0] < 0.16 and jump[1] < 0.06 and jump[2] == 0, "Vagón: la puerta y el fierro se mueven seguidos, sin saltos (%.0f grados y %.0f cm por cuadro; %d cuadros sin verse)" % [rad_to_deg(jump[0]), jump[1] * 100.0, jump[2]])


func _siege_barred() -> void:
    var siege := await _wagon()
    await _until(func() -> bool: return siege.can_interact(), 5.0)
    _check(siege._bar.is_visible_in_tree() and siege._bar.global_position.y < 0.9, "Vagón: el fierro está a la vista, apoyado al lado de la puerta")
    player.interaction.use(siege)
    await _door_moves_smoothly(siege, 3.2)
    _check(not player.controls_locked and siege._bar.global_position.y > 1.05, "Vagón: el fierro quedó en los soportes y ella recupera el control")
    _check(siege.step == SIEGE.Step.BARRED and GameState.has_flag(SIEGE.BARRED), "Vagón: trabada")
    _check(not main.room.get_node("Interactables/ToDerailed").is_in_group("interactables"), "Vagón: mientras golpea, la puerta no se usa")
    await _seconds(8.0)
    _check(player.health == 100 and siege.step == SIEGE.Step.BARRED, "Vagón: trabada no entra")
    paused = true   # como cuando Rojas habla: los golpes siguen y la hoja vuelve a su lugar después de cada uno
    await _door_moves_smoothly(siege, 3.0)
    paused = false
    _check(await _until(func() -> bool: return siege.step == SIEGE.Step.QUIET, 14.0), "Vagón: al rato se calla")
    _check(GameState.get_flag(TRAIN.STAGE, "") == TRAIN.DONE and siege.can_interact(), "Vagón: callado, el fierro se puede sacar desde adentro")
    player.interaction.use(siege)
    await _seconds(2.4)
    _check(main.room.get_node("Interactables/ToDerailed").is_in_group("interactables") and not siege.can_interact(), "Vagón: sin fierro la puerta vuelve a servir")
    # Con la llave en la mano los golpes se cortan: vienen otros por el fondo.
    siege = await _wagon({SIEGE.BARRED: true})
    _check(siege.step == SIEGE.Step.BARRED, "Vagón: retomar la partida con la puerta trabada la deja trabada")
    GameState.set_flag(KEY_FLAG)
    await _seconds(0.2)
    _check(siege.step == SIEGE.Step.QUIET, "Vagón: al sacar la llave se calla (no se juntan los golpes y los infectados)")
    siege = await _wagon()
    await _walk_door("convoy_side", "from_wagon")
    _check(GameState.get_flag(TRAIN.STAGE, "") == TRAIN.DONE, "Vagón: salir por el otro lado sin trabar termina el asedio")
    siege = await _wagon({TRAIN.STAGE: TRAIN.DONE, SIEGE.BARRED: true, SIEGE.OUT: true})
    await _seconds(3.0)
    _check(siege.step == SIEGE.Step.QUIET and not siege.can_interact(), "Vagón: después, la puerta es una puerta más")


# --- El ferroviario ----------------------------------------------------------------------------------------------------------

func _railwayman() -> void:
    await _go("convoy_side", "from_wagon", {TRAIN.STAGE: TRAIN.DONE})
    await _seconds(4.0)
    _check(not Pursuit.is_awake() and not _out(), "Patio sin la llave: todavía no aparece")
    await _go("convoy_side", "from_wagon", {TRAIN.STAGE: TRAIN.DONE, KEY_FLAG: true})
    var arrival: Node3D = main.room.get_node("Interactables/StalkerArrival")
    player.global_position = main.room.to_global(Vector3(arrival.seen_from_x, 0.05, 1.5))
    _check(await _until(_out, 25.0), "Patio con la llave: Skull sale caminando detrás del ferroviario")
    _check(skull.global_position.y < 0.3 and skull.speed < 1.6, "Patio: camina, no cae ni corre")
    _check(await _until(func() -> bool: return not player.controls_locked, 9.0), "Patio: después del grito vuelve el control")
    _check(not player.cinematic_immune and main.room.get_node("Cameras/Cam4").get_camera().projection == Camera3D.PROJECTION_PERSPECTIVE, "Patio: la cámara queda como estaba")
    _check(await _until(func() -> bool: return arrival.step == arrival.Step.DONE or skull.phase == Stalker.Phase.GRAB, 12.0), "Patio: lo alcanza y se lo lleva")
    _check(player.health == 100, "Patio: mientras tanto a ella no la toca")
    _check(await _until(func() -> bool: return skull.phase == Stalker.Phase.HUNT, 25.0), "Patio: después parte detrás de ella")
    _check(Pursuit.is_hunting(), "Patio: la persecución queda encendida")
    await _go("convoy_side", "from_shed", {KEY_FLAG: true, Pursuit.MODE: Pursuit.LOST, Pursuit.WAIT: 90.0})
    await _seconds(4.0)
    _check(main.room.get_node("Interactables/StalkerArrival").step == 0 and not _out(), "Patio: la escena no se repite")


# --- Cuánto pesa -------------------------------------------------------------------------------------------------------------

## Con él pegado a una cámara baja del patio, la vista pasa al lado de ella: se los ve a los dos. Cuando se aparta, vuelve la de la sala.
func _never_hides_her() -> void:
    await _go("convoy_side", "from_shed")
    player.global_position = main.room.to_global(Vector3(-4.4, 0.05, 1.3))
    await _frames(5)
    Pursuit.start(0.1)
    await _until(func() -> bool: skull = Pursuit.body(); return _out() and skull.phase == Stalker.Phase.HUNT, 20.0)
    var fixed: Camera3D = main.room.get_active_camera()
    skull.global_position = main.room.to_global(Vector3(fixed.global_position.x - 1.2, 0.0, 1.3))
    await _frames(4)
    var now := root.get_camera_3d()
    var both := now.is_position_in_frustum(player.global_position + Vector3.UP * 1.3) and now.is_position_in_frustum(skull.get_aim_point())
    _check(now != fixed and both, "Patio: si tapa la cámara, la vista cambia y se los ve a los dos")
    _check(now.global_position.distance_to(player.global_position) < now.global_position.distance_to(skull.global_position), "Patio: y ella queda más cerca que él")
    skull.global_position = main.room.to_global(Vector3(fixed.global_position.x - 4.2, 0.0, 1.9))
    await _until(func() -> bool: return root.get_camera_3d() == main.room.get_active_camera(), 3.0)
    _check(root.get_camera_3d() == main.room.get_active_camera(), "Patio: cuando se aparta vuelve la cámara de la sala")
    await _stick_follows_view()


## El stick va con la cámara que se está viendo, también si ella cruza de zona justo cuando él se aparta (la sala ponía su cámara sin avisar).
func _stick_follows_view() -> void:
    var fixed: Camera3D = main.room.get_active_camera()
    skull.global_position = main.room.to_global(Vector3(fixed.global_position.x - 1.2, 0.0, 1.3))
    _check(await _until(func() -> bool: return root.get_camera_3d() != main.room.get_active_camera(), 3.0), "Patio: vuelve a taparla y la vista cambia")
    await _seconds(1.5)
    skull.global_position = main.room.to_global(Vector3(fixed.global_position.x - 4.2, 0.0, 1.9))
    main.room._on_zone_entered(main.room._active)
    var wrong := 0
    for i in 60:
        await _frames(1)
        wrong += int(not is_instance_valid(player._camera) or player._camera != root.get_camera_3d())
    _check(wrong <= 1, "Patio: el stick queda con la cámara que se ve (%d cuadros con otra)" % wrong)


func _budget() -> void:
    var model := (load("res://assets/characters/maquinista/maquinista.glb") as PackedScene).instantiate()
    var triangles := 0
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh.mesh.get_surface_count():
            triangles += mesh.mesh.surface_get_array_index_len(surface) / 3
    model.free()
    _check(triangles > 0 and triangles <= 11000, "Skull no pasa de 11 mil triángulos, como Isabella (%d)" % triangles)
