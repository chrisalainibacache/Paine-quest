extends RefCounted
## Isabella en el suelo por un golpe de Skull: sale despedida de espaldas, queda tirada un instante y se para sola. Mientras dura no
## camina ni dispara, y tampoco pueden volver a pegarle; al pararse le quedan unos segundos de ventaja (AFTER_SAFE).

const CLIPS := preload("res://actors/player/cony_fall.res")
## Impulso hacia atrás (m/s) y freno: resbala cerca de 1,2 m.
const PUSH := 4.6
const DRAG := 8.5
const FALL_TIME := 0.83
const LIE_TIME := 0.25
const GET_UP_RATE := 1.15
const GET_UP_TIME := 1.53 / GET_UP_RATE
const AFTER_SAFE := 1.6
## En el clip tendido la cadera queda a 6 cm del piso: se sube un poco para que la espalda no se hunda.
const LIFT := 0.07
## Piso libre que necesita detrás para caer sin quedar metida en un cajón o en un muro (m).
const ROOM := 2.3

var _time := -1.0
var _rises := true
var _slide := Vector3.ZERO


func setup(anim: AnimationPlayer) -> void:
    anim.add_animation_library(&"fall", CLIPS)


func active() -> bool:
    return _time >= 0.0


## `rises` falso: cae y no se levanta (la agarró). `force`: qué tan lejos sale despedida.
func start(player: Player, from: Vector3, rises := true, force := 1.0) -> void:
    var away := player.global_position - from
    away.y = 0.0
    away = away.normalized() if away.length() > 0.05 else -player.get_forward()
    away = _clear_way(player, away)
    player.face_direction(-away, 1.0)
    _slide = away * PUSH * force
    _rises = rises
    _time = 0.0
    player.play_clip("fall/Fall", 1.0, 0.08)
    Sfx.play("fall", player.global_position, 0.0)


## Hacia dónde cae: lejos del golpe; si ahí hay un cajón o un muro, lo más parecido que esté libre.
static func _clear_way(player: Player, away: Vector3) -> Vector3:
    var space := player.get_world_3d().direct_space_state
    for turn: float in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0]:
        var way := away.rotated(Vector3.UP, deg_to_rad(turn))
        var side := way.cross(Vector3.UP) * 0.28
        var free := true
        for shift: Vector3 in [Vector3.ZERO, side, -side]:
            var start_at := player.global_position + Vector3.UP * 0.3 + shift
            if not space.intersect_ray(PhysicsRayQueryParameters3D.create(start_at, start_at + way * ROOM, 1, [player.get_rid()])).is_empty():
                free = false
                break
        if free:
            return way
    return away


## Un cuadro en el suelo. Devuelve falso cuando ya se paró.
func step(player: Player, delta: float) -> bool:
    var before := _time
    _time += delta
    _slide = _slide.move_toward(Vector3.ZERO, DRAG * delta)
    player.velocity = Vector3(_slide.x, 0.0 if player.is_on_floor() else player.velocity.y - Player.GRAVITY * delta, _slide.z)
    player.move_and_slide()
    var up_at := FALL_TIME + LIE_TIME
    player.model.position.y = LIFT * clampf((_time - 0.2) / 0.3, 0.0, 1.0) * (1.0 - clampf((_time - up_at) / 0.6, 0.0, 1.0))
    if not _rises:
        return true
    if before < up_at and _time >= up_at:
        player.play_clip("fall/GetUp", GET_UP_RATE, 0.12)
    if _time < up_at + GET_UP_TIME:
        return true
    stop(player)
    return false


func stop(player: Player) -> void:
    _time = -1.0
    player.model.position.y = 0.0
