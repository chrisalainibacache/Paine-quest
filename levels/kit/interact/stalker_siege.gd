extends Interactable
## Asedio del vagón: Isabella entró corriendo con el fierro y Skull golpea la puerta. Si no la traba, a los segundos la hoja cede y el gancho
## entra: pega si está cerca. Trabada, sigue golpeando hasta que Isabella termina de hablar con Rojas, saca la llave o pasa un rato; ahí se
## calla de golpe y se le oye pasar por el techo hacia el otro lado. Después el fierro se puede sacar desde adentro: nadie queda encerrado.

const HELD_BAR := preload("res://levels/kit/held_bar.gd")
const DOOR := preload("res://actors/enemies/stalker/stalker_door.gd")
const STALKER := preload("res://actors/enemies/stalker/stalker.gd")
const TRAIN := preload("res://levels/kit/interact/stalker_train.gd")
const DATA := preload("res://data/enemies/stalker.tres")
const OUT := "train:bar_out"
## Trabar la puerta: segundos hasta que la hoja cede. Los golpes avisan antes.
const HOLD_SECONDS := 5.6
const ROUNDS := 5
const HOOK_REACH := 2.3
const BARRED_SECONDS := 15.0
const BANG_EVERY := 1.35
## Cámara cerca de la puerta mientras dura lo urgente (la de la sala la muestra a 10 m).
const CLOSE_FROM := Vector3(3.7, 2.0, -0.3)
const CLOSE_TO := Vector3(-0.2, 0.92, 0.05)
const CLOSE_LIMIT := 2.3

@export var door_path: NodePath
@export var spawn := ""
## Bandera que corta los golpes al tiro (ya sacó la llave: vienen otros por el fondo).
@export var key_flag := ""
## Bandera de la conversación: los golpes siguen mientras hablan y se cortan cuando termina.
@export var talk_flag := ""
## El cuerpo viene con la sala, como en stalker_train.gd.
@export var body: PackedScene
@export var quiet_lines: PackedStringArray = []

enum Step { OFF, OPEN, HOOK, BARRED, QUIET }

var step := Step.OFF
var _time := 0.0
var _bang := 0.6
var _round := 0
var _door: Node3D
var _skull: Stalker
var _bar: Node3D
var _hit := false
var _camera: Camera3D
var _close_left := 1.6


func _init() -> void:
    prompt = "TRABAR"
    process_mode = Node.PROCESS_MODE_ALWAYS   # los golpes siguen aunque Rojas esté hablando


func _ready() -> void:
    super()
    if SceneLoader._instance == null:
        set_physics_process(false)   # la sala sola, sin juego (pruebas y herramientas)
        return
    SceneLoader._instance.room_changed.connect(_on_arrived, CONNECT_ONE_SHOT)


func _on_arrived(room: Room) -> void:
    if not room.is_ancestor_of(self):
        return
    HELD_BAR.sync(SceneLoader._instance.player)
    if GameState.has_flag(HELD_BAR.PLACED) and not GameState.has_flag(OUT):
        _place_bar()
        _lock_door(true)
    if GameState.get_flag(TRAIN.STAGE, "") != TRAIN.CHASE:
        step = Step.QUIET
        return
    _lock_door(true)
    if GameState.has_flag(HELD_BAR.PLACED):
        step = Step.BARRED   # la partida se retomó con la puerta ya trabada
        return
    step = Step.OPEN
    _skull = STALKER.new()
    _skull.player = SceneLoader._instance.player
    _skull.visible = false
    room.get_node("Enemies").add_child(_skull)


## Mientras él está al otro lado, la puerta no se usa como puerta.
func _lock_door(locked: bool) -> void:
    var door := get_node(door_path)
    if locked and door.is_in_group("interactables"):
        door.remove_from_group("interactables")
    elif not locked and not door.is_in_group("interactables"):
        door.add_to_group("interactables")


