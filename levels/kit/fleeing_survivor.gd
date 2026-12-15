extends Node3D
## Gente viva que huye (S5): espera una bandera, aparece en el primer punto, cruza corriendo la sala gritándole algo a Isabella y
## desaparece en el último punto (siempre fuera de cámara). NUNCA bloquea a Isabella: no tiene colisión y sus gritos salen como
## subtítulos (Dialogue.shout) que no pausan el juego. No es un infectado (no cuenta como enemigo): Scene.save no la guarda viva.
## Se arma con roomkit `k.runner(...)`. Aspecto de persona: piel normal, ojos oscuros, ropa de un color propio.

const LOOK := preload("res://levels/kit/civilian_look.gd")
const RUNNER_DOOR := preload("res://levels/kit/runner_door.gd")
const RUN_CLIP := "Sprint"
## Metros por segundo que cubre el clip Sprint a velocidad 1 en cada modelo (medido con tools/measure_stride.gd -- ual:<modelo> Sprint):
## el paso cambia con el largo de las piernas. Con speed = natural * RUN_SCALE los pies no patinan.
## Medido con el pie apoyado (la medición promediada daba un 25 % menos y los pies patinaban).
const RUN_NATURAL_SPEED := {"woman": 3.71, "nurse": 3.75, "office_worker": 3.83, "prisoner": 3.9, "soldier": 3.96, "brute": 4.55}
const RUN_SCALE := 1.0
## Giro máximo al cambiar de dirección (rad/s): 360°/s, nunca de golpe.
const MAX_TURN := TAU
## Espera máxima (s) a que el punto de entrada salga de cámara antes de empezar igual.
const OFFSCREEN_WAIT := 3.0

## Modelo civil de assets/characters/infected/vinish/zombie_<kind>.glb.
@export var kind := "woman"
## Recorrido (en el espacio de la sala). El último punto queda fuera de cámara.
@export var points: PackedVector3Array = []
@export var lines: PackedStringArray = []
## Bandera que dispara la carrera (una zona flag_zone.gd o una bandera de progreso).
@export var trigger_flag := ""
## Condición extra (p. ej. «found:pistol»): sin ella no corre aunque se cruce la zona.
@export var requires_flag := ""
## Se marca al llegar al último punto: no vuelve a correr.
@export var once_flag := ""
## 3 s después de salir suena este efecto (grito lejano) y se dicen las `after_lines`.
@export var after_sfx := ""
@export var after_pitch := 1.0
@export var after_lines: PackedStringArray = []
## Si no está vacío, 2 s después de salir marca esta bandera: un infectado con appear_flag sale detrás y persigue a Isabella.
@export var chaser_flag := ""
## Velocidad (m/s). 0 = la del clip Sprint de este modelo a RUN_SCALE (pies sin patinar).
@export var speed := 0.0
## Efecto que suena al aparecer por una puerta (p. ej. "door"); vacío si entra por un túnel o la oscuridad.
@export var entry_sfx := ""
## Efecto al llegar al último punto cuando sale por una puerta que sí se ve en cámara.
@export var exit_sfx := ""
## Hoja de la puerta por la que sale (pieza viva, p. ej. ServicePanel del andén): se abre un instante al llegar, para que no
## la atraviese cerrada a la vista.
@export var exit_door: NodePath
## Colores de ropa propios: material -> color (listas paralelas).
@export var cloth_names: PackedStringArray = []
@export var cloth_colors: PackedColorArray = []
## Maletín en la mano derecha.
@export var briefcase := false

var running := false
var finished := false
var _model: Node3D
var _anim: AnimationPlayer
var _next := 1
var _poll := 0.0
## Esperando a que el primer punto salga de cámara (s acumulados).
var _waiting := false
var _wait_time := 0.0
var _spoken := false
var _check_view := 0.0
var _total_length := 0.0
var _travelled := 0.0
## ¿Isabella lo vio en pantalla? Sin eso, las `after_lines` («No lo sigas») no tienen a quién referirse.
var _seen := false
var _door: RefCounted
## Hasta cuándo (ms) se ve su comentario de después: si Isabella sale de la sala antes, se corta (no sigue en la sala nueva).
var _after_until := 0


func _ready() -> void:
    add_to_group("fleeing_survivors")
    visible = false
    if not once_flag.is_empty() and GameState.has_flag(once_flag):
        finished = true
        set_physics_process(false)
        return
    _build_model()


func _physics_process(delta: float) -> void:
    if finished:
        return
    if not running:
        _poll -= delta
        if _poll <= 0.0:
            _poll = 0.25
            if _waiting:
                # Aparece solo cuando nadie lo ve (a los 3 s empieza igual).
                _wait_time += 0.25
                if not _is_on_screen(_to_world(points[0])) or _wait_time >= OFFSCREEN_WAIT:
                    _start()
            elif _can_start():
                _waiting = true
                _wait_time = 0.0
        return
    _run(delta)


func _can_start() -> bool:
    if points.size() < 2 or trigger_flag.is_empty() or not GameState.has_flag(trigger_flag):
        return false
    return requires_flag.is_empty() or GameState.has_flag(requires_flag)


