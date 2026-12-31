extends Node
## Heridas de bala de un infectado (Z11). Máximo 8. Cada herida queda anclada al hueso más cercano al impacto y se
## dibuja con un shader de proyección en el material_overlay del cuerpo (los Decal no se ven en Compatibility, el
## renderizador del teléfono). La posición se recalcula a 20 Hz, solo mientras hay heridas y el cuerpo se mueve.

const SHADER := preload("res://actors/enemies/infected_wound.gdshader")
const MAX_WOUNDS := 8
const STEP := 0.05
## Radio de la herida en metros (el agujero mide ~0,17 de esto).
const RADIUS_MIN := 0.075
const RADIUS_MAX := 0.11

var count := 0
var _body: Node3D
var _skeleton: Skeleton3D
var _meshes: Array[MeshInstance3D] = []
var _materials: Array[ShaderMaterial] = []
var _centers: Array[PackedVector4Array] = []
var _normals: Array[PackedVector4Array] = []
var _downs: Array[PackedVector4Array] = []
var _bone := PackedInt32Array()
var _local_pos := PackedVector3Array()
var _local_normal := PackedVector3Array()
var _radius := PackedFloat32Array()
var _drip := PackedFloat32Array()
var _seed := PackedFloat32Array()
var _accum := 0.0


## Prepara los materiales (una sola vez, con la primera herida).
func setup(body: Node3D) -> void:
    _body = body
    var model := body.get("model") as Node3D
    if model == null:
        return
    var found := model.find_children("*", "Skeleton3D", true, false)
    if found.is_empty():
        return
    _skeleton = found[0] as Skeleton3D
    for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        if mi.skin == null or mi.mesh == null:
            continue
        var material := ShaderMaterial.new()
        material.shader = SHADER
        # La sangre propia del infectado (InfectedGore.dress) ya usa el overlay: la herida va en su siguiente pasada.
        var tail := mi.material_overlay
        if tail == null:
            mi.material_overlay = material
        else:
            while tail.next_pass != null:
                tail = tail.next_pass
            tail.next_pass = material
        _meshes.append(mi)
        _materials.append(material)
        var empty := PackedVector4Array()
        empty.resize(MAX_WOUNDS)
        _centers.append(empty.duplicate())
        _normals.append(empty.duplicate())
        _downs.append(empty.duplicate())
    set_process(false)


## Agrega una herida donde pegó el tiro. Devuelve false si ya hay 8 (o no hay cuerpo que herir).
func add(hit_point: Vector3, from_position: Vector3) -> bool:
    if count >= MAX_WOUNDS or _skeleton == null or _materials.is_empty():
        return false
    var normal := from_position - hit_point
    normal.y *= 0.3   # el tiro llega casi horizontal: la herida mira hacia el tirador, no al techo
    normal = normal.normalized() if normal.length() > 0.01 else Vector3.UP
    var bone := _nearest_bone(hit_point)
    var bone_world := _skeleton.global_transform * _skeleton.get_bone_global_pose(bone)
    var inverse := bone_world.affine_inverse()
    _bone.append(bone)
    _local_pos.append(inverse * hit_point)
    _local_normal.append((inverse.basis * normal).normalized())
    _radius.append(randf_range(RADIUS_MIN, RADIUS_MAX))
    _drip.append(randf_range(2.6, 4.2))
    _seed.append(randf())
    count += 1
    for material in _materials:
        material.set_shader_parameter("count", count)
    refresh()
    set_process(true)
    return true


func _process(delta: float) -> void:
    _accum += delta
    if _accum < STEP:
        return
    _accum = 0.0
    if not _body.is_visible_in_tree():
        return
    refresh()
    # Muerto y ya quieto: la herida queda donde está.
    if int(_body.get("state")) == Infected.State.DEAD and float(_body.get("_state_time")) > 4.0:
        set_process(false)


## Recalcula dónde está cada herida en el espacio de cada malla (siguen al hueso mientras camina).
func refresh() -> void:
    var skeleton_world := _skeleton.global_transform
    for m in _meshes.size():
        var mesh_instance := _meshes[m]
        if not is_instance_valid(mesh_instance):
            continue
        var to_mesh := mesh_instance.global_transform.affine_inverse()
        var scale := to_mesh.basis.get_scale().x
        var down := (to_mesh.basis * Vector3.DOWN).normalized()
        var centers := _centers[m]
        var normals := _normals[m]
        var downs := _downs[m]
        for i in count:
            var bone_world := skeleton_world * _skeleton.get_bone_global_pose(_bone[i])
            var pos := to_mesh * (bone_world * _local_pos[i])
            var normal := (to_mesh.basis * (bone_world.basis * _local_normal[i])).normalized()
            centers[i] = Vector4(pos.x, pos.y, pos.z, _radius[i] * scale)
            normals[i] = Vector4(normal.x, normal.y, normal.z, _drip[i])
            downs[i] = Vector4(down.x, down.y, down.z, _seed[i])
        _centers[m] = centers
        _normals[m] = normals
        _downs[m] = downs
        var material := _materials[m]
        material.set_shader_parameter("w_center", centers)
        material.set_shader_parameter("w_normal", normals)
        material.set_shader_parameter("w_down", downs)


func _nearest_bone(point: Vector3) -> int:
    var best := 0
    var best_distance := INF
    for i in _skeleton.get_bone_count():
        var distance := (_skeleton.global_transform * _skeleton.get_bone_global_pose(i)).origin.distance_squared_to(point)
        if distance < best_distance:
            best_distance = distance
            best = i
    return best
