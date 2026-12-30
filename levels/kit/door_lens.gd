extends RefCounted
## Cámara de la puerta del vagón, con Rojas en su asiento (levels/kit/interact/stalker_siege.gd): la misma desde que Isabella entra hasta que
## Skull se calla. Así la puerta nunca cambia de imagen.

const FROM := Vector3(3.05, 1.66, 0.12)
const TO := Vector3(0.0, 1.0, -0.12)
const FOV := 54.0
## Más adentro del coche que esto, ella le taparía el lente: sigue la cámara de la sala.
const LIMIT := 1.75

var _room: Room
var _wall := Vector3.ZERO
var _camera: Camera3D


func _init(room: Room, holder: Node3D, wall: Vector3) -> void:
    _room = room
    _wall = wall
    _camera = Camera3D.new()
    _camera.fov = FOV
    holder.add_child(_camera)
    _camera.look_at_from_position(wall + FROM, wall + TO)


func tick(player: Player, wanted: bool) -> void:
    var near := player.global_position.x - _wall.x < LIMIT + (0.2 if _camera.current else 0.0)
    if wanted and near:
        if not _camera.current:
            _camera.make_current()
            player.set_camera(_camera)
    elif _camera.current:
        _room.pick_camera_for(player)
        _room.get_active_camera().make_current()
        player.set_camera(_room.get_active_camera())
