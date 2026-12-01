extends SceneTree
## Parte los paquetes de basura y del metro (un solo .glb con muchos objetos) en piezas sueltas con el origen en el piso, a escala
## de metros, para usarlas en las escenas de detalle del render. Solo se usa al renderizar (render_src/ no va en el APK).
## Uso: godot --headless --path . -s res://tools/prerender/split_packs.gd
## Antes: copiar los paquetes a render_src/packs/raw/{trash,metro,cars,forest}/ y correr --import.
const RAW := "res://render_src/packs/raw/"
const OUT := "res://render_src/packs/pieces/"
const SKIP := ["Condom", "Mask", "FracturedBarriar"]


func _init() -> void:
    _split("trash", "TrashAndDebris.glb", _trash_scale)
    _split("metro", "Metro.glb", _metro_scale, ["ticket_machine", "Vending_machine", "trash_can", "Chair", "automatic_ticket_gate", "Poster_01", "Poster_02",
        "Poster_03", "Poster_04", "Poster_05", "metro_map", "Column"])
    _forest()
    _ammo()
    quit()


## Casquillos de bala (latón) y cartuchos de escopeta (rojos con base de latón), dibujados por código: restos de tiroteos en el piso.
func _ammo() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "trash"))
    var brass := StandardMaterial3D.new()
    brass.albedo_color = Color(0.86, 0.62, 0.2)
    brass.metallic = 0.85
    brass.roughness = 0.35
    var red := StandardMaterial3D.new()
    red.albedo_color = Color(0.72, 0.1, 0.08)
    red.roughness = 0.6
    for spec in [["Casing", 0.0065, 0.04, brass, null], ["ShotgunShell", 0.012, 0.07, red, brass]]:
        var holder := Node3D.new()
        holder.name = spec[0]
        var body := MeshInstance3D.new()
        var cyl := CylinderMesh.new()
        cyl.top_radius = spec[1]
        cyl.bottom_radius = spec[1]
        cyl.height = spec[2]
        cyl.radial_segments = 8
        body.mesh = cyl
        body.material_override = spec[3]
        body.rotation = Vector3(0, 0, PI / 2.0)               # acostado sobre el piso
        body.position = Vector3(0, spec[1], 0)
        holder.add_child(body)
        body.owner = holder
        if spec[4] != null:                                    # base de latón del cartucho
            var base := MeshInstance3D.new()
            var bm := CylinderMesh.new()
            bm.top_radius = spec[1] * 1.05
            bm.bottom_radius = spec[1] * 1.05
            bm.height = spec[2] * 0.22
            bm.radial_segments = 8
            base.mesh = bm
            base.material_override = spec[4]
            base.rotation = Vector3(0, 0, PI / 2.0)
            base.position = Vector3(-spec[2] * 0.4, spec[1], 0)
            holder.add_child(base)
            base.owner = holder
        var packed := PackedScene.new()
        packed.pack(holder)
        ResourceSaver.save(packed, OUT + "trash/" + holder.name + ".scn")
        holder.free()
    print("municion: 2 piezas")


## Bosque: cada .fbx trae su material sin textura; se arma uno con el .png de la carpeta (follaje con recorte de alfa).
func _forest() -> void:
    var base := RAW + "forest/"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + "forest"))
    var saved := 0
    for dir_name in DirAccess.get_directories_at(base):
        var files := DirAccess.get_files_at(base + dir_name)
        var fbx := ""
        var pngs: Array[String] = []
        for f in files:
            if f.ends_with(".fbx"): fbx = f
            elif f.ends_with(".png"): pngs.append(f)
        if fbx == "":
            continue
        var root := (load(base + dir_name + "/" + fbx) as PackedScene).instantiate() as Node3D
        var holder := Node3D.new()
        holder.name = dir_name
        var lo := Vector3(INF, INF, INF)
        var hi := Vector3(-INF, -INF, -INF)
        var meshes: Array[MeshInstance3D] = []
        for mi in root.find_children("*", "MeshInstance3D", true, false):
            meshes.append(mi as MeshInstance3D)
        for mi in meshes:
            var tr := Transform3D.IDENTITY
            var n: Node = mi
            while n != null and n != root.get_parent():
                if n is Node3D:
                    tr = (n as Node3D).transform * tr
                n = n.get_parent()
            var piece := MeshInstance3D.new()
            piece.mesh = mi.mesh
            piece.transform = tr
            var foliage := String(mi.name).begins_with("Plane")
            var tex_name := ""
            for png in pngs:
                var low := png.to_lower()
                if foliage and low.contains("branch") and not low.contains("alt"):
                    tex_name = png
                elif not foliage and not low.contains("branch") and tex_name == "":
                    tex_name = png
            if tex_name == "" and not pngs.is_empty():
                tex_name = pngs[0]
            var mat := StandardMaterial3D.new()
            if tex_name != "":
                mat.albedo_texture = load(base + dir_name + "/" + tex_name) as Texture2D
            mat.roughness = 1.0
            if foliage or pngs.size() == 1 and (dir_name.contains("Bush") or dir_name.contains("Fern") or dir_name.contains("Mushroom")):
                mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
                mat.alpha_scissor_threshold = 0.5
                mat.cull_mode = BaseMaterial3D.CULL_DISABLED
            for i in mi.mesh.get_surface_count():
                piece.set_surface_override_material(i, mat)
            var box := tr * mi.mesh.get_aabb()
            lo = lo.min(box.position)
            hi = hi.max(box.position + box.size)
            holder.add_child(piece)
        if meshes.is_empty():
            root.free(); holder.free(); continue
        var offset := Vector3(-(lo.x + hi.x) / 2.0, -lo.y, -(lo.z + hi.z) / 2.0)
        for c in holder.get_children():
            (c as Node3D).position += offset
            c.owner = holder
        var packed := PackedScene.new()
        packed.pack(holder)
        ResourceSaver.save(packed, OUT + "forest/" + dir_name + ".scn")
        print("bosque %s alto=%.2f ancho=%.2f" % [dir_name, hi.y - lo.y, hi.x - lo.x])
        saved += 1
        root.free(); holder.free()
    print("forest: %d piezas" % saved)


