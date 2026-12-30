extends RefCounted
## Giro rápido de 180° de Isabella (estilo RE3). Con el stick hacia atrás (más de 135° del cuerpo), quieta o caminando,
## pivota en 0,22 s sin avanzar. Trotando no: ahí manda el giro normal (frena y gira en el mismo tiempo).

const TIME := 0.22
const ANGLE := deg_to_rad(135.0)
const MAX_SPEED := 1.65
## Frenada mientras pivota (m/s por segundo): si venía caminando se detiene casi en seco.
const BRAKE := 30.0

var _time_left := 0.0
var _from := 0.0
var _delta := 0.0


func active() -> bool:
    return _time_left > 0.0


## Avance del giro (0 a 1), o -1 si no está girando.
func progress() -> float:
    return 1.0 - _time_left / TIME if _time_left > 0.0 else -1.0


func cancel() -> void:
    _time_left = 0.0


## Empieza el giro si corresponde. `yaw` = giro actual del modelo; `forward` = hacia dónde mira.
func try_start(yaw: float, forward: Vector3, direction: Vector3, speed: float) -> bool:
    if active() or direction == Vector3.ZERO or speed >= MAX_SPEED or forward.angle_to(direction) <= ANGLE:
        return false
    _from = yaw
    _delta = wrapf(atan2(direction.x, direction.z) - yaw, -PI, PI)
    _time_left = TIME
    return true


## Avanza el giro y devuelve el giro del modelo para este cuadro.
func step(delta: float) -> float:
    _time_left = maxf(_time_left - delta, 0.0)
    return _from + _delta * smoothstep(0.0, 1.0, 1.0 - _time_left / TIME)
