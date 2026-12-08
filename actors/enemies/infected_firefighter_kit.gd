extends RefCounted
## Equipo del bombero infectado: casco amarillo con ala y escudo, franjas reflectantes en el pecho y cinturón.
## Se arma por código sobre los huesos del modelo (misma técnica que el soldado).

const KIT := preload("res://actors/enemies/infected_soldier_kit.gd")
const YELLOW := Color(0.92, 0.72, 0.1)
const STRIPE := Color(0.75, 0.78, 0.8)
const DARK := Color(0.12, 0.11, 0.1)


static func dress(skeleton: Skeleton3D) -> void:
    if skeleton.find_bone("Head") >= 0:
        var head := KIT._attach(skeleton, "Head")
        var shell := MeshInstance3D.new()
        var dome := SphereMesh.new()
        dome.radius = 0.13
        dome.height = 0.2
        dome.radial_segments = 14
        dome.rings = 8
        shell.mesh = dome
        shell.material_override = KIT._gear_material(YELLOW)
        shell.position = Vector3(0, 0.15, -0.01)
        shell.rotation.x = -0.1
        head.add_child(shell)
        KIT._box(head, Vector3(0.20, 0.010, 0.07), Vector3(0, 0.11, 0.09), KIT._gear_material(YELLOW), 0.05)   # ala delantera
        KIT._box(head, Vector3(0.20, 0.010, 0.05), Vector3(0, 0.10, -0.12), KIT._gear_material(YELLOW), -0.25)  # cubrenuca
        KIT._box(head, Vector3(0.05, 0.05, 0.012), Vector3(0, 0.17, 0.115), KIT._gear_material(DARK), 0.2)      # escudo frontal
        KIT._box(head, Vector3(0.012, 0.10, 0.012), Vector3(0, 0.25, -0.01), KIT._gear_material(DARK), 0.0)    # cresta
    if skeleton.find_bone("Chest") >= 0:
        var chest := KIT._attach(skeleton, "Chest")
        for y in [0.07, 0.17]:
            KIT._box(chest, Vector3(0.20, 0.03, 0.04), Vector3(0, y, 0.075), KIT._gear_material(STRIPE))
    if skeleton.find_bone("Hips") >= 0:
        var hips := KIT._attach(skeleton, "Hips")
        KIT._box(hips, Vector3(0.36, 0.06, 0.24), Vector3(0, 0.1, 0.0), KIT._gear_material(DARK))
