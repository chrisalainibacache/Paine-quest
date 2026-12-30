extends RefCounted
## Reacción de un infectado a una descarga de escopeta (Z7). Cada uno recibe los perdigones que le tocaron EN EL MISMO DISPARO y con eso
## se arma un plan propio: retraso, empuje (dirección y fuerza), giro del cuerpo, clip y velocidad del clip, y si cae al suelo.
## Nadie reacciona igual: la dirección sale de la línea de tiro con ±25° al azar y el clip se sortea.

## Desvío al azar del empuje respecto de la línea Isabella -> infectado.
const ANGLE_JITTER := deg_to_rad(25.0)
## Giro máximo del cuerpo según el hombro que recibió el golpe.
const MAX_SPIN := deg_to_rad(40.0)
## Retraso al azar antes de reaccionar (s): que no se muevan todos en el mismo cuadro.
const MAX_DELAY := 0.08
## Menos de esta distancia (m) y con tantos perdigones o más, cae al suelo.
const FALL_RANGE := 3.0
const FALL_PELLETS := 4
## Fuerza del empuje (m/s, decae a 6 m/s²): de 1 perdigón a la descarga completa, y se atenúa con la distancia.
const KNOCK_MIN := 1.5
const KNOCK_MAX := 5.0
const FULL_BLAST := 8.0
const CLIPS: Array[String] = ["Hit_Knockback", "Hit_Chest", "Hit_Head", "Zombie_Hit"]
const CLIP_SCALE_MIN := 0.85
const CLIP_SCALE_MAX := 1.15


## Arma el plan. `clips`: los clips de reacción que existen en la biblioteca de ese infectado. Devuelve:
## delay, direction (Vector3 horizontal, unitario), speed, spin (rad), clip, clip_scale, fall (bool).
static func plan(body_position: Vector3, from_position: Vector3, hit_point: Vector3, pellets: int, clips: Array[String]) -> Dictionary:
    var line := body_position - from_position
    line.y = 0.0
    line = line.normalized() if line.length() > 0.01 else Vector3.FORWARD
    var distance := Vector2(body_position.x - from_position.x, body_position.z - from_position.z).length()
    var direction := line.rotated(Vector3.UP, randf_range(-ANGLE_JITTER, ANGLE_JITTER))
    # Hombro golpeado: a la derecha o izquierda de la línea de tiro (mirando en el sentido del disparo).
    var right := line.cross(Vector3.UP)
    var offset := (hit_point - body_position).dot(right)
    var side := signf(offset) if absf(offset) > 0.01 else (1.0 if randf() < 0.5 else -1.0)
    var power := clampf(float(pellets) / FULL_BLAST, 0.0, 1.0)
    var closeness := clampf(1.25 - distance / 8.0, 0.5, 1.25)
    var fall := distance < FALL_RANGE and pellets >= FALL_PELLETS
    var pool: Array[String] = clips if not clips.is_empty() else ["Hit_Chest"]
    var clip: String = "Hit_Knockback" if fall and "Hit_Knockback" in pool else pool[randi() % pool.size()]
    return {
        "delay": randf_range(0.0, MAX_DELAY),
        "direction": direction,
        "speed": lerpf(KNOCK_MIN, KNOCK_MAX, power) * closeness,
        "spin": side * MAX_SPIN * randf_range(0.5, 1.0),
        "clip": clip,
        "clip_scale": randf_range(CLIP_SCALE_MIN, CLIP_SCALE_MAX),
        "fall": fall,
    }
