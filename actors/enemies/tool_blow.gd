extends RefCounted
## Consecuencias del golpe con herramienta (infected_tool.gd). La tijera hiere; el hacha además bota a Isabella, salpica, detiene la imagen un
## instante y remece el teléfono. Al final el filo se entierra en el piso y el infectado queda agachado: es el momento de dispararle.

const STOP_SCALE := 0.06
const STOP_TIME := 0.09      # segundos de reloj
const BUZZ := 320            # ms
const SPECK := preload("res://actors/fx/speck.gd")


static func land(infected: Infected, tool: Resource) -> void:
    var target := infected.target
    var from := infected.global_position
    var at := target.global_position + Vector3.UP * 1.3
    var away := (target.global_position - from).normalized()
    var player := target as Player
    if not tool.knocks_down or player == null or not player.can_be_hit():
        target.take_damage(tool.damage, from, true)
        Sfx.play(tool.hit_sound, at, 1.0)
        return
    var home := infected.get_parent()
    Sfx.play("hit_heavy", at, 3.0, 0.05, 0.72)
    Sfx.play("blood_splat", at, 2.0, 0.08, 0.85)
    BloodBurst.spawn(home, at, away + Vector3.UP * 0.5, 2.6)
    BloodBurst.spurt(home, at, away, true)
    if player.health > tool.damage:
        player.knock_down(tool.damage, from, tool.push)
    else:
        player.take_damage(tool.damage, from, true)
    Sfx.vibrate(BUZZ, true)
    _freeze(infected.get_tree())


## El filo se entierra en el piso, haya dado en ella o no.
static func sink(infected: Infected, tool: Resource, held: Node3D) -> void:
    var spot := held.global_transform * (tool.blade as Vector3)
    spot.y = infected.global_position.y
    Sfx.play(tool.floor_sound, spot, 1.0, 0.06, 0.75)
    var chips := CPUParticles3D.new()
    chips.one_shot = true
    chips.emitting = false
    chips.amount = 16
    chips.lifetime = 0.5
    chips.explosiveness = 1.0
    chips.direction = Vector3.UP
    chips.spread = 55.0
    chips.initial_velocity_min = 1.4
    chips.initial_velocity_max = 3.4
    chips.scale_amount_min = 0.4
    chips.scale_amount_max = 1.0
    var quad := QuadMesh.new()
    quad.size = Vector2(0.03, 0.05)
    quad.material = SPECK.material("astilla", Color(0.5, 0.46, 0.4))
    chips.mesh = quad
    infected.get_parent().add_child(chips)
    chips.global_position = spot + Vector3.UP * 0.04
    chips.emitting = true
    chips.finished.connect(chips.queue_free)


## La imagen se detiene un instante justo en el impacto. Nunca deja el reloj cambiado, aunque la sala cambie mientras tanto.
static func _freeze(tree: SceneTree) -> void:
    if Engine.time_scale <= STOP_SCALE:
        return
    var before := Engine.time_scale
    var slow := before * STOP_SCALE
    Engine.time_scale = slow
    await tree.create_timer(STOP_TIME, true, false, true).timeout
    if is_equal_approx(Engine.time_scale, slow):
        Engine.time_scale = before
