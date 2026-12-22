extends "res://levels/kit/live/live_scene.gd"
## «El tope» (26,5 s): el vagón se suelta, parte al teniente contra el tope y él no se da cuenta. Se tiene que entender sin leer:
## de dónde viene el vagón, que lo alcanza a él y qué le hizo. Los segundos calzan con tools/cinematics/galpon_salinas_anim.py.

const WARM := Color(1.0, 0.86, 0.7)
const COLD := Color(0.58, 0.7, 1.0)
const ROLL := 3.4
const HIT := 7.2
const BACK := 22.7
const FALL := 23.0


func _write() -> void:
    length = 26.5
    acting = {&"salinas": &"salinas_tope", &"torso": &"salinas_tope", &"piernas": &"piernas_tope", &"isabella": &"isabella_tope", &"objetos": &"objetos_tope"}
    var her_key := [Vector3(1.9, 1.95, 0.55), WARM, 0.85]
    var her_rim := [Vector3(0.1, 2.1, 0.7), COLD, 0.8]
    var his_key := [Vector3(1.0, 1.75, 0.5), WARM, 0.85]
    var his_rim := [Vector3(2.55, 2.3, 0.1), COLD, 0.8]
    var side_key := [Vector3(2.0, 2.2, -0.9), WARM, 0.9]
    shots = [
        # 1. Todo en un cuadro: ella, el tope, él y el vagón detrás.
        {"at": 0.0, "pos": Vector3(1.9, 1.55, -2.15), "to_pos": Vector3(2.1, 1.5, -1.95), "look": Vector3(2.75, 1.12, 1.2), "fov": 50.0, "key": side_key, "rim": [Vector3(5.2, 1.7, -0.5), COLD, 1.6]},
        # 2. La cuña salta y la rueda parte; las botas de él, al fondo.
        {"at": 2.7, "pos": Vector3(6.55, 0.42, -0.35), "to_pos": Vector3(6.35, 0.42, -0.30), "look": Vector3(4.6, 0.42, 1.0), "fov": 46.0, "key": [Vector3(5.0, 0.9, -0.4), WARM, 1.0], "rim": [Vector3(3.2, 0.9, 0.2), WARM, 0.8], "shake": 0.9},
        # 3. Ella lo ve antes que él.
        {"at": 4.2, "pos": Vector3(1.88, 1.52, 0.58), "to_pos": Vector3(1.74, 1.52, 0.66), "look": Vector3(0.05, 0.0, 0.0), "follow": &"isabella", "fov": 34.0, "to_fov": 30.0, "shake": 1.2, "key": her_key, "rim": her_rim},
        # 4. Él se da vuelta y el vagón ya está encima.
        {"at": 5.7, "pos": Vector3(1.55, 1.52, -0.35), "to_pos": Vector3(1.65, 1.50, -0.20), "look": Vector3(2.95, 1.42, 1.15), "fov": 48.0, "shake": 1.4, "key": [Vector3(1.9, 1.95, -0.2), WARM, 0.9], "rim": [Vector3(3.3, 2.4, 0.0), COLD, 1.6]},
        # 5. El golpe, de lado: el vagón lo parte por la cintura contra el tablón.
        {"at": 6.85, "pos": Vector3(1.50, 1.72, 0.30), "look": Vector3(2.40, 0.98, 1.28), "fov": 50.0, "shake": 0.8, "key": [Vector3(1.6, 1.8, 0.8), WARM, 3.0], "rim": [Vector3(3.6, 1.9, 0.0), COLD, 1.2]},
        # 6. Ella salta atrás, con sangre en la cara, y se tapa la boca.
        {"at": 8.3, "pos": Vector3(1.75, 1.50, 0.72), "to_pos": Vector3(1.55, 1.50, 0.80), "look": Vector3(0.02, -0.08, 0.0), "follow": &"isabella", "fov": 36.0, "shake": 1.0, "key": her_key, "rim": her_rim},
        # 7. Él no se da cuenta. La sangre baja por el tablón.
        {"at": 11.2, "pos": Vector3(0.95, 1.38, 0.62), "to_pos": Vector3(1.05, 1.22, 0.70), "look": Vector3(2.35, 1.16, 1.22), "to_look": Vector3(2.35, 0.98, 1.22), "fov": 50.0, "key": his_key, "rim": his_rim},
        # 8. Por debajo del tablón: las piernas, solas, se doblan y caen.
        {"at": 14.3, "pos": Vector3(1.62, 0.36, 0.95), "to_pos": Vector3(1.70, 0.34, 1.02), "look": Vector3(2.9, 0.33, 1.28), "fov": 56.0, "key": [Vector3(1.9, 0.42, 1.0), WARM, 0.9], "rim": [Vector3(3.3, 0.6, 0.3), COLD, 1.4]},
        # 9. Ella no puede mirar. Le miente.
        {"at": 16.5, "pos": Vector3(1.42, 1.44, 1.86), "to_pos": Vector3(1.40, 1.46, 1.78), "look": Vector3(0.03, -0.01, 0.0), "follow": &"isabella", "fov": 32.0, "key": [Vector3(1.6, 1.95, 1.9), WARM, 0.85], "rim": [Vector3(0.0, 2.1, 0.9), COLD, 0.9]},
        # 10. Le da la mano.
        {"at": 18.2, "pos": Vector3(1.45, 1.45, -0.35), "to_pos": Vector3(1.5, 1.42, -0.2), "look": Vector3(1.85, 1.18, 1.25), "fov": 50.0, "key": [Vector3(1.6, 1.9, 0.1), WARM, 0.85], "rim": his_rim},
        # 11. El mismo cuadro del principio: el vagón retrocede y se ve todo.
        {"at": 22.4, "pos": Vector3(2.35, 1.40, -1.75), "to_pos": Vector3(2.60, 1.28, -1.45), "look": Vector3(1.95, 0.80, 1.2), "to_look": Vector3(1.95, 0.76, 1.2), "fov": 46.0, "key": [Vector3(2.3, 2.1, -0.7), WARM, 1.35], "rim": [Vector3(4.2, 1.3, -0.3), COLD, 1.4]},
    ]
    lines = [
        {"at": 0.2, "until": 2.65, "text": "Salinas: Váyase por arriba. Y no baje en…"},
        {"at": 4.5, "until": 5.95, "text": "Isabella: «¡Salinas!»"},
        {"at": 11.6, "until": 14.1, "text": "Salinas: No me pasó nada, ¿cierto?"},
        {"at": 16.8, "until": 18.9, "text": "Isabella: «No. Nada.»"},
        {"at": 19.5, "until": 22.0, "text": "Salinas: Entonces ayúdeme a salir."},
    ]
    var wheel := Vector3(5.6, 0.5, 0.8)
    var beam := Vector3(2.3, 0.9, 1.2)
    cues = [
        [0.0, func() -> void: AudioDirector.hush(length + 6.0)],
        [2.5, _hit.bind("wagon_bump", Vector3(9.0, 1.0, 1.2), 2.0, 0.55)],
        [3.22, _hit.bind("wagon_bump", Vector3(7.0, 1.0, 1.2), 6.0, 0.9)],
        [3.28, _sound.bind("impact_wood", wheel, 2.0)],
        [ROLL, _sound.bind("wagon_roll", Vector3(5.0, 0.6, 1.2), 5.0)],
        [HIT - 0.02, _hit.bind("wagon_crash", beam, 8.0, 1.0)],
        [7.8, _sound.bind("lamp_creak", Vector3(2.3, 3.4, 1.2), -2.0)],
        [9.6, _phone],
        [11.2, _sound.bind("breath_low", beam, -6.0)],
        [13.2, _sound.bind("drip", beam, -2.0)],
        [14.6, _sound.bind("drip", beam, -2.0)],
        [15.95, _sound.bind("impact_wood", Vector3(3.0, 0.2, 1.2), -8.0)],
        [18.4, _sound.bind("drip", beam, -4.0)],
        [21.6, _sound.bind("breath_low", beam, -8.0)],
        [BACK, _sound.bind("wagon_roll", Vector3(4.0, 0.6, 1.2), -6.0)],
        [FALL + 0.9, _sound.bind("impact_wood", beam, -4.0)],
        [24.6, _sound.bind("drip", beam, 0.0)],
        [25.4, _sound.bind("drip", beam, 0.0)],
    ]


