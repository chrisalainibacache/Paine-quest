extends SceneTree
## Busca los giros del brazo del gancho para que la punta siga una línea sobre el lomo del coche volcado (plano 2 de skull_tren.py).
## Uso: godot --headless --path . -s res://tools/cinematics/skull_roce.gd
func _init() -> void: _run.call_deferred()
var b: Node3D; var s: Skeleton3D; var spec: Dictionary; var trunk: Dictionary
func tip(t: float, g: Array) -> Vector3:
    spec["giros"] = trunk.merged({"upperarm_l": [[0, g[0], g[1], g[2]]], "lowerarm_l": [[0, g[3], g[4], g[5]]]})
    b.call("pose", spec, t); var i := s.find_bone("gancho")
    return s.global_transform * s.get_bone_global_pose(i) * s.get_bone_global_rest(i).affine_inverse() * Vector3(.787, .456, .028)
func cost(t: float, g: Array, goal: Vector3, last: Array) -> float:
    var c := tip(t, g).distance_squared_to(goal) * 400.0
    for i in 6: c += pow(g[i] / 60.0, 2) * .02 + pow((g[i] - last[i]) / 25.0, 2) * (.05 if t > 0.0 else 0.0)
    return c
func _run() -> void:
    var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/live/skull_tren/escena.json"))
    b = load("res://levels/kit/live/live_beast.gd").new(); root.add_child(b); b.call("build", d["bestia"], 1); s = b.get("_skeleton")
    spec = (d["shots"][1]["bestia"] as Dictionary).duplicate(true); trunk = (spec["giros"] as Dictionary).duplicate(true); trunk.erase("upperarm_l"); trunk.erase("lowerarm_l"); var way: Array = spec["ruta"]; var g := [0., 0., 30., 0., 0., 15.]; var out := []; var tips := []
    for k in 26:
        var t := k * .1; var x: float = float(way[0][1]) - minf(t, 2.4) * .6004 + .10
        var goal := Vector3(x, 2.915, float(way[0][3]) + .84 + .04 * sin(t * 2.3)); var last := g.duplicate()
        for stepi in [12., 6., 3., 1.5, .7, .3, .1]:
            for rep in 14:
                var better := false
                for i in 6:
                    for sg in [-1., 1.]:
                        var h := g.duplicate(); h[i] += sg * stepi
                        if absf(h[i]) < 75.0 and cost(t, h, goal, last) < cost(t, g, goal, last): g = h; better = true
                if not better: break
        var p := tip(t, g); tips.append([p.x, p.y, p.z]); out.append(g.duplicate()); print(snappedf(t, .1), " ", g, " ", p, " err ", p.distance_to(goal))
    var f := FileAccess.open("res://tools/cinematics/escenas/skull_roce.json", FileAccess.WRITE); f.store_string(JSON.stringify({"g": out, "p": tips})); quit()
