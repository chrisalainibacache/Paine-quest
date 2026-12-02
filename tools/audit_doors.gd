extends SceneTree
## Auditoría de puertas: toda puerta funcional tiene una hoja visible al lado y toda hoja visible tiene una puerta funcional,
## y la hoja está pegada a un muro (no «en medio de la nada»).
## Uso: godot --headless --path . -s res://tools/audit_doors.gd -- [sala ...]
const DIRS := ["res://levels/station/", "res://levels/tracks/", "res://levels/buin/", "res://levels/maestranza/", "res://levels/centro_nos/"]
var bad := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var wanted: Array = OS.get_cmdline_user_args()
    for dir in DIRS:
        for file in DirAccess.get_files_at(dir):
            if file.ends_with(".tscn") and (wanted.is_empty() or file.get_basename() in wanted):
                await _audit(dir + file)
    print("\nPROBLEMAS DE PUERTAS: %d" % bad)
    quit()


func _audit(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    await physics_frame
    var name := path.get_file().get_basename()
    var panels: Array[Node3D] = []
    for c in room.find_children("*Panel", "Node3D", true, false):
        if (c is StaticBody3D or c is MeshInstance3D) and (c.get_parent().name == "Doors" or String(c.name).begins_with("Door")):
            panels.append(c)
    var doors: Array[Node3D] = []
    var inter := room.get_node_or_null("Interactables")
    if inter != null:
        for it: Node3D in inter.get_children():
            if it is Door and String((it as Door).target_room) != "":
                doors.append(it)
    # Muros de la sala: caja que envuelve los hijos de Shell.
    var shell := room.get_node_or_null("Shell")
    var hull := AABB()
    var first := true
    if shell != null:
        for m in shell.find_children("*", "MeshInstance3D", true, false):
            var a := (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
            hull = a if first else hull.merge(a)
            first = false
    for door in doors:
        var best := 99.0
        for p in panels:
            best = minf(best, Vector2(door.global_position.x - p.global_position.x, door.global_position.z - p.global_position.z).length())
        if best > 1.6:
            print("%-30s puerta %s no tiene hoja visible (la más cercana a %.1f m)" % [name, door.name, best])
            bad += 1
    for p in panels:
        var best := 99.0
        for door in doors:
            best = minf(best, Vector2(door.global_position.x - p.global_position.x, door.global_position.z - p.global_position.z).length())
        if best > 1.6:
            print("%-30s hoja %s sin puerta funcional (la más cercana a %.1f m)" % [name, p.name, best])
            bad += 1
        if not first:
            var pos := p.global_position
            var edge := minf(minf(pos.x - hull.position.x, hull.end.x - pos.x), minf(pos.z - hull.position.z, hull.end.z - pos.z))
            if edge > 1.0:
                print("%-30s hoja %s a %.1f m del muro más cercano (puerta en medio de la nada)" % [name, p.name, edge])
                bad += 1
    room.free()
    await physics_frame
