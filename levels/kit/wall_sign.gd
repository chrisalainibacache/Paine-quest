extends Node3D
## Letrero de pared o de puerta: placa esmaltada con filete, cuatro pernos y el nombre encima. El origen va en el muro y +Z mira hacia la
## sala. Cuelga de `Interactables` porque eso se dibuja encima de la foto de la sala: así tapa el nombre que la foto traía escrito en el muro.

const NAVY := [Color(0.035, 0.055, 0.12), Color(0.86, 0.82, 0.7)]
const RED := [Color(0.36, 0.03, 0.025), Color(0.9, 0.86, 0.78)]
const TAG := [Color(0.62, 0.57, 0.44), Color(0.08, 0.07, 0.06)]   # tarjeta de casillero
const FONT_SIZE := 64
const RIM := 0.012

@export var text := ""
## Alto de las letras, en metros.
@export var letters := 0.1
## Lo que mide por lo menos, para tapar lo que había. El largo lo da el texto.
@export var least := Vector2.ZERO
## Cuánto sale del muro.
@export var depth := 0.03
@export_enum("azul", "roja", "tarjeta") var kind := 0


func _ready() -> void:
    var paint: Array = [NAVY, RED, TAG][kind]
    var label := Label3D.new()
    label.name = "Text"
    label.text = text
    label.font_size = FONT_SIZE
    label.pixel_size = letters / FONT_SIZE
    label.modulate = paint[1]
    label.outline_size = 0
    label.shaded = true   # recibe la luz de la sala, como la placa: sin esto brilla en lo oscuro
    label.position.z = depth + 0.003
    var words := label.get_aabb().size
    var size := Vector2(maxf(words.x + letters * 1.1, least.x), maxf(letters * 1.75, least.y))
    var plate := MeshInstance3D.new()
    plate.name = "Plate"
    plate.mesh = _plate(size, paint)
    plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(plate)
    add_child(label)


## Todo en una sola malla de colores: la placa cuesta un dibujo.
func _plate(size: Vector2, paint: Array) -> ArrayMesh:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
    arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array()
    arrays[Mesh.ARRAY_COLOR] = PackedColorArray()
    arrays[Mesh.ARRAY_INDEX] = PackedInt32Array()
    _box(arrays, Vector3(size.x, size.y, depth - 0.002), Vector3(0.0, 0.0, (depth - 0.002) * 0.5), paint[1])
    _box(arrays, Vector3(size.x - RIM * 2.0, size.y - RIM * 2.0, 0.004), Vector3(0.0, 0.0, depth - 0.002), paint[0])
    var bolt := minf(0.012, size.y * 0.09)
    for x: float in [-1.0, 1.0]:
        for y: float in [-1.0, 1.0]:
            _box(arrays, Vector3(bolt, bolt, 0.004), Vector3(x * (size.x * 0.5 - RIM - bolt * 1.4), y * (size.y * 0.5 - RIM - bolt * 1.4), depth + 0.001), Color(0.42, 0.42, 0.44))
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var enamel := StandardMaterial3D.new()
    enamel.vertex_color_use_as_albedo = true
    enamel.vertex_color_is_srgb = false
    enamel.roughness = 0.5
    enamel.metallic_specular = 0.3
    mesh.surface_set_material(0, enamel)
    return mesh


func _box(arrays: Array, size: Vector3, at: Vector3, color: Color) -> void:
    var box := BoxMesh.new()
    box.size = size
    var piece := box.get_mesh_arrays()
    var first := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
    for point: Vector3 in piece[Mesh.ARRAY_VERTEX]:
        arrays[Mesh.ARRAY_VERTEX].append(point + at)
        arrays[Mesh.ARRAY_COLOR].append(color)
    arrays[Mesh.ARRAY_NORMAL].append_array(piece[Mesh.ARRAY_NORMAL])
    for index: int in piece[Mesh.ARRAY_INDEX]:
        arrays[Mesh.ARRAY_INDEX].append(first + index)
