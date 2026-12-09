extends SceneTree
## Arma la escopeta de caza (dos cañones superpuestos, culata de nogal, caja grabada) y la exporta a
## assets/weapons/shotgun.glb. Marco: boca hacia +Z, culata en -Z, ~1 m.
## Piezas de madera/metal con bordes redondeados (perfil extruido con bisel) y texturas PBR de ambientCG (CC0).
## Uso: godot --headless --path . -s res://tools/build_shotgun_model.gd
const SRC := "res://tools/shotgun_src/"

var _root: Node3D
var _wood: StandardMaterial3D
var _blued: StandardMaterial3D
var _steel: StandardMaterial3D
var _nickel: StandardMaterial3D
var _gold: StandardMaterial3D
var _rubber: StandardMaterial3D


func _init() -> void:
    _run.call_deferred()


func _tex(file: String) -> Texture2D:
    var img := Image.load_from_file(ProjectSettings.globalize_path(SRC + file))
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)


func _run() -> void:
    _root = Node3D.new()
    _root.name = "shotgun"
    _make_materials()

    # Culata de nogal: perfil lateral (z, y) suavizado, con empuñadura de pistola.
    _prism("Culata", _smooth([Vector2(0.06, 0.1), Vector2(-0.12, 0.098), Vector2(-0.2, 0.093), Vector2(-0.27, 0.088),
        Vector2(-0.286, 0.074), Vector2(-0.293, -0.066), Vector2(-0.27, -0.076), Vector2(-0.2, -0.054), Vector2(-0.12, -0.031),
        Vector2(-0.07, -0.026), Vector2(-0.045, -0.044), Vector2(-0.025, -0.064), Vector2(0.0, -0.068), Vector2(0.025, -0.05),
        Vector2(0.045, -0.018), Vector2(0.06, 0.0)], 2), 0.036, 0.011, _wood, false)
    # Plancha de goma de la culata y cantonera.
    _prism("Cantonera", [Vector2(-0.287, 0.079), Vector2(-0.296, -0.069), Vector2(-0.308, -0.067), Vector2(-0.3, 0.082)], 0.038, 0.004, _rubber, false)
    _prism("RemateEmpunadura", [Vector2(-0.03, -0.062), Vector2(0.0, -0.069), Vector2(0.026, -0.052), Vector2(0.019, -0.048), Vector2(0.0, -0.06), Vector2(-0.024, -0.057)], 0.037, 0.002, _rubber, false)

    # Caja (receptor) de acero grabado con esquinas redondeadas y lengüeta superior hacia la culata.
    _prism("Caja", _smooth([Vector2(0.0, 0.1), Vector2(0.03, 0.109), Vector2(0.19, 0.109), Vector2(0.222, 0.1), Vector2(0.226, 0.05),
        Vector2(0.2, 0.026), Vector2(0.06, 0.024), Vector2(0.02, 0.036), Vector2(-0.005, 0.07)], 1), 0.04, 0.008, _steel, true)
    _prism("Lengueta", [Vector2(-0.1, 0.1), Vector2(0.02, 0.109), Vector2(0.02, 0.1)], 0.014, 0.003, _steel, true)
    # Bloque de recámaras y cantera de los cañones.
    _prism("Recamaras", [Vector2(0.2, 0.108), Vector2(0.3, 0.106), Vector2(0.3, 0.052), Vector2(0.2, 0.05)], 0.034, 0.005, _blued, false)
    # Pasador de bisagra a ambos lados y palanca superior.
    for sx in [-1.0, 1.0]:
        _cylinder("Pasador", 0.0085, 0.003, Vector3(sx * 0.0215, 0.05, 0.19), _nickel, Vector3(0, 0, 90))
    _box("Palanca", Vector3(0.009, 0.004, 0.05), Vector3(0, 0.1115, 0.012), Vector3(6, 0, 0), _nickel)
    _box("Selector", Vector3(0.012, 0.005, 0.02), Vector3(0, 0.1115, -0.04), Vector3.ZERO, _gold)

    # Cañones superpuestos, cintilla ventilada, costilla superior, guía y bocas.
    _cylinder("CanonSuperior", 0.0138, 0.56, Vector3(0, 0.095, 0.44), _blued, Vector3(90, 0, 0), 32)
    _cylinder("CanonInferior", 0.0138, 0.56, Vector3(0, 0.066, 0.44), _blued, Vector3(90, 0, 0), 32)
    _box("Cintilla", Vector3(0.007, 0.034, 0.5), Vector3(0, 0.0805, 0.47), Vector3.ZERO, _blued)
    _box("Costilla", Vector3(0.009, 0.0035, 0.5), Vector3(0, 0.1105, 0.47), Vector3.ZERO, _blued)
    _sphere("Mira", 0.0048, Vector3(0, 0.1135, 0.712), _gold)
    _sphere("MiraMedia", 0.0032, Vector3(0, 0.1115, 0.46), _nickel)
    for y in [0.095, 0.066]:
        _cylinder("Boca", 0.0106, 0.002, Vector3(0, y, 0.7205), _rubber, Vector3(90, 0, 0), 24)
        _cylinder("Corona", 0.0146, 0.006, Vector3(0, y, 0.717), _blued, Vector3(90, 0, 0), 32)

    # Guardamonte (aro) y gatillo dorado.
    var guard := MeshInstance3D.new()
    guard.name = "Guardamonte"
    var torus := TorusMesh.new()
    torus.inner_radius = 0.032
    torus.outer_radius = 0.039
    torus.rings = 32
    torus.ring_segments = 12
    guard.mesh = torus
    guard.material_override = _blued
    guard.rotation_degrees = Vector3(0, 0, 90)
    guard.position = Vector3(0, -0.012, 0.046)
    guard.scale = Vector3(0.55, 1.0, 1.0)
    _root.add_child(guard)
    _box("Gatillo", Vector3(0.006, 0.026, 0.006), Vector3(0, 0.006, 0.052), Vector3(-18, 0, 0), _gold)

    # Antebrazo de nogal con cuadrícula suave y cierre metálico bajo los cañones.
    _prism("Antebrazo", _smooth([Vector2(0.285, 0.076), Vector2(0.56, 0.076), Vector2(0.575, 0.055), Vector2(0.55, 0.02),
        Vector2(0.5, -0.004), Vector2(0.42, -0.012), Vector2(0.34, -0.006), Vector2(0.29, 0.016), Vector2(0.278, 0.05)], 2), 0.044, 0.011, _wood, false)
    _prism("CierreAntebrazo", [Vector2(0.255, 0.046), Vector2(0.3, 0.046), Vector2(0.3, 0.03), Vector2(0.262, 0.026)], 0.02, 0.003, _nickel, false)

    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/weapons"))
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var error := doc.append_from_scene(_root, state)
    if error == OK:
        error = doc.write_to_filesystem(state, ProjectSettings.globalize_path("res://assets/weapons/shotgun.glb"))
    print("exportado: ", error)
    quit()


