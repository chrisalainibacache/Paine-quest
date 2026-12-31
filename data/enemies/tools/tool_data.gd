extends Resource
## Herramienta que un infectado lleva en la mano (hacha, tijera de podar) y con la que pega. La toma infected_tool.gd; el golpe es una captura
## de una persona (tools/bake_infected_mocap.gd). Medidas en el espacio de la herramienta: a lo largo hacia +Y, filo hacia +Z, puño en el origen.

@export var model: PackedScene
## Clip del golpe, a qué ritmo va y en qué segundo del clip llega.
@export var clip: String = ""
@export var rate: float = 1.0
@export var hit_at: float = 0.5
## Desde este segundo del clip ya no corrige el rumbo: quien se corre a un lado se salva.
@export var commit_at: float = 0.3
@export var damage: int = 20
## Empieza el golpe a esta distancia y pega hasta `reach` metros, si ella sigue dentro de `half_angle` grados al frente.
@export var start_range: float = 1.4
@export var reach: float = 1.7
@export var half_angle: float = 40.0
@export var cooldown: float = 2.0
## La bota al piso (el hacha) y con cuánta fuerza sale despedida.
@export var knocks_down: bool = false
@export var push: float = 1.0

@export_group("Cómo la toma")
## Grados que la herramienta se inclina en el puño hacia el antebrazo, y que se quiebra la muñeca: caminando (cuelga) y al golpear.
@export var hang_tilt: float = 25.0
@export var hang_wrist: float = 25.0
@export var strike_tilt: float = 10.0
@export var strike_wrist: float = 10.0
## Dónde la toma la mano izquierda al golpear (cero = con una sola mano).
@export var support := Vector3.ZERO
## Grosor del mango en el puño (cuánto cierran los dedos): 1 = mango normal.
@export var curl: float = 1.0

@export_group("Sonido")
@export var swing_sound: String = "throw_whoosh"
@export var swing_pitch: float = 0.8
@export var hit_sound: String = "bite"
## El filo termina enterrado en el piso: cómo suena, en qué segundo del clip (cero = no llega al piso) y dónde está el filo.
@export var floor_sound: String = ""
@export var floor_at: float = 0.0
@export var blade := Vector3(0.0, 0.48, 0.2)
