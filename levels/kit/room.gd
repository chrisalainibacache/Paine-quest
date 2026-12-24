class_name Room
extends Node3D
## Raíz de cada sala. Administra sus cámaras fijas y los puntos de aparición.
## Una sala = una escena en levels/<zona>/.

signal camera_changed(camera: Camera3D)

@export var room_name: String = ""
## Ambiente en bucle asignado a esta sala (AUDIO_PLAN.md §5).
@export var ambience: StringName = &""
## Cinemática que se reproduce al entrar por primera vez a esta sala.
@export var cinematic: String = ""
## Sala a oscuras (apagón): Isabella enciende la linterna.
@export var dark: bool = false
## Lo que piensa Isabella la primera vez que entra (se muestra una sola vez).
@export var intro_lines: PackedStringArray = []

var _inside: Array[CameraZone] = []
var _active: CameraZone
## Cámara de una escena en curso (live_scene.gd): mientras exista, las zonas anotan cuál les toca pero no la cambian.
var scene_camera: Camera3D


## Objetos de pared o de techo: no estorban, no se les pone cuerpo sólido.
const NOT_SOLID_PROPS := ["hanging_lamp", "wall_clock", "sodium_lamp", "travel_poster", "station_sign", "window_arch", "stain", "decal", "field_radio"]


func _ready() -> void:
    for zone: CameraZone in find_children("*", "CameraZone", true, false):
        zone.player_entered.connect(_on_zone_entered)
        zone.player_exited.connect(_on_zone_exited)
    _solidify_props()
    _solidify_render_details()


## Todo mueble apoyado en el piso (bancas, escaleras, carpas, tableros, barreras…) tiene que frenar a Isabella: a los que
## no traen colisión propia se les agrega una caja del tamaño del objeto.
func _solidify_props() -> void:
    for group_name in ["Props", "DetailProps"]:
        var group := get_node_or_null(group_name)
        if group == null:
            continue
        for child in group.get_children():
            var prop := child as Node3D
            if prop == null or not prop.scene_file_path.begins_with("res://levels/kit/props/"):
                continue
            if NOT_SOLID_PROPS.has(prop.scene_file_path.get_file().get_basename()):
                continue
            var box := _prop_bounds(prop)
            # Solo cosas que estorban: altas, con cuerpo y apoyadas en el piso (no colgadas de un muro o del techo).
            if box.size == Vector3.ZERO or box.size.y < 0.4 or maxf(box.size.x, box.size.z) < 0.3 or box.position.y > 0.55:
                continue

            # Algunos muebles tienen una sola pieza sólida (p. ej. una tabla del banco).
            # No basta con encontrar cualquier CollisionShape3D: comprobamos que las colisiones
            # existentes cubran el volumen general del mueble antes de darlo por resuelto.
            var collision_bounds := AABB()
            var collision_volume := 0.0
            var first_collision := true
            for shape_node in prop.find_children("*", "CollisionShape3D", true, false):
                var existing := shape_node as CollisionShape3D
                if existing.shape == null or existing.disabled:
                    continue
                # Los props modulares usan BoxShape3D. Las formas no cúbicas no
                # cuentan como cobertura completa: se añade el AABB general del mueble.
                if not existing.shape is BoxShape3D:
                    continue
                var box_shape := existing.shape as BoxShape3D
                var local_bounds := AABB(-box_shape.size * 0.5, box_shape.size)
                var shape_bounds := existing.global_transform * local_bounds
                collision_bounds = shape_bounds if first_collision else collision_bounds.merge(shape_bounds)
                collision_volume += shape_bounds.size.x * shape_bounds.size.y * shape_bounds.size.z
                first_collision = false
            if not first_collision:
                var prop_volume := maxf(box.size.x * box.size.y * box.size.z, 0.001)
                var coverage_ratio := collision_volume / prop_volume
                var covered := (
                    collision_bounds.size.x >= box.size.x * 0.7
                    and collision_bounds.size.y >= box.size.y * 0.6
                    and collision_bounds.size.z >= box.size.z * 0.7
                    and coverage_ratio >= 0.22
                )
                if covered:
                    continue

            var body := StaticBody3D.new()
            body.name = "%sAutoCollision" % String(prop.name)
            var shape := CollisionShape3D.new()
            var cube := BoxShape3D.new()
            cube.size = Vector3(maxf(box.size.x, 0.25), box.size.y, maxf(box.size.z, 0.25))
            shape.shape = cube
            body.add_child(shape)
            add_child(body)
            body.global_position = box.get_center()


