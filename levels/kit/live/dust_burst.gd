extends Node3D
## Polvo y piedras de un golpe contra el suelo. Todo depende solo de los segundos desde el golpe (`burst`), como el resto de la escena.
## En escena.json: {"polvo": segundo_del_plano, "radio": metros}; lo arma live_prop.gd y lo mueve live_troupe.gd.

const PUFFS := 34
const STONES := 46

var _puffs: Array[MeshInstance3D] = []
var _puff_way: PackedVector3Array = []
var _puff_size: PackedFloat32Array = []
var _stones := MultiMeshInstance3D.new()
var _stone_way: PackedVector3Array = []
var _stone_size: PackedFloat32Array = []
var _stone_turn: PackedVector3Array = []


func build(radius: float) -> void:
    var random := RandomNumberGenerator.new()
    random.seed = 23
    var texture := _cloud()
    for i in PUFFS:
        var angle := TAU * (i + random.randf()) / PUFFS
        _puff_way.append(Vector3(cos(angle), random.randf_range(0.10, 0.62), sin(angle)) * radius * random.randf_range(0.45, 1.0))
        _puff_size.append(random.randf_range(0.55, 1.05))
        var puff := MeshInstance3D.new()
        puff.mesh = QuadMesh.new()
        var smoke := StandardMaterial3D.new()
        smoke.albedo_texture = texture
        smoke.albedo_color = Color(0.46, 0.41, 0.37)
        smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        smoke.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        smoke.billboard_keep_scale = true
        smoke.roughness = 1.0
        smoke.metallic_specular = 0.0
        smoke.cull_mode = BaseMaterial3D.CULL_DISABLED
        smoke.uv1_offset = Vector3(random.randf(), 0.0, 0.0) * 0.0
        puff.material_override = smoke
        puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(puff)
        _puffs.append(puff)
    var rock := SphereMesh.new()   # pocas caras: piedra partida
    rock.radius = 0.5
    rock.height = 0.8
    rock.radial_segments = 5
    rock.rings = 2
    var grey := StandardMaterial3D.new()
    grey.albedo_color = Color(0.17, 0.155, 0.15)
    grey.roughness = 0.95
    _stones.material_override = grey
    _stones.multimesh = MultiMesh.new()
    _stones.multimesh.transform_format = MultiMesh.TRANSFORM_3D
    _stones.multimesh.mesh = rock
    _stones.multimesh.instance_count = STONES
    add_child(_stones)
    for i in STONES:
        var angle := random.randf() * TAU
        var flat := random.randf_range(0.7, 2.3) * radius
        _stone_way.append(Vector3(cos(angle) * flat, random.randf_range(1.2, 3.9), sin(angle) * flat))
        _stone_size.append(random.randf_range(0.018, 0.05) * (2.0 if i % 9 == 0 else 1.0))
        _stone_turn.append(Vector3(random.randfn(), random.randfn(), random.randfn()).normalized() * random.randf_range(3.0, 11.0))
    visible = false


func burst(since: float) -> void:
    visible = since > 0.0 and since < 6.0
    if not visible:
        return
    for i in PUFFS:
        var grown := 1.0 - exp(-since * 3.2)
        var size := _puff_size[i] * (0.35 + 1.15 * grown + 0.10 * since)
        _puffs[i].position = _puff_way[i] * Vector3(grown, grown + 0.10 * since, grown) + Vector3.UP * size * 0.30
        _puffs[i].scale = Vector3.ONE * size
        var material := _puffs[i].material_override as StandardMaterial3D
        material.albedo_color.a = 0.62 * smoothstep(0.0, 0.10, since) * exp(-maxf(since - 0.45, 0.0) * 0.95)
    for i in STONES:
        var way := _stone_way[i]
        var flight := way.y / 4.9   # hasta que vuelve al suelo; después rueda un poco y se queda
        var time := minf(since, flight)
        var at := way * time + Vector3.DOWN * 4.9 * time * time
        var after := maxf(since - flight, 0.0)
        at += Vector3(way.x, 0.0, way.z) * 0.10 * (1.0 - exp(-after * 5.0))
        at.y = maxf(at.y, 0.0) + _stone_size[i] * 0.35
        var spin := _stone_turn[i] * (time + 0.08 * (1.0 - exp(-after * 5.0)))
        _stones.multimesh.set_instance_transform(i, Transform3D(Basis(spin.normalized(), spin.length()).scaled(Vector3.ONE * _stone_size[i]), at))


## Una nube suave, dispareja en el borde.
static func _cloud() -> ImageTexture:
    var noise := FastNoiseLite.new()
    noise.seed = 7
    noise.frequency = 0.028
    noise.fractal_octaves = 4
    var image := Image.create(96, 96, true, Image.FORMAT_RGBA8)
    for y in 96:
        for x in 96:
            var away := Vector2(x - 47.5, y - 47.5).length() / 47.5
            var thick := clampf(1.0 - away - 0.32 * (0.5 + noise.get_noise_2d(x, y)), 0.0, 1.0)
            var shade := 0.82 + 0.30 * noise.get_noise_2d(x + 200.0, y)
            image.set_pixel(x, y, Color(shade, shade, shade, smoothstep(0.0, 0.55, thick)))
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)
