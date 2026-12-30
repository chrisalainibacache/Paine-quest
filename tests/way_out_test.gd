extends "res://tests/test_case.gd"
## Que se entienda por dónde seguir en el capítulo 2, del galpón de carga a la casa de cambios, jugando por primera vez y con Skull detrás:
## la salida se ve en pantalla, Leo muestra el camino, la puerta que devuelve no se abre a la carrera y él no llega antes de tiempo.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/way_out_test.gd

const TR := "res://levels/tracks/"
const LEO := preload("res://actors/companion/leo.gd")
const SEEN := {"visited:sala_locomotora": true, "unlocked:shed_gate": true, "salinas:muerto": true, "cinematic:no_mires": true, "beat:no_mires": true, "stalker:mode": "hunt"}
## Sala, llegada, puerta por la que se sigue y cuántos metros se puede caminar sin haberla visto.
const DOORS := [["pasarela_convoy", "from_shed", "ToDrain", 0.0], ["cuarto_drenaje", "from_walkway", "ToUnderpass", 3.5],
    ["underpass", "from_drain", "ToSwitchHouse", 0.0], ["underpass", "from_convoy", "ToSwitchHouse", 2.5], ["switch_house", "from_underpass", "ToWagon", 2.5]]
## Sala, llegada, sala de adelante y puerta: donde Leo corre adelante.
const LEADS := [["convoy_side", "from_wagon", "galpon_carga", "ToShed"], ["galpon_carga", "from_convoy", "pasarela_convoy", "ToWalkway"],
    ["pasarela_convoy", "from_shed", "cuarto_drenaje", "ToDrain"], ["cuarto_drenaje", "from_walkway", "underpass", "ToUnderpass"],
    ["underpass", "from_drain", "switch_house", "ToSwitchHouse"]]

var player: Player:
    get: return main.player
var leo: Node3D:
    get: return get_first_node_in_group("leo") as Node3D


func _run() -> void:
    await _start_game("user://test_way_out.json")
    for way: Array in DOORS:
        await _sees_the_door(way)
    await _sees_the_stairs()
    for way: Array in LEADS:
        await _leo_leads(way)
    await _leo_follows_once_known()
    await _he_gives_time()
    await _middle_door()
    _finish()


func _go(room: String, spawn: String, flags := {}) -> void:
    while SceneLoader.is_busy():
        await _frames(1)
    GameState.flags = SEEN.duplicate()
    GameState.flags.merge(flags, true)
    player.health = 100
    GameState.health = 100
    player.controls_locked = false
    player.knockdown.stop(player)
    SceneLoader._instance._place_room(TR + room + ".tscn", spawn, false)
    await _frames(6)
    for enemy in get_nodes_in_group("enemies"):
        if enemy is Infected:
            enemy.free()


## Que Skull no entre a molestar mientras se mide otra cosa.
func _keep_him_out(on: bool) -> void:
    Pursuit._holds.clear()
    if on:
        Pursuit._holds["prueba"] = true


func _door(name: String) -> Node3D:
    return main.room.get_node("Interactables/" + name) as Node3D


## Un punto está en la pantalla del teléfono y nada sólido lo tapa.
func _on_screen(at: Vector3) -> bool:
    var camera: Camera3D = main.room.get_active_camera()
    var local := camera.global_transform.affine_inverse() * at
    var half := tan(deg_to_rad(camera.fov) * 0.5)
    if local.z > -0.3 or absf(local.y / local.z) > half * 0.95 or absf(local.x / local.z) > half * 16.0 / 9.0 * 0.95:
        return false
    var ray := PhysicsRayQueryParameters3D.create(camera.global_position, at, 1)
    ray.exclude = [player.get_rid()]
    var hit := root.world_3d.direct_space_state.intersect_ray(ray)
    return hit.is_empty() or (hit["position"] as Vector3).distance_to(at) < 0.8


func _put(at: Vector3) -> void:
    player.global_position = at
    player.velocity = Vector3.ZERO
    await _frames(6)