func _sound(sound: String, at: Vector3, db: float) -> void:
    Sfx.play(sound, to_global(at), db, 0.02)


func _hit(sound: String, at: Vector3, db: float, strength: float) -> void:
    _sound(sound, at, db)
    jolt(strength)
    Input.vibrate_handheld(int(strength * 220.0))


## Una sola vibración del celular: nadie contesta.
func _phone() -> void:
    Sfx.play("phone_buzz", null, -13.0, 0.0)
    Input.vibrate_handheld(350)


func _soft_face(close: bool) -> void:
    (get_parent().get_node("Lamp/Cone") as SpotLight3D).shadow_enabled = not close


func _stage(t: float) -> void:
    var roll := clampf((t - ROLL) / (HIT - ROLL), 0.0, 1.0)
    var swing := 0.03 * sin(t * 1.1)
    if t >= HIT:
        swing = 0.42 * exp(-(t - HIT) * 0.16) * sin((t - HIT) * 2.5 + 0.9)
    var gone := smoothstep(BACK, BACK + 1.6, t) * 0.42   # al final el vagón afloja y retrocede
    get_parent().call("set_stage", roll * roll * (0.55 + 0.45 * roll) - gone, swing, clampf((t - HIT) / 9.0, 0.0, 1.0), 0.0 if t > 3.25 else 1.0, t - 3.25)
    if t > FALL:   # tendido, la altura ya no dice hasta dónde se empapó
        cast.call("soak", lerpf(1.06, 0.4, smoothstep(FALL, FALL + 0.7, t)) if t < FALL + 0.7 else 0.0, Vector3(2.5, 0.0, 1.25))
    get_parent().get_node("Spray").call("splash", t - HIT)
    cast.call("split", t >= HIT + 0.05)
    cast.call("stain", t >= HIT + 0.1)
