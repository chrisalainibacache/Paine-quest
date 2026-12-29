extends Node3D
## Elenco de una escena hecha de planos (live_reel.gd). Arma personas, objetos y luces con lo que dice escena.json, solo mientras dura la
## escena, y los pone en el cuadro que pide el reloj. Cada plano trae su propia actuación: el corte de cámara esconde el cambio.
## Isabella actúa con copias de su propio modelo; la del juego queda oculta. Los objetos se construyen aquí (live_prop.gd).

const PROP := preload("res://levels/kit/live/live_prop.gd")
const BEAST := preload("res://levels/kit/live/live_beast.gd")
const WOUND := preload("res://shaders/blood_spot.gdshader")
const HANDS := "res://assets/characters/%s/manos/"
const HEADS := ["Bip01 Head", "Head"]
const SCENE_LAYER := 2   # capa de dibujo 2: luces que solo tocan a los personajes

var folder := ""
var data: Dictionary = {}
var _people: Dictionary = {}     # nombre -> {node, player, skeleton}
var _props: Dictionary = {}
var _object_player: AnimationPlayer
var _lights: Array[Light3D] = []
var _light_data: Array = []
var _beast: Node3D   # Skull (live_beast.gd)
var _infected: Infected
var _infected_player: AnimationPlayer
var _shot: Dictionary = {}
var _player: Player
var _leo: Node3D
var _leo_was_visible := true
var _leo_home := Transform3D.IDENTITY
var _leo_turn := 0.0
var _room: Node3D
var _quiet := {}      # cuerpos de la sala y Leo en pausa -> cómo procesaban
var _dimmed := {}     # luz de la sala -> energía propia
var _unshaded := []   # luces de la sala que hacían sombra
var _hidden: Array[Node3D] = []
var _glints: Array[GeometryInstance3D] = []
var _unseen := {}     # malla que en este plano solo hace sombra -> cómo la hacía


func begin(player: Player, _acting: Dictionary) -> void:
    _player = player
    _room = _find_room()
    for who: String in data["people"]:
        _add_person(who, data["people"][who])
    for id: String in data["props"]:
        var node := PROP.build(data["props"][id], folder)
        node.name = id
        add_child(node)
        _props[id] = node
    _object_player = AnimationPlayer.new()
    add_child(_object_player)
    _object_player.root_node = _object_player.get_path_to(self)
    _object_player.add_animation_library(&"", AnimationLibrary.new())
    if data.has("bestia"):
        _beast = BEAST.new()
        add_child(_beast)
        _beast.call("build", data["bestia"], 1 | SCENE_LAYER)
    if data.has("infected"):
        _add_infected(data["infected"])
    for shot: Dictionary in data["shots"]:
        for who: String in shot["people"]:
            _learn(_people[who]["player"], shot["people"][who])
        if shot.has("objects"):
            _learn(_object_player, shot["objects"])
    player.model.visible = false
    _leo = get_tree().get_first_node_in_group("leo") as Node3D
    if _leo != null:
        _leo_was_visible = _leo.visible
        _leo.visible = false
        _quiet[_leo] = _leo.process_mode
        _leo_home = _leo.global_transform
        _leo_turn = (_leo.get("model") as Node3D).rotation.y
        _leo.process_mode = Node.PROCESS_MODE_DISABLED   # ni maúlla
        for player_: AnimationPlayer in _leo.find_children("*", "AnimationPlayer", true, false):
            player_.process_mode = Node.PROCESS_MODE_ALWAYS   # pero sigue moviendo la cola donde un plano lo muestra
    for light: Light3D in _room.find_children("*", "Light3D", true, false):
        if not is_ancestor_of(light):
            _dimmed[light] = [light.light_energy, light.is_processing()]
            light.set_process(false)   # el parpadeo de la ampolleta mandaría sobre la luz del plano
    for path: String in data.get("hide", []):
        var node := _room.get_node_or_null(path) as Node3D
        if node != null and node.visible:
            node.visible = false
            _hidden.append(node)
    for body: Infected in _room.find_children("*", "Infected", true, false):   # los de la sala no se meten en el cuadro
        if body != _infected:
            _quiet[body] = body.process_mode
            body.process_mode = Node.PROCESS_MODE_DISABLED   # ni se quejan mientras tanto
            if body.visible:
                body.visible = false
                _hidden.append(body)
    for thing: Node in _room.find_children("*", "Interactable", true, false):   # ni el destello de las cosas por recoger
        var glint := thing.get("_glint") as GeometryInstance3D
        if glint != null:
            glint.layers = 0
            _glints.append(glint)


