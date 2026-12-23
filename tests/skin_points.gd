extends RefCounted
## Dónde queda de verdad cada vértice de una malla con huesos en la pose de este cuadro (en metros del mundo). Llamar cuando el esqueleto
## ya terminó (skeleton_updated). Cada entrada es [punto en reposo, punto en la pose].


static func of(skeleton: Skeleton3D, piece: String) -> Array:
    var mesh := skeleton.find_child(piece, true, false) as MeshInstance3D
    var bones: Array[Transform3D] = []
    for i in mesh.skin.get_bind_count():
        var bone := skeleton.find_bone(mesh.skin.get_bind_name(i)) if mesh.skin.get_bind_name(i) != &"" else mesh.skin.get_bind_bone(i)
        bones.append(skeleton.global_transform * skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(i))
    var out := []
    for s in mesh.mesh.get_surface_count():
        var a := mesh.mesh.surface_get_arrays(s)
        var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
        var n: int = a[Mesh.ARRAY_BONES].size() / points.size()
        for v in points.size():
            var at := Vector3.ZERO
            for k in n:
                at += float(a[Mesh.ARRAY_WEIGHTS][v * n + k]) * (bones[a[Mesh.ARRAY_BONES][v * n + k]] * points[v])
            out.append([points[v], at])
    return out


## Lo mismo, más puntos intermedios de cada triángulo: para medir distancias a la tela y no solo a sus esquinas.
static func filled(skeleton: Skeleton3D, piece: String) -> Array:
    var points := of(skeleton, piece)
    var mesh := (skeleton.find_child(piece, true, false) as MeshInstance3D).mesh
    var out := points.duplicate()
    var first := 0
    for s in mesh.get_surface_count():
        var a := mesh.surface_get_arrays(s)
        for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
            var c: Array = [points[first + a[Mesh.ARRAY_INDEX][t]], points[first + a[Mesh.ARRAY_INDEX][t + 1]], points[first + a[Mesh.ARRAY_INDEX][t + 2]]]
            for w: Vector3 in [Vector3(1, 1, 1) / 3.0, Vector3(0.5, 0.5, 0), Vector3(0, 0.5, 0.5), Vector3(0.5, 0, 0.5), Vector3(0.6, 0.2, 0.2), Vector3(0.2, 0.6, 0.2), Vector3(0.2, 0.2, 0.6)]:
                out.append([c[0][0] * w.x + c[1][0] * w.y + c[2][0] * w.z, c[0][1] * w.x + c[1][1] * w.y + c[2][1] * w.z])
        first += a[Mesh.ARRAY_VERTEX].size()
    return out


## Los triángulos de la malla: cada uno, tres entradas [punto en reposo, punto en la pose].
static func triangles(skeleton: Skeleton3D, piece: String) -> Array:
    var points := of(skeleton, piece)
    var mesh := (skeleton.find_child(piece, true, false) as MeshInstance3D).mesh
    var out := []
    var first := 0
    for s in mesh.get_surface_count():
        var a := mesh.surface_get_arrays(s)
        for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
            out.append([points[first + a[Mesh.ARRAY_INDEX][t]], points[first + a[Mesh.ARRAY_INDEX][t + 1]], points[first + a[Mesh.ARRAY_INDEX][t + 2]]])
        first += a[Mesh.ARRAY_VERTEX].size()
    return out
