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

const BREATH_HZ := 0.35
## Cuánto sube y baja el pecho (radianes): sutil.
const BREATH_ANGLE := 0.035
const HEAD_FALL_TIME := 1.5
const HEAD_FALL_ANGLE := 0.75
const COUGH_MIN := 6.0
const COUGH_MAX := 10.0
const COUGH_PITCH := 1.55

var _body: Infected
var _skeleton: Skeleton3D
var _chest := -1
var _chest_base := Quaternion.IDENTITY
var _neck := -1
var _neck_base := Quaternion.IDENTITY
var _neck_axis := Vector3.RIGHT
var _time := 0.0
var _cough := 8.0
var _fall := -1.0
var _countdown := -1.0
var _busy := false
var _dead := false
## Materiales de ojos que se oscurecen mientras es persona (se restauran en finish(): ojos lechosos solo tras turn()).
var _eyes: Array = []   # [MeshInstance3D, superficie, material original]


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
        if _chest >= 0:
            _chest_base = skeleton.get_bone_pose_rotation(_chest)
        if _neck >= 0:
            _neck_base = skeleton.get_bone_pose_rotation(_neck)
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
    await Dialogue.say(Array(lines if known else unknown_lines))
    if item != null:
        GameState.set_flag(_given_flag())
        GameState.inventory.add(item, gives_amount)
        if gives_clip >= 0 and item.kind == ItemData.Kind.WEAPON and item.weapon != null:
            # Cargador con menos balas que el máximo: queda guardado por arma (GameState.equip lo lee al equiparla).
            GameState.clips[item.id] = mini(gives_clip, item.weapon.clip_size)
        Sfx.play("pickup", null, -4.0)
        var said := ["Recogí: %s." % (item.display_name + (" (%d)" % gives_amount if item.is_stackable() else ""))]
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
    _dead = true
    await Dialogue.say(Array(death_lines))
    _fall = 0.0
    _countdown = rise_after_s
    _busy = false


func _process(delta: float) -> void:
    if _body == null or _skeleton == null or _body.state != Infected.State.DYING:
        return
    _time += delta
    if not _dead:
        _breathe()
        _cough -= delta
        if _cough <= 0.0:
            _cough = randf_range(COUGH_MIN, COUGH_MAX)
            Sfx.play("hurt", _body.global_position + Vector3.UP * 0.8, -9.0, 0.08, COUGH_PITCH)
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


## La cabeza cae hacia adelante en HEAD_FALL_TIME segundos y queda ahí.
func _drop_head() -> void:
    if _neck < 0:
        return
    var u := smoothstep(0.0, 1.0, clampf(_fall / HEAD_FALL_TIME, 0.0, 1.0))
    _skeleton.set_bone_pose_rotation(_neck, _pitch(_neck, HEAD_FALL_ANGLE * u) * _neck_base)
    if _chest >= 0:
        _skeleton.set_bone_pose_rotation(_chest, _chest_base)   # el pecho deja de moverse


## Giro hacia adelante del modelo (eje +X del modelo) expresado en el espacio local del hueso.
func _pitch(bone: int, angle: float) -> Quaternion:
    var model := _body.model
    var axis_skeleton := (_skeleton.global_basis.inverse() * model.global_basis * Vector3.RIGHT).normalized()
    var parent := _skeleton.get_bone_parent(bone)
    var parent_basis := _skeleton.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
    return Quaternion((parent_basis.inverse() * axis_skeleton).normalized(), angle)


## Ojos de persona (no lechosos) en los modelos que traen un material «Eye» propio.
func _eyes_normal() -> void:
    for mi: MeshInstance3D in _body.model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var source := mi.get_active_material(i) as StandardMaterial3D
            if source != null and source.resource_name == "Eye":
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
    _dead = true
    for entry: Array in _eyes:
        if is_instance_valid(entry[0]):
            (entry[0] as MeshInstance3D).set_surface_override_material(entry[1], entry[2])
    _eyes.clear()
    if _skeleton != null:
        _skeleton.reset_bone_poses()
    for child in _body.get_children():
        if child.has_meta("sit_gear"):
            child.queue_free()


func _talked_flag() -> String:
    return "talked:" + survivor_id


func _given_flag() -> String:
    return "dying_gave:" + survivor_id
