class_name EnemyData
extends Resource
## Datos de un tipo de infectado.

@export var display_name: String = "Infectado"
@export var health: int = 5
@export var walk_speed: float = 0.75
@export var turn_speed: float = 3.0
## Velocidad de giro en grados por segundo (Z2): constante, no un lerp. Comunes 150, rápido 300, pesado 90, Skull 120.
@export var turn_deg_per_s: float = 150.0
## Peso de cada perfil de andar en infected_gait.gd: arrastre, brazos caídos, sonámbulo, torcido (E2).
@export var gait_weights: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
## Distancia a la que nota a Isabella (si la ve).
@export var notice_range: float = 9.0
@export var attack_range: float = 1.15
@export var attack_damage: int = 20
## Segundos de espera entre ataques.
@export var attack_cooldown: float = 1.4
@export var model_scene: PackedScene
## Modelo detallado para el modo gráfico Moderno (vacío = usa model_scene).
@export var modern_model_scene: PackedScene
## Otras caras para el modo Moderno: cada infectado de la sala usa una al azar (fija por nodo) para que no sean todos iguales.
@export var modern_variants: Array[PackedScene] = []
## Infectado rápido: corre a ráfagas a esta velocidad (0 = nunca corre).
@export var sprint_speed: float = 0.0
@export var sprint_time: float = 1.2
@export var rest_time: float = 1.6
## Factor de tamaño del cuerpo (el pesado es más corpulento).
@export var body_scale: float = 1.0
## Tinte de la textura (para aclarar modelos oscuros o darles un tono).
@export var tint: Color = Color.WHITE
## Casco militar (soldado infectado).
@export var helmet: bool = false
## Usa pasos pesados; es una propiedad del tipo de infectado, no del nombre visible.
@export var heavy: bool = false
## Objeto que lanza ("" = ninguno): "bottle", "stone", "bar" o "brick" (actors/enemies/thrown_object.gd).
@export var throw_kind: String = ""
## Otras cosas que puede traer en su lugar. Cada infectado trae una sola, y siempre la misma en cada partida.
@export var throw_also: PackedStringArray = []
## Cuántos objetos trae (se acaban al lanzarlos).
@export var throw_ammo: int = 0
@export var throw_damage: int = 6
## Segundos entre lanzamientos.
@export var throw_cooldown: float = 5.0
## Distancia mínima y máxima a Isabella para lanzar (de cerca prefiere atacar).
@export var throw_min_range: float = 3.0
@export var throw_max_range: float = 8.0
## Equipo especial que se arma por código sobre el modelo ("" = ninguno, "skull" = el jefe del capítulo 4).
@export var kit: String = ""
## Otra textura para un material del modelo, por nombre del material (la mordida del cabo Fuentes, el abrigo de la señora de Hernán).
@export var skins: Dictionary[String, Texture2D] = {}
## Lo mismo, pero recién cuando el moribundo se levanta (dying_survivor.gd).
@export var turned_skins: Dictionary[String, Texture2D] = {}
