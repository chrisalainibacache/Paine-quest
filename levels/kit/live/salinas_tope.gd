extends "res://levels/kit/live/live_scene.gd"
## «El tope» (30 s): afuera, una mano de vieja tira la palanca del freno de vía; el vagón rueda y parte al teniente contra la viga del tope. Él trata de
## salir y no alcanza. Isabella no ve la mano y nadie explica quién es. Se tiene que entender sin leer.
## Los segundos calzan con tools/cinematics/galpon_salinas_anim.py (allá van corridos 2,25).

const WARM := Color(1.0, 0.86, 0.7)
const COLD := Color(0.58, 0.7, 1.0)
const PULL := 3.59
const OPEN := 4.55
const ROLL := 4.87
const HIT := 9.45
const FALL := 25.25


func _write() -> void:
    length = 30.0
    acting = {&"salinas": &"salinas_tope", &"torso": &"salinas_tope", &"piernas": &"piernas_tope", &"isabella": &"isabella_tope", &"vieja": &"vieja_tope", &"objetos": &"objetos_tope"}
    var her_key := [Vector3(1.9, 1.95, 0.55), WARM, 0.85]
    var her_rim := [Vector3(0.1, 2.1, 0.7), COLD, 0.8]
    var his_key := [Vector3(1.0, 1.95, 0.3), WARM, 0.85]
    var his_rim := [Vector3(2.75, 2.3, 0.0), COLD, 0.8]
    shots = [
        # 1. Todo en un cuadro: ella, el tope, él y el vagón detrás.
        {"at": 0.0, "pos": Vector3(1.75, 1.62, -2.2), "to_pos": Vector3(1.95, 1.58, -2.0), "look": Vector3(2.75, 1.10, 1.2), "fov": 50.0, "key": [Vector3(2.0, 2.2, -0.9), WARM, 0.9], "rim": [Vector3(5.8, 1.9, -0.5), COLD, 1.8]},
        # 2. Afuera: una mano de vieja toma la palanca y la tira.
        {"at": 2.7, "pos": Vector3(10.26, 1.27, -0.72), "to_pos": Vector3(10.28, 1.25, -0.80), "look": Vector3(10.88, 1.07, -0.44), "to_look": Vector3(10.88, 1.04, -0.56), "fov": 27.0, "key": [Vector3(10.2, 1.75, -1.0), Color(0.78, 0.85, 1.0), 1.15], "rim": [Vector3(11.7, 1.7, -0.9), COLD, 0.9]},
        # 3. La traba sale del riel y la rueda parte; las botas de él, al fondo.
        {"at": 4.4, "pos": Vector3(8.55, 0.56, -0.78), "to_pos": Vector3(8.42, 0.54, -0.74), "look": Vector3(6.2, 0.44, 1.1), "fov": 52.0, "key": [Vector3(7.4, 1.0, -0.6), WARM, 1.9], "rim": [Vector3(4.6, 0.9, 0.2), WARM, 0.9], "shake": 0.9},
        # 4. Ella lo ve antes que él.
        {"at": 5.8, "pos": Vector3(1.88, 1.52, 0.58), "to_pos": Vector3(1.78, 1.52, 0.64), "look": Vector3(0.05, 0.0, 0.0), "follow": &"isabella", "fov": 34.0, "to_fov": 31.0, "shake": 1.2, "key": her_key, "rim": her_rim},
        # 5. Él se da vuelta y el vagón ya viene.
        {"at": 7.1, "pos": Vector3(1.55, 1.56, -0.55), "to_pos": Vector3(1.62, 1.54, -0.45), "look": Vector3(3.05, 1.35, 1.15), "fov": 50.0, "shake": 1.4, "key": [Vector3(1.9, 1.95, -0.4), WARM, 0.9], "rim": [Vector3(3.6, 2.4, -0.2), COLD, 1.6]},
        # 6. Trata de salir hacia ella. Le falta un paso.
        {"at": 8.3, "pos": Vector3(0.80, 1.66, -0.55), "to_pos": Vector3(0.90, 1.62, -0.45), "look": Vector3(2.55, 1.22, 0.98), "fov": 52.0, "shake": 1.8, "key": [Vector3(1.6, 2.0, -0.5), WARM, 1.0], "rim": [Vector3(3.4, 2.4, -0.3), COLD, 1.4]},
        # 7. El golpe: el vagón lo parte por la cintura contra la viga, rebota y se ven las dos mitades.
        {"at": 9.2, "pos": Vector3(1.62, 1.66, -0.85), "to_pos": Vector3(1.70, 1.60, -0.82), "look": Vector3(2.35, 1.16, 0.95), "fov": 54.0, "shake": 0.8, "key": [Vector3(1.8, 2.0, -0.4), WARM, 1.8], "rim": [Vector3(3.6, 1.9, -0.4), COLD, 1.2]},
        # 8. Ella retrocede, con sangre en la cara, se da vuelta y se tapa la boca.
        {"at": 10.75, "pos": Vector3(1.92, 1.42, 2.02), "to_pos": Vector3(1.76, 1.45, 1.98), "look": Vector3(0.56, 1.24, 1.40), "fov": 50.0, "shake": 1.0, "key": [Vector3(1.5, 2.0, 2.0), WARM, 0.9], "rim": [Vector3(0.0, 2.1, 0.5), COLD, 0.9]},
        # 9. Él no se da cuenta. La sangre baja por la viga.
        {"at": 13.4, "pos": Vector3(0.95, 1.62, 0.20), "to_pos": Vector3(1.05, 1.52, 0.28), "look": Vector3(2.33, 1.38, 0.90), "to_look": Vector3(2.33, 1.20, 0.90), "fov": 48.0, "key": his_key, "rim": his_rim},
        # 10. Por debajo de la viga: las piernas, solas, se doblan y caen.
        {"at": 16.55, "pos": Vector3(1.20, 0.46, 1.42), "to_pos": Vector3(1.28, 0.44, 1.38), "look": Vector3(2.9, 0.42, 0.95), "fov": 54.0, "key": [Vector3(1.7, 0.6, 1.2), WARM, 0.9], "rim": [Vector3(3.5, 0.6, 0.1), COLD, 1.4]},
        # 11. Ella no puede mirar. Le miente.
        {"at": 18.75, "pos": Vector3(1.10, 1.50, 2.20), "to_pos": Vector3(1.08, 1.52, 2.12), "look": Vector3(0.03, -0.01, 0.0), "follow": &"isabella", "fov": 36.0, "key": [Vector3(1.4, 1.95, 2.1), WARM, 0.85], "rim": [Vector3(-0.4, 2.1, 0.9), COLD, 0.9]},
        # 12. Le da la mano.
        {"at": 20.45, "pos": Vector3(1.45, 1.62, -0.55), "to_pos": Vector3(1.5, 1.58, -0.42), "look": Vector3(1.85, 1.34, 1.05), "fov": 50.0, "key": [Vector3(1.6, 2.0, 0.0), WARM, 0.85], "rim": his_rim},
        # 13. Se suelta de la viga y cae a los pies de ella; las piernas quedan al otro lado.
        {"at": 24.6, "pos": Vector3(1.15, 1.95, -1.75), "to_pos": Vector3(1.05, 1.90, -1.55), "look": Vector3(1.72, 0.90, 1.1), "to_look": Vector3(1.70, 0.78, 1.1), "fov": 56.0, "key": [Vector3(2.0, 2.2, -0.7), WARM, 1.35], "rim": [Vector3(4.4, 1.5, -0.3), COLD, 1.4]},
        # 14. Afuera, la mano suelta la palanca y se va.
        {"at": 27.9, "pos": Vector3(10.24, 1.25, -0.84), "to_pos": Vector3(10.16, 1.27, -0.88), "look": Vector3(10.88, 1.05, -0.68), "fov": 31.0, "key": [Vector3(10.2, 1.75, -1.1), Color(0.78, 0.85, 1.0), 1.0], "rim": [Vector3(11.7, 1.7, -0.9), COLD, 0.9]},
    ]
    lines = [
        {"at": 0.2, "until": 2.65, "text": "Salinas: Váyase por arriba. Y no baje en…"},
        {"at": 6.1, "until": 7.55, "text": "Isabella: «¡Salinas!»"},
        {"at": 13.85, "until": 16.35, "text": "Salinas: No me pasó nada, ¿cierto?"},
        {"at": 19.05, "until": 21.15, "text": "Isabella: «No. Nada.»"},
        {"at": 21.75, "until": 24.25, "text": "Salinas: Entonces ayúdeme a salir."},
    ]
    # Música: sube con el vagón y muere en el golpe. «Heartbreaking» desde que él pregunta hasta que cae; al final, la mano.
    tracks = [
        ["res://assets/audio/music/title.ogg", "Music", 1.0, 40.0, [[0.0, -60.0], [1.0, 1.0], [4.8, 2.0], [5.5, -60.0]]],
        ["res://assets/audio/music/tension.ogg", "Music", 2.0, 58.5 - HIT, [[4.5, -60.0], [5.5, 3.0], [HIT, 3.0], [9.6, 0.0], [11.0, -6.0], [11.7, -60.0]]],
        ["res://assets/audio/music/leo.ogg", "Music", 4.0, 3.1, [[12.9, -60.0], [14.5, 0.0], [24.4, 0.0], [FALL - 0.1, -60.0]]],
        ["res://assets/audio/music/title.ogg", "Music", 1.0, 33.0, [[27.2, -60.0], [28.5, -1.0], [30.0, -1.0]]],
    ]
    var wheel := Vector3(8.0, 0.5, 0.8)
    var lever := Vector3(10.9, 1.0, -0.6)
    var beam := Vector3(2.3, 1.0, 0.9)
    cues = [
        [0.0, func() -> void: AudioDirector.hush(length + 6.0)],
        [3.12, _sound.bind("cloth_move", lever, -8.0)],
        [3.45, _sound.bind("click", lever, 0.0)],
        [PULL + 0.1, _sound.bind("handle_creak", lever, 2.0)],
        [PULL + 0.55, _hit.bind("impact_metal", lever, 2.0, 0.25)],
        [OPEN, _sound.bind("impact_metal", wheel, 0.0)],
        [ROLL - 0.05, _hit.bind("wagon_bump", Vector3(9.0, 1.0, 1.2), 5.0, 0.6)],
        [ROLL, _sound.bind("wagon_roll", Vector3(6.0, 0.6, 1.2), 5.0)],
        [HIT - 0.02, _hit.bind("wagon_crash", beam, 8.0, 1.0)],
        [10.05, _sound.bind("lamp_creak", Vector3(2.3, 3.4, 1.2), -2.0)],
        [11.85, _phone],
        [13.45, _sound.bind("breath_man", beam, -6.0)],
        [15.45, _sound.bind("drip", beam, -2.0)],
        [16.85, _sound.bind("drip", beam, -2.0)],
        [18.20, _sound.bind("impact_wood", Vector3(3.0, 0.2, 1.0), -8.0)],
        [20.65, _sound.bind("drip", beam, -4.0)],
        [23.85, _sound.bind("breath_man", beam, -8.0)],
        [FALL + 0.75, _sound.bind("fall", Vector3(1.7, 0.2, 1.0), 0.0)],
        [27.0, _sound.bind("drip", beam, 0.0)],
        [28.7, _sound.bind("click", lever, -4.0)],
        [29.2, _sound.bind("step_gravel", lever + Vector3(0.6, -0.9, -0.8), -4.0)],
        [29.75, _sound.bind("step_gravel", lever + Vector3(1.2, -0.9, -1.4), -7.0)],
    ]


