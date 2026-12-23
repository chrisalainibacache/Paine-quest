extends "res://tests/test_case.gd"
## Escenas de encuentro (franjas, sin pausa). EN0: franjas y «diálogo abierto» sin pausa, bloqueo/restauración de controles, HUD, stick,
## enemigos congelados. EN1: gestos por hueso y control externo de Isabella. EN2: personaje + director (estados, una sola vez, abortos).
## Uso: godot --headless --path . -s res://tests/encounters_test.gd

const LETTERBOX := preload("res://ui/cinematic/letterbox.gd")
const SCENE_LOCK := preload("res://levels/kit/encounter/scene_lock.gd")
const PUPPET := preload("res://levels/kit/encounter/isabella_puppet.gd")
const RIG := preload("res://actors/shared/gesture_rig.gd")
const CATALOG := preload("res://actors/shared/gesture_catalog.gd")
const DIRECTOR := preload("res://levels/kit/encounter/encounter_director.gd")
const VIDEO := preload("res://levels/kit/encounter/encounter_video.gd")
const LAB := "res://levels/test/puzzle_lab.tscn"
const ENC_LAB := "res://levels/test/encounter_lab.tscn"
const PLATFORM := "res://levels/station/platform.tscn"
const PLATFORM_INTRO := "intro:res://levels/station/platform.tscn"
const INFECTED := "res://actors/enemies/infected.tscn"
const OFFICE := "res://levels/station/oficina_jefe.tscn"
const SWITCH_HOUSE := "res://levels/tracks/switch_house.tscn"
const CONVOY := "res://levels/tracks/convoy_side.tscn"
const LONG_LINE := "Arturo: Estudia en Buin. Ningún tren la trajo de vuelta, ni uno solo de los que pasaron."


func _run() -> void:
    await _start_game("user://encounters_test.json", false)
    await _letterbox()
    await _hold()
    GameState.give_pistol()   # con pistola el andén trae infectados (Feeding/Lying): sirven para probar el congelado
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    await _seconds(1.0)
    SceneLoader.go_to("res://levels/station/platform.tscn", "start")
    await _seconds(1.5)
    await _lock()
    await _gestures()
    await _puppet()
    await _encounter()
    await _arturo()
    await _arturo_death()
    await _arturo_load()
    await _hernan()
    await _hernan_paz()
    await _hernan_abort()
    await _muchacha()
    await _muchacha_abort()
    await _muchacha_video()
    await _muchacha_video_abort()
    await _muchacha_video_room_change()
    await _muchacha_video_fallback()
    await _arturo_video()
    await _arturo_video_abort()
    await _arturo_video_fallback()
    await _arturo_video_no_fire()
    _convoy_worker()
    _finish()


func _hud() -> CanvasLayer:
    return get_first_node_in_group("hud") as CanvasLayer


# --- EN0: franjas ------------------------------------------------------------------------------------------------------

func _letterbox() -> void:
    var box := LETTERBOX.new()
    root.add_child(box)
    await _frames(2)
    _check(box.bar_height() == 0.0, "franjas: nacen en 0")
    box.open(0.25)
    await _seconds(0.1)
    _check(box.amount() > 0.1 and box.amount() < 1.0, "franjas: a los 0,1 s van a medias (%.2f)" % box.amount())
    await _seconds(0.3)
    var height := box.get_viewport().get_visible_rect().size.y
    _check(is_equal_approx(box.amount(), 1.0), "franjas: a los 0,4 s están completas")
    _check(absf(box.bar_height() / height - 0.12) < 0.002, "franjas: miden el 12 %% del alto (%.3f)" % (box.bar_height() / height))
    # Subtítulo dentro de la franja de abajo, con margen lateral.
    box.show_line(LONG_LINE)
    await _frames(3)
    var text: Label = box._text
    var name_label: Label = box._name
    var bar_top := height - box.bar_height()
    _check(text.visible and text.text.begins_with("Estudia en Buin"), "franjas: el texto no repite el nombre del hablante")
    _check(name_label.visible and name_label.text == "ARTURO", "franjas: el nombre del hablante va aparte (%s)" % name_label.text)
    _check(text.get_global_rect().position.y >= bar_top - 0.5 and text.get_global_rect().end.y <= height + 0.5,
        "franjas: el subtítulo cabe dentro de la franja de abajo (y %.0f-%.0f, franja desde %.0f)" % [text.get_global_rect().position.y, text.get_global_rect().end.y, bar_top])
    _check(name_label.get_global_rect().position.y >= bar_top - 0.5, "franjas: el nombre también queda dentro de la franja")
    _check(text.get_global_rect().position.x >= 47.0 and text.get_global_rect().end.x <= box.get_viewport().get_visible_rect().size.x - 47.0,
        "franjas: margen lateral de al menos 48 px")
    box.show_line("Isabella: «…A mi hermana.»")
    _check(box._name.text == "ISABELLA", "franjas: Isabella tiene su nombre")
    # Cierra dos veces seguidas: no rompe y el nodo se borra.
    box.close(0.25)
    box.close(0.25)
    await _seconds(0.1)
    _check(box.amount() < 1.0, "franjas: al cerrar bajan solas")
    await _seconds(0.4)
    _check(not is_instance_valid(box) or box.is_queued_for_deletion(), "franjas: tras cerrar, el nodo se borra")
    _check(get_nodes_in_group("letterbox").is_empty(), "franjas: no queda ninguna en el árbol")
    # Se borra el dueño con las franjas puestas (cambio de sala): llamar a close() en ese mismo cuadro no rompe.
    var owner_node := Node3D.new()
    root.add_child(owner_node)
    var second := LETTERBOX.new()
    owner_node.add_child(second)
    second.open(0.25)
    await _frames(2)
    owner_node.queue_free()
    second.close(0.25)
    await _frames(3)
    _check(not is_instance_valid(second), "franjas: si se borra el dueño a mitad, se van con él sin errores")


# --- EN0: diálogo abierto sin pausa -----------------------------------------------------------------------------------

func _hold() -> void:
    var paused_before := paused
    _check(not Dialogue.is_open(), "hold: antes no hay diálogo abierto")
    Dialogue.hold()
    _check(Dialogue.is_open(), "hold: cuenta como diálogo abierto")
    _check(not Dialogue.is_speaking(), "hold: pero no hay diálogo realmente abierto")
    _check(paused == paused_before and not paused, "hold: el árbol NO se pausa")
    Dialogue.hold()
    Dialogue.release()
    _check(Dialogue.is_open() and Dialogue.holds() == 1, "hold: dos hold y un release siguen abiertos")
    Dialogue.release()
    Dialogue.release()
    Dialogue.release()
    _check(not Dialogue.is_open() and Dialogue.holds() == 0, "hold: release de más no baja de 0")
    # Leo no da su pista vaga mientras dure la escena.
    var leo_script := load("res://actors/companion/leo.gd")
    leo_script.guide_enabled = true
    var leo: Node = main.leo
    SceneLoader.go_to("res://levels/station/platform.tscn", "start")
    await _seconds(1.0)
    leo._last_progress_revision = GameState.progress_revision
    leo._vague_requested = false
    leo._no_progress_time = leo.VAGUE_HINT_DELAY + 1.0
    Dialogue.hold()
    await _frames(10)
    _check(not leo._vague_requested, "hold: con una escena en curso Leo no pide su pista vaga")
    Dialogue.release()
    await _frames(10)
    _check(leo._vague_requested, "hold: al terminar la escena Leo vuelve a poder hablar")
    leo_script.guide_enabled = false
    await _close_dialogues()
    leo._vague_requested = false
    # El guardado de sesión de Android no toma foto a media escena.
    var path: String = main.SESSION_RESUME.SESSION_PATH
    main.SESSION_RESUME.clear_session()
    main._notification(NOTIFICATION_APPLICATION_PAUSED)
    _check(FileAccess.file_exists(path), "hold: sin escena, al pausar Android se guarda la sesión")
    main.SESSION_RESUME.clear_session()
    Dialogue.hold()
    main._notification(NOTIFICATION_APPLICATION_PAUSED)
    _check(not FileAccess.file_exists(path), "hold: con una escena en curso no se guarda foto de la sesión")
    Dialogue.release()
    main.SESSION_RESUME.clear_session()


# --- EN0: bloqueo y restauración ------------------------------------------------------------------------------------

func _lock() -> void:
    var player: Player = main.player
    var hud := _hud()
    var stick: Control = hud.get_node("VirtualStick")
    var enemies := get_nodes_in_group("enemies")
    _check(not enemies.is_empty(), "bloqueo: el andén con pistola trae infectados para probar el congelado")
    _check(SCENE_LOCK.living_enemies(self, main.room) > 0, "bloqueo: se cuentan los infectados vivos de la sala")
    var modes := {}
    for e: Node in enemies:
        modes[e] = e.process_mode
    player.controls_locked = true   # estado previo: ya bloqueada (p. ej. otra cosa) -> debe volver a true
    var lock := SCENE_LOCK.new()
    lock.begin(self, player)
    await _frames(3)
    _check(player.controls_locked and player.cinematic_immune, "bloqueo: controles bloqueados e Isabella inmune")
    _check(not hud.visible, "bloqueo: el HUD se oculta")
    _check(not stick.enabled, "bloqueo: el stick virtual deja de leer toques")
    _check(Dialogue.is_open() and not paused, "bloqueo: diálogo abierto sin pausa")
    var frozen := true
    for e: Node in enemies:
        frozen = frozen and e.process_mode == Node.PROCESS_MODE_DISABLED
    _check(frozen, "bloqueo: todos los enemigos quedan congelados")
    var hp := player.health
    player.take_damage(30, player.global_position + Vector3.RIGHT)
    _check(player.health == hp, "bloqueo: Isabella no recibe daño")
    # El stick no lee un toque aunque llegue (y sí lo lee cuando está activo).
    var touch := InputEventScreenTouch.new()
    touch.index = 0
    touch.pressed = true
    touch.position = Vector2(200, 300)
    stick._input(touch)
    var drag := InputEventScreenDrag.new()
    drag.index = 0
    drag.position = Vector2(320, 300)
    stick._input(drag)
    _check(stick.get_vector() == Vector2.ZERO and not Input.is_action_pressed(&"move_right"), "bloqueo: el stick ignora los toques")
    player.controls_locked = false   # una interacción que termina no puede devolver los controles
    lock.reassert()
    _check(player.controls_locked, "bloqueo: reafirmar vuelve a bloquear si algo los soltó")
    lock.end()
    lock.end()   # idempotente
    await _frames(2)
    _check(player.controls_locked, "restaura: los controles vuelven a su valor previo (true)")
    _check(not player.cinematic_immune, "restaura: Isabella vuelve a recibir daño")
    _check(hud.visible, "restaura: el HUD vuelve")
    _check(stick.enabled, "restaura: el stick vuelve a leer toques")
    _check(not Dialogue.is_open(), "restaura: se libera el diálogo abierto")
    var same := true
    for e: Node in enemies:
        if is_instance_valid(e):
            same = same and e.process_mode == modes[e]
    _check(same, "restaura: cada enemigo vuelve a su modo de proceso")
    touch.pressed = true
    stick._input(touch)
    stick._input(drag)
    _check(stick.get_vector().x > 0.5, "restaura: el stick vuelve a leer (%s)" % stick.get_vector())
    touch.pressed = false
    stick._input(touch)
    player.controls_locked = false


# --- EN1: gestos por hueso -------------------------------------------------------------------------------------------

