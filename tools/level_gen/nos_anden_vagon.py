import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Andén del vagón (15 x 8, techo 6,0): ala C. El vagón sellado llega aquí; al liberar el precinto desde el control (opcional) quedan la muestra, la bazuca y 2 cohetes de la escolta.
# Plataforma de inspección a 2,8 m.
k = new_room("NosAnden", "Andén del vagón", 15.0, 8.0, 6.0, ambience="underpass", floor="gravel", wall="old_bricks_wall", wainscot="rust")
me = "nos_anden_vagon"
link(k, me, "W", 2.0, "nos_celdas", prompt="VOLVER")
link(k, me, "N", -2.0, "nos_control_contencion", prompt="SEGUIR", marker="CONTROL DE CONTENCIÓN")
link(k, me, "E", 0.0, "nos_transferencia", prompt="SEGUIR", marker="PASILLO DE TRANSFERENCIA")
sk = loft(k, 2.8, side="E", slab=3.0, name="Inspection")
k.pickup("InspectionAmmo", (k._loft[2], 2.8, -2.6), "ammo_9mm", 8)
k.block("Wagon", "Props", (-1.0, 1.5, 2.6), (8.0, 3.0, 1.8), "metal")       # costado del vagón (solo se ve por fuera)
k.block("WagonBand", "Details", (-1.0, 2.2, 1.68), (8.0, 0.25, 0.04), "paint_red", solid=False)
k.block("WagonDoor", "Details", (-1.0, 1.1, 1.67), (1.6, 2.2, 0.05), "iron_green", solid=False)
k.container("Seal", (-1.0, 0.0, 1.2), "nos_c4_vagon", item_ids=("nos_muestra_vagon", "bazooka", "ammo_rockets"), counts=(1, 1, 2),
            required_flag="unlocked:nos_precinto_vagon", prompt="ROMPER PRECINTO",
            locked_text="El precinto está enclavado. Desde el control se libera.", reach=1.4)
k.block("SealTag", "Details", (-1.0, 1.1, 1.63), (0.5, 0.12, 0.04), "paint_red", solid=False)
k.label("SealLabel", "Details", (-1.0, 1.55, 1.62), "PRECINTO", 22, (0.9, 0.86, 0.7), rot=(0, math.pi, 0))
k.note("TransferOrder", (-4.2, 0.9, 1.2), "nos_orden_traslado_vagon", paper_scale=0.65)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "InspectionPost", "PUESTO DE INSPECCIÓN", w=1.6, h=1.3, mat="wood")
foe(k, "Down", "infected_pale", "lying", 1); foe(k, "Eating", None, "feeding", 2)
hint(k, "LeoPlatform", (-1.0, 0.0, 0.0), "Leo se acerca al precinto, lo olfatea y retrocede.", "Esto es opcional, pero vale la pena.",
     "Libera el precinto con las palancas del control; adentro está el material de la escolta.")
cams(k, 3, 1, top=2.8)
finish(k, me, "storage", 924, extra=20, fill=0, windows=False, dir=D)
