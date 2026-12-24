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
]

var _player: Player


func _run() -> void:
    LiveCue.enabled = true
    DIRECTOR.enabled = true
    for case: Array in CASES:
        await _case(case)
    await _fuentes()
    await _gate()
    await _cut()
    _finish()


func _enter(room: String, spawn: String, flags: Array, armed := true) -> Node3D:
    if is_instance_valid(main):
        main.queue_free()
        await _frames(3)
    await _start_game("user://live_cue_test.json", armed)
    for flag: String in flags:
        GameState.set_flag(flag)
    if spawn.is_empty():
        var packed := (load(room) as PackedScene).instantiate()
        spawn = String(packed.get_node("Spawns").get_child(0).name)
        packed.free()
    SceneLoader.go_to(room, spawn)
    await _seconds(1.2)
    _player = get_first_node_in_group("player") as Player
    var here := main.get("room") as Node3D
    for foe: Node in get_nodes_in_group("enemies"):
        if here.is_ancestor_of(foe) and foe.get("start_state") != "dying":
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


func _case(case: Array) -> void:
    var label: String = case[2]
    var room: Node3D = await _enter(case[0], case[1], case[3], label != "SceneBoleteria" and label != "Arturo")
    var node := room.get_node("Interactables/" + label)
    if String(case[4]) not in ["", "intro:res://levels/station/platform.tscn"]:   # vacía: la llegada ya cae en la zona que la parte
        _check(not await _starts(node, 1.6), "%s: no parte antes de tiempo" % label)
    if not String(case[4]).is_empty():
        GameState.set_flag(case[4])
    _check(await _starts(node, 4.0), "%s: parte sola" % label)
    if not _running(node):
        return
    var id: String = _reel(node).get("id")
    await _watch(node, label)
    _after(room, label, REEL.read(id), case[5])
    _check(not await _starts(node, 2.0), "%s: no se repite" % label)
    room = await _enter(case[0], case[1], case[3] + case[5] + ([case[4]] if case[4] != "" else []))
    _check(not await _starts(room.get_node("Interactables/" + label), 2.5), "%s: tampoco al volver a la sala" % label)


## El cabo Fuentes: la escena parte al HABLAR, muere en ella y entrega la escopeta una vez.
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
    _after(room, "Fuentes", REEL.read("cumpli"), ["cinematic:cumpli", "found:shotgun", "talked:fuentes", "dying_gave:fuentes"])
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
    room = await _enter("res://levels/station/south_platform.tscn", "from_storeroom", ["beat:paz_1", "beat:paz_2"])
    node = room.get_node("Interactables/SceneManos")
    _check(await _starts(node, 4.0), "Corte: «Las manos» parte")
    _reel(node).set("clock", 8.0)
    await _frames(3)
    SceneLoader.go_to("res://levels/station/storeroom.tscn", "from_corridor")
    await _seconds(1.5)
    _check(Dialogue.holds() == 0 and not (get_first_node_in_group("player") as Player).controls_locked and not GameState.has_flag("cinematic:manos"), "Corte: al cambiar de sala tampoco queda nada tomado")