func can_interact() -> bool:
    match step:
        Step.OPEN:
            return true
        Step.QUIET:
            return GameState.has_flag(HELD_BAR.PLACED) and not GameState.has_flag(OUT)
    return false


func interact(player: Player) -> void:
    player.play_action("Interact", 0.7)
    if step == Step.OPEN:
        GameState.set_flag(HELD_BAR.PLACED)
        HELD_BAR.sync(player)
        _place_bar()
        Sfx.play("impact_metal", global_position + Vector3.UP, 3.0, 0.03, 0.9)
        Sfx.play("locked", global_position + Vector3.UP, 0.0, 0.03, 0.8)
        step = Step.BARRED
        _time = 0.0
        _bang = 0.9
        await get_tree().create_timer(0.6, false).timeout
        return
    GameState.set_flag(OUT)
    _bar.queue_free()
    Sfx.play("impact_metal", global_position, -2.0, 0.05, 1.0)
    _lock_door(false)
    await get_tree().create_timer(0.5, false).timeout


func _place_bar() -> void:
    _bar = Node3D.new()
    var bar := HELD_BAR.make_mesh()
    bar.rotation = Vector3(0.0, PI / 2.0, PI / 2.0)
    bar.scale = Vector3(1.0, 1.25, 1.0)
    _bar.add_child(bar)
    add_child(_bar)
    _bar.global_position = global_position + Vector3(-0.18, 1.08, 0.0)


func _physics_process(delta: float) -> void:
    var player := SceneLoader._instance.player
    if player == null or not player.is_alive():
        return
    _tick_camera(delta, player)
    if step in [Step.OFF, Step.QUIET] or SceneLoader.is_busy():
        return
    if _door == null:
        _door = DOOR.at_marker(SceneLoader._instance.room, (SceneLoader._instance.room.get_node("Spawns/" + spawn) as Node3D).global_transform)
        _door.process_mode = Node.PROCESS_MODE_ALWAYS   # si no, con un mensaje abierto la hoja se queda a medio abrir
    if step != Step.BARRED and get_tree().paused:
        return
    _time += delta
    match step:
        Step.OPEN: _tick_open(delta)
        Step.HOOK: _tick_hook(player)
        Step.BARRED: _tick_barred(delta, player)


## La cámara cercana se usa hasta un momento después de trabar, o hasta que Isabella se aleja.
func _tick_camera(delta: float, player: Player) -> void:
    var room := SceneLoader._instance.room
    var wanted := step in [Step.OPEN, Step.HOOK] or (step == Step.BARRED and _close_left > 0.0 and not GameState.has_flag(OUT) and _camera != null)
    if step == Step.BARRED and not get_tree().paused:
        _close_left -= delta
    wanted = wanted and player.global_position.distance_to(global_position) < CLOSE_LIMIT
    if wanted and (_camera == null or not _camera.current):
        if _camera == null:
            _camera = Camera3D.new()
            _camera.fov = 56.0
            add_child(_camera)
            _camera.look_at_from_position(global_position + CLOSE_FROM, global_position + CLOSE_TO)
        _camera.make_current()
        player.set_camera(_camera)
    elif not wanted and _camera != null and _camera.current:
        room.pick_camera_for(player)
        room.get_active_camera().make_current()
        player.set_camera(room.get_active_camera())


## Cada golpe abre un poco más la hoja.
func _tick_open(delta: float) -> void:
    _bang -= delta
    if _bang <= 0.0:
        _bang = 1.1
        _door.rattle(0.18 + 0.1 * _time)
    if _time < HOLD_SECONDS:
        return
    step = Step.HOOK
    _time = 0.0
    _hit = false
    _door.burst_open()
    # Está parado afuera, más abajo que el piso del coche: por el hueco solo cabe el brazo.
    _skull.global_position = _door.global_position - _door.inward * 0.72 + Vector3.DOWN * 0.45
    _skull.look.rotation.y = atan2(_door.inward.x, _door.inward.z)
    _skull.look.pose.stoop = 1.0
    _skull.visible = true
    _skull.hold_for_scene()
    _skull.look.play("golpe", 0.9, 0.0, 0.5)
    Sfx.play("creature_scream_far", _door.global_position + Vector3.UP * 1.5, 4.0, 0.03, 0.85)


