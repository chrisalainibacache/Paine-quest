extends SceneTree
## Deja caer los pedazos de escombros.py en el túnel oeste de la vía norte, con la física del motor, y guarda la caída (rubble_data.gd).
## Uso: godot --headless --path . --fixed-fps 60 -s res://tools/cinematics/escombros_cae.gd -- <escombros.json> res://data/rubble/tunel_norte.res

const FPS := 20.0
const SECONDS := 4.5
const SETTLE := 9.0
const X0 := -14.6   # de aquí a X1 se cae la bóveda, de adentro hacia la boca
const X1 := -9.7
const CROWN := -10.75   # hasta aquí la tierra llega al techo
const WAY := 1.25   # lo que demora en llegar a la boca
const TEXTURES := {"ladrillo": ["bricks_old", Color(0.96, 0.86, 0.77), 0.45], "hormigon": ["concrete", Color(0.64, 0.61, 0.56), 0.85], "piedra": ["gravel", Color(0.92, 0.82, 0.70), 0.3],
    "suelto": ["bricks_red", Color(0.98, 0.76, 0.64), 0.4], "durmiente": ["planks", Color(0.74, 0.62, 0.52), 0.0], "riel": ["rust", Color(0.80, 0.66, 0.56), 0.0]}

var _random := RandomNumberGenerator.new()


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    _random.seed = 71
    var world := Node3D.new()
    root.add_child(world)
    _wall(world, Vector3(-14.0, -0.5, 0.0), Vector3(24.0, 1.0, 8.0))   # piso
    for side: float in [-1.0, 1.0]:
        _wall(world, Vector3(-16.0, 4.0, side * 2.1), Vector3(14.0, 10.0, 1.0))
        _wall(world, Vector3(-9.0, 0.07, side * 0.72), Vector3(10.0, 0.14, 0.07))   # rieles
        _wall(world, Vector3(-7.9, 4.0, side * 3.2), Vector3(2.4, 10.0, 1.0))
    _wall(world, Vector3(-7.95, 1.0, 0.0), Vector3(1.0, 4.0, 8.0))   # hasta aquí llega Isabella: nada rueda más allá
    _wall(world, Vector3(-9.0, 5.7, 0.0), Vector3(0.8, 4.6, 8.0))   # el muro sobre el arco
    # La tierra que empuja desde atrás: sube y avanza mientras caen los pedazos, que quedan encima.
    var earth := AnimatableBody3D.new()
    earth.sync_to_physics = false
    var shape := CollisionShape3D.new()
    var wedge := ConvexPolygonShape3D.new()
    wedge.points = PackedVector3Array([Vector3(-15, -1, -1.6), Vector3(-15, -1, 1.6), Vector3(-9.5, -0.05, -1.6), Vector3(-9.5, -0.05, 1.6),
        Vector3(CROWN, 3.25, -1.6), Vector3(CROWN, 3.25, 1.6), Vector3(-15, 3.6, -1.6), Vector3(-15, 3.6, 1.6)])
    shape.shape = wedge
    earth.add_child(shape)
    world.add_child(earth)
    var out := RubbleData.new()
    out.fps = FPS
    var kinds: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    var bodies: Array[RigidBody3D] = []
    var starts: PackedFloat32Array = []
    for k in kinds.size():
        out.meshes.append(_mesh(kinds[k]))
        var hull := PackedVector3Array()
        for p: Array in kinds[k]["hull"]:
            hull.append(Vector3(p[0], p[1], p[2]))
        for i in int(kinds[k]["count"]):
            var size := _random.randf_range(kinds[k]["scale"][0], kinds[k]["scale"][1])
            var body := RigidBody3D.new()
            var solid := CollisionShape3D.new()
            var form := ConvexPolygonShape3D.new()
            var points := PackedVector3Array()
            for p in hull:
                points.append(p * size)
            form.points = points
            solid.shape = form
            body.add_child(solid)
            var stuff := PhysicsMaterial.new()
            stuff.friction = 0.95
            stuff.bounce = 0.04
            body.physics_material_override = stuff
            body.mass = maxf(_volume(points) * 2200.0, 1.0)
            body.angular_damp = 0.4
            body.freeze = true
            var small: bool = kinds[k]["mat"] in ["suelto", "piedra"] or size * hull[0].length() < 0.3
            var along := pow(_random.randf(), 0.75)
            var x := lerpf(X0, X1, along)
            var angle := _random.randf_range(0.12, PI - 0.12)
            var far := 1.75 + _random.randf() * (2.4 if small else 1.7)
            body.position = Vector3(x, 1.8 + sin(angle) * far + 0.3, clampf(cos(angle) * far, -1.15, 1.15))
            body.quaternion = Quaternion(Vector3(_random.randfn(), _random.randfn(), _random.randfn()).normalized(), _random.randf() * TAU)
            if kinds[k]["mat"] in ["durmiente", "riel"]:
                body.position = Vector3(lerpf(-12.8, -10.3, _random.randf()), 3.7 + _random.randf() * 1.2, _random.randf_range(-0.6, 0.6))
                body.quaternion = Quaternion.from_euler(Vector3(_random.randf_range(-0.5, 0.5), _random.randf_range(-0.6, 0.6), _random.randf_range(-0.9, -0.2)))
            world.add_child(body)
            bodies.append(body)
            starts.append((x - X0) / (X1 - X0) * WAY + _random.randf() * 0.35 + (body.position.y - 3.2) * 0.12)
            out.kinds.append(k)
            out.sizes.append(size)
    var step := 0
    var bytes := PackedByteArray()
    var every := int(60.0 / FPS)
    var total := int(SECONDS * 60.0)
    while step < int((SECONDS + SETTLE) * 60.0):
        var t := step / 60.0
        var rise := smoothstep(0.8, 2.1, t)   # igual que rubble.gd
        earth.position = Vector3(-2.0, -3.5, 0.0) * (1.0 - rise)
        for i in bodies.size():
            if bodies[i].freeze and t >= starts[i]:
                bodies[i].freeze = false
                bodies[i].linear_velocity = Vector3(_random.randf_range(0.4, 2.2), -1.0, _random.randf_range(-0.4, 0.4))
                bodies[i].angular_velocity = Vector3(_random.randfn(), _random.randfn(), _random.randfn()) * 1.6
        if step % every == 0 and step < total:
            _write(bytes, bodies)
        await physics_frame
        step += 1
    _write(bytes, bodies)
    out.motion = bytes
    out.frames = int(SECONDS * FPS) + 1
    var moving := 0
    var reach := -99.0
    for body in bodies:
        moving += 1 if body.linear_velocity.length() > 0.05 else 0
        reach = maxf(reach, body.position.x)
    print("pedazos ", bodies.size(), "  siguen moviéndose ", moving, "  llegan hasta x = ", snappedf(reach, 0.01), "  bytes ", bytes.size())
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(args[1].get_base_dir()))
    ResourceSaver.save(out, args[1], ResourceSaver.FLAG_COMPRESS)
    ResourceSaver.save(_earth_mesh(), args[1].get_base_dir() + "/tierra.res", ResourceSaver.FLAG_COMPRESS)
    quit()


