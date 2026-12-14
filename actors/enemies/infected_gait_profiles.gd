extends RefCounted
## Perfiles de andar de infected_gait.gd (E2): tabla en grados, sorteo por pesos y valores de cada individuo.

enum Profile { DRAG, ARMS_DOWN, SLEEPWALK, TWISTED }
## hang (0..1 brazos caídos), swing (péndulo de los brazos), lean (torso ladeado), twist (torso girado), pitch (torso inclinado),
## head_roll (cabeza ladeada), head_pitch, bob (mecer la cabeza), shoulder (hombro caído), hips (cadera), drag (pierna arrastrada 0..1).
const TABLE := [
    {"hang": 0.2, "swing": 0.0, "lean": 7.0, "twist": 0.0, "pitch": 8.0, "head_roll": 6.0, "head_pitch": 8.0, "bob": 2.0, "shoulder": 3.0, "hips": 5.0, "drag": 0.6},
    {"hang": 0.9, "swing": 14.0, "lean": 2.0, "twist": 0.0, "pitch": 6.0, "head_roll": 20.0, "head_pitch": 6.0, "bob": 3.0, "shoulder": 2.0, "hips": 2.0, "drag": 0.0},
    {"hang": 0.0, "swing": 0.0, "lean": 0.0, "twist": 0.0, "pitch": -2.0, "head_roll": 10.0, "head_pitch": 0.0, "bob": 7.0, "shoulder": 0.0, "hips": 0.0, "drag": 0.0},
    {"hang": 0.15, "swing": 0.0, "lean": 4.0, "twist": 15.0, "pitch": 5.0, "head_roll": 30.0, "head_pitch": 5.0, "bob": 2.0, "shoulder": 12.0, "hips": 3.0, "drag": 0.0},
]
## Con el perfil «torcido» un brazo cuelga casi del todo.
const TWISTED_HANG := 0.85


## Sortea un perfil según `weights` (arrastre, brazos caídos, sonámbulo, torcido).
static func roll(rng: RandomNumberGenerator, weights: PackedFloat32Array) -> int:
    var total := 0.0
    for w in weights:
        total += w
    var pick := rng.randf() * total
    for i in mini(weights.size(), TABLE.size()):
        pick -= weights[i]
        if pick <= 0.0:
            return i
    return Profile.DRAG


## Valores del individuo en radianes: la tabla por su magnitud `mag`, con el lado cojo `limp` y el lado de la cabeza `head` (±1).
static func values(profile: int, mag: float, limp: float, head: float) -> Dictionary:
    var p: Dictionary = TABLE[profile]
    var hang := clampf(float(p.hang) * mag, 0.0, 1.0)
    var v := {
        "lean": deg_to_rad(p.lean) * mag * limp, "twist": deg_to_rad(p.twist) * mag * head, "pitch": deg_to_rad(p.pitch) * mag,
        "head_roll": deg_to_rad(p.head_roll) * mag * head, "head_pitch": deg_to_rad(p.head_pitch) * mag, "bob": deg_to_rad(p.bob),
        "shoulder": deg_to_rad(p.shoulder) * mag, "hips": deg_to_rad(p.hips) * mag, "drag": float(p.drag) * mag,
        "swing": deg_to_rad(p.swing) * mag, "hang_l": hang, "hang_r": hang,
    }
    if profile == Profile.TWISTED:
        v["hang_l" if head > 0.0 else "hang_r"] = clampf(TWISTED_HANG * mag, 0.0, 1.0)
    return v
