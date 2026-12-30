extends RefCounted
## Gestos de una línea de la escena de encuentro (texto de roomkit `actor_cues` / `isabella_cues`), separados del director.
## Formato: «nombre@lado:arg» unidos por «;», «look=player|actor|none|x,y,z» y «point=x,y,z@lado». Las coordenadas son de la sala.


## Aplica `spec` sobre `who` (la persona o el títere de Isabella). `room` pasa los puntos de la sala al mundo.
static func apply(room: Node3D, spec: String, who: Object, player: Node3D, actor: Node3D) -> void:
    for token in spec.split(";", false):
        var head := token.strip_edges().get_slice(":", 0)
        var arg := token.strip_edges().get_slice(":", 1) if ":" in token else ""
        var side := int(head.get_slice("@", 1)) if "@" in head else 1
        var name := head.get_slice("@", 0)
        if name.begins_with("look="):
            var target := name.substr(5)
            match target:
                "player":
                    who.look_at_node(player)
                "actor":
                    who.look_at_node(actor)
                "none":
                    who.look_clear()
                _:
                    who.look_at_point(room.to_global(_vec(target)))
        elif name.begins_with("point="):
            who.rig.point_at(room.to_global(_vec(name.substr(6))), side)
        else:
            who.gesture(name, side, int(arg) if not arg.is_empty() else null)


static func _vec(text: String) -> Vector3:
    var p := text.split(",")
    return Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else Vector3.ZERO
