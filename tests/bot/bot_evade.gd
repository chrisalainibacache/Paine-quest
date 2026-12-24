extends RefCounted
## Cómo le arranca el jugador automático a Skull, con los mismos controles y sin disparar: elige el camino que no pasa a su lado; si está
## en medio, se aleja, espera que tire el golpe (o que choque) y pasa. Reacciona con REACTION segundos de atraso, como una persona.

const REACTION := 0.3
## Más cerca que esto y con él de pie, el camino no pasa por ahí.
const BERTH := 2.4
const CAREFUL := 3.4

var body: RefCounted
var _seen: Array[Dictionary] = []


func _init(new_body: RefCounted) -> void:
    body = new_body


## Skull en la sala y suelto (null si no está, si se la perdió o si viene en camino).
static func stalker() -> Stalker:
    for node in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("enemies"):
        var skull := node as Stalker
        if skull != null and skull.visible and not skull.phase in [Stalker.Phase.WAIT, Stalker.Phase.SCENE]:
            return skull
    return null


## A qué distancia pasarle: recién pegó, está en el suelo o aturdido = no puede hacer nada, y una persona aprovecha y pasa por el lado.
static func berth() -> float:
    var skull := stalker()
    return 1.2 if skull.is_out() or skull.phase == Stalker.Phase.RECOVER else BERTH


static func is_chased() -> bool:
    return stalker() != null and stalker().phase != Stalker.Phase.GRAB


## Un cuadro: guarda lo que ve para reaccionar con atraso.
func watch() -> void:
    var skull := stalker()
    if skull == null:
        _seen.clear()
        return
    _seen.append({"phase": skull.phase, "time": skull.phase_time, "at": skull.global_position})
    if _seen.size() > int(REACTION * 60.0):
        _seen.pop_front()


## ¿Puede pegar en este momento, según lo último que alcanzó a ver?
func _armed(seen: Dictionary) -> bool:
    match seen.phase:
        Stalker.Phase.RECOVER, Stalker.Phase.STUNNED, Stalker.Phase.KNEEL, Stalker.Phase.GRAB, Stalker.Phase.ENTER:
            return false
        Stalker.Phase.STRIKE:
            return seen.time < 0.5
    return true


## Dirección para este cuadro: la del camino (`to`) o una mejor si él está encima. `free`: función (desde, dirección, metros) -> metros libres.
func adjust(at: Vector3, to: Vector3, free: Callable) -> Vector3:
    if _seen.is_empty():
        return to
    var seen: Dictionary = _seen[0]
    var skull := stalker()
    var away := at - skull.global_position
    away.y = 0.0
    var gap := away.length()
    if gap > CAREFUL or absf(skull.global_position.y - at.y) > 1.2:
        return to
    var toward := to.normalized().dot(-away.normalized())
    if not _armed(seen):
        # Pasa por el lado, sin rozarlo.
        if toward > 0.6 and gap < 1.6:
            var side := away.normalized().cross(Vector3.UP)
            return side if side.dot(to) > 0.0 else -side
        return to
    if toward < 0.25 and gap > 1.2:
        return to   # el camino ya se aleja de él
    var best := to
    var best_score := -INF
    for i in 16:
        var way := Vector3(1, 0, 0).rotated(Vector3.UP, TAU * i / 16.0)
        var room: float = free.call(at, way, 3.0)
        if room < 0.7:
            continue
        var there := at + way * minf(room, 2.4)
        var score := there.distance_to(skull.global_position) + room * 0.35 + way.dot(to.normalized()) * 0.6 \
                - absf(way.dot(skull.facing())) * 0.5
        if score > best_score:
            best_score = score
            best = way
    return best
