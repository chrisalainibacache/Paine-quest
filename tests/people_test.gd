extends "res://tests/test_case.gd"
## Gente de los capítulos 1 y 2 (segunda revisión, 23-12): qué sabe cada uno, cómo le responde Isabella y cómo se ve mientras conversa.
## Uso: godot --headless --path . -s res://tests/people_test.gd

const ST := "res://levels/station/"
const TR := "res://levels/tracks/"
const DIRECTOR := preload("res://levels/kit/encounter/encounter_director.gd")
const TEXT_RULES := preload("res://tests/bot/text_rules.gd")
const GORE := preload("res://actors/enemies/infected_gore.gd")
const GATE_KEY := preload("res://data/items/gate_key.tres")

## Lo mínimo que necesita InfectedGore.dress(): un cuerpo con su modelo.
class Dressed extends Node3D:
    var model: Node3D

var said: Array[String] = []
var _reading := false


func _run() -> void:
    await _start_game("user://test_people.json")
    await _girl_asks_for_her_father()
    await _arturo_dead()
    await _no_sunken_bodies()
    _blood_is_not_polka_dots()
    await _hernan_lines()
    await _rojas_gets_the_message()
    await _nobody_tells_names_she_never_heard()
    _paz_names_one_place()
    await _isabella_lowers_the_gun_to_talk()
    await _raul_door_too()
    await _the_dying_look_at_her()
    await _lucho_is_still_a_person()
    await _rojas_hands_rest()
    _texts()
    _rules_point_to_real_texts()
    _reading = false
    await _frames(3)
    _finish()


## Las reglas del jugador automático buscan frases del juego. Si la frase cambia y la regla no, deja de revisar sin avisar.
func _rules_point_to_real_texts() -> void:
    var texts := ""
    for folder: String in ["res://levels", "res://data", "res://ui", "res://systems"]:
        texts += _all_texts(folder)
    for part: String in TEXT_RULES.ONCE:
        _check(part in texts, "regla «una sola vez»: la frase existe en el juego (%s)" % part)
    for rule: Array in TEXT_RULES.RULES:
        for part: String in rule[0]:
            _check(part in texts, "regla del jugador: la frase existe en el juego (%s)" % part)


func _all_texts(folder: String) -> String:
    var out := ""
    for file: String in DirAccess.get_files_at(folder):
        if file.get_extension() in ["tscn", "tres", "gd"]:
            out += FileAccess.get_file_as_string(folder.path_join(file))
    for sub: String in DirAccess.get_directories_at(folder):
        out += _all_texts(folder.path_join(sub))
    return out


# --- Utilidades ------------------------------------------------------------------------------------------------------------

func _read_dialogues() -> void:
    _reading = true
    while _reading:
        await process_frame
        var box = Dialogue._instance
        if box == null or not Dialogue.is_open() or box._asking or not box.box.visible:
            continue
        var line := ("%s: " % box.speaker.text if box.speaker.visible and not box.speaker.text.is_empty() else "") + str(box.text.text)
        if said.is_empty() or said[-1] != line:
            said.append(line)
        Dialogue.advance()


func _heard(part: String) -> bool:
    return said.any(func(line: String) -> bool: return part in line)


func _reset(flags: Array = []) -> void:
    GameState.new_game()
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.give_pistol()
    for flag: String in flags:
        GameState.set_flag(flag)
    main.player.combat.sync_from_state()
    main.player.health = 100


func _go(path: String, spawn: String) -> void:
    SceneLoader.go_to(path, spawn)
    await _frames(4)
    while SceneLoader.is_busy() or SceneLoader.just_arrived():
        await _frames(2)
    main.player.cinematic_immune = true
    for enemy: Node in main.room.get_node("Enemies").get_children() if main.room.has_node("Enemies") else []:
        if enemy is Infected and (enemy as Infected).state != Infected.State.DYING:
            enemy.process_mode = Node.PROCESS_MODE_DISABLED


func _use(node_name: String) -> void:
    said.clear()
    _read_dialogues()
    await main.player.interaction.use(main.room.find_child(node_name, true, false))
    _reading = false
    await _frames(2)


