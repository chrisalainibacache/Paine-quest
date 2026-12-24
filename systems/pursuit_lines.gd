extends RefCounted
## Lo que dicen Isabella y Leo durante la persecución (gritos que no pausan, una vez por partida) y los pasos de Skull por arriba.
## Nadie dice su nombre ni explica qué es.

static var _next := 0.0
static var _side := 1.0


static func _once(flag: String, lines: Array) -> void:
    if GameState.has_flag(flag) or not SceneLoader.intros_enabled:
        return
    GameState.set_flag(flag)
    Dialogue.shout(lines)


static func arrived() -> void:
    _once("stalker:said_follow", ["Leo: ¡Entró! ¡Nos viene siguiendo!"])


static func lost() -> void:
    _once("stalker:said_lost", ["Leo: Lo perdimos. Por ahora."])


static func kneeled() -> void:
    _once("stalker:said_kneel", ["Leo: ¡No se muere! ¡Aprovecha, corre!"])


## Camina por el techo, hacia donde está ella (cuarto de drenaje: «Arriba camina algo grande»).
static func walk_above(from: Vector3, toward: Vector3, delta: float) -> void:
    _next -= delta
    if _next > 0.0:
        return
    _next = 0.72 if _side > 0.0 else 0.86
    _side = -_side
    var sway := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 2600.0)
    var at := from.lerp(toward, sway) + Vector3.UP * 3.8
    Sfx.play("creature_step_far", at, 5.0, 0.05, 0.78 if _side > 0.0 else 0.74)
    Input.vibrate_handheld(35)
