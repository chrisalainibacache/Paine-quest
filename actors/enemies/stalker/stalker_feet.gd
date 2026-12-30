extends RefCounted
## Los pies de Skull cuando se da vuelta parado: cada bota queda clavada en el piso hasta que le toca su paso, y mientras una va por el aire el
## peso se carga sobre la otra. Lo usan el juego (stalker_pose.gd, que inventa los pasos sobre la marcha) y las escenas (live_beast.gd, que los trae
## escritos). Todo sale de la lista de pasos y de la hora: a la misma hora, la misma pose.
## Un paso es [segundo en que levanta, segundo en que pisa, lado (0 izquierda, 1 derecha), punto y rumbo de donde sale, punto y rumbo adonde llega].

const SIDE := ["l", "r"]
const LIFT := 0.09          # m que sube la bota
const HEEL := 30.0          # grados que despega el talón antes que la punta
const TOE := 9.0            # y que llega con la punta arriba
const SOLE := 0.195         # del tobillo a la punta (m)
const LOAD := 0.40          # parte del camino hacia la bota de apoyo que hace la cadera
const LOAD_BEFORE := 0.24   # s antes de levantar en que empieza a cargar
const SAG := 0.035          # m que cede la rodilla de apoyo
const STOMP := 0.055        # m que se hunde al pisar
const HIKE := 4.0           # grados que sube la cadera del lado que va por el aire
const LEAN := 4.0           # y que se ladea encima el tronco, sobre la pierna de apoyo

var steps: Array[Array] = []


func add(from_t: float, to_t: float, side: int, from_at: Vector3, from_yaw: float, to_at: Vector3, to_yaw: float) -> void:
    steps.append([from_t, to_t, side, from_at, from_yaw, to_at, to_yaw])


## Dónde va esa bota a esa hora: [punto del cuerpo al que corresponde, rumbo, avance del paso (o -1 si está en el piso)]. Vacío si no ha dado ninguno.
func foot(side: int, t: float) -> Array:
    var now := []
    for step in steps:
        if step[2] != side:
            continue
        if now.is_empty() and t < step[0]:
            return [step[3], step[4], -1.0]
        if t < step[0]:
            break
        if t < step[1]:
            var u: float = (t - step[0]) / (step[1] - step[0])
            var k := smoothstep(0.08, 0.94, u)
            return [(step[3] as Vector3).lerp(step[5], k), lerpf(step[4], step[6], k), u]
        now = [step[5], step[6], -1.0]
    return now


## Cuánto carga cada bota a esa hora (0 a 1), y lo que se hunde el cuerpo (m).
func weight(t: float) -> Array:
    var load_on := [0.0, 0.0]
    var sink := 0.0
    for step in steps:
        var w := smoothstep(step[0] - LOAD_BEFORE, step[0] + 0.04, t) * (1.0 - smoothstep(step[1] - 0.06, step[1] + 0.22, t))
        load_on[1 - step[2]] = maxf(load_on[1 - step[2]], w)
        sink = maxf(sink, SAG * w)
        var hit: float = t - step[1]
        if hit > -0.03:
            sink += STOMP * smoothstep(-0.03, 0.07, hit) * (1.0 - smoothstep(0.07, 0.42, hit))
    return [load_on[0], load_on[1], sink]


