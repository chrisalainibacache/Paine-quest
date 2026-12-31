extends Interactable
## Moribundo: persona mordida que todavía habla (infected.gd con start_state «dying»; va como hijo «Survivor» del infectado).
## Respira, tose y, al HABLAR, dice sus líneas, entrega su ítem (una sola vez), dice las de su muerte y deja caer la cabeza.
## Pasado `rise_after_s` (o cuando existe `rise_flag`, solo si ya habló) llama a turn() y se levanta como infectado.

## Id corto: la bandera «talked:<id>» recuerda que ya habló aunque se recargue la sala.
@export var survivor_id := ""
@export var lines: PackedStringArray = []
@export var death_lines: PackedStringArray = []
## Si falta esta bandera dice `unknown_lines` en vez de `lines` (p. ej. Rojas pregunta por Fuentes y no se habló con él).
@export var known_flag := ""
@export var unknown_lines: PackedStringArray = []
## Id de data/items/<id>.tres que entrega al hablar ("" = nada).
@export var gives_item := ""
@export var gives_amount := 1
@export var gives_flag := ""
## Balas en el cargador del arma que entrega (-1 = lleno). Fuentes dice «quedan cinco cartuchos».
@export var gives_clip := -1
@export var rise_after_s := 20.0
@export var rise_flag := ""
## Huesos donde se ve la mordida (heridas de Z11 que siguen al hueso y se conservan al levantarse).
@export var wound_bones: PackedStringArray = []
## Modelo de infectado que mientras habla se ve como persona (piel y ropa limpias); al levantarse recupera su aspecto de infectado.
@export var civil := false
## Escena con la conversación completa (LiveCue): reemplaza a `lines` y en ella muere; después solo se dice la última de `death_lines`.
@export var scene: NodePath
## La escena termina con él levantando la cabeza: se pone de pie apenas vuelve el control, sin esperar `rise_after_s`.
@export var scene_rises := false

const BREATH_HZ := 0.35
## Cuánto sube y baja el pecho (radianes): sutil.
const BREATH_ANGLE := 0.035
const HEAD_FALL_TIME := 1.5
const HEAD_FALL_ANGLE := 0.75
const COUGH_MIN := 6.0
const COUGH_MAX := 10.0
const LOOK := preload("res://levels/kit/civilian_look.gd")
const POSE := preload("res://actors/enemies/corpse_pose.gd")
## Mientras habla levanta la cara hacia Isabella: cuánto puede girar, cuánto tarda y a qué altura están los ojos de ella (agachada).
const LOOK_MAX := 1.0
const LOOK_TIME := 0.6
const LOOK_HEIGHT := 1.05

var _body: Infected
var _skeleton: Skeleton3D
var _chest := -1
var _chest_base := Quaternion.IDENTITY
var _neck := -1
var _neck_base := Quaternion.IDENTITY
var _head := -1
var _head_base := Quaternion.IDENTITY
var _neck_axis := Vector3.RIGHT
var _look := 0.0
var _listener: Player
var _time := 0.0
var _cough := 8.0
var _fall := -1.0
var _countdown := -1.0
var _busy := false
var _dead := false
## Materiales de ojos que se oscurecen mientras es persona (se restauran en finish(): ojos lechosos solo tras turn()).
var _eyes: Array = []   # [MeshInstance3D, superficie, material original]
## Brazos al soltar la herida: {hueso: [giro apretando, giro suelto]} (solo la pose sit_leg).
var _arms: Dictionary = {}


func _init() -> void:
    prompt = "HABLAR"
    reach = 1.6


func _ready() -> void:
    super()
    set_process(false)


func has_talked() -> bool:
    return GameState.has_flag(_talked_flag())


func can_interact() -> bool:
    return _body != null and _body.state == Infected.State.DYING and not _dead and not _busy


