extends SceneTree
## Letreros de los capítulos 1 y 2: ningún nombre flota escrito sobre un muro o una puerta (dev-55: «hay puertas y murallas que aún tienen
## el nombre arriba escrito con blanco»). Todo texto de una sala va sobre una placa de su porte, y la placa se ve también donde la sala
## muestra su foto: cuelga de Interactables, lo único que se dibuja encima.
## Uso: godot --headless --path . -s res://tests/signs_test.gd

const FOLDERS := ["station", "tracks"]
## Pintado en la cosa misma, como en la vida real: el número del vagón y las posiciones en la consola de palancas.
const PAINTED := ["Number", "LeverLabel0", "LeverLabel1", "LeverLabel2"]
const BEHIND := 0.06      # más lejos que esto, el texto flota
const MARGIN := 0.01      # la placa sobresale del texto por los cuatro lados
const MAX_HEIGHT := 0.75  # más alta que esto no es una placa: es la puerta o el muro
const PROJECTION := preload("res://systems/prerendered_background.gd")

var failures := 0
var checks := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    for folder: String in FOLDERS:
        for file in DirAccess.get_files_at("res://levels/%s/" % folder):
            if file.ends_with(".tscn"):
                _room("res://levels/%s/%s" % [folder, file])
    print("RESULTADO: %s (%d comprobaciones, %d fallas)" % ["OK" if failures == 0 else "ERROR", checks, failures])
    quit(0 if failures == 0 else 1)


func _room(path: String) -> void:
    var room := (load(path) as PackedScene).instantiate() as Room
    root.add_child(room)
    var boards: Array[AABB] = []
    for mesh: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
        if mesh.mesh != null:
            boards.append(mesh.global_transform * mesh.get_aabb())
    for block: KitBlock in room.find_children("*", "KitBlock", true, false):
        boards.append(block.global_transform * AABB(-block.size * 0.5, block.size))
    var photo := PROJECTION.has_backgrounds(room)
    for text: Label3D in room.find_children("*", "Label3D", true, false):
        if text.owner != room and text.owner != null:   # es de un objeto (afiche, tablero, computador): va impreso en él
            continue
        if String(text.name) in PAINTED or not text.is_visible_in_tree():
            continue
        var where := "%s, «%s»" % [path.get_file().get_basename(), text.text.replace("\n", " / ")]
        _check(boards.any(func(board: AABB) -> bool: return _holds(board, text)), "%s: tiene una placa detrás" % where)
        if photo and text.owner == null:   # las placas que se arman al entrar (wall_sign.gd) no salen en la foto
            _check(room.get_node("Interactables").is_ancestor_of(text), "%s: la placa se dibuja sobre la foto de la sala" % where)
    room.free()


## La placa está justo detrás del texto, lo rodea entero y no es una pared.
func _holds(board: AABB, text: Label3D) -> bool:
    var half := text.get_aabb().size * 0.5
    var face := text.global_basis.z.normalized()
    var across := text.global_basis.x.normalized().abs()
    var center := board.get_center()
    var gap := (text.global_position - center).dot(face) - (board.size * 0.5).dot(face.abs())
    if gap < -0.002 or gap > BEHIND or board.size.y > MAX_HEIGHT:
        return false
    var middle := text.global_transform * text.get_aabb().get_center()
    return absf((middle - center).dot(across)) + half.x + MARGIN <= (board.size * 0.5).dot(across) \
            and absf(middle.y - center.y) + half.y <= board.size.y * 0.5 + 0.02


func _check(ok: bool, what: String) -> void:
    checks += 1
    if not ok:
        failures += 1
        print("  XX  ", what)
