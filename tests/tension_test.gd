extends "res://tests/test_case.gd"
## Tensión sin agotar (pedido de Chris, 30-12): Skull apura si ella se queda parada y después afloja, los latidos y los avisos de Leo tienen
## pausas, la vibración se puede apagar, los que lanzan traen cosas distintas y los que llevan hacha o tijera pegan, fallan y la sueltan.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/tension_test.gd

const TR := "res://levels/tracks/"
const THROWN := preload("res://actors/enemies/thrown_object.gd")
const DATA := preload("res://data/enemies/stalker.tres")

var player: Player:
    get: return main.player


func _run() -> void:
    await _start_game("user://test_tension.json")
    _vibration()
    await _pressure()
    await _leo_warns()
    await _things_to_throw()
    await _tools()
    _finish()


func _vibration() -> void:
    var before := GameSettings.get_vibration()
    GameSettings.set_vibration(false)
    Sfx._vibrates_until = 0
    Sfx.vibrate(200)
    _check(Sfx._vibrates_until == 0, "vibración apagada: no vibra nada")
    GameSettings.set_vibration(true)
    Sfx.vibrate(200)
    _check(Sfx._vibrates_until > 0, "vibración encendida: vibra")
    var menu := (load("res://ui/options/options_menu.tscn") as PackedScene).instantiate() as OptionsMenu
    root.add_child(menu)
    menu.open()
    var button := menu.get_node("Panel/Layout/Vibration") as Button
    _check(button.text == "VIBRACIÓN: SÍ", "opciones: el botón dice que está encendida (%s)" % button.text)
    button.pressed.emit()
    _check(button.text == "VIBRACIÓN: NO" and not GameSettings.get_vibration(), "opciones: un toque la apaga")
    menu.free()
    GameSettings.set_vibration(before)


## La deja en la vía del convoy con Skull al fondo, ya persiguiendo.
func _with_skull(gap: float) -> Stalker:
    GameState.flags = {"visited:sala_locomotora": true, "unlocked:shed_gate": true, "visited:galpon_carga": true}
    player.health = 100
    GameState.health = 100
    player.controls_locked = false
    SceneLoader._instance._place_room(TR + "convoy_side.tscn", "from_underpass", false)
    await _frames(5)
    for enemy in get_nodes_in_group("enemies"):
        if enemy is Infected:
            enemy.free()
    Pursuit.start(30.0)
    var skull := Pursuit.body()
    while not skull.nav.ready:
        skull.nav.build()
        await _frames(1)
    player.global_position = Vector3(8.0, 0.05, 1.6)
    skull.appear_at(Vector3(8.0 - gap, 0.05, 1.6), 0.2)
    await _frames(30)
    return skull


func _pressure() -> void:
    var skull := await _with_skull(16.0)
    skull.data = DATA.duplicate()
    skull.data.charge_cooldown = 999.0
    skull.data.unseen_speed = skull.data.walk_speed   # lejos y sin verlo anda más rápido: aquí se mide solo el apuro
    skull.attacks.charge_wait = 999.0
    var hurried := 0
    var fast := 0.0
    var first := -1.0
    var calm_after := 0
    for i in 60 * 9:
        player.health = 100
        player.global_position = Vector3(8.0, 0.05, 1.6)
        skull.attacks.charge_wait = 999.0
        await _frames(1)
        if skull.pressure.is_hurrying():
            hurried += 1
            fast = maxf(fast, skull.speed)
            if first < 0.0:
                first = i / 60.0
        elif hurried > 0:
            calm_after += 1
    _check(first > 1.5 and first < 5.0, "quieta: Skull apura a los %.1f s" % first)
    _check(fast > DATA.walk_speed + 0.4 and fast <= DATA.hurry_speed + 0.01 and fast < 3.4, "apurado va a %.2f m/s: más que al paso y menos que ella" % fast)
    _check(hurried / 60.0 <= DATA.hurry_time + 0.1 and calm_after > 60, "el apuro se acaba solo (%.1f s) y queda un descanso (%.1f s)" % [hurried / 60.0, calm_after / 60.0])
    # Latidos: con él cerca suenan, y a los pocos segundos callan.
    skull = await _with_skull(6.0)
    skull.set_physics_process(false)
    skull._enter(Stalker.Phase.HUNT)
    skull.path_left = 4.0
    var beats := 0
    var silent := 0
    var longest := 0
    for i in 60 * 30:
        var before: int = skull.pressure.beats
        skull.pressure.tick(1.0 / 60.0)
        if skull.pressure.beats > before:
            beats += 1
            silent = 0
        silent += 1
        longest = maxi(longest, silent)
    _check(beats >= 12, "con él cerca se oyen latidos (%d en 30 s)" % beats)
    _check(longest / 60.0 >= DATA.heart_rest - 0.5, "entre un tramo de latidos y otro hay calma (%.1f s)" % (longest / 60.0))
    skull.path_left = DATA.heart_from + 2.0
    var far: int = skull.pressure.beats
    for i in 600:
        skull.pressure.tick(1.0 / 60.0)
    _check(skull.pressure.beats == far, "lejos no hay latidos")


