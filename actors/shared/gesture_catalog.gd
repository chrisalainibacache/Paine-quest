extends RefCounted
## Catálogo de gestos del GestureRig (gesture_rig.gd): solo datos, sin lógica de huesos.
## Ejes del modelo (los 3 rigs humanoides son T-pose y miran a +Z): X = izquierda del personaje, Y = arriba, Z = al frente.
## Las direcciones de brazos se escriben para un brazo en «coordenadas del lado»: x > 0 = hacia AFUERA del cuerpo, x < 0 = cruzando
## hacia el otro lado; `mirror()` las pasa al brazo que toque (lado 0 = izquierdo = +X, lado 1 = derecho = −X).
## build() devuelve un Dictionary con:
##   t     Vector3(ataque, sostén, salida) en s; sostén < 0 = hasta que se llame a stop()
##   rot   PackedFloat32Array de a 4: [hueso, cabeceo, guiñada, ladeo] (rad, ejes del modelo; guiñada + = hacia la izquierda)
##   osc   PackedFloat32Array de a 4: [hueso, eje (0 cabeceo, 1 guiñada, 2 ladeo), amplitud rad, Hz] (oscilación mientras dura el sostén)
##   arms  Array de [lado, dirección del brazo, dirección del antebrazo] (modelo): el hueso apunta ahí con el peso del gesto
##   step  metros que el cuerpo avanza (+) o retrocede (−) mientras dura el gesto

const HIPS := 0
const SPINE := 1
const CHEST := 2
const NECK := 3
const HEAD := 4
const SHOULDER := 5   # +0 izquierdo, +1 derecho
const UPPER_ARM := 7
const LOWER_ARM := 9

const NAMES := ["look_down", "look_back", "nod", "head_shake", "head_tilt", "raise_hand_open", "height_mark", "point", "hand_chest",
    "hand_face", "hands_up", "hands_front", "shrink", "self_hold", "count", "show_object", "fist", "adjust_tie", "adjust_strap",
    "step_back", "step_forward", "weight_shift", "breath_deep"]


## Brazo en coordenadas del lado -> modelo.
static func mirror(side: int, v: Vector3) -> Vector3:
    return Vector3(v.x if side == 0 else -v.x, v.y, v.z).normalized()


static func has(gesture: String) -> bool:
    return gesture in NAMES


