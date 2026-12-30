extends "res://tests/test_case.gd"
## Escena en vivo del teniente Salinas («La lista» y «El tope») en el galpón de carga: parte sola al acercarse, bloquea y restaura todo,
## no se salta, sigue sola si nadie toma la hoja, y los cuerpos no patinan ni saltan.
## Uso: godot --headless --path . -s res://tests/live_scene_test.gd

const ROOM := "res://levels/tracks/galpon_carga.tscn"
const GALPON := "res://levels/tracks/convoy_side.tscn"

var _flow: Node3D
var _player: Player


func _run() -> void:
    await _start_game("user://live_scene_test.json")
    LiveCue.enabled = true
    await _load_room()
    _script_rules()
    _bodies()
    _her_face()
    await _trigger()
    await _touch()
    await _finish_lista()
    await _finish_tope()
    await _abort()
    _finish()


func _load_room() -> void:
    SceneLoader.go_to(ROOM, "from_convoy")
    await _seconds(1.2)
    _flow = (main.get("room") as Node).get_node("SalinasFlow")
    _player = get_first_node_in_group("player") as Player


## Textos: 70 caracteres como máximo, sin «carabinero», con tiempo para leer y dentro de la escena.
func _script_rules() -> void:
    for scene_name: String in ["Lista", "Tope"]:
        var scene := _flow.get_node(scene_name)
        scene.call("_write")
        var length := float(scene.get("length"))
        _check(length >= 18.0 and length <= 31.0, "%s: dura entre 18 y 31 s (%.1f)" % [scene_name, length])
        var last := 0.0
        for line: Dictionary in scene.get("lines"):
            var text: String = line["text"]
            var time := float(line["until"]) - float(line["at"])
            _check(text.length() <= 70 and not text.to_lower().contains("carabinero"), "%s: «%s» cabe y habla de la milicia" % [scene_name, text])
            _check(float(line["at"]) >= last and float(line["until"]) <= length and time >= 1.4, "%s: «%s» se alcanza a leer (%.1f s)" % [scene_name, text, time])
            _check(Dialogue.SPEAKERS.has(Dialogue.speaker_of(text)), "%s: el que habla tiene su color" % scene_name)
            last = float(line["until"])
        last = -1.0
        for cue: Array in scene.get("cues"):
            _check(float(cue[0]) >= last and float(cue[0]) < length, "%s: los sonidos van en orden (%.2f)" % [scene_name, float(cue[0])])
            last = float(cue[0])
        var music: Array = scene.get("tracks")
        _check(not music.is_empty() and music.all(func(track: Array) -> bool: return ResourceLoader.exists(track[0]) and (load(track[0]) as AudioStream).get_length() >= float(track[3]) + float(track[4][-1][0]) - 0.1), "%s: tiene música, y alcanza" % scene_name)
        scene.set("shots", [] as Array[Dictionary])   # para que play() la escriba de nuevo


## Los pies quedan clavados mientras se ve el plano y ningún hueso pega un salto dentro de un plano.
func _bodies() -> void:
    var cast := _flow.get_node("Cast")
    var skeletons: Dictionary = cast.get("_skeletons")
    for scene_name: String in ["lista", "tope"]:
        for who: StringName in [&"salinas", &"isabella"]:
            var skeleton: Skeleton3D = skeletons[who]
            var feet := ["Bip01 L Foot", "Bip01 R Foot"] if who == &"salinas" else ["LeftFoot", "RightFoot"]
            _act(cast, who, StringName("%s_%s" % [who, scene_name]))
            var before: Array[Vector3] = []
            var floor_y: Array[float] = []
            var slide := 0.0
            for i in 840:
                var t := i / 30.0
                if scene_name == "tope" and who == &"salinas" and t > 9.2:
                    break   # el vagón lo parte: las piernas pasan a ser otro cuerpo
                if scene_name == "lista" and who == &"salinas" and t > 13.0 and t < 18.0:
                    continue   # plano de cara: carga el peso al otro lado con un paso que no se ve
                cast.call("pose", t)
                for k in 2:
                    var at := skeleton.get_bone_global_pose(skeleton.find_bone(feet[k])).origin
                    if before.size() <= k:
                        before.append(at)
                        floor_y.append(at.y)
                    elif at.y < floor_y[k] + 0.006 and before[k].y < floor_y[k] + 0.006:   # apoyado; en «El tope» los dos dan pasos y el pie que viaja va levantado
                        slide = maxf(slide, before[k].distance_to(at))
                    before[k] = at if scene_name == "tope" else before[k]
            _check(slide < 0.03, "%s, %s: los pies no patinan (%.3f m)" % [scene_name, who, slide])
    cast.call("rest", &"salinas_lista", &"objetos_lista", 0.0)


func _trigger() -> void:
    await _seconds(0.3)
    _check(int(_flow.get("step")) == 0, "lejos del teniente no pasa nada")
    _player.global_position = Vector3(-0.2, 0.05, 0.6)
    await _seconds(0.3)
    _check(int(_flow.get("step")) == 1 and bool(_flow.get_node("Lista").get("running")), "a 3 m parte «La lista»")
    var hud := get_first_node_in_group("hud") as CanvasLayer
    _check(_player.controls_locked and not hud.visible and not _player.model.visible and Dialogue.is_open(), "la escena bloquea controles, HUD y diálogo")
    _check((_flow.get_node("Cast/Isabella") as Node3D).visible, "Isabella actúa con su propio cuerpo")
    _check(root.get_camera_3d() == _flow.get_node("Lista").get("_camera"), "la cámara es la de la escena")