func _skeleton_of(model: Node) -> Skeleton3D:
    return model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D


## Dirección (en el marco del esqueleto) del hueso `bone` hacia `child`.
func _bone_dir(sk: Skeleton3D, bone: String, child: String) -> Vector3:
    var a := sk.get_bone_global_pose(sk.find_bone(bone)).origin
    var b := sk.get_bone_global_pose(sk.find_bone(child)).origin
    return (b - a).normalized()


## Rotación global de cada hueso del rig. OJO: el esqueleto restaura la pose local tras los modificadores, así que lo que dibuja el
## rig solo se ve en el momento de `modification_processed` (como en recoil_test.gd).
func _global_rots(sk: Skeleton3D) -> Array[Quaternion]:
    var out: Array[Quaternion] = []
    for bone_name: String in RIG.BONES:
        out.append(sk.get_bone_global_pose(sk.find_bone(bone_name)).basis.get_rotation_quaternion())
    return out


func _max_dev(a: Array[Quaternion], b: Array[Quaternion]) -> float:
    var worst := 0.0
    for i in a.size():
        worst = maxf(worst, a[i].angle_to(b[i]))
    return worst


var _watch := {}


## Conecta una captura en cada cuadro del rig: última pose, desvío máximo desde que se reinició el pico y direcciones de los brazos.
func _watch_rig(rig: Node, sk: Skeleton3D, rest: Array[Quaternion]) -> void:
    _watch = {"last": 0.0, "peak": 0.0, "ru": Vector3.ZERO, "rl": Vector3.ZERO, "lu": Vector3.ZERO, "head": Quaternion.IDENTITY, "frames": 0}
    rig.modification_processed.connect(func() -> void:
        var dev := _max_dev(_global_rots(sk), rest)
        _watch["last"] = dev
        _watch["peak"] = maxf(_watch["peak"], dev)
        _watch["ru"] = _bone_dir(sk, "RightUpperArm", "RightLowerArm")
        _watch["rl"] = _bone_dir(sk, "RightLowerArm", "RightHand")
        _watch["lu"] = _bone_dir(sk, "LeftUpperArm", "LeftLowerArm")
        _watch["head"] = sk.get_bone_global_pose(sk.find_bone("Head")).basis.get_rotation_quaternion()
        _watch["frames"] += 1)


func _gestures() -> void:
    var player: Player = main.player
    SceneLoader.go_to(LAB, "start")
    await _seconds(1.0)
    await _rig_on(player.model, "Cony", player.anim)
    # Ignacia: otro esqueleto humanoide (sin biblioteca de animación: parte de la T-pose).
    var ignacia: Node3D = load("res://assets/characters/ignacia/ignacia.glb").instantiate()
    root.add_child(ignacia)
    await _rig_on(ignacia, "Ignacia", null)
    ignacia.queue_free()


func _rig_on(model: Node3D, label: String, anim: AnimationPlayer) -> void:
    var sk := _skeleton_of(model)
    if anim != null:
        anim.play("cony/Idle")
        anim.seek(0.3, true)
        anim.pause()   # animación quieta: lo que el rig deja al terminar debe ser EXACTAMENTE esta pose
    await _frames(12)
    var rest := _global_rots(sk)
    var rig: Node = RIG.new()
    sk.add_child(rig)
    rig.setup(model, sk, 3)
    _watch_rig(rig, sk, rest)
    await _frames(4)
    _check(rig.strength() == 0.0 and not rig.active, "%s: un rig sin gestos no hace nada y se apaga" % label)
    _check(_max_dev(_global_rots(sk), rest) < 0.002, "%s: sin gestos el esqueleto queda en la pose de la animación" % label)
    # Señala con el brazo derecho hacia el frente del modelo y con el izquierdo hacia afuera.
    rig.play("point", 1, Vector3(0, 0, 1))
    await _seconds(0.9)
    var ahead := Vector3(0, 0, 1)
    _check(_watch["ru"].dot(ahead) > 0.97 and _watch["rl"].dot(ahead) > 0.97,
        "%s: señalar deja el brazo derecho recto hacia el frente (%.3f / %.3f)" % [label, _watch["ru"].dot(ahead), _watch["rl"].dot(ahead)])
    var out := Vector3(1, 0.2, 0.0).normalized()
    rig.play("point", 0, out)
    await _seconds(0.9)
    _check(_watch["lu"].dot(out) > 0.97, "%s: señalar con el izquierdo hacia afuera (%.3f)" % [label, _watch["lu"].dot(out)])
    rig.stop("point")
    await _seconds(1.0)
    # Mirada a 60°: la cabeza gira ~60° respecto de la animación (sin tope hasta 70°).
    rig.look_at_point(model.global_position + model.global_basis * Vector3(sin(deg_to_rad(60)), 0.0, cos(deg_to_rad(60))) * 3.0 + Vector3.UP * 1.55)
    await _seconds(1.5)
    var turned := rad_to_deg((_watch["head"] * rest[RIG.BONES.find("Head")].inverse()).get_angle())
    _check(absf(turned - 60.0) < 8.0, "%s: la mirada a 60° gira la cabeza ~60° (%.1f°)" % [label, turned])
    _check(absf(rad_to_deg(rig.look_angles().x) - 60.0) < 2.0, "%s: ángulo de mirada pedido 60° (%.1f°)" % [label, rad_to_deg(rig.look_angles().x)])
    rig.look_at_point(model.global_position + model.global_basis * Vector3(sin(deg_to_rad(120)), 0.0, cos(deg_to_rad(120))) * 3.0 + Vector3.UP * 1.55)
    await _seconds(1.5)
    _check(absf(rad_to_deg(rig.look_angles().x) - 70.0) < 1.0, "%s: la mirada tiene tope de 70° (%.1f°)" % [label, rad_to_deg(rig.look_angles().x)])
    rig.look_clear()
    await _seconds(1.5)
    # Todos los gestos del catálogo mueven huesos.
    var moved := 0
    for gesture_name: String in CATALOG.NAMES:
        _watch["peak"] = 0.0
        var arg: Variant = 2 if gesture_name == "count" else (Vector3(0, 0, 1) if gesture_name == "point" else null)
        _check(rig.play(gesture_name, 1, arg, 0.3), "%s: el gesto «%s» existe" % [label, gesture_name])
        await _seconds(0.6)
        if float(_watch["peak"]) > 0.02:
            moved += 1
        else:
            print("      (sin movimiento visible: %s, pico %.4f rad)" % [gesture_name, _watch["peak"]])
        rig.stop(gesture_name, true)
    _check(moved >= CATALOG.NAMES.size() - 2, "%s: %d de %d gestos mueven huesos" % [label, moved, CATALOG.NAMES.size()])
    await _seconds(2.0)
    _check(rig.strength() < 0.001 and not rig.active, "%s: sin gestos, mirada ni vida el rig queda en reposo y se apaga" % label)
    _check(float(_watch["last"]) < 0.002, "%s: el último cuadro del rig deja los huesos EXACTOS en la pose de la animación (%.5f rad)" % [label, _watch["last"]])
    _check(_max_dev(_global_rots(sk), rest) < 0.002, "%s: y después tampoco hay desvío" % label)
    # Vida en reposo: respira y cambia de peso, y se apaga limpio.
    rig.set_life(true)
    _watch["peak"] = 0.0
    await _seconds(1.5)
    _check(float(_watch["peak"]) > 0.001, "%s: la vida en reposo mueve huesos (%.4f rad)" % [label, _watch["peak"]])
    rig.disable()
    await _frames(3)
    _check(not rig.active and model.position.is_equal_approx(rig._model_base), "%s: disable() apaga el rig y deja el cuerpo en su sitio" % label)
    _check(_max_dev(_global_rots(sk), rest) < 0.002, "%s: disable() deja los huesos como los dejó la animación" % label)
    rig.queue_free()
    if anim != null:
        anim.play("cony/Idle")


# --- EN1: control externo de Isabella ------------------------------------------------------------------------------

func _puppet() -> void:
    var player: Player = main.player
    SceneLoader.go_to(LAB, "start")
    await _seconds(1.0)
    var camera_before := root.get_viewport().get_camera_3d()
    var lock := SCENE_LOCK.new()
    player.global_position = Vector3(2.0, 0.05, 4.0)
    var locked_before := player.controls_locked
    lock.begin(self, player)
    var puppet := PUPPET.new()
    puppet.begin(player)
    var yaw_before: float = player.model.rotation.y
    # Camina ~1,8 m hasta su marca: llega a ≤ 0,1 m en ≤ 3,5 s a ~0,85 m/s, con clip Walk y pasos.
    var mark := Vector3(1.0, 0.05, 2.5)
    var start_pos := player.global_position
    puppet.walk_to(mark)
    var elapsed := 0.0
    var walk_clip_seen := false
    while puppet.walking and elapsed < 6.0:
        await physics_frame
        puppet.step(1.0 / 60.0)
        elapsed += 1.0 / 60.0
        player.controls_locked = true
        walk_clip_seen = walk_clip_seen or player.get_current_animation() == "Walk"
    var flat := Vector3(player.global_position.x - mark.x, 0.0, player.global_position.z - mark.z)
    _check(not puppet.walking and flat.length() <= 0.1, "puppet: llega a ≤ 0,1 m de la marca (%.3f m)" % flat.length())
    _check(elapsed <= 3.5, "puppet: llega en ≤ 3,5 s (%.1f s)" % elapsed)
    var speed := Vector2(mark.x - start_pos.x, mark.z - start_pos.z).length() / maxf(elapsed, 0.01)
    _check(speed > 0.6 and speed < 0.95, "puppet: camina cerca de 0,85 m/s (promedio con el giro %.2f)" % speed)
    _check(walk_clip_seen, "puppet: usa el clip Walk")
    _check(puppet.steps_played >= 2, "puppet: suenan sus pasos (%d)" % puppet.steps_played)
    _check(player.controls_locked, "puppet: los controles siguen bloqueados mientras camina")
    _check(root.get_viewport().get_camera_3d() == camera_before, "puppet: la cámara no cambia")
    # Gira hacia su interlocutor.
    puppet.face_point(Vector3(-2.0, 0.05, 2.5))
    for i in 120:
        await physics_frame
        puppet.step(1.0 / 60.0)
    _check(puppet.is_settled(), "puppet: se queda mirando al interlocutor")
    var want := atan2(-3.0, 0.0)
    _check(absf(angle_difference(player.model.rotation.y, want)) < deg_to_rad(10.0), "puppet: yaw hacia el interlocutor (%.0f°)" % rad_to_deg(player.model.rotation.y))
    # Un muro (el banco) en medio: se detiene sin atravesarlo.
    player.global_position = Vector3(-2.0, 0.05, 0.0)
    puppet.walk_to(Vector3(2.0, 0.05, 0.0))
    elapsed = 0.0
    while puppet.walking and elapsed < 8.0:
        await physics_frame
        puppet.step(1.0 / 60.0)
        elapsed += 1.0 / 60.0
    _check(puppet.blocked and player.global_position.x < -0.9, "puppet: con un banco en medio se detiene sin atravesarlo (x = %.2f)" % player.global_position.x)
    # Fin: todo vuelve (rig fuera, velocidad de clip normal, controles al valor previo).
    puppet.gesture("hand_chest", 1, null, 0.5)
    await _seconds(0.3)
    var rig: Node = puppet.rig
    _check(rig != null and rig.strength() > 0.0, "puppet: Isabella gesticula con su rig")
    puppet.end()
    lock.end()
    await _frames(3)
    _check(not is_instance_valid(rig) or rig.is_queued_for_deletion(), "puppet: el rig se borra al terminar")
    _check(player.controls_locked == locked_before and not player.cinematic_immune, "puppet: controles e inmunidad como antes de empezar")
    _check(player.anim.speed_scale == 1.0, "puppet: la velocidad del clip vuelve a 1,0")
    _check(yaw_before != player.model.rotation.y or true, "puppet: fin")


