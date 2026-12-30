extends Node
## No atravesar (E1 / Z1). Componente hijo de cada infectado; infected.gd solo lo llama.
##  - Steering: 3 rayos al frente (centro y ±35°) cada 0,1 s para rodear muebles sin navmesh; si casi no avanza
##    durante 0,6 s hace un rodeo lateral de 0,8 s.
##  - Separación: cada 0,1 s empuje suave (máx. 0,3 m/s) si otro infectado está a menos de 0,7 m. No usa la capa 8.
##  - Guarda de brazos: rayo al frente a la altura de las manos; frena antes de meter las manos en un muro.
##    `arms_down` (0..1) queda listo para que E2 (infected_gait.gd) baje los brazos con la misma fuerza.
##  - Otro piso: debajo de Isabella se queda quieto, mira hacia arriba y gruñe, sin empujar.
##  - Aparición: espera hasta 1 s a que el punto quede fuera de cámara o a menos de 1 m de Isabella.
## Sin asignaciones por cuadro: el registro estático y la consulta de rayos se reutilizan.

const RAY_LEN := 1.2
const RAY_ANGLE := 0.61   # ±35°
## Los «rayos» de esquive son barridos de una cápsula delgada (radio 0,22, de 0,3 a 1,2 m de alto): un rayo a 0,5 m pasaba por
## debajo del canto de una mesa o consola (0,8–0,9 m) y el infectado quedaba pegado a ella para siempre (cabina de señales, dev-7).
const SWEEP_RADIUS := 0.22
const SWEEP_HEIGHT := 0.9
const SWEEP_CENTER := 0.75
const TICK := 0.1
## Giro máximo hacia el lado libre (rad) y cuánto se mantiene tras la última obstrucción (s).
const TURN_MAX := 1.5
const TURN_HOLD := 0.6
const STUCK_RATIO := 0.25
const STUCK_TIME := 0.45   # antes 0,6: con un rodeo fallido quedaba >1 s quieto en una esquina (dev-7)
const DETOUR_TIME := 0.8
const DETOUR_ANGLE := 1.2
const RECENT_TIME := 1.5
## Separación entre infectados.
const SEP_RADIUS := 0.7
const SEP_FULL := 0.45
const SEP_MAX := 0.3
## Guarda de brazos: medido en los 7 tipos, la muñeca llega de 0,47 a 0,73 m del centro con los brazos al frente
## (de ahí que el rayo sea más largo que 0,7 m). Se mide la distancia PERPENDICULAR al plano del muro (da igual hacia
## dónde apunte el cuerpo) y se frena a 0,85 m; si se acerca más, retrocede.
const ARM_RAY := 1.4
const ARM_HEIGHT := 1.1
const ARM_STOP := 0.85
const ARM_BACKOFF := 0.25
## Otro piso.
const UNDER_DIST := 0.8
const LOOK_UP := -0.22
const GROAN_EVERY := 3.5
## Aparición de emboscadas.
const APPEAR_WAIT_MS := 1000
const APPEAR_NEAR := 1.0

## Todos los infectados con steering (se registran al entrar al árbol).
static var _all: Array[Node] = []

var arms_down := 0.0
var push := Vector3.ZERO
var groans := 0
var _body: Infected
var _query := PhysicsRayQueryParameters3D.new()
var _sweep := PhysicsShapeQueryParameters3D.new()
var _clock := 0.0
var _dc := 1.0
var _dl := 1.0
var _dr := 1.0
var _arm_d := ARM_RAY
var _arm_normal := Vector3.ZERO
var _side := 0.0
var _goal_side := 1.0   # hacia qué lado (+1/−1) queda Isabella respecto del frente
var _hold := 0.0
var _want := 0.0
var _angle := 0.0
var _stuck := 0.0
var _detour := 0.0
var _detour_side := 1.0
var _target_dist := INF
var _groan_t := 0.0
var _tilted := false
var _appear_since := -1
var _recent := 0.0
## Avance durante el último rodeo y hace cuánto terminó: si no sirvió, el siguiente va hacia el otro lado.
var _detour_from := Vector3.ZERO
## Camino de emergencia cuando el esquive local no saca al infectado de una «U» (cabina de señales, dev-7).
var _path: RefCounted = preload("res://actors/enemies/infected_path.gd").new()
var _since_detour := INF


