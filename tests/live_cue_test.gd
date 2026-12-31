extends "res://tests/test_case.gd"
## Las escenas hechas de planos parten solas al jugar: con sus condiciones (y no antes), una sola vez, dejan sus banderas y a Isabella en un
## lugar donde puede caminar, con el control y con una cámara de la sala.
## Uso: godot --headless --path . -s res://tests/live_cue_test.gd

const DIRECTOR := preload("res://levels/kit/encounter/encounter_director.gd")
const REEL := preload("res://levels/kit/live/live_reel.gd")

## sala, llegada, nodo de la escena, banderas de antes, la que la dispara («item:<id>» = un objeto), banderas de después, dónde está Isabella
const CASES := [
    ["res://levels/station/platform.tscn", "start", "Arturo", [], "intro:res://levels/station/platform.tscn", ["met:arturo"], null],
    ["res://levels/station/ticket_office.tscn", "", "SceneBoleteria", [], "found:pistol", ["cinematic:boleteria", "beat:paz_1"], null],
    ["res://levels/station/oficina_jefe.tscn", "", "Hernan", ["found:pistol"], "", ["met:hernan"], null],
    ["res://levels/station/south_platform.tscn", "from_storeroom", "SceneManos", ["beat:paz_1"], "beat:paz_2", ["cinematic:manos"], null],
    ["res://levels/tracks/switch_house.tscn", "from_underpass", "Muchacha", ["found:pistol"], "", ["met:muchacha", "beat:muchacha_gone"], null],
    ["res://levels/tracks/derailed_train.tscn", "from_track_north", "SceneContesta", ["met:hernan"], "at:-11.6,0.05,2.4", ["cinematic:contesta"], null],
    ["res://levels/tracks/sala_locomotora.tscn", "from_hub", "SceneCafe", [], "at:-2.6,0.05,0.2", ["cinematic:cafe"], null],
    ["res://levels/tracks/pasarela_convoy.tscn", "from_shed", "SceneNoMires", ["salinas:muerto"], "", ["cinematic:no_mires"], null],
]

var _player: Player


func _run() -> void:
    LiveCue.enabled = true
    DIRECTOR.enabled = true
    for case: Array in CASES:
        await _case(case)
    await _fuentes()
    await _gate()
    await _skull()
    await _no_mires()
    await _rojas()
    await _wagon()
    await _cut()
    await _reopened()
    _finish()


func _enter(room: String, spawn: String, flags: Array, armed := true) -> Node3D:
    if is_instance_valid(main):
        main.queue_free()
        await _frames(3)
    await _start_game("user://live_cue_test.json", armed)
    for flag: String in flags:   # «bandera=valor» si no es solo sí o no
        GameState.set_flag(flag.get_slice("=", 0), flag.get_slice("=", 1) if "=" in flag else true)
    if spawn.is_empty():
        var packed := (load(room) as PackedScene).instantiate()
        spawn = String(packed.get_node("Spawns").get_child(0).name)
        packed.free()
    SceneLoader.go_to(room, spawn)
    await _seconds(1.2)
    _player = get_first_node_in_group("player") as Player
    var here := main.get("room") as Node3D
    for foe: Node in get_nodes_in_group("enemies"):
        if foe is Infected and here.is_ancestor_of(foe) and foe.start_state != "dying":
            foe.queue_free()
    await _frames(2)
    return here


func _reel(node: Node) -> Node:
    return node.get_node_or_null("Planos")


func _running(node: Node) -> bool:
    return is_instance_valid(node) and _reel(node) != null and bool(_reel(node).get("running"))


## Espera a que parta (o a que no) durante `time` segundos.
func _starts(node: Node, time: float) -> bool:
    for i in int(time / 0.1):
        await _seconds(0.1)
        if _running(node):
            return true
    return false


## Adelanta el reloj por todos los planos hasta el final.
func _watch(node: Node, label: String) -> void:
    var scene := _reel(node)
    var length: float = scene.get("length")
    for shot: Dictionary in scene.get("shots"):
        if _running(node):
            scene.set("clock", float(shot["at"]) + 0.1)
            await _frames(2)
    _check(_running(node) and _player.controls_locked, "%s: llega entera al último plano sin soltar el control" % label)
    scene.set("clock", length - 0.05)
    await _seconds(0.8)


