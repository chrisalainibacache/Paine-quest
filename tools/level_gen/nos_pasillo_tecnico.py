import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Pasillo técnico (18 x 3,8, techo 4,2): servicios. Vuelve al atrio; el pestillo hacia el control solo se libera desde el control. Plataforma de cableado a 1,5 m.
k = new_room("NosPasilloTecnico", "Pasillo técnico", 18.0, 3.8, 4.2, ambience="underpass", wall="concrete_wall", wainscot="safety_yellow")
me = "nos_pasillo_tecnico"
link(k, me, "W", 0.0, "nos_atrio", prompt="VOLVER", marker="ATRIO")
link(k, me, "E", 0.0, "nos_control_contencion", prompt="ABRIR", lock_id="nos_atajo_control", one_way=True, origin=False)
sk = loft(k, 1.5, side="E", depth=1.4, slab=2.6, name="Cables")
k.pickup("CablesAmmo", (k._loft[2], 1.5, -0.8), "ammo_shells", 4)
S = Slots(k, skip_n=sk, step=2.4)
for i, (lbl, w_) in enumerate((("BANDEJA DE CABLES", 1.6), ("TUBERÍA DE RETORNO", 1.4), ("TABLERO DE PRESIÓN", 1.2))):
    w, pos = S.next(); p = fix(k, w, pos, "Service%d" % i, lbl, w=w_, h=1.0 if i == 2 else (1.8 if i else 1.3), y0=0.9 if i == 2 else 0.0, mat="metal")
foe(k, "Runner", "infected_fast", "idle", 1); foe(k, "Resting", "infected_pale", "lying", 2)
hint(k, "LeoTech", (0.0, 0.0, 0.0), "Leo se sienta junto al tablero de presión y mira hacia el atrio.", "Por aquí se vuelve sin cruzar todo otra vez.",
     "Abre el pestillo desde el control y usa el pasillo técnico para volver al atrio.")
cams(k, 4, 1, top=1.5)
finish(k, me, "corridor", 925, extra=12, fill=0, windows=False, dir=D)
