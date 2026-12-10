extends RefCounted
## Color de ropa propio de un infectado o cadáver con nombre (S5): material del modelo -> color. Así el cadáver de Hernán lleva la
## misma chaqueta que cuando huyó y la esposa un abrigo rojo, sin texturas nuevas.


static func apply(model: Node3D, names: PackedStringArray, colors: PackedColorArray) -> void:
    for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null:
            continue
        for i in mi.mesh.get_surface_count():
            var source := mi.get_active_material(i) as StandardMaterial3D
            if source == null:
                continue
            var at := names.find(String(source.resource_name))
            if at < 0 or at >= colors.size():
                continue
            var material := source.duplicate() as StandardMaterial3D
            material.albedo_color = colors[at]
            mi.set_surface_override_material(i, material)