## Escala (a metros) según el tipo de pieza: el paquete viene sobredimensionado.
func _trash_scale(n: String) -> float:
    if n.begins_with("Litter"): return 0.7
    if n.begins_with("News_Stack"): return 0.5
    if n.begins_with("News") or n.begins_with("Paper_") or n.begins_with("Flat_Can"): return 0.4
    if n.begins_with("Glass_Shards"): return 0.8
    if n.begins_with("TrashBag"): return 0.5
    if n.begins_with("CardboardBox"): return 0.5
    if n.begins_with("Cardboard_Cutout"): return 0.6
    if n.begins_with("Wooden_Plank"): return 0.8
    if n.begins_with("Sheet_Metal"): return 0.7
    if n.begins_with("Concrete_Debris"): return 0.5
    if n.begins_with("Wheel"): return 0.32
    if n.begins_with("Cinder_Block"): return 0.35
    if n.begins_with("Brick"): return 0.4
    if n.begins_with("Rebar"): return 0.8
    if n.begins_with("Barriar"): return 0.9
    if n.begins_with("GasCan"): return 0.5
    return 0.45


func _metro_scale(n: String) -> float:
    match n:
        "ticket_machine": return 0.5
        "Vending_machine": return 0.85
        "trash_can": return 0.55
        "Chair": return 0.5
        "automatic_ticket_gate": return 1.0
        "Column": return 0.45
        "metro_map": return 0.6
    return 0.7


func _split(pack: String, file: String, scale_fn: Callable, only: Array = []) -> void:
    var scene := load(RAW + pack + "/" + file) as PackedScene
    if scene == null:
        push_error("no carga " + file)
        return
    var root := scene.instantiate() as Node3D
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + pack))
    var saved := 0
    for child: Node in root.get_children():
        var mi := child as MeshInstance3D
        if mi == null or mi.mesh == null:
            continue
        var skip := false
        for s: String in SKIP:
            if mi.name.begins_with(s):
                skip = true
        if skip or (not only.is_empty() and not only.has(String(mi.name))):
            continue
        var piece := MeshInstance3D.new()
        piece.mesh = mi.mesh
        for i in mi.get_surface_override_material_count():
            piece.set_surface_override_material(i, mi.get_surface_override_material(i))
        var b := mi.basis
        var box := b * Basis.IDENTITY * Vector3.ZERO  # (solo para silenciar el analizador)
        box = Vector3.ZERO
        var aabb := mi.mesh.get_aabb()
        var flat := aabb.size.z < 0.03 and aabb.size.x > 0.1 and aabb.size.y > 0.1 and not String(mi.name).begins_with("Poster") and not String(mi.name).begins_with("metro_map")
        if flat:
            b = Basis(Vector3.RIGHT, -PI / 2.0) * b          # los decals vienen de pie: se acuestan sobre el piso
        var tb := Transform3D(b, Vector3.ZERO)
        var tbox := tb * aabb
        piece.transform = Transform3D(b, -(tbox.position + Vector3(tbox.size.x / 2.0, 0.0, tbox.size.z / 2.0)))
        var holder := Node3D.new()
        holder.name = String(mi.name).replace(" ", "_")
        holder.scale = Vector3.ONE * scale_fn.call(String(mi.name))
        holder.add_child(piece)
        piece.owner = holder
        var packed := PackedScene.new()
        packed.pack(holder)
        ResourceSaver.save(packed, OUT + pack + "/" + holder.name + ".scn")
        saved += 1
        holder.free()
    print("%s: %d piezas" % [pack, saved])
    root.free()
