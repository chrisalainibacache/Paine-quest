extends Interactable
## Asedio del vagón: Isabella entra corriendo con Skull detrás, cierra la puerta y él la golpea. Si no la traba con el fierro que está apoyado al
## lado, a los segundos la hoja cede y el gancho entra: pega si está cerca. Trabada, sigue golpeando hasta que ella termina de hablar con
## Rojas, saca la llave o pasa un rato; ahí se calla de golpe y se le oye pasar por el techo hacia el otro lado. Después el fierro se puede
## sacar desde adentro: nadie queda encerrado. Lo que hacen las manos de ella está en levels/kit/wagon_door_scene.gd.

const DOOR := preload("res://actors/enemies/stalker/stalker_door.gd")
const OUTSIDE := preload("res://levels/kit/stalker_outside.gd")
const TRAIN := preload("res://levels/kit/interact/stalker_train.gd")
const IRON_BAR := preload("res://levels/kit/iron_bar.gd")
const LENS := preload("res://levels/kit/door_lens.gd")
const SCENE := preload("res://levels/kit/wagon_door_scene.gd")
## El fierro está puesto, y ya se sacó.
const BARRED := "train:barred"
const OUT := "train:bar_out"
## Trabar la puerta: segundos hasta que la hoja cede. Los golpes avisan antes.
const HOLD_SECONDS := 6.0
const ROUNDS := 5
const BARRED_SECONDS := 15.0
const BANG_EVERY := 1.5
@export var door_path: NodePath
@export var spawn := ""
## Bandera que corta los golpes al tiro (ya sacó la llave: vienen otros por el fondo).
@export var key_flag := ""
## Bandera de la conversación: los golpes siguen mientras hablan y se cortan cuando termina.
@export var talk_flag := ""
## El cuerpo viene con la sala, como en stalker_train.gd.
@export var body: PackedScene
@export var quiet_lines: PackedStringArray = []

enum Step { OFF, SHUT, OPEN, PLACING, HOOK, BARRED, QUIET, TAKING_OUT }

var step := Step.OFF
var _time := 0.0
var _bang := 0.6
var _round := 0
var _room: Room
var _door: Node3D
var _outside: RefCounted
var _bar: Node3D
var _scene: RefCounted
var _hit := false
var _lens: RefCounted


func _init() -> void:
    prompt = "TOMAR EL FIERRO"
    process_mode = Node.PROCESS_MODE_ALWAYS   # los golpes siguen aunque Rojas esté hablando


func _ready() -> void:
    super()
    set_physics_process(false)
    if SceneLoader._instance != null:   # la sala sola, sin juego (pruebas y herramientas), no hace nada
        SceneLoader._instance.room_changed.connect(_on_arrived, CONNECT_ONE_SHOT)


## Con la pantalla en negro: el fierro donde corresponda y, si él viene detrás, la puerta abierta y Skull afuera.
func _on_arrived(room: Room) -> void:
    if not room.is_ancestor_of(self):
        return
    _room = room
    _lens = LENS.new(room, self, _wall())
    _bar = IRON_BAR.make()
    add_child(_bar)
    _bar.global_transform = SCENE.seated(_wall()) if _is_barred() else SCENE.leaning(_wall())
    _lock_door(_is_barred())
    if _is_barred():
        prompt = "SACAR EL FIERRO"
    if GameState.get_flag(TRAIN.STAGE, "") != TRAIN.CHASE:
        step = Step.QUIET
        set_physics_process(_is_barred())
        return
    set_physics_process(true)
    _lock_door(true)
    _open_the_wall()
    if _is_barred():
        step = Step.BARRED   # la partida se retomó con la puerta ya trabada
        return
    var player := SceneLoader._instance.player
    _scene = SCENE.new(player, _door, _bar, _wall())
    _scene.start("shut")
    _scene.tick(0.0)
    step = Step.SHUT


func _is_barred() -> bool:
    return GameState.has_flag(BARRED) and not GameState.has_flag(OUT)


## Pie del muro, en el centro de la puerta.
func _wall() -> Vector3:
    return global_position + Vector3(-0.4, 0.0, 0.0)


## Una sola hoja con bisagra desde ahora, el andén a la vista por el hueco y Skull afuera.
func _open_the_wall() -> void:
    _door = DOOR.at_marker(_room, (_room.get_node("Spawns/" + spawn) as Node3D).global_transform)
    _door.process_mode = Node.PROCESS_MODE_ALWAYS   # si no, con un mensaje abierto la hoja se queda a medio abrir
    _door.stay()
    (_room.get_node("Outside") as Node3D).visible = true
    (_room.get_node("Doors/NightBehind") as Node3D).visible = false
    _outside = OUTSIDE.new(_room, _door, _wall())


## Mientras él está al otro lado, la puerta no se usa como puerta.
func _lock_door(locked: bool) -> void:
    var door := get_node(door_path)
    if locked and door.is_in_group("interactables"):
        door.remove_from_group("interactables")
    elif not locked and not door.is_in_group("interactables"):
        door.add_to_group("interactables")


func can_interact() -> bool:
    return step == Step.OPEN or (step == Step.QUIET and _is_barred())


## Vuelve al tiro: las manos las lleva la escena cuadro a cuadro, con el control tomado hasta que termina.
func interact(player: Player) -> void:
    if _scene == null:
        _scene = SCENE.new(player, _door, _bar, _wall())
    _time = 0.0
    if step == Step.OPEN:
        step = Step.PLACING
        _bang = 0.55
        _scene.start("bar")
        return
    step = Step.TAKING_OUT
    _scene.start("unbar")