## El detalle que solo se dibuja en el fondo prerenderizado (sillas, máquinas, autos, cajas) también frena a Isabella:
## data/render_colliders/<sala>.json lo genera tools/prerender/bake_detail_colliders.gd.
func _solidify_render_details() -> void:
    var path := "res://data/render_colliders/%s.json" % scene_file_path.get_file().get_basename()
    if scene_file_path == "" or not FileAccess.file_exists(path):
        return
    var boxes: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not (boxes is Array):
        return
    var holder := Node3D.new()
    holder.name = "RenderColliders"
    add_child(holder)
    for entry: Dictionary in boxes:
        var body := StaticBody3D.new()
        body.name = String(entry.get("n", "Detail"))
        var shape := CollisionShape3D.new()
        var cube := BoxShape3D.new()
        var size: Array = entry["s"]
        cube.size = Vector3(size[0], size[1], size[2])
        shape.shape = cube
        body.add_child(shape)
        holder.add_child(body)
        var center: Array = entry["c"]
        body.position = Vector3(center[0], center[1], center[2])


func _prop_bounds(node: Node3D) -> AABB:
    var merged := AABB()
    var first := true
    for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
        var mesh_instance := mesh_node as MeshInstance3D
        if mesh_instance.mesh == null or not mesh_instance.visible:
            continue
        var box := mesh_instance.global_transform * mesh_instance.get_aabb()
        merged = box if first else merged.merge(box)
        first = false
    return merged


## Posición y orientación donde aparece Isabella (Marker3D hijo de "Spawns").
func get_spawn(spawn_id: String) -> Transform3D:
    var marker := get_node_or_null("Spawns/" + spawn_id) as Node3D
    if marker == null:
        push_warning("Sala %s: no existe el spawn '%s'" % [name, spawn_id])
        return Transform3D.IDENTITY
    return marker.global_transform


## Elige la cámara inicial según dónde quedó Isabella (se llama tras ubicarla).
func pick_camera_for(body: Node3D) -> void:
    _inside.clear()
    var zones: Array = find_children("*", "CameraZone", true, false)
    for zone: CameraZone in zones:
        if zone.get_camera() != null and zone.overlaps_body(body):
            _inside.append(zone)
    # En el primer frame de una sala, el motor de física puede no haber
    # actualizado overlaps_body todavía. Usa la zona geométricamente más
    # cercana para que nunca quede Isabella sin cámara durante el fundido.
    if _inside.is_empty():
        var fallback := _nearest_camera_zone(body.global_position, zones)
        if fallback:
            _inside.append(fallback)
    _refresh()


func _nearest_camera_zone(position: Vector3, zones: Array) -> CameraZone:
    var best: CameraZone
    var best_distance := INF
    for zone: CameraZone in zones:
        if zone.get_camera() == null:
            continue
        var distance := zone.global_position.distance_squared_to(position)
        var shape := zone.get_node_or_null("Zone") as CollisionShape3D
        if shape and shape.shape is BoxShape3D:
            var local := shape.global_transform.affine_inverse() * position
            var half := (shape.shape as BoxShape3D).size * 0.5
            var closest := Vector3(
                clampf(local.x, -half.x, half.x),
                clampf(local.y, -half.y, half.y),
                clampf(local.z, -half.z, half.z)
            )
            var closest_world := shape.global_transform * closest
            distance = (closest_world - position).length_squared()
        if distance < best_distance:
            best_distance = distance
            best = zone
    return best


func get_active_camera() -> Camera3D:
    return _active.get_camera() if _active else null


func _on_zone_entered(zone: CameraZone) -> void:
    _inside.erase(zone)
    _inside.append(zone)
    _refresh()


func _on_zone_exited(zone: CameraZone) -> void:
    _inside.erase(zone)
    # Si Isabella salió de todas las zonas, se mantiene la última cámara.
    if not _inside.is_empty():
        _refresh()


func _refresh() -> void:
    if _inside.is_empty():
        return
    # La más reciente gana; a igualdad, la de mayor prioridad.
    var best: CameraZone = _inside[-1]
    for zone in _inside:
        if zone.camera_priority > best.camera_priority:
            best = zone
    var camera := best.get_camera()
    if camera == null:
        return
    if is_instance_valid(scene_camera):
        _active = best
        return
    if best == _active:
        if not camera.current:   # venía de una vista prestada (stalker_lens.gd): el stick tiene que volver con ella
            camera.make_current()
            camera_changed.emit(camera)
        return
    _active = best
    camera.make_current()
    camera_changed.emit(camera)
