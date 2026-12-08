import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Cámara frigorífica (8 x 6, techo 4,4, en L): ala B. Armario térmico (abierto) con munición y una curación.
k = new_room("NosCamaraFria", "Cámara frigorífica", 8.0, 6.0, 4.4, ambience="underpass", floor="tiles_wall", wall="tiles_wall", wainscot="metal")
me = "nos_camara_fria"
link(k, me, "N", -2.0, "nos_enfermeria", prompt="VOLVER")
link(k, me, "E", -1.2, "nos_quirofano", prompt="SEGUIR", marker="QUIRÓFANO")
link(k, me, "W", 0.5, "nos_mortuorio", prompt="SEGUIR", marker="MORTUORIO")
vertical.block_corner(k, "Compressors", 1.4, 4.0, 0.6, 3.0, h=4.4, mat="metal")
S = Slots(k)
w, pos = S.next(); p = fix(k, w, pos, "ThermalCabinet", "ARMARIO TÉRMICO · LLAVE B — ATENCIÓN CLÍNICA", kind="cabinet")
k.container("ThermalCabinet", p, "nos_b3_armario_termico", item_ids=("ammo_rockets", "handroll"), counts=(2, 1), reach=1.3)
k.examine("ThermalNote", wall_pt(w, p, 0.9, 0.55), ["Armario térmico. La cerradura se partió con la escarcha.", "Alguien guardó aquí material de la escolta."], reach=1.2)
k.prop("Cable", "Props", "cable_drum", (3.1, 0.0, -2.4))
foe(k, "Burnt", "infected_burnt", "idle", 1); foe(k, "HeavyDown", "infected_heavy", "lying", 2)
hint(k, "LeoCold", (-1.0, 0.0, 0.0), "Leo olfatea el armario térmico, cubierto de escarcha.", "La cerradura ya no sirve.",
     "Registra el armario térmico: hay cohetes y una curación.")
cams(k, 2, 1, top=1.0)
finish(k, me, "storage", 914, extra=6, fill=0, windows=False, dir=D)