func _bone(skeleton: Skeleton3D, bone: String) -> Vector3:
    return (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone))).origin


# --- Qué sabe cada uno -------------------------------------------------------------------------------------------------------

## La muchacha pregunta por su papá: Isabella contesta según si lo conoció, si lo vio muerto o si nunca lo vio.
func _girl_asks_for_her_father() -> void:
    var cases := {
        "nunca lo vio": [[], "No he visto a nadie", "Me debe estar esperando en Paine", false],
        "habló con él": [["met:arturo"], "Te anda buscando", "me lo topo", false],
        "lo vio muerto": [["met:arturo", "seen:arturo_dead"], "«…»", "Me debe estar esperando en Paine", true],
        "lo vio muerto sin conocerlo": [["seen:arturo_dead"], "«…»", "Me debe estar esperando en Paine", true],
    }
    for title: String in cases:
        var expected: Array = cases[title]
        _reset(expected[0])
        await _go(TR + "switch_house.tscn", "from_underpass")
        var girl: Node = main.room.get_node("Interactables/Muchacha")
        girl.pick_lines()
        _check(girl.lines.size() == 5 and girl.lines.size() == girl.seconds.size(),
            "Muchacha, %s: mismas cinco líneas y tiempos" % title)
        _check(String(expected[1]) in girl.lines[3] and String(expected[2]) in girl.lines[4], "Muchacha, %s (%s / %s)" % [title, girl.lines[3], girl.lines[4]])
        var guilt := main.room.get_node("StoryMuchachaGone") as StoryBeat
        _check(not guilt.is_ready_to_play(), "Muchacha, %s: Isabella no dice nada antes de que se vaya" % title)
        GameState.set_flag("met:muchacha")
        _check(guilt.is_ready_to_play() == bool(expected[3]), "Muchacha, %s: después se arrepiente de callar = %s" % [title, expected[3]])
    # La escena termina antes: con la muchacha saliendo (controles tomados) la sala espera.
    _reset(["seen:arturo_dead"])
    await _go(TR + "switch_house.tscn", "from_underpass")
    SceneLoader.intros_enabled = true
    main.player.controls_locked = true
    GameState.set_flag("met:muchacha")
    await _seconds(0.6)
    _check(not Dialogue.is_open(), "Muchacha: la sala no habla encima de la escena")
    said.clear()
    _read_dialogues()
    main.player.controls_locked = false
    await _seconds(0.8)
    _reading = false
    _check(_heard("No supe decírselo"), "Muchacha: al recuperar el control, Isabella lo piensa (%s)" % str(said))
    # La escena grabada ya trae esa línea en cámara: marca «beat:muchacha_gone» y la sala no la repite.
    _reset(["seen:arturo_dead", "beat:muchacha_gone", "met:muchacha"])
    _check(not (main.room.get_node("StoryMuchachaGone") as StoryBeat).is_ready_to_play(), "Muchacha: con beat:muchacha_gone la línea no sale dos veces")
    SceneLoader.intros_enabled = false


## Mirar el cadáver de don Arturo queda anotado, y todavía tiene el maletín en la mano, como dice el texto.
func _arturo_dead() -> void:
    _reset(["met:arturo"])
    await _go(TR + "track_north.tscn", "start")
    _check(not GameState.has_flag("seen:arturo_dead"), "Arturo: sin mirarlo no se sabe que murió")
    var body: Infected = main.room.get_node("Enemies/Arturo")
    var skeleton := body.model.find_child("*Skeleton*", true, false) as Skeleton3D
    var case := body.find_child("Briefcase", true, false) as Node3D
    var hand := _bone(skeleton, "RightHand")
    _check(case != null and case.global_position.distance_to(hand) < 0.4, "Arturo aprieta el maletín (a %.2f m de la mano)" % (case.global_position.distance_to(hand) if case != null else 99.0))
    _check(case != null and case.global_position.y > 0.02 and case.global_position.y < 0.5, "Arturo: el maletín está en el suelo, no enterrado (%.2f)" % (case.global_position.y if case != null else -1.0))
    await _use("ArturoLook")
    _check(_heard("maletín") and GameState.has_flag("seen:arturo_dead"), "Arturo: al mirarlo queda anotado (%s)" % str(said))


