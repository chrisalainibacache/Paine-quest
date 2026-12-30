extends "res://tests/test_case.gd"
## Puertas de los capítulos 1 y 2 con física real (no solo el grafo): con la cápsula de Isabella y la colisión de cada sala,
##  - cada punto de aparición queda fuera de colisión y al llegar NO tiene a mano una puerta (si no, el toque siguiente la devuelve):
##    varias llegadas quedan a 0,4 m de la puerta de vuelta; las cubre la guarda de llegada de SceneLoader (0,8 s sin puertas);
##  - de punta a punta, con SceneLoader real: un toque guardado justo al llegar a la bodega o al pasillo no hace rebotar a Isabella;
##  - desde cada llegada se camina hasta cada puerta de la sala y la puerta gana el foco de ACCIÓN en algún punto a su alcance;
##  - cada puerta lleva a una sala con su punto de llegada, y la sala vecina tiene la puerta de vuelta (salvo atajos de un sentido),
##    con el mismo `lock_id` cuando la de ida lo tiene, y con el origen al revés en los atajos de un sentido;
##  - cada puerta con `requires_flag` tiene en el capítulo algo que pone su bandera.
## Uso: godot --headless --path . -s res://tests/doors_reach_test.gd

const REACH := preload("res://tests/room_reach.gd")
const CHAPTER_DIRS := ["res://levels/station/", "res://levels/tracks/"]
## Como PlayerInteraction: más cerca que esto cuenta aunque Isabella no lo mire.
const CLOSE := 0.45
const FACING := deg_to_rad(80.0)

## Sala -> [{name, target_room, target_spawn, lock_id, one_way, origin, requires_flag, key}]
var _doors := {}
## Banderas «unlocked:*» que algo del capítulo puede poner.
var _setters := {}


func _run() -> void:
    GameState.new_game()
    GameState.give_pistol()
    GameState.set_flag("found:pistol")
    for dir: String in CHAPTER_DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn"):
                await _check_room(dir + file)
    _check_pairs()
    await _no_bounce()
    _finish()