func _make_materials() -> void:
    _wood = StandardMaterial3D.new()
    _wood.albedo_texture = _tex("wood_color.png")
    _wood.albedo_color = Color(1.0, 0.9, 0.82)
    _wood.normal_enabled = true
    _wood.normal_texture = _tex("wood_normal.png")
    _wood.normal_scale = 0.8
    _wood.roughness_texture = _tex("wood_rough.png")
    _wood.roughness = 0.75
    _wood.metallic_specular = 0.6
    _wood.clearcoat_enabled = true
    _wood.clearcoat = 0.5
    _wood.clearcoat_roughness = 0.25
    var metal_normal := _tex("metal_normal.png")
    var metal_rough := _tex("metal_rough.png")
    _blued = _metal(Color(0.1, 0.115, 0.16), 0.45, 0.5, metal_normal, metal_rough)
    _steel = _metal(Color(0.6, 0.6, 0.64), 0.6, 0.7, metal_normal, metal_rough)
    _steel.albedo_texture = _tex("shotgun_steel.png")
    _nickel = _metal(Color(0.8, 0.8, 0.82), 0.7, 0.45, metal_normal, metal_rough)
    _gold = _metal(Color(0.9, 0.66, 0.2), 0.7, 0.4, metal_normal, metal_rough)
    _rubber = StandardMaterial3D.new()
    _rubber.albedo_color = Color(0.07, 0.065, 0.06)
    _rubber.roughness = 0.9


func _metal(color: Color, metallic: float, rough: float, normal: Texture2D, rough_tex: Texture2D) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.metallic_specular = 0.7
    m.roughness = rough
    m.roughness_texture = rough_tex
    m.normal_enabled = true
    m.normal_texture = normal
    m.normal_scale = 0.4
    return m


