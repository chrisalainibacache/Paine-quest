extends RefCounted
## Al volver a una sala con infectados sueltos, nadie espera pegado a la puerta: los que están de pie a menos de MIN_DISTANCE
## de Isabella pasan al punto de llegada más lejano de la sala. Antes quedaban a 0,6 m y mordían antes de poder reaccionar.
## Solo en salas ya visitadas: la primera vez se respeta la posición que eligió el diseño. Lo llama SceneLoader._settle.

const MIN_DISTANCE := 3.0
## Si la sala no da para alejarlo, al menos no ataca durante este tiempo.
const GRACE := 2.0
const STEP := 0.75
const RINGS := 4
## Separación mínima entre infectados recolocados.
const SPACING := 0.7


static func apply(room: Room, player: Player) -> void:
    var close: Array[Infected] = []
    var taken: Array[Vector3] = [player.global_position]
    for enemy: Infected in room.find_children("*", "Infected", true, false):
        if not enemy.is_in_group("enemies"):
            continue
        if enemy.is_standing() and enemy.global_position.distance_to(player.global_position) < MIN_DISTANCE:
            close.append(enemy)
        else:
            taken.append(enemy.global_position)
    if close.is_empty():
        return
    var spots := _spots(room, player.global_position)
    for enemy in close:
        var placed := false
        for spot in spots:
            if _is_free(enemy, spot, taken):
                enemy.relocate(spot)
                taken.append(spot)
                placed = true
                break
        if not placed:
            enemy.hold_attack(GRACE)


## Puntos alrededor de los marcadores de llegada, del más lejano al más cercano, en el mismo piso que Isabella.
static func _spots(room: Room, from: Vector3) -> Array[Vector3]:
    var markers: Array[Vector3] = []
    for marker: Node3D in room.get_node("Spawns").get_children():
        if absf(marker.global_position.y - from.y) < 0.6 and marker.global_position.distance_to(from) >= MIN_DISTANCE:
            markers.append(marker.global_position)
    markers.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_to(from) > b.distance_to(from))
    var spots: Array[Vector3] = []
    for marker in markers:
        spots.append(marker)
        for ring in range(1, RINGS + 1):
            for i in 8:
                var spot := marker + Vector3(STEP * ring, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 8.0)
                if spot.distance_to(from) >= MIN_DISTANCE and _clear_line(room, marker, spot):
                    spots.append(spot)
    return spots


## Sin muro ni mueble entre el marcador y el punto: así nunca queda al otro lado de una pared.
static func _clear_line(room: Room, marker: Vector3, spot: Vector3) -> bool:
    var query := PhysicsRayQueryParameters3D.create(marker + Vector3.UP * 0.4, spot + Vector3.UP * 0.4, 1)
    return room.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


static func _is_free(enemy: Infected, spot: Vector3, taken: Array[Vector3]) -> bool:
    for other in taken:
        if other.distance_to(spot) < SPACING:
            return false
    var at := Transform3D(Basis.IDENTITY, spot + Vector3.UP * 0.1)
    return not enemy.test_move(at, Vector3.ZERO) and enemy.test_move(at, Vector3.DOWN * 0.6)
