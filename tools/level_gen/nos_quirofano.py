import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Quirófano (9 x 8, techo 4,6): ala B. Bandeja de instrumental (curación) y radio de Paz. Plataforma de lámparas a 2,0 m.
k = new_room("NosQuirofano", "Quirófano", 9.0, 8.0, 4.6, ambience="service_corridor", floor="tiles_wall", wall="tiles_wall", wainscot="paint_red")
me = "nos_quirofano"
link(k, me, "W", 0.5, "nos_enfermeria", prompt="VOLVER")
link(k, me, "E", 0.5, "nos_mortuorio", prompt="SEGUIR", marker="MORTUORIO")
link(k, me, "S", 2.0, "nos_camara_fria", prompt="ENTRAR", marker="CÁMARA FRIGORÍFICA", key="nos_llave_frio", lock_id="nos_frio",
     locked_text="La puerta de la cámara frigorífica está cerrada con llave.")
sk = loft(k, 2.0, side="W", slab=2.4, name="Lamps")
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = tray_table(k, w, pos, "InstrumentTray", "BANDEJA DE INSTRUMENTAL", w=1.4)
k.container("InstrumentTray", p, "nos_b2_instrumental", item_ids=("handroll",), counts=(1,), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", wall_pt(w, (p[0], 1.0, p[2]), 0.3))
k.examine("PazRadio", p, ["Paz (radio): La llave de paso de Atención está en la cámara frigorífica, en el armario térmico. La llave del frío la dejaron en la enfermería."], reach=1.4)
k.block("OperatingTable", "Props", (0.4, 0.5, 0.2), (2.2, 1.0, 0.9), "metal")
foe(k, "SurgeonDead", "infected_soldier", "corpse", 1); foe(k, "Nurse", "infected_worker", "idle", 2)
hint(k, "LeoSurgery", (0.0, 0.0, 1.8), "Leo olfatea la bandeja de instrumental.", "Todo lo que importa de este ala está en frío.",
     "Revisa la bandeja de instrumental: hay una curación. La cámara frigorífica es la salida al sur.")
cams(k, 2, 1, top=2.0)
finish(k, me, "infirmary", 912, extra=26, fill=0, windows=False, dir=D)
