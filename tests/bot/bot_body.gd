extends RefCounted
## Cuerpo del jugador automático: juega con los mismos controles del teléfono (stick, ACCIÓN, APUNTAR y DISPARAR), pasa los
## mensajes y contesta las preguntas. No decide adónde ir (bot_brain.gd) ni juzga lo que pasa (bot_judge.gd).

const NAV := preload("res://tests/bot/bot_nav.gd")
const FIGHT := preload("res://tests/bot/bot_fight.gd")
const EVADE := preload("res://tests/bot/bot_evade.gd")
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_back"]
## Cuadros sin avanzar que cuentan como «topada».
const WEDGED := 45

var tree: SceneTree
var judge: RefCounted
var fight: FIGHT
var evade: EVADE
## Con false huye en vez de pelear (salvo que la acorralen).
var fights := true
## Con false nadie le repone la vida (para probar la muerte).
var assisted := true
## Qué contesta a una pregunta: texto -> índice (por defecto la primera opción).
var answer := func(_question: String) -> int: return 0
var frames := 0
## La última caminata la cortó un infectado atravesado (no un mueble ni un muro).
var barred := false
## Foto del avance justo al tocar ACCIÓN (antes hubo caminata y quizás balazos).
var at_tap := {}
var _nav := NAV.new()
var _nav_room: Node
var _nav_key := ""
var _tapped := {}
var _said := ""


func _init(scene_tree: SceneTree, new_judge: RefCounted) -> void:
    tree = scene_tree
    judge = new_judge
    fight = FIGHT.new(self)
    evade = EVADE.new(self)


## La partida en curso (null en el título o en el fin de capítulo).
func main() -> Node:
    var scene := tree.current_scene
    return scene if scene != null and is_instance_valid(scene) and scene.has_method("retry") else null


func player() -> Player:
    var game := main()
    return game.player if game != null and is_instance_valid(game.player) else null


func room() -> Room:
    var game := main()
    if game == null or game.loader == null or not is_instance_valid(game.loader.room):
        return null
    return game.loader.room


func room_name() -> String:
    var current := room()
    return current.scene_file_path.get_file().get_basename() if current != null else ""


## Un cuadro de juego: aquí se pasan los mensajes y se mira todo.
func tick() -> void:
    await tree.physics_frame
    frames += 1
    for action: StringName in _tapped.keys():
        _tapped[action] -= 1
        if _tapped[action] <= 0:
            Input.action_release(action)
            _tapped.erase(action)
    SceneLoader.arrival_ms = -100000   # la guarda de llegada mide tiempo real y la prueba corre acelerada
    if Dialogue.is_speaking():
        _talk()
    else:
        _said = ""
        if frames % 30 == 0:
            _skip_video()
            _close_bag()
        _take_offer()
    evade.watch()
    judge.watch(self)


## Lo que se ofrece solo unos segundos (la hoja del teniente) se toma al tiro, como lo haría cualquiera: yendo a lo suyo dejaba pasar los
## 8 segundos, y nunca vio que ese botón dejaba a Isabella sin controles (dev-49).
func _take_offer() -> void:
    var isabella := player()
    if isabella == null or not is_free():
        return
    var offer := isabella.interaction.focus
    if offer != null and (offer.get_script() as Script).resource_path.ends_with("take_sheet.gd"):
        tap(&"interact")


func tap(action: StringName) -> void:
    Input.action_press(action)
    _tapped[action] = 2


func release_all() -> void:
    for action in MOVES:
        Input.action_release(action)
    Input.action_release(&"aim")


## Salta el video de apertura con un toque, como el jugador apurado (el video corre en tiempo real y la prueba, acelerada).
func _skip_video() -> void:
    if main() == null:
        return
    for child in main().loader.get_children():
        if child is VideoCinematic:
            for pressed: bool in [true, false]:
                var touch := InputEventScreenTouch.new()
                touch.position = Vector2(640, 360)
                touch.pressed = pressed
                Input.parse_input_event(touch)