## Ningún cadáver de los capítulos 1 y 2 tiene la cabeza o las manos metidas en el suelo.
func _no_sunken_bodies() -> void:
    _reset(["found:pistol", "met:arturo", "met:hernan"])
    var bodies := 0
    for room: String in ["station/platform", "station/service_corridor", "station/storeroom", "station/banos", "station/south_platform", "station/sala_maquinas", "tracks/track_north",
            "tracks/derailed_train", "tracks/wagon_interior", "tracks/convoy_side", "tracks/galpon_carga", "tracks/pasarela_convoy", "tracks/sala_locomotora", "tracks/underpass"]:
        var path := "res://levels/%s.tscn" % room
        if not 'start_state = "corpse"' in FileAccess.get_file_as_string(path):
            continue
        var probe := (load(path) as PackedScene).instantiate()
        var spawn: String = probe.get_node("Spawns").get_child(0).name
        probe.free()
        await _go(path, spawn)
        for enemy: Node in main.room.get_node("Enemies").get_children() if main.room.has_node("Enemies") else []:
            if not enemy is Infected or (enemy as Infected).start_state != "corpse":
                continue
            bodies += 1
            var skeleton := (enemy as Infected).model.find_child("*Skeleton*", true, false) as Skeleton3D
            var floor_y: float = (enemy as Infected).global_position.y
            var low := ""
            for bone: String in ["Head", "LeftHand", "RightHand"]:
                if skeleton.find_bone(bone) >= 0 and _bone(skeleton, bone).y < floor_y - 0.02:
                    low += "%s %.2f " % [bone, _bone(skeleton, bone).y - floor_y]
            _check(low.is_empty(), "%s, %s: cuerpo entero sobre el suelo (%s)" % [room, enemy.name, low])
    _check(bodies >= 5, "se revisaron los cadáveres (%d)" % bodies)


## Las manchas de sangre de la ropa son manchas, no lunares: la textura no se repite cada pocos centímetros. En los cinco modelos de civil y soldado.
func _blood_is_not_polka_dots() -> void:
    for entry: Array in [["office_worker", "Suit"], ["prisoner", "Orange"], ["woman", "Blouse"], ["nurse", "Scrub"], ["soldier", "Camo"]]:
        var zombie: Node3D = load("res://assets/characters/infected/vinish/zombie_%s.glb" % entry[0]).instantiate()
        var body := Dressed.new()
        body.model = zombie
        body.add_child(zombie)
        root.add_child(body)
        GORE.dress(body)
        for mi: MeshInstance3D in zombie.find_children("*", "MeshInstance3D", true, false):
            var tiles := (mi.material_overlay as StandardMaterial3D).uv1_scale.x * _cloth_tiles_per_metre(mi.mesh, entry[1])
            _check(tiles > 0.5 and tiles < 3.5, "la mancha en la ropa de %s mide %.0f cm" % [entry[0], 100.0 / maxf(tiles, 0.001)])
        body.free()


## Cuántas veces por metro se repite la textura de un material.
func _cloth_tiles_per_metre(mesh: Mesh, material_name: String) -> float:
    for i in mesh.get_surface_count():
        if mesh.surface_get_material(i) == null or mesh.surface_get_material(i).resource_name != material_name:
            continue
        var arrays := mesh.surface_get_arrays(i)
        var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
        var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
        var ratios: Array[float] = []
        for t in range(0, index.size() - 2, 3 * maxi(1, index.size() / 900)):
            var area := (at[index[t + 1]] - at[index[t]]).cross(at[index[t + 2]] - at[index[t]]).length()
            if area > 0.000001:
                ratios.append(sqrt(absf((uv[index[t + 1]] - uv[index[t]]).cross(uv[index[t + 2]] - uv[index[t]])) / area))
        ratios.sort()
        return ratios[ratios.size() / 2] if not ratios.is_empty() else 0.0
    return 0.0


