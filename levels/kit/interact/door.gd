class_name Door
extends Interactable
## Puerta a otra sala. Puede pedir una llave (se abre una vez y queda abierta
## para siempre, de los dos lados si comparten `lock_id`). Sin `target_room`
## es una puerta que no se puede usar (solo muestra `locked_text`).

@export_file("*.tscn") var target_room: String = ""
@export var target_spawn: String = ""
## Llave necesaria (vacío = no tiene llave).
@export var key_item: ItemData
## Identificador compartido por los dos lados de la puerta.
@export var lock_id: String = ""
@export_multiline var locked_text: String = "Está cerrada con llave."
## Texto bajo la flecha (vacío = el nombre de la sala a la que lleva).
@export var marker_text: String = ""
## Tipo de material explícito para seleccionar sonidos; no se infiere del nombre.
@export var metal_door: bool = false
## Atajo que se habilita desde un solo lado; ambas puertas comparten lock_id.
@export var one_way: bool = false
## Bloqueo por una bandera de puzzle (código, fusibles o palancas).
@export var requires_flag: bool = false
## true en el lado desde el que se puede abrir por primera vez.
@export var one_way_origin: bool = true
@export_multiline var one_way_locked_text: String = "Solo se puede abrir desde el otro lado."

## Nombre de cada sala (para el letrero de las puertas).
const LABELS := {
    "platform": "ANDÉN NORTE", "waiting_room": "SALA DE ESPERA", "ticket_office": "BOLETERÍA",
    "service_corridor": "PASILLO DE SERVICIO", "storeroom": "BODEGA", "south_platform": "ANDÉN SUR",
    "oficina_jefe": "OFICINA DEL JEFE", "banos": "BAÑOS", "sala_maquinas": "SALA DE MÁQUINAS", "cabina_senales": "CABINA DE SEÑALES",
    "track_north": "LA VÍA", "derailed_train": "TREN DESCARRILADO", "wagon_interior": "INTERIOR DEL VAGÓN",
    "convoy_side": "COSTADO DEL CONVOY", "underpass": "PASO BAJO NIVEL", "switch_house": "CASA DE CAMBIOS",
    "bridge": "PUENTE DEL MAIPO", "checkpoint": "CONTROL MILITAR", "field": "POTRERO",
    "station": "ESTACIÓN DE BUIN", "warehouse": "BODEGA AGRÍCOLA", "vineyard": "VIÑA", "shed": "GALPÓN",
    "sala_locomotora": "SALA DE LA LOCOMOTORA", "galpon_carga": "GALPÓN DE CARGA", "pasarela_convoy": "PASARELA DEL CONVOY",
    "cuarto_drenaje": "CUARTO DE DRENAJE",
    "patio_herramientas": "PATIO DE HERRAMIENTAS", "maestranza_oficina": "ADMINISTRACIÓN", "maestranza_cuarentena_tomas": "CUARENTENA DE TOMÁS",
    "maestranza_cuarto_herramientas": "CUARTO DE HERRAMIENTAS", "maestranza_fosa": "FOSA DE MANTENIMIENTO", "patio_maniobras": "PATIO DE MANIOBRAS",
    "nos_atrio": "ATRIO DE RECEPCIÓN", "nos_laboratorio_humedo": "LABORATORIO HÚMEDO", "nos_archivo": "ARCHIVO CLÍNICO", "nos_sala_muestras": "SALA DE MUESTRAS",
    "nos_enfermeria": "ENFERMERÍA", "nos_quirofano": "QUIRÓFANO", "nos_mortuorio": "MORTUORIO", "nos_camara_fria": "CÁMARA FRIGORÍFICA",
    "nos_celdas": "GALERÍA DE CELDAS", "nos_control_contencion": "CONTROL DE CONTENCIÓN", "nos_transferencia": "PASILLO DE TRANSFERENCIA",
    "nos_anden_vagon": "ANDÉN DEL VAGÓN", "nos_pasillo_tecnico": "PASILLO TÉCNICO", "nos_preaislamiento": "PREAISLAMIENTO", "nos_sala_aislamiento": "SALA DE AISLAMIENTO",
    "canal_riego": "CANAL DE RIEGO", "caseta_bomba": "CASETA DE BOMBAS", "patio_cosecha": "PATIO DE COSECHA", "pasarela_vina": "PASARELA DE LA VIÑA",
    "maestranza_acceso": "ACCESO A LA MAESTRANZA", "maestranza_guardia": "PUESTO DE GUARDIA",
    "maestranza_enfermeria": "ENFERMERÍA", "maestranza_taller": "TALLER DE MANTENIMIENTO",
    "maestranza_vestuario": "VESTUARIO", "maestranza_pasillo_cuarentena": "PASILLO DE CUARENTENA",
    "maestranza_puesto_sanitario": "PUESTO SANITARIO",
}
const MARKER_COLOR := Color(1.0, 0.82, 0.35)
const LOCKED_COLOR := Color(0.95, 0.35, 0.3)

