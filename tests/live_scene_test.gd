extends "res://tests/test_case.gd"
## Escena en vivo del teniente Salinas («La lista» y «El tope») en su sala de prueba: parte sola al acercarse, bloquea y restaura todo,
## no se salta, sigue sola si nadie toma la hoja, y los cuerpos no patinan ni saltan.
## Uso: godot --headless --path . -s res://tests/live_scene_test.gd

const ROOM := "res://levels/test/galpon_salinas.tscn"
const GALPON := "res://levels/tracks/galpon_carga.tscn"

var _flow: Node3D
var _player: Player


func _run() -> void:
    await _start_game("user://live_scene_test.json")
    await _load_room()
    _script_rules()
    _bodies()
    await _trigger()
    await _touch()
    await _finish_lista()
    await _finish_tope()
    await _abort()
    _finish()


func _load_room() -> void:
    SceneLoader.go_to(ROOM, "start")
    await _seconds(1.2)
    _flow = (main.get("room") as Node).get_node("SalinasFlow")
    _player = get_first_node_in_group("player") as Player


## Textos: 70 caracteres como máximo, sin «carabinero», con tiempo para leer y dentro de la escena.
func _script_rules() -> void:
    for scene_name: String in ["Lista", "Tope"]:
        var scene := _flow.get_node(scene_name)
        scene.call("_write")
        var length := float(scene.get("length"))
        _check(length >= 18.0 and length <= 25.0, "%s: dura entre 18 y 25 s (%.1f)" % [scene_name, length])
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
        scene.set("shots", [] as Array[Dictionary])   # para que play() la escriba de nuevo


## Los pies quedan clavados mientras se ve el plano y ningún hueso pega un salto dentro de un plano.
func _bodies() -> void:
    var cast := _flow.get_node("Cast")
    var skeletons: Dictionary = cast.get("_skeletons")
    for scene_name: String in ["lista", "tope"]:
        for who: StringName in [&"salinas", &"isabella"]:
            var skeleton: Skeleton3D = skeletons[who]
            var feet := ["Bip01 L Foot", "Bip01 R Foot"] if who == &"salinas" else ["LeftFoot", "RightFoot"]
            cast.set("_playing", {who: StringName("%s_%s" % [who, scene_name])})
            var before: Array[Vector3] = []
            var slide := 0.0
            for i in 230:
                var t := i * 0.1
                cast.call("pose", t)
                for k in 2:
                    var at := skeleton.get_bone_global_pose(skeleton.find_bone(feet[k])).origin
                    if before.size() <= k:
                        before.append(at)
                    elif scene_name == "tope" and absf(t - 6.95) < 0.15:
                        before[k] = at   # el choque lo empuja, entre dos planos
                    slide = maxf(slide, before[k].distance_to(at))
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
    _flow.set("_wait", 7.9)
    await _seconds(0.4)
    _check(int(_flow.get("step")) == 3, "si nadie toma la hoja, la historia sigue sola")


func _finish_tope() -> void:
    var scene := _flow.get_node("Tope")
    var wagon := _flow.get_node("Wagon") as Node3D
    _check(absf(wagon.position.x - 4.62) < 0.01, "el vagón parte sujeto por la cuña")
    scene.set("clock", 24.2)
    await _seconds(0.7)
    _check(int(_flow.get("step")) == 4 and GameState.has_flag("salinas:muerto"), "termina «El tope» y queda anotado")
    _check(absf(wagon.position.x - 2.68) < 0.01, "el vagón queda contra el tope")
    _check(not _player.controls_locked and _player.model.visible and not Dialogue.is_open(), "vuelve el control después de «El tope»")
    _check((_flow.get_node("Cast/Salinas") as Node3D).visible, "el cuerpo se queda")
    _check(not bool(_flow.get_node("TakeSheet").call("can_interact")), "la hoja ya no se ofrece")


## Cambiar de sala a mitad de la escena restaura todo.
func _abort() -> void:
    SceneLoader.go_to(GALPON, "from_convoy")
    await _seconds(1.2)
    await _load_room()
    _flow.call("start_lista", _player)
    await _seconds(0.3)
    SceneLoader.go_to(GALPON, "from_convoy")
    await _seconds(1.4)
    var hud := get_first_node_in_group("hud") as CanvasLayer
    _check(not _player.controls_locked and hud.visible and _player.model.visible and not Dialogue.is_open() and not _player.cinematic_immune,
        "cortar la escena a la mitad deja todo como estaba")