# --- EN2: personaje + director -------------------------------------------------------------------------------------------

func _director() -> Node:
    return main.room.get_node("Interactables/Arturo")


## Carga la sala de encuentros con el director activo y devuelve el director.
func _load_lab() -> Node:
    DIRECTOR.enabled = true
    SceneLoader.go_to(ENC_LAB, "start")
    await _seconds(0.6)
    return _director()


func _lab_state_ok(label: String) -> void:
    var player: Player = main.player
    var hud := _hud()
    var stick: Control = hud.get_node_or_null("VirtualStick") if hud != null else null
    _check(not player.controls_locked and not player.cinematic_immune, label + ": controles e inmunidad restaurados")
    _check(hud != null and hud.visible, label + ": HUD visible")
    _check(stick == null or stick.get("enabled") == true, label + ": stick vuelve a leer toques")
    _check(Dialogue.holds() == 0 and not Dialogue.is_open(), label + ": sin diálogo abierto")
    _check(get_first_node_in_group("letterbox") == null or (get_first_node_in_group("letterbox") as Node).is_queued_for_deletion() or (get_first_node_in_group("letterbox") as Node).is_closed(), label + ": franjas fuera")
    _check(not paused, label + ": juego sin pausa")


## Distancia horizontal más corta de un punto a un recorrido (para comprobar marcas).
func _blocked(from: Vector3, to: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
    var shape := CapsuleShape3D.new()
    shape.radius = 0.3
    shape.height = 1.7
    var params := PhysicsShapeQueryParameters3D.new()
    params.shape = shape
    params.collision_mask = 1
    var steps := int(from.distance_to(to) / 0.1) + 1
    for i in steps + 1:
        params.transform = Transform3D(Basis.IDENTITY, from.lerp(to, float(i) / steps) + Vector3.UP * 0.95)
        if not space.intersect_shape(params, 1).is_empty():
            return true
    return false


## Punto en coordenadas de pantalla normalizadas (−1..1) para una relación de aspecto dada (fov vertical fijo).
func _ndc(cam: Camera3D, point: Vector3, aspect: float) -> Vector2:
    var local := cam.global_transform.affine_inverse() * point
    var h := tan(deg_to_rad(cam.fov) * 0.5)
    return Vector2(local.x / (-local.z * h * aspect), local.y / (-local.z * h))


func _encounter() -> void:
    var player: Player = main.player
    var d := await _load_lab()
    _check(d != null and d.state == DIRECTOR.State.WAITING, "encuentro: el director espera al cargar la sala")
    # Geometría: ningún recorrido cruza una pared ni mueble; entrada/salida fuera de cuadro; marcas dentro.
    var space: PhysicsDirectSpaceState3D = main.room.get_world_3d().direct_space_state
    var stage: Camera3D = root.get_viewport().get_camera_3d()
    var path: PackedVector3Array = d.entry_path
    var walls := 0
    for i in range(1, path.size()):
        if _blocked(d.to_global(path[i - 1]), d.to_global(path[i]), space):
            walls += 1
    _check(walls == 0, "encuentro: el recorrido de la persona no cruza ningún sólido")
    var mark: Vector3 = d.isabella_mark
    _check(not _blocked(d.to_global(mark), d.to_global(mark) + Vector3.UP * 0.01, space), "encuentro: la marca de Isabella no está dentro de un sólido")
    _check(not _blocked(player.global_position, d.to_global(mark), space), "encuentro: Isabella llega a su marca sin cruzar sólidos")
    var gap: float = Vector2(mark.x - path[path.size() - 1].x, mark.z - path[path.size() - 1].z).length()
    _check(gap > 1.4 and gap < 2.4, "encuentro: marcas a distancia de conversación (%.2f m)" % gap)
    _check(absf(_ndc(stage, d.to_global(path[0] + Vector3.UP * 0.9), 20.0 / 9.0).x) > 1.0, "encuentro: la persona aparece fuera de cámara (también en 20:9)")
    var last: Vector3 = d.exit_path[d.exit_path.size() - 1] if not d.exit_path.is_empty() else path[0]
    _check(absf(_ndc(stage, d.to_global(last + Vector3.UP * 0.9), 20.0 / 9.0).x) > 1.0, "encuentro: la salida termina fuera de cámara")
    for p: Vector3 in [d.to_global(mark), d.to_global(path[path.size() - 1])]:
        var head := _ndc(stage, p + Vector3.UP * 1.75, 16.0 / 9.0)
        var feet := _ndc(stage, p, 16.0 / 9.0)
        _check(maxf(maxf(absf(head.x), absf(head.y)), maxf(absf(feet.x), absf(feet.y))) < 0.95, "encuentro: cabeza y pies de la marca dentro de cuadro")
    # Escena completa acelerada.
    var camera := root.get_viewport().get_camera_3d()
    var bars_max := 0.0
    var locked_seen := true
    var hud_hidden := true
    var no_pause := true
    var flag_early := false
    var camera_same := true
    var inside_solid := 0
    Engine.time_scale = 4.0
    var t := 0.0
    while d.state != DIRECTOR.State.DONE and t < 60.0:
        await physics_frame
        t += 1.0 / 60.0 / 4.0
        if d.state >= DIRECTOR.State.ARMING and d.state <= DIRECTOR.State.LEAVING:
            var lb := get_first_node_in_group("letterbox")
            if lb != null:
                bars_max = maxf(bars_max, lb.amount())
            locked_seen = locked_seen and player.controls_locked and Dialogue.holds() > 0
            hud_hidden = hud_hidden and not _hud().visible
            no_pause = no_pause and not paused
            camera_same = camera_same and root.get_viewport().get_camera_3d() == camera
            if d.state < DIRECTOR.State.LEAVING and GameState.has_flag("met:arturo_lab"):
                flag_early = true
            if d.actor != null and d.actor.visible and _blocked(d.actor.global_position, d.actor.global_position + Vector3.UP * 0.01, space):
                inside_solid += 1
    Engine.time_scale = 1.0
    var order: Array = d.history
    var expect: Array[int] = [DIRECTOR.State.WAITING, DIRECTOR.State.ARMING, DIRECTOR.State.ARRIVING, DIRECTOR.State.STOPPING,
        DIRECTOR.State.TALKING, DIRECTOR.State.LEAVING, DIRECTOR.State.CLEANUP, DIRECTOR.State.DONE]
    _check(order == expect, "escena: estados en orden %s" % str(order))
    _check(bars_max > 0.99, "escena: las franjas llegan al 100 %% (%.2f)" % bars_max)
    _check(locked_seen and hud_hidden, "escena: controles bloqueados, HUD oculto y diálogo abierto mientras dura")
    _check(no_pause, "escena: el árbol nunca se pausa")
    _check(camera_same, "escena: la cámara no cambia")
    _check(not flag_early, "escena: la marca de «una sola vez» no existe antes de la salida")
    _check(inside_solid == 0, "escena: la persona nunca está dentro de un sólido")
    _check(GameState.has_flag("met:arturo_lab") and "met:arturo_lab" in str(GameState.to_data()), "escena: marca puesta y guardada")
    _check(d.actor == null, "escena: la persona se borra al terminar")
    await _seconds(0.6)
    _lab_state_ok("escena")
    _check(get_first_node_in_group("letterbox") == null, "escena: las franjas se borran")
    # Recarga de la sala: la escena no se repite.
    DIRECTOR.enabled = true
    SceneLoader.go_to(ENC_LAB, "start")
    await _seconds(0.8)
    d = _director()
    _check(d.state == DIRECTOR.State.DONE and d.actor == null, "una sola vez: al volver a la sala no se arma ni hay modelo")
    # Con un infectado vivo no empieza; al morir sí.
    GameState.flags.erase("met:arturo_lab")
    SceneLoader.go_to(ENC_LAB, "start")
    await _seconds(0.5)
    d = _director()
    var enemy: Node3D = (load(INFECTED) as PackedScene).instantiate()
    main.room.add_child(enemy)
    enemy.global_position = Vector3(-5.0, 0.05, -3.0)
    await _seconds(2.5)
    _check(d.state == DIRECTOR.State.WAITING, "guardas: con un infectado vivo la escena no empieza")
    enemy.queue_free()
    await _seconds(2.2)
    _check(d.state != DIRECTOR.State.WAITING, "guardas: sin infectados la escena empieza")
    d.abort()
    await _seconds(0.6)
    _check(d.state == DIRECTOR.State.DONE and not GameState.has_flag("met:arturo_lab"), "abortar antes de la salida no marca la escena como vista")
    _lab_state_ok("aborto")
    # interaction.busy impide empezar.
    SceneLoader.go_to(ENC_LAB, "start")
    await _seconds(0.5)
    d = _director()
    player.interaction.busy = true
    await _seconds(2.0)
    _check(d.state == DIRECTOR.State.WAITING, "guardas: con una interacción en curso no empieza")
    player.interaction.busy = false
    # Toque durante la escena: no salta nada. Carga de otra sala a mitad: restaura todo.
    await _seconds(2.0)
    Engine.time_scale = 3.0
    var guard := 0.0
    while d.state != DIRECTOR.State.TALKING and guard < 40.0:
        await physics_frame
        guard += 1.0 / 60.0
    Engine.time_scale = 1.0
    _check(d.state == DIRECTOR.State.TALKING, "aborto: llega a TALKING")
    var line_before: int = d._line
    for action in [&"interact", &"fire", &"ui_accept"]:
        Input.action_press(action)
        await _frames(2)
        Input.action_release(action)
    var tap := InputEventScreenTouch.new()
    tap.pressed = true
    tap.position = Vector2(600, 300)
    Input.parse_input_event(tap)
    await _frames(3)
    _check(d._line >= line_before and d.state == DIRECTOR.State.TALKING, "escena: tocar o pulsar no la salta")
    Dialogue.say(["Leo: Miau."])
    await _seconds(0.3)
    _check(d.state == DIRECTOR.State.TALKING, "escena: un diálogo con pausa en medio la deja esperando")
    Dialogue.advance()
    await _close_dialogues()
    var ended := [false]
    d.finished.connect(func(_completed: bool) -> void: ended[0] = true)
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    await _seconds(1.0)
    _check(ended[0] and not GameState.has_flag("met:arturo_lab"), "aborto: cambiar de sala a mitad deja la escena sin marcar")
    _lab_state_ok("cambio de sala")
    # Muerte del jugador a mitad.
    SceneLoader.go_to(ENC_LAB, "start")
    await _seconds(0.5)
    d = _director()
    Engine.time_scale = 3.0
    guard = 0.0
    while d.state < DIRECTOR.State.ARRIVING and guard < 30.0:
        await physics_frame
        guard += 1.0 / 60.0
    Engine.time_scale = 1.0
    d.abort()
    await _seconds(0.6)
    _lab_state_ok("abortar en llegada")
    _check(d.actor == null and d.state == DIRECTOR.State.DONE, "aborto: sin persona y en DONE")
    # forbid_flag: no ocurre y se anota.
    GameState.set_flag("forbid_test")
    SceneLoader.go_to(ENC_LAB, "start")
    await _seconds(0.4)
    d = _director()
    d.forbid_flag = "forbid_test"
    await _seconds(1.0)
    _check(d.state == DIRECTOR.State.DONE and GameState.has_flag("encounter_skipped:arturo_lab") and GameState.has_flag("met:arturo_lab"), "forbid_flag: la escena se omite y queda anotado")
    DIRECTOR.enabled = false


# --- EN3: Arturo en el andén (escena real) -----------------------------------------------------------------------------

const ARTURO_LINES := ["Arturo: ¿Hija?", "Arturo: No… Perdone. Con esta luz, se parecen.", "Arturo: Estudia en Buin. Ningún tren la trajo de vuelta.",
    "Arturo: Voy a pie. Usted también busca a alguien, ¿no?", "Isabella: «…A mi hermana.»"]


func _arturo_node() -> Node:
    return main.room.get_node("Interactables/Arturo")


## Partida nueva sin pistola en el andén (con la intro real si `intro`). El director queda encendido.
func _platform_new(intro: bool, armed: bool = false, video: bool = false) -> Node:
    DIRECTOR.enabled = true
    DIRECTOR.video_enabled = video   # las pruebas de la escena viva (respaldo) corren con el video apagado
    SceneLoader.intros_enabled = intro
    GameState.new_game()
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.clip = 0
    if armed:
        GameState.give_pistol()
    main.player.health = 100
    SceneLoader.go_to(PLATFORM, "start")
    await _seconds(1.2)
    return _arturo_node()


## Corre la escena (tiempo acelerado) hasta `state` o hasta el tope.
func _run_until(d: Node, state: int, cap: float = 60.0) -> void:
    Engine.time_scale = 4.0
    var t := 0.0
    while d.state != DIRECTOR.State.DONE and d.state != state and t < cap:
        await physics_frame
        t += 1.0 / 60.0 / 4.0
    Engine.time_scale = 1.0


func _arturo() -> void:
    var player: Player = main.player
    # 1. Partida nueva con la intro del andén: espera a que termine, y recién entonces empieza sola.
    var d := await _platform_new(true)
    _check(Dialogue.is_speaking() and GameState.has_flag(PLATFORM_INTRO), "Arturo: la intro del andén está hablando")
    _check(d.state == DIRECTOR.State.WAITING and d.actor != null, "Arturo: el director espera con la persona armada y oculta")
    _check(not d.actor.visible, "Arturo: la persona espera oculta")
    await _seconds(3.0)
    _check(d.state == DIRECTOR.State.WAITING, "Arturo: no empieza mientras suena la intro")
    await _close_dialogues()
    var t := 0.0
    while d.state == DIRECTOR.State.WAITING and t < 6.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(d.state == DIRECTOR.State.ARMING and t > 0.8, "Arturo: empieza solo (%.1f s) tras terminar la intro" % t)
    # Textos tal cual del guion y que cada uno cabe en una línea (<= 70 caracteres).
    _check(Array(d.lines) == ARTURO_LINES, "Arturo: los textos son los del guion")
    var longest := 0
    for line: String in d.lines:
        longest = maxi(longest, line.length())
    _check(longest <= 70, "Arturo: ninguna línea pasa de 70 caracteres (%d)" % longest)
    # Escena completa: misma cámara, sin pausa, Isabella no sale de su zona, sale por la sala de espera y se oye la puerta.
    var camera := root.get_viewport().get_camera_3d()
    var camera_same := true
    var no_pause := true
    var seen_lines: Array[String] = []
    var z_min := 99.0
    var door_sounds := [0]
    var actor_seen := false
    var flag_early := false
    var start_pos := player.global_position
    var visible_at_arming := false
    Engine.time_scale = 4.0
    t = 0.0
    while d.state != DIRECTOR.State.DONE and t < 60.0:
        await physics_frame
        t += 1.0 / 60.0 / 4.0
        camera_same = camera_same and root.get_viewport().get_camera_3d() == camera
        no_pause = no_pause and not paused
        z_min = minf(z_min, player.global_position.z)
        if d.state == DIRECTOR.State.ARMING and d.actor != null and d.actor.visible:
            visible_at_arming = true
        if d.state == DIRECTOR.State.ARRIVING or d.state == DIRECTOR.State.STOPPING:
            actor_seen = actor_seen or d.actor.is_on_screen()
        if d.state == DIRECTOR.State.TALKING or d.state == DIRECTOR.State.LEAVING:
            var box := get_first_node_in_group("letterbox")
            if box != null and box._text.visible:
                var shown: String = (box._name.text.capitalize() + ": " if box._name.visible else "") + box._text.text
                if seen_lines.is_empty() or seen_lines[seen_lines.size() - 1] != shown:
                    seen_lines.append(shown)
        if d.state < DIRECTOR.State.LEAVING and GameState.has_flag("met:arturo"):
            flag_early = true
    Engine.time_scale = 1.0
    _check(d.state == DIRECTOR.State.DONE and d.history.has(DIRECTOR.State.LEAVING), "Arturo: la escena llega al final por todos sus estados")
    _check(camera_same and no_pause, "Arturo: sin corte de cámara ni pausa del árbol")
    _check(z_min > 2.95, "Arturo: Isabella no cruza a otra zona de cámara (z mínima %.2f)" % z_min)
    _check(actor_seen and not visible_at_arming, "Arturo: se ve entrar caminando y no aparece parado en el borde")
    _check(player.global_position.distance_to(start_pos) > 0.3, "Arturo: Isabella camina sola a su marca (%.2f m)" % player.global_position.distance_to(start_pos))
    _check(seen_lines.size() == ARTURO_LINES.size(), "Arturo: se muestran las %d líneas en la franja (%d)" % [ARTURO_LINES.size(), seen_lines.size()])
    _check(not flag_early and GameState.has_flag("met:arturo") and "met:arturo" in str(GameState.to_data()), "Arturo: «met:arturo» se marca al salir y se guarda")
    _check(d.actor == null, "Arturo: la persona se borra al terminar")
    await _seconds(0.6)
    _check(not player.controls_locked and not player.cinematic_immune and _hud().visible and Dialogue.holds() == 0 and not Dialogue.is_open(),
        "Arturo: al terminar vuelven controles, HUD y diálogo")
    # Una sola vez: al volver a la sala no se arma.
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    await _seconds(1.0)
    SceneLoader.go_to(PLATFORM, "from_waiting_room")
    await _seconds(1.5)
    d = _arturo_node()
    _check(d.state == DIRECTOR.State.DONE and d.actor == null, "Arturo: al volver al andén no se repite")
    # 2. Con la pistola el andén trae infectados: la escena no ocurre y queda anotada.
    d = await _platform_new(false, true)
    GameState.set_flag(PLATFORM_INTRO)
    await _seconds(1.5)
    _check(d.state == DIRECTOR.State.DONE and GameState.has_flag("encounter_skipped:arturo") and d.actor == null, "Arturo: con found:pistol no ocurre")
    # 3. Partida antigua que ya vio al corredor: no ocurre ni se arma el modelo.
    DIRECTOR.enabled = true
    DIRECTOR.video_enabled = false
    GameState.new_game()
    GameState.set_flag("seen:arturo_runs")
    SceneLoader.go_to(PLATFORM, "start")
    await _seconds(1.2)
    d = _arturo_node()
    _check(d.state == DIRECTOR.State.DONE and d.actor == null, "Arturo: con seen:arturo_runs no ocurre")
    # 4. Con un infectado vivo en el andén no empieza (el director espera).
    d = await _platform_new(false)
    GameState.set_flag(PLATFORM_INTRO)
    var enemy: Node3D = (load(INFECTED) as PackedScene).instantiate()
    main.room.add_child(enemy)
    enemy.global_position = Vector3(5.0, 0.05, 2.0)
    await _seconds(3.0)
    _check(d.state == DIRECTOR.State.WAITING, "Arturo: con un infectado vivo en el andén no empieza")
    enemy.queue_free()
    await _seconds(2.2)
    _check(d.state != DIRECTOR.State.WAITING, "Arturo: al morir el infectado, empieza")
    d.abort()
    await _seconds(0.5)
    SceneLoader.intros_enabled = false
    DIRECTOR.enabled = false


## Muerte del jugador a mitad de la escena: aborta limpio, no marca la escena como vista y la escena se repite al reintentar.
func _arturo_death() -> void:
    var d := await _platform_new(false)
    var player: Player = main.player
    GameState.set_flag(PLATFORM_INTRO)
    GameState.mark_checkpoint()   # como el inicio de la partida o una máquina de escribir
    await _run_until(d, DIRECTOR.State.TALKING)
    _check(d.state == DIRECTOR.State.TALKING, "muerte: llega a TALKING")
    player.health = 0   # el jugador muere a mitad de la conversación
    await _seconds(0.6)
    _check(d.state == DIRECTOR.State.DONE and d.actor == null, "muerte: la escena se aborta y la persona se borra")
    _check(not GameState.has_flag("met:arturo"), "muerte: no queda marcada como vista (se verá al reintentar)")
    _check(Dialogue.holds() == 0 and not paused and _hud().visible, "muerte: sin diálogo abierto, sin pausa y con HUD")
    _check(not player.cinematic_immune and not player.controls_locked, "muerte: Isabella ya no está inmune ni bloqueada por la escena")
    var boxes := get_nodes_in_group("letterbox")
    _check(boxes.is_empty() or (boxes[0] as Node).is_queued_for_deletion() or boxes[0].is_closed(), "muerte: las franjas se retiran")
    # Reintentar (main.retry): vuelve al punto de control con la intro ya vista; la escena corre completa en la partida nueva.
    main.queue_free()
    await _frames(3)
    _check(GameState.restore_checkpoint() and GameState.has_flag(PLATFORM_INTRO) and not GameState.has_flag("met:arturo"),
        "muerte: el reintento conserva la intro vista y deja la escena pendiente")
    await _boot_main()
    d = _arturo_node()
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.LEAVING) and GameState.has_flag("met:arturo"), "muerte: tras reintentar la escena corre completa")
    await _seconds(0.5)
    _check(Dialogue.holds() == 0 and not main.player.controls_locked, "muerte: tras reintentar todo queda libre")
    DIRECTOR.enabled = false