func _hernan_lines() -> void:
    _reset()
    await _go(ST + "oficina_jefe.tscn", "from_ticket_office")
    var lines: Array = Array(main.room.get_node("Interactables/Hernan").lines)
    var road := lines.find("Hernán: Yo vine por el camino. Así que está en la vía.")
    _check(road > 0 and lines.find("Isabella: «Yo no la he visto.»") == road - 1, "Hernán no vino por la vía e Isabella le contesta (%s)" % str(lines))


## Fuentes pide un recado: Isabella lo da entero.
func _rojas_gets_the_message() -> void:
    for met: bool in [false, true]:
        _reset(["talked:fuentes"] if met else [])
        await _go(TR + "wagon_interior.tscn", "from_derailed")
        await _use("Survivor")
        _check(_heard("Me pidió decirle que cumplió") == met and _heard("Llegó, sargento") == met, "Rojas recibe el recado = %s (%s)" % [met, str(said)])
        _check(not _heard("Era bueno"), "Rojas no habla de Fuentes como muerto si nadie se lo dijo")


## Nadie llama por su nombre a quien no se lo ha dicho.
func _nobody_tells_names_she_never_heard() -> void:
    _reset()
    await _go(TR + "cuarto_drenaje.tscn", "from_walkway")
    await _use("Survivor")
    var first := said.find_custom(func(l: String) -> bool: return "Lucho" in l and not l.to_lower().begins_with("isabella") and not l.begins_with("Don Lucho"))
    var hers := said.find_custom(func(l: String) -> bool: return l.to_lower().begins_with("isabella") and "Lucho" in l)
    _check(first >= 0 and (hers < 0 or first < hers), "Lucho se presenta antes de que ella lo nombre (%s)" % str(said))
    _check(said.any(func(l: String) -> bool: return l.to_lower().begins_with("isabella") and not "Perdón" in l), "Isabella le habla a Lucho, no solo lo mira morir")
    _reset()
    await _go(ST + "storeroom.tscn", "from_corridor")
    var fuentes: Node = main.room.get_node("Enemies/Fuentes/Survivor")
    _check(not "Fuentes" in fuentes.death_lines[0], "Isabella no sabe el nombre del cabo (%s)" % fuentes.death_lines[0])


## Paz dice lo mismo en todas partes: que no vaya a Alameda («la estación» también es la de Paine).
func _paz_names_one_place() -> void:
    for path: String in [ST + "south_platform.tscn", ST + "service_corridor.tscn", TR + "track_north.tscn"]:
        var text := FileAccess.get_file_as_string(path)
        _check(not "engas a la estación" in text and "engas a Alameda" in text, "Paz nombra Alameda en %s" % path.get_file())


# --- Cómo se ve mientras conversa ----------------------------------------------------------------------------------------------

## Conversar con un herido: sin el arma en la mano, y respira aunque el mensaje pause el juego.
func _isabella_lowers_the_gun_to_talk() -> void:
    _reset()
    await _go(ST + "storeroom.tscn", "from_corridor")
    var player: Player = main.player
    await _seconds(0.4)
    var fuentes := main.room.get_node("Enemies/Fuentes/Survivor") as Interactable
    player.interaction.use(fuentes)
    await _frames(20)
    _check(Dialogue.is_speaking() and paused, "el mensaje abierto pausa el juego")
    _check(not player.combat.held.visible, "habla con el herido sin la pistola en alto")
    var at: float = player.anim.current_animation_position
    var chest: Skeleton3D = main.room.get_node("Enemies/Fuentes").model.find_child("*Skeleton*", true, false)
    var breath := chest.get_bone_pose_rotation(chest.find_bone("Chest"))
    await _seconds_paused(0.6)
    _check(not is_equal_approx(player.anim.current_animation_position, at), "Isabella se mueve mientras conversa, no queda congelada")
    var moved := chest.get_bone_pose_rotation(chest.find_bone("Chest")).angle_to(breath)
    _check(moved > 0.002, "el herido respira mientras habla (%.4f rad)" % moved)
    var away := await _isabella_face_error(_bone(chest, "Head"))
    _check(away < 0.35, "agachada, Isabella le mira la cara al herido y no el suelo (%.2f rad)" % away)
    await _advance_all()
    await _seconds(0.5)
    _check(not paused and player.get_current_animation() == "Idle", "al terminar vuelve a su reposo")
    _check(player.anim.process_mode == Node.PROCESS_MODE_INHERIT and not player.at_ease, "al terminar, la animación vuelve a parar con la pausa")


