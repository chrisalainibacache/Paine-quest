extends Node3D
## Jefe final (Rosa-Skull) en tres fases: 1) Rosa «humana» que pide que le abran, 2) transformación, 3) la criatura, que se detiene cuando Leo maúlla
## (respiro cada 20 s). Si se leyó la lista de los guardados se puede cortar el gas (jefe con menos vida). Con la ayuda a Tomás, Paz la duerme un instante.

@export var boss_path: NodePath = ^"../BossEncounter"
@export var rosa_position := Vector3(0.0, 0.0, -2.5)
@export var trigger_radius := 7.0
@export var done_flag := "unlocked:nos_jefe_derrotado"
@export var list_document := "res://data/documents/nos_lista_guardados.tres"
@export var respite_interval := 20.0

var _started := false
var _boss: Infected
var _base_health := 150
var _respite_timer := 0.0
var _sedated := false
var _spoke_marks: Array[float] = [0.75, 0.4]
var _rosa: Node3D


func _ready() -> void:
    if GameState.has_flag(done_flag):
        set_physics_process(false)


func _physics_process(delta: float) -> void:
    if not _started:
        var player := get_tree().get_first_node_in_group("player") as Node3D
        if player != null:
            var flat := player.global_position - global_position
            flat.y = 0.0
            if flat.length() <= trigger_radius:
                _started = true
                _sequence.call_deferred()
        return
    if _boss == null or not is_instance_valid(_boss) or not _boss.is_alive():
        return
    _respite_timer -= delta
    if _respite_timer <= 0.0:
        _respite_timer = respite_interval
        _respite()
    var ratio := float(_boss.health) / float(maxi(_base_health, 1))
    if not _spoke_marks.is_empty() and ratio <= _spoke_marks[0]:
        _spoke_marks.pop_front()
        _boss_line.call_deferred()
    if not _sedated and ratio <= 0.55 and GameState.has_flag("unlocked:maestranza_tomas_ayudado"):
        _sedated = true
        _paz_sedation.call_deferred()


func _sequence() -> void:
    var encounter := get_node_or_null(boss_path)
    _rosa = _build_rosa()
    add_child(_rosa)
    _rosa.position = rosa_position
    # Fase 1: Rosa «humana».
    await Dialogue.say(["Al fondo, entre las celdas, una mujer camina despacio. Tararea.", "Rosa: ¿Isabella?", "Rosa: Pensé que no iba a venir nadie.", "Rosa: Hace frío aquí.",
        "Rosa: ¿Me puedes abrir?", "Rosa: No recuerdo cuánto tiempo llevo esperando.", "Rosa: No te acerques a la puerta grande.", "Rosa: Por favor… abre.", "Rosa: Yo todavía sé quién soy."])
    var gas := false
    if GameState.documents.has(list_document):
        await Dialogue.say(["La lista vuelve a tu memoria.", "Rosa figura como «guardada». La anotación dice: «activación al cese del anterior».", "Si abres, puede que no estés liberándola."])
        gas = await Dialogue.ask("¿Qué haces?", ["NO ABRIR — CORTAR EL GAS", "ABRIR LA CELDA"]) == 0
        if gas:
            await Dialogue.say(["Isabella retrocede y acciona el corte de gas. La ventilación se detiene. Rosa deja de tararear.", "Rosa: No… no hagas eso.",
                "El gas cae, pero la compuerta interior empieza a ceder. No has evitado el enfrentamiento. Solo has debilitado lo que viene."])
    # Fase 2: transformación.
    var light := get_parent().get_node_or_null("Lights/PhaseLight") as OmniLight3D
    if light != null:
        create_tween().tween_property(light, "light_energy", 3.0, 1.2)
    Sfx.play("creature_roar_far", _rosa.global_position + Vector3.UP * 2.0, 6.0)
    await Dialogue.say(["Rosa: Yo… conozco tu cara.", "El tarareo se quiebra. La luz de emergencia enciende los cristales desde dentro.", "Rosa: No quería que me dejaran aquí.",
        "Su cuerpo se arquea; algo golpea la compuerta desde el otro lado de su piel.", "Rosa: Isabella… corre."])
    _rosa.queue_free()
    # Fase 3: la criatura.
    if encounter != null and encounter.has_method("start"):
        encounter.call("start")
        _boss = encounter.get("boss") as Infected
    if _boss != null:
        _boss.add_to_group("final_boss")
        _base_health = _boss.health
        if gas:
            _boss.health = int(_boss.health * 0.7)
        _boss.died.connect(_on_died)
    _respite_timer = respite_interval


func _respite() -> void:
    Sfx.play("meow", _boss.global_position, 4.0)
    _boss.take_hit(0, _boss.global_position + Vector3.BACK, _boss.global_position + Vector3.UP, 1.0)


func _boss_line() -> void:
    var lines := ["Rosa: La puerta…", "Rosa: No me dejes…", "Rosa: Tengo frío…"]
    await Dialogue.say([lines[randi() % lines.size()]])


func _paz_sedation() -> void:
    await Dialogue.say(["Paz (radio): Esa melodía… la oí en la Maestranza, desde la reja.", "Paz: Con esa melodía se calmaba hasta el más inquieto. Voy a usar la sedación.",
        "Paz: ¡Aléjate del cristal!", "El sistema libera una descarga breve.", "Paz: ¡Ahora, Isabella! No va a durar."])
    if _boss != null and is_instance_valid(_boss) and _boss.is_alive():
        for i in 3:
            _boss.take_hit(0, _boss.global_position + Vector3.BACK, _boss.global_position + Vector3.UP, 1.0)
            await get_tree().create_timer(1.0).timeout


func _on_died(_infected: Infected) -> void:
    GameState.set_flag(done_flag)


func _build_rosa() -> Node3D:
    var figure := Node3D.new()
    figure.name = "Rosa"
    var jacket := StandardMaterial3D.new()
    jacket.albedo_color = Color(0.22, 0.27, 0.15)
    var hair := StandardMaterial3D.new()
    hair.albedo_color = Color(0.62, 0.62, 0.64)
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.08, 0.08, 0.09)
    var parts := [["Legs", Vector3(0.34, 0.8, 0.22), Vector3(0, 0.4, 0), dark], ["Torso", Vector3(0.5, 0.65, 0.28), Vector3(0, 1.12, 0), jacket]]
    for p: Array in parts:
        var mesh_instance := MeshInstance3D.new()
        var box := BoxMesh.new()
        box.size = p[1]
        mesh_instance.mesh = box
        mesh_instance.position = p[2]
        mesh_instance.material_override = p[3]
        figure.add_child(mesh_instance)
    var head := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.14
    sphere.height = 0.28
    head.mesh = sphere
    head.position = Vector3(0, 1.62, 0)
    head.material_override = hair
    figure.add_child(head)
    return figure
