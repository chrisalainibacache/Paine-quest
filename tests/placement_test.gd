extends SceneTree
## Objetos con sentido (pedido de Chris, 22-12-2026: «metiste unos asientos azules chiquititos… que no tienen ningún sentido»).
## Abre las 20 salas de los capítulos 1 y 2 y falla si un objeto flota, mide lo que no debe, está al revés o separado de su muro,
## se mete en otro, tapa una puerta o no corresponde a esa sala. Las medidas y las salas de cada objeto: tools/placement.gd (CATALOG).

var failures: Array[String] = []


func _init() -> void:
    preload("res://tests/mix_wait.gd").every_frame(self)
    _run.call_deferred()


func _run() -> void:
    for id: String in Placement.STATION + Placement.TRACKS:
        var dir := "station" if id in Placement.STATION else "tracks"
        var room := (load("res://levels/%s/%s.tscn" % [dir, id]) as PackedScene).instantiate() as Node3D
        root.add_child(room)
        await process_frame
        failures.append_array(Placement.problems(id, room))
        failures.append_array(Placement.painted_problems(id))
        room.free()
    _self_check()
    for failure in failures:
        printerr("  XX ", failure)
        print("  XX ", failure)
    print("RESULTADO: %s (%d fallas)" % ["OK" if failures.is_empty() else "ERROR", failures.size()])
    quit(0 if failures.is_empty() else 1)


## La prueba se prueba: los errores que él encontró jugando tienen que saltar.
func _self_check() -> void:
    var holder := Node3D.new()
    root.add_child(holder)
    var shell := Node3D.new(); shell.name = "Shell"; holder.add_child(shell)
    var props := Node3D.new(); props.name = "Props"; holder.add_child(props)
    _block(shell, "Floor", Vector3(8, 1, 8), Vector3(0, -0.5, 0))
    _block(shell, "NorthWall", Vector3(8, 3, 0.3), Vector3(0, 1.5, -4.15))
    var good := _prop(props, "shelf_unit", Vector3(0, 0, -3.77))
    _expect(holder, "storeroom", "", "un estante bien puesto")
    good.scale = Vector3.ONE * 0.45
    _expect(holder, "storeroom", "debería medir", "un estante en miniatura")
    good.scale = Vector3.ONE
    good.position = Vector3(0, 0.4, -3.77)
    _expect(holder, "storeroom", "debajo", "un estante a 40 cm del piso")
    good.position = Vector3(0, 0, -1.0)
    _expect(holder, "storeroom", "espalda", "un estante en medio de la sala")
    good.position = Vector3(0, 0, -3.77)
    _expect(holder, "banos", "no corresponde", "un estante de bodega en el baño")
    var other := _prop(props, "crate", Vector3(0.3, 0, -3.5))
    _expect(holder, "storeroom", "se mete", "un cajón dentro del estante")
    other.free()
    holder.free()


func _expect(holder: Node3D, id: String, text: String, what: String) -> void:
    var found := Placement.problems(id, holder)
    if text == "":
        if not found.is_empty():
            failures.append("autoprueba: %s no debía fallar: %s" % [what, found[0]])
    elif not found.any(func(f: String) -> bool: return text in f):
        failures.append("autoprueba: no detectó %s" % what)


func _block(parent: Node3D, block_name: String, size: Vector3, at: Vector3) -> void:
    var block := KitBlock.new()
    block.name = block_name
    block.size = size
    block.position = at
    parent.add_child(block)


func _prop(parent: Node3D, type: String, at: Vector3) -> Node3D:
    var prop := (load("res://levels/kit/props/%s.tscn" % type) as PackedScene).instantiate() as Node3D
    prop.position = at
    parent.add_child(prop)
    return prop
