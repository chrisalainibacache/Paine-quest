extends "res://tests/test_case.gd"
## Recargar no deja clavada a Isabella: camina (sin trotar) mientras dura, también con APUNTAR apretado, los pies no patinan, puede darse vuelta y
## las balas no se pierden ni se duplican si algo la interrumpe.
## Uso: godot --headless --path . -s res://tests/reload_test.gd

const PISTOL := preload("res://data/items/pistol.tres")
const LONG: PackedStringArray = ["res://data/items/mauser.tres", "res://data/items/shotgun.tres"]
const SPOT := Vector3(1.0, 0.05, 2.2)   # lugar despejado del andén (el mismo de smoke_test)

var player: Player
var combat: Node
var skeleton: Skeleton3D


func _run() -> void:
    await _start_game("user://test_reload.json")
    player = main.player
    combat = player.combat
    for enemy in get_nodes_in_group("enemies"):
        enemy.free()
    await _frames(5)
    skeleton = player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    for path: String in ["res://data/items/pistol.tres"] + Array(LONG):
        await _walks(load(path) as ItemData, false)
        await _walks(load(path) as ItemData, true)
    _equip(PISTOL)
    await _no_sliding()
    await _quick_turn()
    await _plants_again()
    await _bites()
    await _ammo_when_interrupted()
    _finish()


func _release_all() -> void:
    for action in [&"move_left", &"move_right", &"move_forward", &"move_back", &"aim", &"fire"]:
        Input.action_release(action)


func _place() -> void:
    _release_all()
    player.global_position = SPOT
    player.reset_motion()
    player._speed = 0.0
    player.model.rotation.y = PI   # hacia donde hay más andén por delante
    player.health = Player.MAX_HEALTH
    combat.cancel_actions()
    await _seconds(0.3)


func _equip(item: ItemData) -> void:
    if GameState.inventory.count_of(item) == 0:
        GameState.inventory.add(item, 1)
    GameState.inventory.take(item.weapon.ammo_item, 999)
    GameState.inventory.add(item.weapon.ammo_item, 12)
    GameState.equip(item)
    combat.sync_from_state()
    _empty()


func _empty() -> void:
    combat.clip = 0
    GameState.clip = 0


func _reserve() -> int:
    return GameState.inventory.count_of(combat.weapon.ammo_item)


func _press_toward(world_dir: Vector3, strength := 1.0) -> void:
    var basis := Player._flat_basis(player._camera.global_basis)
    var stick := Vector2(basis.x.dot(world_dir), basis.z.dot(world_dir)).normalized() * strength
    for pair: Array in [[&"move_left", -stick.x], [&"move_right", stick.x], [&"move_forward", -stick.y], [&"move_back", stick.y]]:
        if pair[1] > 0.0:
            Input.action_press(pair[0], pair[1])
        else:
            Input.action_release(pair[0])


## Se le acaban las balas, parte la recarga y empuja el stick a fondo: avanza caminando.
func _walks(item: ItemData, aim_held: bool) -> void:
    _equip(item)
    await _place()
    var label := "%s%s" % [item.weapon.resource_path.get_file().get_basename(), " con APUNTAR apretado" if aim_held else ""]
    if aim_held:
        Input.action_press(&"aim")
        await _seconds(0.3)
    var before := _reserve()
    combat._start_reload()
    var from := player.global_position
    var top := 0.0
    _press_toward(player.get_forward())
    var walked := false
    while combat.reloading:
        await physics_frame
        top = maxf(top, player.get_speed())
        walked = walked or player.get_current_animation() == "Walk"
    var gone := player.global_position - from
    gone.y = 0.0
    _release_all()
    var needed: float = Player.WALK_SPEED * (item.weapon.reload_time - 0.35)
    _check(gone.length() >= needed, "%s: recargando camina %.2f m (al menos %.2f)" % [label, gone.length(), needed])
    _check(top <= Player.WALK_SPEED + 0.01, "%s: recargando no trota (%.2f m/s)" % [label, top])
    _check(walked, "%s: recargando mueve las piernas" % label)
    _check(combat.clip == mini(before, item.weapon.clip_size) and _reserve() == before - combat.clip, "%s: entran las balas justas (%d de %d)" % [label, combat.clip, before])


## El pie de apoyo patina lo mismo que al caminar sin recargar: las piernas van al ritmo del camino.
func _no_sliding() -> void:
    var plain := await _slide(false)
    var loading := await _slide(true)
    _check(loading < plain + 0.12, "recargando el pie de apoyo no patina más que al caminar (%.2f m por metro; sin recargar %.2f)" % [loading, plain])


