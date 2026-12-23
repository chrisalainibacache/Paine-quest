extends "res://tests/test_case.gd"
## Rendijas trampa en las salas de los capítulos 1 y 2: un hueco entre dos cosas sólidas casi tan ancho como Isabella (0,56 m)
## la deja entrar y no la deja salir. Lo encontró el jugador automático entre dos asientos del vagón: partida perdida.
## Primero busca los huecos de ese ancho pegados a donde ella puede pararse; después la empuja adentro con física real y prueba
## a sacarla en 16 direcciones. Un hueco tiene que ser claramente más angosto (no entra) o más ancho (pasa).
## Uso: godot --headless --path . -s res://tests/traps_test.gd

const REACH := preload("res://tests/room_reach.gd")
const CHAPTER_DIRS := ["res://levels/station/", "res://levels/tracks/"]
const WIDTH := REACH.RADIUS * 2.0
## Diferencia de ancho que se considera dudosa.
const SLACK := 0.03
const STEP := 0.05
## Cápsula delgada con que se mide el ancho del hueco, y hasta dónde se corre a cada lado.
const THIN := 0.2
const TRAVEL := 0.2
const SPEED := 3.0
const AROUND: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]
const AXES: Array[Vector3] = [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0.7071, 0, 0.7071), Vector3(0.7071, 0, -0.7071)]

var _query: PhysicsShapeQueryParameters3D
var _space: PhysicsDirectSpaceState3D
var _isabella: CharacterBody3D


func _run() -> void:
    GameState.new_game()
    var capsule := CapsuleShape3D.new()
    capsule.radius = THIN
    capsule.height = REACH.HEIGHT
    _query = PhysicsShapeQueryParameters3D.new()
    _query.shape = capsule
    _query.collision_mask = 1
    # El cuerpo de Isabella sin su script: la misma cápsula y la misma física.
    _isabella = CharacterBody3D.new()
    var source: Node = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
    _isabella.add_child(source.get_node("Collision").duplicate())
    source.free()
    _isabella.collision_layer = 0
    root.add_child(_isabella)
    for dir: String in CHAPTER_DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn"):
                await _check_room(dir + file)
    _isabella.free()
    _finish()


func _check_room(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Node3D
    root.add_child(room)
    await _frames(3)
    var name := path.get_file().get_basename()
    var spawns := room.get_node_or_null("Spawns")
    if spawns == null:
        room.free()
        return
    _space = room.get_world_3d().direct_space_state
    var reach := REACH.new(_space, REACH.room_bounds(room), 1)
    # Casillas de STEP pegadas a donde Isabella puede pararse -> ese lugar.
    var near := {}
    for spawn: Node3D in spawns.get_children():
        reach.flood(spawn.global_position)
        for cell: Vector3i in reach.cells:
            if AROUND.all(func(side: Vector3i) -> bool: return reach.cells.has(cell + side)):
                continue   # en medio del piso no hay hueco
            var stand := Vector3(cell.x * REACH.CELL, reach.cells[cell], cell.y * REACH.CELL)
            for dx in range(-8, 9):
                for dz in range(-8, 9):
                    var key := Vector3i(roundi(stand.x / STEP) + dx, roundi(stand.z / STEP) + dz, cell.z)
                    if not near.has(key) or dx * dx + dz * dz < int(near[key][1]):
                        near[key] = [stand, dx * dx + dz * dz]
    var found: Array[Vector3] = []
    for key: Vector3i in near:
        var stand: Vector3 = near[key][0]
        var p := Vector3(key.x * STEP, stand.y, key.y * STEP)
        if _tight(p) and found.all(func(q: Vector3) -> bool: return q.distance_to(p) > 0.6) and _traps(stand, p):
            found.append(_isabella.global_position.snappedf(0.01))
    _check(found.is_empty(), "%s: sin rendijas donde Isabella quede atrapada %s" % [name, found if not found.is_empty() else ""])
    room.free()


## ¿El hueco que pasa por `p` mide casi lo mismo que Isabella?
func _tight(p: Vector3) -> bool:
    _query.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * (REACH.LIFT + REACH.HEIGHT * 0.5))
    _query.motion = Vector3.ZERO
    if not _space.intersect_shape(_query, 1).is_empty():
        return false
    for axis in AXES:
        var width := THIN * 2.0
        for side: float in [1.0, -1.0]:
            _query.motion = axis * TRAVEL * side
            var free := _space.cast_motion(_query)[0]
            if free >= 1.0:
                width = INF
                break
            width += free * TRAVEL
        if absf(width - WIDTH) <= SLACK:
            return true
    return false


## La empuja desde `stand` hacia `p`, como quien se arrima a mirar algo, y después intenta salir hacia todos lados.
func _traps(stand: Vector3, p: Vector3) -> bool:
    _isabella.global_position = stand + Vector3.UP * 0.01
    _push(p - stand, 40)
    var stuck := _isabella.global_position
    for i in 16:
        _isabella.global_position = stuck
        _push(Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0), 30)
        if _isabella.global_position.distance_to(stuck) > 0.05:
            return false
    _isabella.global_position = stuck
    return true


func _push(direction: Vector3, frames: int) -> void:
    direction.y = 0.0
    for i in frames:
        _isabella.velocity = direction.normalized() * SPEED + Vector3.DOWN * (0.0 if _isabella.is_on_floor() else 1.0)
        _isabella.move_and_slide()
