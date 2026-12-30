extends RefCounted
## Skull al otro lado de la puerta del vagón (levels/kit/interact/stalker_siege.gd): viene caminando por el andén, se planta, embiste la hoja
## con el cuerpo, mete el gancho si cede y se va. Está más abajo que el piso del coche: por el hueco solo cabe el brazo.

const STALKER := preload("res://actors/enemies/stalker/stalker.gd")
## Respecto de la puerta: de dónde viene, dónde se planta a golpear, a qué paso y cuánto más abajo está el suelo.
const FAR := 4.6
const NEAR := 0.86
const PACE := 1.21
const BELOW := 0.42
const HOOK_REACH := 2.3
## La embestida: segundos en que termina de tomar vuelo, en que le pega a la hoja y en que vuelve a su lugar.
const RAM_BACK := 0.42
const RAM_HIT := 0.58
const RAM_OVER := 1.0

var _skull: Stalker
var _wall := Vector3.ZERO
var _inward := Vector3.ZERO
var _ram := -1.0


func _init(room: Room, door: Node3D, wall: Vector3) -> void:
    _wall = wall
    _inward = door.inward
    _skull = STALKER.new()
    _skull.player = SceneLoader._instance.player
    _skull.process_mode = Node.PROCESS_MODE_ALWAYS   # sigue golpeando aunque Rojas esté hablando
    room.get_node("Enemies").add_child(_skull)
    _skull.hold_for_scene()
    _skull.visible = true
    _skull.look.pose.on_his_feet = false
    _skull.face(_inward)
    _put(FAR)
    _skull.look.play("andar", 1.0, 0.0, 0.2)


func _put(away: float) -> void:
    _skull.global_position = _wall - _inward * away + Vector3.DOWN * BELOW


func _away() -> float:
    return (_wall - _skull.global_position).dot(_inward)


## Mientras ella cierra: dónde va a los [param seconds] de haber entrado.
func come(seconds: float) -> void:
    _put(maxf(FAR - PACE * seconds, NEAR))


func ram() -> void:
    if _ram < 0.0 and _away() < NEAR + 0.1:
        _ram = 0.0


## Llega hasta la hoja, toma vuelo y la embiste con el cuerpo (con el brazo no: el gancho la atravesaría). Verdadero en el cuadro en que le pega.
func tick(delta: float) -> bool:
    if not _skull.visible:
        return false
    if _ram < 0.0:
        _put(move_toward(_away(), NEAR, PACE * delta))
        if _away() < NEAR + 0.05 and _skull.look.clip() == "andar":
            _skull.look.play("quieto", 1.6, 0.25)
        return false
    var before := _ram
    _ram += delta
    var back := smoothstep(0.0, RAM_BACK, _ram) * (1.0 - smoothstep(RAM_BACK, RAM_HIT, _ram))
    var press := smoothstep(RAM_BACK, RAM_HIT, _ram) * (1.0 - smoothstep(RAM_HIT + 0.12, RAM_OVER, _ram))
    _put(NEAR + 0.42 * back - 0.13 * press)
    _skull.look.pose.stoop = 0.5 * press
    var hits: bool = before < RAM_HIT and _ram >= RAM_HIT
    if _ram >= RAM_OVER:
        _ram = -1.0
    return hits


## La hoja cedió: mete el gancho por el hueco.
func reach_in() -> void:
    _ram = -1.0
    _put(NEAR - 0.1)
    _skull.look.pose.stoop = 1.0
    _skull.look.play("golpe", 0.9, 0.0, 0.5)


## El gancho la busca: un golpe si está cerca de la puerta, y con poca vida la saca del vagón.
func strike(player: Player) -> void:
    if player.global_position.distance_to(_wall) > HOOK_REACH or not player.can_be_hit():
        return
    if player.health <= int(_skull.data.strike_damage):
        player.seize(_wall, 3.2)
        Sfx.play("bite", player.global_position, 2.0, 0.04, 0.7)
    else:
        player.knock_down(_skull.data.strike_damage, _wall - _inward)
    Sfx.play("hit_heavy", player.global_position + Vector3.UP, 2.0, 0.05, 0.8)


## Lo retira por donde entró.
func pull_back() -> void:
    _skull.look.anim.speed_scale = -1.1


func stand() -> void:
    _skull.look.pose.stoop = 0.0
    _skull.look.play("quieto", 1.0, 0.3)
    _put(NEAR)


## Se da vuelta y se va caminando: deja de verse por la ventanilla antes de que suene arriba.
func leave() -> void:
    _skull.look.play("andar", 1.0, 0.3)
    var goal := _skull.global_position + Vector3(-0.6, 0.0, -2.2)
    var tween := _skull.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
    tween.tween_property(_skull.look, "rotation:y", _skull.look.rotation.y + PI * 0.55, 0.7)
    tween.parallel().tween_property(_skull, "global_position", goal, 1.9)
    tween.tween_property(_skull, "visible", false, 0.0)