func _start() -> void:
    _waiting = false
    running = true
    visible = true
    position = points[0]
    _next = 1
    _travelled = 0.0
    _total_length = 0.0
    for i in range(1, points.size()):
        _total_length += points[i - 1].distance_to(points[i])
    _face((points[1] - points[0]), 1.0, 0.0)
    if _anim != null:
        _anim.speed_scale = RUN_SCALE
        _anim.play("z/" + RUN_CLIP)
    if not entry_sfx.is_empty():
        Sfx.play(entry_sfx, global_position, -2.0)
    if not exit_door.is_empty() and has_node(exit_door):
        _door = RUNNER_DOOR.new(get_node(exit_door), _to_world(points[points.size() - 2]))


## Velocidad real de la carrera.
func _run_speed() -> float:
    return speed if speed > 0.0 else float(RUN_NATURAL_SPEED.get(kind, 2.9)) * RUN_SCALE


## Punto del espacio de la sala en coordenadas globales.
func _to_world(point: Vector3) -> Vector3:
    var parent := get_parent() as Node3D
    return parent.to_global(point) if parent != null else point


## ¿Se ve este punto (a la altura del pecho) en la pantalla de la cámara activa?
func _is_on_screen(world_point: Vector3) -> bool:
    var camera := get_viewport().get_camera_3d()
    if camera == null:
        return false
    var chest := world_point + Vector3.UP * 1.0
    return not camera.is_position_behind(chest) and get_viewport().get_visible_rect().grow(40.0).has_point(camera.unproject_position(chest))


## Dice sus gritos (una sola vez), como subtítulos que no pausan.
func _speak() -> void:
    if _spoken or lines.is_empty():
        return
    _spoken = true
    Dialogue.shout(lines)


func _run(delta: float) -> void:
    var goal := points[_next]
    var to_goal := goal - position
    var step := _run_speed() * delta
    # Los gritos salen cuando entra en la pantalla (se mira 4 veces por segundo) o, si nunca se ve, a mitad del recorrido.
    _check_view -= delta
    if _check_view <= 0.0:
        _check_view = 0.25
        var on_screen := _is_on_screen(global_position)
        _seen = _seen or on_screen
        if not _spoken and (on_screen or _travelled >= _total_length * 0.5):
            _speak()
    # Llegando a la puerta de salida: la hoja se abre antes de que la cruce.
    if _door != null and _next == points.size() - 1 and to_goal.length() <= _run_speed() * 0.3:
        _door.swing()
    if to_goal.length() <= step:
        _travelled += to_goal.length()
        position = goal
        _next += 1
        if _next >= points.size():
            _speak()
            _exit()
        return
    var direction := to_goal.normalized()
    position += direction * step
    _travelled += step
    _face(direction, 1.0, delta)


## Gira el modelo hacia `direction`; con delta > 0 no pasa de MAX_TURN rad/s.
func _face(direction: Vector3, _weight: float, delta: float) -> void:
    if _model == null or Vector2(direction.x, direction.z).length() < 0.001:
        return
    var target := atan2(direction.x, direction.z)
    if delta <= 0.0:
        _model.rotation.y = target
    else:
        _model.rotation.y += clampf(angle_difference(_model.rotation.y, target), -MAX_TURN * delta, MAX_TURN * delta)


## Llegó al último punto (fuera de cámara): desaparece, marca la bandera y deja los avisos para después.
func _exit() -> void:
    running = false
    finished = true
    visible = false
    set_physics_process(false)
    if not exit_sfx.is_empty():
        Sfx.play(exit_sfx, global_position, -2.0)
    if not once_flag.is_empty():
        GameState.set_flag(once_flag)
    if not chaser_flag.is_empty():
        get_tree().create_timer(2.0).timeout.connect(func() -> void: GameState.set_flag(chaser_flag))
    if not after_sfx.is_empty() or not after_lines.is_empty():
        get_tree().create_timer(3.0, false).timeout.connect(_after)   # en pausa (leyendo) no corre


## Grito lejano y comentario. El comentario solo si Isabella lo vio correr, sigue en esta sala y no hay un diálogo abierto
## (dev-7: «No lo sigas» salía al entrar a la sala de espera, sin que se hubiera visto a nadie).
func _after() -> void:
    if not after_sfx.is_empty():
        Sfx.play(after_sfx, global_position, -2.0, 0.05, after_pitch)
    if after_lines.is_empty() or not _seen or not is_inside_tree():
        return
    var loader: SceneLoader = SceneLoader._instance
    if Dialogue.is_open() or (loader != null and loader.busy):
        return
    Dialogue.shout(after_lines)
    _after_until = Time.get_ticks_msec() + int(Dialogue.SHOUT_SECONDS * 1000.0 * after_lines.size())


func _exit_tree() -> void:
    if Time.get_ticks_msec() < _after_until:
        Dialogue.stop_shout()



# --- Aspecto (levels/kit/civilian_look.gd) -------------------------------------------------------------------------

func _build_model() -> void:
    _model = LOOK.build_model(self, kind, cloth_names, cloth_colors)
    if _model == null:
        return
    var skeleton := LOOK.find_skeleton(_model)
    if skeleton == null:
        return
    if briefcase:
        LOOK.attach_briefcase(skeleton)
    _anim = AnimationPlayer.new()
    _anim.name = "AnimationPlayer"
    add_child(_anim)
    _anim.root_node = _anim.get_path_to(_model)
    _anim.add_animation_library(&"z", LOOK.library_for(_model, skeleton, PackedStringArray([RUN_CLIP])))
    _anim.speed_scale = RUN_SCALE
    _anim.play("z/" + RUN_CLIP)
    _anim.seek(0.0, true)
    _anim.pause()
