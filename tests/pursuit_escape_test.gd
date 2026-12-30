extends SceneTree
## ¿Se alcanza a arrancar de Skull sin balas? El jugador automático parte en un punto al azar de cada sala, sin disparar y con reacción de
## persona (tests/bot/bot_evade.gd), y tiene que llegar a una puerta. Nunca puede quedar arrinconado ni morir partiendo sano.
## Después lo repite partiendo arrinconada, con él encima tapándole todas las salidas: basta con que salga del rincón («rincon»: solo eso).
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/pursuit_escape_test.gd [-- partidas vida rincon]   (SEMILLA=n cambia los puntos)

const BODY := preload("res://tests/bot/bot_body.gd")
const JUDGE := preload("res://tests/bot/bot_judge.gd")
const EVADE := preload("res://tests/bot/bot_evade.gd")
const ENTRIES := preload("res://tests/pursuit_test.gd").ENTRIES
## Segundos que puede durar un escape.
const LIMIT := 45.0
## Cuántas veces se repite una partida perdida, desde el mismo lugar.
const REPLAYS := 6

var failures: Array[String] = []
var body: BODY


func _init() -> void:
    preload("res://tests/mix_wait.gd").every_frame(self)
    _run.call_deferred()


func _check(condition: bool, text: String) -> void:
    print(("  ok  " if condition else "  XX  ") + text)
    if not condition:
        failures.append(text)


func _run() -> void:
    seed(int(OS.get_environment("SEMILLA")) if OS.has_environment("SEMILLA") else 77)
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    LiveCue.enabled = false   # una escena lo hace desaparecer: aquí se mide solo el escape
    SaveSystem.save_path = "user://test_pursuit_escape.json"
    var args := OS.get_cmdline_user_args()
    var games := int(args[0]) if args.size() > 0 else 6
    var health := int(args[1]) if args.size() > 1 else 100
    body = BODY.new(self, JUDGE.new())
    body.fights = false
    body.assisted = false
    if args.size() < 3:
        await _all(games, health, false)
    if args.size() != 2:
        await _all(games, health, true)
    SaveSystem.delete_save()
    print("RESULTADO: %s (%d fallas)" % ["OK" if failures.is_empty() else "ERROR", failures.size()])
    quit(0 if failures.is_empty() else 1)


func _all(games: int, health: int, cornered: bool) -> void:
    var clean := 0
    var total := 0
    for entry: Array in ENTRIES:
        await _restart()
        var hits := 0
        var here := 0
        var worst := ""
        for i in games:
            var result := await _escape(entry[0], entry[1], health, cornered)
            total += 1
            hits += result.hits
            here += int(result.out and result.hits == 0)
            if result.dead:
                await _restart()
            if not result.out and await _is_trap(entry, health, cornered, result):
                worst += " %s desde %s" % ["muere" if result.dead else "no sale", result.from]
        clean += here
        _check(worst.is_empty(), "%s %s: %s siempre (%d de %d sin que la toque, %.1f golpes por vez)%s" % [entry[0], entry[1], "arrinconada, se zafa" if cornered else "sale", here, games, float(hits) / games, worst])
    if not cornered:
        _check(clean >= total * 0.75, "Tres de cada cuatro veces se arranca sin un rasguño (%d de %d)" % [clean, total])


## Un encierro de verdad se repite siempre desde el mismo lugar (los que hubo mataban 12 de 12 veces). Perder una vez entre cientos es jugar
## mal, no una trampa: se repite la misma partida, con los dos donde mismo, y basta con que vuelva a pasar una vez para que falle.
func _is_trap(entry: Array, health: int, cornered: bool, first: Dictionary) -> bool:
    for i in REPLAYS:
        var again := await _escape(entry[0], entry[1], health, cornered, first)
        if again.dead:
            await _restart()
        if not again.out:
            return true
    print("      (%s desde %s: perdió una vez y no se repite en %d)" % [entry[0], first.from, REPLAYS])
    return false


func _restart() -> void:
    GameState.new_game()
    GameState.set_flag("salinas:muerto")   # mientras vive, en el galpón Skull no entra (salinas_flow.gd)
    GameState.set_flag("unlocked:shed_gate")
    change_scene_to_file("res://main.tscn")
    await physics_frame
    while body.main() == null or body.room() == null:
        await physics_frame
    for i in 40:
        await physics_frame


