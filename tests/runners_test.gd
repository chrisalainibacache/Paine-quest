extends "res://tests/test_case.gd"
## Gente que huye en el andén (dev-7): Arturo abre la puerta de servicio al salir (no la atraviesa cerrada) y Leo solo dice
## «No lo sigas» si Isabella lo vio correr y sigue en el andén; nunca al entrar a la sala de espera.
const LEO_LINE := "Leo: No lo sigas."


func _run() -> void:
    await _start_game("user://runners_test.json", false)
    await _door_opens()
    await _no_line_elsewhere(0.3)
    await _no_line_elsewhere(-1.0)
    _finish()


func _arturo() -> Node3D:
    return main.room.get_node("Interactables/Arturo") as Node3D


## Isabella se queda en el inicio mirando: Arturo cruza, la hoja gira al salir y vuelve a su sitio; Leo comenta.
func _door_opens() -> void:
    SceneLoader.go_to("res://levels/station/platform.tscn", "start")
    await _seconds(1.5)
    var runner := _arturo()
    var panel := main.room.get_node("Interactables/ServicePanel") as Node3D
    var rest := panel.transform
    _check(not runner.exit_door.is_empty(), "andén: Arturo sale por una puerta con hoja (exit_door)")
    GameState.set_flag("zone:arturo_platform")
    var max_angle := 0.0
    var hidden_at_closed := false
    var line_seen := false
    for f in 60 * 12:
        await physics_frame
        var d: RefCounted = runner._door
        if d != null:
            max_angle = maxf(max_angle, d.angle())
        if runner.finished and f > 0 and d != null and d.angle() < 0.05 and not d.opened:
            hidden_at_closed = true
        var label: Label = Dialogue._instance._shout_label
        if label != null and label.visible and label.text.begins_with(LEO_LINE):
            line_seen = true
    _check(runner.finished, "andén: Arturo llega a la salida")
    _check(max_angle > 1.2, "andén: la puerta de servicio se abre al salir Arturo (giro %.2f rad)" % max_angle)
    _check(not hidden_at_closed, "andén: Arturo no desaparece con la puerta cerrada")
    _check(panel.transform.is_equal_approx(rest), "andén: la hoja vuelve a quedar cerrada")
    _check(runner._seen == line_seen, "andén: «No lo sigas» solo si Isabella lo vio (visto=%s, dicho=%s)" % [runner._seen, line_seen])


## Isabella entra a la sala de espera (`leave` s después de la bandera; < 0: 0,2 s después de que Leo empezó a hablar):
## en la sala de espera no se ve «No lo sigas».
func _no_line_elsewhere(leave: float) -> void:
    GameState.flags.erase("zone:arturo_platform")
    GameState.flags.erase("seen:arturo_runs")
    SceneLoader.go_to("res://levels/station/platform.tscn", "start")
    await _seconds(1.5)
    GameState.set_flag("zone:arturo_platform")
    if leave >= 0.0:
        await _seconds(leave)
    else:
        for f in 60 * 12:
            await physics_frame
            var shown: Label = Dialogue._instance._shout_label
            if shown != null and shown.visible and shown.text.begins_with(LEO_LINE):
                break
        await _seconds(0.2)
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    var said := false
    for f in 60 * 8:
        await physics_frame
        var label: Label = Dialogue._instance._shout_label
        if not main.room.scene_file_path.ends_with("platform.tscn") and label != null and label.visible and label.text.begins_with(LEO_LINE):
            said = true
    _check(not said, "sala de espera: Leo no dice «No lo sigas» tras dejar el andén (salió a %.1f s)" % leave)
