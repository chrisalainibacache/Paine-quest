extends SceneTree
## Mochila de Isabella para jugar: la del modelo cuelga rígida del pecho y al agacharse se despega de la espalda. Esta copia se mueve
## con la espalda de la chaqueta, a la misma altura. Se puede volver a correr si cambia isabella.glb.
## Uso: godot --headless --path . -s res://tools/bake_backpack.gd
const BODY := "res://assets/characters/isabella/isabella.glb"
const OUT := "res://assets/characters/isabella/mochila_juego.res"


func _init() -> void:
    var model := (load(BODY) as PackedScene).instantiate()
    var pack := model.find_child("Mochila", true, false) as MeshInstance3D
    var back: Array = []   # [altura, {hueso: peso}] de los vértices de la espalda
    for piece: String in ["Chaqueta", "Ropa"]:
        var cloth := model.find_child(piece, true, false) as MeshInstance3D
        for s in cloth.mesh.get_surface_count():
            var a := cloth.mesh.surface_get_arrays(s)
            var n: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
            for v in a[Mesh.ARRAY_VERTEX].size():
                var p: Vector3 = a[Mesh.ARRAY_VERTEX][v]
                if p.z < -0.05 and absf(p.x) < 0.09:
                    var w := {}
                    for k in n:
                        var name := _bone(cloth, a[Mesh.ARRAY_BONES][v * n + k])
                        w[name] = w.get(name, 0.0) + a[Mesh.ARRAY_WEIGHTS][v * n + k]
                    back.append([p.y, w])
    var names := {}
    for i in pack.skin.get_bind_count():
        names[_bone(pack, i)] = i
    var mesh := ArrayMesh.new()
    for s in pack.mesh.get_surface_count():
        var a := pack.mesh.surface_get_arrays(s)
        var n: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
        for v in a[Mesh.ARRAY_VERTEX].size():
            var y: float = clampf(a[Mesh.ARRAY_VERTEX][v].y, 1.07, 1.36)
            var sum := {}
            for entry: Array in back:
                var near: float = exp(-pow((entry[0] - y) / 0.03, 2.0))
                for name: String in entry[1]:
                    if names.has(name) and name in ["Hips", "Spine", "Chest", "UpperChest"]:
                        sum[name] = sum.get(name, 0.0) + near * entry[1][name]
            var total := 0.0
            for name: String in sum:
                total += sum[name]
            var keys := sum.keys()
            keys.sort_custom(func(x: String, z: String) -> bool: return sum[x] > sum[z])
            for k in n:
                a[Mesh.ARRAY_BONES][v * n + k] = names[keys[k]] if k < keys.size() else 0
                a[Mesh.ARRAY_WEIGHTS][v * n + k] = sum[keys[k]] / total if k < keys.size() else 0.0
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
        mesh.surface_set_material(s, pack.mesh.surface_get_material(s))
    print("%d puntos de espalda; guardado: %s" % [back.size(), error_string(ResourceSaver.save(mesh, OUT, ResourceSaver.FLAG_COMPRESS))])
    model.free()
    quit()


func _bone(mesh: MeshInstance3D, bind: int) -> String:
    var name := String(mesh.skin.get_bind_name(bind))
    return name if name != "" else (mesh.get_parent() as Skeleton3D).get_bone_name(mesh.skin.get_bind_bone(bind))