func setup(body: Infected) -> Node:
    _body = body
    _query.collision_mask = 1
    var capsule := CapsuleShape3D.new()
    capsule.radius = SWEEP_RADIUS
    capsule.height = SWEEP_HEIGHT
    _sweep.shape = capsule
    _sweep.collision_mask = 1
    _all.append(self)
    _clock = randf() * TICK   # los infectados no tiran los rayos todos en el mismo cuadro
    return self


func _exit_tree() -> void:
    _all.erase(self)


## ¿Está esquivando algo (o lo hizo hace menos de 1,5 s)? Entonces el giro es de steering: infected.gd no hace pausa ni usa el
## tope angular constante (con él el rodeo de un estante ancho pasa de 8 s en audit_chase).
func detouring() -> bool:
    if absf(_angle) >= 0.02 or absf(_want) >= 0.02 or _hold > 0.0 or _detour > 0.0:
        _recent = RECENT_TIME
    return _recent > 0.0


## Cambio de estado: olvida el rodeo y vuelve a poner al infectado derecho.
func reset() -> void:
    _path.clear()
    _want = 0.0
    _angle = 0.0
    _hold = 0.0
    _side = 0.0
    _stuck = 0.0
    _detour = 0.0
    _recent = 0.0
    _groan_t = 0.0
    arms_down = 0.0
    push = Vector3.ZERO
    if _tilted and _body != null and _body.model != null:
        _body.model.rotation.x = 0.0
    _tilted = false


## Hacia dónde debe mirar al perseguir: el rumbo a Isabella girado para esquivar lo que tiene delante.
func heading(to_target: Vector3) -> Vector3:
    var waypoint: Vector3 = _path.direction(_body.global_position)
    if waypoint != Vector3.ZERO:
        return Vector3(waypoint.x, to_target.y, waypoint.z)   # el camino ya rodea lo que hay: sin el giro de los rayos
    var yaw: float = _body.model.rotation.y
    _goal_side = 1.0 if cos(yaw) * to_target.x - sin(yaw) * to_target.z >= 0.0 else -1.0
    if absf(_angle) < 0.02:
        return to_target
    return to_target.rotated(Vector3.UP, _angle)


## Corrige el avance pedido `move` (velocidad mundial). `distance`: distancia horizontal a Isabella.
func adjust(move: Vector3, delta: float, same_level: bool, distance: float) -> Vector3:
    _target_dist = distance
    if not same_level and distance < UNDER_DIST:
        return _stay_under(delta)
    if _tilted:
        _relax_tilt(delta)
    _recent = maxf(_recent - delta, 0.0)
    _clock += delta
    if _clock >= TICK:
        _clock -= TICK
        _cast_rays()
        _separate()
    var requested := move.length()
    _track_stuck(requested, delta)
    _angle = lerpf(_angle, _want, minf(8.0 * delta, 1.0))
    if requested < 0.01:
        return move
    var factor := _arm_factor(delta)
    var out := move
    var into := -move.dot(_arm_normal)   # lo que avanza contra el muro: eso se frena, lo que resbala por él no
    if factor < 1.0 and into > 0.0:
        out += _arm_normal * into * (1.0 - factor)
    if _arm_d < ARM_STOP - 0.03:   # el giro metió las manos en el muro sin avanzar: se aleja de él
        out += _arm_normal * minf((ARM_STOP - _arm_d) * 1.5, ARM_BACKOFF)
    return out + push


