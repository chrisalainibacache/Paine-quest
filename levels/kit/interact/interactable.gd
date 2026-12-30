class_name Interactable
extends Node3D
## Algo con lo que Isabella puede interactuar con el botón ACCIÓN (examinar, leer,
## recoger, abrir, guardar). El nodo se ubica donde está el objeto: Isabella lo
## "ve" cuando está a menos de `reach` metros y más o menos de frente.

## Texto del botón ACCIÓN cuando este objeto está a mano.
@export var prompt: String = "EXAMINAR"
@export var reach: float = 1.3
## Se suma a la distancia al elegir qué objeto usa ACCIÓN: los que importan
## (notas, ítems, puertas) valen 0; "examinar" y hablar con Leo pierden contra ellos.
@export var focus_penalty: float = 0.0


func _ready() -> void:
    add_to_group("interactables")


func can_interact() -> bool:
    return true


## Costo al elegir foco (menor gana). Los vaciados/agotados pueden subirlo.
func focus_cost() -> float:
    return focus_penalty


## Punto desde el que se mide si Isabella lo tiene a mano y al frente. Lo ancho (una barricada) devuelve su punto más cercano a ella.
func nearest_point(_to: Vector3) -> Vector3:
    return global_position


## Se sobrescribe en cada tipo. Puede esperar (await) diálogos o cambios de sala.
func interact(_player: Player) -> void:
    pass
