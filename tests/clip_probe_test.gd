extends SceneTree
## La prueba de choques se prueba (tests/bot/clip_probe.gd): Isabella con medio cuerpo dentro de la fachada del andén tiene que saltar,
## e Isabella parada en medio del andén no. Si un cambio deja ciega a la sonda, el jugador automático diría «0 choques» sin mirar nada.

const PROBE := preload("res://tests/bot/clip_probe.gd")
const BODY := preload("res://assets/characters/isabella/isabella.glb")

var failures: Array[String] = []


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var room := (load("res://levels/station/platform.tscn") as PackedScene).instantiate() as Node3D
    root.add_child(room)
    var probe: Node = PROBE.new()
    root.add_child(probe)
    probe.set_physics_process(false)
    probe._build(room)
    var body := BODY.instantiate() as Node3D
    body.name = "Prueba"
    room.add_child(body)
    for i in 3:
        await physics_frame
    _expect(probe, room, body, Vector3(0.0, 0.0, 5.45), "Facade", "medio cuerpo dentro de la fachada")
    _expect(probe, room, body, Vector3(0.0, -0.5, 2.0), "PlatformSlab", "hundida medio metro en el andén")
    _expect(probe, room, body, Vector3(0.0, 0.0, 2.0), "", "parada en el andén")
    for failure in failures:
        print("  XX ", failure)
    print("RESULTADO: %s (%d fallas)" % ["OK" if failures.is_empty() else "ERROR", failures.size()])
    quit(0 if failures.is_empty() else 1)


func _expect(probe: Node, room: Node3D, body: Node3D, at: Vector3, what: String, case: String) -> void:
    body.position = at
    (body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).force_update_all_bone_transforms()
    probe.findings.clear()
    probe._look(room)
    var keys: Array = probe.findings.keys()
    if what == "":
        if not keys.is_empty():
            failures.append("%s: no debía avisar y avisó %s" % [case, keys])
    elif not keys.any(func(k: String) -> bool: return what in k):
        failures.append("%s: no avisó (%s)" % [case, keys])
