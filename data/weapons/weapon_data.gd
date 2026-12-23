class_name WeaponData
extends Resource
## Datos de un arma de fuego. Cambiar el balance = editar el .tres, no el código.

@export var display_name: String = "Pistola"
## Ítem de munición que usa (se descuenta de la mochila al recargar).
@export var ammo_item: ItemData
@export var damage: int = 1
@export var clip_size: int = 10
## Segundos mínimos entre disparos.
@export var fire_interval: float = 0.45
@export var reload_time: float = 1.6
@export var max_range: float = 14.0
## Ángulo (a cada lado) en que el auto-apuntado busca infectados.
@export_range(0.0, 90.0) var aim_cone_degrees: float = 60.0
## Probabilidad de que un tiro lo haga tambalear.
@export_range(0.0, 1.0) var stagger_chance: float = 0.35

@export_group("Daño a distancia")
## Desde esta distancia el daño baja hasta min_damage en max_range (0 = no baja).
@export var falloff_start: float = 0.0
## Distancia donde termina la caída de daño; -1 usa max_range.
@export var falloff_end: float = -1.0
@export var min_damage: int = 1
## Balas por toque de DISPARAR (ráfaga del fusil).
@export var burst: int = 1

## Dispersión en cono (escopeta): medio ángulo en grados en que el disparo alcanza
## a todos los infectados agrupados, no solo al apuntado (0 = bala simple).
@export_range(0.0, 45.0) var spread_degrees: float = 0.0
## Perdigones por disparo (escopeta). Con 1 es una bala simple; con más, cada infectado cuenta cuántos le dieron (el daño sigue
## siendo damage_at), y de eso depende cuánto se empuja y si cae al suelo (infected_blast.gd).
@export var pellets: int = 1

## Hasta cuántos metros oyen el disparo los infectados de la sala (infected_hearing.gd).
@export var noise_range: float = 9.0

@export_group("Explosivo")
## Radio de la explosión (0 = bala normal). El daño baja hacia el borde.
@export var explosive_radius: float = 0.0
## Velocidad del proyectil (granada o cohete) en m/s.
@export var projectile_speed: float = 22.0

@export_group("Presentación")
## Escena propia en la mano (la pistola). Si no hay, se usa held_weapon.tscn con held_model.
@export var held_scene: PackedScene
@export var held_model: PackedScene
## Boca del cañón respecto de la empuñadura.
@export var muzzle_offset: Vector3 = Vector3(0, 0.05, 0.4)
@export var flash_scale: float = 1.0
## Sonido del disparo (ver systems/sfx.gd).
@export var sound: String = "shot"
## Clase del impacto en carne: "pistol" (seco y corto), "light" (subfusil/fusil, rápido) o "heavy" (escopeta, grave).
## Suenan hit_<clase>_N (cuerpo) y head_<clase>_N (cabeza); ver tools/audio/build_impacts.py.
@export_enum("pistol", "light", "heavy") var impact: String = "pistol"

@export_group("Manos")
## Puntos del arma, en el espacio de la empuñadura (z hacia el cañón, y hacia arriba); los usa actors/player/weapon_hold.gd.
## Centro de la empuñadura: ahí cierra la mano derecha.
@export var handle := Vector3.ZERO
## El gatillo: ahí llega la yema del índice (cero = no tiene).
@export var trigger := Vector3.ZERO
## Lo que se apoya en el hombro derecho (cero = se apunta con los brazos estirados).
@export var butt := Vector3.ZERO
## Dónde sujeta la mano izquierda.
@export var support := Vector3.ZERO
## Cómo sujeta: «forend» (la madera, por abajo), «vertical» (empuñadura o cargador parado) o «cup» (envuelve el puño derecho).
@export_enum("forend", "vertical", "cup") var support_kind: String = "cup"
## Por dónde entra la munición (armas largas).
@export var port := Vector3.ZERO

@export_group("Culatazo")
## Fuerza del retroceso visible en Isabella (1 = pistola media; ver actors/player/recoil_kick.gd).
@export_range(0.0, 4.0) var recoil: float = 1.0
## Segundos que tarda el cuerpo en volver a su pose.
@export_range(0.1, 0.5) var recoil_time: float = 0.22
## Metros que da la cadera hacia atrás (el «paso» de la escopeta).
@export_range(0.0, 0.2) var recoil_step: float = 0.0


## Daño de un impacto a cierta distancia.
func damage_at(distance: float) -> int:
    var end_distance: float = falloff_end if falloff_end > falloff_start else max_range
    if falloff_start <= 0.0 or distance <= falloff_start or end_distance <= falloff_start:
        return damage
    var t := clampf((distance - falloff_start) / (end_distance - falloff_start), 0.0, 1.0)
    return maxi(roundi(lerpf(damage, min_damage, t)), min_damage)


## Perdigones que le dan a un infectado a cierta distancia y a cierto ángulo (grados) de la línea de tiro: menos con la distancia
## (cae un 75 % hasta el final de la caída de daño) y menos hacia el borde del cono. Una bala simple devuelve 1.
func pellets_at(distance: float, off_angle_degrees: float) -> int:
    if pellets <= 1:
        return 1
    var end_distance: float = falloff_end if falloff_end > falloff_start else max_range
    var spread := 0.0
    if falloff_start > 0.0 and end_distance > falloff_start:
        spread = clampf((distance - falloff_start) / (end_distance - falloff_start), 0.0, 1.0) * 0.75
    var edge := clampf(off_angle_degrees / maxf(spread_degrees, 1.0), 0.0, 1.0) * 0.6
    return clampi(roundi(pellets * (1.0 - spread) * (1.0 - edge)), 1, pellets)