## Lo llama el infectado al entrar en DYING: busca los huesos y deja la respiración andando.
func begin(body: Infected, skeleton: Skeleton3D) -> void:
    _body = body
    _skeleton = skeleton
    _cough = randf_range(COUGH_MIN, COUGH_MAX)
    if skeleton != null:
        _chest = skeleton.find_bone("Chest")
        _neck = skeleton.find_bone("Neck")
        _head = skeleton.find_bone("Head")
        if _chest >= 0:
            _chest_base = skeleton.get_bone_pose_rotation(_chest)
        if _neck >= 0:
            _neck_base = skeleton.get_bone_pose_rotation(_neck)
        if _head >= 0:
            _head_base = skeleton.get_bone_pose_rotation(_head)
        if body.corpse_pose == "sit_leg":
            var loose := POSE.loose_arms(skeleton, body.model)
            for bone: String in loose:
                _arms[bone] = [skeleton.get_bone_pose_rotation(skeleton.find_bone(bone)), loose[bone]]
    if civil:
        _look_alive()
    _eyes_normal()
    set_process(true)
    _add_wounds.call_deferred()


func interact(player: Player) -> void:
    if _busy or _dead:
        return
    _busy = true
    var item: ItemData = null
    if not gives_item.is_empty() and not GameState.has_flag(_given_flag()):
        item = load("res://data/items/%s.tres" % gives_item) as ItemData
        # Nunca se pierde lo que entrega: si no cabe todo, primero hay que hacer espacio.
        if item != null and GameState.inventory.space_for(item) < gives_amount:
            await Dialogue.say(["Quiere darme algo y no me cabe. Primero tengo que hacer espacio."])
            _busy = false
            return
    var known := known_flag.is_empty() or unknown_lines.is_empty() or GameState.has_flag(known_flag)
    var cue := get_node_or_null(scene) as LiveCue
    var filmed := cue != null and cue.enabled and not cue.was_seen()
    if filmed:
        if not await cue.play():
            _busy = false
            return
        _dead = true   # ya murió ahí: queda con la cabeza caída
        _fall = HEAD_FALL_TIME
    # Mientras conversan los dos siguen vivos: él respira y la mira, ella se agacha con el arma abajo (el mensaje pausa todo lo demás).
    process_mode = Node.PROCESS_MODE_ALWAYS
    if not filmed:
        _listener = player
    if player != null and not filmed:
        # Junto a quien está en el suelo se agacha; de pie o agachada, le mira la cara.
        var face := _skeleton.global_transform * _skeleton.get_bone_global_pose(_head).origin if _head >= 0 else Vector3.INF
        player.begin_talk(_body.corpse_pose != "sit_seat", face)
    if not filmed:
        await Dialogue.say(Array(lines if known else unknown_lines))
    if item != null:
        GameState.set_flag(_given_flag())
        GameState.inventory.add(item, gives_amount)
        if gives_clip >= 0 and item.kind == ItemData.Kind.WEAPON and item.weapon != null:
            # Cargador con menos balas que el máximo: queda guardado por arma (GameState.equip lo lee al equiparla).
            GameState.clips[item.id] = mini(gives_clip, item.weapon.clip_size)
        Sfx.play("pickup", null, -4.0)
        var said := ["Recogí: %s." % (item.display_name + item.amount_text(gives_amount))]
        if item.kind == ItemData.Kind.WEAPON and GameState.equipped == null:
            GameState.equipped = item
            GameState.clip = int(GameState.clips.get(item.id, item.weapon.clip_size))
            if player != null:
                player.combat.sync_from_state()
            said.append("Está cargada. La llevo lista: mantén APUNTAR y toca DISPARAR.")
        await Dialogue.say(said)
    if not gives_flag.is_empty():
        GameState.set_flag(gives_flag)
    GameState.set_flag(_talked_flag())
    if filmed and scene_rises:
        process_mode = Node.PROCESS_MODE_INHERIT
        _busy = false
        _body.turn()
        return
    # Muere a la vista: la cabeza cae mientras se leen las últimas líneas.
    if not filmed:
        _dead = true
        _fall = 0.0
    await Dialogue.say(Array(death_lines.slice(-1) if filmed else death_lines))
    process_mode = Node.PROCESS_MODE_INHERIT
    _countdown = rise_after_s
    _busy = false


