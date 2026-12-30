extends Node3D
## Escena en vivo con planos de cámara propios, dentro de la sala y con los personajes del juego (no es un video).
## Todo depende del reloj `clock`: la actuación sale de animaciones horneadas (tools/cinematics), las cámaras de `shots`, los textos de
## `lines` y los golpes de `cues`; por eso adelantar una línea es solo mover el reloj. No se salta: un toque pasa a la línea siguiente
## cuando la actual lleva 1 s a la vista. Restaura todo al terminar o si se aborta (scene_lock.gd). Los datos van en un script hijo.

signal finished(completed: bool)

const LETTERBOX := preload("res://ui/cinematic/letterbox.gd")
const SCENE_LOCK := preload("res://levels/kit/encounter/scene_lock.gd")
const TRACK := preload("res://levels/kit/live/live_track.gd")
const MIN_READ := 1.0
## Si el teléfono se queda pegado cargando, la escena espera: no se come un pedazo de golpe.
const MAX_STEP := 0.1

## {at, pos, look, fov[, to_pos, to_look, to_fov, up, follow: &"salinas"|&"isabella", shake, key: [pos, color, energía], rim: [pos, color, energía]]}
var shots: Array[Dictionary] = []
## {at, until, text}
var lines: Array[Dictionary] = []
## [segundo, Callable]
var cues: Array = []
## La música, y el sonido si va en una sola toma: la forma de cada una está en live_track.gd.
var tracks: Array[Array] = []
var length := 0.0
## {nombre del elenco: animación}
var acting: Dictionary = {}

## La corre SceneLoader al llegar a la sala, con la pantalla todavía en negro: el cambio de sala en curso no la corta.
var on_arrival := false
var cast: Node3D   # live_cast.gd
var clock := -1.0
var running := false
var _shot := -1
var _line := -1
var _cue := 0
var _player: Player
var _lock := SCENE_LOCK.new()
var _letterbox: CanvasLayer
var _camera: Camera3D
var _room: Room
var _previous: Camera3D
var _key: OmniLight3D
var _rim: OmniLight3D
var _aim := Vector3.ZERO
var _jolt := 0.0
var _sounding: Array[AudioStreamPlayer] = []


## Se sobrescribe: llena shots, lines, cues, acting y length.
func _write() -> void:
    pass


## Se sobrescribe: lo que cambia de a poco (vagón, lámpara, sangre). Solo depende de `t`.
func _stage(_t: float) -> void:
    pass


func play(player: Player, live_cast: Node3D) -> void:
    if running:
        return
    cast = live_cast
    _player = player
    if shots.is_empty():
        _write()
    running = true
    Dialogue.stop_shout()   # un grito de la sala anterior («¡Al vagón!») no queda escrito encima de la escena
    clock = 0.0
    _shot = -1
    _line = -1
    _cue = 0
    _previous = get_viewport().get_camera_3d()
    _lock.begin(get_tree(), player)
    _letterbox = LETTERBOX.new()
    add_child(_letterbox)
    _letterbox.open(0.25)
    (_letterbox.get_node("Catcher") as Control).gui_input.connect(_on_touch)
    _camera = Camera3D.new()
    _camera.near = 0.03
    add_child(_camera)
    var up := get_parent()
    while up != null and not up is Room:
        up = up.get_parent()
    _room = up as Room
    if _room != null:
        _room.scene_camera = _camera
    _key = _make_light()
    _rim = _make_light()
    _rim.light_specular = 0.0   # sin brillo: la luz no tiene sombra y se colaba por dentro de la boca
    cast.begin(player, acting)
    for spec in tracks:
        var track := TRACK.new()
        track.setup(spec)
        add_child(track)
        _sounding.append(track)
    _show(0.0)
    _camera.make_current()


func _make_light() -> OmniLight3D:
    var light := OmniLight3D.new()
    light.omni_range = 4.5
    light.omni_attenuation = 1.2
    add_child(light)
    return light


func _process(delta: float) -> void:
    if not running:
        return
    if not is_instance_valid(_player) or not _player.is_alive() or (SceneLoader.is_busy() and not on_arrival):
        stop(false)
        return
    _lock.reassert()
    if get_viewport().get_camera_3d() != _camera:   # la sala cambió de cámara justo al empezar: se usa esa al terminar
        _previous = get_viewport().get_camera_3d()
        _camera.make_current()
    if Dialogue.is_speaking():
        return
    clock += minf(delta, MAX_STEP)
    _jolt = maxf(_jolt - delta * 1.6, 0.0)
    while _cue < cues.size() and clock >= float(cues[_cue][0]):
        (cues[_cue][1] as Callable).call()
        _cue += 1
    if clock >= length:
        stop(true)
        return
    _show(clock)


