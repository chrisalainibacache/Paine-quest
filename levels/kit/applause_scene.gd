extends Node3D
## Escena posterior al jefe del patio: una mujer de pelo gris y chaqueta verde oliva aplaude lento, a lo lejos y sin rostro.
## Nadie la identifica. Al terminar se anota la bandera que reabre el portón de vuelta. Se reproduce una sola vez.

@export var boss_path: NodePath = ^"../BossEncounter"
@export var figure_position := Vector3(-9.0, 0.0, -6.3)
@export var done_flag := "unlocked:maestranza_jefe"
@export var lines: PackedStringArray = PackedStringArray([
    "A lo lejos, entre los vagones, alguien aplaude. Lento. Sin prisa.",
    "Es una mujer de pelo gris, con una chaqueta verde oliva. No se le ve la cara.",
    "Leo: Eso no debió pasar.",
    "Leo: Ya terminó... pero no me gusta este silencio."])


func _ready() -> void:
    if GameState.has_flag(done_flag):
        return
    var boss_encounter := get_node_or_null(boss_path)
    if boss_encounter == null:
        return
    # Si la partida se guardó con el jefe ya caído pero sin ver el aplauso, se reproduce al volver.
    if GameState.has_flag(str(boss_encounter.get("done_flag"))):
        _on_defeated.call_deferred()
    elif boss_encounter.has_signal("defeated"):
        boss_encounter.connect("defeated", _on_defeated)


func _on_defeated() -> void:
    await get_tree().create_timer(2.2).timeout
    var figure := _build_figure()
    add_child(figure)
    figure.global_position = get_parent().to_global(figure_position) if get_parent() is Node3D else figure_position
    var left_arm := figure.get_node("ArmL") as Node3D
    var right_arm := figure.get_node("ArmR") as Node3D
    var tween := create_tween().set_loops(5)
    tween.tween_property(left_arm, "position:x", -0.05, 0.45)
    tween.parallel().tween_property(right_arm, "position:x", 0.05, 0.45)
    tween.tween_callback(func() -> void: Sfx.play("applause_slow", figure.global_position, -6.0))
    tween.tween_property(left_arm, "position:x", -0.3, 0.55)
    tween.parallel().tween_property(right_arm, "position:x", 0.3, 0.55)
    await Dialogue.say(lines)
    tween.kill()
    figure.queue_free()
    GameState.set_flag(done_flag)


func _build_figure() -> Node3D:
    var figure := Node3D.new()
    figure.name = "Woman"
    var jacket := StandardMaterial3D.new()
    jacket.albedo_color = Color(0.22, 0.27, 0.15)
    var hair := StandardMaterial3D.new()
    hair.albedo_color = Color(0.62, 0.62, 0.64)
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.08, 0.08, 0.09)
    _part(figure, "Legs", BoxMesh.new(), Vector3(0.34, 0.8, 0.22), Vector3(0, 0.4, 0), dark)
    _part(figure, "Torso", BoxMesh.new(), Vector3(0.5, 0.65, 0.28), Vector3(0, 1.12, 0), jacket)
    _part(figure, "Head", SphereMesh.new(), Vector3(0.26, 0.28, 0.26), Vector3(0, 1.62, 0), hair)   # sin rostro
    _part(figure, "ArmL", BoxMesh.new(), Vector3(0.1, 0.1, 0.5), Vector3(-0.3, 1.2, 0.3), jacket)
    _part(figure, "ArmR", BoxMesh.new(), Vector3(0.1, 0.1, 0.5), Vector3(0.3, 1.2, 0.3), jacket)
    return figure


func _part(parent: Node3D, part_name: String, mesh: Mesh, size: Vector3, pos: Vector3, material: Material) -> void:
    var instance := MeshInstance3D.new()
    instance.name = part_name
    instance.mesh = mesh
    if mesh is BoxMesh:
        (mesh as BoxMesh).size = size
    elif mesh is SphereMesh:
        (mesh as SphereMesh).radius = size.x / 2.0
        (mesh as SphereMesh).height = size.y
    instance.position = pos
    instance.material_override = material
    parent.add_child(instance)