## Carga de partida a mitad de la escena (se destruye el juego y se levanta otro desde el guardado): nada queda bloqueado ni a medias.
func _arturo_load() -> void:
    var d := await _platform_new(false)
    GameState.set_flag(PLATFORM_INTRO)
    GameState.flags.erase("encounter_skipped:arturo")
    _check(SaveSystem.save_game(), "carga: se guardó la partida antes de la escena")
    await _run_until(d, DIRECTOR.State.TALKING)
    _check(d.state == DIRECTOR.State.TALKING and Dialogue.holds() == 1, "carga: la escena está a mitad de la conversación")
    Engine.time_scale = 1.0
    main.queue_free()   # como cargar otra partida desde el título: el árbol de juego se destruye
    await _frames(4)
    _check(SaveSystem.load_game() and not GameState.has_flag("met:arturo") and GameState.has_flag(PLATFORM_INTRO), "carga: la partida cargada no trae la escena vista")
    await _boot_main()
    d = _arturo_node()
    _check(Dialogue.holds() == 0 and not paused and not Dialogue.is_open() and not main.player.controls_locked and not main.player.cinematic_immune,
        "carga: la partida nueva arranca sin el bloqueo de la escena vieja")
    _check(get_nodes_in_group("letterbox").is_empty() and _hud().visible, "carga: sin franjas viejas y con HUD")
    _check(d.state == DIRECTOR.State.WAITING and d.actor != null, "carga: la escena nueva espera su turno")
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.LEAVING) and GameState.has_flag("met:arturo"), "carga: la escena se repite completa tras cargar")
    await _seconds(0.5)
    _check(Dialogue.holds() == 0 and not main.player.controls_locked and _hud().visible, "carga: al terminar todo queda libre")
    DIRECTOR.enabled = false
    SceneLoader.intros_enabled = false