var _marker: Node3D
var _beacon_parts: Array[MeshInstance3D] = []
var _marker_label: Label3D
var _marker_arrow: Label3D


func _init() -> void:
    prompt = "ABRIR"


func _ready() -> void:
    super._ready()
    _build_beacon()
    _build_marker()


## Baliza de la puerta (siempre visible, sin decir adónde lleva): anillo de luz en el piso y una columna tenue de luz.
## Ámbar suave si se puede pasar; rojiza si está trancada. Así una puerta se distingue de un muro desde cualquier cámara.
func _build_beacon() -> void:
    var column := MeshInstance3D.new()
    column.name = "BeaconColumn"
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.42
    cylinder.bottom_radius = 0.5
    cylinder.height = 2.3
    cylinder.radial_segments = 12
    column.mesh = cylinder
    column.position = Vector3(0.0, 1.15, 0.0)
    column.material_override = _beacon_material(0.16)
    column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(column)
    var ring := MeshInstance3D.new()
    ring.name = "BeaconRing"
    var disc := CylinderMesh.new()
    disc.top_radius = 0.95
    disc.bottom_radius = 0.95
    disc.height = 0.02
    disc.radial_segments = 20
    ring.mesh = disc
    ring.position = Vector3(0.0, 0.03, 0.0)
    ring.material_override = _beacon_material(0.42)
    ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(ring)
    _beacon_parts = [column, ring]
    var pulse := create_tween().set_loops()
    pulse.tween_property(column, "scale", Vector3(1.0, 1.0, 1.0) * 1.06, 0.9).set_trans(Tween.TRANS_SINE)
    pulse.tween_property(column, "scale", Vector3(1.0, 1.0, 1.0) * 0.94, 0.9).set_trans(Tween.TRANS_SINE)
    var beacon_timer := Timer.new()
    beacon_timer.wait_time = 0.5
    beacon_timer.autostart = true
    beacon_timer.timeout.connect(_refresh_beacon)
    add_child(beacon_timer)
    _refresh_beacon()


