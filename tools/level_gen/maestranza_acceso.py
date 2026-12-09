import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Acceso ferroviario (17 x 8, techo 5,2): entrada del capítulo. Pasarela de vigilancia a 2,6 m sobre el muro norte.
k = new_room("MaestranzaAcceso", "Acceso a La Maestranza", 17.0, 8.0, 5.2, wall="bricks_wall")
k.spawn("start", (-7.6, 0.05, 0.0), (1, 0))
link(k, "maestranza_acceso", "E", 1.5, "maestranza_guardia", prompt="ENTRAR", marker="GARITA DE GUARDIA")
k.prop("Barrier", "Props", "barrier", (-1.0, 0.0, -0.8), rot=(0.0, 0.12, 0.0))
k.prop("GuardDesk", "Props", "office_desk", (-4.0, 0.0, 2.8), rot=(0.0, -0.4, 0.0))
k.prop("Radio", "Props", "field_radio", (-4.0, 0.8, 2.8))
k.prop("Crate", "Props", "crate", (-6.4, 0.0, -3.0), rot=(0.0, 0.6, 0.0))
k.note("GuardPart", (-3.5, 0.9, 2.8), "maestranza_guard_part", paper_scale=0.75)
k.pickup("PistolAmmo", (6.0, 0.0, 2.6), "ammo_9mm", 20)
with k.untracked():
    k.pickup("StartRifleAmmo", (-5.6, 0.0, 2.2), "ammo_rifle", 20)
k.interact("Typewriter", "typewriter", (4.5, 0.8, -3.2), reach="1.4", with_table="true")
k.infected("Worker", (2.0, 0.05, 0.8), yaw=2.4, kind="infected_worker")
k.infected("SoldierDown", (-1.0, 0.05, 3.0), yaw=0.6, state="lying", kind="infected_soldier")
hint(k, "LeoAccess", (-1.0, 0.0, -1.6),
     "Leo mira la puerta lateral junto a la caseta y maúlla una vez.",
     "Rodea la barrera; la caseta tiene otra entrada.",
     "Entra por la puerta lateral de la caseta y sigue hasta la garita de guardia.")
vertical.balcony(k, "Walkway", -4.5, 3.4, -3.9, -2.2, y=2.6, rail_sides="SW")
vertical.stairs(k, "WalkwayStairs", 7.6, -3.05, "-x", width=1.3, rise=2.6)
k.pickup("WalkwayAmmo", (-3.5, 2.6, -3.2), "ammo_9mm", 10)
cams(k, 2, 1, top=2.6)
finish(k, "maestranza_acceso", "corridor", 801, extra=18, avoid_rects=[(-4.9, 3.8, -4.4, -1.8), (3.3, 8.2, -4.0, -2.2)])