func _add(mesh: Mesh, node_name: String, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
    var mi := MeshInstance3D.new()
    mi.name = node_name
    mi.mesh = _with_tangents(mesh)
    mi.material_override = mat
    mi.position = pos
    mi.rotation_degrees = rot_deg
    _root.add_child(mi)


## Genera tangentes para que el mapa de normales funcione tras exportar.
func _with_tangents(mesh: Mesh) -> Mesh:
    var st := SurfaceTool.new()
    st.create_from(mesh, 0)
    st.generate_tangents()
    return st.commit()


func _box(node_name: String, size: Vector3, pos: Vector3, rot_deg: Vector3, mat: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    _add(mesh, node_name, pos, rot_deg, mat)


func _cylinder(node_name: String, radius: float, length: float, pos: Vector3, mat: Material, rot_deg: Vector3, segments := 20) -> void:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = length
    mesh.radial_segments = segments
    mesh.rings = 1
    _add(mesh, node_name, pos, rot_deg, mat)


func _sphere(node_name: String, radius: float, pos: Vector3, mat: Material) -> void:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 16
    mesh.rings = 8
    _add(mesh, node_name, pos, Vector3.ZERO, mat)


## Corta esquinas (Chaikin) para convertir un perfil poligonal en una curva suave.
func _smooth(profile: Array, iterations: int) -> Array:
    var pts: Array = profile.duplicate()
    for _it in iterations:
        var out: Array = []
        for i in pts.size():
            var a: Vector2 = pts[i]
            var b: Vector2 = pts[(i + 1) % pts.size()]
            out.append(a.lerp(b, 0.25))
            out.append(a.lerp(b, 0.75))
        pts = out
    return pts


## Prisma con bordes redondeados a partir de un perfil lateral (z, y), grosor en X.
## fit=true estira la textura una vez sobre la pieza (grabados); false la repite con escala real (veta de madera).
func _prism(node_name: String, profile: Array, thickness: float, bevel: float, mat: Material, fit: bool) -> void:
    var pts := PackedVector2Array(profile)
    # Orientación antihoraria en (z, y): así la normal interior de cada arista es su izquierda.
    var area := 0.0
    for i in pts.size():
        var a := pts[i]
        var b := pts[(i + 1) % pts.size()]
        area += a.x * b.y - b.x * a.y
    if area < 0.0:
        pts.reverse()
    var n := pts.size()
    var tris := Geometry2D.triangulate_polygon(pts)
    if tris.is_empty():
        push_error("perfil inválido: " + node_name)
        return
    # Normal exterior suavizada por vértice (esquina con inglete).
    var outward: Array[Vector2] = []
    var miter: Array[float] = []
    for i in n:
        var prev := pts[(i - 1 + n) % n]
        var cur := pts[i]
        var nxt := pts[(i + 1) % n]
        var e1 := (cur - prev).normalized()
        var e2 := (nxt - cur).normalized()
        var n1 := Vector2(e1.y, -e1.x)
        var n2 := Vector2(e2.y, -e2.x)
        var avg := (n1 + n2).normalized()
        outward.append(avg)
        miter.append(minf(1.0 / maxf(avg.dot(n1), 0.4), 2.5))
    var min_p := Vector2(INF, INF)
    var max_p := Vector2(-INF, -INF)
    for p in pts:
        min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
        max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
    var half := thickness * 0.5
    var steps := 4
    # Anillos desde la cara -X hasta la cara +X.
    var rings: Array = []
    for s in [-1.0, 1.0]:
        var ks: Array = range(steps, -1, -1) if s < 0.0 else range(0, steps + 1)
        for k in ks:
            var th: float = deg_to_rad(90.0 * k / steps)
            var inset := bevel * (1.0 - cos(th))
            var x: float = s * (half - bevel + bevel * sin(th))
            var ring: Array = []
            for i in n:
                var p: Vector2 = pts[i] - outward[i] * inset * miter[i]
                var nrm := Vector3(s * sin(th), outward[i].y * cos(th), outward[i].x * cos(th)).normalized()
                var uv: Vector2
                if fit:
                    uv = Vector2((pts[i].x - min_p.x) / (max_p.x - min_p.x), (max_p.y - pts[i].y) / (max_p.y - min_p.y))
                else:
                    uv = Vector2(pts[i].x * 3.0 + 0.2, -pts[i].y * 3.0 + x * 1.5)
                ring.append([Vector3(x, p.y, p.x), nrm, uv])
            rings.append(ring)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for j in rings.size() - 1:
        for i in n:
            var i2 := (i + 1) % n
            var q := [rings[j][i], rings[j][i2], rings[j + 1][i2], rings[j + 1][i]]
            _tri(st, q[0], q[1], q[2])
            _tri(st, q[0], q[2], q[3])
    # Tapas (cara -X y +X) con el contorno ya inset al máximo.
    for r in [0, rings.size() - 1]:
        for i in range(0, tris.size(), 3):
            _tri(st, rings[r][tris[i]], rings[r][tris[i + 1]], rings[r][tris[i + 2]])
    st.generate_tangents()
    _add(st.commit(), node_name, Vector3.ZERO, Vector3.ZERO, mat)


## Añade un triángulo con la orientación (horaria = cara frontal en Godot) que concuerde con sus normales.
func _tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
    var pa: Vector3 = a[0]
    var pb: Vector3 = b[0]
    var pc: Vector3 = c[0]
    var avg: Vector3 = (a[1] as Vector3) + (b[1] as Vector3) + (c[1] as Vector3)
    var order := [a, b, c]
    if (pb - pa).cross(pc - pa).dot(avg) > 0.0:
        order = [a, c, b]
    for v in order:
        st.set_normal(v[1])
        st.set_uv(v[2])
        st.add_vertex(v[0])