func _beacon_material(alpha: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    material.albedo_color = Color(1.0, 0.8, 0.4, alpha)
    return material


func _refresh_beacon() -> void:
    var one_way_blocked := one_way and not one_way_origin and not GameState.has_flag(_one_way_flag())
    var key_blocked := key_item != null and not GameState.has_flag("unlocked:" + _lock_key()) and not GameState.inventory.has_id(key_item.id)
    var flag_blocked := requires_flag and not GameState.has_flag("unlocked:" + _lock_key())
    var blocked := one_way_blocked or key_blocked or flag_blocked or target_room.is_empty()
    for part: MeshInstance3D in _beacon_parts:
        var material := part.material_override as StandardMaterial3D
        if material != null:
            var alpha := material.albedo_color.a
            material.albedo_color = Color(1.0, 0.3, 0.25, alpha) if blocked else Color(1.0, 0.8, 0.4, alpha)


## Nombre de la sala a la que lleva una ruta (vacío si no está en la lista).
static func label_for(room_path: String) -> String:
    return LABELS.get(room_path.get_file().get_basename(), "")


## Flecha que flota sobre la puerta y letrero con adónde lleva: así se ve a dónde ir
## (también a través de vagones y muros). Las puertas de vuelta no llevan flecha.
func _build_marker() -> void:
    if target_room.is_empty() or prompt == "VOLVER":
        return
    _marker = Node3D.new()
    _marker.name = "Marker"
    _marker.position = Vector3(0.0, 2.3, 0.0)
    add_child(_marker)
    # La flecha es un símbolo ▼ (siempre nítido, aunque la cámara mire desde arriba).
    _marker_arrow = Label3D.new()
    _marker_arrow.text = "▼"
    _marker_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _marker_arrow.no_depth_test = true
    _marker_arrow.fixed_size = true
    _marker_arrow.pixel_size = 0.0011
    _marker_arrow.font_size = 64
    _marker_arrow.outline_size = 14
    _marker.add_child(_marker_arrow)
    _marker_label = Label3D.new()
    _marker_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    _marker_label.no_depth_test = true
    _marker_label.fixed_size = true
    _marker_label.pixel_size = 0.0011
    _marker_label.font_size = 34
    _marker_label.outline_size = 12
    _marker_label.position = Vector3(0.0, 0.4, 0.0)
    _marker.add_child(_marker_label)
    var bob := _marker.create_tween().set_loops()
    bob.tween_property(_marker, "position:y", 2.42, 0.6).set_trans(Tween.TRANS_SINE)
    bob.tween_property(_marker, "position:y", 2.18, 0.6).set_trans(Tween.TRANS_SINE)
    var timer := Timer.new()
    timer.wait_time = 0.4
    timer.autostart = true
    timer.timeout.connect(_refresh_marker)
    add_child(timer)
    _refresh_marker()


## Amarilla si se puede pasar; roja con "CON LLAVE" si falta la llave.
func _refresh_marker() -> void:
    if _marker == null:
        return
    # Ajuste del jugador: por defecto no se muestran flechas ni letreros (el nodo existe, pero oculto).
    _marker.visible = GameSettings.get_door_markers()
    var one_way_blocked := one_way and not one_way_origin and not GameState.has_flag(_one_way_flag())
    var key_blocked := key_item != null and not GameState.has_flag("unlocked:" + _lock_key()) \
            and not GameState.inventory.has_id(key_item.id)
    var flag_blocked := requires_flag and not GameState.has_flag("unlocked:" + _lock_key())
    var blocked := one_way_blocked or key_blocked or flag_blocked
    var color := LOCKED_COLOR if blocked else MARKER_COLOR
    _marker_arrow.modulate = color
    _marker_arrow.outline_modulate = Color(0.05, 0.04, 0.03)
    _marker_label.modulate = color
    _marker_label.outline_modulate = Color(0.05, 0.04, 0.03)
    if one_way_blocked:
        _marker_label.text = "SOLO DESDE EL OTRO LADO"
    elif key_blocked:
        _marker_label.text = "CON LLAVE"
    else:
        _marker_label.text = marker_text if not marker_text.is_empty() else label_for(target_room)


func is_locked() -> bool:
    if one_way and not GameState.has_flag(_one_way_flag()):
        return true
    return (key_item != null and not GameState.has_flag("unlocked:" + _lock_key())) \
            or (requires_flag and not GameState.has_flag("unlocked:" + _lock_key()))


func _is_metal_door() -> bool:
    return metal_door


func _play_locked_sound() -> void:
    Sfx.play("gate_chain" if _is_metal_door() else "locked", global_position, -3.0)


func _play_open_sound() -> void:
    Sfx.play("door_metal" if _is_metal_door() else "door", global_position, -2.0)


func interact(_player: Player) -> void:
    if one_way and not GameState.has_flag(_one_way_flag()):
        if not one_way_origin:
            _play_locked_sound()
            await Dialogue.say([one_way_locked_text])
            return
        GameState.set_flag(_one_way_flag())
    if requires_flag and not GameState.has_flag("unlocked:" + _lock_key()):
        _play_locked_sound()
        await Dialogue.say([locked_text])
        return
    if is_locked():
        if key_item != null and GameState.inventory.has_id(key_item.id):
            GameState.set_flag("unlocked:" + _lock_key())
            Sfx.play("unlock", null, -3.0)
            if _all_key_locks_unlocked(key_item):
                GameState.inventory.take(key_item, 1)
                await Dialogue.say(["Usé: %s." % key_item.display_name, "Ya no necesito esta llave."])
            else:
                await Dialogue.say(["Usé: %s." % key_item.display_name])
        else:
            _play_locked_sound()
            await Dialogue.say([locked_text])
            return
    if target_room.is_empty():
        _play_locked_sound()
        await Dialogue.say([locked_text])
        return
    _play_open_sound()
    # Sin await: esta puerta se borra junto con la sala al cambiar.
    SceneLoader.go_to(target_room, target_spawn)


func _lock_key() -> String:
    return lock_id if not lock_id.is_empty() else GameState.node_key(self)


func _one_way_flag() -> String:
    return "one_way_open:" + _lock_key()



func _all_key_locks_unlocked(item: ItemData) -> bool:
    if item.lock_ids.is_empty():
        return false
    for required_lock: String in item.lock_ids:
        if not GameState.has_flag("unlocked:" + required_lock):
            return false
    return true
