extends Node
## El daño se nota en el cuerpo (Z13). Con la mitad de la vida o menos el infectado queda «herido»: cojea, va más lento
## y trastabilla en cada paso. Un tiro en la pierna lo hace cojear al tiro y lo frena 0,5 s.
## Un tiro en la cabeza que no mata lo echa hacia atrás (Hit_Head) y lo deja tambaleando 0,8 s.
## Vive como hijo del infectado; infected.gd lo consulta al avanzar y al animar.

enum Zone { NONE, LEG, HEAD }

const HURT_FRACTION := 0.5
## Un herido va a este paso (avance y clip a la par: los pies no patinan).
const HURT_PACE := 0.85
const STUMBLE_HURT := 0.15   # poco: el clip de cojera ya trae el trompicón, y más hacía patinar los pies
const STUMBLE_LEG := 0.2
## Un impacto a menos de esta altura sobre los pies es «en la pierna».
const LEG_HEIGHT := 0.6
## Un impacto a más de esta altura sobre los pies es «en la cabeza» (igual que InfectedGore.reaction).
const HEAD_HEIGHT := 1.45
const LEG_BRAKE_TIME := 0.5
const BRAKE_FACTOR := 0.25
const DAZE_TIME := 0.8

var hurt := false
var limp := false
## Cuánto del avance se pierde y se recupera en cada paso (0 = camina parejo).
var stumble := 0.0
## Segundos que le quedan frenado (tiro en la pierna) y tambaleando (tiro en la cabeza).
var brake := 0.0
var daze := 0.0
var _daze_total := 0.0


## Registra un impacto que no mató. Devuelve la zona (Zone) donde pegó.
func on_hit(body: Infected, hit_point: Vector3) -> Zone:
    if body.data.kit == "skull":
        return Zone.NONE   # el jefe no cojea ni se tambalea
    if not hurt and body.health * 2 <= body.data.health:
        hurt = true
        limp = true
        stumble = maxf(stumble, STUMBLE_HURT)
    var standing: bool = body.state not in [Infected.State.LYING, Infected.State.RISING, Infected.State.DEAD]
    var height := hit_point.y - body.global_position.y
    if standing and height < LEG_HEIGHT:
        limp = true
        stumble = maxf(stumble, STUMBLE_LEG)
        brake = LEG_BRAKE_TIME
        return Zone.LEG
    if standing and height > HEAD_HEIGHT:
        daze = DAZE_TIME
        _daze_total = DAZE_TIME
        return Zone.HEAD
    return Zone.NONE


## Cuánto de su paso conserva: vale igual para el avance y para la velocidad del clip.
func pace_factor() -> float:
    return HURT_PACE if limp else 1.0


## Multiplicador del avance según la fase del paso (`phase`, en radianes: dos pasos por ciclo del clip).
func advance_factor(phase: float) -> float:
    var factor := 1.0
    if brake > 0.0:
        factor *= BRAKE_FACTOR
    if stumble > 0.0:
        factor *= 1.0 + stumble * sin(phase)
    return factor


func tick(delta: float, body: Infected) -> void:
    if brake > 0.0:
        brake = maxf(brake - delta, 0.0)
    if daze > 0.0:
        daze = maxf(daze - delta, 0.0)
        # Tambaleo: se ladea de un lado a otro, cada vez menos.
        body.model.rotation.z = sin((_daze_total - daze) * 11.0) * 0.11 * (daze / _daze_total)
        if daze == 0.0:
            body.model.rotation.z = 0.0