func _find_room() -> Node3D:
    var node := get_parent()
    while node != null and not (node is Room):
        node = node.get_parent()
    return node as Node3D


func _learn(player: AnimationPlayer, clip: String) -> void:
    var library := player.get_animation_library(&"")
    if not library.has_animation(clip):
        library.add_animation(clip, load(folder.path_join(clip + ".res")))


func _add_person(who: String, spec: Dictionary) -> void:
    var model := (load(spec["model"]) as PackedScene).instantiate() as Node3D
    model.name = who
    add_child(model)
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    skeleton.motion_scale = 1.0   # las posiciones ya vienen en metros de la sala
    if spec.get("close_up", false):
        IsabellaLook.close_up(model)
    if spec.get("mochila_blanda", false):   # la que sigue la espalda al agacharse, la misma del juego
        (model.find_child("Mochila", true, false) as MeshInstance3D).mesh = load("res://assets/characters/isabella/mochila_juego.res")
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        mesh.extra_cull_margin = 30.0   # el cuerpo se mueve lejos del origen del modelo
        mesh.layers = 1 | SCENE_LAYER
        mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
        if String(mesh.name) in spec.get("without", []):
            mesh.visible = false
        for i in mesh.mesh.get_surface_count():
            var material := mesh.get_active_material(i) as BaseMaterial3D
            if material != null and spec.get("skins", {}).has(material.resource_name):
                material = material.duplicate()
                material.albedo_texture = load(folder.path_join(spec["skins"][material.resource_name]))
                mesh.set_surface_override_material(i, material)
    if spec.has("hands"):
        _fine_hands(model, spec["hands"])
    if spec.has("dedos"):
        _shorten_fingers(model, float(spec["dedos"]))
    var player := AnimationPlayer.new()
    model.add_child(player)
    player.root_node = player.get_path_to(skeleton)
    player.add_animation_library(&"", AnimationLibrary.new())
    model.visible = false
    _people[who] = {"node": model, "player": player, "skeleton": skeleton}


## Dedos más cortos, menos el pulgar: cada falange se acorta a lo largo de su hueso, malla y esqueleto por igual (reel.py, dedos_cortos).
func _shorten_fingers(model: Node3D, amount: float) -> void:
    var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var squash := {}
    for side: String in ["Left", "Right"]:
        for finger: int in 4:
            var stem: String = side + String(["Index", "Middle", "Ring", "Little"][finger])
            var chain: Array[int] = [skeleton.find_bone(stem + "Proximal"), skeleton.find_bone(stem + "Intermediate"),
                skeleton.find_bone("Bip01 %s Finger%d2" % [side[0], finger + 1])]
            for k in 3:
                var along := skeleton.get_bone_rest(chain[k + 1]).origin.normalized() if k < 2 else Vector3.RIGHT   # la última falange apunta a su X
                squash[skeleton.get_bone_name(chain[k])] = _along(along, amount)
            for k: int in [1, 2]:
                var rest := skeleton.get_bone_rest(chain[k])
                rest.origin *= amount
                skeleton.set_bone_rest(chain[k], rest)
                skeleton.set_bone_pose_position(chain[k], rest.origin)
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if mesh.skin == null:
            continue
        var skin := mesh.skin.duplicate() as Skin
        for i in skin.get_bind_count():
            var bone := String(skin.get_bind_name(i)) if skin.get_bind_name(i) != &"" else skeleton.get_bone_name(skin.get_bind_bone(i))
            if squash.has(bone):
                skin.set_bind_pose(i, squash[bone] * skin.get_bind_pose(i))
        mesh.skin = skin