func _after(room: Node3D, label: String, data: Dictionary, flags: Array) -> void:
    for flag: String in flags:
        _check(GameState.has_flag(flag), "%s: queda la bandera %s" % [label, flag])
    _check(not _player.controls_locked and _player.model.visible and not _player.cinematic_immune, "%s: Isabella recupera el control" % label)
    var mark: Array = data["fin"]
    var there := room.to_global(Vector3(mark[0], mark[1], mark[2]))
    _check(Vector2(_player.global_position.x - there.x, _player.global_position.z - there.z).length() < 0.25, "%s: queda donde terminó el último plano (%s, quedó en %s)" % [label, there, _player.global_position])
    var free := 0
    for angle in 8:
        var step := Vector3.FORWARD.rotated(Vector3.UP, TAU * angle / 8.0) * 0.45
        if not _player.test_move(_player.global_transform, step):
            free += 1
    _check(free >= 2 and absf(_player.global_position.y - there.y) < 0.25, "%s: puede caminar desde ahí (%d de 8 lados)" % [label, free])
    var camera := root.get_camera_3d()
    _check(camera != null and room.is_ancestor_of(camera) and String(camera.get_parent().get_parent().name) == "Cameras", "%s: vuelve una cámara de la sala" % label)
    var chest := _player.global_position + Vector3.UP
    _check(camera != null and not camera.is_position_behind(chest) and root.get_visible_rect().has_point(camera.unproject_position(chest)), "%s: y esa cámara la muestra" % label)
    Input.action_press(&"move_forward")
    await _frames(3)
    if not is_instance_valid(_player):
        return
    Input.action_release(&"move_forward")
    var ahead: Vector3 = -_player._reference.z
    var off := rad_to_deg(ahead.angle_to(-Player._flat_basis(root.get_camera_3d().global_basis).z))
    _check(off < 5.0, "%s: arriba en el stick es hacia el fondo de lo que se ve (girado %.0f grados)" % [label, off])
    await _frames(3)


func _case(case: Array) -> void:
    var label: String = case[2]
    var room: Node3D = await _enter(case[0], case[1], case[3], label != "SceneBoleteria" and label != "Arturo")
    var node := room.get_node("Interactables/" + label)
    if String(case[4]) not in ["", "intro:res://levels/station/platform.tscn"]:   # vacía: la llegada ya cae en la zona que la parte
        _check(not await _starts(node, 1.6), "%s: no parte antes de tiempo" % label)
    if String(case[4]).begins_with("at:"):
        var at := String(case[4]).substr(3).split_floats(",")
        _player.global_position = room.to_global(Vector3(at[0], at[1], at[2]))
    elif not String(case[4]).is_empty():
        GameState.set_flag(case[4])
    _check(await _starts(node, 4.0), "%s: parte sola" % label)
    if not _running(node):
        return
    var id: String = _reel(node).get("id")
    await _watch(node, label)
    await _after(room, label, REEL.read(id), case[5])
    if label == "SceneCafe":
        _seat(room)
    _check(not await _starts(node, 2.0), "%s: no se repite" % label)
    room = await _enter(case[0], case[1], case[3] + case[5] + ([case[4]] if case[4] != "" and not String(case[4]).begins_with("at:") else []))
    _check(not await _starts(room.get_node("Interactables/" + label), 2.5), "%s: tampoco al volver a la sala" % label)


## El cabo Fuentes: la escena parte al HABLAR, muere en ella y entrega la escopeta una vez.
## Donde la sala muestra su foto, lo que se agregó después no sale en ella: el teniente terminaba el café sentado en el aire (dev-55).
func _seat(room: Node3D) -> void:
    for thing: String in ["SalinasSentado", "BenchTop", "CoffeeBox", "Termo", "Taza"]:
        var node := room.get_node_or_null("Interactables/" + thing) as Node3D
        _check(node != null and node.is_visible_in_tree(), "café: al terminar se ve %s sobre la foto de la sala" % thing)