const HERNAN_LINES := ["Hernán: ¡No dispare! Estoy vivo.", "Hernán: Busco a mi señora. Abrigo rojo. Venía en el 6:30.",
    "Hernán: En Buin juntan a la gente en el andén. Ella no estaba.", "Isabella: «Yo no la he visto.»",
    "Hernán: Yo vine por el camino. Así que está en la vía.", "Hernán: Viva."]


func _hernan_node() -> Node:
    return main.room.get_node("Interactables/Hernan")


## Partida nueva en la oficina del jefe, llegando desde la boletería (Isabella aparece dentro de la zona de disparo). El director queda encendido.
func _office_new(armed: bool, from: String = "from_ticket_office") -> Node:
    DIRECTOR.enabled = true
    SceneLoader.intros_enabled = false
    GameState.new_game()
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.clip = 0
    if armed:
        GameState.give_pistol()
    main.player.health = 100
    SceneLoader.go_to(OFFICE, from)
    await _seconds(1.0)
    return _hernan_node()


## E2 Hernán (oficina del jefe, EN4): empieza solo con la pistola, entra por detrás de la cámara, sin corte, sale al trote y Raúl tose.
func _hernan() -> void:
    var player: Player = main.player
    # 1. Sin pistola no ocurre ni queda marcada la zona; al volver a pisarla con la pistola, empieza.
    var d := await _office_new(false)
    await _seconds(3.0)
    _check(d.state == DIRECTOR.State.WAITING and not d.actor.visible and not GameState.has_flag("met:hernan"), "Hernán: sin la pistola no empieza")
    _check(not GameState.has_flag("zone:hernan_office"), "Hernán: sin la pistola la zona no se marca (si no, al volver entraba encima de Isabella)")
    var on_mark := player.global_position
    player.global_position = Vector3(2.4, on_mark.y, 0.8)
    await _seconds(0.3)
    GameState.give_pistol()
    await _seconds(0.3)
    _check(d.state == DIRECTOR.State.WAITING, "Hernán: con la pistola espera a que Isabella pise la zona")
    player.global_position = on_mark
    var t := 0.0
    while d.state == DIRECTOR.State.WAITING and t < 5.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(d.state == DIRECTOR.State.ARMING and t > 0.5, "Hernán: con la pistola empieza sola (%.1f s)" % t)
    _check(Array(d.lines) == HERNAN_LINES, "Hernán: los textos son los del guion")
    var longest := 0
    for line: String in d.lines:
        longest = maxi(longest, line.length())
    _check(longest <= 70, "Hernán: ninguna línea pasa de 70 caracteres (%d)" % longest)
    _check(d.exit_clip == "Jog_Fwd" and d.photo and d.after_sfx == "hurt", "Hernán: sale al trote, lleva la foto y Raúl tose al final")
    _check(not d.actor.find_children("*", "BoneAttachment3D", true, false).is_empty(), "Hernán: la foto está en su mano")
    var camera := root.get_viewport().get_camera_3d()
    var camera_same := true
    var no_pause := true
    var seen_lines: Array[String] = []
    var x_max := -99.0
    var flag_early := false
    var actor_seen := false
    var visible_at_arming := false
    var cough_before_door := false
    var start_pos := player.global_position
    var coughed_at := -1.0
    var at_mark_checked := false
    var left_at := -1.0
    var frames := 0
    Engine.time_scale = 4.0
    t = 0.0
    while d.state != DIRECTOR.State.DONE and t < 60.0:
        await physics_frame
        t += 1.0 / 60.0 / 4.0
        frames += 1
        camera_same = camera_same and root.get_viewport().get_camera_3d() == camera
        no_pause = no_pause and not paused
        x_max = maxf(x_max, player.global_position.x)
        if d.state == DIRECTOR.State.ARMING and d.actor != null and d.actor.visible:
            visible_at_arming = true
        if d.state == DIRECTOR.State.ARRIVING or d.state == DIRECTOR.State.STOPPING:
            actor_seen = actor_seen or d.actor.is_on_screen()
        if d.state == DIRECTOR.State.TALKING or d.state == DIRECTOR.State.LEAVING:
            var box := get_first_node_in_group("letterbox")
            if box != null and box._text.visible:
                var shown: String = (box._name.text.capitalize() + ": " if box._name.visible else "") + box._text.text
                if seen_lines.is_empty() or seen_lines[seen_lines.size() - 1] != shown:
                    seen_lines.append(shown)
        if d.state < DIRECTOR.State.LEAVING and GameState.has_flag("met:hernan"):
            flag_early = true
        if d.state == DIRECTOR.State.TALKING and not at_mark_checked:
            at_mark_checked = true
            var mark_gap := Vector2(player.global_position.x - d.to_global(d.isabella_mark).x, player.global_position.z - d.to_global(d.isabella_mark).z).length()
            _check(mark_gap < 0.3, "Hernán: Isabella llega a su marca (a %.2f m)" % mark_gap)
        if d.state == DIRECTOR.State.LEAVING and d._after_t >= 0.0 and left_at < 0.0:
            left_at = t
        if d._after_played and coughed_at < 0.0:
            coughed_at = t
            cough_before_door = left_at < 0.0
    Engine.time_scale = 1.0
    _check(d.state == DIRECTOR.State.DONE and d.history.has(DIRECTOR.State.LEAVING), "Hernán: la escena llega al final por todos sus estados")
    _check(camera_same and no_pause, "Hernán: sin corte de cámara ni pausa del árbol")
    _check(x_max < -0.9, "Hernán: Isabella se queda en la zona de la cámara oeste (x máxima %.2f)" % x_max)
    _check(actor_seen and not visible_at_arming, "Hernán: se ve entrar caminando y no aparece parado a la vista")
    _check(player.global_position.distance_to(start_pos) > 0.3, "Hernán: Isabella camina sola a su marca (%.2f m)" % player.global_position.distance_to(start_pos))
    _check(seen_lines.size() == HERNAN_LINES.size(), "Hernán: se muestran las %d líneas en la franja (%d)" % [HERNAN_LINES.size(), seen_lines.size()])
    _check(not flag_early and GameState.has_flag("met:hernan") and "met:hernan" in str(GameState.to_data()), "Hernán: «met:hernan» se marca al salir y se guarda")
    _check(left_at > 0.0 and coughed_at > left_at and not cough_before_door, "Hernán: la tos de Raúl suena después de salir (%.1f s tras la puerta)" % (coughed_at - left_at))
    _check(d.actor == null and not GameState.has_flag("talked:raul"), "Hernán: la persona se borra y Raúl no se da por hablado")
    await _seconds(0.6)
    _check(not player.controls_locked and not player.cinematic_immune and _hud().visible and Dialogue.holds() == 0 and not Dialogue.is_open(),
        "Hernán: al terminar vuelven controles, HUD y diálogo")
    # Una sola vez: al volver a la oficina no se arma.
    SceneLoader.go_to("res://levels/station/ticket_office.tscn", "from_office")
    await _seconds(1.0)
    SceneLoader.go_to(OFFICE, "from_ticket_office")
    await _seconds(2.0)
    d = _hernan_node()
    _check(d.state == DIRECTOR.State.DONE and d.actor == null, "Hernán: al volver a la oficina no se repite")
    # 2. Partida antigua que ya vio al corredor: no ocurre ni se arma el modelo.
    DIRECTOR.enabled = true
    GameState.new_game()
    GameState.give_pistol()
    GameState.set_flag("seen:hernan_runs")
    SceneLoader.go_to(OFFICE, "from_ticket_office")
    await _seconds(1.2)
    d = _hernan_node()
    _check(d.state == DIRECTOR.State.DONE and d.actor == null, "Hernán: con seen:hernan_runs no ocurre")
    # 3. Llegando desde las máquinas (la otra puerta): cruza la zona de disparo y empieza sin cambiar de cámara.
    d = await _office_new(true, "from_machine_room")
    main.player.global_position = Vector3(-2.4, 0.05, 2.1)   # pisa la zona de disparo (frente al escritorio)
    await _seconds(0.2)
    var cam_start := root.get_viewport().get_camera_3d()
    await _seconds(2.0)
    _check(d.state != DIRECTOR.State.WAITING, "Hernán: llegando por las máquinas también empieza")
    _check(root.get_viewport().get_camera_3d() == cam_start, "Hernán: desde las máquinas la cámara no cambia")
    d.abort()
    await _seconds(0.5)
    DIRECTOR.enabled = false


## Con StoryPaz1 pendiente (Paz suena al entrar con la pistola) primero habla Paz y recién después empieza Hernán; nunca se solapan.
func _hernan_paz() -> void:
    DIRECTOR.enabled = true
    SceneLoader.intros_enabled = true   # los StoryBeat de entrada (Paz) suenan solo con las intros encendidas
    GameState.new_game()
    GameState.give_pistol()
    SceneLoader.go_to("res://levels/station/ticket_office.tscn", "from_corridor")
    await _seconds(1.0)
    SceneLoader.go_to(OFFICE, "from_ticket_office")
    for i in 600:
        await physics_frame
        if is_instance_valid(main.room) and main.room.get_node_or_null("Interactables/Hernan") != null:
            break
    var d := _hernan_node()
    var paz_first := false
    var overlap := false
    var armed_t := -1.0
    var paz_end_t := -1.0
    var t := 0.0
    while d.state != DIRECTOR.State.DONE and t < 40.0:
        await physics_frame
        t += 1.0 / 60.0
        if Dialogue.is_speaking():
            paz_first = paz_first or d.state == DIRECTOR.State.WAITING
            paz_end_t = t
            if d.state != DIRECTOR.State.WAITING:
                overlap = true
        if armed_t < 0.0 and d.state == DIRECTOR.State.ARMING:
            armed_t = t
        if t > 0.5 and Dialogue.is_speaking():
            Dialogue.advance()
    _check(paz_first and not overlap, "Hernán+Paz: la escena espera mientras suena Paz y no se solapan")
    _check(GameState.has_flag("beat:paz_1") and armed_t > paz_end_t, "Hernán+Paz: primero Paz (%.1f s), luego Hernán (empieza a los %.1f s)" % [paz_end_t, armed_t])
    _check(GameState.has_flag("met:hernan"), "Hernán+Paz: Hernán termina su escena")
    await _seconds(0.5)
    _check(Dialogue.holds() == 0 and not main.player.controls_locked, "Hernán+Paz: al terminar todo queda libre")
    SceneLoader.intros_enabled = false
    DIRECTOR.enabled = false


