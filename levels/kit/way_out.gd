class_name WayOut
extends Node3D
## Por dónde se arranca de Skull (capítulo 2). La primera vez que Isabella pasa por una sala, Leo corre adelante por el camino, la espera
## mirándola y grita por dónde es: al llegar (o al volver el control después de una escena), y con él en la sala mientras ella no avance.
## Apenas conoce la sala de adelante, Leo la sigue como siempre. Se pone con roomkit `k.way_out(...)`; que la salida se vea en pantalla lo mide way_out_test.gd.

## Metros entre los puntos en que se parte el camino.
const STEP := 0.25
## Más arriba o más abajo que esto es otro piso.
const FLOOR := 1.2
## Segundos sin avanzar, con él en la sala, para el primer grito (después del de «¡Entró!») y para los que siguen.
const FIRST_CALL := 2.6
const NEXT_CALL := 7.0
## Avanzar es acercarse a la salida esto.
const ADVANCE := 1.0

## Desde donde se empieza a correr hasta la puerta, por el piso.
@export var path: PackedVector3Array = []
## Sala a la que lleva: con ella visitada, ya se sabe el camino.
@export var beyond := ""
## Lo que grita Leo: primero la primera, después las otras por turno.
@export var lines: PackedStringArray = []
## La escena de la sala que tiene que haber terminado. Vacío = solo cuenta que Skull venga detrás.
@export var after_flag := ""

var _points := PackedVector3Array()
var _leo: Node3D
var _on := false
var _said := 0
var _still := 0.0
var _best := -1.0
var _calls := 0


## El camino en puntos seguidos, en coordenadas del mundo.
func points() -> PackedVector3Array:
    if _points.is_empty():
        for i in range(1, path.size()):
            var pieces := maxi(1, ceili(path[i - 1].distance_to(path[i]) / STEP))
            for j in pieces:
                _points.append(to_global(path[i - 1].lerp(path[i], float(j) / pieces)))
        _points.append(to_global(path[path.size() - 1]))
    return _points


func length() -> float:
    return (points().size() - 1) * STEP


## Cuántos metros de camino lleva quien está ahí (el punto más cercano de su mismo piso; en otro piso, el comienzo).
func along(from: Vector3) -> float:
    var best := 0
    var gap := INF
    for i in points().size():
        var off := _points[i] - from
        if absf(off.y) < FLOOR and off.length_squared() < gap:
            gap = off.length_squared()
            best = i
    return best * STEP


## El punto del camino a esos metros del comienzo.
func at(meters: float) -> Vector3:
    return points()[clampi(roundi(meters / STEP), 0, _points.size() - 1)]


## Todavía no conoce el camino y le hace falta.
func is_needed() -> bool:
    if GameState.cooperative or GameState.has_flag("visited:" + beyond):
        return false
    return Pursuit.is_hunting() if after_flag.is_empty() else GameState.has_flag(after_flag)


func _exit_tree() -> void:
    _set_on(false)


func _set_on(on: bool) -> void:
    if on == _on:
        return
    _on = on
    if on:
        _leo = get_tree().get_first_node_in_group("leo") as Node3D
        _best = -1.0
        _still = 0.0
        _calls = 0
    if is_instance_valid(_leo):
        _leo.call("lead_by", self if on else null)


func _physics_process(delta: float) -> void:
    var player := get_tree().get_first_node_in_group("player") as Player
    if player == null or player.controls_locked or player.cinematic_immune or not player.is_alive() or SceneLoader.is_busy():
        return
    _set_on(is_needed())
    if not _on:
        return
    if _said == 0 and not Dialogue.is_shouting():   # recién llega, o recién vuelve el control
        _call()
    var body := Pursuit.body()
    if not is_instance_valid(body) or not body.visible or player.is_down():
        return
    var meters := along(player.global_position)
    if meters > _best + ADVANCE:
        _best = meters
        _still = 0.0
        return
    _still += delta
    if _still >= (FIRST_CALL if _calls == 0 else NEXT_CALL):
        _calls += 1
        _call()


func _call() -> void:
    _still = 0.0
    if lines.is_empty() or Dialogue.is_open() or not SceneLoader.intros_enabled:
        _said += 1
        return
    Dialogue.shout([lines[_said % lines.size()]])
    _said += 1
