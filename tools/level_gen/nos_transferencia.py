import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Pasillo de transferencia (21 x 4,5, techo 4,8): ala C. Sala de paso hacia el andén del vagón (sin puzles). Pasarela técnica a 2,2 m.
k = new_room("NosTransferencia", "Pasillo de transferencia", 21.0, 4.5, 4.8, ambience="underpass", wall="concrete_wall", wainscot="safety_yellow")
me = "nos_transferencia"
link(k, me, "W", 0.0, "nos_control_contencion", prompt="VOLVER")
link(k, me, "E", 0.0, "nos_anden_vagon", prompt="SEGUIR", marker="ANDÉN DEL VAGÓN")
sk = loft(k, 2.2, side="E", depth=1.5, slab=3.0, name="Tech")
k.pickup("TechAmmo", (k._loft[2], 2.2, -1.5), "ammo_9mm", 8)
k.block("Rollers", "Props", (-2.0, 0.3, 0.9), (6.0, 0.6, 0.5), "metal")
foe(k, "Hauler", None, "idle", 1); foe(k, "BurntDown", "infected_burnt", "corpse", 2)
hint(k, "LeoTransfer", (0.0, 0.0, 0.0), "Leo camina junto a los rodillos y mira hacia el andén.", "Aquí no hay nada que te frene.",
     "Sigue al este: el andén del vagón está al final del pasillo.")
cams(k, 5, 1, top=2.2)
finish(k, me, "corridor", 923, extra=20, fill=0, windows=False, dir=D)