## El último cuadro, sin escena: al volver a la sala.
func show_end(live_cast: Node3D) -> void:
    cast = live_cast
    _write()
    cast.call("show_bodies", acting, length)
    _stage(length)
    get_parent().get_node("Spray").call("splash", -1.0)
    cast.call("head_shadow", true)


func _sound(sound: String, at: Vector3, db: float) -> void:
    Sfx.play(sound, to_global(at), db, 0.02)


func _hit(sound: String, at: Vector3, db: float, strength: float) -> void:
    _sound(sound, at, db)
    jolt(strength)
    Sfx.vibrate(int(strength * 220.0))


## Una sola vibración del celular: nadie contesta.
func _phone() -> void:
    Sfx.play("phone_buzz", null, -13.0, 0.0)
    Sfx.vibrate(350)


func _soft_face(close: bool) -> void:
    (get_parent().get_node("Lamp/Cone") as SpotLight3D).shadow_enabled = not close


func _stage(t: float) -> void:
    var roll := pow(clampf((t - ROLL) / (HIT - ROLL), 0.0, 1.0), 2.4)
    var swing := 0.03 * sin(t * 1.1)
    if t >= HIT:   # rebota y queda a un palmo de la viga
        swing = 0.42 * exp(-(t - HIT) * 0.16) * sin((t - HIT) * 2.5 + 0.9)
        roll -= 0.105 * (1.0 - exp(-maxf(t - HIT - 0.06, 0.0) * 2.6))
    var blood := clampf((t - HIT) / 9.0, 0.0, 1.0)
    get_parent().call("set_stage", roll, swing, blood, smoothstep(PULL, PULL + 0.64, t), smoothstep(3.37, 3.55, t) * (1.0 - smoothstep(4.2, 4.35, t)), smoothstep(OPEN, OPEN + 0.32, t))
    if t > FALL:   # la sangre se queda en la ropa cuando cae
        cast.call("soak", 1.32, Vector3(2.4, 0.0, 0.88), FALL)
    get_parent().get_node("Spray").call("splash", t - HIT)
    cast.call("split", t >= HIT)
    cast.call("head_shadow", t < 7.1 or t > 24.6)
    cast.call("stain", t >= HIT + 0.1)
