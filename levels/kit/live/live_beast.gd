extends Node3D
## Skull dentro de una escena en vivo. Usa sus propios movimientos (quieto, caminar, correr, golpe…) y no se hornea como las personas.
## Cada plano trae: clip, desde, lazo, vel (o `reloj` [[segundo, segundo del movimiento]…], para acelerarlo o sostenerlo); `ruta` [[segundo, x, y, z, mira]…]; `giros` {hueso: [[segundo, x, y, z]…]} en grados y en los
## ejes del cuerpo (x: su izquierda, y: arriba, z: adelante), encima del movimiento; `brasa` [[segundo, fuerza]…]. Para darse vuelta parado: `pasos`
## [[segundo en que levanta, segundo en que pisa, "l" o "r", rumbo adonde llega esa bota]…], con las botas clavadas en el piso entre medio.

const FEET := preload("res://actors/enemies/stalker/stalker_feet.gd")
const LIGHT_AT := Vector3(0.039, 1.60, 0.74)   # delante del vientre, en el modelo en reposo

var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _materials: Array[BaseMaterial3D] = []
var _halo: OmniLight3D


func build(spec: Dictionary, layers: int) -> void:
    name = "Skull"
    var model := (load(spec["model"]) as PackedScene).instantiate() as Node3D
    add_child(model)
    _skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    _player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
    _player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        mesh.extra_cull_margin = 4.0
        mesh.layers = layers
        mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
        for i in mesh.mesh.get_surface_count():
            var material := mesh.mesh.surface_get_material(i).duplicate() as BaseMaterial3D
            material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
            material.cull_mode = BaseMaterial3D.CULL_DISABLED
            material.metallic_specular = 0.28
            material.normal_scale = 0.65
            material.albedo_color = Color(0.97, 0.91, 0.83)
            mesh.set_surface_override_material(i, material)
            _materials.append(material)
    _halo = OmniLight3D.new()
    _halo.light_color = Color(1.0, 0.42, 0.14)
    _halo.omni_range = 2.6
    _halo.light_specular = 0.3
    add_child(_halo)
    visible = false


func pose(spec: Dictionary, t: float) -> void:
    var way := _mix(spec["ruta"], t)
    position = Vector3(way[0], way[1], way[2])
    rotation = Vector3(0.0, deg_to_rad(way[3]), 0.0)
    var clip: String = spec["clip"]
    var at := _mix(spec["reloj"], t, 1)[0] if spec.has("reloj") else float(spec.get("desde", 0.0)) + t * float(spec.get("vel", 1.0))
    var length := _player.get_animation(clip).length
    _player.play(clip)
    _player.seek(fmod(at, length) if spec.get("lazo", true) else clampf(at, 0.0, length - 0.001), true)
    _player.advance(0.0)
    if spec.has("pasos"):
        _walk_around(spec, t)
    var turns: Dictionary = spec.get("giros", {})
    var to_body := _skeleton.global_transform.basis.orthonormalized().inverse() * global_transform.basis.orthonormalized()
    for bone: String in turns:   # en el orden en que vienen: del tronco hacia la mano
        var i := _skeleton.find_bone(bone)
        var angle := _mix(turns[bone], t, 3)
        var turn := to_body * Basis.from_euler(Vector3(deg_to_rad(angle[0]), deg_to_rad(angle[1]), deg_to_rad(angle[2]))) * to_body.inverse()
        var now := _skeleton.get_bone_global_pose(i)
        var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(i)).basis.orthonormalized()
        _skeleton.set_bone_pose_rotation(i, (parent.inverse() * turn * now.basis.orthonormalized()).get_rotation_quaternion())
    var breath := 0.5 + 0.5 * sin(t * TAU / 2.5 - 0.6)
    var ember := (0.75 + 0.45 * breath) * (_mix(spec["brasa"], t, 1)[0] if spec.has("brasa") else 1.0)
    for material in _materials:
        material.emission_energy_multiplier = 0.95 * ember
    _halo.light_energy = 0.17 * ember
    var spine := _skeleton.find_bone("spine_01")
    _halo.global_position = _skeleton.global_transform * _skeleton.get_bone_global_pose(spine) * _skeleton.get_bone_global_rest(spine).affine_inverse() * LIGHT_AT


## Da los pasos que trae el plano: cada bota parte de donde estaba y llega al rumbo nuevo.
func _walk_around(spec: Dictionary, t: float) -> void:
    var feet := FEET.new()
    var last := [[], []]
    for step: Array in spec["pasos"]:
        var side := 0 if step[2] == "l" else 1
        var from: Array = last[side]
        if from.is_empty():
            var start := _mix(spec["ruta"], 0.0)
            from = [Vector3(start[0], start[1], start[2]), deg_to_rad(start[3])]
        var at := _mix(spec["ruta"], step[1])
        var to := [Vector3(at[0], at[1], at[2]), deg_to_rad(step[3])]
        feet.add(step[0], step[1], side, from[0], from[1], to[0], to[1])
        last[side] = to
    feet.apply(_skeleton, _skeleton.global_transform, t)


## Lo que valen los `values` números de esa lista en el segundo t: suave de un punto al otro, o parejo si el punto trae uno más al final.
static func _mix(points: Array, t: float, values := 4) -> PackedFloat32Array:
    var out := PackedFloat32Array(points[0].slice(1, values + 1))
    for k in range(1, points.size()):
        var w := smoothstep(float(points[k - 1][0]), maxf(float(points[k][0]), float(points[k - 1][0]) + 0.001), t) if points[k].size() < values + 2 else clampf(inverse_lerp(float(points[k - 1][0]), float(points[k][0]), t), 0.0, 1.0)
        for i in out.size():
            out[i] = lerpf(out[i], float(points[k][i + 1]), w)
    return out