func _raul_door_too() -> void:
    _reset(["beat:paz_1", "met:hernan"])
    await _go(ST + "oficina_jefe.tscn", "from_ticket_office")
    main.player.interaction.use(main.room.get_node("Interactables/RaulDoor"))
    await _frames(20)
    _check(Dialogue.is_speaking() and not main.player.combat.held.visible, "a Raúl tampoco le habla con la pistola en alto")
    await _advance_all()
    _check(not main.player.at_ease, "tras hablar con Raúl vuelve a la normalidad")


func _advance_all() -> void:
    for i in 60:
        await _frames(3)
        if not Dialogue.is_open() and not main.player.interaction.busy:
            return
        Dialogue.advance()


## El que habla levanta la cara hacia Isabella; al morir la deja caer.
func _the_dying_look_at_her() -> void:
    for place: Array in [[ST + "storeroom.tscn", "from_corridor", "Fuentes"], [TR + "wagon_interior.tscn", "from_derailed", "Rojas"], [TR + "cuarto_drenaje.tscn", "from_walkway", "Lucho"]]:
        _reset()
        await _go(place[0], place[1])
        var body: Infected = main.room.get_node("Enemies/" + place[2])
        var forward := Vector3(sin(body.model.global_rotation.y), 0, cos(body.model.global_rotation.y))
        main.player.global_position = body.global_position + forward * 1.2 + forward.cross(Vector3.UP) * 0.3
        await _frames(3)
        var skeleton := body.model.find_child("*Skeleton*", true, false) as Skeleton3D
        var before := _face_error(skeleton, body)
        main.player.interaction.use(body.get_node("Survivor"))
        await _seconds_paused(0.9)
        var during := _face_error(skeleton, body)
        _check((during < before - 0.12 and during < 0.75) or during < 0.35, "%s levanta la cara hacia Isabella al hablar (%.2f → %.2f rad)" % [place[2], before, during])
        await _advance_all()
        await _seconds(1.8)
        _check(_face_error(skeleton, body) > during + 0.15, "%s deja caer la cabeza al morir (%.2f rad)" % [place[2], _face_error(skeleton, body)])


## Ángulo entre hacia dónde mira la cara y los ojos de Isabella.
func _face_error(skeleton: Skeleton3D, body: Infected) -> float:
    var head := skeleton.find_bone("Head")
    var turned := skeleton.get_bone_global_pose(head).basis * skeleton.get_bone_global_rest(head).basis.inverse()
    var rest_forward := skeleton.global_basis.inverse() * (body.model.global_basis * Vector3.BACK)
    var face := (skeleton.global_basis * (turned * rest_forward)).normalized()
    return face.angle_to((main.player.global_position + Vector3.UP * 1.5 - _bone(skeleton, "Head")).normalized())


## Ángulo entre hacia dónde mira la cara de Isabella y un punto, leído en la pose final (la que se dibuja).
func _isabella_face_error(point: Vector3) -> float:
    var skeleton := main.player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    var out := [PI]
    var read := func() -> void:
        var pose := skeleton.get_bone_global_pose(skeleton.find_bone("Head"))
        var ahead: Vector3 = skeleton.global_basis.inverse() * (main.player.model.global_basis * Vector3.BACK)
        var face: Vector3 = (skeleton.global_basis * (pose.basis * skeleton.get_bone_global_rest(skeleton.find_bone("Head")).basis.inverse() * ahead)).normalized()
        out[0] = face.angle_to((point - skeleton.global_transform * pose.origin).normalized())
    skeleton.skeleton_updated.connect(read)
    await _frames(3)
    skeleton.skeleton_updated.disconnect(read)
    return out[0]


func _seconds_paused(seconds: float) -> void:
    await create_timer(seconds, true).timeout