## Achica `amount` veces en la dirección `axis`; lo demás queda igual.
func _along(axis: Vector3, amount: float) -> Transform3D:
    var k := amount - 1.0
    return Transform3D(Basis(Vector3.RIGHT + axis * axis.x * k, Vector3.UP + axis * axis.y * k, Vector3.BACK + axis * axis.z * k), Vector3.ZERO)


## La mochila es rígida y va colgada del pecho: agachada se le despega de la espalda. Aquí se acomoda para el plano:
## [metros hacia la espalda, metros hacia abajo, grados que se inclina abajo].
func _settle_pack(model: Node3D, fit: Array) -> void:
    var pack := model.find_child("Mochila", true, false) as MeshInstance3D
    if pack == null:
        return
    if not pack.has_meta("skin"):
        pack.set_meta("skin", pack.skin)
    var skin := (pack.get_meta("skin") as Skin).duplicate() as Skin
    var top := Vector3(0.0, 1.39, -0.18)
    var turn := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-float(fit[2]))), Vector3.ZERO)
    var settle := Transform3D(Basis.IDENTITY, top + Vector3(0.0, -float(fit[1]), float(fit[0]))) * turn * Transform3D(Basis.IDENTITY, -top)
    for i in skin.get_bind_count():
        skin.set_bind_pose(i, skin.get_bind_pose(i) * settle)
    pack.skin = skin


## Manos con más forma, solo para las tomas de cerca (tools/cinematics/bake_hands.gd): [personaje, variante].
func _fine_hands(model: Node3D, spec: Array) -> void:
    var path: String = (HANDS % spec[0]) + String(spec[1])
    var mesh := model.find_children("SalinasBody" if spec[0] == "salinas" else "Ropa", "MeshInstance3D", true, false)[0] as MeshInstance3D
    var materials: Array[Material] = []
    for i in mesh.mesh.get_surface_count():
        materials.append(mesh.get_active_material(i))
    mesh.mesh = load(path + "_malla.res")
    mesh.skin = load(path + "_piel.res")
    for i in mesh.mesh.get_surface_count():
        var fine := mesh.mesh.surface_get_material(i) != null and "manos" in mesh.mesh.surface_get_material(i).resource_name
        mesh.set_surface_override_material(i, load((HANDS % spec[0]) + "piel_manos.tres") if fine else materials[mini(i, materials.size() - 1)])


func _add_infected(spec: Dictionary) -> void:
    _infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    _infected.name = "Infectado"
    _infected.data = load("res://data/enemies/%s.tres" % spec["kind"])
    add_child(_infected)
    _infected.remove_from_group("enemies")
    _infected.process_mode = Node.PROCESS_MODE_DISABLED
    _infected.collision_layer = 0
    _infected.collision_mask = 0
    for modifier: SkeletonModifier3D in _infected.find_children("*", "SkeletonModifier3D", true, false):
        modifier.active = false
    for visual: VisualInstance3D in _infected.find_children("*", "VisualInstance3D", true, false):
        visual.layers = 1 | SCENE_LAYER
    _infected.model.rotation = Vector3.ZERO
    _infected_player = _infected.get("_anim")
    _infected.visible = false