func _check_room(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Node3D
    for latch: BarLatch in room.find_children("*", "BarLatch", true, false):
        GameState.set_flag("unlocked:" + latch.lock_id)   # las puertas se miran con el paso ya abierto; atrancado lo prueba systems_test
    root.add_child(room)
    await _frames(3)
    var name := path.get_file().get_basename()
    var reach := REACH.new(room.get_world_3d().direct_space_state, REACH.room_bounds(room), 1)
    var doors: Array[Door] = []
    for node: Node in room.find_children("*", "Door", true, false):
        var door := node as Door
        if door.target_room.is_empty():
            continue
        doors.append(door)
    _collect(room, path, doors)
    var items: Array[Interactable] = []
    for node: Node in room.find_children("*", "Interactable", true, false):
        items.append(node as Interactable)
    var spawns := room.get_node_or_null("Spawns")
    if spawns == null:
        room.free()
        return
    for spawn: Node3D in spawns.get_children():
        # Llegada: la cápsula cabe y lo primero a mano no es una puerta.
        var fits := reach.flood(spawn.global_position)
        _check(fits, "%s: «%s» no queda dentro de colisión" % [name, spawn.name])
        if not fits:
            continue
        # Los marcadores miran hacia -Z: SceneLoader suma PI al giro del modelo (que mira hacia +Z), así que Isabella mira hacia -Z.
        var facing := -spawn.global_basis.z
        facing = Vector3(facing.x, 0.0, facing.z).normalized()
        SceneLoader.arrival_ms = Time.get_ticks_msec()   # como recién llegada
        var first := _focus_at(items, spawn.global_position, facing)
        SceneLoader.arrival_ms = -100000
        _check(not (first is Door), "%s: al llegar por «%s» no queda a mano la puerta %s (un toque más la devuelve)" % [
            name, spawn.name, first.name if first != null else ""])
        for door in doors:
            var near := reach.points_near(door.global_position, door.reach)
            var wins := false
            for p in near:
                var to := door.global_position - p
                to.y = 0.0
                if _focus_at(items, p, to.normalized() if to.length() > 0.01 else facing) == door:
                    wins = true
                    break
            _check(not near.is_empty(), "%s: desde «%s» se llega caminando a la puerta %s (a %.2f m; alcance %.1f)" % [
                name, spawn.name, door.name, reach.nearest(door.global_position), door.reach])
            _check(wins, "%s: desde «%s», la puerta %s gana el foco de ACCIÓN en algún punto a su alcance" % [name, spawn.name, door.name])
    room.free()
    await _frames(1)


## Cruza de verdad pasillo -> bodega -> pasillo con la puerta de la barra abierta, tocando ACCIÓN justo al terminar cada llegada:
## Isabella debe quedarse en la sala a la que entró.
func _no_bounce() -> void:
    await _start_game("user://doors_reach_test.json")
    GameState.set_flag("unlocked:station_latch_removed")
    for leg: Array in [["res://levels/station/service_corridor.tscn", "from_platform", "DoorToStoreroom", "storeroom.tscn"],
            ["res://levels/station/storeroom.tscn", "from_south_platform", "DoorToCorridor", "service_corridor.tscn"]]:
        SceneLoader.go_to(leg[0], leg[1])
        await _seconds(1.6)
        var door := main.room.find_child(leg[2], true, false) as Door
        _check(door != null, "rebote: existe %s" % leg[2])
        if door == null:
            continue
        main.player.interaction.use(door)
        while not SceneLoader.is_busy():
            await physics_frame
        while SceneLoader.is_busy():
            await physics_frame
        main.player.interaction.queue_use()   # el toque de más, al terminar el fundido
        await _seconds(1.5)
        _check(main.room.scene_file_path.ends_with(leg[3]), "rebote: tras entrar por %s y tocar otra vez, sigue en %s (está en %s)" % [
            leg[2], leg[3], main.room.scene_file_path.get_file()])
        await _close_dialogues()


## Lo que PlayerInteraction elegiría en `p` mirando hacia `forward` (misma fórmula de puntaje).
func _focus_at(items: Array[Interactable], p: Vector3, forward: Vector3) -> Interactable:
    var best: Interactable = null
    var best_score := INF
    for target in items:
        if not target.can_interact():
            continue
        var to := target.global_position - p
        to.y = 0.0
        var d := to.length()
        if d > target.reach:
            continue
        var angle := 0.0 if d < CLOSE else forward.angle_to(to)
        if angle > FACING:
            continue
        var score := d + angle * 0.6 + target.focus_cost()
        if score < best_score:
            best_score = score
            best = target
    return best


func _collect(room: Node, path: String, doors: Array[Door]) -> void:
    var list: Array = []
    for door in doors:
        list.append({"name": String(door.name), "target_room": door.target_room, "target_spawn": door.target_spawn,
            "lock_id": door.lock_id, "one_way": door.one_way, "origin": door.one_way_origin, "requires_flag": door.requires_flag,
            "key": door.key_item != null})
    _doors[path] = list
    for node: Node in room.find_children("*", "Node", true, false):
        for prop in ["lock_id", "flag", "sets_flag", "gives_flag"]:
            var value: Variant = node.get(prop)
            if typeof(value) == TYPE_STRING and not String(value).is_empty() and not (node is Door):
                var flag := String(value)
                _setters[flag if flag.begins_with("unlocked:") else "unlocked:" + flag] = true


func _check_pairs() -> void:
    for path: String in _doors:
        var name := path.get_file().get_basename()
        for d: Dictionary in _doors[path]:
            var target: String = d.target_room
            var inside := false
            for dir: String in CHAPTER_DIRS:
                inside = inside or target.begins_with(dir)
            if not inside:
                continue   # sale a otro capítulo (lo revisa levels_test)
            _check(_doors.has(target), "%s: la puerta %s lleva a una sala que existe (%s)" % [name, d.name, target.get_file()])
            if not _doors.has(target):
                continue
            var back: Dictionary = {}
            for other: Dictionary in _doors[target]:
                if other.target_room == path:
                    back = other
            var spawn_ok := (load(target) as PackedScene).instantiate()
            _check(spawn_ok.get_node_or_null("Spawns/" + String(d.target_spawn)) != null,
                "%s: la puerta %s llega a «%s» de %s" % [name, d.name, d.target_spawn, target.get_file()])
            spawn_ok.free()
            _check(not back.is_empty(), "%s: %s tiene la puerta de vuelta (ambos sentidos)" % [name, target.get_file().get_basename()])
            if back.is_empty():
                continue
            if not String(d.lock_id).is_empty() and (d.requires_flag or d.one_way or d.key):
                _check(back.lock_id == d.lock_id or (not back.requires_flag and not back.one_way and not back.key),
                    "%s: %s y su vuelta en %s comparten lock_id (%s / %s)" % [name, d.name, target.get_file().get_basename(), d.lock_id, back.lock_id])
            if d.one_way and back.one_way:
                _check(d.origin != back.origin, "%s: el atajo %s se abre desde un solo lado (origen opuesto en %s)" % [name, d.name, back.name])
            if d.requires_flag:
                _check(_setters.has("unlocked:" + String(d.lock_id)), "%s: algo del capítulo pone «unlocked:%s» para la puerta %s" % [name, d.lock_id, d.name])
