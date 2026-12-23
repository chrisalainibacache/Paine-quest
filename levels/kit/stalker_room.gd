class_name StalkerRoom
extends Node3D
## Sala donde Skull puede perseguir a Isabella (systems/pursuit.gd lo busca al entrar). Sin este nodo, la sala es segura: él no entra y la
## pierde. Se pone con roomkit `k.stalker_room(...)`.

## Lo carga la sala junto con el resto, durante el fundido: así no traba el juego cuando aparece.
@export var body: PackedScene
## Segundos extra antes de entrar (en el drenaje camina por arriba un rato antes de bajar).
@export var extra_delay := 0.0
## Mientras viene se le oye arriba y no detrás de la puerta.
@export var overhead := false
@export var can_charge := false
## Infectado que se queda en la sala mientras él la persigue (los otros no aparecen en esa visita). Vacío = ninguno.
@export var keep_infected := ""
## Llegadas sin puerta por donde quepa: ahí cae desde un techo. Marcador -> [desde, hasta].
@export var drops: Dictionary = {}
## La intro de la sala no se dice con él detrás (la silueta a lo lejos, los pasos en el techo): queda para otra entrada.
@export var hold_intro := false


func _ready() -> void:
    add_to_group("stalker_rooms")


## La configuración de esta sala, o null si es segura.
static func of(room: Node) -> StalkerRoom:
    if room == null:
        return null
    for child in room.get_children():
        if child is StalkerRoom:
            return child
    return null
