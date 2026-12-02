import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Galería de celdas (16 x 7, techo 5,8): ala C. Consola «CONTROL» (llave de celda). Pasarela de vigilancia a 2,8 m.
k = new_room("NosCeldas", "Galería de celdas", 16.0, 7.0, 5.8, ambience="underpass", wall="concrete_wall", wainscot="metal")
me = "nos_celdas"
link(k, me, "W", 0.5, "nos_atrio", prompt="VOLVER")
link(k, me, "E", 2.0, "nos_control_contencion", prompt="SEGUIR", marker="CONTROL DE CONTENCIÓN")
link(k, me, "S", 3.0, "nos_anden_vagon", prompt="SEGUIR", marker="ANDÉN DEL VAGÓN")
sk = loft(k, 2.8, side="E", slab=3.0, name="Watch")
k.pickup("WatchAmmo", (k._loft[2], 2.8, -2.5), "ammo_9mm", 8)
for i in range(4):
    k.block("CellBars%d" % i, "Props", (-5.4 + i * 3.4, 1.2, 1.0), (2.6, 2.4, 0.08), "metal", solid=False)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "ControlConsole", "CASILLERO DE CONTROL", w=1.2, kind="locker")
k.container("ControlConsole", p, "nos_c1_celda", item_ids=("nos_llave_celda",), counts=(1,), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "EvacPlan", "PLANO DE EVACUACIÓN — CONTROL / CONSOLA DE SERVICIO", w=1.8, h=1.0, y0=0.9, mat="wood")
k.examine("EvacPlanNote", p, ["Plano de evacuación: una flecha señala «CONTROL — CONSOLA DE SERVICIO», en esta misma galería."], reach=1.4)
w, pos = S.next(); p = fix(k, w, pos, "ObservationBox", "COMPARTIMENTO DE OBSERVACIÓN", w=1.2, h=1.4, kind="cabinet", mat="metal")
k.container("ObservationBox", p, "nos_c_retroceso", item_ids=("ammo_rifle",), counts=(10,), required_flag="unlocked:nos_llave_contencion", reach=1.3)
foe(k, "GuardDown", "infected_soldier", "idle", 1); foe(k, "Prisoner", "infected_pale", "lying", 2)
hint(k, "LeoCells", (0.0, 0.0, 0.8), "Leo se asoma a la consola y olfatea el casillero CONTROL.", "La llave está donde se vigila el paso.",
     "Registra la consola/casillero CONTROL para obtener la llave de celda.")
cams(k, 4, 1, top=2.8)
finish(k, me, "corridor", 921, extra=22, fill=0, windows=False, dir=D)
