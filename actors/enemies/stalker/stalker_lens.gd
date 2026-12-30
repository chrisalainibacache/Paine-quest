extends RefCounted
## Las cámaras fijas del patio y del paso bajo nivel están a la altura del pecho de Skull: al pasar al lado llenaba la pantalla y tapaba a
## Isabella. Mientras él estorba, se mira desde el lado de ella: la cámara retrocede delante de los dos y se lo ve venir por detrás.

## A esta distancia del lente estorba, y a esta otra ya no.
const NEAR := 2.7
const CLEAR := 3.5
## Un lente más alto que esto sobre su piso lo mira desde arriba: no lo tapa.
const TALL := 3.0
## Lo que dura como mínimo: nada de cortes seguidos.
const LEAST := 1.4
const FOV := 60.0
const REACH := 2.7
const RISE := 1.75
const SIDE := deg_to_rad(28.0)
const MARGIN := 0.3

var _s: Stalker
var _camera: Camera3D
var _since := 0.0
var _way := Vector3.ZERO
var _look := Vector3.ZERO
var _turn := 1.0


func _init(stalker: Stalker) -> void:
    _s = stalker


func tick(delta: float) -> void:
    var room: Room = SceneLoader._instance.room if SceneLoader._instance != null else null
    var fixed: Camera3D = room.get_active_camera() if room != null else null
    if fixed == null:
        return
    _since += delta
    if _camera == null:
        if fixed.current and _s.player.is_alive() and _blocks(fixed, NEAR):
            _cut()
        return
    if _since > LEAST and not _blocks(fixed, CLEAR) or not _s.player.is_alive():
        back()
        return
    if not _camera.current:   # cruzó de zona y la sala puso la suya, que también tapa
        _camera.make_current()
        _s.player.set_camera(_camera)
    _follow(1.0 - exp(-3.0 * delta))


## Vuelve la cámara de la sala.
func back() -> void:
    if _camera == null:
        return
    var fixed := SceneLoader._instance.room.get_active_camera()
    if _camera.current and fixed != null and _s.player.is_alive():
        fixed.make_current()
        _s.player.set_camera(fixed)
    _camera.queue_free()
    _camera = null
    _since = 0.0


## Él está encima del lente y ella más allá.
func _blocks(fixed: Camera3D, reach: float) -> bool:
    var lens := fixed.global_position
    var to := _s.global_position - lens
    if -to.y > TALL or -to.y < 0.2:
        return false
    var flat := Vector2(to.x, to.z).length()
    return flat < reach and to.dot(-fixed.global_basis.z) > -0.8 and lens.distance_to(_s.player.global_position) > flat + 0.4


func _cut() -> void:
    _camera = Camera3D.new()
    _camera.fov = FOV
    _s.get_parent().add_child(_camera)
    var fill := OmniLight3D.new()   # esta vista no tiene fondo dibujado: la sala en vivo es más oscura
    fill.light_color = Color(1.0, 0.78, 0.72)
    fill.light_energy = 0.8
    fill.omni_range = 7.5
    fill.position = Vector3(-0.6, 0.9, 0.0)
    _camera.add_child(fill)
    _since = 0.0
    _way = Vector3.ZERO
    # Del lado con más aire: ella no lo tapa a él.
    _turn = 1.0 if _free(_aside(1.0)) >= _free(_aside(-1.0)) else -1.0
    _follow(1.0)
    _camera.make_current()
    _s.player.set_camera(_camera)


func _aside(turn: float) -> Vector3:
    var away := (_s.player.global_position - _s.global_position).slide(Vector3.UP).normalized()
    return away.rotated(Vector3.UP, SIDE * turn)


func _free(way: Vector3) -> float:
    var head := _s.player.global_position + Vector3.UP * RISE
    var ray := PhysicsRayQueryParameters3D.create(head, head + way * (REACH + MARGIN), 1)
    var hit := _s.get_world_3d().direct_space_state.intersect_ray(ray)
    return REACH if hit.is_empty() else maxf(head.distance_to(hit.position) - MARGIN, 0.0)


func _follow(k: float) -> void:
    _way = _aside(_turn) if _way == Vector3.ZERO else _way.slerp(_aside(_turn), k * 0.5).normalized()
    var her := _s.player.global_position
    var spot := her + Vector3.UP * RISE + _way * _free(_way)
    var goal := her.lerp(_s.global_position, 0.4) + Vector3.UP * 1.3
    _look = goal if k >= 1.0 else _look.lerp(goal, k)
    var at := spot if k >= 1.0 else _camera.global_position.lerp(spot, k)
    _camera.look_at_from_position(at, _look)