## Otro piso: sin avanzar ni empujar, mirando hacia arriba y gruñendo cada tanto.
func _stay_under(delta: float) -> Vector3:
    push = Vector3.ZERO
    _want = 0.0
    _angle = 0.0
    _body.model.rotation.x = lerpf(_body.model.rotation.x, LOOK_UP, minf(4.0 * delta, 1.0))
    _tilted = true
    _groan_t -= delta
    if _groan_t <= 0.0:
        _groan_t = GROAN_EVERY
        groans += 1
        Sfx.play("groan", _body.global_position + Vector3.UP * 1.5, -4.0, 0.1)
    return Vector3.ZERO


func _relax_tilt(delta: float) -> void:
    var model := _body.model
    model.rotation.x = lerpf(model.rotation.x, 0.0, minf(5.0 * delta, 1.0))
    if absf(model.rotation.x) < 0.005:
        model.rotation.x = 0.0
        _tilted = false


## Tres rayos (centro, +35°, −35°) contra el mundo (capa 1) y decisión del giro. Cada 0,1 s.
func _cast_rays() -> void:
    var yaw: float = _body.model.rotation.y
    var origin: Vector3 = _body.global_position + Vector3.UP * SWEEP_CENTER
    _dc = _ray_fraction(origin, yaw)
    _dl = _ray_fraction(origin, yaw + RAY_ANGLE)
    _dr = _ray_fraction(origin, yaw - RAY_ANGLE)
    _hold = maxf(_hold - TICK, 0.0)
    if _dc < 1.0:
        if _hold <= 0.0 or _side == 0.0:
            _side = _goal_side if absf(_dl - _dr) < 0.1 else (1.0 if _dl > _dr else -1.0)
        _hold = TURN_HOLD
        _want = _side * minf(0.7 + (1.0 - _dc) * 1.2, TURN_MAX)
    elif _dl < 1.0 and _dr >= 1.0:
        _hold = TURN_HOLD
        _want = -(1.0 - _dl) * 0.6   # el obstáculo está a la izquierda: se aparta a la derecha
        _side = -1.0
    elif _dr < 1.0 and _dl >= 1.0:
        _hold = TURN_HOLD
        _want = (1.0 - _dr) * 0.6
        _side = 1.0
    elif _hold <= 0.0:
        _want = 0.0
        _side = 0.0
    if _detour > 0.0:
        _want = _detour_side * DETOUR_ANGLE
    if _path.active():
        _want = 0.0


## Distancia libre normalizada (1 = nada hasta RAY_LEN), barriendo la cápsula delgada. Un choque más allá de Isabella no cuenta.
func _ray_fraction(origin: Vector3, yaw: float) -> float:
    var dir := Vector3(sin(yaw), 0.0, cos(yaw))
    _sweep.transform = Transform3D(Basis.IDENTITY, origin)
    _sweep.motion = dir * RAY_LEN
    var safe: float = _body.get_world_3d().direct_space_state.cast_motion(_sweep)[0]
    if safe >= 1.0:
        return 1.0
    var d := safe * RAY_LEN
    if d > _target_dist:
        return 1.0
    return clampf(d / RAY_LEN, 0.05, 1.0)


## Rayo de brazos: distancia al muro de enfrente a la altura de las manos (ARM_RAY = libre).
func _arm_ray() -> float:
    var yaw: float = _body.model.rotation.y
    var from: Vector3 = _body.global_position + Vector3.UP * ARM_HEIGHT
    _query.from = from
    _query.to = from + Vector3(sin(yaw), 0.0, cos(yaw)) * ARM_RAY
    var hit := _body.get_world_3d().direct_space_state.intersect_ray(_query)
    if hit.is_empty():
        _arm_normal = Vector3.ZERO
        return ARM_RAY
    var normal: Vector3 = hit.normal
    normal.y = 0.0
    _arm_normal = normal.normalized()
    return maxf(-((hit.position as Vector3) - from).dot(_arm_normal), 0.0)


