extends SceneTree
## Rodillas y espalda de los infectados en todos sus movimientos: ninguna rodilla se dobla al revés y, en los golpes con herramienta, la espalda
## se curva repartida y la cadera baja. Nació del hachazo (30-12): la captura elegida traía las rodillas dobladas hacia atrás y nadie lo midió.
## Uso: godot --headless --path . -s res://tests/infected_legs_test.gd

const INFECTED := "res://actors/enemies/infected.tscn"
const TYPES: PackedStringArray = ["infected", "infected_pale", "infected_worker", "infected_burnt", "infected_heavy", "infected_fast", "infected_soldier",
    "infected_woman", "infected_office", "infected_laborer", "infected_police", "infected_firefighter", "infected_guardavia"]
const TOOLS := {"axe": "infected_laborer", "shears": "infected_office"}
const BACKWARD := -8.0      # grados: una rodilla estirada llega a cero; más allá se quebró
const HINGE := 34.0         # grados entre una pieza de la espalda y la siguiente
const STEP := 1.0 / 30.0
var _failures := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    GameState.new_game()
    GraphicsSettings.set_modern(true)
    var seen := {}
    for type_name in TYPES:
        var infected := (load(INFECTED) as PackedScene).instantiate() as Infected
        infected.data = load("res://data/enemies/%s.tres" % type_name)
        root.add_child(infected)
        await process_frame
        var path := infected.model.scene_file_path
        if not seen.has(path):
            seen[path] = true
            _knees(infected, path.get_file())
        infected.queue_free()
        await process_frame
    for tool_name: String in TOOLS:
        var infected := (load(INFECTED) as PackedScene).instantiate() as Infected
        infected.data = load("res://data/enemies/%s.tres" % TOOLS[tool_name])
        infected.tool = load("res://data/enemies/tools/%s.tres" % tool_name)
        root.add_child(infected)
        await process_frame
        _body(infected, tool_name)
        infected.queue_free()
    _check(seen.size() >= 5, "se midieron %d cuerpos distintos" % seen.size())
    print("RESULTADO: %s (%d fallas)" % ["OK" if _failures == 0 else "ERROR", _failures])
    quit(0 if _failures == 0 else 1)


func _check(ok: bool, what: String) -> void:
    print(("  ok " if ok else "  XX ") + what)
    if not ok:
        _failures += 1


func _knees(infected: Infected, body: String) -> void:
    var skeleton := infected._skeleton_of_model()
    var worst := 180.0
    var where := ""
    var clips := 0
    for clip in infected._anim.get_animation_list():
        clips += 1
        var animation := infected._anim.get_animation(clip)
        for i in int(animation.length / STEP) + 1:
            _pose(animation, i * STEP, skeleton)
            for side: String in ["Left", "Right"]:
                var bend := knee(skeleton, side, infected)
                if bend < worst:
                    worst = bend
                    where = "%s, %.2f s, %s" % [clip, i * STEP, side]
    _check(worst > BACKWARD, "%s: ninguna rodilla al revés en %d movimientos (la menor, %.0f°: %s)" % [body, clips, worst, where])


## Espalda, cadera y rodillas en el golpe con la herramienta.
func _body(infected: Infected, tool_name: String) -> void:
    var skeleton := infected._skeleton_of_model()
    var animation := infected._anim.get_animation("z/" + infected.tool.clip)
    var hinge := 0.0
    var high := -INF
    var low := INF
    var least := 180.0
    for i in int(animation.length / STEP) + 1:
        _pose(animation, i * STEP, skeleton)
        for side: String in ["Left", "Right"]:
            least = minf(least, knee(skeleton, side, infected))
        var chain: PackedStringArray = ["Hips", "Spine", "Chest", "UpperChest"]
        for k in range(1, chain.size()):
            hinge = maxf(hinge, _up(skeleton, chain[k - 1]).angle_to(_up(skeleton, chain[k])))
        var hips := skeleton.get_bone_global_pose(skeleton.find_bone("Hips")).origin.dot(_axis(infected, Vector3.UP))
        high = maxf(high, hips)
        if i * STEP >= infected.tool.commit_at:
            low = minf(low, hips)
    _check(least > 8.0, "%s: rodillas siempre flectadas hacia adelante (la menor, %.0f°)" % [tool_name, least])
    _check(rad_to_deg(hinge) < HINGE, "%s: la espalda se curva repartida (lo más entre dos piezas, %.0f°)" % [tool_name, rad_to_deg(hinge)])
    _check(high - low > 0.05, "%s: la cadera baja con el golpe (%.0f cm)" % [tool_name, (high - low) * 100.0])


## Flexión de la rodilla en grados. Positiva: la canilla va hacia atrás del muslo, como en una persona.
static func knee(skeleton: Skeleton3D, side: String, infected: Infected) -> float:
    var hip := skeleton.find_bone(side + "UpperLeg")
    var mid := skeleton.find_bone(side + "LowerLeg")
    var foot := skeleton.find_bone(side + "Foot")
    if hip < 0 or mid < 0 or foot < 0:
        return 180.0
    var a := skeleton.get_bone_global_pose(hip)
    var b := skeleton.get_bone_global_pose(mid)
    var c := skeleton.get_bone_global_pose(foot)
    var thigh := (b.origin - a.origin).normalized()
    var shin := (c.origin - b.origin).normalized()
    var front := a.basis.orthonormalized() * (skeleton.get_bone_global_rest(hip).basis.orthonormalized().inverse() * _axis(infected, Vector3.BACK))
    return rad_to_deg(atan2(-shin.dot(front), shin.dot(thigh)))


static func _up(skeleton: Skeleton3D, bone: String) -> Vector3:
    var i := skeleton.find_bone(bone)
    if i < 0:
        i = skeleton.find_bone("Spine")
    return skeleton.get_bone_global_pose(i).basis.orthonormalized() * (skeleton.get_bone_global_rest(i).basis.orthonormalized().inverse() * Vector3.UP)


## Eje del modelo en el espacio de su esqueleto.
static func _axis(infected: Infected, axis: Vector3) -> Vector3:
    var turn := Basis.IDENTITY
    var node: Node3D = infected._skeleton_of_model()
    while node != null and node != infected.model:
        turn = node.transform.basis.orthonormalized() * turn
        node = node.get_parent() as Node3D
    return (turn.inverse() * axis).normalized()


## Deja el esqueleto en ese instante del movimiento, sin mezclas ni agregados.
static func _pose(animation: Animation, at: float, skeleton: Skeleton3D) -> void:
    for t in animation.get_track_count():
        if animation.track_get_path(t).get_subname_count() == 0:
            continue
        var bone := skeleton.find_bone(animation.track_get_path(t).get_subname(0))
        if bone < 0:
            continue
        match animation.track_get_type(t):
            Animation.TYPE_ROTATION_3D: skeleton.set_bone_pose_rotation(bone, animation.rotation_track_interpolate(t, at))
            Animation.TYPE_POSITION_3D: skeleton.set_bone_pose_position(bone, animation.position_track_interpolate(t, at) * skeleton.motion_scale)
