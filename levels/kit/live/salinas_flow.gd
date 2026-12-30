extends Node3D
## Hilo de la escena del galpón: Isabella se acerca al teniente -> «La lista» -> TOMAR LA HOJA (o esperar) -> «El tope» -> control.
## También mueve el decorado (vagón, freno de vía, lámpara, sangre), siempre a partir de los números que le pasa la escena.

signal scene_done(scene: StringName)

enum Step { WAITING, LISTA, SHEET, TOPE, DONE }

const TRIGGER := 3.0
## Subiendo la escalera también parte: por arriba se pasaba de largo.
const STAIRS_Y := 0.35
const SHEET_WAIT := 8.0
const WAGON_X := 6.82   # frente del bastidor, detenido
const ROLL_M := 4.4     # hasta la viga del tope (2,42)
const LEVER_ON := deg_to_rad(8.0)
const LEVER_OFF := deg_to_rad(-10.0)
const WHEEL_RADIUS := 0.42
const END_FLAG := "salinas:muerto"
const HER_SPOT := Vector3(0.86, 0.05, 1.36)
## Después de «El tope» retrocedió hasta el pie de la escalera y queda mirándola: es la única salida, y él entra por la puerta de al lado.
const AFTER_SPOT := Vector3(-4.7, 0.05, 0.0)
const STAIRS_FOOT := Vector3(-6.4, 0.0, -1.9)
## Segundos antes de que Skull ande cerca (más lo que se demora en llegar a la puerta).
const HEAD_START := 12.0
const UNSHADED_BOOST := 1.35

@export var auto_start := true
var step := Step.WAITING
var _wait := 0.0

@onready var cast: Node3D = $Cast
@onready var lista: Node3D = $Lista
@onready var tope: Node3D = $Tope
@onready var sheet: Interactable = $TakeSheet
@onready var wagon: Node3D = $Wagon
@onready var brake: Node3D = $Brake
@onready var lamp: Node3D = $Lamp


func _ready() -> void:
    lista.finished.connect(_on_lista)
    tope.finished.connect(_on_tope)
    sheet.set("used", _on_take)
    sheet.set("available", false)
    _spare_shadows.call_deferred()
    if GameState.has_flag(END_FLAG):   # volvió a la sala: todo como quedó
        step = Step.DONE
        tope.call("show_end", cast)
        _work_lights(true)
        return
    cast.call("rest", &"salinas_lista", &"objetos_lista", 0.0)
    set_stage(0.0, 0.0, 0.0)


## Mientras el teniente está vivo, nadie entra persiguiéndola.
func _hold_pursuit() -> void:
    if step != Step.DONE:
        Pursuit.hold("salinas")
    else:
        Pursuit.release("salinas")


func _exit_tree() -> void:
    Pursuit.release("salinas")


func _work_lights(on: bool) -> void:
    var lights := get_parent().get_node_or_null("Lights/Work") as Node3D
    if lights != null:
        lights.visible = on
    # Pasada la escena, la sombra de la lámpara no cuenta nada y cuesta un tercio del dibujo de la sala, justo cuando entra Skull. Sin
    # sombra la misma luz cae más suave: se compensa.
    var cone := lamp.get_node("Cone") as SpotLight3D
    if on and cone.shadow_enabled:
        cone.shadow_enabled = false
        cone.light_energy *= UNSHADED_BOOST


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
            _hold_pursuit()
            var at := to_local(player.global_position)
            if auto_start and LiveCue.enabled and LiveCue.is_free(player) and (at.distance_to(Vector3(2.3, 0.0, 1.25)) < TRIGGER or at.y > STAIRS_Y):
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
    _step_back()   # no se la ve hasta que termine: así la cámara de la sala ya es la de allá cuando vuelve el control
    tope.play(player, cast)


func _on_take(player: Player) -> void:
    if step == Step.SHEET:
        start_tope(player)


func _on_lista(completed: bool) -> void:
    step = Step.SHEET if completed else Step.WAITING
    if completed:
        _wait = 0.0
        sheet.set("available", true)
        _place_player(HER_SPOT, PI * 0.5)
    scene_done.emit(&"lista")


func _on_tope(completed: bool) -> void:
    step = Step.DONE if completed else Step.SHEET
    if completed:
        GameState.set_flag(END_FLAG)
        _step_back()
        _work_lights(true)
        Pursuit.room_changed_shape()
        _hold_pursuit()
        Pursuit.give_time(HEAD_START)
    scene_done.emit(&"tope")


func _step_back() -> void:
    var to := STAIRS_FOOT - AFTER_SPOT
    _place_player(AFTER_SPOT, atan2(to.x, to.z))


## Dónde recupera el control Isabella, y hacia dónde mira. Leo, a su lado.
func _place_player(spot: Vector3, turn: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Player
    if player == null:
        return
    player.global_position = to_global(spot)
    player.velocity = Vector3.ZERO
    player.model.rotation.y = turn
    player.reset_motion()
    var leo := get_tree().get_first_node_in_group("leo") as Node3D
    if leo != null and spot != HER_SPOT:
        leo.global_position = to_global(spot + Vector3(-0.8, 0.0, -0.7))


## roll: avance del vagón (1 = pegado a la viga); swing: ángulo de la lámpara; blood: avance de la sangre 0..1; lever: palanca del freno, 0 puesta y
## 1 tirada; latch: gatillo de la palanca apretado 0..1; block: la traba, 0 sobre el riel y 1 afuera.
func set_stage(roll: float, swing: float, blood: float, lever := 0.0, latch := 0.0, block := 0.0) -> void:
    wagon.position.x = WAGON_X - ROLL_M * roll
    for wheel: Node3D in wagon.get_node("Wheels").get_children():
        wheel.rotation.z = ROLL_M * roll / WHEEL_RADIUS
    lamp.rotation = Vector3(swing * 0.35, 0.0, swing)
    (brake.get_node("Lever") as Node3D).rotation.x = lerpf(LEVER_ON, LEVER_OFF, lever)
    (brake.get_node("Lever/Latch") as Node3D).rotation.x = -0.16 * latch
    (brake.get_node("Lever/Pawl") as Node3D).position.y = 0.37 + 0.018 * latch
    (brake.get_node("Block") as Node3D).rotation.x = -1.75 * block
    cast.call("soak", 1.06 + 0.26 * blood if blood > 0.0 else 0.0, Vector3(2.4, 0.0, 0.88))
    for mesh: MeshInstance3D in $Blood.get_children() + [$Wagon/WagonFace]:
        (mesh.material_override as ShaderMaterial).set_shader_parameter("progress", blood * float(mesh.get_meta("speed", 1.0)))
