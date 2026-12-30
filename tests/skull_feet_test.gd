extends SceneTree
## Skull se da vuelta con pasos: mientras el cuerpo gira en el lugar, la bota de apoyo queda clavada en el piso y las dos nunca van por el aire a la vez.
## Revisa todas las escenas donde sale (data/live) y, en el juego, cuando se detiene, grita o la tiene pegada y tiene que darse vuelta.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/skull_feet_test.gd
const BEAST := preload("res://levels/kit/live/live_beast.gd")
const STEP := 1.0 / 30.0
const SPINS := 20.0       # grados por segundo: desde aquí se nota que gira
const STAYS := 0.35       # m/s: más despacio que esto, está en el lugar
const ON_FLOOR := 0.03    # m sobre lo más bajo que llega la bota
const SLIDES := 0.12      # m/s que se le perdona a la bota de apoyo
const TWISTS := 12.0      # grados por segundo
const MAX_KNEE := 176.0   # más estirada que esto, la pierna quedó corta
var _failures := 0


func _init() -> void:
    preload("res://tests/mix_wait.gd").every_frame(self)
    _run.call_deferred()


func _run() -> void:
    for id in DirAccess.get_directories_at("res://data/live"):
        if not FileAccess.file_exists("res://data/live/%s/escena.json" % id):
            continue
        var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/live/%s/escena.json" % id))
        if data.has("bestia"):
            _check_scene(id, data)
    await _check_game()
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "ERROR", _failures])
    quit(1 if _failures > 0 else 0)


func _check(good: bool, what: String) -> void:
    print(("  ok  " if good else "  XX  ") + what)
    if not good:
        _failures += 1


# --- Escenas ---------------------------------------------------------------------------------------------------------------

func _check_scene(id: String, data: Dictionary) -> void:
    var beast: Node3D = BEAST.new()
    root.add_child(beast)
    beast.build(data["bestia"], 1)
    var shots: Array = data["shots"]
    for k in shots.size():
        if not shots[k].has("bestia"):
            continue
        var watch := Watch.new(beast._skeleton)
        var ends: float = (shots[k + 1]["at"] if k + 1 < shots.size() else data["length"]) - shots[k]["at"]
        for i in int(ends / STEP):
            beast.pose(shots[k]["bestia"], i * STEP)
            watch.see(STEP)
        if watch.turned > 25.0:
            _check(watch.fine(), "%s, plano %d: gira %.0f° en el lugar y %s" % [id, k + 1, watch.turned, watch.says()])
    beast.free()


# --- En el juego -----------------------------------------------------------------------------------------------------------

func _check_game() -> void:
    var floor_body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(40, 1, 40)
    shape.shape = box
    shape.position.y = -0.5
    floor_body.add_child(shape)
    root.add_child(floor_body)
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    root.add_child(player)
    var skull := Stalker.new()
    skull.player = player
    skull.nav = preload("res://actors/enemies/stalker/stalker_nav.gd").new()
    root.add_child(skull)
    skull.visible = true
    skull._set_solid(true)
    for turn: float in [180.0, -120.0, 75.0]:
        await _turns(skull, player, turn, "se detiene a buscarla", func() -> void: skull.scan(3.5))
    for turn: float in [40.0, -40.0]:
        await _turns(skull, player, turn, "grita", func() -> void: skull.roar())
    # Ella le da la vuelta pegada: él gira en el lugar para no perderla.
    player.global_position = Vector3(0, 0.05, 1.1)
    skull.global_position = Vector3.ZERO
    skull.look.rotation.y = 0.0
    skull.scan(0.1)
    skull.cooldown = 99.0
    skull.grace = 99.0
    await _frames(30)
    skull._enter(Stalker.Phase.HUNT)
    var watch := Watch.new(skull.look.skeleton)
    for i in 60 * 5:
        player.global_position = Vector3(sin(i / 60.0 * 1.1), 0.05, cos(i / 60.0 * 1.1)) * Vector3(1.1, 1, 1.1)
        await skull.look.skeleton.skeleton_updated
        watch.see(1.0 / 60.0)
        await physics_frame
    _check(watch.turned > 120.0 and watch.fine(), "juego: ella le da la vuelta pegada, gira %.0f° en el lugar y %s" % [watch.turned, watch.says()])


