class_name RubbleData
extends Resource
## Un derrumbe ya calculado: las formas de los pedazos y dónde va cada uno en cada cuadro. Lo escribe tools/cinematics/escombros_cae.gd,
## que los deja caer con la física del motor; en el juego solo se reproduce.

## Una malla por forma, con su material puesto.
@export var meshes: Array[ArrayMesh] = []
## Forma y tamaño de cada pedazo.
@export var kinds: PackedInt32Array = []
@export var sizes: PackedFloat32Array = []
@export var fps := 20.0
@export var frames := 0
## Por cuadro y pedazo: posición (3) y giro (4) en medios flotantes. El último cuadro es cómo queda para siempre.
@export var motion: PackedByteArray = []

const STRIDE := 14


func count() -> int:
    return kinds.size()


func at(frame: int, piece: int) -> Transform3D:
    var o := (frame * count() + piece) * STRIDE
    var turn := Quaternion(motion.decode_half(o + 6), motion.decode_half(o + 8), motion.decode_half(o + 10), motion.decode_half(o + 12)).normalized()
    return Transform3D(Basis(turn).scaled_local(Vector3.ONE * sizes[piece]), Vector3(motion.decode_half(o), motion.decode_half(o + 2), motion.decode_half(o + 4)))
