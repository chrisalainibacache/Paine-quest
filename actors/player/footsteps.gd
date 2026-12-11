extends Node
## Pasos según el piso (Isabella e infectados) e impacto de bala contra muros.
## El piso se lee del metadato `surface` del StaticBody (lo escribe tools/level_gen/roomkit.py según el
## material: concrete, tiles, wood, gravel, metal, dirt). Sin metadato: concreto.
## Los pasos se sincronizan con los pies: se detecta cuando el hueso del pie baja y toca el piso.

const DEFAULT_SURFACE := "concrete"
const SURFACES: Array[String] = ["concrete", "tiles", "wood", "gravel", "metal", "dirt"]
## Tipo de impacto de bala según el piso/material del muro.
const IMPACT_OF := {"wood": "impact_wood", "metal": "impact_metal"}
const PITCH_JITTER := 0.05  # ±5 % de tono al azar
const AIR_MARGIN := 0.08    # el pie «vuela» si sube tanto sobre su punto más bajo
const CONTACT_MARGIN := 0.035  # y «pisa» al volver a bajar de esto
const LOW_DRIFT := 0.06    # m/s que sube el «piso» de cada pie para corregir lecturas viejas
const MIN_GAP := 0.18       # s mínimos entre dos pasos
const FALLBACK_STRIDE := 0.5  # s entre pasos si no se encuentra el esqueleto

var volume_db := -9.0
var min_speed := 0.8
var _body: CharacterBody3D
var _skeleton: Skeleton3D
var _feet: Array[Dictionary] = []
var _since_step := 1.0
var _search_timer := 0.0
var _fallback_timer := 0.0


## Se engancha al cuerpo (`Player` o `Infected`); devuelve self para encadenar.
func setup(body: CharacterBody3D, volume: float) -> Node:
    _body = body
    volume_db = volume
    name = "Footsteps"
    return self


func _physics_process(delta: float) -> void:
    if _body == null or not is_instance_valid(_body):
        return
    _since_step += delta
    var speed := Vector2(_body.velocity.x, _body.velocity.z).length()
    if _skeleton == null:
        _search_timer -= delta
        if _search_timer <= 0.0:
            _search_timer = 0.5
            _find_feet()
    if speed < min_speed:
        _fallback_timer = FALLBACK_STRIDE * 0.5
        for foot in _feet:
            foot["air"] = false
        return
    if _feet.is_empty():
        _fallback_timer -= delta
        if _fallback_timer <= 0.0:
            _fallback_timer = FALLBACK_STRIDE
            step()
        return
    for foot in _feet:
        var y := _foot_height(foot["bone"])
        foot["low"] = minf(foot["low"] + LOW_DRIFT * delta, y)  # el punto más bajo sube despacio: se adapta al clip
        if y > foot["low"] + AIR_MARGIN:
            foot["air"] = true
        elif foot["air"] and y < foot["low"] + CONTACT_MARGIN:
            foot["air"] = false
            if _since_step >= MIN_GAP and _body.is_on_floor():
                step()


## Suena un paso sobre el piso actual.
func step() -> void:
    _since_step = 0.0
    var surface := surface_below(_body)
    Sfx.play("step_" + surface, _body.global_position, volume_db, PITCH_JITTER)


func _foot_height(bone: int) -> float:
    var pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(bone)
    return pose.origin.y - _body.global_position.y


func _find_feet() -> void:
    for node: Node in _body.find_children("*", "Skeleton3D", true, false):
        var skeleton := node as Skeleton3D
        var found: Array[Dictionary] = []
        for i in skeleton.get_bone_count():
            var bone_name := skeleton.get_bone_name(i).to_lower()
            if bone_name.contains("foot") and not bone_name.contains("toe"):
                found.append({"bone": i, "low": 99.0, "air": false})
        if found.size() >= 2:
            _skeleton = skeleton
            _feet = found
            return


## Tipo de piso bajo el cuerpo: rayo hacia abajo y lectura del metadato `surface`.
static func surface_below(body: Node3D) -> String:
    var from := body.global_position + Vector3.UP * 0.3
    var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.5)
    query.collision_mask = 1
    var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return DEFAULT_SURFACE
    return surface_of(hit.collider)


static func surface_of(collider: Object) -> String:
    if collider is Node and (collider as Node).has_meta("surface"):
        var surface := String((collider as Node).get_meta("surface"))
        if surface in SURFACES:
            return surface
    return DEFAULT_SURFACE


## Bala que no da a un infectado: rebote o chispa donde pega en el muro (madera, metal o muro).
static func shot_impact(body: Node3D, origin: Vector3, direction: Vector3, max_range: float = 14.0) -> void:
    var query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * max_range)
    query.collision_mask = 1
    var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty():
        return
    var kind: String = IMPACT_OF.get(surface_of(hit.collider), "impact_wall")
    Sfx.play(kind, hit.position, -4.0, 0.06)