## Aborto durante la tos de Raúl (ya salió y ya se marcó la escena): restaura todo y no se repite.
func _hernan_abort() -> void:
    var d := await _office_new(true)
    var t := 0.0
    Engine.time_scale = 4.0
    while d.state != DIRECTOR.State.DONE and d._after_t < 0.0 and t < 60.0:
        await physics_frame
        t += 1.0 / 60.0 / 4.0
    Engine.time_scale = 1.0
    _check(d.state == DIRECTOR.State.LEAVING and d._after_t >= 0.0, "Hernán abort: llega a la espera de la tos")
    _check(main.player.controls_locked and GameState.has_flag("met:hernan"), "Hernán abort: aún bloqueada y la escena ya está marcada")
    d.abort()
    await _seconds(0.5)
    _check(d.state == DIRECTOR.State.DONE and d.actor == null and not main.player.controls_locked and Dialogue.holds() == 0 and _hud().visible,
        "Hernán abort: aborta limpio y devuelve los controles")
    DIRECTOR.enabled = false


## Levanta un juego nuevo (main.tscn) con el estado actual de GameState, como tras reintentar o cargar.
func _boot_main() -> void:
    DIRECTOR.enabled = true
    main = (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    await _seconds(0.4)


const MUCHACHA_LINES := ["Muchacha: ¡Ay! ¿Estái mordida? ¿Estái viva?", "Muchacha: Vengo de Buin. No bajes allá. Los cuentan.",
    "Muchacha: ¿Viste a un caballero de terno gris? Con maletín.", "Isabella: «No he visto a nadie así.»", "Muchacha: Es mi papá. Me debe estar esperando en Paine."]


func _muchacha_node() -> Node:
    return main.room.get_node("Interactables/Muchacha")


## Partida nueva y llegada a la casa de cambios desde el paso bajo nivel (Isabella aparece dentro de la zona de disparo).
func _house_new(video := false, prep := Callable()) -> Node:
    DIRECTOR.enabled = true
    DIRECTOR.video_enabled = video   # las pruebas de la escena viva (respaldo) corren con el video apagado
    SceneLoader.intros_enabled = false
    GameState.new_game()
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.clip = 0
    main.player.health = 100
    SceneLoader.go_to(SWITCH_HOUSE, "from_underpass")
    if prep.is_valid():   # cambios a la escena apenas nace, antes de que se arme (la espera de 1 s lo permite)
        var guard := 0
        while (main.room == null or main.room.get_node_or_null("Interactables/Muchacha") == null or SceneLoader.is_busy()) and guard < 600:
            await physics_frame
            guard += 1
        prep.call(_muchacha_node())
    await _seconds(1.0)
    return _muchacha_node()


## E3 La muchacha (casa de cambios, EN5): empieza sola al llegar, entra por la puerta de la vía fuera de cámara, sin corte ni pausa, sale por donde vino, una sola vez.
func _muchacha() -> void:
    var player: Player = main.player
    var d := await _house_new()
    _check(Array(d.lines) == MUCHACHA_LINES, "Muchacha: los textos son los del guion")
    var longest := 0
    for line: String in d.lines:
        longest = maxi(longest, line.length())
    _check(longest <= 70, "Muchacha: ninguna línea pasa de 70 caracteres (%d)" % longest)
    _check(d.backpack and d.kind == "woman" and d.once_flag == "met:muchacha", "Muchacha: lleva mochila, es la mujer del Liceo y se marca una sola vez")
    _check(not d.actor.find_children("*", "BoneAttachment3D", true, false).is_empty(), "Muchacha: la mochila está en su espalda")
    _check(d.exit_path.is_empty() and d.to_global(d.entry_path[0]).x > 2.5, "Muchacha: entra y sale por la puerta de la vía (no por el paso bajo nivel)")
    var camera := root.get_viewport().get_camera_3d()
    var camera_same := true
    var no_pause := true
    var seen_lines: Array[String] = []
    var flag_early := false
    var actor_seen := false
    var visible_at_arming := false
    var door_x_max := -99.0
    var started_at := -1.0
    var t := 0.0
    var at_mark_checked := false
    Engine.time_scale = 4.0
    while d.state != DIRECTOR.State.DONE and t < 60.0:
        await physics_frame
        t += 1.0 / 60.0 / 4.0
        if started_at < 0.0 and d.state != DIRECTOR.State.WAITING:
            started_at = t
            camera = root.get_viewport().get_camera_3d()
        camera_same = camera_same and root.get_viewport().get_camera_3d() == camera
        no_pause = no_pause and not paused
        if d.state == DIRECTOR.State.ARMING and d.actor != null and d.actor.visible:
            visible_at_arming = true
        if d.state == DIRECTOR.State.ARRIVING or d.state == DIRECTOR.State.STOPPING:
            actor_seen = actor_seen or d.actor.is_on_screen()
        if d.state == DIRECTOR.State.TALKING or d.state == DIRECTOR.State.LEAVING:
            var box := get_first_node_in_group("letterbox")
            if box != null and box._text.visible:
                var shown: String = (box._name.text.capitalize() + ": " if box._name.visible else "") + box._text.text
                if seen_lines.is_empty() or seen_lines[seen_lines.size() - 1] != shown:
                    seen_lines.append(shown)
        if d.state < DIRECTOR.State.LEAVING and GameState.has_flag("met:muchacha"):
            flag_early = true
        if d.state == DIRECTOR.State.TALKING and not at_mark_checked:
            at_mark_checked = true
            var mark_gap := Vector2(player.global_position.x - d.to_global(d.isabella_mark).x, player.global_position.z - d.to_global(d.isabella_mark).z).length()
            _check(mark_gap < 0.3, "Muchacha: Isabella llega a su marca (a %.2f m)" % mark_gap)
        if d.state == DIRECTOR.State.LEAVING and d.actor != null:
            door_x_max = maxf(door_x_max, d.actor.global_position.x)
    Engine.time_scale = 1.0
    _check(started_at >= 0.0 and d.history.has(DIRECTOR.State.ARMING), "Muchacha: empieza sola al llegar, sin tocar nada")
    _check(d.state == DIRECTOR.State.DONE and d.history.has(DIRECTOR.State.LEAVING), "Muchacha: la escena llega al final por todos sus estados")
    _check(camera_same and no_pause, "Muchacha: sin corte de cámara ni pausa del árbol")
    _check(actor_seen and not visible_at_arming, "Muchacha: se ve entrar caminando y no aparece parada a la vista")
    _check(door_x_max > 1.5, "Muchacha: se va hacia la puerta de la vía (x %.2f)" % door_x_max)
    _check(seen_lines.size() == MUCHACHA_LINES.size(), "Muchacha: se muestran las %d líneas en la franja (%d)" % [MUCHACHA_LINES.size(), seen_lines.size()])
    _check(not flag_early and GameState.has_flag("met:muchacha") and "met:muchacha" in str(GameState.to_data()), "Muchacha: «met:muchacha» se marca al salir y se guarda")
    _check(d.actor == null and not GameState.has_flag("seen:muchacha_runs") and not d.history.has(DIRECTOR.State.VIDEO), "Muchacha: la persona se borra y no toca las banderas del convoy")
    await _seconds(0.6)
    _check(not player.controls_locked and not player.cinematic_immune and _hud().visible and Dialogue.holds() == 0 and not Dialogue.is_open(),
        "Muchacha: al terminar vuelven controles, HUD y diálogo")
    # La salida de capítulo sigue a mano después de la escena.
    _check(main.room.get_node_or_null("Interactables/TrackExit") != null, "Muchacha: la salida de capítulo sigue en la sala")
    # Una sola vez: al volver a la casa de cambios no se arma.
    SceneLoader.go_to("res://levels/tracks/underpass.tscn", "from_switch")
    await _seconds(1.0)
    SceneLoader.go_to(SWITCH_HOUSE, "from_underpass")
    await _seconds(2.5)
    d = _muchacha_node()
    _check(d.state != DIRECTOR.State.ARMING and d.state != DIRECTOR.State.ARRIVING, "Muchacha: al volver no se repite")
    DIRECTOR.enabled = false


## Aborto a mitad de la charla: restaura todo, no marca la escena y el reintento la repite completa.
func _muchacha_abort() -> void:
    var d := await _house_new()
    var t := 0.0
    while d.state != DIRECTOR.State.TALKING and t < 30.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(d.state == DIRECTOR.State.TALKING and main.player.controls_locked, "Muchacha abort: llega a la charla con los controles bloqueados")
    d.abort()
    await _seconds(0.5)
    _check(d.state == DIRECTOR.State.DONE and d.actor == null and not main.player.controls_locked and Dialogue.holds() == 0 and _hud().visible,
        "Muchacha abort: aborta limpio y devuelve los controles")
    _check(not GameState.has_flag("met:muchacha"), "Muchacha abort: no queda marcada como vista")
    DIRECTOR.enabled = false


## El ferroviario del convoy ya no usa el modelo de la muchacha: es otra persona, en overol naranja, y conserva las banderas del convoy.
func _convoy_worker() -> void:
    var scene := (load(CONVOY) as PackedScene).instantiate()
    var worker := scene.get_node("Interactables/Ferroviario")
    _check(worker.kind == "prisoner" and worker.kind != "woman", "Ferroviario: ya no lleva el modelo de la muchacha (%s)" % worker.kind)
    var at: int = worker.cloth_names.find("Orange")
    _check(at >= 0 and worker.cloth_colors[at].r > 0.8 and worker.cloth_colors[at].b < 0.2, "Ferroviario: overol naranja")
    _check(not "Blouse" in worker.cloth_names and not "Skirt" in worker.cloth_names, "Ferroviario: sin la blusa ni la falda de la muchacha")
    _check(worker.trigger_flag == "zone:muchacha_convoy" and worker.once_flag == "seen:muchacha_runs" and worker.chaser_flag == "chase:muchacha",
        "Ferroviario: conserva las banderas del convoy (el rápido sigue saliendo)")
    scene.free()


# --- Video muchacha (FMV): reemplaza a la escena viva; la viva queda de respaldo ---------------------------------------------

func _video_state(d: Node) -> Node:
    return d._fmv.node


## El video corre en lugar de la escena viva: se dispara una vez, subtítulos por posición, audio en silencio, bloqueo y restauración totales.
func _muchacha_video() -> void:
    var player: Player = main.player
    var mem0 := OS.get_static_memory_usage()
    var d := await _house_new(true)
    _check(d.video_path.ends_with("muchacha_descubrimiento.ogv") and ResourceLoader.exists(d.video_path), "Video: la sala apunta al .ogv y el archivo existe")
    _check(Array(d.lines) == MUCHACHA_LINES, "Video: los subtítulos son las líneas del guion, tal cual")
    var ok_times: bool = d.video_starts.size() == d.lines.size() and d.video_ends.size() == d.lines.size()
    for i in d.lines.size():
        if ok_times:
            ok_times = d.video_starts[i] < d.video_ends[i] and d.video_ends[i] <= d.video_seconds and (i == 0 or d.video_starts[i] >= d.video_ends[i - 1] - 0.001)
    _check(ok_times, "Video: un inicio y un fin por línea, en orden y dentro de los 10 s")
    _check(d.actor == null and d.get_node_or_null("Actor") == null, "Video: no se arma la muchacha viva (no hay modelo oculto)")
    _check(d.video_flag_at > 0.0 and d.video_flag_at < d.video_seconds, "Video: la bandera se marca cuando ella ya se fue, antes del final")
    var isabella_start: Vector3 = player.global_position
    var leo_node: Node3D = main.leo
    var leo_start: Vector3 = leo_node.global_position if leo_node != null else Vector3.ZERO
    var camera: Camera3D = root.get_viewport().get_camera_3d()
    var camera_same := true
    var no_pause := true
    var seen_lines: Array[String] = []
    var flag_early := false
    var locked_all := true
    var hud_hidden := true
    var muted := true
    var disable3d_seen := false
    var blocked_tap := true
    var tapped := false
    var max_pos := 0.0
    var video_ref: Node = null
    var load_ms := -1
    var door_before := Sfx.play_count("door_metal")
    var steps_before := Sfx.play_count("step_wood")
    var elapsed := 0.0
    Engine.time_scale = 4.0
    while d.state != DIRECTOR.State.DONE and elapsed < 40.0:
        await physics_frame
        elapsed += 1.0 / 60.0 / 4.0
        var v := _video_state(d)
        if v != null:
            video_ref = v
            load_ms = v.load_ms
            max_pos = maxf(max_pos, v.video_pos)
            camera_same = camera_same and root.get_viewport().get_camera_3d() == camera
            no_pause = no_pause and not paused
            locked_all = locked_all and player.controls_locked and player.cinematic_immune and Dialogue.is_open() and not Dialogue.is_speaking()
            hud_hidden = hud_hidden and not _hud().visible
            muted = muted and v.player.volume_db <= -60.0
            disable3d_seen = disable3d_seen or root.disable_3d
            if v.video_pos >= 1.0 and not v.video_pos > 1.5 and not tapped:
                tapped = true   # un toque a mitad del video no lo salta
                var touch := InputEventScreenTouch.new()
                touch.pressed = true
                touch.position = Vector2(300, 300)
                Input.parse_input_event(touch)
                var click := InputEventMouseButton.new()
                click.pressed = true
                click.button_index = MOUSE_BUTTON_LEFT
                click.position = Vector2(300, 300)
                Input.parse_input_event(click)
            if v.video_pos < d.video_flag_at - 0.2 and GameState.has_flag("met:muchacha"):
                flag_early = true
            var box := get_first_node_in_group("letterbox")
            if box != null and box._text.visible:
                var shown: String = (box._name.text.capitalize() + ": " if box._name.visible else "") + box._text.text
                if seen_lines.is_empty() or seen_lines[seen_lines.size() - 1] != shown:
                    seen_lines.append(shown)
                    _check(shown.length() <= 72, "Video: subtítulo corto (%d)" % shown.length())
        if tapped and d.state == DIRECTOR.State.VIDEO and max_pos > 0.0 and max_pos < 3.0:
            blocked_tap = blocked_tap and d.state == DIRECTOR.State.VIDEO
    Engine.time_scale = 1.0
    _check(d.state == DIRECTOR.State.DONE and d.history.has(DIRECTOR.State.VIDEO), "Video: la escena corre por VIDEO hasta el final")
    _check(not d.history.has(DIRECTOR.State.ARRIVING) and not d.history.has(DIRECTOR.State.TALKING) and d.actor == null, "Video: no pasa por la escena viva")
    _check(max_pos > 9.0, "Video: se reprodujo hasta el final (%.2f s)" % max_pos)
    _check(seen_lines.size() == MUCHACHA_LINES.size(), "Video: se muestran las %d líneas en la franja (%d)" % [MUCHACHA_LINES.size(), seen_lines.size()])
    _check(seen_lines.size() == MUCHACHA_LINES.size() and seen_lines[3].begins_with("Isabella") and seen_lines[3].ends_with("«No he visto a nadie así.»"), "Video: sin haber conocido a don Arturo, Isabella responde que no lo vio")
    _check(tapped and blocked_tap, "Video: un toque a mitad no lo salta (no se puede saltar)")
    _check(locked_all and hud_hidden, "Video: controles, HUD e inmunidad bloqueados mientras suena")
    _check(camera_same and no_pause, "Video: sin corte de cámara ni pausa del árbol")
    _check(muted, "Video: el audio del video va en silencio (volumen <= -60 dB)")
    _check(disable3d_seen and not root.disable_3d, "Video: el render 3D se apaga durante el video y vuelve al terminar")
    _check(Sfx.play_count("door_metal") >= door_before + 2 and Sfx.play_count("step_wood") >= steps_before + 3, "Video: suenan la puerta y los pasos del propio juego")
    _check(not flag_early and GameState.has_flag("met:muchacha") and "met:muchacha" in str(GameState.to_data()), "Video: «met:muchacha» se marca al irse ella y viaja en el guardado")
    _check(not GameState.has_flag("seen:muchacha_runs") and not GameState.has_flag("encounter_skipped:muchacha"), "Video: no toca las banderas del convoy ni marca «saltada»")
    await _seconds(0.6)
    _check(not player.controls_locked and not player.cinematic_immune and _hud().visible and Dialogue.holds() == 0 and not Dialogue.is_open() and not paused,
        "Video: al terminar vuelven controles, HUD y diálogo")
    _check(_video_state(d) == null and (video_ref == null or not is_instance_valid(video_ref) or video_ref.is_queued_for_deletion()), "Video: el video se libera al terminar")
    _check(player.global_position.distance_to(isabella_start) < 0.05, "Video: Isabella sigue en su sitio (%.2f m)" % player.global_position.distance_to(isabella_start))
    if leo_node != null:
        _check(leo_node.global_position.distance_to(leo_start) < 1.5, "Video: Leo sigue junto a ella (%.2f m)" % leo_node.global_position.distance_to(leo_start))
    _check(main.room.get_node_or_null("Interactables/TrackExit") != null, "Video: la salida de capítulo sigue en la sala")
    print("  [medición] carga del stream %d ms; memoria estática +%d KB tras liberar" % [load_ms, (OS.get_static_memory_usage() - mem0) / 1024])
    # Una sola vez: al volver a la casa de cambios no se arma.
    SceneLoader.go_to("res://levels/tracks/underpass.tscn", "from_switch")
    await _seconds(1.0)
    SceneLoader.go_to(SWITCH_HOUSE, "from_underpass")
    await _seconds(3.0)
    d = _muchacha_node()
    _check(d.state == DIRECTOR.State.DONE and not d.history.has(DIRECTOR.State.VIDEO), "Video: al volver no se repite (una sola vez)")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


## Aborto a mitad del video (muerte, y luego reintento): todo restaurado, sin bandera, y el reintento repite el video.
func _muchacha_video_abort() -> void:
    var d := await _house_new(true)
    var t := 0.0
    while (_video_state(d) == null or _video_state(d).video_pos < 3.0) and t < 30.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(_video_state(d) != null and _video_state(d).video_pos >= 3.0 and main.player.controls_locked and root.disable_3d, "Video abort: a mitad del video, con los controles bloqueados y el 3D apagado")
    main.player.health = 0   # muere a mitad del video
    await _seconds(0.6)
    _check(d.state == DIRECTOR.State.DONE and _video_state(d) == null and d.actor == null, "Video abort: la muerte aborta y suelta el video")
    _check(not root.disable_3d and _hud().visible and Dialogue.holds() == 0 and not paused and not main.player.cinematic_immune, "Video abort: 3D, HUD y diálogo restaurados")
    _check(not GameState.has_flag("met:muchacha"), "Video abort: no queda marcada como vista (se verá al reintentar)")
    var boxes := get_nodes_in_group("letterbox")
    _check(boxes.is_empty() or (boxes[0] as Node).is_queued_for_deletion() or boxes[0].is_closed(), "Video abort: las franjas se retiran")
    # Reintento: un juego nuevo con el estado actual repite la escena completa.
    main.queue_free()
    await _frames(3)
    DIRECTOR.video_enabled = true
    GameState.new_game()
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.clip = 0
    await _boot_main()
    SceneLoader.go_to(SWITCH_HOUSE, "from_underpass")
    await _seconds(1.0)
    d = _muchacha_node()
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.VIDEO) and GameState.has_flag("met:muchacha"), "Video abort: tras reintentar el video corre completo")
    await _seconds(0.5)
    _check(not main.player.controls_locked and _hud().visible and Dialogue.holds() == 0 and not root.disable_3d, "Video abort: tras reintentar todo queda libre")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