## `side`: brazo o lado que actúa (0 izquierdo, 1 derecho). `arg`: dirección en el modelo (point) o cuántas veces (count).
static func build(gesture: String, side: int = 1, arg: Variant = null) -> Dictionary:
    var s := 1.0 if side == 0 else -1.0   # signo de la guiñada/ladeo hacia el lado que actúa
    var d := {"t": Vector3(0.4, 0.8, 0.5), "rot": PackedFloat32Array(), "osc": PackedFloat32Array(), "arms": [], "step": 0.0}
    var rot := PackedFloat32Array()
    var osc := PackedFloat32Array()
    var arms: Array = []
    match gesture:
        "look_down":
            d.t = Vector3(0.4, -1.0, 0.5)
            rot.append_array([NECK, 0.25, 0.0, 0.0, HEAD, 0.3, 0.0, 0.0])
        "look_back":   # hacia el lado `side`
            d.t = Vector3(0.35, 0.8, 0.5)
            rot.append_array([CHEST, 0.0, 0.5 * s, 0.0, NECK, 0.0, 0.4 * s, 0.0, HEAD, 0.0, 0.6 * s, 0.0])
        "nod":
            d.t = Vector3(0.1, 0.35, 0.15)
            rot.append_array([HEAD, 0.08, 0.0, 0.0])
            osc.append_array([HEAD, 0, 0.2, 2.5])
        "head_shake":
            d.t = Vector3(0.1, 0.55, 0.15)
            osc.append_array([HEAD, 1, 0.22, 3.0, NECK, 1, 0.08, 3.0])
        "head_tilt":
            d.t = Vector3(0.4, -1.0, 0.5)
            rot.append_array([HEAD, 0.0, 0.0, -0.08 * s])
        "raise_hand_open":
            d.t = Vector3(0.3, 0.6, 0.6)
            arms.append([side, mirror(side, Vector3(0.3, 0.2, 0.93)), mirror(side, Vector3(0.1, 0.5, 0.86))])
        "height_mark":
            d.t = Vector3(0.4, 1.0, 0.5)
            arms.append([side, mirror(side, Vector3(0.4, -0.75, 0.3)), mirror(side, Vector3(-0.2, 0.55, 0.8))])
        "point":   # arg = dirección en el modelo; brazo recto
            d.t = Vector3(0.35, 0.8, 0.5)
            var dir: Vector3 = arg if arg is Vector3 else Vector3(0.0, 0.0, 1.0)
            arms.append([side, dir.normalized(), dir.normalized()])
        "hand_chest":
            d.t = Vector3(0.4, 0.8, 0.5)
            arms.append([side, mirror(side, Vector3(0.1, -0.85, 0.5)), mirror(side, Vector3(-0.9, 0.35, 0.25))])
        "hand_face":
            d.t = Vector3(0.5, 0.8, 0.6)
            rot.append_array([HEAD, 0.15, 0.0, 0.0])
            arms.append([side, mirror(side, Vector3(0.3, -0.55, 0.75)), mirror(side, Vector3(-0.35, 0.95, 0.3))])
        "hands_up":
            d.t = Vector3(0.25, 1.0, 0.6)
            for a in 2:
                arms.append([a, mirror(a, Vector3(0.8, 0.15, 0.55)), mirror(a, Vector3(0.2, 0.95, 0.25))])
        "hands_front":
            d.t = Vector3(0.25, 0.8, 0.5)
            for a in 2:
                arms.append([a, mirror(a, Vector3(0.25, -0.5, 0.8)), mirror(a, Vector3(0.0, 0.25, 0.97))])
        "shrink":
            d.t = Vector3(0.3, 0.8, 0.6)
            rot.append_array([CHEST, 0.15, 0.0, 0.0, HEAD, 0.1, 0.0, 0.0, SHOULDER, 0.0, 0.0, 0.2, SHOULDER + 1, 0.0, 0.0, -0.2])
            for a in 2:
                arms.append([a, mirror(a, Vector3(-0.1, -0.97, 0.2)), mirror(a, Vector3(-0.5, 0.0, 0.85))])
        "self_hold":   # el brazo izquierdo cruza el vientre y la mano derecha lo sujeta
            d.t = Vector3(0.5, -1.0, 0.6)
            arms.append([0, mirror(0, Vector3(0.05, -0.95, 0.2)), mirror(0, Vector3(-0.95, 0.15, 0.3))])
            arms.append([1, mirror(1, Vector3(0.05, -0.8, 0.5)), mirror(1, Vector3(-0.95, 0.4, 0.3))])
        "count":   # arg = cuántas veces golpea con el antebrazo
            var n := int(arg) if arg != null else 3
            d.t = Vector3(0.3, 0.35 * n, 0.4)
            arms.append([side, mirror(side, Vector3(0.2, -0.6, 0.7)), mirror(side, Vector3(-0.1, 0.55, 0.85))])
            osc.append_array([LOWER_ARM + side, 0, 0.25, 1.0 / 0.35])
        "show_object":
            d.t = Vector3(0.4, 1.2, 0.5)
            arms.append([side, mirror(side, Vector3(0.1, -0.6, 0.8)), mirror(side, Vector3(-0.1, 0.25, 0.97))])
        "fist":
            d.t = Vector3(0.2, 0.8, 0.4)
            rot.append_array([SHOULDER + side, 0.0, 0.0, 0.08 * s])
            arms.append([side, mirror(side, Vector3(0.25, -0.8, 0.5)), mirror(side, Vector3(-0.1, 0.6, 0.8))])
        "adjust_tie":
            d.t = Vector3(0.4, 0.6, 0.5)
            rot.append_array([HEAD, -0.1, 0.0, 0.0])
            for a in 2:
                arms.append([a, mirror(a, Vector3(0.15, -0.7, 0.65)), mirror(a, Vector3(-0.5, 0.85, 0.2))])
        "adjust_strap":
            d.t = Vector3(0.35, 0.5, 0.4)
            rot.append_array([CHEST, 0.0, 0.0, 0.08 * s])
            arms.append([side, mirror(side, Vector3(0.25, -0.5, 0.2)), mirror(side, Vector3(-0.5, 0.8, 0.1))])
        "step_back":
            d.t = Vector3(0.35, 0.4, 0.5)
            d.step = -0.12
            rot.append_array([CHEST, -0.15, 0.0, 0.0])
        "step_forward":
            d.t = Vector3(0.2, 0.3, 0.4)
            d.step = 0.1
            rot.append_array([CHEST, 0.06, 0.0, 0.0])
        "weight_shift":
            d.t = Vector3(0.6, 1.2, 0.8)
            rot.append_array([HIPS, 0.0, 0.0, 0.03 * s, CHEST, 0.0, 0.0, -0.02 * s])
        "breath_deep":
            d.t = Vector3(0.3, 2.0, 0.5)
            osc.append_array([CHEST, 0, 0.04, 0.4])
        _:
            return {}
    d.rot = rot   # (asignar al final: no depender de si los Packed se comparten o se copian)
    d.osc = osc
    d.arms = arms
    return d
