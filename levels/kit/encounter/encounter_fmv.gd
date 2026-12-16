extends RefCounted
## Parte «video» de una escena de encuentro (encounter_director.gd): decide si corre el FMV en lugar de la escena viva, lo arma con franjas y
## subtítulos, marca la bandera y, si el video falla, devuelve el mando a la escena viva (que sigue intacta como respaldo).
## Cambia el interruptor con `encounter_director.video_enabled` o quitando `video_path` de la escena.

const VIDEO := preload("res://levels/kit/encounter/encounter_video.gd")

var failed := false   # el video no cargó o no arrancó: se usa la escena viva
var done := false   # el video terminó entero
var node: Node   # encounter_video.gd mientras corre
var _d: Node   # el director


func _init(director: Node) -> void:
    _d = director


func wanted() -> bool:
    return _d.video_enabled and not failed and not _d.video_path.is_empty() and ResourceLoader.exists(VIDEO.resolve_path(_d.video_path))


## Empieza el FMV (franjas con subtítulos, controles/HUD/stick bloqueados). false = no se pudo cargar: sigue la escena viva.
func arm() -> bool:
    var video := VIDEO.new()
    video.stream_path = _d.video_path
    video.lines = _d.lines
    video.starts = _d.video_starts
    video.ends = _d.video_ends
    video.cues = _d.video_cues
    video.flag_at = _d.video_flag_at
    video.expected_seconds = _d.video_seconds
    if not video.load_stream():
        video.free()
        failed = true
        Diag.log("EncounterDirector %s: el video no carga, va la escena viva" % _d.id)
        return false
    _d._go(_d.State.VIDEO)
    _d.camera_at_start = _d.get_viewport().get_camera_3d()
    _d._lock.begin(_d.get_tree(), _d._player)
    _d._letterbox = _d.LETTERBOX.new()
    _d.add_child(_d._letterbox)
    _d._letterbox.open(_d.BARS_TIME)
    node = video
    video.line_changed.connect(_on_line)
    video.flag_reached.connect(_on_flag)
    video.finished.connect(_on_finished)
    video.failed.connect(_on_failed)
    _d.add_child(video)
    return true


func _on_line(text: String) -> void:
    if not is_instance_valid(_d._letterbox):
        return
    if text.is_empty():
        _d._letterbox.clear_line()
    else:
        _d._letterbox.show_line(text)


func _on_flag() -> void:
    if not _d.once_flag.is_empty():
        GameState.set_flag(_d.once_flag)   # la persona ya se fue


func _on_finished() -> void:
    done = true
    _on_flag()
    _d._cleanup()


## El video no avanzó: se suelta y corre la escena viva con los controles ya bloqueados.
func _on_failed() -> void:
    Diag.log("EncounterDirector %s: el video no arrancó, va la escena viva" % _d.id)
    failed = true
    release()
    _d._arm()


## Suelta el video (y el render 3D si estaba apagado). Idempotente.
func release() -> void:
    if is_instance_valid(node):
        node.release()
        node.queue_free()
    node = null
