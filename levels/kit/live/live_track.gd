extends AudioStreamPlayer
## Una pista grabada (la música, o todos los sonidos de la escena en una sola toma) pegada al reloj de una escena en vivo: el segundo 5 de la
## pista suena en el segundo 5 de la escena. Si un toque adelanta el reloj, o el teléfono se atrasa, la pista salta y lo alcanza.

const SLIP := 0.18   # menos que esto no se nota, y corregirlo a cada rato sí


## `spec`: [archivo, bus, decibeles].
func setup(spec: Array) -> void:
    stream = load(spec[0])
    bus = spec[1]
    volume_db = float(spec[2])


func follow(clock: float) -> void:
    if clock < 0.0 or clock >= stream.get_length() - 0.05:
        return
    if not playing:
        play(clock)
    elif absf(get_playback_position() + AudioServer.get_time_since_last_mix() - clock) > SLIP:
        seek(clock)


func leave(seconds: float) -> void:
    var fade := create_tween()
    fade.tween_property(self, "volume_db", -60.0, seconds)
    fade.tween_callback(queue_free)
