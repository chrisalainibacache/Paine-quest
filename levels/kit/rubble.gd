extends Node3D
## Derrumbe calculado de antemano (rubble_data.gd): en la sala está ya caído; una escena lo hace caer con `fall(segundos)`. La tierra que viene
## detrás de los pedazos sube con ellos. Los pedazos van en MultiMesh: pocos dibujos aunque sean cientos.

@export var data: RubbleData
## Tierra que llena el túnel por detrás (hija llamada «Tierra»): de dónde parte cuando el derrumbe recién empieza.
@export var earth_from := Vector3(-2.0, -3.5, 0.0)
const EARTH_RISE := [0.8, 2.1]   # entra cuando los pedazos y el polvo ya la tapan

var _groups: Array[MultiMesh] = []
var _slot: PackedInt32Array = []   # lugar de cada pedazo en su grupo
var _shown := -1.0
var _earth: Node3D
var _earth_home := Vector3.ZERO


func _ready() -> void:
    if data == null:
        return
    var amount: PackedInt32Array = []
    amount.resize(data.meshes.size())
    for kind in data.kinds:
        _slot.append(amount[kind])
        amount[kind] += 1
    for i in data.meshes.size():
        var many := MultiMesh.new()
        many.transform_format = MultiMesh.TRANSFORM_3D
        many.mesh = data.meshes[i]
        many.instance_count = amount[i]
        var drawn := MultiMeshInstance3D.new()
        drawn.multimesh = many
        drawn.custom_aabb = AABB(Vector3(-16, -1, -3), Vector3(9, 9, 6))
        add_child(drawn)
        _groups.append(many)
    _earth = get_node_or_null("Tierra") as Node3D
    if _earth != null:
        _earth_home = _earth.position
    fall(INF)


## Cómo va el derrumbe en el segundo `t` (negativo = todavía no; pasado el final = como queda).
func fall(t: float) -> void:
    if data == null or t == _shown:
        return
    _shown = t
    visible = t >= 0.0
    if t < 0.0:
        return
    var last := data.frames - 1
    var at := minf(t * data.fps, float(last))
    var frame := mini(int(at), last - 1)
    var w := at - frame
    for i in data.count():
        _groups[data.kinds[i]].set_instance_transform(_slot[i], data.at(frame, i).interpolate_with(data.at(frame + 1, i), w))
    if _earth != null:
        _earth.position = _earth_home + earth_from * (1.0 - smoothstep(EARTH_RISE[0], EARTH_RISE[1], t))
