class_name SaveSystem
extends RefCounted
## Guarda y carga la partida en el teléfono (user://).
##  - Ranura de la máquina de escribir: una sola, la sobrescribe la anterior.
##  - Punto automático (`auto_path`): la entrada de la última sala, o la última máquina si es más nueva. Es siempre de la partida que se está
##    jugando, y es lo que abre CONTINUAR. Antes abría solo la ranura: con una partida vieja guardada en el capítulo 2, morir en el
##    capítulo 1 y tocar CONTINUAR saltaba al capítulo 2 (dev-46).

static var save_path := "user://partida.json"
## Con menos vida que esta no vale la pena volver a la entrada de una sala: se vuelve con esta.
const RETRY_HEALTH := 60


static func auto_path() -> String:
    return save_path.get_basename() + "_auto.json"


static func has_save() -> bool:
    return FileAccess.file_exists(auto_path()) or FileAccess.file_exists(save_path)


static func save_game() -> bool:
    if not _write(save_path, GameState.to_data()):
        return false
    GameState.mark_checkpoint()
    _write(auto_path(), GameState.run_checkpoint)
    return true


## Punto de reintento que no pide nada: al entrar a una sala y justo antes de Skull.
static func autosave() -> void:
    GameState.mark_checkpoint()
    GameState.run_checkpoint["health"] = maxi(GameState.health, RETRY_HEALTH)
    _write(auto_path(), GameState.run_checkpoint)


static func load_game() -> bool:
    var data := read_data()
    if data.is_empty():
        return false
    GameState.from_data(data)
    GameState.mark_checkpoint()
    return true


## La partida que abre CONTINUAR, sin aplicarla (vacío si no hay o está dañada).
static func read_data() -> Dictionary:
    var data := _read(auto_path())
    return data if not data.is_empty() else _read(save_path)


static func delete_save() -> void:
    for path: String in [save_path, auto_path()]:
        if FileAccess.file_exists(path):
            DirAccess.remove_absolute(path)


## Escribe aparte y recién entonces reemplaza: si el teléfono se apaga a la mitad, queda la partida anterior y no un archivo cortado.
static func _write(path: String, data: Dictionary) -> bool:
    var draft := path + ".tmp"
    var file := FileAccess.open(draft, FileAccess.WRITE)
    if file == null:
        push_error("No se pudo guardar en %s" % path)
        return false
    var stored := file.store_string(JSON.stringify(data, "  "))
    file.close()
    if not stored or DirAccess.rename_absolute(draft, path) != OK:
        push_error("No se pudo guardar en %s" % path)
        return false
    return true


static func _read(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {}
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not data is Dictionary:
        push_error("Partida guardada dañada: %s" % path)
        return {}
    return data
