extends RefCounted
## Leo avisa que Skull las alcanza: un maullido fuerte, un temblor corto en el teléfono y, escrito, lo que quiere decir. Solo con él cerca y
## acortando camino, y nunca seguido: entre un aviso y otro queda un rato largo para respirar. Las palabras van una vez por sala; después,
## solo el maullido. No habla encima de los gritos con que Leo muestra el camino (levels/kit/way_out.gd).

const NEAR := 5.5           # m de camino
const FAR := 9.0            # m entre Leo e Isabella: más lejos no la oye
const CLOSING := 0.35       # m/s que tiene que ir ganando él
const PAUSE_MIN := 15.0
const PAUSE_MAX := 22.0
const AFTER_ENTRY := 5.0    # segundos desde que aparece en la sala
const BUZZ := 130           # ms
const LINES: PackedStringArray = ["Leo: ¡Corre, ya nos alcanza!", "Leo: ¡Corre! ¡Lo tenemos encima!", "Leo: ¡No te pares, Isabella! ¡Corre!"]

## Avisos dados (pruebas).
var calls := 0
var _wait := AFTER_ENTRY
var _left := 0.0
var _gain := 0.0
var _body: Stalker
var _said := false


func tick(delta: float, stalker: Stalker, player: Player) -> void:
    if stalker != _body:   # sala nueva
        _body = stalker
        _wait = AFTER_ENTRY
        _left = stalker.path_left
        _gain = 0.0
        _said = false
    _wait -= delta
    _gain = lerpf(_gain, (_left - stalker.path_left) / delta, 1.0 - exp(-2.0 * delta))
    _left = stalker.path_left
    if _wait > 0.0 or _left <= 0.0 or _left > NEAR or _gain < CLOSING or stalker.phase != Stalker.Phase.HUNT:
        return
    if player.controls_locked or player.cinematic_immune or player.is_down() or not player.is_alive() or Dialogue.is_open() or Dialogue.is_shouting():
        return
    var leo := player.get_tree().get_first_node_in_group("leo") as Node3D
    if leo == null or not leo.is_visible_in_tree() or leo.global_position.distance_to(player.global_position) > FAR:
        return
    _wait = randf_range(PAUSE_MIN, PAUSE_MAX)
    Sfx.play("meow_alarm", leo.global_position + Vector3.UP * 0.3, 3.0, 0.05)
    Sfx.vibrate(BUZZ, true)
    if not _said and SceneLoader.intros_enabled:
        _said = true
        Dialogue.shout([LINES[calls % LINES.size()]])
    calls += 1
