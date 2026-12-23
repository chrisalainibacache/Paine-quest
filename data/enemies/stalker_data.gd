extends Resource
## Números de Skull, el perseguidor del capítulo 2 (actors/enemies/stalker/, systems/pursuit.gd). Se ajustan en stalker.tres.

@export_group("Movimiento")
## Corriendo en línea recta (m/s). Isabella trota a 3,8: en un tramo largo la alcanza.
@export var run_speed := 4.3
## Caminando: al entrar a la sala y cuando ya la tiene cerca.
@export var walk_speed := 1.25
@export var acceleration := 3.6
@export var brake := 9.0
## Giro (grados por segundo) corriendo y casi parado. Corriendo dobla mal: por ahí se le arranca.
@export var turn_running := 95.0
@export var turn_standing := 170.0
## Isabella en «Peligro» cojea a 0,7×: él afloja lo mismo, para que herida también se pueda escapar.
@export var mercy_factor := 0.64

@export_group("Golpe")
@export var strike_damage := 34
## Empieza a levantar el gancho a esta distancia; pega si al bajarlo sigue dentro del alcance y al frente.
@export var strike_start := 1.9
@export var strike_reach := 2.0
@export var strike_half_angle := 62.0
## Aviso: segundos entre que levanta el gancho y pega.
@export var strike_windup := 0.72
## Lo que tarda en volver a perseguir: si falló y si le pegó (Isabella se está parando).
@export var recover_miss := 1.15
@export var recover_hit := 3.0

@export_group("Embestida")
@export var charge_speed := 6.0
@export var charge_warning := 0.85
@export var charge_min := 4.5
@export var charge_max := 11.0
@export var charge_cooldown := 9.0
## Aturdido tras estrellarse contra un muro.
@export var stun_time := 2.8

@export_group("Aguante")
## Daño seguido que lo pone de rodillas (la escopeta de cerca hace 5) y cuánto olvida por segundo.
@export var kneel_damage := 5.0
## La escopeta y las explosiones pesan más: un escopetazo a menos de cinco metros basta.
@export var heavy_factor := 1.7
@export var damage_decay := 1.1
@export var kneel_time := 5.5
## Después de pararse no vuelve a caer durante este rato.
@export var kneel_immunity := 4.0

@export_group("Entre salas")
## Lo que se demora en cruzar una puerta, además del camino hasta ella.
@export var door_time := 1.6
@export var arrival_min := 2.8
@export var arrival_max := 9.0
## Con Isabella a menos de esto de la puerta golpea y espera, a lo más `door_patience` segundos.
@export var door_clearance := 3.5
@export var door_patience := 4.0
## Recién entrado no ataca durante este tiempo.
@export var entry_grace := 1.2
## Perdido: segundos de juego hasta que vuelve a encontrarla.
@export var lost_min := 35.0
@export var lost_max := 55.0
