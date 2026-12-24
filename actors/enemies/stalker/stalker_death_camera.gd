extends Camera3D
## La muerte de Isabella se ve: mientras Skull la engancha y se la lleva, esta cámara baja los toma de costado. Las cámaras fijas de la sala
## suelen quedar detrás de él, que mide casi dos metros y medio y la tapa entera.

const FOV := 52.0
const HEIGHTS: Array[float] = [0.95, 1.7, 2.5]
const REACHES: Array[float] = [3.9, 3.2, 2.5]
const MARGIN := 0.35

var _stalker: Stalker
var _player: Player
var _look := Vector3.ZERO


static func begin(stalker: Stalker, player: Player) -> void:
    var camera: Camera3D = load("res://actors/enemies/stalker/stalker_death_camera.gd").new()
    camera._stalker = stalker
    camera._player = player
    stalker.get_parent().add_child(camera)
    camera._place()


## Prueba puntos alrededor de los dos y se queda con el más despejado; de costado es mejor que por delante, y nunca detrás de él.
func _place() -> void:
    fov = FOV
    var him := _stalker.global_position
    var her := _player.global_position + (_player.global_position - him).slide(Vector3.UP).normalized() * 0.9
    var middle := him.lerp(her, 0.55)
    var axis := (her - him).slide(Vector3.UP).normalized()
    var best := -INF
    var spot := middle + Vector3(0.0, 2.0, 3.0)
    for i in 16:
        var way := axis.rotated(Vector3.UP, TAU * i / 16.0)
        for height in HEIGHTS:
            for reach in REACHES:
                var at := middle + way * reach + Vector3.UP * height
                var score := reach * 0.5 - absf(way.dot(axis)) * (2.2 if way.dot(axis) < 0.0 else 1.1) - absf(height - 0.95) * 0.45
                if score <= best or not _sees(at, him + Vector3.UP * 1.7) or not _sees(at, her + Vector3.UP * 0.3):
                    continue
                best = score
                spot = at
    _look = middle + Vector3.UP * 0.85
    look_at_from_position(spot, _look)
    make_current()
    var fill := OmniLight3D.new()   # en el galpón a oscuras no se vería nada
    fill.light_color = Color(0.78, 0.82, 1.0)
    fill.light_energy = 0.9
    fill.omni_range = 7.0
    fill.position = Vector3(-0.8, 1.2, 0.0)
    add_child(fill)


## Hay línea directa y queda aire detrás del lente (para no asomarse por dentro de un muro).
func _sees(at: Vector3, target: Vector3) -> bool:
    var back := (at - target).normalized() * MARGIN
    var ray := PhysicsRayQueryParameters3D.create(target, at + back, 1)
    ray.exclude = [_stalker.get_rid(), _player.get_rid()]
    ray.hit_from_inside = true
    return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## Los sigue con la mirada, sin moverse, mientras se la lleva.
func _process(delta: float) -> void:
    if not is_instance_valid(_stalker):
        return
    if not current:
        make_current()   # al resbalar puede cruzar una zona y la sala pone la suya
    var goal := _stalker.global_position.lerp(_player.model.global_position, 0.5) + Vector3.UP * 0.75
    _look = _look.lerp(goal, 1.0 - exp(-2.2 * delta))
    look_at(_look)