## Don Lucho está vivo: piel de persona mientras habla, sentado y con las dos manos en la pierna; al levantarse ya es infectado.
func _lucho_is_still_a_person() -> void:
    _reset()
    await _go(TR + "cuarto_drenaje.tscn", "from_walkway")
    var body: Infected = main.room.get_node("Enemies/Lucho")
    var skeleton := body.model.find_child("*Skeleton*", true, false) as Skeleton3D
    _check(_skin(body).get("blood", true) == false, "Lucho vivo no tiene la piel de infectado (%s)" % str(_skin(body)))
    var thigh := (_bone(skeleton, "LeftUpperLeg") + _bone(skeleton, "LeftLowerLeg")) * 0.5
    for hand: String in ["LeftHand", "RightHand"]:
        _check(_bone(skeleton, hand).distance_to(thigh) < 0.24, "Lucho se aprieta la pierna: %s a %.2f m" % [hand, _bone(skeleton, hand).distance_to(thigh)])
    _check(_bone(skeleton, "Head").y > 0.55, "Lucho está sentado, no tirado como muerto (cabeza a %.2f m)" % _bone(skeleton, "Head").y)
    await _use("Survivor")
    await _seconds(2.0)
    thigh = (_bone(skeleton, "LeftUpperLeg") + _bone(skeleton, "LeftLowerLeg")) * 0.5
    _check(_bone(skeleton, "RightHand").distance_to(thigh) > 0.28, "Lucho suelta la pierna al morir (%.2f m)" % _bone(skeleton, "RightHand").distance_to(thigh))
    body.turn()
    await _frames(3)
    _check(_skin(body).get("blood", false) == true, "Lucho al levantarse ya tiene la piel de infectado")


## Piel del modelo: «blood» = la textura del infectado sigue puesta.
func _skin(body: Infected) -> Dictionary:
    for mi: MeshInstance3D in body.model.find_children("*", "MeshInstance3D", true, false):
        for i in mi.mesh.get_surface_count():
            var source := mi.mesh.surface_get_material(i)
            if source != null and source.resource_name == "infectado_cabeza":   # los cuerpos nuevos llevan la cara en la textura
                var face := (mi.get_active_material(i) as StandardMaterial3D).albedo_texture
                return {"blood": face == body.data.turned_skins.get("infectado_cabeza"), "color": face.resource_path.get_file()}
            if source != null and String(source.resource_name).begins_with("Skin"):
                var shown := mi.get_active_material(i) as StandardMaterial3D
                return {"blood": shown == null or shown.vertex_color_use_as_albedo or shown.albedo_texture != null, "color": shown.albedo_color if shown != null else null}
    return {}


## Rojas descansa las manos en los muslos (antes quedaban en el aire).
func _rojas_hands_rest() -> void:
    _reset()
    await _go(TR + "wagon_interior.tscn", "from_derailed")
    var body: Infected = main.room.get_node("Enemies/Rojas")
    var skeleton := body.model.find_child("*Skeleton*", true, false) as Skeleton3D
    for side: String in ["Left", "Right"]:
        var hip := _bone(skeleton, side + "UpperLeg")
        var knee := _bone(skeleton, side + "LowerLeg")
        var hand := _bone(skeleton, side + "Hand")
        var on_thigh := Geometry3D.get_closest_point_to_segment(hand, hip, knee)
        _check(hand.distance_to(on_thigh) < 0.2, "Rojas apoya la mano %s en el muslo (a %.2f m)" % [side, hand.distance_to(on_thigh)])


func _texts() -> void:
    var notes := {
        TR + "cuarto_drenaje.tscn": ["chaleco naranjo", "Cuarenta años"],
        ST + "storeroom.tscn": ["Trapo rojo", "No se acerque tanto"],
        ST + "oficina_jefe.tscn": ["pasa un tren militar"],
        ST + "waiting_room.tscn": ["Me lo voy a tener que acordar"],
        ST + "ticket_office.tscn": ["Para ti"],
        TR + "track_north.tscn": ["Lleva así todo el día"],
        TR + "convoy_side.tscn": ["el maquinista dejó la suya", "bajo el asiento"],
    }
    for path: String in notes:
        var text := FileAccess.get_file_as_string(path)
        for old: String in notes[path]:
            _check(not old in text, "%s ya no dice «%s»" % [path.get_file(), old])
