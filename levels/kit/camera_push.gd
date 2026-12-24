extends RefCounted
## Acercamiento de una cámara fija hacia algo, como un lente que se cierra: la cámara no se mueve, así que sirve también con el fondo
## prerenderizado (la imagen se recorta igual). `close`: 1 = cuadro entero, 0,5 = el doble de cerca.


static func toward(room: Node, camera: Camera3D, target: Vector3, close: float) -> void:
    var view := camera.get_viewport().get_visible_rect().size
    var half := tan(deg_to_rad(camera.fov) * 0.5)
    var local := camera.global_transform.affine_inverse() * target
    var depth := maxf(-local.z, 0.1)
    var aspect := view.x / view.y
    var center := Vector2(0.5 + 0.5 * local.x / (depth * half * aspect), 0.5 - 0.5 * local.y / (depth * half))
    center = center.lerp(Vector2(0.5, 0.5), smoothstep(0.75, 1.0, close)).clamp(Vector2.ONE * close * 0.5, Vector2.ONE * (1.0 - close * 0.5))
    var height := 2.0 * camera.near * half
    camera.set_frustum(height * close, Vector2((center.x - 0.5) * height * aspect, (0.5 - center.y) * height), camera.near, camera.far)
    _crop(room, center, close)


static func reset(room: Node, camera: Camera3D) -> void:
    if is_instance_valid(camera):
        camera.projection = Camera3D.PROJECTION_PERSPECTIVE
    _crop(room, Vector2(0.5, 0.5), 1.0)


static func _crop(room: Node, center: Vector2, close: float) -> void:
    if not is_instance_valid(room):
        return
    var picture := room.get_node_or_null("PrerenderedBackground")
    if picture != null:
        picture.crop(center, close)
