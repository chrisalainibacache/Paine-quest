class_name BloodBurst
extends CPUParticles3D
## Salpicadura de sangre al recibir un disparo: partículas pequeñas y oscuras
## (estilo PS1) que caen y desaparecen. Se crea, salpica y se borra sola.

static var _material: StandardMaterial3D
## Chorro de impacto (Z12): 4 emisores por sala, reutilizados, de 12 partículas y 0,35 s.
const POOL_SIZE := 4
const SPURT_AMOUNT := 12
const SPURT_LIFETIME := 0.35


static func spawn(parent: Node, at: Vector3, direction: Vector3, amount_scale: float = 1.0) -> void:
    var burst := BloodBurst.new()
    burst.amount = int(18 * amount_scale)
    parent.add_child(burst)
    burst.global_position = at
    if direction.length() > 0.01:
        burst.direction = direction.normalized()
    burst.emitting = true
    burst.get_tree().create_timer(1.2).timeout.connect(burst.queue_free)


## Chorro de sangre en un impacto. Usa un pool de 4 emisores colgado de la sala (`parent`), no uno por infectado:
## no crea nodos nuevos después de los primeros cuatro disparos. `big` (cabeza) lo hace más grande.
static func spurt(parent: Node, at: Vector3, direction: Vector3, big: bool = false) -> void:
    if parent == null or not parent.is_inside_tree():
        return
    var pool: Array = parent.get_meta("blood_pool", [])
    var next := int(parent.get_meta("blood_pool_next", 0))
    var burst: BloodBurst
    pool = pool.filter(func(item: Variant) -> bool: return is_instance_valid(item))   # por si alguien liberó emisores
    if pool.size() < POOL_SIZE:
        burst = BloodBurst.new()
        burst.amount = SPURT_AMOUNT
        burst.lifetime = SPURT_LIFETIME
        burst.explosiveness = 0.9
        burst.spread = 22.0
        parent.add_child(burst)
        pool.append(burst)
        parent.set_meta("blood_pool", pool)
    else:
        burst = pool[next % POOL_SIZE] as BloodBurst
    parent.set_meta("blood_pool_next", (next + 1) % POOL_SIZE)
    burst.global_transform = Transform3D(Basis.IDENTITY, at)
    burst.direction = (direction.normalized() + Vector3.UP * 0.25).normalized() if direction.length() > 0.01 else Vector3.UP
    burst.initial_velocity_min = 3.0 if big else 2.0
    burst.initial_velocity_max = 5.2 if big else 3.6
    burst.scale_amount_min = 1.1 if big else 0.7
    burst.scale_amount_max = 1.9 if big else 1.2
    burst.restart()
    burst.emitting = true


func _init() -> void:
    emitting = false   # viene encendido: si no, casi todas las gotas salen en el origen de la sala, antes de ubicarlo
    one_shot = true
    explosiveness = 0.95
    lifetime = 0.7
    spread = 35.0
    initial_velocity_min = 1.2
    initial_velocity_max = 3.0
    gravity = Vector3(0, -9.0, 0)
    scale_amount_min = 0.6
    scale_amount_max = 1.4
    var quad := QuadMesh.new()
    quad.size = Vector2(0.06, 0.06)
    if _material == null:
        _material = StandardMaterial3D.new()
        _material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        _material.albedo_color = Color(0.32, 0.02, 0.02)
        _material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        _material.billboard_keep_scale = true
    quad.material = _material
    mesh = quad