func _process(delta: float) -> void:
    if _body == null or _skeleton == null or _body.state != Infected.State.DYING:
        return
    _time += delta
    if not _dead:
        _breathe()
        _look = move_toward(_look, 1.0 if _listener != null else 0.0, delta / LOOK_TIME)
        _pose_head(smoothstep(0.0, 1.0, _look), 0.0)
        _cough -= delta
        if _cough <= 0.0 and not get_tree().paused:
            _cough = randf_range(COUGH_MIN, COUGH_MAX)
            Sfx.play("cough_man", _body.global_position + Vector3.UP * 0.8, -9.0, 0.05)
    elif _fall >= 0.0:
        _fall += delta
        _drop_head()
    if _countdown >= 0.0:
        _countdown -= delta
        # rise_flag solo cuenta si ya habló: nunca se pierde lo que entrega.
        if _countdown <= 0.0 or (not rise_flag.is_empty() and GameState.has_flag(rise_flag)):
            _countdown = -1.0
            _body.turn()


## El pecho sube y baja a 0,35 Hz (giro mínimo del hueso Chest en el eje lateral del modelo).
func _breathe() -> void:
    if _chest < 0:
        return
    var angle := sin(_time * TAU * BREATH_HZ) * BREATH_ANGLE
    _skeleton.set_bone_pose_rotation(_chest, _pitch(_chest, angle) * _chest_base)


## Cuello y cabeza: `look` = cuánto mira a Isabella (0 a 1, repartido entre los dos huesos); `drop` = cuánto cae hacia adelante.
func _pose_head(look: float, drop: float) -> void:
    if _neck < 0:
        return
    _skeleton.set_bone_pose_rotation(_neck, _pitch(_neck, HEAD_FALL_ANGLE * drop) * _neck_base)
    if _head < 0:
        return
    _skeleton.set_bone_pose_rotation(_head, _head_base)
    if look <= 0.001 or not is_instance_valid(_listener):
        return
    _aim_face(_neck, 0.55 * look)
    _aim_face(_head, look)


## Gira `bone` para acercar la cara a los ojos de Isabella (`share` = qué parte del ángulo que falta).
func _aim_face(bone: int, share: float) -> void:
    var head := _skeleton.get_bone_global_pose(_head)
    var ahead := (_skeleton.global_basis.inverse() * _body.model.global_basis * Vector3.BACK).normalized()
    var face := (head.basis * _skeleton.get_bone_global_rest(_head).basis.inverse() * ahead).normalized()
    var eyes := _skeleton.global_transform.affine_inverse() * (_listener.global_position + Vector3.UP * LOOK_HEIGHT)
    var goal := (eyes - head.origin).normalized()
    var angle := minf(face.angle_to(goal), LOOK_MAX) * share
    var axis := face.cross(goal)
    if axis.length() < 0.001 or angle < 0.001:
        return
    var parent := _skeleton.get_bone_parent(bone)
    var parent_basis := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
    var local_axis := (parent_basis.inverse() * axis.normalized()).normalized()
    _skeleton.set_bone_pose_rotation(bone, Quaternion(local_axis, angle) * _skeleton.get_bone_pose_rotation(bone))


## La cabeza cae hacia adelante en HEAD_FALL_TIME segundos y queda ahí; las manos sueltan lo que apretaban.
func _drop_head() -> void:
    if _neck < 0:
        return
    var u := smoothstep(0.0, 1.0, clampf(_fall / HEAD_FALL_TIME, 0.0, 1.0))
    _pose_head(smoothstep(0.0, 1.0, _look) * (1.0 - u), u)
    for bone: String in _arms:
        _skeleton.set_bone_pose_rotation(_skeleton.find_bone(bone), (_arms[bone][0] as Quaternion).slerp(_arms[bone][1], u))
    if _chest >= 0:
        _skeleton.set_bone_pose_rotation(_chest, _chest_base)   # el pecho deja de moverse