func _fuentes() -> void:
    var room: Node3D = await _enter("res://levels/station/storeroom.tscn", "from_corridor", ["found:pistol"])
    var survivor := room.get_node("Enemies/Fuentes/Survivor")
    var cue := room.get_node("Interactables/SceneCumpli")
    _check(not await _starts(cue, 1.5), "Fuentes: sola no parte")
    survivor.call("interact", _player)
    _check(await _starts(cue, 1.0), "Fuentes: al hablarle parte la escena")
    await _watch(cue, "Fuentes")
    await _close_dialogues()
    await _seconds(0.3)
    await _after(room, "Fuentes", REEL.read("cumpli"), ["cinematic:cumpli", "found:shotgun", "talked:fuentes", "dying_gave:fuentes"])
    _check(GameState.inventory.count_of(load("res://data/items/shotgun.tres")) == 1 if GameState.inventory.has_method("count_of") else GameState.inventory.has_id("shotgun"), "Fuentes: entrega la escopeta")
    _check(not survivor.call("can_interact"), "Fuentes: ya no contesta")


## La reja del andén sur no deja salir sin haber visto «Las manos», aunque quede un infectado en pie.
func _gate() -> void:
    var room: Node3D = await _enter("res://levels/station/south_platform.tscn", "from_storeroom", [])
    var cue := room.get_node("Interactables/SceneManos")
    _player.interaction.use(room.get_node("Interactables/TrackExit"))   # como el botón: la interacción también toma los controles
    _check(await _starts(cue, 1.0), "Reja: la escena parte al usar la salida")
    await _watch(cue, "Reja")
    await _seconds(0.3)
    _check(GameState.has_flag("cinematic:manos") and not _player.controls_locked, "Reja: después se puede salir")


## La pasarela con Skull detrás: en la escena se lo oye y no se lo ve (antes estaba al fondo y al volver la luz ya no), y después entra por la
## misma puerta que ella, a su espalda, nunca por delante.
func _no_mires() -> void:
    for shot: Dictionary in REEL.read("no_mires")["shots"]:
        _check(not shot.has("bestia"), "No mires: Skull no sale en el plano de %.1f s" % shot["at"])
    var room := await _enter("res://levels/tracks/pasarela_convoy.tscn", "from_shed", ["salinas:muerto", "stalker:mode=hunt"])
    var cue := room.get_node("Interactables/SceneNoMires")
    _check(_running(cue) or await _starts(cue, 2.0), "No mires: parte al entrar")
    var seen := 0
    var clock := 0.0
    var length: float = _reel(cue).get("length")
    while _running(cue):
        clock += 0.4
        _reel(cue).set("clock", clock)
        await _frames(2)
        for foe: Node in get_nodes_in_group("enemies"):
            seen += 1 if foe is Stalker and foe.visible else 0
        if clock > length + 2.0:
            break
    _check(seen == 0, "No mires: mientras dura la escena Skull no está en la sala")
    await _seconds(0.3)
    _check(not _player.controls_locked, "No mires: Isabella recupera el control")
    var skull: Stalker = null
    for i in 200:
        await _seconds(0.1)
        skull = Pursuit.body()
        if is_instance_valid(skull) and skull.visible:
            break
    var came := is_instance_valid(skull) and skull.visible
    _check(came, "No mires: después Skull entra a la sala")
    if came:
        _check(skull.global_position.distance_to(Vector3(-9.2, 2.6, 0.0)) < 2.2 and skull.global_position.x < _player.global_position.x,
            "No mires: entra por la puerta de atrás, la que estaba a su espalda (%s; ella en %s)" % [skull.global_position.snapped(Vector3.ONE * 0.1), _player.global_position.snapped(Vector3.ONE * 0.1)])


