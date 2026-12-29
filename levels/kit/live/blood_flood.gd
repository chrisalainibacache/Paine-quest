extends Node3D
## La sangre del final de «El vagón»: gotas e hilos que vuelan con su caída, y lo que mojan (piso, puerta, paredes) en el instante en que llegan.
## Todo sale de tools/cinematics/sangre_vagon.py y depende solo de los segundos (`burst`), como el resto de la escena; lo mueve la tarjeta gráfica.

const FLY := preload("res://shaders/blood_drop.gdshader")
const WET := preload("res://shaders/blood_wet.gdshader")
## superficie -> [esquina, lado u, lado v] en metros de la sala; la imagen va de la esquina hacia los dos lados.
const FACES := {
    "piso": [Vector3(-1.4, 0.007, -1.4), Vector3(5.6, 0, 0), Vector3(0, 0, 3.08)],
    "hoja": [Vector3(1.01, 2.22, 1.3475), Vector3(0.975, 0, 0), Vector3(0, -2.20, 0)],
    "dedos": [Vector3(1.76, 0.49, 1.3465), Vector3(0.225, 0, 0), Vector3(0, -0.35, 0)],
    "norte": [Vector3(-0.6, 2.5, -1.396), Vector3(5.15, 0, 0), Vector3(0, -2.5, 0)],
    "este": [Vector3(4.546, 2.5, -1.4), Vector3(0, 0, 2.8), Vector3(0, -2.5, 0)],
}

var _drops: ShaderMaterial
var _wet: Array[ShaderMaterial] = []


func build(folder: String) -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("gotas.json")))
    var bead := SphereMesh.new()
    bead.radius = 1.0
    bead.height = 2.0
    bead.radial_segments = 6
    bead.rings = 8
    _drops = ShaderMaterial.new()
    _drops.shader = FLY
    var flock := MultiMesh.new()
    flock.transform_format = MultiMesh.TRANSFORM_3D
    flock.use_custom_data = true
    flock.mesh = bead
    flock.instance_count = (data["t"] as Array).size()
    flock.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(8, 5, 5))
    for i in flock.instance_count:
        var going := Vector3(data["v"][3 * i], data["v"][3 * i + 1], data["v"][3 * i + 2])
        flock.set_instance_transform(i, Transform3D(Basis(going, Vector3.UP, Vector3.BACK), Vector3(data["p"][3 * i], data["p"][3 * i + 1], data["p"][3 * i + 2])))
        flock.set_instance_custom_data(i, Color(data["t"][i], data["r"][i], data["vida"][i], fmod(i * 0.618, 1.0)))
    var flying := MultiMeshInstance3D.new()
    flying.multimesh = flock
    flying.material_override = _drops
    flying.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(flying)
    for id: String in FACES:
        var face := MeshInstance3D.new()
        face.mesh = _sheet(FACES[id])
        var wet := ShaderMaterial.new()
        wet.shader = WET
        wet.set_shader_parameter("mapa", load(folder.path_join("sangre_%s.png" % id)))
        if id == "piso":
            wet.set_shader_parameter("charco", load(folder.path_join("sangre_charco.png")))
        face.material_override = wet
        face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(face)
        _wet.append(wet)
    var sheet := MeshInstance3D.new()   # la plancha desgarrada: su misma malla, con la sangre encima
    sheet.mesh = load("res://levels/kit/props/meshes/vagon_tornout.obj")
    sheet.position = Vector3(3.79, 0.02, 1.42)
    var coat := ShaderMaterial.new()
    coat.shader = WET
    coat.set_shader_parameter("mapa", load(folder.path_join("sangre_plancha.png")))
    coat.set_shader_parameter("escala", Vector2(1.5 / 0.56, 1.5 / 2.12))
    coat.set_shader_parameter("encima", 0.004)
    sheet.material_override = coat
    sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(sheet)
    _wet.append(coat)
    visible = false


## Una lámina con la imagen derecha, que mira hacia adentro del vagón.
func _sheet(face: Array) -> ArrayMesh:
    var corner: Vector3 = face[0]
    var u: Vector3 = face[1]
    var w: Vector3 = face[2]
    var facing := u.cross(w).normalized()
    var middle := corner + (u + w) * 0.5
    if facing.dot(Vector3(1.5, 1.2, 0.0) - middle) < 0.0:
        facing = -facing
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([corner, corner + u, corner + u + w, corner + w])
    arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([facing, facing, facing, facing])
    arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh


func burst(since: float) -> void:
    visible = since > 0.0
    _drops.set_shader_parameter("ahora", since)
    for wet in _wet:
        wet.set_shader_parameter("ahora", since)
