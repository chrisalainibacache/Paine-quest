extends RefCounted
## Uniforme y equipo del miliciano sentado (bodega): paño verde, ojos lechosos, pistolera, tolete, radio, insignia con
## la leyenda «MILICIA» y cartuchos rojos en el suelo. El cuerpo no se mueve, así que todo se coloca una vez en el mundo.

const UNIFORM: Texture2D = preload("res://assets/characters/infected/uniform_carabinero.png")


## Cambia los materiales del modelo (solo el soldado de vinish, que es el que se usa de carabinero).
static func recolor(model: Node3D, alive := false) -> void:
    for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if mi.mesh == null or mi.skin == null:
            continue
        for i in mi.mesh.get_surface_count():
            var source := mi.get_active_material(i) as StandardMaterial3D
            if source == null:
                continue
            var material := source.duplicate() as StandardMaterial3D
            match source.resource_name:
                "Camo":
                    material.albedo_texture = UNIFORM
                    material.albedo_color = Color.WHITE
                "Vest_Tan":
                    material.albedo_color = Color(0.3, 0.34, 0.27)
                "Skin_Brown":
                    material.albedo_color = Color(0.74, 0.76, 0.72) if alive else Color(0.58, 0.66, 0.55)   # moribundo: gris; infectado: verdoso
                "Eye":
                    if alive:
                        continue   # moribundo: ojos normales (lechosos solo tras turn())
                    material.albedo_color = Color(0.95, 0.92, 0.72)   # ojo lechoso
                "Belt":
                    material.albedo_color = Color(0.86, 0.84, 0.76)   # cinturón blanco
                _:
                    continue
            mi.set_surface_override_material(i, material)


## `forward`/`side` = frente del cuerpo y su derecha, en el mundo. Todo cuelga del nodo del cadáver.
static func attach(zombie: Node3D, skeleton: Skeleton3D, forward: Vector3, side: Vector3) -> void:
    var black := _material(Color(0.04, 0.04, 0.045), 0.7)
    var steel := _material(Color(0.32, 0.33, 0.36), 0.4)
    var white := _material(Color(0.82, 0.82, 0.78), 0.8)
    var gold := _material(Color(0.8, 0.62, 0.2), 0.35)
    var hips := _bone_pos(skeleton, "Hips")
    var chest := _bone_pos(skeleton, "Chest")
    # Pistolera en la cadera derecha con la empuñadura de una pistola.
    _box(zombie, Vector3(0.05, 0.13, 0.085), hips + side * 0.22 + Vector3(0, 0.05, 0.0) + forward * 0.04, forward, side, black)
    _box(zombie, Vector3(0.028, 0.07, 0.04), hips + side * 0.22 + Vector3(0, 0.15, 0) + forward * 0.0, forward, side, steel)
    # Tolete (bastón) en la cadera izquierda.
    var baton := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.016
    cylinder.bottom_radius = 0.016
    cylinder.height = 0.5
    baton.mesh = cylinder
    baton.material_override = black
    zombie.add_child(baton)
    baton.global_position = hips - side * 0.25 + Vector3(0, 0.04, 0) + forward * 0.15
    baton.look_at(baton.global_position + forward + Vector3.DOWN * 0.15, Vector3.UP)
    baton.rotate_object_local(Vector3.RIGHT, PI / 2.0)
    # Radio al hombro izquierdo con su antena.
    var radio_at := chest - side * 0.14 + forward * 0.2 + Vector3(0, 0.12, 0)
    _box(zombie, Vector3(0.05, 0.09, 0.03), radio_at, forward, side, black)
    _box(zombie, Vector3(0.006, 0.2, 0.006), radio_at + Vector3(0.0, 0.14, 0.0) - side * 0.015, forward, side, black)
    # Parche con la leyenda y chapa dorada en el pecho.
    var patch_at := chest + side * 0.09 + forward * 0.235 + Vector3(0, 0.08, 0)
    _box(zombie, Vector3(0.12, 0.036, 0.004), patch_at, forward, side, white)
    var label := Label3D.new()
    label.text = "MILICIA"
    label.font_size = 36
    label.pixel_size = 0.0007
    label.modulate = Color(0.05, 0.1, 0.05)
    label.outline_size = 0
    label.double_sided = false
    zombie.add_child(label)
    label.global_transform = Transform3D(Basis(side * -1.0, Vector3.UP, forward * -1.0).orthonormalized(), patch_at + forward * 0.004)
    label.global_transform = Transform3D(Basis.looking_at(-forward, Vector3.UP), patch_at + forward * 0.004)
    var badge := MeshInstance3D.new()
    var disc := CylinderMesh.new()
    disc.top_radius = 0.02
    disc.bottom_radius = 0.02
    disc.height = 0.005
    badge.mesh = disc
    badge.material_override = gold
    zombie.add_child(badge)
    badge.global_position = chest - side * 0.1 + forward * 0.2 + Vector3(0, 0.08, 0)
    badge.look_at(badge.global_position + forward, Vector3.UP)
    badge.rotate_object_local(Vector3.RIGHT, PI / 2.0)
    # Cartuchos rojos regados junto a la mano que soltó el arma.
    var floor_y := zombie.global_position.y + 0.02
    for k in 4:
        var shell := Node3D.new()
        var tube := MeshInstance3D.new()
        var tube_mesh := CylinderMesh.new()
        tube_mesh.top_radius = 0.0105
        tube_mesh.bottom_radius = 0.0105
        tube_mesh.height = 0.05
        tube.mesh = tube_mesh
        tube.material_override = _material(Color(0.75, 0.07, 0.06), 0.5)
        shell.add_child(tube)
        var brass := MeshInstance3D.new()
        var brass_mesh := CylinderMesh.new()
        brass_mesh.top_radius = 0.0112
        brass_mesh.bottom_radius = 0.0112
        brass_mesh.height = 0.016
        brass.mesh = brass_mesh
        brass.material_override = gold
        brass.position = Vector3(0, -0.017, 0)
        shell.add_child(brass)
        zombie.get_parent().add_child(shell)
        shell.global_position = zombie.global_position + forward * (0.5 + 0.12 * k) + side * (0.25 - 0.18 * k) + Vector3(0, 0.0105, 0)
        shell.global_position.y = floor_y - 0.01
        shell.rotation = Vector3(PI / 2.0, randf() * TAU, 0)


static func _bone_pos(skeleton: Skeleton3D, bone_name: String) -> Vector3:
    var bone := skeleton.find_bone(bone_name)
    return (skeleton.global_transform * skeleton.get_bone_global_pose(bone)).origin


static func _material(color: Color, roughness: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m


static func _box(parent: Node3D, size: Vector3, at: Vector3, forward: Vector3, side: Vector3, material: Material) -> void:
    var mesh := BoxMesh.new()
    mesh.size = size
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = material
    parent.add_child(mi)
    # Ejes: x = derecha del cuerpo, y = arriba, z = frente.
    mi.global_transform = Transform3D(Basis(side, Vector3.UP, forward), at)
