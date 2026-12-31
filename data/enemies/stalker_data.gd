extends Resource
## Números de Skull, el perseguidor del capítulo 2 (actors/enemies/stalker/, systems/pursuit.gd). Se ajustan en stalker.tres.

@export_group("Movimiento")
## Siempre camina, lento y sin parar (m/s). Isabella trota a 3,8: se le arranca fácil, pero no la suelta.
@export var walk_speed := 1.45
## Lejos y sin que lo muestre la cámara acorta camino: así siempre anda cerca, pero nunca se lo ve apurado.
@export var unseen_speed := 2.5
@export var unseen_from := 5.0
## Apura el paso (sin correr) si ella se queda parada `hurry_after` segundos: a lo más `hurry_time`, y nunca dos veces seguidas sin `hurry_rest` de por medio.
@export var hurry_speed := 2.1
@export var hurry_after := 3.0
@export var hurry_time := 4.5
@export var hurry_rest := 10.0
@export var acceleration := 1.8
@export var brake := 5.0
## Giro (grados por segundo) andando y casi parado.
@export var turn_walking := 70.0
@export var turn_standing := 95.0

@export_group("Golpe")
@export var strike_damage := 34
## Empieza a levantar el gancho a esta distancia; pega si al bajarlo sigue dentro del alcance y al frente.
@export var strike_start := 1.95
@export var strike_reach := 2.1
@export var strike_half_angle := 62.0
## Aviso: segundos entre que levanta el gancho y pega.
@export var strike_windup := 0.72
## Lo que tarda en volver a perseguir: si falló y si le pegó (Isabella se está parando).
@export var recover_miss := 1.15
@export var recover_hit := 3.0

@export_group("Embestida")
## Lo único que hace rápido, y nunca más que ella: primero se para, abre los brazos y grita (`charge_warning` segundos).
@export var charge_speed := 3.5
@export var charge_warning := 2.05
@export var charge_time := 2.3
@export var charge_min := 3.4
@export var charge_max := 8.5
@export var charge_cooldown := 14.0
## Aturdido tras estrellarse contra un muro.
@export var stun_time := 2.8

@export_group("Latidos")
## Con él a menos de estos metros de camino se oye el corazón de Isabella: a lo más `heart_time` segundos y después `heart_rest` de silencio.
@export var heart_from := 7.0
@export var heart_time := 9.0
@export var heart_rest := 9.0
## Segundos entre latidos, lejos y pegado a ella.
@export var heart_slow := 1.3
@export var heart_fast := 0.66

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
## Mientras nadie lo ve, entre una sala y otra, avanza a este paso.
@export var travel_speed := 4.0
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
