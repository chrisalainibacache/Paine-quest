extends Node3D
## Datos de una escena de encuentro (los escribe tools/level_gen/roomkit.py `add_encounter`); la lógica está en encounter_director.gd.

@export var id := ""
@export var kind := "office_worker"
@export var cloth_names: PackedStringArray = []
@export var cloth_colors: PackedColorArray = []
@export var briefcase := false
@export var photo := false
@export var backpack := false
## Recorrido de entrada: el primer punto (fuera de cámara, junto a la puerta) es donde aparece; el último, donde se detiene.
@export var entry_path: PackedVector3Array = []
## Recorrido de salida; vacío = el de entrada al revés. El último punto queda fuera de cámara.
@export var exit_path: PackedVector3Array = []
@export var isabella_mark := Vector3.ZERO
@export var lines: PackedStringArray = []
## Otras versiones de las mismas líneas según lo que Isabella ya sabe: {bandera: líneas}. Manda la primera bandera que exista, en el orden
## escrito; sin ninguna, `lines`. Tienen que traer la misma cantidad de líneas (los tiempos y gestos son los mismos).
@export var line_variants: Dictionary = {}
@export var seconds: PackedFloat32Array = []
## Gestos por línea («nombre@lado:arg» separados por «;», «look=player|actor|none», «point=x,y,z@lado»), de la persona y de Isabella.
@export var actor_cues: PackedStringArray = []
@export var isabella_cues: PackedStringArray = []
@export var arrive_cue := ""
@export var leave_cue := ""
@export var door_pos := Vector3.ZERO
@export var door_sfx := "door"
@export var close_sfx := "door_close"
@export var trigger_flag := ""
@export var requires_flag := ""
@export var forbid_flag := ""
@export var skip_if_flag := ""
@export var once_flag := ""
@export var delay := 1.0
@export var walk_speed := 1.0
@export var exit_speed := 1.0
@export var exit_clip := "Walk"
## Remate sonoro (Raúl tose tras la puerta): `after_delay` s después de cerrarse la puerta suena `after_sfx` en `after_pos` e Isabella mira hacia allá.
@export var after_sfx := ""
@export var after_pos := Vector3.ZERO
@export var after_delay := 1.2
@export var after_pitch := 1.0
@export var after_db := -9.0
## Escena hecha de planos (data/live/<reel>, live_reel.gd): con `reel` y `encounter_director.reel_enabled` corre en lugar de la escena simple de
## arriba, que queda de respaldo. Trae sus propios textos; deja a Isabella donde termina el último plano.
@export var reel := ""
## Otras banderas que quedan puestas al terminar, antes que `once_flag` (lo que la escena ya dijo y la sala no debe repetir).
@export var reel_flags: PackedStringArray = []