## El primer encuentro: volviendo de la caseta parte la escena, y al terminar Skull está parado en su marca y ella puede correr.
func _skull() -> void:
    SceneLoader.cinematics_enabled = true
    var room: Node3D = await _enter("res://levels/tracks/derailed_train.tscn", "from_locomotive", ["visited:sala_locomotora"])
    var cue := room.get_node("Interactables/SceneSkull")
    var first := room.get_node("Interactables/FirstEncounter")
    _check(not await _starts(cue, 1.5), "Skull: al salir de la caseta todavía no parte")
    _player.global_position = room.to_global(Vector3(-4.9, 0.05, 1.3))
    _check(await _starts(cue, 2.0), "Skull: caminando hacia el vagón parte la escena")
    await _watch(cue, "Skull")
    await _after(room, "Skull", REEL.read("skull_tren"), ["cinematic:skull_tren", "stalker:train"])
    var skull: Node3D = first.get("skull")
    _check(is_instance_valid(skull) and skull.visible and skull.global_position.distance_to(_player.global_position) > 6.0, "Skull: queda en la sala, lejos de ella")
    _check(room.get_node("Interactables/ToWagon").is_in_group("interactables"), "Skull: la puerta del vagón se puede usar")
    SceneLoader.cinematics_enabled = false


## El sargento Rojas: parte al hablarle y después queda anotado que hablaron.
func _rojas() -> void:
    var room: Node3D = await _enter("res://levels/tracks/wagon_interior.tscn", "from_convoy", ["talked:fuentes", "train:barred", "train:bar_out"])
    var cue := room.get_node("Interactables/SceneBorrese")
    room.get_node("Enemies/Rojas/Survivor").call("interact", _player)
    _check(await _starts(cue, 1.0), "Rojas: al hablarle parte la escena")
    await _watch(cue, "Rojas")
    await _close_dialogues()
    await _seconds(0.3)
    _check(GameState.has_flag("cinematic:borrese") and GameState.has_flag("talked:rojas"), "Rojas: queda anotado")
    _check(not _player.controls_locked and _player.model.visible, "Rojas: Isabella recupera el control")


## La lista del vagón: parte al tomarla, termina en negro y de ahí al fin del capítulo.
func _wagon() -> void:
    var room: Node3D = await _enter("res://levels/tracks/vagon_reventado.tscn", "from_house", [])
    var cue := room.get_node("Interactables/SceneVagon")
    _check(not await _starts(cue, 1.5), "Vagón: sola no parte")
    _player.interaction.use(room.get_node("Interactables/TrackExit"))
    _check(await _starts(cue, 1.0), "Vagón: parte al tomar la lista")
    await _clip(cue)
    _reel(cue).set("clock", 42.0)
    await _frames(3)
    _check(cue.get_node_or_null("Negro") != null, "Vagón: termina en negro")
    await _seconds(2.0)
    _check(not root.disable_3d, "Vagón: al terminar se vuelve a dibujar el mundo")
    _check(GameState.has_flag("chapter_done:2") and current_scene != null and current_scene.scene_file_path.ends_with("chapter_end.tscn"), "Vagón: después viene el fin del capítulo 2")
    if current_scene != null and current_scene.scene_file_path.ends_with("chapter_end.tscn"):
        current_scene.free()


## El video de los infectados: corre entre las dos franjas, y ni los toques, ni «atrás», ni salir y volver a la aplicación lo cortan ni la sueltan.
func _clip(cue: Node) -> void:
    _reel(cue).set("clock", 35.25)
    await _seconds(0.8)
    var back := _reel(cue).get_node_or_null("Video/Back") as Control
    var film := _reel(cue).get_node_or_null("Video/Back/Screen") as VideoStreamPlayer
    _check(film != null and film.is_playing() and back.visible and root.disable_3d, "Vagón: corre el video de los infectados")
    if film == null:
        return
    var bar := back.size.y * 0.12
    _check(film.get_parent().get_parent().get("layer") < (_reel(cue).get("_letterbox") as CanvasLayer).layer and film.position.y <= bar + 0.5
        and film.position.y + film.size.y >= back.size.y - bar - 0.5 and film.position.x <= 0.5, "Vagón: el video llena el hueco entre las franjas")
    var before := film.stream_position
    for what: int in [Node.NOTIFICATION_WM_GO_BACK_REQUEST, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED,
            Node.NOTIFICATION_APPLICATION_RESUMED, Node.NOTIFICATION_APPLICATION_FOCUS_IN]:
        root.propagate_notification(what)
        await _frames(2)
    for down: bool in [true, false, true, false]:
        var touch := InputEventScreenTouch.new()
        touch.pressed = down
        touch.position = Vector2(400, 300)
        Input.parse_input_event(touch)
        await _frames(2)
    await _seconds(0.5)
    _check(_running(cue) and film.is_playing() and film.stream_position > before + 0.3 and _player.controls_locked, "Vagón: salir, volver y tocar la pantalla no cortan el video")
    _check(not (main.get_node("InventoryMenu") as CanvasLayer).visible, "Vagón: «atrás» no abre la mochila encima del video")


