class_name SoundCues
extends Node3D
## Secuencia de sonidos con lugar y tiempo (pasos en el techo, golpes en las ventanas): el susto se oye, no solo se lee.
## La reproduce su padre StoryBeat o, con `with_intro`, SceneLoader antes de la primera intro de la sala.
## Usa un tween propio: si la sala se descarga a medias, la secuencia se corta sola.

## «segundo:sonido:volumen dB:tono:x,y,z» (coordenadas de la sala).
@export var cues: PackedStringArray = []
## Silencio después del último sonido, antes de que alguien hable.
@export var tail := 0.6
## La música baja a silencio mientras dura la secuencia.
@export var hush_music := true
## Vibración corta del teléfono con cada sonido (milisegundos; 0 = no vibra).
@export var vibrate_ms := 0
## Suena junto con la primera intro de la sala (grupo intro_rumbles de SceneLoader): no la atrasa.
@export var with_intro := false


func _ready() -> void:
    if with_intro:
        add_to_group("intro_rumbles")


## Reproduce la secuencia y espera a que termine (con `with_intro` vuelve al tiro). Sigue sonando aunque un mensaje pause el juego.
func play() -> void:
    if cues.is_empty():
        return
    if with_intro:
        _run()
        return
    await _run()


func _run() -> void:
    if hush_music:
        AudioDirector.hush(duration())
    var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    var elapsed := 0.0
    for cue: String in cues:
        var at := float(cue.get_slice(":", 0))
        if at > elapsed:
            tween.tween_interval(at - elapsed)
            elapsed = at
        tween.tween_callback(_play_cue.bind(cue))
    tween.tween_interval(maxf(tail, 0.01))
    await tween.finished


## Segundos que dura la secuencia con su silencio final.
func duration() -> float:
    return (float(cues[-1].get_slice(":", 0)) if not cues.is_empty() else 0.0) + tail


func _play_cue(cue: String) -> void:
    var p := cue.get_slice(":", 4).split(",")
    var at := Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else Vector3.ZERO
    var room := owner as Node3D
    Sfx.play(cue.get_slice(":", 1), room.to_global(at) if room != null else to_global(at),
            float(cue.get_slice(":", 2)), 0.05, float(cue.get_slice(":", 3)))
    if vibrate_ms > 0:
        Input.vibrate_handheld(vibrate_ms)