func _escape(room: String, spawn: String, health: int, cornered := false, same := {}) -> Dictionary:
    for flag in [Pursuit.MODE, Pursuit.WAIT]:
        GameState.flags.erase(flag)
    SceneLoader._instance.busy = false
    SceneLoader._instance._place_room("res://levels/tracks/%s.tscn" % room, spawn, false)
    for i in 4:
        await physics_frame
    for enemy: Node in body.room().find_children("*", "CharacterBody3D", true, false):
        if enemy is Infected:   # también los de emboscada, que todavía no están en el grupo: aquí ella no puede disparar
            enemy.free()
    var isabella := body.player()
    var pursuit: Pursuit = current_scene.get_node("Pursuit")
    isabella.health = health
    GameState.health = health
    while not pursuit.nav.ready:
        await physics_frame
    var entry := pursuit._marker().origin
    body._refresh_nav()
    var cells: Array = body._nav._ids.values()
    var from := entry
    while from.distance_to(entry) < 3.0:
        from = body._nav._astar.get_point_position(cells[randi() % cells.size()])
    var yaw := randf() * TAU
    if not same.is_empty():
        from = same.start
        yaw = same.yaw
    var begins := from
    isabella.global_position = from + Vector3.UP * 0.05
    isabella.model.rotation.y = yaw
    Pursuit.start(0.1)
    while EVADE.stalker() == null:
        await body.tick()
    await body.seconds(0.4)
    if cornered:
        from = await _corner(isabella, same)
    var exits: Array[Door] = []
    for door: Door in body.room().find_children("*", "Door", true, false):
        if not door.is_bolted() and (not door.is_locked() or (door.one_way and door.one_way_origin)):
            exits.append(door)
    var start := body.frames
    var left := health
    var out := {"hits": 0, "out": false, "dead": false, "from": from.snapped(Vector3.ONE * 0.1), "start": from if cornered else begins, "yaw": yaw,
        "him": EVADE.stalker().global_position if EVADE.stalker() != null else Vector3.ZERO}
    while body.frames - start < LIMIT * 60.0 and isabella.is_alive() and not out.out:
        var door := _best(exits)
        if door == null:
            break
        if OS.has_environment("TRAZA"):
            var s := EVADE.stalker()
            print("    %.1f isa %s vida %d -> %s | skull %s %s cede %s" % [(body.frames - start) / 60.0, isabella.global_position.snapped(Vector3.ONE * 0.01), isabella.health, door.name, Stalker.Phase.keys()[s.phase] if s else "no", s.global_position.snapped(Vector3.ONE * 0.01) if s else Vector3.ZERO, s.way_out.goal if s else Vector3.ZERO])
        var arrived := await body.walk_to(body._nav.spots_for(door, isabella.global_position)[0], 1.5)
        if isabella.health < left:
            out.hits += 1
            left = isabella.health
        if cornered and isabella.is_alive() and body.is_free() and _is_clear(isabella):
            out.out = true   # salió del rincón: el resto del escape lo mide la otra manera
            continue
        if arrived or (isabella.interaction.focus is Door and isabella.interaction.focus in exits and body.is_free()):
            var held := true
            for i in 12:   # lo que demora en tocar el botón
                await body.tick()
                held = held and body.is_free()
            out.out = held and isabella.is_alive()
    body.release_all()
    out.dead = not isabella.is_alive()
    return out


func _is_clear(isabella: Player) -> bool:
    var skull := EVADE.stalker()
    return skull == null or (skull.global_position.distance_to(isabella.global_position) > 3.0 and skull.way_out.leaves_way(skull.global_position))


## Lo peor que puede pasar: ella contra un muro o entre las cosas, y Skull encima cortándole el paso a todas las puertas.
func _corner(isabella: Player, same := {}) -> Vector3:
    var skull := EVADE.stalker()
    while skull.phase != Stalker.Phase.HUNT:
        await body.tick()
    if not same.is_empty():
        isabella.global_position = same.start + Vector3.UP * 0.05
        skull.global_position = same.him
        skull.face(same.start - same.him)
        return same.start
    var cells: Array = body._nav._ids.values()
    cells.shuffle()
    for id: int in cells:
        var spot: Vector3 = body._nav._astar.get_point_position(id)
        isabella.global_position = spot + Vector3.UP * 0.05
        for at: Vector3 in skull.nav.around(spot, 1.2):
            if at.distance_to(spot) > 0.95 and skull.nav.clear_line(at, skull.nav.astar.get_point_position(skull.nav.nearest(spot)), false) and not skull.way_out.leaves_way(at):
                skull.global_position = at
                skull.face(spot - at)
                return spot
    return isabella.global_position


## La salida más conveniente: cerca de ella y sin pasar al lado de él.
func _best(exits: Array[Door]) -> Door:
    var him := EVADE.stalker().global_position if EVADE.stalker() != null else Vector3.INF
    body._refresh_nav()
    body._nav.fear(him, 3.0)
    var best: Door = null
    var cost := INF
    for door in exits:
        var spots := body._nav.spots_for(door, body.player().global_position)
        if spots.is_empty():
            continue
        var points := body._nav.path(body.player().global_position, spots[0])
        var sum := 0.0
        for i in range(1, points.size()):
            var near := points[i].distance_to(him)
            sum += points[i - 1].distance_to(points[i]) * (4.0 if near < 2.4 else 1.0)
            if near < 0.95:
                sum += 20.0   # por ahí no se pasa: está él, y su cuerpo choca
        if spots[0].distance_to(him) < 1.3:
            sum += 20.0   # está parado en esa puerta
        if sum < cost:
            cost = sum
            best = door
    return best
