extends CanvasLayer
## Cinemática FMV (Ogg Theora) de una escena de encuentro: video entre las franjas de cine, SIN saltar, con el audio del video en silencio
## (suena el ambiente de la sala y los sonidos del juego, `cues`). Subtítulos y sonidos siguen la posición del video, no el reloj.
## El director la crea al armar la escena y la borra al limpiar; `release()` suelta el video y devuelve el render 3D.
## Si el archivo no carga o el video no avanza en START_TIMEOUT s, emite `failed` y el director corre la escena viva.
## Rendimiento (Redmi 13C): el decodificador Theora trabaja en CPU. Para bajar la carga: LOW_RES = true (usa «<nombre>_low.ogv», 640×360).

signal finished   # terminó (o el seguro de tiempo lo cortó)
signal failed   # no se pudo cargar o no arrancó
signal line_changed(text: String)   # línea de subtítulo a mostrar («» = ninguna)
signal flag_reached   # se llegó a `flag_at`

const LAYER := 20   # sobre el HUD (10), bajo las franjas (25)
const LOW_RES := false
const FADE_TIME := 0.3
const START_TIMEOUT := 2.0
const OUTRO_HOLD := 0.15
const SAFETY_MARGIN := 3.0   # corta si pasan más de «duración esperada + margen» s de juego sin terminar
const BAR_FRACTION := 0.12   # igual que las franjas (letterbox.gd): el video cabe entre ellas, sin recortar caras ni quedar bajo la muesca
const ASPECT := 16.0 / 9.0

## Cambiado por las pruebas.
static var low_res := LOW_RES

var stream_path := ""
var lines: PackedStringArray = []
var starts: PackedFloat32Array = []
var ends: PackedFloat32Array = []
var cues: PackedStringArray = []
var flag_at := 0.0
var expected_seconds := 10.0
var load_ms := -1   # tiempo de carga del stream (medición)
var video_pos := 0.0   # posición de reproducción vista (monótona)
var started := false   # el video empezó a avanzar
var ended := false
var player: VideoStreamPlayer
var _black: ColorRect
var _cover: ColorRect
var _fade := 0.0   # 0 = escena visible, 1 = negro total
var _fade_goal := 1.0
var _phase := 0   # 0 fundido de entrada, 1 reproduciendo, 2 fundido de salida, 3 listo
var _clock := 0.0
var _play_clock := 0.0
var _shown := -1
var _cue_done: Array[bool] = []
var _flagged := false
var _prev_disable_3d := false
var _disabled_3d := false


## Archivo que se va a abrir (la versión baja si LOW_RES y existe).
static func resolve_path(path: String) -> String:
    if low_res:
        var low := path.get_basename() + "_low." + path.get_extension()
        if ResourceLoader.exists(low):
            return low
    return path


## Carga el stream (no empieza a reproducir). false = no se pudo (el director usa la escena viva).
func load_stream() -> bool:
    var path := resolve_path(stream_path)
    if not ResourceLoader.exists(path):
        return false
    var t0 := Time.get_ticks_msec()
    var stream := load(path) as VideoStream
    load_ms = Time.get_ticks_msec() - t0
    if stream == null:
        push_warning("EncounterVideo: no se pudo leer %s" % path)
        return false
    player = VideoStreamPlayer.new()
    player.name = "Video"
    player.stream = stream
    player.volume_db = -80.0   # el audio del video puede traer voces de la IA: en silencio
    player.expand = true
    player.visible = false
    player.finished.connect(_on_player_finished)
    return true


func _ready() -> void:
    layer = LAYER
    _black = ColorRect.new()
    _black.color = Color.BLACK
    _black.set_anchors_preset(Control.PRESET_FULL_RECT)
    _black.modulate.a = 0.0
    _black.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_black)
    _black.add_child(player)
    _cover = ColorRect.new()   # fundido de salida sobre el video
    _cover.color = Color.BLACK
    _cover.set_anchors_preset(Control.PRESET_FULL_RECT)
    _cover.modulate.a = 0.0
    _cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_cover)
    _cue_done.resize(cues.size())
    _fit()
    get_viewport().size_changed.connect(_fit)