## Lleva las piernas y la cadera a su lugar. `body`: dónde está y hacia dónde mira el cuerpo (el modelo mira a +Z). `amount`: 0 a 1.
func apply(skeleton: Skeleton3D, body: Transform3D, t: float, amount := 1.0) -> void:
    if steps.is_empty() or amount <= 0.0:
        return
    var to_body := body.affine_inverse()
    var goals: Array[Transform3D] = []
    var flex := [0.0, 0.0]
    for side in 2:
        var ankle := skeleton.get_bone_global_pose(skeleton.find_bone("foot_" + SIDE[side]))
        var now := foot(side, t)
        if now.is_empty():
            goals.append(ankle)
            continue
        var at: Vector3 = now[0]
        at.y = body.origin.y   # siempre en su mismo piso
        var stance := Transform3D(Basis(Vector3.UP, now[1]), at)
        var goal := (to_body * stance) * ankle
        var u: float = now[2]
        if u >= 0.0:
            var pitch := HEEL * smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.35, 0.72, u)) - TOE * smoothstep(0.55, 0.8, u) * (1.0 - smoothstep(0.88, 1.0, u))
            var axis := (to_body.basis * stance.basis * Vector3.RIGHT).normalized()
            goal.basis = Basis(axis, deg_to_rad(pitch)) * goal.basis
            goal.origin.y += LIFT * sin(PI * pow(u, 1.35)) + SOLE * sin(deg_to_rad(maxf(pitch, 0.0)))
            flex[side] = pitch * (1.0 - smoothstep(0.12, 0.4, u))
        goals.append(ankle.interpolate_with(goal, amount))
    # La cadera se va sobre la bota que aguanta y cede con el peso.
    var load_on := weight(t)
    var pelvis := skeleton.find_bone("pelvis")
    var hips := skeleton.get_bone_global_pose(pelvis)
    var shift := Vector3.ZERO
    for side in 2:
        var to := goals[side].origin - hips.origin
        shift += Vector3(to.x, 0.0, to.z) * LOAD * float(load_on[side])
    var side_way := float(load_on[1]) - float(load_on[0])   # hacia su derecha es -X
    hips.basis = Basis(Vector3.BACK, deg_to_rad(HIKE) * side_way * amount) * hips.basis
    hips.origin += (shift + Vector3.DOWN * float(load_on[2])) * amount
    skeleton.set_bone_global_pose(pelvis, hips)
    turn(skeleton, "spine_01", Basis(Vector3.BACK, deg_to_rad(LEAN) * side_way * amount))
    turn(skeleton, "neck_01", Basis(Vector3.BACK, deg_to_rad(-0.8 * (HIKE + LEAN)) * side_way * amount))   # la cabeza sigue derecha
    for side in 2:
        _leg(skeleton, SIDE[side], goals[side])
        if flex[side] != 0.0:
            turn(skeleton, "ball_" + SIDE[side], Basis((goals[side].basis * skeleton.get_bone_global_rest(skeleton.find_bone("foot_" + SIDE[side])).basis.inverse() * Vector3.RIGHT).normalized(), deg_to_rad(-flex[side]) * amount))


## Muslo y pantorrilla para que el tobillo llegue a su lugar, con la rodilla hacia donde miran a medias la cadera y la bota.
static func _leg(skeleton: Skeleton3D, side: String, goal: Transform3D) -> void:
    var ids := [skeleton.find_bone("thigh_" + side), skeleton.find_bone("calf_" + side), skeleton.find_bone("foot_" + side)]
    var hip := skeleton.get_bone_global_pose(ids[0])
    var knee := skeleton.get_bone_global_pose(ids[1])
    var ankle := skeleton.get_bone_global_pose(ids[2])
    var a := hip.origin.distance_to(knee.origin)
    var b := knee.origin.distance_to(ankle.origin)
    var to := goal.origin - hip.origin
    var far := clampf(to.length(), absf(a - b) + 0.01, (a + b) * 0.9985)
    var way := to.normalized()
    var toes := goal.basis * skeleton.get_bone_global_rest(ids[2]).basis.inverse() * Vector3.BACK
    toes.y = 0.0
    var front := (toes.normalized() + Vector3.BACK).normalized()
    var pole := (front - way * front.dot(way)).normalized()
    var along := (a * a - b * b + far * far) / (2.0 * far)
    var bend := hip.origin + way * along + pole * sqrt(maxf(a * a - along * along, 0.0))
    var hinge := way.cross(pole).normalized()   # eje de la rodilla
    _aim(skeleton, ids[0], hip, knee.origin - hip.origin, bend - hip.origin, hinge)
    knee = skeleton.get_bone_global_pose(ids[1])
    ankle = skeleton.get_bone_global_pose(ids[2])
    _aim(skeleton, ids[1], knee, ankle.origin - knee.origin, hip.origin + way * far - knee.origin, hinge)
    ankle = skeleton.get_bone_global_pose(ids[2])
    skeleton.set_bone_global_pose(ids[2], Transform3D(goal.basis, ankle.origin))


## Lleva un hueso de `from` a `to` y lo gira sobre sí mismo hasta que su rodilla doble en `hinge`.
static func _aim(skeleton: Skeleton3D, bone: int, pose: Transform3D, from: Vector3, to: Vector3, hinge: Vector3) -> void:
    var side := (pose.basis * skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3.LEFT).normalized()
    var before := _frame(from, side)
    var after := _frame(to, hinge)
    skeleton.set_bone_global_pose(bone, Transform3D(after * before.inverse() * pose.basis, pose.origin))


static func _frame(way: Vector3, side: Vector3) -> Basis:
    var y := way.normalized()
    var x := (side - y * side.dot(y)).normalized()
    return Basis(x, y, x.cross(y))


## Gira un hueso alrededor de su propio origen, con el giro dado en los ejes del cuerpo.
static func turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
    var i := skeleton.find_bone(bone)
    var pose := skeleton.get_bone_global_pose(i)
    skeleton.set_bone_global_pose(i, Transform3D(by * pose.basis, pose.origin))
