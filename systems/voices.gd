class_name Voices
extends Node
## Voces grabadas por personas (tools/audio/build_voices.py). Una línea suena sola cuando su texto EXACTO aparece en pantalla, sea en una escena
## (letterbox.gd) o en un mensaje (dialogue.gd); la que no tiene voz queda como siempre, en silencio. En las escenas la boca se abre con ella.

const LIST := "res://data/voices.json"
const FOLDER := "res://assets/audio/voice/"
## Entre que aparece el texto y empieza a hablar.
const DELAY := 0.10
const JAW := "Bip01 MJaw"
const JAW_DEGREES := 12.5
const CUT_TIME := 0.08   # si se la salta, se apaga en este tiempo (de golpe suena un chasquido)

static var _instance: Voices
static var _list: Dictionary = {}
## Para las pruebas: la última línea que se pidió con voz.
static var last := ""

var _player := AudioStreamPlayer.new()
var _token := 0


static func list() -> Dictionary:
    if _list.is_empty():
        _list = JSON.parse_string(FileAccess.get_file_as_string(LIST))
    return _list


static func has(text: String) -> bool:
    return list().has(text)


## Cuánto demora en decirse, contando la espera (0 = sin voz).
static func seconds(text: String) -> float:
    return DELAY + float(list()[text]["seconds"]) if has(text) else 0.0


## Dice la línea, si alguien la grabó. Corta la anterior solo si esta también tiene voz.
static func speak(text: String) -> void:
    if not has(text):
        return
    last = text
    if not is_instance_valid(_instance):
        _instance = Voices.new()
        _instance.name = "Voices"
        _instance.process_mode = Node.PROCESS_MODE_ALWAYS   # los mensajes pausan el juego
        (Engine.get_main_loop() as SceneTree).root.add_child(_instance)
    _instance._speak(String(list()[text]["file"]))


## Se saltaron la línea, o la escena se cortó.
static func stop() -> void:
    if is_instance_valid(_instance):
        _instance._stop()


static func is_speaking() -> bool:
    return is_instance_valid(_instance) and _instance._player.playing


func _ready() -> void:
    add_child(_player)


func _speak(file: String) -> void:
    _token += 1
    var token := _token
    var stream := load(FOLDER + file + ".ogg") as AudioStream
    await get_tree().create_timer(DELAY, true).timeout
    if token != _token:
        return
    _player.stream = stream
    _player.bus = Sfx.room_bus()   # con el eco de la sala, como todo lo demás
    _player.volume_db = 0.0
    _player.play()


func _stop() -> void:
    _token += 1
    if _player.playing:
        var token := _token
        create_tween().tween_property(_player, "volume_db", -40.0, CUT_TIME)
        await get_tree().create_timer(CUT_TIME, true).timeout
        if token == _token:
            _player.stop()


## Abre la boca de quien habla como suena la voz en el segundo `since` de la línea. Va después de poner la actuación del cuadro. Las caras de
## estos personajes traen la boca movida por el texto; con voz manda la voz.
static func move_mouth(text: String, since: float, skeletons: Array) -> void:
    if not has(text) or since > seconds(text) + 0.15:
        return
    var curve: Array = list()[text]["mouth"]
    var at := (since - DELAY) * 30.0
    var i := int(floorf(at))
    var open := lerpf(_at(curve, i), _at(curve, i + 1), at - i)
    for skeleton: Skeleton3D in skeletons:
        var jaw := skeleton.find_bone(JAW)
        if jaw < 0:
            continue
        var rest := skeleton.get_bone_rest(jaw).basis.get_rotation_quaternion()
        var axis := skeleton.get_bone_global_rest(jaw).basis.orthonormalized().inverse() * Vector3.RIGHT
        skeleton.set_bone_pose_rotation(jaw, rest * Quaternion(axis.normalized(), deg_to_rad(JAW_DEGREES * open)))


static func _at(curve: Array, i: int) -> float:
    return float(curve[i]) if i >= 0 and i < curve.size() else 0.0