func _turns(skull: Stalker, player: Player, degrees: float, what: String, act: Callable) -> void:
    skull.global_position = Vector3.ZERO
    skull.speed = 0.0
    skull.look.rotation.y = 0.0
    skull.look.play("quieto", 1.0, 0.0)
    skull._enter(Stalker.Phase.SCENE)
    player.global_position = Vector3(sin(deg_to_rad(degrees)), 0.02, cos(deg_to_rad(degrees))) * Vector3(6, 1, 6)
    await _frames(40)
    act.call()
    var watch := Watch.new(skull.look.skeleton)
    for i in 60 * 3:
        await skull.look.skeleton.skeleton_updated
        watch.see(1.0 / 60.0)
        await physics_frame
    var off := absf(angle_difference(skull.look.rotation.y, deg_to_rad(degrees)))
    _check(watch.turned > absf(degrees) * 0.6 and watch.fine(), "juego: %s con ella a %.0f°, gira %.0f° en el lugar y %s" % [what, degrees, watch.turned, watch.says()])
    _check(rad_to_deg(off) < 15.0 and watch.settled() < 14.0, "juego: %s, termina de frente y con las botas en su lugar (%.0f°)" % [what, watch.settled()])


func _frames(count: int) -> void:
    for i in count:
        await physics_frame


## Mira las botas cuadro a cuadro.
class Watch:
    var turned := 0.0      # grados que gira el cuerpo sin moverse del lugar
    var slid := 0.0        # lo peor de la bota de apoyo, m/s
    var twisted := 0.0     # y grados por segundo
    var both_up := 0       # cuadros con las dos en el aire
    var knee := 0.0        # la rodilla más estirada
    var _skeleton: Skeleton3D
    var _low := INF
    var _last := {}

    func _init(skeleton: Skeleton3D) -> void:
        _skeleton = skeleton

    func at(bone: String) -> Transform3D:
        return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))

    ## La bota, con los ejes del cuerpo en reposo: así su +Z es la punta.
    func boot(side: String) -> Transform3D:
        var x := at("foot_" + side)
        x.basis = x.basis * _skeleton.get_bone_global_rest(_skeleton.find_bone("foot_" + side)).basis.inverse()
        return x

    static func yaw(x: Transform3D) -> float:
        return atan2(x.basis.z.x, x.basis.z.z)

    func see(delta: float) -> void:
        var body := _skeleton.global_transform
        var now := {"body": body, "l": boot("l"), "r": boot("r")}
        _low = minf(_low, minf(now.l.origin.y, now.r.origin.y) - body.origin.y)
        if not _last.is_empty():
            var spin := absf(rad_to_deg(angle_difference(yaw(_last.body), yaw(body)))) / delta
            var goes: float = (body.origin - _last.body.origin).slide(Vector3.UP).length() / delta
            if spin > SPINS and goes < STAYS:
                turned += spin * delta
                var best := INF
                var best_twist := INF
                var up := 0
                for side: String in ["l", "r"]:
                    if now[side].origin.y - body.origin.y > _low + ON_FLOOR:
                        up += 1
                    var slide: float = (now[side].origin - _last[side].origin).slide(Vector3.UP).length() / delta
                    if slide < best:
                        best = slide
                        best_twist = absf(rad_to_deg(angle_difference(yaw(_last[side]), yaw(now[side])))) / delta
                    var hip := at("thigh_" + side).origin
                    var bend := at("calf_" + side).origin
                    knee = maxf(knee, rad_to_deg((hip - bend).angle_to(now[side].origin - bend)))
                slid = maxf(slid, best)
                twisted = maxf(twisted, best_twist)
                both_up += 1 if up == 2 else 0
        _last = now

    ## Cuánto se apartan al final las botas de donde mira el cuerpo (grados).
    func settled() -> float:
        var worst := 0.0
        for side: String in ["l", "r"]:
            worst = maxf(worst, absf(rad_to_deg(angle_difference(yaw(boot(side)), yaw(_skeleton.global_transform)))))
        return worst

    func fine() -> bool:
        return slid < SLIDES and twisted < TWISTS and both_up == 0 and knee < MAX_KNEE

    func says() -> String:
        return "la bota de apoyo se corre %.2f m/s y %.0f°/s (las dos en el aire: %d cuadros, rodilla %.0f°)" % [slid, twisted, both_up, knee]