## La hoja cedió: el gancho entra buscándola.
func _tick_hook(player: Player) -> void:
    if _time > 0.7:
        _skull.look.anim.speed_scale = -1.1   # lo retira por donde entró
    if _time > 0.4 and not _hit:
        _hit = true
        var gap := player.global_position.distance_to(_door.global_position)
        if gap < HOOK_REACH and player.can_be_hit():
            if player.health <= int(DATA.strike_damage):
                player.seize(_door.global_position, 3.2)
                Sfx.play("bite", player.global_position, 2.0, 0.04, 0.7)
            else:
                player.knock_down(DATA.strike_damage, _door.global_position - _door.inward)
            Sfx.play("hit_heavy", player.global_position + Vector3.UP, 2.0, 0.05, 0.8)
    if _time > 1.05:
        _skull.visible = false
    if _time < 1.4:
        return
    _skull.phase = Stalker.Phase.WAIT
    _door.swing(false, 0.2)
    _round += 1
    _time = 1.2   # la próxima vez cede antes
    _bang = 0.8
    if _round >= ROUNDS:
        _go_quiet()
    else:
        step = Step.OPEN


func _tick_barred(delta: float, player: Player) -> void:
    if not key_flag.is_empty() and GameState.has_flag(key_flag):
        _go_quiet()
        return
    var talking := Dialogue.is_speaking()
    var talked := not talk_flag.is_empty() and GameState.has_flag(talk_flag)
    if not talking and ((talked and _time > 3.0) or _time > BARRED_SECONDS) and not player.controls_locked:
        _go_quiet()
        return
    _bang -= delta
    if _bang <= 0.0:
        _bang = BANG_EVERY * randf_range(0.8, 1.35) * (1.4 if talking else 1.0)
        _door.rattle(0.07)


## Se calla de golpe. Un respiro, y los pasos cruzan el techo hacia el otro lado.
func _go_quiet() -> void:
    step = Step.QUIET
    GameState.set_flag(TRAIN.STAGE, TRAIN.DONE)
    AudioDirector.hush(4.0)
    if not GameState.has_flag(HELD_BAR.PLACED):
        GameState.set_flag(HELD_BAR.PLACED)   # el fierro ya no hace falta: lo deja
        GameState.set_flag(OUT)
        HELD_BAR.sync(SceneLoader._instance.player)
        _lock_door(false)
    var tween := create_tween()
    tween.tween_interval(1.7)
    for i in 7:
        tween.tween_callback(Sfx.play.bind("creature_step_far", global_position + Vector3(1.0 + i * 2.0, 3.0, 0.0), 4.0, 0.04, 0.78 if i % 2 == 0 else 0.73))
        tween.tween_callback(Input.vibrate_handheld.bind(45))
        tween.tween_interval(0.62 if i % 2 == 0 else 0.74)
    if quiet_lines.is_empty():
        return
    await get_tree().create_timer(3.4, false).timeout
    if is_inside_tree() and not Dialogue.is_open() and SceneLoader.intros_enabled:
        Dialogue.shout(Array(quiet_lines))


## Salió por el otro lado sin esperar a que se callara: él da la vuelta igual.
func _exit_tree() -> void:
    if step in [Step.OPEN, Step.HOOK, Step.BARRED]:
        GameState.set_flag(TRAIN.STAGE, TRAIN.DONE)
        if not GameState.has_flag(HELD_BAR.PLACED):
            GameState.set_flag(HELD_BAR.PLACED)
            GameState.set_flag(OUT)
