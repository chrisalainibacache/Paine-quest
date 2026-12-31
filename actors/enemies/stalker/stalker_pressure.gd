extends RefCounted
## Cómo aprieta Skull cuando ya la tiene cerca. Si Isabella se queda parada apura el paso un rato corto, y mientras ande cerca se oye (y se
## siente en el teléfono) el corazón de ella. Todo con descanso: después de cada apuro y de cada tramo de latidos queda un rato en calma.
## No apura si ella está en las últimas, apuntando, recargando o recién golpeada: ahí no está parada por gusto. Números en stalker.tres.

const STILL := 0.6        # m/s: más lento que esto es estar parada
const LET_GO := 0.9       # segundos moviéndose para que él afloje
const EASE_FROM := 2.3    # m: a esta distancia ya va al paso de siempre, para que el aviso del golpe se alcance a ver
const EASE := 1.6

var hurry_left := 0.0
var hurry_wait := 0.0
## Latidos que se han oído (pruebas).
var beats := 0
var _still := 0.0
var _moving := 0.0
var _beat := 0.0
var _beating := 0.0
var _calm := 0.0
var _stalker: Stalker


func _init(stalker: Stalker) -> void:
    _stalker = stalker


func tick(delta: float) -> void:
    var player := _stalker.player
    var free := not player.controls_locked and not player.cinematic_immune and not Dialogue.is_open() and player.is_alive()
    _tick_hurry(delta, player, free)
    _tick_heart(delta, free)


## Velocidad con que la persigue ahora, a `gap` metros de ella.
func pace(gap: float) -> float:
    var data := _stalker.data
    if hurry_left <= 0.0:
        return data.walk_speed
    return lerpf(data.walk_speed, data.hurry_speed, clampf((gap - EASE_FROM) / EASE, 0.0, 1.0))


func is_hurrying() -> bool:
    return hurry_left > 0.0


func _tick_hurry(delta: float, player: Player, free: bool) -> void:
    var data := _stalker.data
    var busy: bool = player.combat.aiming or player.combat.reloading or player.is_hurt() or player.is_down()
    var stopped := Vector2(player.velocity.x, player.velocity.z).length() < STILL
    _still = _still + delta if free and stopped and not busy else 0.0
    _moving = 0.0 if stopped else _moving + delta
    if hurry_left > 0.0:
        hurry_left -= delta
        if _moving > LET_GO or not free or _stalker.phase != Stalker.Phase.HUNT or player.get_condition() == "Peligro":
            hurry_left = 0.0
        if hurry_left <= 0.0:
            hurry_wait = data.hurry_rest
        return
    hurry_wait = maxf(hurry_wait - delta, 0.0)
    if hurry_wait > 0.0 or _still < data.hurry_after or _stalker.phase != Stalker.Phase.HUNT or player.get_condition() == "Peligro" \
            or _stalker.path_left < EASE_FROM + EASE:
        return
    hurry_left = data.hurry_time
    Sfx.play("creature_breath", _stalker.global_position + Vector3.UP * 2.2, 5.0, 0.04, 0.92)


func _tick_heart(delta: float, free: bool) -> void:
    var data := _stalker.data
    _calm = maxf(_calm - delta, 0.0)
    var out: bool = _stalker.is_out() or _stalker.phase in [Stalker.Phase.GRAB, Stalker.Phase.ENTER, Stalker.Phase.FALL]
    var left := _stalker.path_left
    if not free or out or left <= 0.0 or left > data.heart_from or _calm > 0.0:
        _beating = maxf(_beating - delta, 0.0)
        _beat = 0.0
        return
    _beating += delta
    if _beating >= data.heart_time:
        _beating = 0.0
        _calm = data.heart_rest
        return
    _beat -= delta
    if _beat > 0.0:
        return
    var near := clampf(1.0 - (left - 2.0) / (data.heart_from - 2.0), 0.0, 1.0)
    _beat = lerpf(data.heart_slow, data.heart_fast, near)
    beats += 1
    Sfx.heartbeat(lerpf(-13.0, -5.0, near), near > 0.65)
