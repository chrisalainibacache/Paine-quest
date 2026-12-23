extends SceneTree
## Mochila de Isabella para jugar: la del modelo cuelga rígida del pecho, a casi 5 cm de la espalda, y se ve flotando al agacharse. Esta
## copia va apoyada en la chaqueta y se mueve con ella, a la misma altura. Se puede volver a correr si cambia isabella.glb.
## Uso: godot --headless --path . -s res://tools/bake_backpack.gd
const BODY := "res://assets/characters/isabella/isabella.glb"
const OUT := "res://assets/characters/isabella/mochila_juego.res"
const PRESS := 0.004   # cuánto se hunde en la tela, para que no quede una rendija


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
    var jacket := _surface(model.find_child("Chaqueta", true, false))
    var inside := _surface(pack)
    var mesh := ArrayMesh.new()
    for s in pack.mesh.get_surface_count():
        var a := pack.mesh.surface_get_arrays(s)
        _sew(a)
        var n: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
        for v in a[Mesh.ARRAY_VERTEX].size():
            var y: float = clampf(a[Mesh.ARRAY_VERTEX][v].y, 1.07, 1.36)
            a[Mesh.ARRAY_VERTEX][v].z += _depth(jacket, y, true) - _depth(inside, y, false) + PRESS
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


## Las dos mitades de la mochila siguen la misma curva en la costura del medio, pero cortada en puntos distintos, y al doblarse se abría
## una rendija. Le agrega a cada mitad los puntos de la otra: así las dos pasan por los mismos y no se separan.
func _sew(a: Array) -> void:
    var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var cuts := {}   # {"índice índice" del borde: puntos que se le agregan, de arriba abajo}
    for one: Array in _chains(a, -1.0):
        for two: Array in _chains(a, 1.0):
            if points[one[0]].distance_to(points[two[0]]) > 0.005 or points[one[-1]].distance_to(points[two[-1]]) > 0.005:
                continue
            for pair: Array in [[one, two], [two, one]]:
                for k in pair[0].size() - 1:
                    var high: Vector3 = points[pair[0][k]]
                    var low: Vector3 = points[pair[0][k + 1]]
                    var between: Array = pair[1].slice(1, -1).filter(func(v: int) -> bool: return points[v].y < high.y and points[v].y > low.y)
                    if not between.is_empty():
                        cuts["%d %d" % [pair[0][k], pair[0][k + 1]]] = between
            a[Mesh.ARRAY_VERTEX][two[0]] = points[one[0]]
            a[Mesh.ARRAY_VERTEX][two[-1]] = points[one[-1]]
    var index := PackedInt32Array()
    var added := 0
    for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
        var corner := [a[Mesh.ARRAY_INDEX][t], a[Mesh.ARRAY_INDEX][t + 1], a[Mesh.ARRAY_INDEX][t + 2]]
        var fan := []
        for k in 3:
            var from: int = corner[k]
            var to: int = corner[(k + 1) % 3]
            var down := cuts.has("%d %d" % [from, to])
            if not down and not cuts.has("%d %d" % [to, from]):
                continue
            var line := [from]
            var extra: Array = cuts["%d %d" % [from, to]].duplicate() if down else cuts["%d %d" % [to, from]].duplicate()
            if not down:
                extra.reverse()
            for other: int in extra:
                line.append(_copy(a, from, to, other))
                added += 1
            line.append(to)
            for n in line.size() - 1:
                fan.append_array([line[n], line[n + 1], corner[(k + 2) % 3]])
            break
        index.append_array(fan if not fan.is_empty() else corner)
    a[Mesh.ARRAY_INDEX] = index
    print("costura: %d puntos agregados" % added)


## Punto nuevo en el borde `from`-`to`, en el mismo lugar que `other` (de la otra mitad). La tela y la luz, a medio camino en su propio borde.
func _copy(a: Array, from: int, to: int, other: int) -> int:
    var count: int = a[Mesh.ARRAY_VERTEX].size()
    var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var share := (points[from].y - points[other].y) / (points[from].y - points[to].y)
    for kind in a.size():
        if a[kind] == null or kind == Mesh.ARRAY_INDEX:
            continue
        var stride: int = a[kind].size() / count
        for k in stride:
            var one = a[kind][from * stride + k]
            var two = a[kind][to * stride + k]
            match kind:
                Mesh.ARRAY_VERTEX: a[kind].append(points[other])
                Mesh.ARRAY_NORMAL: a[kind].append(one.lerp(two, share).normalized())
                Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2: a[kind].append(one.lerp(two, share))
                _: a[kind].append(one)
    return count


## Líneas de puntos de la costura (x = 0) de una mitad, cada una de arriba abajo.
func _chains(a: Array, side: float) -> Array:
    var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
    var below := {}   # {punto: índice del vértice que le sigue hacia abajo}
    var top := {}     # {punto: índice} de los que no tienen nada encima
    for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
        var corner := [a[Mesh.ARRAY_INDEX][t], a[Mesh.ARRAY_INDEX][t + 1], a[Mesh.ARRAY_INDEX][t + 2]]
        var on := corner.filter(func(i: int) -> bool: return absf(points[i].x) < 0.001)
        if on.size() != 2 or signf(points[corner[0]].x + points[corner[1]].x + points[corner[2]].x) != side or points[on[0]].distance_to(points[on[1]]) < 0.001:
            continue
        on.sort_custom(func(i: int, j: int) -> bool: return points[i].y > points[j].y)
        below[points[on[0]].snappedf(0.0005)] = on[1]
        top[points[on[0]].snappedf(0.0005)] = on[0]
    for i: int in below.values():
        top.erase(points[i].snappedf(0.0005))
    var out := []
    for i: int in top.values():
        var chain := [i]
        while below.has(points[chain[-1]].snappedf(0.0005)):
            chain.append(below[points[chain[-1]].snappedf(0.0005)])
        out.append(chain)
    return out


## Puntos de la tela cerca de la columna: las esquinas de cada triángulo y su interior.
func _surface(piece: MeshInstance3D) -> PackedVector3Array:
    var out := PackedVector3Array()
    for s in piece.mesh.get_surface_count():
        var a := piece.mesh.surface_get_arrays(s)
        for t in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
            var c: Array[Vector3] = [a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][t]], a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][t + 1]], a[Mesh.ARRAY_VERTEX][a[Mesh.ARRAY_INDEX][t + 2]]]
            for i in 9:
                for j in 9 - i:
                    var p := c[0] + (c[1] - c[0]) * i / 8.0 + (c[2] - c[0]) * j / 8.0
                    if absf(p.x) < 0.08 and p.z < 0.0:
                        out.append(p)
    return out


## A esa altura, lo más atrás (la espalda) o lo más adelante (la cara de la mochila que mira a la espalda) que llega la tela.
func _depth(points: PackedVector3Array, y: float, back: bool) -> float:
    var z := INF if back else -INF
    for p in points:
        if absf(p.y - y) < 0.02:
            z = minf(z, p.z) if back else maxf(z, p.z)
    return z


func _bone(mesh: MeshInstance3D, bind: int) -> String:
    var name := String(mesh.skin.get_bind_name(bind))
    return name if name != "" else (mesh.get_parent() as Skeleton3D).get_bone_name(mesh.skin.get_bind_bone(bind))
