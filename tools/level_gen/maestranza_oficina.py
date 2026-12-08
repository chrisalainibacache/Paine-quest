import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Administración (8 x 6, techo 3,6, en L): sala de paso con munición. El control administrativo quedó apagado (sin puzle).
k = new_room("MaestranzaOficina", "Administración", 8.0, 6.0, 3.6, ambience="office", wall="plaster_wall", wainscot="wood")
me = "maestranza_oficina"
link(k, me, "W", 0.5, "patio_herramientas", prompt="VOLVER")
link(k, me, "S", -1.5, "maestranza_guardia", prompt="SEGUIR", marker="GARITA DE GUARDIA")
vertical.block_corner(k, "ArchiveRoom", 1.4, 4.0, -3.0, -0.9, h=3.6, mat="plaster_wall")     # rincón macizo: recorta la planta en L
k.prop("Desk", "Props", "office_desk", (0.8, 0.0, 1.6), rot=(0.0, 0.2, 0.0))
# Control administrativo: consola de metal con teclado numérico, pegada al rincón macizo (se ve lo que es).
k.block("AdminControlBody", "Props", (2.7, 0.95, -0.78), (1.2, 1.9, 0.2), "metal")
k.block("AdminKeypad", "Details", (2.7, 1.15, -0.66), (0.42, 0.5, 0.04), "soot", solid=False)
for r in range(3):
    for c in range(3):
        k.block("Key%d%d" % (r, c), "Details", (2.7 + (c - 1) * 0.12, 1.3 - r * 0.12, -0.63), (0.07, 0.07, 0.02), "safety_yellow", solid=False)
k.examine("AdminControl", (2.7, 0.0, -0.4), ["El control administrativo. La pantalla está negra.", "Alguien le arrancó los cables de un tirón."], reach=1.4)
k.label("ControlLabel", "Details", (2.7, 1.68, -0.64), "CONTROL ADMINISTRATIVO", 16, (0.85, 0.78, 0.6))
k.pickup("DeskAmmo", (-3.4, 0.0, 2.2), "ammo_9mm", 12)
k.infected("Clerk", (2.4, 0.05, 1.8), yaw=-2.0, kind="infected_worker")
k.infected("NightShift", (0.6, 0.05, -0.3), yaw=0.5, state="lying", kind="infected_pale")
k.leo_hint("LeoAdmin", (-0.8, 0.0, -0.6), ["Leo: Aquí no queda nada que hacer, Isabella.", "Leo: Junta las balas del escritorio y sigue."])
cams(k, 2, 1)
finish(k, me, "office", 804, extra=8, avoid_rects=[(1.2, 4.1, -3.1, -0.8)], fill=0)
