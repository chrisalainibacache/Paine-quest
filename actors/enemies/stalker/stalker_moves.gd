extends RefCounted
## Piezas sueltas del movimiento de Skull (stalker.gd): el golpe que conecta, el empujón a los infectados que estorban, el polvo y cómo
## elige el punto del camino al que mira.

const SHOVE_RANGE := 1.15


## El gancho le dio: con vida de sobra la bota; con poca, se la lleva.
static func connect_blow(stalker: Stalker) -> void:
    var player := stalker.player
    Sfx.play("hit_heavy", player.global_position + Vector3.UP, 2.0, 0.05, 0.8)
    var at := stalker.global_position
    if player.health <= int(stalker.data.strike_damage):
        stalker.grab.take_player()
        return
    player.knock_down(stalker.data.strike_damage, at)
    stalker._enter(Stalker.Phase.RECOVER)
    stalker.cooldown = stalker.data.recover_hit
    stalker.way_out.plan()


## Los infectados que quedan en su camino salen a un lado: no lo frenan ni los atraviesa.
static func shove(stalker: Stalker) -> void:
    if stalker.speed < 1.0:
        return
    for node: Node in stalker.get_tree().get_nodes_in_group("enemies"):
        var other := node as Infected
        if other == null or not other.is_standing() or other.state == Infected.State.STAGGER:
            continue
        var to := other.global_position - stalker.global_position
        to.y = 0.0
        if to.length() < SHOVE_RANGE and to.dot(stalker.facing()) > 0.0:
            other.take_hit(3, stalker.global_position, other.global_position + Vector3.UP * 1.2, 1.0, 1, false, "heavy")


static func dust(parent: Node, at: Vector3, size: float) -> void:
    var puff := CPUParticles3D.new()
    puff.amount = 26
    puff.lifetime = 1.1
    puff.one_shot = true
    puff.explosiveness = 0.95
    puff.direction = Vector3.UP
    puff.spread = 80.0
    puff.gravity = Vector3(0, -0.7, 0)
    puff.initial_velocity_min = 0.5 * size
    puff.initial_velocity_max = 2.4 * size
    puff.damping_min = 1.5
    puff.damping_max = 3.0
    puff.scale_amount_min = 0.5
    puff.scale_amount_max = 1.7
    var fade := Gradient.new()
    fade.set_color(0, Color(0.42, 0.39, 0.34, 0.5))
    fade.set_color(1, Color(0.42, 0.39, 0.34, 0.0))
    puff.color_ramp = fade
    var quad := QuadMesh.new()
    quad.size = Vector2(0.35, 0.35) * size
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    material.vertex_color_use_as_albedo = true
    material.albedo_texture = _soft_dot()
    quad.material = material
    puff.mesh = quad
    parent.add_child(puff)
    puff.global_position = at
    puff.emitting = true
    puff.get_tree().create_timer(1.6).timeout.connect(puff.queue_free)


## Piedras que saltan cuando cae con todo el peso.
static func rocks(parent: Node, at: Vector3) -> void:
    var burst := CPUParticles3D.new()
    burst.emitting = false
    burst.amount = 22
    burst.lifetime = 0.95
    burst.one_shot = true
    burst.explosiveness = 1.0
    burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    burst.emission_sphere_radius = 0.45
    burst.direction = Vector3.UP
    burst.spread = 62.0
    burst.gravity = Vector3(0, -9.8, 0)
    burst.initial_velocity_min = 1.8
    burst.initial_velocity_max = 4.6
    burst.angular_velocity_min = -540.0
    burst.angular_velocity_max = 540.0
    burst.angle_max = 180.0
    burst.scale_amount_min = 0.35
    burst.scale_amount_max = 1.0
    var stone := BoxMesh.new()
    stone.size = Vector3(0.10, 0.075, 0.085)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.3, 0.28, 0.26)
    material.roughness = 1.0
    stone.material = material
    burst.mesh = stone
    parent.add_child(burst)
    burst.global_position = at
    burst.emitting = true
    burst.get_tree().create_timer(1.4).timeout.connect(burst.queue_free)


static var _dot: Texture2D


static func _soft_dot() -> Texture2D:
    if _dot == null:
        var gradient := Gradient.new()
        gradient.set_color(0, Color.WHITE)
        gradient.set_color(1, Color(1, 1, 1, 0))
        var texture := GradientTexture2D.new()
        texture.gradient = gradient
        texture.width = 64
        texture.height = 64
        texture.fill = GradientTexture2D.FILL_RADIAL
        texture.fill_from = Vector2(0.5, 0.5)
        texture.fill_to = Vector2(0.95, 0.5)
        _dot = texture
    return _dot


## Índice del punto más lejano del camino (hasta `limit` metros) al que se puede ir derecho.
static func farthest_visible(nav: RefCounted, from: Vector3, path: PackedVector3Array, limit: float) -> int:
    var best := mini(1, path.size() - 1)
    var gone := 0.0
    var i := 1
    while i < path.size() and gone < limit:
        var next := mini(i + 3, path.size() - 1)
        gone += path[i].distance_to(path[next])
        if next == i:
            break
        i = next
        if not nav.clear_line(from, path[i]):
            break
        best = i
    return maxi(best, 0)


## Quedó trabado contra algo: vuelve al punto caminable más cercano, de a poco.
static func unstick(stalker: Stalker) -> void:
    if not stalker.nav.ready:
        return
    var spot: Vector3 = stalker.nav.astar.get_point_position(stalker.nav.nearest(stalker.global_position))
    var to := spot - stalker.global_position
    if to.length() < 0.6:
        stalker.global_position += Vector3(to.x, maxf(to.y, 0.0), to.z)
