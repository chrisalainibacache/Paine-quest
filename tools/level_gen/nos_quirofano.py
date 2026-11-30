import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Quirófano (9 x 8, techo 4,6): ala B. Bandeja «PINZA DE CIERRE» (pinza y tarjeta) y la nota de mantenimiento. Plataforma de lámparas a 2,0 m.
k = new_room("NosQuirofano", "Quirófano", 9.0, 8.0, 4.6, ambience="service_corridor", floor="tiles_wall", wall="tiles_wall", wainscot="paint_red")
me = "nos_quirofano"
link(k, me, "W", 0.5, "nos_enfermeria", prompt="VOLVER")
link(k, me, "E", 0.5, "nos_mortuorio", prompt="SEGUIR", marker="MORTUORIO")
link(k, me, "S", 2.0, "nos_camara_fria", prompt="ENTRAR", marker="CÁMARA FRIGORÍFICA", key="nos_llave_frio", lock_id="nos_frio",
     locked_text="La puerta de la cámara frigorífica está cerrada con llave.")
sk = loft(k, 2.0, side="W", slab=2.4, name="Lamps")
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "InstrumentTray", "BANDEJA · PINZA DE CIERRE", w=1.6, h=1.2, mat="metal")
k.container("InstrumentTray", p, "nos_b2_instrumental", item_ids=("nos_pinza_quirurgica", "nos_tarjeta_cierre"), counts=(1, 1), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "ServicePanel", "TABLERO DE SERVICIO", w=1.4, h=1.8, mat="metal")
k.note("MaintenanceNote", (p[0], 1.1, p[2]), "nos_nota_mantenimiento_quirofano", paper_scale=0.65, reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", (p[0], 1.0, p[2]))
k.examine("PazRadio", p, ["Paz (radio): La tarjeta y el fusible tienen posiciones marcadas. No fuerces el tablero."], reach=1.4)
k.block("OperatingTable", "Props", (0.4, 0.5, 0.2), (2.2, 1.0, 0.9), "metal")
foe(k, "SurgeonDead", "infected_soldier", "corpse", 1); foe(k, "Nurse", "infected_worker", "idle", 2)
hint(k, "LeoSurgery", (0.0, 0.0, 1.8), "Leo rodea la mesa y se sienta junto a la bandeja rotulada.", "No todas las herramientas sirven para lo mismo.",
     "Registra la bandeja PINZA DE CIERRE para obtener la pinza y la tarjeta.")
cams(k, 2, 1, top=2.0)
finish(k, me, "infirmary", 912, extra=26, fill=6, dir=D)