# --- La salida se ve ---------------------------------------------------------------------------------------------------------

func _sees_the_door(way: Array) -> void:
    await _go(way[0], way[1])
    _keep_him_out(true)
    var from := player.global_position
    var to := _door(way[2]).global_position
    var walked := 0.0
    while walked < from.distance_to(to) - 1.0 and not _on_screen(to + Vector3.UP * 1.1):
        walked += 0.5
        await _put(from.move_toward(Vector3(to.x, from.y, to.z), walked))
    _check(walked <= way[3], "%s, desde %s: %s sale en pantalla a los %.1f m (máx. %.1f)" % [way[0], way[1], way[2], walked, way[3]])


## Vuelve el control después de «El tope»: la escalera está cerca, de frente y en pantalla.
func _sees_the_stairs() -> void:
    await _go("galpon_carga", "from_convoy", {"salinas:muerto": false})
    GameState.flags.erase("salinas:muerto")
    var flow: Node = main.room.get_node("SalinasFlow")
    flow.call("start_tope", player)
    await _frames(60)
    flow.get_node("Tope").set("clock", 29.8)
    while not GameState.has_flag("salinas:muerto"):
        await process_frame
    # El mismo cuadro en que termina: la cámara ya es la de ese lado (si no, se veía un instante el vagón sin nadie).
    _check(main.room.get_active_camera() == root.get_camera_3d() and _on_screen(player.global_position + Vector3.UP), "galpón: al volver el control se ve a Isabella")
    await _frames(6)
    var foot := Vector3(-6.4, 0.3, -1.9)
    var to := foot - player.global_position
    to.y = 0.0
    var facing := player.model.global_basis.z
    _check(to.length() < 3.5, "galpón: al volver el control la escalera queda a %.1f m (máx. 3,5)" % to.length())
    _check(facing.dot(to.normalized()) > 0.8, "galpón: Isabella mira hacia la escalera (%.2f)" % facing.dot(to.normalized()))
    _check(_on_screen(foot), "galpón: el pie de la escalera se ve en pantalla")
    _check(_on_screen(Vector3(-4.0, 1.6, -1.9)), "galpón: se ve por dónde sube")


# --- Leo va adelante ---------------------------------------------------------------------------------------------------------

func _route() -> Node3D:
    return main.room.get_node_or_null("WayOut") as Node3D


func _leo_leads(way: Array) -> void:
    await _go(way[0], way[1])
    _keep_him_out(true)
    GameState.set_flag("stalker:mode", "hunt")   # que no haya entrado todavía no quita que venga
    var route := _route()
    _check(route != null, "%s: tiene marcado por dónde se arranca" % way[0])
    if route == null:
        return
    var points: PackedVector3Array = route.call("points")
    var end := points[points.size() - 1]
    _check(end.distance_to(_door(way[3]).global_position) < 1.6, "%s: el camino termina en %s (%.1f m)" % [way[0], way[3], end.distance_to(_door(way[3]).global_position)])
    await _frames(150)
    var ahead := leo.global_position.distance_to(player.global_position)
    _check(float(route.call("along", leo.global_position)) > float(route.call("along", player.global_position)) + 1.0 and ahead > 1.0,
        "%s: Leo corre adelante y la espera (a %.1f m)" % [way[0], ahead])
    # Isabella recorre el camino entero caminando rápido: Leo siempre va delante y llega primero.
    var last := 0
    for i in points.size():
        player.global_position = points[i] + Vector3.UP * 0.05
        player.velocity = Vector3.ZERO
        await _frames(6)
        if i > 8 and float(route.call("along", leo.global_position)) < float(route.call("along", player.global_position)) - 1.0:
            last += 1
    await _frames(90)
    _check(leo.global_position.distance_to(end) < 1.2, "%s: Leo llega a la salida (quedó a %.1f m; %d tramos atrás)" % [way[0], leo.global_position.distance_to(end), last])


