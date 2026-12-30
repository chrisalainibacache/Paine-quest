extends SceneTree
## Auditoría Z1/E1: un infectado persigue a Isabella con un mueble en medio. Debe rodearlo y llegar a menos de 1,2 m
## en menos de 8 s, desde 5 posiciones distintas de Isabella, con dos muebles (un armario y un estante ancho).
## Uso: godot --headless --path . -s res://tools/audit_chase.gd   (termina con código 1 si alguna posición falla)
const REACH := 1.2
const LIMIT := 8.0
const OFFSETS := [-1.0, -0.5, 0.0, 0.5, 1.0]
## Mueble: nombre, tamaño (x, alto, z). Centrado a mitad de camino.
const FURNITURE := [["armario", Vector3(1.2, 1.9, 0.8)], ["estante ancho", Vector3(2.6, 1.9, 0.5)]]

var _stage: Node3D
var _bad := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    GameState.new_game()
    _stage = Node3D.new()
    root.add_child(_stage)
    _add_box(Vector3(40, 1, 40), Vector3(0, -0.5, 0))
    for item: Array in FURNITURE:
        var size: Vector3 = item[1]
        var box := _add_box(size, Vector3(0, size.y * 0.5, 2.0))
        for offset: float in OFFSETS:
            var t := await _chase(offset)
            var ok := t >= 0.0 and t < LIMIT
            _bad += 0 if ok else 1
            print("%s  %-14s Isabella x=%+.1f  %s" % ["OK   " if ok else "FALLA", item[0], offset, ("llega en %.1f s" % t) if t >= 0.0 else "no llega en %.0f s" % LIMIT])
        box.queue_free()
        await physics_frame
    print("RESULTADO: %s (%d posiciones sin rodear)" % ["OK" if _bad == 0 else "ERROR", _bad])
    quit(0 if _bad == 0 else 1)


func _add_box(size: Vector3, at: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = 1
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    shape.shape = box
    body.add_child(shape)
    body.position = at
    _stage.add_child(body)
    return body


## Segundos hasta quedar a menos de REACH de Isabella (−1 si no llega). Isabella está quieta del otro lado del mueble.
func _chase(offset: float) -> float:
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    _stage.add_child(player)
    player.global_position = Vector3(offset, 0.05, 4.0)
    player.cinematic_immune = true
    var infected := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    _stage.add_child(infected)
    infected.global_position = Vector3(0.0, 0.05, 0.0)
    for i in 3:
        await physics_frame
    infected._enter(Infected.State.CHASE)
    var elapsed := 0.0
    var result := -1.0
    while elapsed < LIMIT + 1.0:
        await physics_frame
        elapsed += 1.0 / Engine.physics_ticks_per_second
        var flat := player.global_position - infected.global_position
        flat.y = 0.0
        if flat.length() < REACH:
            result = elapsed
            break
    infected.queue_free()
    player.queue_free()
    await physics_frame
    return result