## Recoger algo sin espacio abre la mochila para botar algo: la cierra (bot_brain decide qué sacar).
func _close_bag() -> void:
    var menu: Node = tree.get_first_node_in_group("inventory_menu")
    if menu != null and menu.is_open():
        menu.close()


## Lee lo que hay en pantalla y lo pasa.
func _talk() -> void:
    release_all()
    var box := Dialogue._instance
    if box._asking:
        var question: String = box.text.text
        judge.heard(question, self)
        Dialogue.choose(clampi(answer.call(question), 0, box.choices.get_child_count() - 1))
        return
    if box.box.visible:
        var line: String = (box.speaker.text.capitalize() + ": " if box.speaker.visible else "") + box.text.text
        if line != _said:
            _said = line
            judge.heard(line, self)
    Dialogue.advance()


## Espera a que Isabella pueda moverse (sin mensaje, cambio de sala ni escena). Falso si pasa el límite o si ya no hay partida.
func wait_free(seconds: float = 45.0) -> bool:
    release_all()
    for i in int(seconds * 60.0):
        if main() == null:
            return false
        if is_free():
            return true
        await tick()
    return false


## En el suelo tras un golpe de Skull tampoco: contaba ese rato como «trabada contra algo» y, al pararse, sacaba la pistola en vez de arrancar.
func is_free() -> bool:
    var isabella := player()
    return isabella != null and room() != null and isabella.is_alive() and not isabella.is_down() and not isabella.controls_locked and not SceneLoader.is_busy() \
            and not Dialogue.is_open() and not isabella.interaction.busy and not tree.paused and main().loader.fade.color.a < 0.3


## Por qué no se puede mover (para el informe).
func why_stuck() -> String:
    var isabella := player()
    if isabella == null:
        return "sin partida"
    return "controles=%s sala=%s mensaje=%s escenas=%d acción=%s pausa=%s video=%s viva=%s" % [not isabella.controls_locked, not SceneLoader.is_busy(),
        Dialogue.is_speaking(), Dialogue.holds(), isabella.interaction.busy, tree.paused, isabella.cinematic_immune, isabella.is_alive()]


func seconds(time: float) -> void:
    for i in int(time * 60.0):
        await tick()


# --- Caminar -----------------------------------------------------------------------------------------------------------

func _refresh_nav() -> bool:
    var key := "%s|%s" % [room_name(), GameState.has_flag("unlocked:station_latch_removed")]
    if _nav_room == room() and _nav_key == key and _nav.distance(player().global_position, player().global_position) == 0.0:
        return true
    _nav_room = room()
    _nav_key = key
    return _nav.build(room(), player().global_position)


## Empuja el stick en una dirección del mundo, con la referencia de cámara que usa Isabella.
func steer(direction: Vector3, strength: float) -> void:
    var isabella := player()
    if isabella._camera == null:
        return
    var axes: Basis = isabella._reference if isabella._reference_locked else Player._flat_basis(isabella._camera.global_basis)
    var stick := Vector2(direction.dot(axes.x), direction.dot(axes.z)).normalized() * strength
    for action in MOVES:
        Input.action_release(action)
    if absf(stick.x) > 0.01:
        Input.action_press(&"move_right" if stick.x > 0.0 else &"move_left", absf(stick.x))
    if absf(stick.y) > 0.01:
        Input.action_press(&"move_back" if stick.y > 0.0 else &"move_forward", absf(stick.y))


