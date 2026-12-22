extends Node3D
## Hilo de la escena del galpón: Isabella se acerca al teniente -> «La lista» -> TOMAR LA HOJA (o esperar) -> «El tope» -> control.
## También mueve el decorado (vagón, cuña, lámpara, sangre), siempre a partir de los números que le pasa la escena.

signal scene_done(scene: StringName)

enum Step { WAITING, LISTA, SHEET, TOPE, DONE }

const TRIGGER := 3.0
const SHEET_WAIT := 8.0
const ROLL_M := 2.2
const WHEEL_RADIUS := 0.42
const END_FLAG := "salinas:muerto"
const HER_SPOT := Vector3(0.86, 0.05, 1.36)

@export var auto_start := true
var step := Step.WAITING
var _wait := 0.0
var _wedge_home: Transform3D

@onready var cast: Node3D = $Cast
@onready var lista: Node3D = $Lista
@onready var tope: Node3D = $Tope
@onready var sheet: Interactable = $TakeSheet
@onready var wagon: Node3D = $Wagon
@onready var wedge: Node3D = $Wedge
@onready var lamp: Node3D = $Lamp


func _ready() -> void:
    _wedge_home = wedge.transform
    lista.finished.connect(_on_lista)
    tope.finished.connect(_on_tope)
    sheet.set("used", _on_take)
    sheet.set("available", false)
    cast.call("rest", &"salinas_lista", &"objetos_lista", 0.0)
    set_stage(0.0, 0.0, 0.0, 1.0)
    _spare_shadows.call_deferred()


## GraphicsSettings le da sombra (seis pasadas) a la luz redonda más fuerte de cada sala; aquí ya la dan la lámpara y la luna.
func _spare_shadows() -> void:
    for light: OmniLight3D in get_parent().find_children("*", "OmniLight3D", true, false):
        light.shadow_enabled = false


func _physics_process(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Player
    if player == null or player.controls_locked or SceneLoader.is_busy():
        return
    match step:
        Step.WAITING:
            if auto_start and to_local(player.global_position).distance_to(Vector3(2.3, 0.0, 1.25)) < TRIGGER:
                start_lista(player)
        Step.SHEET:   # él sigue con la hoja en la mano; si nadie la toma, la historia avanza igual
            _wait += delta
            cast.call("rest", &"salinas_lista", &"objetos_lista", 23.6 + _wait)
            if _wait >= SHEET_WAIT:
                start_tope(player)


func start_lista(player: Player) -> void:
    step = Step.LISTA
    lista.play(player, cast)


func start_tope(player: Player) -> void:
    step = Step.TOPE
    sheet.set("available", false)
    tope.play(player, cast)


func _on_take(player: Player) -> void:
    if step == Step.SHEET:
        start_tope(player)


func _on_lista(completed: bool) -> void:
    step = Step.SHEET if completed else Step.WAITING
    if completed:
        _wait = 0.0
        sheet.set("available", true)
        _place_player()
    scene_done.emit(&"lista")


func _on_tope(completed: bool) -> void:
    step = Step.DONE if completed else Step.SHEET
    if completed:
        GameState.set_flag(END_FLAG)
        _place_player()
    scene_done.emit(&"tope")


## Isabella recupera el control donde la dejó el último plano.
func _place_player() -> void:
    var player := get_tree().get_first_node_in_group("player") as Player
    if player != null:
        player.global_position = to_global(HER_SPOT)
        player.velocity = Vector3.ZERO
        player.model.rotation.y = PI * 0.5
        player.reset_motion()


## roll: avance del vagón 0..1; swing: ángulo de la lámpara; blood: avance de la sangre 0..1; wedge_in: 1 = la cuña sujeta la rueda;
## since: segundos desde que saltó.
func set_stage(roll: float, swing: float, blood: float, wedge_in: float, since := 0.0) -> void:
    wagon.position.x = 4.62 - ROLL_M * roll
    for wheel: Node3D in wagon.get_node("Wheels").get_children():
        wheel.rotation.z = ROLL_M * roll / WHEEL_RADIUS
    lamp.rotation = Vector3(swing * 0.35, 0.0, swing)
    if wedge_in >= 1.0:
        wedge.transform = _wedge_home
    else:   # salta, da un par de vueltas y queda botada a un lado
        var u := clampf(since / 0.7, 0.0, 1.0)
        wedge.position = _wedge_home.origin + Vector3(-0.35 * u, 0.5 * sin(u * PI) - 0.13 * u, -0.42 * u)
        wedge.rotation = Vector3(u * 6.283, _wedge_home.basis.get_euler().y + u * 2.2, u * 6.283)
    cast.call("soak", 0.80 + 0.26 * blood if blood > 0.0 else 0.0, Vector3(2.5, 0.0, 1.25))
    for mesh: MeshInstance3D in $Blood.get_children() + [$Wagon/WagonFace]:
        (mesh.material_override as ShaderMaterial).set_shader_parameter("progress", blood * float(mesh.get_meta("speed", 1.0)))