## Ya pasó por ahí: Leo la sigue como siempre y no dice nada.
func _leo_follows_once_known() -> void:
    await _go("pasarela_convoy", "from_shed", {"visited:cuarto_drenaje": true})
    _keep_him_out(true)
    await _frames(150)
    _check(leo.global_position.distance_to(player.global_position) < 2.0 and not bool(leo.call("is_leading")), "camino conocido: Leo la sigue como siempre")


# --- El tiempo ----------------------------------------------------------------------------------------------------------------

## Después de «El tope» Skull se demora lo mismo, viniera como viniera, y alcanza para subir y salir.
func _he_gives_time() -> void:
    for before: Array in [["hunt", 0.0], ["lost", 0.3], ["lost", 30.0]]:
        await _go("galpon_carga", "from_convoy", {"stalker:mode": before[0], "stalker:wait": before[1]})
        GameState.flags.erase("salinas:muerto")
        _keep_him_out(false)
        var flow: Node = main.room.get_node("SalinasFlow")
        flow.set("step", 0)
        await _frames(10)
        GameState.set_flag("stalker:wait", before[1] if before[0] == "lost" else GameState.get_flag("stalker:wait", 0.0))
        flow.set("step", 3)
        flow.call("_on_tope", true)
        var points: PackedVector3Array = _route().call("points") if _route() != null else PackedVector3Array()
        var meters := player.global_position.distance_to(points[0]) if not points.is_empty() else 0.0
        for i in range(1, points.size()):
            meters += points[i].distance_to(points[i - 1])
        var seconds := 0.0
        while seconds < 40.0 and not (is_instance_valid(Pursuit.body()) and Pursuit.body().visible):
            await _frames(6)
            seconds += 0.1
        _check(seconds >= 14.0 and seconds <= 30.0, "galpón (%s, %.1f s): Skull entra a los %.1f s de volver el control" % [before[0], before[1], seconds])
        _check(meters > 0.0 and meters / 2.2 < seconds - 4.0, "galpón: subir y salir son %.1f m, alcanza de sobra" % meters)


# --- La puerta del medio ------------------------------------------------------------------------------------------------------

func _tick_dialogues() -> void:
    for i in 60:
        await _frames(2)
        if Dialogue.is_speaking():
            Dialogue.advance()
        elif i > 10:
            return


## En la pasarela, la puerta que devuelve al tren tiene cerrojo: no se abre con él detrás, ni antes de conocer el camino.
func _middle_door() -> void:
    await _go("pasarela_convoy", "from_shed")
    _keep_him_out(true)
    var hub := _door("ToHub") as Door
    _check(hub.has_method("is_bolted"), "pasarela: la puerta del medio tiene cerrojo")
    if not hub.has_method("is_bolted"):
        return
    _check(hub.is_locked(), "pasarela: la puerta del medio no se abre con Skull detrás")
    hub.interact(player)
    await _tick_dialogues()
    _check(main.room.name == "ConvoyWalkway" and not SceneLoader.is_busy() and not GameState.has_flag("one_way_open:tracks_shortcut_walkway"), "pasarela: insistir en ella no la abre")
    _check(not (_door("ToDrain") as Door).is_locked() and not (_door("ToShed") as Door).is_locked(), "pasarela: las otras dos siguen abiertas")
    GameState.set_flag("stalker:mode", "lost")
    _check(hub.is_locked(), "pasarela: sin conocer lo de adelante tampoco se vuelve por ahí")
    GameState.set_flag("visited:cuarto_drenaje")
    _check(not hub.is_locked() or (hub.one_way and hub.one_way_origin and not bool(hub.call("is_bolted"))), "pasarela: después queda de atajo")
    GameState.set_flag("stalker:mode", "hunt")
    _check(bool(hub.call("is_bolted")), "pasarela: y con él detrás, no")
    GameState.set_flag("one_way_open:tracks_shortcut_walkway")
    _check(not hub.is_locked(), "pasarela: una vez abierta, abierta queda")
