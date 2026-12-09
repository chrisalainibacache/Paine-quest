extends Node3D
## Puesta en escena del acercamiento a un cuerpo (corpse_loot.gd): luz dramática propia (foco frío de ventana + brasa
## cálida que parpadea), polvo en el aire, viñeta, grano y barras de cine. Todo se arma por código y se borra al terminar.

const KEY_COLOR := Color(0.62, 0.72, 1.0)
const RIM_COLOR := Color(1.0, 0.52, 0.22)
const BAR_HEIGHT := 0.085

var _key: SpotLight3D
var _rim: OmniLight3D
var _layer: CanvasLayer
var _bars: Array[ColorRect] = []
var _flash: ColorRect
var _vignette: ColorRect
var _dimmed: Dictionary = {}  # luz de la sala -> energía original
var _flicker_time := 0.0


## `focus` = punto del cuerpo que se ilumina; `away` = dirección horizontal hacia la cámara.
func setup(focus: Vector3, away: Vector3, room: Node) -> void:
    # Las luces de la sala que estén cerca se atenúan: dan un brillo plano y feo en primer plano.
    for light: Light3D in room.find_children("*", "Light3D", true, false):
        if light.get_parent() == self or light.global_position.distance_to(focus) > 3.2:
            continue
        _dimmed[light] = light.light_energy
        light.light_energy *= 0.15
    var side := away.cross(Vector3.UP).normalized()
    # Foco principal: frío, alto y de lado (como entrando por el tragaluz), con sombra sobre el ladrillo.
    _key = SpotLight3D.new()
    _key.light_color = KEY_COLOR
    _key.light_energy = 1.5
    _key.spot_range = 8.0
    _key.spot_angle = 24.0
    _key.spot_attenuation = 0.8
    _key.shadow_enabled = true
    _key.shadow_bias = 0.04
    add_child(_key)
    _key.global_position = focus + away * 1.6 + side * 1.3 + Vector3.UP * 2.3
    _key.look_at(focus + Vector3.UP * 0.35, Vector3.UP)
    # Contraluz cálido bajo, desde atrás del cuerpo: recorta la silueta.
    _rim = OmniLight3D.new()
    _rim.light_color = RIM_COLOR
    _rim.light_energy = 0.9
    _rim.omni_range = 3.2
    add_child(_rim)
    _rim.global_position = focus - away * 0.7 - side * 0.9 + Vector3.UP * 0.8
    _build_dust(focus, away)
    _build_overlay()


func _build_dust(focus: Vector3, away: Vector3) -> void:
    var dust := CPUParticles3D.new()
    dust.amount = 50
    dust.lifetime = 7.0
    dust.preprocess = 7.0
    dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    dust.emission_box_extents = Vector3(1.4, 0.9, 1.4)
    dust.direction = Vector3(0.3, 0.2, 0.1)
    dust.spread = 180.0
    dust.initial_velocity_min = 0.02
    dust.initial_velocity_max = 0.09
    dust.gravity = Vector3(0, -0.01, 0)
    dust.scale_amount_min = 0.4
    dust.scale_amount_max = 1.1
    var quad := QuadMesh.new()
    quad.size = Vector2(0.012, 0.012)
    var round_texture := GradientTexture2D.new()
    round_texture.fill = GradientTexture2D.FILL_RADIAL
    round_texture.fill_from = Vector2(0.5, 0.5)
    round_texture.fill_to = Vector2(0.5, 0.0)
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
    round_texture.gradient = gradient
    round_texture.width = 32
    round_texture.height = 32
    var material := StandardMaterial3D.new()
    material.albedo_texture = round_texture
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(0.95, 0.92, 0.8, 0.55)
    quad.material = material
    dust.mesh = quad
    add_child(dust)
    dust.global_position = focus + away * 0.9 + Vector3.UP * 0.6


func _build_overlay() -> void:
    _layer = CanvasLayer.new()
    _layer.layer = 55
    add_child(_layer)
    var root := Control.new()
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _layer.add_child(root)
    # Viñeta oscura + grano de película (un solo shader, sin leer la pantalla: barato en el Redmi).
    _vignette = ColorRect.new()
    _vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
    _vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var shader := Shader.new()
    shader.code = """shader_type canvas_item;
uniform float strength = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
    vec2 d = UV - vec2(0.5);
    d.x *= 0.85;
    float v = smoothstep(0.28, 0.82, length(d));
    float grain = (hash(floor(UV * vec2(900.0, 500.0)) + floor(TIME * 24.0)) - 0.5) * 0.06;
    COLOR = vec4(0.02, 0.0, 0.0, clamp(v * 0.9 * strength + abs(grain) * strength, 0.0, 1.0));
}"""
    var shader_material := ShaderMaterial.new()
    shader_material.shader = shader
    _vignette.material = shader_material
    root.add_child(_vignette)
    # Barras de cine arriba y abajo.
    for top in [true, false]:
        var bar := ColorRect.new()
        bar.color = Color.BLACK
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
        bar.anchor_bottom = 0.0 if top else 1.0
        bar.anchor_top = 0.0 if top else 1.0
        bar.offset_top = 0.0
        bar.offset_bottom = 0.0
        root.add_child(bar)
        _bars.append(bar)
    # Destello rojo (al coger el arma).
    _flash = ColorRect.new()
    _flash.set_anchors_preset(Control.PRESET_FULL_RECT)
    _flash.color = Color(0.5, 0.0, 0.0, 0.0)
    _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(_flash)


## Las barras y la viñeta entran suavemente.
func fade_in(time: float) -> void:
    var height := get_viewport().get_visible_rect().size.y * BAR_HEIGHT
    var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    for i in _bars.size():
        var bar := _bars[i]
        if i == 0:
            tween.tween_property(bar, "offset_bottom", height, time)
        else:
            tween.tween_property(bar, "offset_top", -height, time)
    tween.tween_method(func(v: float) -> void: (_vignette.material as ShaderMaterial).set_shader_parameter("strength", v), 0.0, 1.0, time)


func fade_out(time: float) -> void:
    var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    for i in _bars.size():
        if i == 0:
            tween.tween_property(_bars[i], "offset_bottom", 0.0, time)
        else:
            tween.tween_property(_bars[i], "offset_top", 0.0, time)
    tween.tween_method(func(v: float) -> void: (_vignette.material as ShaderMaterial).set_shader_parameter("strength", v), 1.0, 0.0, time)
    tween.tween_property(_flash, "color:a", 0.0, time)


## Pulso rojo corto (latido) al agarrar el arma.
func pulse(power: float = 0.35) -> void:
    var tween := create_tween()
    tween.tween_property(_flash, "color:a", power, 0.08)
    tween.tween_property(_flash, "color:a", 0.0, 0.5)


func _process(delta: float) -> void:
    # La brasa cálida parpadea como una bombilla mala.
    _flicker_time += delta
    if _rim:
        var n := sin(_flicker_time * 23.0) * 0.5 + sin(_flicker_time * 7.3) * 0.5
        _rim.light_energy = 0.9 + n * 0.35 + (randf() - 0.5) * 0.15


## Restaura las luces de la sala y borra todo.
func finish() -> void:
    for light: Variant in _dimmed:
        if is_instance_valid(light):
            (light as Light3D).light_energy = _dimmed[light]
    _dimmed.clear()
    queue_free()
