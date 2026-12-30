extends Node
## Fondos prerenderizados (modo Moderno): si existen imágenes en
## assets/backgrounds/<sala>/<Cámara>.png, la sala se muestra como en RE3:
## una "foto" por cámara fija y los personajes en 3D encima. La geometría de la
## sala sigue ahí (choques y oclusión) pero se pinta con la imagen (shader de
## proyección). Se instala como hijo de la sala y se quita al volver a Retro.

const SHADER := preload("res://shaders/prerendered_projection.gdshader")
const DIR := "res://assets/backgrounds/%s/"
const IMAGE_ASPECT := 1680.0 / 720.0
## El brillo elegido se aplica como exposición: es luz (lineal) y no color de pantalla, por eso la potencia. Pedirlo como ajuste de color le
## agrega al teléfono una pasada de pantalla completa en cada cuadro, y el lienzo de atrás otra más.
const BRIGHTNESS_POWER := 2.1

var room: Room
var _material: ShaderMaterial
var _textures := {}
var _saved_overrides := {}
var _hidden := []
var _shadow_lights := []
var _env_node: WorldEnvironment
var _saved_env: Environment
var _backdrop: MeshInstance3D   # la imagen detrás de todo, donde la sala no tiene geometría
var _camera: Camera3D
var _projecting := false
var _brightness := 1.0


## Deja la sala con o sin fondo prerenderizado según el modo.
static func sync(target: Room, modern: bool, brightness: float) -> void:
    var existing := target.get_node_or_null("PrerenderedBackground")
    if existing:
        existing.teardown()
        target.remove_child(existing)
        existing.free()
    if not modern or not has_backgrounds(target):
        return
    var node: Node = load("res://systems/prerendered_background.gd").new()
    node.name = "PrerenderedBackground"
    target.add_child(node)
    node.setup(target, brightness)


static func has_backgrounds(target: Room) -> bool:
    var dir := DIR % target.scene_file_path.get_file().get_basename()
    for zone: Node in target.find_children("*", "CameraZone", true, false):
        if ResourceLoader.exists(dir + zone.name + ".png"):
            return true
    return false


func setup(target: Room, brightness: float) -> void:
    room = target
    var dir := DIR % room.scene_file_path.get_file().get_basename()
    for zone: Node in room.find_children("*", "CameraZone", true, false):
        if ResourceLoader.exists(dir + zone.name + ".png"):
            _textures[zone.name] = load(dir + zone.name + ".png")
    _material = ShaderMaterial.new()
    _material.shader = SHADER
    _material.set_shader_parameter("image_aspect", IMAGE_ASPECT)
    _brightness = brightness
    _env_node = room.get_node_or_null("Environment") as WorldEnvironment
    _backdrop = MeshInstance3D.new()
    _backdrop.name = "Backdrop"
    _backdrop.mesh = QuadMesh.new()
    _backdrop.material_override = _material
    _backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _backdrop.visible = false
    add_child(_backdrop)
    get_viewport().size_changed.connect(_update_aspect)
    _update_aspect()
    _check_camera()


## Cada cuadro: si cambió la cámara, cambia la imagen. Una cámara sin imagen
## (p. ej. de una escena guionada) vuelve la sala al render en vivo.
func _process(_delta: float) -> void:
    _check_camera()


func _check_camera() -> void:
    var camera := get_viewport().get_camera_3d()
    if camera == _camera:
        return
    _camera = camera
    var zone_name := String(camera.get_parent().name) if camera and camera.get_parent() else ""
    var texture: Texture2D = _textures.get(zone_name)
    if texture == null:
        _set_projecting(false)
        return
    _material.set_shader_parameter("background", texture)
    _hang_backdrop(camera)
    _set_projecting(true)


func _set_projecting(on: bool) -> void:
    if on == _projecting:
        return
    _projecting = on
    _backdrop.visible = on
    if not on:
        _restore()
        return
    _project_geometry(room)
    # Luces: solo iluminan a los personajes; sin sombras (no se verían).
    for light: Light3D in room.find_children("*", "Light3D", true, false):
        if light.shadow_enabled:
            _shadow_lights.append(light)
            light.shadow_enabled = false
    # Ambiente neutro: la imagen ya trae su tono final.
    if _env_node:
        _saved_env = _env_node.environment
        var env := _saved_env.duplicate() as Environment
        env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
        env.tonemap_exposure = pow(_brightness, BRIGHTNESS_POWER)
        env.glow_enabled = false
        env.adjustment_enabled = false
        env.background_mode = Environment.BG_COLOR
        env.background_color = Color.BLACK
        env.set_meta("photo", true)
        _env_node.environment = env


## Al fondo de lo que ve la cámara y más ancha que el cuadro: qué pedazo de la imagen va en cada punto lo decide la pantalla, no la tela.
func _hang_backdrop(camera: Camera3D) -> void:
    var away := camera.far * 0.95
    (_backdrop.mesh as QuadMesh).size = Vector2.ONE * away * 8.0
    _backdrop.global_transform = camera.global_transform.translated_local(Vector3.FORWARD * away)


func teardown() -> void:
    _restore()
    if get_viewport() and get_viewport().size_changed.is_connected(_update_aspect):
        get_viewport().size_changed.disconnect(_update_aspect)


## Devuelve la sala al render en vivo (materiales, letreros, sombras, ambiente).
func _restore() -> void:
    # Los nodos pueden haberse liberado entre tanto (un infectado que murió): se recorre sin tipar para que
    # Godot no falle al asignar una instancia ya liberada.
    for key in _saved_overrides:
        if is_instance_valid(key):
            (key as GeometryInstance3D).material_override = _saved_overrides[key]
    _saved_overrides.clear()
    for item in _hidden:
        if is_instance_valid(item):
            (item as Node3D).visible = true
    _hidden.clear()
    for item in _shadow_lights:
        if is_instance_valid(item):
            (item as Light3D).shadow_enabled = true
    _shadow_lights.clear()
    if _env_node and is_instance_valid(_env_node) and _saved_env:
        _env_node.environment = _saved_env
    _saved_env = null


## Todo lo fijo de la sala pasa a mostrar la imagen; lo que se mueve o se
## recoge (infectados, ítems, fuego) sigue en 3D normal.
func _project_geometry(node: Node) -> void:
    if node == self or node.name in ["Enemies", "Interactables"] or node is GPUParticles3D or node is CPUParticles3D:
        return
    if node is Label3D or node is Sprite3D:
        if (node as Node3D).visible:
            (node as Node3D).visible = false
            _hidden.append(node)
    elif node is GeometryInstance3D:
        var geo := node as GeometryInstance3D
        _saved_overrides[geo] = geo.material_override
        geo.material_override = _material
    for i in node.get_child_count(true):
        _project_geometry(node.get_child(i, true))


## Muestra solo un pedazo de la imagen, para acercarse a algo (levels/kit/camera_push.gd). Entero: centro (0,5; 0,5) y tamaño 1.
func crop(center: Vector2, amount: float) -> void:
    _material.set_shader_parameter("crop_center", center)
    _material.set_shader_parameter("crop", amount)


func _update_aspect() -> void:
    var size := get_viewport().get_visible_rect().size
    if size.y > 0.0:
        _material.set_shader_parameter("screen_aspect", size.x / size.y)
