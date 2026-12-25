extends RefCounted
## Clips propios de zombi (Z4): carrera, grito, mordida, segundo ataque, golpe recibido y segunda muerte, con respaldo
## si el modelo o la biblioteca no los trae. `clip_for(accion)` nunca devuelve un clip inexistente.

## Acción -> clip pedido.
const WANTED := {
    "run": "Walk_Hurry",
    "scream": "Zombie_Scream",
    "bite": "Zombie_Bite",
    "idle": "Idle_Sway",
    "fall": "Fall_Back",
    "death_a": "Death01",
    "death_b": "Fall_Back",
    "attack_alt": "Zombie_Attack",
    "hit_body": "Zombie_Hit",
}
## Acción -> clip que ya existía y se usa si falta el pedido.
const FALLBACK := {
    "run": "Zombie_Walk_Fwd",
    "scream": "Zombie_Idle",
    "bite": "Zombie_Scratch",
    "idle": "Zombie_Idle",
    "fall": "Hit_Knockback",
    "death_a": "Death01",
    "death_b": "Death01",
    "attack_alt": "Zombie_Scratch",
    "hit_body": "Hit_Chest",
}
## Tope de la velocidad de cualquier paso: más rápido se ve como cámara rápida (dev-46: «corren como si fueran Usain Bolt»).
const STEP_SCALE_MAX := 2.2
## Duración del grito en segundos (el clip dura 2,6 s y se acelera para que sea ≈1 s).
const SCREAM_TIME := 1.0

## ¿Ya gritó este infectado? Una sola vez en la vida.
var screamed := false
var _anim: AnimationPlayer


func setup(anim: AnimationPlayer) -> RefCounted:
    _anim = anim
    return self


## ¿Existe el clip en la biblioteca de este infectado?
func has_clip(clip: String) -> bool:
    return _anim != null and _anim.has_animation("z/" + clip)


## ¿Se pudo cargar el clip pedido de esta acción (no solo el respaldo)?
func has_wanted(action: String) -> bool:
    return has_clip(WANTED[action])


## Clip a reproducir para la acción: el pedido si existe, si no el de respaldo.
func clip_for(action: String) -> String:
    var wanted: String = WANTED.get(action, "")
    if wanted != "" and has_clip(wanted):
        return wanted
    return FALLBACK.get(action, "Zombie_Idle")


## Velocidad del clip de la acción para que dure `seconds`.
func speed_to_last(clip: String, seconds: float) -> float:
    if not has_clip(clip) or seconds <= 0.0:
        return 1.0
    return _anim.get_animation("z/" + clip).length / seconds


## Alturas de cadera por segundo que avanza un clip de caminar a velocidad 1 (lo trae la captura); 0 = clip sin ese dato.
func pace(clip: String) -> float:
    return float(_anim.get_animation("z/" + clip).get_meta("speed", 0.0)) if has_clip(clip) else 0.0


## ¿Corresponde gritar ahora? Solo la primera vez, y solo si el clip de grito existe.
func can_scream() -> bool:
    return not screamed and has_wanted("scream")


## Marca el grito como hecho y devuelve la velocidad del clip para que dure SCREAM_TIME.
func begin_scream() -> float:
    screamed = true
    return speed_to_last(clip_for("scream"), SCREAM_TIME)


## Muerte al azar entre la normal y la variante (`roll` en [0, 1); se pasa para poder probarlo).
func death_clip(roll: float) -> String:
    return clip_for("death_b" if roll < 0.5 else "death_a")


## Ataque al azar entre la mordida y el zarpazo de vinish (`roll` en [0, 1)). Sin el zarpazo, siempre la mordida.
func attack_clip(roll: float) -> String:
    if roll >= 0.5 and has_wanted("attack_alt"):
        return clip_for("attack_alt")
    return clip_for("bite")


## Reacción a un tiro en el cuerpo: la mitad de las veces el golpe de vinish en vez de Hit_Chest.
## Cabeza y empujón fuerte (`Hit_Head`, `Hit_Knockback`) no cambian.
func body_hit_clip(reaction: String, roll: float) -> String:
    if reaction == "Hit_Chest" and roll < 0.5:
        return clip_for("hit_body")
    return reaction
