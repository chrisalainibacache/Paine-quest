extends "res://levels/kit/live/live_scene.gd"
## «La lista» (23,5 s): el teniente Salinas cuenta gente en el galpón y borra a Isabella de su lista. Actuación: tools/cinematics/galpon_salinas_anim.py.

const WARM := Color(1.0, 0.86, 0.7)
const COLD := Color(0.58, 0.7, 1.0)


func _write() -> void:
    length = 23.6
    acting = {&"salinas": &"salinas_lista", &"isabella": &"isabella_lista", &"objetos": &"objetos_lista"}
    shots = [
        {"at": 0.0, "pos": Vector3(-1.5, 3.0, -0.55), "to_pos": Vector3(-1.1, 2.75, -0.45), "look": Vector3(2.35, 1.05, 1.25), "fov": 40.0,
            "key": [Vector3(0.6, 2.6, -0.4), WARM, 0.35]},
        {"at": 4.0, "pos": Vector3(1.32, 1.36, 0.78), "to_pos": Vector3(1.38, 1.37, 0.82), "look": Vector3(-0.05, 0.07, 0.02), "follow": &"salinas", "fov": 31.0,
            "key": [Vector3(1.0, 1.75, 0.35), WARM, 0.8], "rim": [Vector3(3.2, 2.1, 0.5), COLD, 0.84]},
        {"at": 7.0, "pos": Vector3(1.78, 1.45, 0.24), "to_pos": Vector3(1.74, 1.46, 0.30), "look": Vector3(0.05, 0.03, 0.0), "follow": &"isabella", "fov": 30.0,
            "key": [Vector3(1.9, 1.9, 0.5), WARM, 0.9], "rim": [Vector3(0.1, 2.1, 0.7), COLD, 0.72]},
        {"at": 10.0, "pos": Vector3(1.2, 1.42, 0.98), "to_pos": Vector3(1.42, 1.43, 1.02), "look": Vector3(-0.03, 0.05, 0.0), "follow": &"salinas", "fov": 30.0, "to_fov": 25.0,
            "key": [Vector3(1.1, 1.8, 0.45), WARM, 0.8], "rim": [Vector3(3.3, 2.0, 0.4), COLD, 0.90]},
        {"at": 18.0, "pos": Vector3(1.66, 1.62, 0.66), "to_pos": Vector3(1.72, 1.57, 0.70), "look": Vector3(2.26, 1.10, 1.2), "fov": 36.0,
            "key": [Vector3(1.6, 1.95, 0.6), WARM, 0.8], "rim": [Vector3(3.0, 1.6, 0.3), COLD, 0.48]},
        {"at": 20.7, "pos": Vector3(1.5, 1.52, -1.15), "to_pos": Vector3(1.55, 1.5, -0.95), "look": Vector3(1.66, 1.2, 1.3), "fov": 41.0,
            "key": [Vector3(1.5, 2.1, -0.2), WARM, 0.7], "rim": [Vector3(3.2, 2.0, 1.8), COLD, 0.72]},
    ]
    lines = [
        {"at": 0.6, "until": 3.9, "text": "Salinas: Doscientos once. Me falta uno."},
        {"at": 4.6, "until": 7.0, "text": "Salinas: Rojas habló con usted. Se le nota." if GameState.has_flag("talked:rojas") else "Salinas: Usted viene del tren volcado."},
        {"at": 7.7, "until": 9.9, "text": "Isabella: «¿Para qué anotó mi nombre?»"},
        {"at": 10.2, "until": 13.9, "text": "Salinas: Al que viene de Paine no lo sacan. Lo cuentan."},
        {"at": 14.4, "until": 17.8, "text": "Salinas: Yo los llevaba caminando. Creí que era lo mejor."},
        {"at": 21.2, "until": 23.5, "text": "Salinas: Usted no pasó por aquí."},
    ]
    # Música: el tema del teniente («Lightless Dawn») hasta que arranca la hoja; después queda otra cosa.
    tracks = [
        ["res://assets/audio/music/explore_day.ogg", "Music", 0.0, 52.0, [[0.0, -60.0], [2.0, 0.0], [17.8, 0.0], [19.0, -60.0]]],
        ["res://assets/audio/music/title.ogg", "Music", 1.0, 40.0, [[20.0, -60.0], [21.5, 0.0], [23.6, 0.0]]],
    ]
    var paper := Vector3(2.25, 1.10, 1.25)
    cues = [
        [0.0, func() -> void: AudioDirector.hush(length + 4.0)],
        [0.0, _wind],
        [0.05, _sound.bind("pencil", paper, 2.0)],
        [1.7, _sound.bind("pencil", paper, 1.0)],
        [3.2, _sound.bind("pencil", paper, 0.0)],
        [12.2, _sound.bind("lamp_creak", Vector3(2.3, 3.4, 1.2), -12.0)],
        [17.45, _sound.bind("click", paper, -12.0)],
        [19.02, _sound.bind("paper_tear", paper, 4.0)],
        [21.0, _sound.bind("page", paper, -10.0)],
    ]


func _sound(sound: String, at: Vector3, db: float) -> void:
    Sfx.play(sound, to_global(at), db, 0.02)


func _wind() -> void:
    Sfx.play("shed_wind", null, -9.0, 0.0)


func _soft_face(close: bool) -> void:
    (get_parent().get_node("Lamp/Cone") as SpotLight3D).shadow_enabled = not close


func _stage(t: float) -> void:
    get_parent().call("set_stage", 0.0, 0.025 * sin(t * 1.1), 0.0)