## Freno según la distancia al muro de enfrente (1 = libre, 0 = parado) y fuerza de «brazos caídos».
func _arm_factor(delta: float) -> float:
    if _dc < 1.0 or _dl < 1.0 or _dr < 1.0 or _arm_d < ARM_RAY:   # algo cerca: se mide cada cuadro (una carrera avanza más de 0,1 m por tick)
        _arm_d = _arm_ray()
    else:
        _arm_d = ARM_RAY
        _arm_normal = Vector3.ZERO
    var factor := clampf((_arm_d - ARM_STOP) / 0.15, 0.0, 1.0)
    arms_down = move_toward(arms_down, 1.0 - factor, 6.0 * delta)
    return factor


## Si casi no avanza respecto a lo pedido durante 0,6 s, hace un rodeo de 0,8 s hacia el lado más libre.
func _track_stuck(requested: float, delta: float) -> void:
    _since_detour += delta
    if _path.tick(delta, _target_dist, requested) and _try_path():
        _detour = 0.0
        return
    if _detour > 0.0:
        _detour -= delta
        if _detour <= 0.0:
            _want = 0.0
            _hold = 0.0
            # Rodeo inútil (avanzó menos de 0,3 m): el próximo, al otro lado.
            _since_detour = 0.0 if _body.global_position.distance_to(_detour_from) < 0.3 else INF
        return
    if requested > 0.05 and _body.get_real_velocity().length() < requested * STUCK_RATIO:
        _stuck += delta
        if _stuck >= STUCK_TIME:
            _stuck = 0.0
            if _try_path():
                return
            _detour = DETOUR_TIME
            if _since_detour < 1.0:
                _detour_side = -_detour_side
            else:
                _detour_side = _side if _side != 0.0 else (1.0 if _dl >= _dr else -1.0)
            _detour_from = _body.global_position
            _want = _detour_side * DETOUR_ANGLE
    else:
        _stuck = maxf(_stuck - delta, 0.0)


## Atascado: busca un camino corto hasta Isabella (una vez por segundo como mucho). true si lo encontró.
func _try_path() -> bool:
    var target: Node3D = _body.target
    if target == null or not _path.start(_body.get_world_3d().direct_space_state, _body.global_position, target.global_position):
        return false
    _want = 0.0
    _hold = 0.0
    return true


## Empuje suave que aleja de los infectados que estén a menos de 0,7 m (cada 0,1 s). Los muertos, caídos,
## ocultos o congelados en una cinemática no cuentan.
func _separate() -> void:
    push = Vector3.ZERO
    var mine: Vector3 = _body.global_position
    var my_id := get_instance_id()
    for other: Node in _all:
        if other == self:
            continue
        var peer: Infected = other._body
        if peer.collision_layer == 0 or not other.can_process():
            continue
        if peer.state == Infected.State.LYING or peer.state == Infected.State.DYING:
            continue
        var away := mine - peer.global_position
        if absf(away.y) > 1.0:
            continue
        away.y = 0.0
        var d := away.length()
        if d >= SEP_RADIUS:
            continue
        var dir := away / d if d > 0.01 else (Vector3.RIGHT if my_id < other.get_instance_id() else Vector3.LEFT)
        push += dir * (SEP_MAX * clampf((SEP_RADIUS - d) / (SEP_RADIUS - SEP_FULL), 0.0, 1.0))
    if push.length() > SEP_MAX:
        push = push.normalized() * SEP_MAX


## Emboscada: ¿ya puede aparecer? Fuera de cámara, o a menos de 1 m de Isabella, o tras esperar 1 s.
func appear_ready() -> bool:
    var now := Time.get_ticks_msec()
    if _appear_since < 0:
        _appear_since = now
    if now - _appear_since >= APPEAR_WAIT_MS:
        return true
    var camera := _body.get_viewport().get_camera_3d()
    if camera == null:
        return true   # sin cámara no hay nada que ocultar
    var player := get_tree().get_first_node_in_group("player") as Node3D
    if player != null and player.global_position.distance_to(_body.global_position) < APPEAR_NEAR:
        return true
    var point: Vector3 = _body.global_position + Vector3.UP * 0.9
    return camera.is_position_behind(point) or not _body.get_viewport().get_visible_rect().has_point(camera.unproject_position(point))