## Giro hacia adelante del modelo (eje +X del modelo) expresado en el espacio local del hueso.
func _pitch(bone: int, angle: float) -> Quaternion:
    var model := _body.model
    var axis_skeleton := (_skeleton.global_basis.inverse() * model.global_basis * Vector3.RIGHT).normalized()
    var parent := _skeleton.get_bone_parent(bone)
    var parent_basis := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
    return Quaternion((parent_basis.inverse() * axis_skeleton).normalized(), angle)


## Piel y ropa de persona sobre un modelo de infectado (civilian_look.gd). Guarda lo que tapa para devolverlo en finish().
func _look_alive() -> void:
    for mi: MeshInstance3D in _body.model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh != null:
            for i in mi.mesh.get_surface_count():
                _eyes.append([mi, i, mi.get_surface_override_material(i)])
        mi.material_overlay = null   # las manchas de infectado (InfectedGore.dress) vuelven solas en turn()
    # Las personas de las escenas y don Lucho ya vienen con piel y ropa de persona; la cara de muerto entra en finish().
    if not _skeleton.has_meta("biped") and _body.data.turned_skins.is_empty():
        LOOK.dress(_body.model, PackedStringArray(), PackedColorArray())


## Ojos de persona (no lechosos) en los modelos que traen un material «Eye» propio.
func _eyes_normal() -> void:
    for mi: MeshInstance3D in _body.model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var source := mi.get_active_material(i) as StandardMaterial3D
            if source != null and source.resource_name == "Eye" and not civil:   # con `civil` ya los puso _look_alive()
                var material := source.duplicate() as StandardMaterial3D
                material.albedo_color = Color(0.42, 0.34, 0.3)
                _eyes.append([mi, i, mi.get_surface_override_material(i)])
                mi.set_surface_override_material(i, material)


## Mordidas visibles en los huesos pedidos (si el modelo las acepta: infected_wounds.gd).
func _add_wounds() -> void:
    if _body == null or _skeleton == null or not is_instance_valid(_body):
        return
    var forward := Vector3(sin(_body.model.global_rotation.y), 0.0, cos(_body.model.global_rotation.y))
    for bone_name in wound_bones:
        var bone := _skeleton.find_bone(bone_name)
        if bone < 0:
            continue
        var at := (_skeleton.global_transform * _skeleton.get_bone_global_pose(bone)).origin
        InfectedGore.wound(_body, at + forward * 0.05, at + forward * 0.6)


## Se levanta como infectado: la pose fija, el equipo en posición de mundo y las manchas de la pose sentada se quitan.
func finish() -> void:
    set_process(false)
    process_mode = Node.PROCESS_MODE_INHERIT
    _dead = true
    for entry: Array in _eyes:
        if is_instance_valid(entry[0]):
            (entry[0] as MeshInstance3D).set_surface_override_material(entry[1], entry[2])
    _eyes.clear()
    for mesh: MeshInstance3D in _body.model.find_children("*", "MeshInstance3D", true, false) if not _body.data.turned_skins.is_empty() else []:
        for i in mesh.mesh.get_surface_count():
            var material := mesh.get_active_material(i) as BaseMaterial3D
            if material != null and _body.data.turned_skins.has(material.resource_name):
                var name_ := material.resource_name
                material = material.duplicate()
                material.albedo_texture = _body.data.turned_skins[name_]
                mesh.set_surface_override_material(i, material)
    if _skeleton != null:
        _skeleton.reset_bone_poses()
    for child in _body.get_children():
        if child.has_meta("sit_gear"):
            child.queue_free()


func _talked_flag() -> String:
    return "talked:" + survivor_id


func _given_flag() -> String:
    return "dying_gave:" + survivor_id
