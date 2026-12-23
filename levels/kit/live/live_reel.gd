extends "res://levels/kit/live/live_scene.gd"
## Escena en vivo hecha de planos: todo (cámaras, actuación, objetos, luces, textos y sonidos) sale de data/live/<id>/escena.json, que
## escribe tools/cinematics/escenas/<id>.py. Se juega en la sala de verdad.

const PROP := preload("res://levels/kit/live/live_prop.gd")
const TROUPE := preload("res://levels/kit/live/live_troupe.gd")

@export var id := ""

var _data: Dictionary = {}


## Parte la escena con su propio elenco.
func start(player: Player) -> void:
    if running:
        return
    var troupe := get_node_or_null("Elenco") as Node3D
    if troupe == null:
        troupe = TROUPE.new()
        troupe.name = "Elenco"
        add_child(troupe)
    if _data.is_empty():
        _data = JSON.parse_string(FileAccess.get_file_as_string("res://data/live/%s/escena.json" % id))
    troupe.set("folder", "res://data/live/" + id)
    troupe.set("data", _data)
    play(player, troupe)


func _write() -> void:
    if _data.is_empty():
        _data = JSON.parse_string(FileAccess.get_file_as_string("res://data/live/%s/escena.json" % id))
    length = _data["length"]
    for cut: Array in _data.get("cortes", []):   # [bandera, segundo]: sin esa bandera, la escena termina antes
        if not GameState.has_flag(cut[0]):
            length = minf(length, float(cut[1]))
    for raw: Dictionary in _data["lines"]:
        if not goes(raw):
            continue
        # `segun`: [[bandera, texto]…]; vale la primera bandera puesta
        var line := raw.duplicate()
        for option: Array in raw.get("segun", []):
            if GameState.has_flag(option[0]):
                line["text"] = option[1]
                break
        lines.append(line)
    for raw: Dictionary in _data["shots"]:
        if not goes(raw):
            continue
        var shot := raw.duplicate()
        for key: String in ["pos", "to_pos", "look", "to_look", "up"]:
            if shot.has(key):
                shot[key] = PROP.vector(shot[key])
        shots.append(shot)
    for cue: Array in _data["cues"]:
        cues.append([float(cue[0]), _cue_call.bind(cue)])


## Un plano o una línea con `si` va solo si esa bandera está puesta; con `no`, solo si no lo está. Los que sobran no dejan hueco: sigue el anterior.
static func goes(part: Dictionary) -> bool:
    return (not part.has("si") or GameState.has_flag(part["si"])) and (not part.has("no") or not GameState.has_flag(part["no"]))


func _cue_call(cue: Array) -> void:
    match cue[1]:
        "hush":
            AudioDirector.hush(float(cue[2]))
        "jolt":
            jolt(float(cue[2]))
            Input.vibrate_handheld(int(float(cue[2]) * 220.0))
        "vibrate":
            Input.vibrate_handheld(int(cue[2]))
        _:   # [segundo, sonido, decibeles, lugar o null, tono]
            Sfx.play(cue[1], to_global(PROP.vector(cue[3])) if cue.size() > 3 and cue[3] != null else null, float(cue[2]), 0.0, float(cue[4]) if cue.size() > 4 else 1.0)


func _show(t: float) -> void:
    var index := 0
    while index + 1 < shots.size() and t >= float(shots[index + 1]["at"]) - 0.0001:
        index += 1
    var cut := index != _shot
    _shot = index
    if cut:
        cast.call("stage", shots[index])
    cast.pose(t - float(shots[index]["at"]))
    _show_line(t)
    _frame(shots[index], t, cut)
