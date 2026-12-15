extends "res://tests/test_case.gd"
## Persecución en salas reales (dev-7, «los zombis se paran de la nada»): un infectado en CHASE no puede quedarse
## quieto más de 1,0 s lejos de Isabella, y el de la cabina de señales debe salir del rincón tras la consola y llegar.
const STILL_LIMIT := 1.0
const STILL_SPEED := 0.15   # m/s: por debajo cuenta como «parado»


func _run() -> void:
    await _start_game("user://chase_test.json")
    GameState.set_flag("found:pistol")
    # Cabina (4.ª sala del cap. 1): el infectado del rincón norte queda tras la consola; Isabella en la puerta.
    await _chase("res://levels/station/cabina_senales.tscn", "from_ticket_office", Vector3(-3.0, 0.05, 0.0), false, 1500, true)
    await _chase("res://levels/station/cabina_senales.tscn", "from_ticket_office", Vector3(-2.5, 0.05, 1.0), true, 1500, true)
    # Andén: Isabella esquiva de lado a lado.
    await _chase("res://levels/station/platform.tscn", "start", Vector3(-5.0, 0.05, 3.0), true, 900, false)
    _finish()


## Persigue `frames` cuadros físicos; `sway`: Isabella va y viene 3 m a cada lado. `must_reach`: todos deben llegar.
func _chase(room: String, spawn: String, spot: Vector3, sway: bool, frames: int, must_reach: bool) -> void:
    SceneLoader.go_to(room, spawn)
    await _seconds(1.5)
    var player: Player = main.player
    player.global_position = spot
    var list: Array[Infected] = []
    for e in get_nodes_in_group("enemies"):
        var inf := e as Infected
        if inf != null and main.room.is_ancestor_of(inf):
            list.append(inf)
            inf._alert()
    _check(not list.is_empty(), "%s: hay infectados" % room.get_file())
    var still := {}
    var worst := {}
    var last := {}
    var best := {}
    for f in frames:
        var off := (pingpong(f / 60.0 * 1.6, 6.0) - 3.0) if sway else 0.0
        player.global_position = spot + Vector3(off, 0.0, 0.0)
        player.health = 100
        await physics_frame
        for inf in list:
            if not is_instance_valid(inf):
                continue
            var p := inf.global_position
            var prev: Vector3 = last.get(inf, p)
            last[inf] = p
            var me := player.global_position
            var d := Vector2(p.x - me.x, p.z - me.z).length()
            best[inf] = minf(best.get(inf, 99.0), d)
            var moved := Vector2(p.x - prev.x, p.z - prev.z).length() * Engine.physics_ticks_per_second
            if inf.state == Infected.State.CHASE and d > inf.data.attack_range + 0.3 and moved < STILL_SPEED:
                still[inf] = still.get(inf, 0.0) + 1.0 / Engine.physics_ticks_per_second
                worst[inf] = maxf(worst.get(inf, 0.0), still[inf])
            else:
                still[inf] = 0.0
    for inf in list:
        if not is_instance_valid(inf):
            continue
        var w: float = worst.get(inf, 0.0)
        _check(w <= STILL_LIMIT, "%s %s: en CHASE quieto %.2f s (máx %.1f)" % [room.get_file(), inf.name, w, STILL_LIMIT])
        if must_reach:
            var b: float = best.get(inf, 99.0)
            _check(b < inf.data.attack_range + 0.5, "%s %s: llega a Isabella (mínimo %.2f m)" % [room.get_file(), inf.name, b])
