class_name TurnBack
extends Node3D
## Un paso que sigue abierto pero por donde Isabella no vuelve: si camina hacia ahí, se detiene, dice por qué y se da vuelta. Vuelve a decirlo
## cada vez que lo intenta (se rearma cuando se aleja). La pared invisible que cierra el paso va aparte: esto la para antes de tocarla.

## Lo que dice.
@export var lines: PackedStringArray = []
## Dónde se detiene: rectángulo del piso [x0, z0, x1, z1], en coordenadas de la sala.
@export var area: PackedFloat32Array = []
## Hacia dónde queda lo que sigue (en el piso): se detiene solo si camina en contra, y queda mirando hacia allá.
@export var away := Vector3.RIGHT
## A dónde mira mientras habla, y de dónde viene lo que la detiene.
@export var looks_at := Vector3.ZERO
## Lo que se oye ahí adentro al acercarse, apenas se detiene: sin esto parecía una pared invisible.
@export var sounds: PackedStringArray = []

const PAUSE := 1.1       # parada, oyendo, antes de hablar
const TURN_TIME := 0.5
const REARM := 0.45      # cuánto tiene que alejarse de la zona para que valga de nuevo

var _armed := true
var _busy := false


func _physics_process(_delta: float) -> void:
    if _busy or area.size() != 4:
        return
    var player := get_tree().get_first_node_in_group("player") as Player
    if player == null:
        return
    var at := to_local(player.global_position)
    if not _armed:
        _armed = not _inside(at, REARM)
        return
    if _inside(at, 0.0) and player.velocity.dot(away) < -0.2 and LiveCue.is_free(player):
        _turn_back(player)


func _inside(at: Vector3, margin: float) -> bool:
    return at.x > area[0] - margin and at.x < area[2] + margin and at.z > area[1] - margin and at.z < area[3] + margin


func _turn_back(player: Player) -> void:
    _busy = true
    _armed = false
    CinematicGuard.begin(get_tree(), player)   # la parada es del juego, no de ella: mientras no la deja moverse nadie le pega
    for i in sounds.size():
        Sfx.play(sounds[i], to_global(looks_at), 2.0 - 5.0 * i, 0.04, 0.62 if i == 0 else 0.9)
    if not sounds.is_empty():
        Sfx.vibrate(90)
    await get_tree().create_timer(PAUSE, false).timeout
    if player.is_alive() and not SceneLoader.is_busy():
        player.begin_talk(false, to_global(looks_at))
        await Dialogue.say(Array(lines))
        player.end_talk()
        for i in int(TURN_TIME * Engine.physics_ticks_per_second):
            player.face_direction(away, 0.14)
            await get_tree().physics_frame
    CinematicGuard.end(get_tree(), player)
    player.controls_locked = false
    _busy = false