## Prepara un plano: quién sale, con qué actuación, qué objetos y qué luces.
func stage(shot: Dictionary) -> void:
    _shot = shot
    for who: String in _people:
        var on: bool = (shot["people"] as Dictionary).has(who)
        (_people[who]["node"] as Node3D).visible = on
        if on:
            var player: AnimationPlayer = _people[who]["player"]
            player.play(shot["people"][who])
            player.pause()
            _settle_pack(_people[who]["node"], shot.get("pack", [0.0, 0.0, 0.0]))
    for id: String in _props:
        (_props[id] as Node3D).visible = id in shot.get("show", [])
    if _leo != null:   # `leo`: [lugar, hacia dónde apunta en grados[, animación[, qué mira]]]
        _leo.visible = shot.has("leo")
        if shot.has("leo"):
            _leo.global_position = to_global(PROP.vector(shot["leo"][0]))
            _leo.global_rotation = Vector3(0.0, deg_to_rad(float(shot["leo"][1])), 0.0)
            (_leo.get("model") as Node3D).rotation = Vector3.ZERO   # quedaba girada hacia donde caminaba al empezar la escena
            var gaze: Variant = (shot["leo"] as Array)[3] if (shot["leo"] as Array).size() > 3 else null
            _leo.get("_body").set("has_look", gaze != null)
            if gaze != null:
                _leo.get("_body").set("look_at_world", to_global(PROP.vector(gaze)))
            if (shot["leo"] as Array).size() > 2 and shot["leo"][2] != "":
                for player_: AnimationPlayer in _leo.find_children("*", "AnimationPlayer", true, false):
                    if player_.has_animation(shot["leo"][2]):
                        player_.play(shot["leo"][2], 0.0)
                        player_.advance(0.0)
    if shot.has("objects"):
        _object_player.play(shot["objects"])
        _object_player.pause()
    if _beast != null:
        _beast.visible = shot.has("bestia")
    _only_shadow(shot.get("solo_sombra", []))
    if _infected != null:
        _infected.visible = shot.has("infected")
        if shot.has("infected"):
            _infected_player.play(shot["infected"]["clip"])
            _infected_player.pause()
    for light in _dimmed:
        if is_instance_valid(light):
            light.light_energy = _dimmed[light][0] * float(shot.get("room", 1.0)) * (float(shot.get("luna", 1.0)) if light is DirectionalLight3D else 1.0)   # `luna`: bajo techo no llega
    _unshade(false)
    for light in _lights:
        light.free()
    _lights.clear()
    _light_data = shot.get("lights", [])
    for spec: Dictionary in _light_data:
        _lights.append(_make_light(spec))


## `solo_sombra`: ["Skull", persona…] no salen en cuadro, pero su sombra sí (en la pared).
func _only_shadow(names: Array) -> void:
    for mesh: MeshInstance3D in _unseen:
        mesh.cast_shadow = _unseen[mesh]
    _unseen.clear()
    for id: String in names:
        var body: Node3D = _beast if id == "Skull" else _people[id]["node"]
        for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
            _unseen[mesh] = mesh.cast_shadow
            mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _make_light(spec: Dictionary) -> Light3D:
    var light: Light3D
    if spec.has("d"):
        var spot := SpotLight3D.new()
        spot.spot_range = spec.get("r", 10.0)
        spot.spot_angle = spec.get("ang", 25.0)
        spot.spot_angle_attenuation = 0.7
        light = spot
    else:
        var omni := OmniLight3D.new()
        omni.omni_range = spec.get("r", 5.0)
        omni.omni_attenuation = 1.2
        light = omni
    light.light_color = PROP.color(spec["c"])
    light.light_energy = spec["e"]
    light.light_specular = spec.get("esp", 0.25)
    light.shadow_enabled = spec.get("sombra", false)
    light.light_cull_mask = SCENE_LAYER if spec.get("solo", false) else 0xFFFFF
    var holder: Node3D = _props[spec["en"]] if spec.has("en") else self   # `en`: la luz va pegada a un objeto (la linterna, el teléfono)
    holder.add_child(light)
    light.position = PROP.vector(spec["p"])
    if spec.has("d"):
        var aim := PROP.vector(spec["d"]).normalized()
        light.basis = Basis.looking_at(aim, Vector3.UP if absf(aim.y) < 0.98 else Vector3.RIGHT)
    return light


