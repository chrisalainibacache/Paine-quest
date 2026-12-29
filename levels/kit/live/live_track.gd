extends AudioStreamPlayer
## Una pista grabada (la música, o todos los sonidos de la escena en una sola toma) pegada al reloj de una escena en vivo: el segundo 5 de la
## escena siempre suena igual. Si un toque adelanta el reloj, o el teléfono se atrasa, la pista salta y lo alcanza.
## `spec`: [archivo, bus, decibeles[, desde, [[segundo de la escena, dB]…]]]. `desde`: qué segundo del archivo suena al partir la escena.
## La curva se suma a los decibeles; donde baja de OFF la pista no suena. La que trae curva se aparta sola cuando alguien habla.

const SLIP := 0.18   # menos que esto no se nota, y corregirlo a cada rato sí
const OFF := -50.0
const ASIDE := -3.0   # cuánto baja mientras hay un texto en pantalla

var _spec: Array = []
var _since := 0.0


func setup(spec: Array) -> void:
    _spec = spec
    stream = load(spec[0])
    bus = spec[1]
    volume_db = level_of(spec, 0.0)
    _since = float(spec[3]) if spec.size() > 3 else 0.0


## Los decibeles que le tocan a esa pista en ese segundo de la escena.
static func level_of(spec: Array, clock: float) -> float:
    if spec.size() < 5:
        return float(spec[2])
    var curve: Array = spec[4]
    var level := float(curve[0][1])
    for i in curve.size() - 1:
        if clock >= float(curve[i][0]):
            level = remap(minf(clock, float(curve[i + 1][0])), float(curve[i][0]), float(curve[i + 1][0]), float(curve[i][1]), float(curve[i + 1][1]))
    return float(spec[2]) + level


func follow(clock: float, lines: Array[Dictionary]) -> void:
    var at := clock + _since
    var level := level_of(_spec, clock)
    if clock < 0.0 or level <= OFF or at >= stream.get_length() - 0.05:
        stop()
        return
    if _spec.size() > 4:
        level += ASIDE * _talk(clock, lines)
    volume_db = level
    if not playing:
        play(at)
    elif absf(get_playback_position() + AudioServer.get_time_since_last_mix() - at) > SLIP:
        seek(at)


## Cuánto se está hablando, de 0 a 1: entra un poco antes de la línea y vuelve de a poco.
func _talk(clock: float, lines: Array[Dictionary]) -> float:
    var most := 0.0
    for line in lines:
        most = maxf(most, minf(smoothstep(-0.3, 0.1, clock - float(line["at"])), smoothstep(-0.6, 0.0, float(line["until"]) - clock)))
    return most


func leave(seconds: float) -> void:
    var fade := create_tween()
    fade.tween_property(self, "volume_db", -60.0, seconds)
    fade.tween_callback(queue_free)