## El video cabe entre las franjas (contener, no cubrir): en 16:9 y en 20:9 se ve entero y no pasa por la muesca.
func _fit() -> void:
    if player == null:
        return
    var screen := get_viewport().get_visible_rect().size
    var area := Vector2(screen.x, screen.y * (1.0 - 2.0 * BAR_FRACTION))
    var height := area.y
    var width := height * ASPECT
    if width > area.x:
        width = area.x
        height = width / ASPECT
    player.size = Vector2(width, height)
    player.position = Vector2((screen.x - width) * 0.5, (screen.y - height) * 0.5)


func _process(delta: float) -> void:
    _clock += delta
    match _phase:
        0:
            _fade = move_toward(_fade, 1.0, delta / FADE_TIME)
            _black.modulate.a = _fade
            if _fade >= 1.0:
                _start_playback()
        1:
            _play_clock += delta
            _poll()
        2:
            _fade = move_toward(_fade, 1.0, delta / FADE_TIME)
            _cover.modulate.a = _fade
            if _fade >= 1.0:
                _phase = 3
                finished.emit()


func _start_playback() -> void:
    _phase = 1
    _play_clock = 0.0
    _fade = 0.0
    # El render 3D de la sala queda tapado por el negro: se apaga mientras suena el video (menos GPU/batería en el teléfono).
    var viewport := get_viewport()
    _prev_disable_3d = viewport.disable_3d
    viewport.disable_3d = true
    _disabled_3d = true
    player.visible = true
    player.play()


func _poll() -> void:
    if ended:
        return
    video_pos = maxf(video_pos, player.stream_position)
    if not started and video_pos > 0.0:
        started = true
    if not started and _play_clock >= START_TIMEOUT:
        ended = true
        failed.emit()
        return
    if _play_clock >= expected_seconds + SAFETY_MARGIN:   # se trabó a medias: se corta igual
        _end()
        return
    _update_lines()
    _update_cues()
    if flag_at > 0.0 and not _flagged and video_pos >= flag_at:
        _flagged = true
        flag_reached.emit()


func _update_lines() -> void:
    var current := -1
    for i in lines.size():
        if i < starts.size() and i < ends.size() and video_pos >= starts[i] and video_pos < ends[i]:
            current = i
    if current != _shown:
        _shown = current
        line_changed.emit(lines[current] if current >= 0 else "")


func _update_cues() -> void:
    for i in cues.size():
        if _cue_done[i]:
            continue
        var parts := cues[i].split(":")
        if parts.size() < 2:
            _cue_done[i] = true
            continue
        if video_pos >= float(parts[0]):
            _cue_done[i] = true
            Sfx.play(parts[1], null, float(parts[2]) if parts.size() > 2 else -6.0, 0.04)


func _on_player_finished() -> void:
    if _phase == 1:
        _end()


func _end() -> void:
    if ended:
        return
    ended = true
    video_pos = maxf(video_pos, expected_seconds)
    _update_cues()   # lo que quedara pendiente (cierre de puerta) suena igual
    if flag_at > 0.0 and not _flagged:
        _flagged = true
        flag_reached.emit()
    line_changed.emit("")
    get_tree().create_timer(OUTRO_HOLD).timeout.connect(func() -> void:
        if is_instance_valid(self) and _phase == 1:
            _phase = 2
            _fade = 0.0)


## Suelta el video y devuelve el render 3D. Idempotente.
func release() -> void:
    if _disabled_3d and is_inside_tree():
        get_viewport().disable_3d = _prev_disable_3d
    _disabled_3d = false
    if player != null and is_instance_valid(player):
        player.stop()
        player.stream = null
    set_process(false)


func _exit_tree() -> void:
    release()