## Metros que se corre el pie más bajo por cada metro que avanza el cuerpo.
func _slide(loading: bool) -> float:
    _empty()
    await _place()
    if loading:
        combat._start_reload()
    _press_toward(player.get_forward(), 1.0 if loading else 0.5)
    await _seconds(0.45)
    var feet := [skeleton.find_bone("LeftToes"), skeleton.find_bone("RightToes")]
    var last: Array[Vector3] = [Vector3.INF, Vector3.INF]
    var slid := 0.0
    var from := player.global_position
    var end := Time.get_ticks_msec() + 620
    while Time.get_ticks_msec() < end:
        await _frames(5)   # a ratos: el cuerpo avanza por cuadro de física y las piernas por cuadro de imagen
        await skeleton.skeleton_updated
        var now: Array[Vector3] = []
        for bone: int in feet:
            now.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin)
        var low := 0 if now[0].y < now[1].y else 1
        if last[low].is_finite():
            slid += Vector2(now[low].x - last[low].x, now[low].z - last[low].z).length()
        last[low] = now[low]
        last[1 - low] = Vector3.INF
    var gone := Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
    _release_all()
    return slid / maxf(gone, 0.05) if gone > 0.4 else INF


## Con el stick hacia atrás se da vuelta al tiro, como cuando no recarga.
func _quick_turn() -> void:
    _empty()
    await _place()
    combat._start_reload()
    var back := -player.get_forward()
    _press_toward(back)
    await _seconds(0.35)
    var off := rad_to_deg(player.get_forward().angle_to(back))
    _check(combat.reloading and off < 15.0, "recargando se da vuelta con el stick hacia atrás (faltan %.0f°)" % off)
    _release_all()


## Al terminar la recarga con APUNTAR apretado vuelve a plantarse y apuntar.
func _plants_again() -> void:
    _empty()
    await _place()
    Input.action_press(&"aim")
    await _seconds(0.2)
    combat._start_reload()
    _press_toward(player.get_forward())
    while combat.reloading:
        await physics_frame
    await _seconds(0.2)
    _check(player.get_speed() == 0.0 and player.get_current_animation() == "Pistol_Aim_Neutral", "terminada la recarga, APUNTAR la vuelve a plantar (%.2f m/s, %s)" % [player.get_speed(), player.get_current_animation()])
    _release_all()


## Un infectado que ya viene encima, el arma vacía y el jugador arrancando: cuánto le pegan mientras recarga.
func _bites() -> void:
    for path: String in ["res://data/items/pistol.tres"] + Array(LONG):
        var item := load(path) as ItemData
        var name_ := path.get_file().get_basename()
        _equip(item)
        await _place()
        var enemy: Node3D = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
        enemy.data = load("res://data/enemies/infected.tres")
        (main.room as Node).add_child(enemy)
        enemy.global_position = player.global_position + Vector3(0, 0, 1.7)
        player.model.rotation.y = 0.0
        await _seconds(0.3)
        enemy._enter(enemy.State.CHASE)
        Input.action_press(&"aim")
        while player.global_position.distance_to(enemy.global_position) > 1.3:
            await physics_frame
        player._invulnerable_time = 0.0
        var health: int = player.health
        combat._start_reload()
        while combat.reloading:
            _press_toward(player.global_position - enemy.global_position)
            await physics_frame
        _release_all()
        print("  %s: con un infectado a 1,3 m, recargar cuesta %d de vida y termina a %.2f m" % [name_, health - player.health, player.global_position.distance_to(enemy.global_position)])
        _check(player.health == health, "%s: si arranca mientras recarga no le alcanzan a pegar (%d de vida)" % [name_, health - player.health])
        enemy.free()
        player._hurt_time = 0.0
        player.health = Player.MAX_HEALTH
        GameState.health = Player.MAX_HEALTH


## Una puerta, una escena o una caída cortan la recarga: ni una bala menos ni una de más, y después puede volver a recargar.
func _ammo_when_interrupted() -> void:
    _equip(PISTOL)
    for way: String in ["puerta", "golpe de Skull"]:
        _empty()
        await _place()
        var before := _reserve()
        combat._start_reload()
        _press_toward(player.get_forward())
        await _seconds(0.5)
        if way == "puerta":
            player.controls_locked = true
        else:
            player._invulnerable_time = 0.0
            player.knock_down(5, player.global_position + Vector3.FORWARD)
        await _frames(4)
        _release_all()
        _check(not combat.reloading and combat.clip == 0 and _reserve() == before, "%s: corta la recarga sin gastar balas (%d + %d de %d)" % [way, combat.clip, _reserve(), before])
        player.controls_locked = false
        while player.is_down():
            await physics_frame
        await _seconds(0.3)
        Input.action_press(&"aim")
        await _seconds(0.3)
        await _tap(&"fire")
        _check(combat.reloading, "%s: al volver a disparar recarga" % way)
        while combat.reloading:
            await physics_frame
        _check(combat.clip + _reserve() == before, "%s: después están todas las balas (%d + %d de %d)" % [way, combat.clip, _reserve(), before])
        _release_all()
