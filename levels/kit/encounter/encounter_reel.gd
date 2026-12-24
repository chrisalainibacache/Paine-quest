extends RefCounted
## Escena hecha de planos (live_reel.gd) de un encuentro: decide si corre en lugar de la escena simple del director, la arranca y, al
## terminar entera, marca las banderas. Si no hay datos, corre la simple. Se carga en segundo plano apenas se arma la sala.

const LIVE := preload("res://levels/kit/live/live_reel.gd")

var done := false   # terminó entera
var node: Node3D
var _d: Node   # el director


func _init(director: Node) -> void:
    _d = director


func wanted() -> bool:
    return _d.reel_enabled and not _d.reel.is_empty() and LIVE.exists(_d.reel)


func prepare() -> void:
    if wanted():
        LIVE.preload_async(_d.reel)


func arm() -> bool:
    _d._go(_d.State.REEL)
    _d.camera_at_start = _d.get_viewport().get_camera_3d()
    node = LIVE.new()
    node.set("id", _d.reel)
    node.name = "Planos"
    _d.add_child(node)
    node.finished.connect(_on_finished)
    node.call("start", _d._player)
    return true


func _on_finished(completed: bool) -> void:
    if completed:
        done = true
        for flag: String in _d.reel_flags:
            GameState.set_flag(flag)
        if not _d.once_flag.is_empty():
            GameState.set_flag(_d.once_flag)
    _d._cleanup()


## Suelta la escena (si estaba a medias, se corta y deja todo como estaba). Idempotente.
func release() -> void:
    if is_instance_valid(node):
        node.finished.disconnect(_on_finished)
        node.call("stop", false)
        node.queue_free()
    node = null