## Camina hasta `goal`. Falso si no hay camino, si se topa varias veces o si algo la sacó de la sala.
func walk_to(goal: Vector3, limit: float = 40.0) -> bool:
    if not await wait_free() or not _refresh_nav():
        return false
    var here := room()
    var points := _nav.path(player().global_position, goal)
    var next := 0
    var still := 0
    var bumps := 0
    var left := int(limit * 60.0)
    var last := player().global_position
    barred = false
    while left > 0:
        await tick()
        left -= 1
        if room() != here or player() == null or not player().is_alive():
            release_all()
            return false
        if not is_free():
            release_all()
            still = 0
            continue
        if await fight.run():
            points = _nav.path(player().global_position, goal)
            next = 0
        var at := player().global_position
        while next < points.size() - 1 and _flat(at, points[next]) < 0.4:
            next += 1
        if next >= points.size() - 1 and (points.is_empty() or _flat(at, points[-1]) < 0.12):
            release_all()
            return not points.is_empty()
        var to := points[next] - at
        to.y = 0.0
        if EVADE.is_chased():
            if left % 18 == 0:
                _nav.fear(EVADE.stalker().global_position, EVADE.berth())
                points = _nav.path(at, goal)
                next = 0
            to = evade.adjust(at, to, _nav.free_run)
        steer(to.normalized(), 1.0 if _flat(at, points[-1]) > 0.8 else 0.5)
        still = still + 1 if _flat(at, last) < 0.004 else 0
        last = at
        if still > WEDGED:
            still = 0
            bumps += 1
            var hit := player().get_last_slide_collision()
            barred = not fight.threats(1.5).is_empty() or (hit != null and hit.get_collider() is Infected)
            if barred and not fights:   # arrancaba, pero no hay por dónde: pelea
                fights = true
                await fight.run()
                fights = false
            if bumps > 5:
                release_all()
                if OS.has_environment("PASOS"):
                    print("      topada en %s hacia %s (meta %s) contra %s, %s" % [at, points[next], goal, hit.get_collider().get_path() if hit != null else "nada", tree.get_nodes_in_group("enemies").map(func(e: Node) -> String: return "%s %s %s" % [e.name, Infected.State.keys()[e.state] if e is Infected else "", e.global_position])])
                return false
            var aside := to.normalized().rotated(Vector3.UP, (PI / 2.0) * (1.0 if bumps % 2 == 0 else -1.0))
            for i in 18:
                if is_free():
                    steer(aside, 1.0)
                await tick()
            if room() == here:
                _nav.build(here, player().global_position)
                points = _nav.path(player().global_position, goal)
                next = 0
    release_all()
    return false


static func _flat(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x - b.x, a.z - b.z).length()


# --- Usar cosas --------------------------------------------------------------------------------------------------------

## Camina hasta un objeto, lo mira y toca ACCIÓN. Falso si nunca logró tenerlo a mano.
func use(target: Interactable) -> bool:
    if not await wait_free() or not is_instance_valid(target) or not _refresh_nav():
        return false
    var here := room()
    var spots := _nav.spots_for(target, player().global_position)
    if spots.is_empty() and OS.has_environment("PASOS"):
        print("      no: %s, ningún lugar (cerca hay %d)" % [target.name, _nav.spots(target.global_position, target.reach * 0.85).size()])
    for spot in spots:
        if not await walk_to(spot):
            if room() != here:
                return false
            continue
        for i in 50:
            if not is_free() or not is_instance_valid(target):
                break
            if player().interaction.focus == target:
                break
            var to := target.global_position - player().global_position
            to.y = 0.0
            steer(to.normalized(), 0.45)
            await tick()
        release_all()
        if is_free() and is_instance_valid(target) and player().interaction.focus == target:
            at_tap = judge.photo()
            tap(&"interact")
            await tick()
            await tick()
            return true
        if OS.has_environment("PASOS") and is_instance_valid(target):
            print("      no: %s desde %s, foco %s, %s" % [target.name, spot, player().interaction.focus.name if player() != null and player().interaction.focus != null else "nada", why_stuck()])
        if not await wait_free() or not is_instance_valid(target) or room() != here:
            return false
    return false


func can_reach(target: Interactable) -> bool:
    return _refresh_nav() and not _nav.spots_for(target, player().global_position).is_empty()


func distance_to(target: Node3D) -> float:
    return _nav.distance(player().global_position, target.global_position) if _refresh_nav() else INF