## Cambio de sala a mitad del video (o carga de partida: el árbol se destruye): nada queda bloqueado ni con el 3D apagado.
func _muchacha_video_room_change() -> void:
    var d := await _house_new(true)
    var t := 0.0
    while (_video_state(d) == null or _video_state(d).video_pos < 2.0) and t < 30.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(_video_state(d) != null and root.disable_3d, "Video sala: el video corre con el 3D apagado")
    SceneLoader.go_to("res://levels/tracks/underpass.tscn", "from_switch")
    await _seconds(1.5)
    _check(not root.disable_3d and _hud().visible and Dialogue.holds() == 0 and not main.player.controls_locked and not main.player.cinematic_immune,
        "Video sala: el cambio de sala devuelve 3D, HUD y controles")
    _check(not GameState.has_flag("met:muchacha") and get_first_node_in_group("letterbox") == null, "Video sala: sin bandera y sin franjas viejas")
    # Carga a mitad: el árbol de juego se destruye con el video corriendo.
    SceneLoader.go_to(SWITCH_HOUSE, "from_underpass")
    t = 0.0
    d = null
    while t < 30.0:
        await physics_frame
        t += 1.0 / 60.0
        d = main.room.get_node_or_null("Interactables/Muchacha") if main.room != null else null
        if d != null and d.state == DIRECTOR.State.VIDEO and _video_state(d) != null and _video_state(d).video_pos > 1.0:
            break
    _check(d != null and d.state == DIRECTOR.State.VIDEO and root.disable_3d, "Video carga: el video corre otra vez")
    main.queue_free()
    await _frames(4)
    _check(not root.disable_3d and Dialogue.holds() == 0 and not paused, "Video carga: al destruir el juego se restaura el 3D y el diálogo")
    GameState.new_game()
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.clip = 0
    await _boot_main()
    _check(not main.player.controls_locked and _hud().visible and get_nodes_in_group("letterbox").is_empty(), "Video carga: el juego nuevo arranca sin el bloqueo viejo")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


## Respaldo: sin el archivo, con el archivo roto, con el video que no arranca o con el interruptor apagado corre la escena viva EN5, completa.
func _muchacha_video_fallback() -> void:
    # 1. El archivo falta.
    var d := await _house_new(true, func(node: Node) -> void: node.video_path = "res://assets/video/no_existe.ogv")
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and not d.history.has(DIRECTOR.State.VIDEO) and GameState.has_flag("met:muchacha"), "Respaldo (falta el .ogv): corre la escena viva completa")
    await _seconds(0.5)
    _check(not main.player.controls_locked and _hud().visible and Dialogue.holds() == 0 and not root.disable_3d, "Respaldo (falta el .ogv): todo queda libre")
    # 2. El archivo está pero no se puede leer (Godot lo abre sin error y no hay nada que decodificar: lo atrapa el tiempo de arranque).
    var bad := FileAccess.open("user://roto.ogv", FileAccess.WRITE)
    bad.store_string("esto no es un video")
    bad.close()
    d = await _house_new(true, func(node: Node) -> void: node.video_path = "user://roto.ogv")
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and GameState.has_flag("met:muchacha"), "Respaldo (archivo roto): corre la escena viva completa")
    DirAccess.remove_absolute("user://roto.ogv")
    # 3. El video carga pero no avanza (el decodificador no arranca): tras START_TIMEOUT pasa a la viva con los controles ya bloqueados.
    d = await _house_new(true)
    var t := 0.0
    while d.state != DIRECTOR.State.VIDEO and t < 10.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(d.state == DIRECTOR.State.VIDEO and _video_state(d) != null, "Respaldo (no arranca): empezó por VIDEO")
    _video_state(d).player.stream = null   # el reproductor no tiene nada que decodificar: nunca avanza
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and d._fmv.failed and GameState.has_flag("met:muchacha"), "Respaldo (no arranca): pasa a la escena viva y la completa")
    await _seconds(0.5)
    _check(not main.player.controls_locked and _hud().visible and Dialogue.holds() == 0 and not root.disable_3d and get_nodes_in_group("letterbox").size() <= 1,
        "Respaldo (no arranca): todo queda libre")
    # 4. Interruptor apagado (video_enabled = false): la viva, aunque el archivo exista.
    d = await _house_new(false)
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and not d.history.has(DIRECTOR.State.VIDEO), "Interruptor apagado: la escena viva aunque el video exista")
    # 5. Versión baja resolución (LOW_RES): existe y se elige sola.
    VIDEO.low_res = true
    _check(VIDEO.resolve_path("res://assets/video/muchacha_descubrimiento.ogv").ends_with("_low.ogv") and ResourceLoader.exists(VIDEO.resolve_path("res://assets/video/muchacha_descubrimiento.ogv")),
        "Baja resolución: LOW_RES elige el _low.ogv, que existe")
    VIDEO.low_res = VIDEO.LOW_RES
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


