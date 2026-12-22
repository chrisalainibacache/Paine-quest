extends "res://levels/kit/live/live_scene.gd"
## «El tope» (24 s): el vagón se suelta y aprieta al teniente contra el tope. El golpe no se ve: se oye.

const WARM := Color(1.0, 0.86, 0.7)
const COLD := Color(0.58, 0.7, 1.0)
const HIT := 6.9
const ROLL := 3.45


func _write() -> void:
    length = 24.4
    acting = {&"salinas": &"salinas_tope", &"isabella": &"isabella_tope", &"objetos": &"objetos_tope"}
    var face_key := [Vector3(1.0, 1.72, 0.55), WARM, 0.85]
    var face_rim := [Vector3(2.62, 2.25, 0.2), COLD, 0.78]
    shots = [
        {"at": 0.0, "pos": Vector3(-0.35, 1.9, -0.95), "to_pos": Vector3(-0.2, 1.85, -0.85), "look": Vector3(2.35, 1.25, 1.2), "fov": 40.0, "key": [Vector3(1.4, 2.1, -0.1), WARM, 0.6]},
        {"at": 3.0, "pos": Vector3(4.75, 0.34, -0.5), "to_pos": Vector3(4.5, 0.36, -0.45), "look": Vector3(5.55, 0.42, 0.8), "to_look": Vector3(5.1, 0.45, 0.8), "fov": 44.0,
            "key": [Vector3(4.4, 1.2, -0.7), WARM, 0.5], "rim": [Vector3(6.6, 0.9, -0.4), COLD, 0.96], "shake": 0.8},
        {"at": 5.0, "pos": Vector3(1.95, 1.46, 0.68), "to_pos": Vector3(1.75, 1.48, 0.76), "look": Vector3(0.05, 0.03, 0.0), "follow": &"isabella", "fov": 30.0, "to_fov": 27.0, "shake": 1.6,
            "key": [Vector3(1.8, 1.9, 0.5), WARM, 0.9], "rim": [Vector3(0.1, 2.1, 0.7), COLD, 0.72]},
        {"at": HIT, "pos": Vector3(1.0, 1.75, -0.1), "look": Vector3(2.3, 3.05, 1.2), "fov": 46.0, "shake": 0.7},
        {"at": 9.0, "pos": Vector3(0.92, 1.55, 0.42), "to_pos": Vector3(1.10, 1.50, 0.56), "look": Vector3(2.38, 1.17, 1.2), "to_look": Vector3(2.34, 1.20, 1.2), "fov": 52.0, "key": [Vector3(0.9, 1.7, 0.5), WARM, 0.75], "rim": face_rim},
        {"at": 14.0, "pos": Vector3(2.0, 1.3, 0.75), "to_pos": Vector3(1.92, 1.34, 0.8), "look": Vector3(0.05, 0.03, 0.0), "follow": &"isabella", "fov": 30.0,
            "key": [Vector3(1.8, 1.8, 0.5), WARM, 0.8], "rim": [Vector3(0.1, 2.1, 0.7), COLD, 0.72]},
        {"at": 17.0, "pos": Vector3(1.2, 1.3, 0.9), "to_pos": Vector3(1.4, 1.27, 0.95), "look": Vector3(-0.04, 0.03, 0.0), "follow": &"salinas", "fov": 30.0, "to_fov": 26.0, "key": face_key, "rim": face_rim},
        {"at": 21.0, "pos": Vector3(0.05, 1.12, 0.10), "to_pos": Vector3(0.12, 1.02, 0.14), "look": Vector3(2.25, 0.90, 1.16), "to_look": Vector3(2.15, 0.70, 1.14), "fov": 44.0,
            "key": [Vector3(0.9, 1.4, 0.3), WARM, 0.55], "rim": face_rim},
    ]
    lines = [
        {"at": 0.2, "until": 2.95, "text": "Salinas: Váyase por arriba. Y no baje en…"},
        {"at": 4.3, "until": 5.7, "text": "Isabella: «¡Salinas!»"},
        {"at": 10.3, "until": 13.2, "text": "Salinas: No me pasó nada, ¿cierto?"},
        {"at": 14.8, "until": 16.8, "text": "Isabella: «No. Nada.»"},
        {"at": 17.5, "until": 20.4, "text": "Salinas: Entonces ayúdeme a salir."},
    ]
    var wheel := Vector3(5.6, 0.5, 0.8)
    var beam := Vector3(2.3, 0.9, 1.2)
    cues = [
        [0.0, func() -> void: AudioDirector.hush(length + 6.0)],
        [2.55, _hit.bind("wagon_bump", Vector3(9.0, 1.0, 1.2), 2.0, 0.55)],
        [3.28, _hit.bind("wagon_bump", Vector3(7.0, 1.0, 1.2), 6.0, 0.9)],
        [3.34, _sound.bind("impact_wood", wheel, 2.0)],
        [ROLL, _sound.bind("wagon_roll", Vector3(5.0, 0.6, 1.2), 5.0)],
        [HIT - 0.02, _hit.bind("wagon_crash", beam, 8.0, 1.0)],
        [7.5, _sound.bind("lamp_creak", Vector3(2.3, 3.4, 1.2), -2.0)],
        [8.2, _phone],
        [9.5, _sound.bind("breath_low", beam, -6.0)],
        [12.9, _sound.bind("drip", beam, -2.0)],
        [14.3, _sound.bind("drip", beam, -4.0)],
        [16.2, _sound.bind("drip", beam, -4.0)],
        [20.6, _sound.bind("breath_low", beam, -8.0)],
        [21.9, _sound.bind("drip", beam, 0.0)],
        [22.2, _sound.bind("page", beam, -8.0)],
        [22.8, _sound.bind("drip", beam, 0.0)],
        [23.6, _sound.bind("drip", beam, 0.0)],
    ]


func _sound(sound: String, at: Vector3, db: float) -> void:
    Sfx.play(sound, to_global(at), db, 0.02)


func _hit(sound: String, at: Vector3, db: float, strength: float) -> void:
    _sound(sound, at, db)
    jolt(strength)
    Input.vibrate_handheld(int(strength * 220.0))


## Una sola vibración del celular: nadie contesta.
func _phone() -> void:
    Sfx.play("phone_buzz", null, -4.0, 0.0)
    Input.vibrate_handheld(350)


func _soft_face(close: bool) -> void:
    (get_parent().get_node("Lamp/Cone") as SpotLight3D).shadow_enabled = not close


func _stage(t: float) -> void:
    var roll := clampf((t - ROLL) / (HIT - ROLL), 0.0, 1.0)
    var swing := 0.03 * sin(t * 1.1)
    if t >= HIT:
        swing = 0.42 * exp(-(t - HIT) * 0.16) * sin((t - HIT) * 2.5 + 0.9)
    get_parent().call("set_stage", roll * roll * (0.55 + 0.45 * roll), swing, clampf((t - HIT - 1.8) / 11.0, 0.0, 1.0), 0.0 if t > 3.3 else 1.0, t - 3.3)