## Cortada a la mitad (Isabella muere, o se cambia de sala): devuelve todo, no marca nada y vuelve a correr entera.
func _cut() -> void:
    var room: Node3D = await _enter("res://levels/station/platform.tscn", "start", ["intro:res://levels/station/platform.tscn"], false)
    var node := room.get_node("Interactables/Arturo")
    _check(await _starts(node, 4.0), "Corte: parte")
    _reel(node).set("clock", 6.0)
    await _frames(3)
    _player.health = 0
    await _seconds(0.5)
    _check(not _running(node) and _player.model.visible and Dialogue.holds() == 0 and not GameState.has_flag("met:arturo"), "Corte: si muere, la escena suelta todo y no queda vista")
    room = await _enter("res://levels/tracks/vagon_reventado.tscn", "from_house", [])
    node = room.get_node("Interactables/SceneVagon")
    _player.interaction.use(room.get_node("Interactables/TrackExit"))
    await _starts(node, 1.0)
    _reel(node).set("clock", 35.25)
    await _seconds(0.5)
    _check(root.disable_3d, "Corte: el video del vagón está corriendo")
    SceneLoader.go_to("res://levels/tracks/switch_house.tscn", "from_wagon")
    await _seconds(1.5)
    _check(not root.disable_3d and Dialogue.holds() == 0 and not GameState.has_flag("chapter_done:2"), "Corte: si se corta en el video, el mundo se vuelve a dibujar")
    room = await _enter("res://levels/station/south_platform.tscn", "from_storeroom", ["beat:paz_1", "beat:paz_2"])
    node = room.get_node("Interactables/SceneManos")
    _check(await _starts(node, 4.0), "Corte: «Las manos» parte")
    _reel(node).set("clock", 8.0)
    await _frames(3)
    SceneLoader.go_to("res://levels/station/storeroom.tscn", "from_corridor")
    await _seconds(1.5)
    _check(Dialogue.holds() == 0 and not (get_first_node_in_group("player") as Player).controls_locked and not GameState.has_flag("cinematic:manos"), "Corte: al cambiar de sala tampoco queda nada tomado")


## Dev-50: CONTINUAR en una sala con una escena por partir. La escena partía con los botones todavía escondidos y, al terminar, quedaban
## escondidos para siempre: Isabella con el control y el jugador sin stick ni ACCIÓN.
func _reopened() -> void:
    if is_instance_valid(main):
        main.queue_free()
        await _frames(3)
    SceneLoader.intros_enabled = true
    GameState.new_game()
    GameState.flags.erase("cinematic:intro_pending")
    GameState.set_flag("salinas:muerto")
    GameState.room_path = "res://levels/tracks/pasarela_convoy.tscn"
    GameState.spawn_id = "from_shed"
    main = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    var cue := main.get("room").find_child("SceneNoMires", true, false) as LiveCue
    var hud := get_first_node_in_group("hud") as CanvasLayer
    var over_scene := false
    var line_over := false
    for i in 60 * 90:
        await process_frame
        if Dialogue.is_speaking():
            line_over = line_over or cue.is_running()
            Dialogue.advance()
        over_scene = over_scene or (cue.is_running() and hud.visible)
        if cue.was_seen():
            break
        if cue.is_running() and cue.scene.get("clock") > 1.0:
            cue.scene.set("clock", float(cue.scene.get("length")) - 0.1)
    await _frames(30)
    _check(cue.was_seen(), "continuar: la escena de la pasarela corre igual")
    _check(not over_scene and not line_over, "continuar: sin botones ni la intro encima de la escena")
    _check(hud.visible, "continuar: al terminar la escena los botones están en pantalla")
    SceneLoader.intros_enabled = false