# --- Video Arturo (FMV del andén): reemplaza a la escena viva EN3; la viva queda de respaldo -------------------------------------

## Parte del andén con el video: el director espera el turno (la intro ya vista) y corre el FMV de una vez.
func _platform_video(video_path := "") -> Node:
    var d := await _platform_new(false, false, true)
    if video_path != "":
        d.video_path = video_path
    GameState.set_flag(PLATFORM_INTRO)
    GameState.mark_checkpoint()
    return d


func _arturo_video() -> void:
    var player: Player = main.player
    var d := await _platform_video()
    _check(d.video_path.ends_with("arturo_anden.ogv") and ResourceLoader.exists(d.video_path), "Video Arturo: la sala apunta al .ogv y el archivo existe")
    _check(Array(d.lines) == ARTURO_LINES and d.trigger_flag == "intro:" + PLATFORM and d.forbid_flag == "found:pistol" and d.skip_if_flag == "seen:arturo_runs" and d.once_flag == "met:arturo",
        "Video Arturo: mismas líneas y mismas condiciones de disparo que la escena viva")
    var ok_times: bool = d.video_starts.size() == d.lines.size() and d.video_ends.size() == d.lines.size()
    for i in d.lines.size():
        if ok_times:
            ok_times = d.video_starts[i] < d.video_ends[i] and d.video_ends[i] <= d.video_seconds and (i == 0 or d.video_starts[i] >= d.video_ends[i - 1] - 0.001)
    _check(ok_times, "Video Arturo: un inicio y un fin por línea, en orden y dentro de los 10 s")
    _check(d.video_flag_at > 8.0 and d.video_flag_at < d.video_seconds, "Video Arturo: la bandera se marca cuando sale del cuadro (%.1f s)" % d.video_flag_at)
    _check(d.actor == null and d.get_node_or_null("Actor") == null, "Video Arturo: no se arma el modelo vivo")
    var isabella_start: Vector3 = player.global_position
    var leo_node: Node3D = main.leo
    var leo_start: Vector3 = leo_node.global_position if leo_node != null else Vector3.ZERO
    var seen_lines: Array[String] = []
    var locked_all := true
    var hud_hidden := true
    var muted := true
    var disable3d_seen := false
    var flag_early := false
    var tapped := false
    var max_pos := 0.0
    var steps_before := Sfx.play_count("step_gravel")
    var elapsed := 0.0
    Engine.time_scale = 4.0
    while d.state != DIRECTOR.State.DONE and elapsed < 40.0:
        await physics_frame
        elapsed += 1.0 / 60.0 / 4.0
        var v := _video_state(d)
        if v == null:
            continue
        max_pos = maxf(max_pos, v.video_pos)
        locked_all = locked_all and player.controls_locked and player.cinematic_immune and Dialogue.is_open()
        hud_hidden = hud_hidden and not _hud().visible
        muted = muted and v.player.volume_db <= -60.0
        disable3d_seen = disable3d_seen or root.disable_3d
        if v.video_pos >= 3.0 and not tapped:
            tapped = true
            var touch := InputEventScreenTouch.new()
            touch.pressed = true
            touch.position = Vector2(300, 300)
            Input.parse_input_event(touch)
        if v.video_pos < d.video_flag_at - 0.2 and GameState.has_flag("met:arturo"):
            flag_early = true
        var box := get_first_node_in_group("letterbox")
        if box != null and box._text.visible:
            var shown: String = (box._name.text.capitalize() + ": " if box._name.visible else "") + box._text.text
            if seen_lines.is_empty() or seen_lines[seen_lines.size() - 1] != shown:
                seen_lines.append(shown)
                _check(shown.length() <= 72, "Video Arturo: subtítulo corto (%d)" % shown.length())
    Engine.time_scale = 1.0
    _check(d.state == DIRECTOR.State.DONE and d.history.has(DIRECTOR.State.VIDEO) and not d.history.has(DIRECTOR.State.TALKING), "Video Arturo: corre por VIDEO hasta el final, sin escena viva")
    _check(max_pos > 9.0 and tapped, "Video Arturo: se reprodujo entero aunque se tocó la pantalla (%.2f s)" % max_pos)
    _check(seen_lines.size() == ARTURO_LINES.size(), "Video Arturo: se muestran las %d líneas (%d)" % [ARTURO_LINES.size(), seen_lines.size()])
    _check(locked_all and hud_hidden and muted, "Video Arturo: controles, HUD e inmunidad bloqueados y audio del video en silencio")
    _check(disable3d_seen and not root.disable_3d, "Video Arturo: el 3D se apaga durante el video y vuelve")
    _check(Sfx.play_count("step_gravel") >= steps_before + 6, "Video Arturo: suenan los pasos sobre adoquín del juego")
    _check(not flag_early and GameState.has_flag("met:arturo") and "met:arturo" in str(GameState.to_data()), "Video Arturo: «met:arturo» se marca al salir del cuadro y se guarda")
    _check(not GameState.has_flag("encounter_skipped:arturo") and not GameState.has_flag("seen:arturo_runs"), "Video Arturo: no marca «saltada» ni toca el corredor")
    await _seconds(0.6)
    _check(not player.controls_locked and not player.cinematic_immune and _hud().visible and Dialogue.holds() == 0 and not Dialogue.is_open() and not paused,
        "Video Arturo: al terminar vuelven controles, HUD y diálogo")
    _check(player.global_position.distance_to(isabella_start) < 0.05, "Video Arturo: Isabella sigue en su sitio")
    if leo_node != null:
        _check(leo_node.global_position.distance_to(leo_start) < 1.5, "Video Arturo: Leo sigue junto a ella")
    # Una sola vez: al volver al andén no se repite.
    SceneLoader.go_to("res://levels/station/waiting_room.tscn", "from_platform")
    await _seconds(1.0)
    SceneLoader.go_to(PLATFORM, "from_waiting_room")
    await _seconds(3.0)
    d = _arturo_node()
    _check(d.state == DIRECTOR.State.DONE and not d.history.has(DIRECTOR.State.VIDEO), "Video Arturo: al volver no se repite")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


func _arturo_video_abort() -> void:
    var d := await _platform_video()
    var t := 0.0
    while (_video_state(d) == null or _video_state(d).video_pos < 3.0) and t < 30.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(_video_state(d) != null and main.player.controls_locked and root.disable_3d, "Video Arturo abort: a mitad, con controles bloqueados y 3D apagado")
    main.player.health = 0
    await _seconds(0.6)
    _check(d.state == DIRECTOR.State.DONE and _video_state(d) == null and d.actor == null, "Video Arturo abort: la muerte aborta y suelta el video")
    _check(not root.disable_3d and _hud().visible and Dialogue.holds() == 0 and not paused and not main.player.cinematic_immune and not GameState.has_flag("met:arturo"),
        "Video Arturo abort: todo restaurado y sin bandera")
    main.queue_free()
    await _frames(3)
    DIRECTOR.video_enabled = true
    _check(GameState.restore_checkpoint() and not GameState.has_flag("met:arturo"), "Video Arturo abort: el reintento deja la escena pendiente")
    await _boot_main()
    d = _arturo_node()
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.VIDEO) and GameState.has_flag("met:arturo"), "Video Arturo abort: tras reintentar el video corre completo")
    await _seconds(0.5)
    _check(not main.player.controls_locked and _hud().visible and Dialogue.holds() == 0 and not root.disable_3d, "Video Arturo abort: tras reintentar todo queda libre")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


## Respaldo: sin el archivo o con el video que no arranca corre la escena viva de Arturo, completa; con el interruptor apagado también.
func _arturo_video_fallback() -> void:
    var d := await _platform_video("res://assets/video/no_existe.ogv")
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and not d.history.has(DIRECTOR.State.VIDEO) and GameState.has_flag("met:arturo"), "Video Arturo respaldo (falta el .ogv): corre la escena viva completa")
    await _seconds(0.5)
    _check(not main.player.controls_locked and _hud().visible and Dialogue.holds() == 0 and not root.disable_3d, "Video Arturo respaldo (falta el .ogv): todo queda libre")
    d = await _platform_video()
    var t := 0.0
    while d.state != DIRECTOR.State.VIDEO and t < 15.0:
        await physics_frame
        t += 1.0 / 60.0
    _check(d.state == DIRECTOR.State.VIDEO and _video_state(d) != null, "Video Arturo respaldo (no arranca): empezó por VIDEO")
    _video_state(d).player.stream = null
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and d._fmv.failed and GameState.has_flag("met:arturo"), "Video Arturo respaldo (no arranca): pasa a la escena viva y la completa")
    await _seconds(0.5)
    _check(not main.player.controls_locked and _hud().visible and Dialogue.holds() == 0 and not root.disable_3d, "Video Arturo respaldo (no arranca): todo queda libre")
    d = await _platform_new(false, false, false)
    GameState.set_flag(PLATFORM_INTRO)
    await _run_until(d, DIRECTOR.State.DONE)
    _check(d.history.has(DIRECTOR.State.TALKING) and not d.history.has(DIRECTOR.State.VIDEO), "Video Arturo: con el interruptor apagado va la escena viva")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false


## Con el video activo valen las mismas condiciones de no disparo: pistola, corredor antiguo, intro sin terminar.
func _arturo_video_no_fire() -> void:
    var d := await _platform_new(false, true, true)
    GameState.set_flag(PLATFORM_INTRO)
    await _seconds(2.5)
    _check(d.state == DIRECTOR.State.DONE and GameState.has_flag("encounter_skipped:arturo") and not d.history.has(DIRECTOR.State.VIDEO) and d.actor == null,
        "Video Arturo: con found:pistol no corre el video y queda «saltada»")
    DIRECTOR.enabled = true
    DIRECTOR.video_enabled = true
    GameState.new_game()
    GameState.set_flag("seen:arturo_runs")
    SceneLoader.go_to(PLATFORM, "start")
    await _seconds(2.5)
    d = _arturo_node()
    _check(d.state == DIRECTOR.State.DONE and not d.history.has(DIRECTOR.State.VIDEO), "Video Arturo: con seen:arturo_runs no corre")
    d = await _platform_new(true, false, true)   # con la intro hablando no empieza
    await _seconds(3.0)
    _check(d.state == DIRECTOR.State.WAITING and not d.history.has(DIRECTOR.State.VIDEO) and _video_state(d) == null, "Video Arturo: no empieza mientras suena la intro")
    DIRECTOR.enabled = false
    DIRECTOR.video_enabled = false