func _touch() -> void:
    var scene := _flow.get_node("Lista")
    var tap := InputEventMouseButton.new()
    tap.pressed = true
    scene.set("clock", 0.8)
    await _frames(3)
    scene.call("_on_touch", tap)
    _check(float(scene.get("clock")) < 2.0, "un toque apurado no adelanta la línea")
    scene.set("clock", 2.0)
    await _frames(3)
    scene.call("_on_touch", tap)
    _check(absf(float(scene.get("clock")) - 3.9) < 0.01 and bool(scene.get("running")), "tras 1 s el toque pasa a lo que sigue, sin saltarse la escena")


func _finish_lista() -> void:
    _flow.get_node("Lista").set("clock", 23.4)
    await _seconds(0.7)
    _check(int(_flow.get("step")) == 2 and not _player.controls_locked and _player.model.visible, "termina «La lista» y vuelve el control")
    _check(bool(_flow.get_node("TakeSheet").call("can_interact")), "se puede TOMAR LA HOJA")
    _check(not (_flow.get_node("Cast/Isabella") as Node3D).visible, "no quedan dos Isabellas")
    _player.interaction.use(_flow.get_node("TakeSheet"))   # con el botón, como en el teléfono: la acción tiene los controles tomados cuando parte la escena (dev-49)
    await _seconds(0.3)
    _check(int(_flow.get("step")) == 3 and _player.controls_locked, "al TOMAR LA HOJA sigue «El tope»")


func _finish_tope() -> void:
    var scene := _flow.get_node("Tope")
    var wagon := _flow.get_node("Wagon") as Node3D
    _check(absf(wagon.position.x - 6.82) < 0.01, "el vagón parte sujeto por la traba")
    scene.set("clock", 29.7)
    await _seconds(0.7)
    _check(int(_flow.get("step")) == 4 and GameState.has_flag("salinas:muerto"), "termina «El tope» y queda anotado")
    var casting: Array = (main.get("room") as Node).find_children("*", "Light3D", true, false).filter(func(light: Light3D) -> bool: return light.shadow_enabled and light.is_visible_in_tree())
    _check(casting.size() <= 1, "cuando entra Skull queda a lo más una luz con sombra: cada una redibuja el galpón (%d)" % casting.size())
    _check(absf(wagon.position.x - 2.882) < 0.01, "el vagón rebota y deja el cuerpo a la vista")
    _check(not _player.controls_locked and _player.model.visible and not Dialogue.is_open(), "vuelve el control después de «El tope»")
    var cast := _flow.get_node("Cast")
    _check(not (cast.get_node("Salinas") as Node3D).visible and (cast.get_node("Torso") as Node3D).visible and (cast.get_node("Piernas") as Node3D).visible, "el cuerpo se queda, partido en dos")
    _check(not bool(_flow.get_node("TakeSheet").call("can_interact")), "la hoja ya no se ofrece")


## Cambiar de sala a mitad de la escena restaura todo.
func _abort() -> void:
    SceneLoader.go_to(GALPON, "from_shed")
    await _seconds(1.2)
    await _load_room()
    _flow.call("start_lista", _player)
    await _seconds(0.3)
    _flow.get_node("Lista").set("clock", 23.4)
    await _seconds(0.7)
    _flow.set("_wait", 7.9)
    await _seconds(0.4)
    _check(int(_flow.get("step")) == 3, "si nadie toma la hoja, la historia sigue sola")
    SceneLoader.go_to(GALPON, "from_shed")
    await _seconds(1.4)
    var hud := get_first_node_in_group("hud") as CanvasLayer
    _check(not _player.controls_locked and hud.visible and _player.model.visible and not Dialogue.is_open() and not _player.cinematic_immune,
        "cortar la escena a la mitad deja todo como estaba")


## Isabella habla con la boca y pone cara de miedo: las formas de su cara se mueven con la escena.
func _her_face() -> void:
    var cast := _flow.get_node("Cast")
    var face := cast.find_child("Isabella", false, false).find_children("Cara", "MeshInstance3D", true, false)[0] as MeshInstance3D
    _act(cast, &"isabella", &"isabella_tope")
    var jaw := face.find_blend_shape_by_name("AK_25_JawOpen")
    var wide := face.find_blend_shape_by_name("AK_21_EyeWideLeft")
    cast.call("pose", 1.0)
    var calm := face.get_blend_shape_value(jaw)
    cast.call("pose", 6.9)
    _check(face.get_blend_shape_value(jaw) > calm + 0.2 and face.get_blend_shape_value(wide) > 0.6, "Isabella grita con la boca y con los ojos")


func _act(cast: Node, who: StringName, clip: StringName) -> void:
    cast.set("_playing", {who: clip})
    var actor := (cast.get("_players") as Dictionary)[who] as AnimationPlayer
    actor.play(clip)
    actor.pause()