## El plano en el segundo `t`, contado desde que empezó.
func pose(t: float) -> void:
    if _shot.is_empty():
        return
    if _shot.get("sin_sombra", false):
        _unshade(true)
    for who: String in _shot["people"]:
        var player: AnimationPlayer = _people[who]["player"]
        player.seek(minf(t, player.current_animation_length), true)
    if _shot.has("objects"):
        _object_player.seek(minf(t, _object_player.current_animation_length), true)
    if _shot.has("bestia"):
        _beast.call("pose", _shot["bestia"], t)
    if _shot.has("infected"):
        var spec: Dictionary = _shot["infected"]
        var since := t
        if spec.has("then") and t >= float(spec["then"]["at"]):   # cambia de movimiento a mitad del plano (el disparo)
            spec = spec["then"]
            since = t - float(spec["at"])
        if _infected_player.current_animation != spec["clip"]:
            _infected_player.play(spec["clip"])
            _infected_player.pause()
        var at := float(spec.get("from", 0.0)) + since * float(spec.get("speed", 1.0))
        var length := _infected_player.current_animation_length
        _infected_player.seek(fmod(at, length) if spec.get("loop", false) else minf(at, length - 0.01), true)
        if spec.has("brazos"):   # [segundo, segundo]: al caer, los brazos terminan apoyados en el suelo y no en el aire
            _rest_arms(smoothstep(float(spec["brazos"][0]), float(spec["brazos"][1]), since))
    for who: String in _shot.get("herida", {}):
        _bleed(who, _shot["herida"][who], t)
    for swap: Array in _shot.get("screens", []):   # [segundo, objeto, imagen]
        if t >= float(swap[0]):
            PROP.set_picture(_props[swap[1]], load(folder.path_join(swap[2])))
    for i in _lights.size():
        var spec: Dictionary = _light_data[i]
        if spec.has("curva"):   # [[segundo, energía]…]
            _lights[i].light_energy = _curve(spec["curva"], t)
    for id: String in _shot.get("polvo", {}):   # {objeto: segundo del golpe, contado desde el plano (puede ser negativo: ya venía)}
        _props[id].call("burst", t - float(_shot["polvo"][id]))
    for fade: Array in _shot.get("fades", []):   # [objeto, [[segundo, opacidad]…]]
        PROP.set_opacity(_props[fade[0]], _curve(fade[1], t))


## De cerca, el pelo mancha la cara con sombras duras: en los planos `sin_sombra` las luces de la sala no hacen sombra.
## Se mira en cada cuadro porque la sala las prende al dejar su fondo pintado.
func _unshade(on: bool) -> void:
    if on:
        for light in _dimmed:
            if is_instance_valid(light) and light.shadow_enabled:
                light.shadow_enabled = false
                _unshaded.append(light)
        return
    for light in _unshaded:
        if is_instance_valid(light):
            light.shadow_enabled = true
    _unshaded.clear()


func _rest_arms(weight: float) -> void:
    if weight <= 0.0:
        return
    var skeleton := _infected.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    var hips := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Hips")).origin
    for side: String in ["Left", "Right"]:
        for pair: Array in [["UpperArm", "LowerArm", 0.09], ["LowerArm", "Hand", 0.05]]:
            var bone := skeleton.find_bone(side + pair[0])
            var pose := skeleton.global_transform * skeleton.get_bone_global_pose(bone)
            var tip := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(side + pair[1]))).origin
            var reach := tip.distance_to(pose.origin)
            var flat := tip - pose.origin
            flat.y = 0.0
            var body := hips - pose.origin
            body.y = 0.0
            flat = (flat.normalized() + body.normalized() * 0.55).normalized()   # algo recogidos hacia el cuerpo
            var drop := clampf(_infected.global_position.y + float(pair[2]) - pose.origin.y, -reach * 0.95, reach * 0.95)
            var goal := flat * sqrt(reach * reach - drop * drop) + Vector3(0.0, drop, 0.0)
            var turn := Quaternion.IDENTITY.slerp(Quaternion((tip - pose.origin).normalized(), goal.normalized()), weight)
            var parent := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
            skeleton.set_bone_pose_rotation(bone, (parent.basis.get_rotation_quaternion().inverse() * turn * pose.basis.get_rotation_quaternion()).normalized())


