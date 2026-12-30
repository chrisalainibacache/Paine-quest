extends Node3D
## Objeto que lanza un infectado: botella, piedra, fierro o ladrillo (assets/props/thrown/). Vuela en arco; si toca a Isabella le hace
## daño, y al chocar con el mundo suena y salta según lo que es: vidrio, chispas, tierra.

const SPECK := preload("res://actors/fx/speck.gd")
const GRAVITY := 14.0
const HIT_RADIUS := 0.5
const SPEED := 9.0
## `curl`: cuánto cierra los dedos quien lo lleva. `stays`: no se rompe, queda botado un rato.
const KINDS := {
    "bottle": {"model": preload("res://assets/props/thrown/bottle.glb"), "curl": 1.05, "color": Color(0.16, 0.34, 0.2, 0.8), "break_sound": "glass_break", "shards": 26, "size": 0.07, "shiny": true, "dust": Color(0.75, 0.9, 0.8)},
    "stone": {"model": preload("res://assets/props/thrown/stone.glb"), "curl": 0.55, "color": Color(0.42, 0.4, 0.36), "break_sound": "brick_thud", "shards": 6, "size": 0.05, "stays": true, "dust": Color(0.5, 0.47, 0.42)},
    "bar": {"model": preload("res://assets/props/thrown/bar.glb"), "curl": 1.05, "color": Color(1.0, 0.62, 0.25), "break_sound": "impact_metal", "shards": 10, "size": 0.035, "shiny": true, "stays": true, "dust": Color(0.45, 0.42, 0.4)},
    "brick": {"model": preload("res://assets/props/thrown/brick.glb"), "curl": 0.6, "color": Color(0.5, 0.22, 0.16), "break_sound": "brick_thud", "shards": 14, "size": 0.1, "dust": Color(0.55, 0.5, 0.46)},
}
const REST_TIME := 6.0   # segundos que queda en el piso lo que no se rompe

var kind := "bottle"
var damage := 8
var _velocity := Vector3.ZERO
var _spin := Vector3.ZERO
var _life := 4.0
var _origin := Vector3.ZERO
var _target: Node3D


## Lanza un objeto desde `from` hacia `target` (apunta al pecho, con un poco de adelanto).
static func launch(parent: Node, object_kind: String, from: Vector3, target: Node3D, hit_damage: int) -> Node3D:
    var object := (load("res://actors/enemies/thrown_object.gd") as GDScript).new() as Node3D
    object.kind = object_kind
    object.damage = hit_damage
    parent.add_child(object)
    object.global_position = from
    object._origin = from
    object._target = target
    object.add_child(make_visual(object_kind))
    var aim := target.global_position + Vector3(0, 1.05, 0)
    if target is CharacterBody3D:
        aim += (target as CharacterBody3D).velocity * 0.25
    var flight := clampf(from.distance_to(aim) / SPEED, 0.35, 1.2)
    var delta := aim - from
    object._velocity = delta / flight + Vector3(0, 0.5 * GRAVITY * flight, 0)
    object._spin = Vector3(randf_range(-9.0, 9.0), randf_range(-4.0, 4.0), randf_range(8.0, 14.0))
    return object


## Aspecto del objeto (también el que lleva el infectado en la mano).
static func make_visual(object_kind: String) -> Node3D:
    return ((KINDS.get(object_kind, KINDS["bottle"]) as Dictionary)["model"] as PackedScene).instantiate() as Node3D


func _physics_process(delta: float) -> void:
    _life -= delta
    if _life <= 0.0:
        queue_free()
        return
    var from := global_position
    _velocity.y -= GRAVITY * delta
    var to := from + _velocity * delta
    rotation += _spin * delta
    # Isabella: el punto más cercano del tramo al pecho.
    if _target != null and is_instance_valid(_target) and _target.has_method("take_damage"):
        var chest := _target.global_position + Vector3(0, 1.0, 0)
        if Geometry3D.get_closest_point_to_segment(chest, from, to).distance_to(chest) < HIT_RADIUS:
            _impact(chest, true)
            return
    # Mundo: pared, suelo, caja.
    var query := PhysicsRayQueryParameters3D.create(from, to, 1)
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty():
        _impact(hit["position"] as Vector3 + (hit["normal"] as Vector3) * 0.05, false)
        return
    global_position = to


func _impact(at: Vector3, hit_player: bool) -> void:
    var info: Dictionary = KINDS.get(kind, KINDS["bottle"])
    var parent := get_parent()
    Sfx.play(info["break_sound"], at, 0.0)
    _burst(parent, at, info["color"], int(info["shards"]), info["size"], info.has("shiny"), "astilla")
    _burst(parent, at, info["dust"], 8, 0.16, false, "polvo", 0.8)
    if hit_player:
        Sfx.play("thrown_hit", at, -1.0)
        BloodBurst.spawn(parent, at, (at - _origin).normalized(), 0.8)
        _target.take_damage(damage, _origin, true)
    if info.has("stays"):
        _leave(parent, at)
    queue_free()


## La piedra y el fierro no se rompen: caen, dan un bote corto y quedan un rato en el piso.
func _leave(parent: Node, at: Vector3) -> void:
    var left := make_visual(kind)
    parent.add_child(left)
    left.global_transform = Transform3D(global_basis, at)
    var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.1, at + Vector3.DOWN * 4.0, 1)
    var hit := get_world_3d().direct_space_state.intersect_ray(ray)
    var ground: Vector3 = hit["position"] if not hit.is_empty() else Vector3(at.x, _origin.y - 1.3, at.z)
    var back := Vector3(_velocity.x, 0.0, _velocity.z).normalized() * -0.3
    var spot := ground + back + Vector3.UP * (0.025 if kind == "bar" else 0.05)
    var flat := Basis.from_euler(Vector3(PI * 0.5, randf_range(-PI, PI), 0.0))
    var from := left.global_transform
    var fall := left.create_tween()
    fall.tween_method(func(t: float) -> void:
        var place := from.origin.lerp(spot, t)
        place.y = lerpf(from.origin.y, spot.y, t * t) + absf(sin(t * PI * 2.0)) * 0.06 * (1.0 - t)
        left.global_transform = Transform3D(from.basis.orthonormalized().slerp(flat, t), place), 0.0, 1.0, 0.45)
    fall.tween_interval(REST_TIME)
    fall.tween_callback(left.queue_free)


## Salpicadura de partículas (esquirlas brillantes de vidrio, trozos de ladrillo o polvo).
static func _burst(parent: Node, at: Vector3, color: Color, amount: int, size: float, glow: bool, shape: String, speed_scale: float = 1.0) -> void:
    var particles := CPUParticles3D.new()
    particles.one_shot = true
    particles.explosiveness = 0.95
    particles.amount = amount
    particles.lifetime = 0.8
    particles.spread = 80.0
    particles.direction = Vector3.UP
    particles.initial_velocity_min = 1.0 * speed_scale
    particles.initial_velocity_max = 3.6 * speed_scale
    particles.gravity = Vector3(0, -9.5, 0)
    particles.scale_amount_min = 0.5
    particles.scale_amount_max = 1.3
    var quad := QuadMesh.new()
    quad.size = Vector2(size, size)
    quad.material = SPECK.material(shape, color.lightened(0.15) if glow else color)
    particles.angle_min = -180.0
    particles.angle_max = 180.0
    particles.mesh = quad
    parent.add_child(particles)
    particles.global_position = at
    particles.emitting = true
    particles.get_tree().create_timer(1.3).timeout.connect(particles.queue_free)
