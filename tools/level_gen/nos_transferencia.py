import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Pasillo de transferencia (21 x 4,5, techo 4,8): ala C. Armario de repuestos (acoplador) y el diagrama de la secuencia. Pasarela técnica a 2,2 m.
k = new_room("NosTransferencia", "Pasillo de transferencia", 21.0, 4.5, 4.8, ambience="underpass", wall="concrete_wall", wainscot="safety_yellow")
me = "nos_transferencia"
link(k, me, "W", 0.0, "nos_control_contencion", prompt="VOLVER")
link(k, me, "E", 0.0, "nos_anden_vagon", prompt="SEGUIR", marker="ANDÉN DEL VAGÓN")
sk = loft(k, 2.2, side="E", depth=1.5, slab=3.0, name="Tech")
k.pickup("TechAmmo", (k._loft[2], 2.2, -1.5), "ammo_9mm", 8)
k.block("Rollers", "Props", (-2.0, 0.3, 0.9), (6.0, 0.6, 0.5), "metal")
S = Slots(k, skip_n=sk, step=2.6)
w, pos = S.next(); p = fix(k, w, pos, "SpareCabinet", "REPUESTOS · ACOPLADOR", kind="cabinet")
k.container("SpareCabinet", p, "nos_c3_acoplador", item_ids=("nos_acoplador",), counts=(1,), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "ServicePanel", "PANEL DE SERVICIO", w=1.4, h=1.2, y0=0.9, mat="metal")
k.note("TransferDiagram", (p[0], 1.1, p[2]), "nos_diagrama_transferencia", paper_scale=0.65, reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "CalibrationRepair", "CABLE DE CALIBRACIÓN", w=1.4, h=1.0, y0=0.9, mat="metal")
k.examine("CalibrationNote", p, ["Diagrama pegado al cable: «Conectar el acoplador al extremo libre del cable de calibración». Falta una pieza en el extremo."], reach=1.4)
foe(k, "Hauler", None, "idle", 1); foe(k, "BurntDown", "infected_burnt", "corpse", 2)
hint(k, "LeoTransfer", (0.0, 0.0, 0.0), "Leo camina junto al cable y se detiene ante el repuesto.", "A este cable le falta una pieza.",
     "Registra el armario de repuestos y combina el acoplador con la cinta de calibración en la mochila.")
cams(k, 5, 1, top=2.2)
finish(k, me, "corridor", 923, extra=20, fill=0, windows=False, dir=D)
