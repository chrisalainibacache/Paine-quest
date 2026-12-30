extends RefCounted
## Formas de lo que salta con un golpe o un disparo: gota de sangre, astilla y soplo de polvo. Antes eran cuadrados planos (se notaba en
## cuanto se veía de cerca). Se dibujan una vez, al primer uso, y las comparten todas las salpicaduras.

const SIZE := 32
static var _made := {}


## Material de una partícula con la forma `kind` («gota», «astilla» o «polvo»), que gira con el ángulo de cada partícula.
static func material(kind: String, color: Color) -> StandardMaterial3D:
    var look := StandardMaterial3D.new()
    look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    look.albedo_color = color
    look.albedo_texture = shape(kind)
    look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    look.billboard_keep_scale = true
    return look


static func shape(kind: String) -> Texture2D:
    if not _made.has(kind):
        var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
        for y in SIZE:
            for x in SIZE:
                image.set_pixel(x, y, Color(1, 1, 1, _solid(kind, Vector2(x + 0.5, y + 0.5) / SIZE * 2.0 - Vector2.ONE)))
        image.generate_mipmaps()
        _made[kind] = ImageTexture.create_from_image(image)
    return _made[kind]


## Cuánto tapa el punto `p` (de -1 a 1) en cada forma.
static func _solid(kind: String, p: Vector2) -> float:
    match kind:
        "gota":   # cabeza redonda abajo y cola que se afina hacia arriba
            var head := 1.0 - (p - Vector2(0.0, 0.42)).length() / 0.46
            var width := 0.4 * clampf((p.y + 0.95) / 1.4, 0.0, 1.0)
            var tail := (1.0 - absf(p.x) / maxf(width, 0.01)) if p.y > -0.95 and p.y < 0.45 else -1.0
            return clampf(maxf(head, tail) * 5.0, 0.0, 1.0)
        "astilla":   # cuatro lados disparejos
            var inside := 1.0
            for side: Vector3 in [Vector3(0.95, 0.3, 0.62), Vector3(-0.8, 0.6, 0.7), Vector3(-0.35, -0.94, 0.5), Vector3(0.7, -0.71, 0.66)]:
                inside = minf(inside, side.z - Vector2(side.x, side.y).dot(p))
            return clampf(inside * 12.0, 0.0, 1.0)
    return pow(clampf(1.0 - p.length(), 0.0, 1.0), 1.5) * 0.55   # polvo
