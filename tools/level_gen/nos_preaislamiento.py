import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Preaislamiento (12 x 9, techo 5,0): sala de transición segura antes de la sala de aislamiento. Balcón de observación a 2,0 m.
k = new_room("NosPreaislamiento", "Preaislamiento", 12.0, 9.0, 5.0, ambience="military", floor="tiles_wall", wall="tiles_wall", wainscot="iron_green")
me = "nos_preaislamiento"
link(k, me, "S", 0.0, "nos_atrio", prompt="VOLVER", marker="ATRIO")
link(k, me, "N", 0.0, "nos_sala_aislamiento", prompt="ENTRAR A LA SALA", marker="SALA DE AISLAMIENTO")
sk = loft(k, 2.0, side="W", slab=2.4, name="Observation")
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "PressureConsole", "CONSOLA DE PRESIÓN", w=2.0, h=1.6, mat="metal")
k.examine("PressureNote", p, ["La primera compuerta se cierra detrás de ti. Una luz ámbar recorre el marco. La presión cae.",
    "Paz (radio): La segunda compuerta está liberada. Cuando cruces, no voy a poder abrirla desde aquí.", "Leo se pega a tu pierna y mira las dos compuertas."], reach=1.6)
k.pickup("LastAmmo", (-3.0, 0.0, 2.8), "ammo_9mm", 15)
k.pickup("LastShells", (3.0, 0.0, 2.8), "ammo_shells", 6)
k.pickup("LastHeal", (4.0, 0.0, 1.6), "handroll")
k.pickup("LastHeal2", (-4.0, 0.0, 1.6), "sushi")
k.pickup("LastRifle", (-1.6, 0.0, 3.2), "ammo_rifle", 10)
k.pickup("LastGrenades", (1.6, 0.0, 3.2), "ammo_grenades", 2)
k.pickup("LastHeal3", (0.0, 0.0, 3.4), "handroll")
foe(k, "DeadWorker", "infected_worker", "corpse", 1)
hint(k, "LeoPre", (0.0, 0.0, 1.0), "Leo se pega a Isabella y mira alternadamente las dos compuertas.", "No abras hasta saber qué hay al otro lado.",
     "Acércate al panel y cruza la doble compuerta cuando estés lista: no se puede volver durante la pelea.")
cams(k, 2, 1, top=2.0)
finish(k, me, "infirmary", 926, extra=22, fill=4, dir=D)
