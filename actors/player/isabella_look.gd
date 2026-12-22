class_name IsabellaLook
extends RefCounted
## Materiales de Isabella para los primeros planos: la piel y el pelo reciben la luz suave, sin corte duro entre luz y sombra.
## Al jugar, de lejos, siguen los materiales comunes (player.gd).


static func close_up(model: Node3D) -> void:
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        for i in mesh.mesh.get_surface_count():
            var base := mesh.mesh.surface_get_material(i) as BaseMaterial3D
            if base != null and base.resource_name.get_slice(".", 0) in ["isa_cabeza", "isa_pelo"]:
                var look := base.duplicate() as BaseMaterial3D
                look.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
                mesh.set_surface_override_material(i, look)