func _write(bytes: PackedByteArray, bodies: Array[RigidBody3D]) -> void:
    for body in bodies:
        var o := bytes.size()
        bytes.resize(o + RubbleData.STRIDE)
        var q := body.quaternion
        var v := [body.position.x, body.position.y, body.position.z, q.x, q.y, q.z, q.w]
        for i in 7:
            bytes.encode_half(o + i * 2, v[i])


func _wall(world: Node3D, at: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    shape.shape = BoxShape3D.new()
    (shape.shape as BoxShape3D).size = size
    body.add_child(shape)
    body.position = at
    var stuff := PhysicsMaterial.new()
    stuff.friction = 0.95
    body.physics_material_override = stuff
    world.add_child(body)


## La tierra de atrás: la misma cuña en que se apoyan los pedazos, con bultos.
func _earth_mesh() -> ArrayMesh:
    var noise := FastNoiseLite.new()
    noise.seed = 5
    noise.frequency = 0.9
    noise.fractal_octaves = 4
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var nx := 46
    var nz := 26
    for i in nx + 1:
        for k in nz + 1:
            var x := lerpf(-14.0, -9.4, float(i) / nx)
            var z := lerpf(-1.8, 1.8, float(k) / nz)
            var y := lerpf(3.6, 3.25, inverse_lerp(-15.0, CROWN, x)) if x < CROWN else lerpf(3.25, -0.05, inverse_lerp(CROWN, -9.5, x))
            tool.add_vertex(Vector3(x + noise.get_noise_2d(z * 3.0, x) * 0.12, y - 0.05 + noise.get_noise_2d(x * 1.4, z * 1.4) * 0.34 + noise.get_noise_2d(x * 5.0 + 40.0, z * 5.0) * 0.10, z))
    for i in nx:
        for k in nz:
            var a := i * (nz + 1) + k
            for n: int in [a, a + nz + 1, a + 1, a + 1, a + nz + 1, a + nz + 2]:
                tool.add_index(n)
    tool.generate_normals()
    return tool.commit()


func _volume(points: PackedVector3Array) -> float:
    var low := points[0]
    var high := points[0]
    for p in points:
        low = low.min(p)
        high = high.max(p)
    var s := high - low
    return s.x * s.y * s.z * 0.6


func _mesh(kind: Dictionary) -> ArrayMesh:
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in (kind["v"] as Array).size():
        var n: Array = kind["n"][i]
        var uv: Array = kind["uv"][i]
        var v: Array = kind["v"][i]
        tool.set_normal(Vector3(n[0], n[1], n[2]))
        tool.set_uv(Vector2(uv[0], uv[1]))
        tool.add_vertex(Vector3(v[0], v[1], v[2]))
    tool.index()
    tool.generate_tangents()
    var mesh := tool.commit()
    var look: Array = TEXTURES[kind["mat"]]
    var material := ShaderMaterial.new()
    material.shader = load("res://shaders/rubble.gdshader")
    material.set_shader_parameter("albedo_tex", load("res://assets/environment/textures_modern/%s_color.jpg" % look[0]))
    material.set_shader_parameter("normal_tex", load("res://assets/environment/textures_modern/%s_normal.jpg" % look[0]))
    material.set_shader_parameter("tint", look[1])
    material.set_shader_parameter("grain_tex", load("res://assets/environment/textures_modern/gravel_color.jpg"))
    material.set_shader_parameter("grain_normal", load("res://assets/environment/textures_modern/gravel_normal.jpg"))
    material.set_shader_parameter("grain", look[2])
    material.set_shader_parameter("dust", 0.75 if kind["mat"] != "riel" else 0.35)
    mesh.surface_set_material(0, material)
    return mesh