func _follow(t: float) -> void:
    for track in _sounding:
        track.call("follow", t, lines)


## Pone la escena tal como va en el segundo `t`.
func _show(t: float) -> void:
    _follow(t)
    cast.pose(t)
    for line in lines:   # la boca de quien tiene voz grabada
        if t >= float(line["at"]) and Voices.has(line["text"]):
            Voices.move_mouth(line["text"], t - float(line["at"]), cast.skeletons_of(Dialogue.speaker_of(line["text"]).to_lower()))
    _stage(t)
    _show_line(t)
    var index := 0
    while index + 1 < shots.size() and t >= float(shots[index + 1]["at"]):
        index += 1
    var cut := index != _shot
    _shot = index
    _frame(shots[index], t, cut)


func _frame(shot: Dictionary, t: float, cut: bool) -> void:
    var from := float(shot["at"])
    var until := float(shots[_shot + 1]["at"]) if _shot + 1 < shots.size() else float(shot.get("hasta", length))   # `hasta`: después del último plano viene otra cosa
    var w := smoothstep(0.0, 1.0, (t - from) / maxf(until - from, 0.01)) if not shot.has("linear") else (t - from) / maxf(until - from, 0.01)
    var pos: Vector3 = shot["pos"]
    pos = pos.lerp(shot.get("to_pos", pos), w)
    var look: Vector3 = shot["look"]
    look = look.lerp(shot.get("to_look", look), w)
    if shot.has("follow"):   # el encuadre acompaña la cabeza, con un poco de retraso
        var head: Vector3 = cast.head_of(shot["follow"]) + look
        _aim = head if cut else _aim.lerp(head, 1.0 - exp(-get_process_delta_time() * 3.5))
        look = _aim
    var fov: float = shot["fov"]
    _camera.fov = lerpf(fov, shot.get("to_fov", fov), w)
    # Cámara en mano: apenas respira; `_jolt` es el remezón de un golpe.
    var hand: float = float(shot.get("shake", 0.35)) * 0.006 + _jolt * _jolt * 0.05
    var speed := 1.0 + _jolt * 14.0
    var drift := Vector3(sin(t * 0.9 * speed + 1.0) + sin(t * 1.7 * speed), sin(t * 1.1 * speed + 2.0) + sin(t * 2.3 * speed + 0.5), sin(t * 0.7 * speed)) * hand
    _camera.position = pos + drift * 0.6
    _camera.look_at(to_global(look + drift), shot.get("up", Vector3.UP))
    if cut:   # en los primeros planos la sombra de la lámpara mancha la cara: se apaga (y ahorra)
        _soft_face(shot.has("follow"))
    _light(_key, shot.get("key", []))
    _light(_rim, shot.get("rim", []))


## Se sobrescribe si la escena tiene una luz con sombra encima de las caras.
func _soft_face(_close: bool) -> void:
    pass


func _light(light: OmniLight3D, data: Array) -> void:
    light.visible = not data.is_empty()
    if light.visible:
        light.position = data[0]
        light.light_color = data[1]
        light.light_energy = data[2]


func _show_line(t: float) -> void:
    var now := -1
    for i in lines.size():
        if t >= float(lines[i]["at"]) and t < float(lines[i]["until"]):
            now = i
    if now == _line:
        return
    _line = now
    if now < 0:
        _letterbox.clear_line()
    else:
        _letterbox.show_line(lines[now]["text"])


func _on_touch(event: InputEvent) -> void:
    var pressed := event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed or event is InputEventMouseButton and (event as InputEventMouseButton).pressed
    if running and pressed and _line >= 0 and clock - float(lines[_line]["at"]) >= MIN_READ:
        clock = maxf(clock, float(lines[_line]["until"]))
        Voices.stop()


## Remezón de cámara (0 a 1), para los golpes.
func jolt(strength: float) -> void:
    _jolt = maxf(_jolt, strength)


func stop(completed: bool) -> void:
    if not running:
        return
    running = false
    Voices.stop()
    for track in _sounding:
        track.call("leave", 1.2 if completed else 0.4)
    _sounding.clear()
    if completed:
        cast.pose(length)
        _stage(length)
    cast.end()
    _lock.end()
    if is_instance_valid(_letterbox):
        _letterbox.close(0.25)
    if is_instance_valid(_room):   # la que toca donde quedó Isabella, que pudo cambiar mientras tanto
        _room.scene_camera = null
        _previous = _room.get_active_camera() if _room.get_active_camera() != null else _previous
    if is_instance_valid(_previous) and _previous.is_inside_tree():
        _previous.make_current()
    for node: Node in [_camera, _key, _rim]:
        if is_instance_valid(node):
            node.queue_free()
    finished.emit(completed)


func _exit_tree() -> void:
    if running:
        stop(false)