func _curve(points: Array, t: float) -> float:
    var value := float(points[0][1])
    for i in range(1, points.size()):
        value = lerpf(value, float(points[i][1]), smoothstep(float(points[i - 1][0]), maxf(float(points[i][0]), float(points[i - 1][0]) + 0.001), t))
    return value


## Los cuerpos de quien habla que salen en el plano (de cerca, uno puede llevar otro nombre).
func skeletons_of(who: String) -> Array:
    var names := [who] + ({"salinas": ["escribe"]}.get(who, []) as Array)
    return names.filter(func(id: String) -> bool: return (_shot.get("people", {}) as Dictionary).has(id)).map(func(id: String) -> Skeleton3D: return _people[id]["skeleton"])


func head_of(who: StringName) -> Vector3:
    var skeleton: Skeleton3D = _people[String(who)]["skeleton"]
    for bone: String in HEADS:
        if skeleton.find_bone(bone) >= 0:
            return to_local(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin)
    return Vector3.ZERO


## Sangre que se abre en la ropa: [hueso, punto de la herida con el cuerpo en reposo, [[segundo, radio]…]].
func _bleed(who: String, wound: Array, t: float) -> void:
    var skeleton: Skeleton3D = _people[who]["skeleton"]
    var bone := skeleton.find_bone(wound[0])
    var at := skeleton.global_transform * skeleton.get_bone_global_pose(bone) * skeleton.get_bone_global_rest(bone).affine_inverse() * PROP.vector(wound[1])
    for mesh: MeshInstance3D in (_people[who]["node"] as Node3D).find_children("*", "MeshInstance3D", true, false):
        if mesh.material_overlay == null:
            var blood := ShaderMaterial.new()
            blood.shader = WOUND
            mesh.material_overlay = blood
        (mesh.material_overlay as ShaderMaterial).set_shader_parameter("wound", at)
        (mesh.material_overlay as ShaderMaterial).set_shader_parameter("radius", _curve(wound[2], t))


## Devuelve la sala como estaba y suelta todo lo de la escena.
func end() -> void:
    _unshade(false)
    for light in _dimmed:
        if is_instance_valid(light):
            light.light_energy = _dimmed[light][0]
            light.set_process(_dimmed[light][1])
    _dimmed.clear()
    for node in _hidden:
        if is_instance_valid(node):
            node.visible = true
    _hidden.clear()
    for body in _quiet:
        if is_instance_valid(body):
            body.process_mode = _quiet[body]
    _quiet.clear()
    for glint in _glints:
        if is_instance_valid(glint):
            glint.layers = 1
    _glints.clear()
    if is_instance_valid(_player):
        _player.model.visible = true
    if is_instance_valid(_leo):
        _leo.visible = _leo_was_visible
        _leo.global_transform = _leo_home
        (_leo.get("model") as Node3D).rotation.y = _leo_turn
        for player_: AnimationPlayer in _leo.find_children("*", "AnimationPlayer", true, false):
            player_.process_mode = Node.PROCESS_MODE_INHERIT
    for child in get_children():
        child.queue_free()
    _people.clear()
    _props.clear()
    _lights.clear()
    _light_data = []
    _shot = {}
    _beast = null
    _infected = null
    _infected_player = null
    _object_player = null