func _physics_process(delta: float) -> void:
    var player := SceneLoader._instance.player
    if player == null or not player.is_alive():
        return
    _lens.tick(player, step not in [Step.OFF, Step.QUIET, Step.TAKING_OUT])
    if step in [Step.OFF, Step.QUIET]:
        return
    if step == Step.SHUT:
        _tick_shut(delta)
        return
    if SceneLoader.is_busy() or (step != Step.BARRED and get_tree().paused):
        return
    _time += delta
    _tick_bang(delta)
    match step:
        Step.TAKING_OUT: _tick_out(delta)
        Step.OPEN: _tick_open(delta)
        Step.PLACING: _tick_placing(delta)
        Step.HOOK: _tick_hook(player)
        Step.BARRED: _tick_barred(delta, player)


## Entra, se da vuelta y cierra, con él viniendo por afuera.
func _tick_shut(delta: float) -> void:
    var before: float = _scene.time()
    var going: bool = _scene.tick(delta)
    var now: float = _scene.time()
    _outside.come(now)
    if before < SCENE.SLAM and now >= SCENE.SLAM:
        Sfx.play("door_metal", _wall() + Vector3.UP, 6.0, 0.03, 0.75)
        Sfx.play("impact_metal", _wall() + Vector3.UP, 3.0, 0.03, 0.6)
        Input.vibrate_handheld(60)
    if going:
        return
    _scene.finish()
    _arrive.call_deferred()
    step = Step.OPEN
    _time = 0.0
    _bang = 0.9


## El control vuelve cuando también terminó el cambio de sala.
func _arrive() -> void:
    while SceneLoader.is_busy():
        await get_tree().physics_frame
    SceneLoader._instance.player.controls_locked = false


## La hoja se sacude con cada embestida; trabada, el fierro salta y aguanta.
func _tick_bang(delta: float) -> void:
    if _outside == null or step in [Step.HOOK, Step.TAKING_OUT] or not _outside.tick(delta):
        return
    var held := step == Step.BARRED or _seated()
    _door.rattle(0.035 if held else minf(0.12 + 0.06 * _time, 0.4))
    if held:
        IRON_BAR.shake(_bar, SCENE.seated(_wall()).origin)


func _seated() -> bool:
    return step == Step.PLACING and _time > SCENE.SEATED


## Se calló: ella saca el fierro y la puerta vuelve a ser una puerta.
func _tick_out(delta: float) -> void:
    if _scene.tick(delta):
        return
    _scene.finish()
    SceneLoader._instance.player.controls_locked = false
    GameState.set_flag(OUT)
    Sfx.play("impact_metal", _bar.global_position, -4.0, 0.05, 1.0)
    _lock_door(false)
    step = Step.QUIET


func _tick_placing(delta: float) -> void:
    var before: float = _scene.time()
    var going: bool = _scene.tick(delta)
    _bang -= delta
    if _bang <= 0.0:
        _bang = 1.35
        _outside.ram()
    if before < SCENE.SEATED and _scene.time() >= SCENE.SEATED:
        GameState.set_flag(BARRED)
        Sfx.play("impact_metal", _wall() + Vector3.UP, 4.0, 0.03, 0.9)
        Sfx.play("locked", _wall() + Vector3.UP, 1.0, 0.03, 0.8)
        Input.vibrate_handheld(40)
    if going:
        return
    _scene.finish()
    SceneLoader._instance.player.controls_locked = false
    prompt = "SACAR EL FIERRO"
    step = Step.BARRED
    _time = 0.0
    _bang = 0.9


## Cada golpe abre un poco más la hoja.
func _tick_open(delta: float) -> void:
    _bang -= delta
    if _bang <= 0.0:
        _bang = 1.3
        _outside.ram()
    if _time < HOLD_SECONDS:
        return
    step = Step.HOOK
    _time = 0.0
    _hit = false
    _door.burst_open()
    _outside.reach_in()
    Sfx.play("creature_scream_far", _door.global_position + Vector3.UP * 1.5, 4.0, 0.03, 0.85)


## La hoja cedió: el gancho entra buscándola.
func _tick_hook(player: Player) -> void:
    if _time > 0.7:
        _outside.pull_back()
    if _time > 0.4 and not _hit:
        _hit = true
        _outside.strike(player)
    if _time < 1.4:
        return
    _outside.stand()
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
        _bang = BANG_EVERY * randf_range(0.85, 1.35) * (1.4 if talking else 1.0)
        _outside.ram()


## Se calla de golpe. Un respiro, y los pasos cruzan el techo hacia el otro lado.
func _go_quiet() -> void:
    step = Step.QUIET
    GameState.set_flag(TRAIN.STAGE, TRAIN.DONE)
    AudioDirector.hush(4.0)
    if not GameState.has_flag(BARRED):
        GameState.set_flag(BARRED)   # no alcanzó a usarlo: el fierro queda donde estaba
        GameState.set_flag(OUT)
        _lock_door(false)
    if _outside != null:
        _outside.leave()
    var tween := create_tween()
    tween.tween_interval(2.2)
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
    if step in [Step.SHUT, Step.OPEN, Step.PLACING, Step.HOOK, Step.BARRED]:
        GameState.set_flag(TRAIN.STAGE, TRAIN.DONE)
        if not GameState.has_flag(BARRED):
            GameState.set_flag(BARRED)
            GameState.set_flag(OUT)