func _leo_warns() -> void:
    var skull := await _with_skull(6.0)
    skull.set_physics_process(false)
    var alarm: RefCounted = main.get_node("Pursuit")._leo_alarm
    alarm._body = null
    var leo := get_first_node_in_group("leo") as Node3D
    if leo != null:
        leo.global_position = player.global_position + Vector3(1.0, 0.0, 0.0)
    skull._enter(Stalker.Phase.HUNT)
    var meows := int(Sfx._play_counts.get("meow_alarm", 0))
    var before: int = alarm.calls
    var at: Array[float] = []
    for i in 60 * 60:   # un minuto con él siempre ganando camino
        skull.path_left = 5.4 - fmod(i * 0.01, 3.0)
        var had: int = alarm.calls
        alarm.tick(1.0 / 60.0, skull, player)
        if alarm.calls > had:
            at.append(i / 60.0)
    _check(alarm.calls - before >= 2 and alarm.calls - before <= 4, "Leo avisa pocas veces en un minuto (%d)" % (alarm.calls - before))
    _check(int(Sfx._play_counts.get("meow_alarm", 0)) - meows == alarm.calls - before, "cada aviso trae su maullido")
    var close := INF
    for i in range(1, at.size()):
        close = minf(close, at[i] - at[i - 1])
    _check(close >= 14.9, "entre un aviso y otro queda para respirar (%.1f s)" % close)
    _check(not at.is_empty() and at[0] >= 4.9, "recién llegado Skull, Leo no se atraviesa con el camino")


func _things_to_throw() -> void:
    var seen := {}
    for type_name: String in ["infected_pale", "infected_worker", "infected_police", "infected_firefighter"]:
        var data := load("res://data/enemies/%s.tres" % type_name) as EnemyData
        for kind: String in PackedStringArray([data.throw_kind]) + data.throw_also:
            _check(THROWN.KINDS.has(kind), "%s: «%s» existe" % [type_name, kind])
            seen[kind] = true
    _check(seen.size() == THROWN.KINDS.size(), "entre todos lanzan %d cosas distintas" % seen.size())
    var pick := load("res://actors/enemies/infected_thrower.gd").new() as Node
    var body := Node3D.new()
    var data := load("res://data/enemies/infected_worker.tres") as EnemyData
    var mix := {}
    var steady := true
    for i in 24:
        body.name = "Horde%d" % i
        var first: String = pick._pick(body, data)
        steady = steady and first == pick._pick(body, data)
        mix[first] = true
    _check(steady, "el mismo infectado trae siempre lo mismo")
    _check(mix.size() >= 3, "los obreros no llevan todos lo mismo (%s)" % ", ".join(mix.keys()))
    pick.free()
    body.free()
    var stage := Node3D.new()
    root.add_child(stage)
    for kind: String in THROWN.KINDS:
        var look := THROWN.make_visual(kind)
        stage.add_child(look)
        var triangles := 0
        for mesh: MeshInstance3D in look.find_children("*", "MeshInstance3D", true, false):
            for s in mesh.mesh.get_surface_count():
                triangles += mesh.mesh.surface_get_array_index_len(s) / 3
        _check(triangles > 0 and triangles < 400, "%s liviana: %d triángulos" % [kind, triangles])
    stage.free()


## Hacha y tijera: pega de frente, falla si ella se corre, y un golpe que lo bota se la quita.
func _tools() -> void:
    for tool_name: String in ["axe", "shears"]:
        var tool := load("res://data/enemies/tools/%s.tres" % tool_name)
        var landed := await _swing(tool, 0.0)
        _check(landed == tool.damage, "%s de frente quita %d (%d)" % [tool_name, tool.damage, landed])
        var missed := await _swing(tool, 1.5)
        _check(missed == 0, "%s: si se corre a un lado a tiempo, falla (%d)" % [tool_name, missed])
        var zombie := _armed(tool)
        await _frames(20)
        _check(zombie.is_armed(), "%s: la lleva en la mano" % tool_name)
        zombie._enter(Infected.State.LYING)
        await _frames(5)
        _check(not zombie.is_armed(), "%s: al caer la suelta" % tool_name)
        zombie.queue_free()
        await _frames(40)


func _armed(tool: Resource) -> Infected:
    var zombie := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    zombie.data = load("res://data/enemies/infected_laborer.tres")
    zombie.tool = tool
    zombie.name = "Armado"
    main.room.get_node("Enemies").add_child(zombie)
    zombie.global_position = Vector3(6.0, 0.05, 1.2)
    return zombie


func _swing(tool: Resource, dodge: float) -> int:
    var zombie := _armed(tool)
    player.health = 100
    player._invulnerable_time = 0.0
    player.controls_locked = true
    player.global_position = Vector3(6.0, 0.05, 2.4)
    await _frames(12)
    zombie.model.rotation.y = 0.0
    zombie._cooldown = 0.0
    zombie._enter(Infected.State.ATTACK)
    var steps := 0
    while is_instance_valid(zombie) and zombie.state == Infected.State.ATTACK and steps < 240:
        steps += 1
        if dodge > 0.0 and steps > int(tool.commit_at / tool.rate * 60.0) + 1:
            player.global_position.x = move_toward(player.global_position.x, 6.0 + dodge, 3.8 / 60.0)
        await _frames(1)
    var lost := 100 - player.health
    zombie.queue_free()
    player.controls_locked = false
    await _frames(5)
    return lost
