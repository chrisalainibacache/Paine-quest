import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
import math
# Administración (8 x 6, techo 3,6, en L): ala A, sello azul. El control con código 0427 (hora de la pizarra de la garita + trayecto) entrega el sello azul directo.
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
k.interact("AdminControl", "code_lock", (2.7, 0.0, -0.4), puzzle=k._puzzle_resource("maestranza_a3_control"), unlock_id='"maestranza_sello_azul"',
           solved_text='"El control acepta la hora: 04:27. Se abre una gaveta. Adentro está el timbre de la administración y una hoja que ya trae el SELLO AZUL estampado. La guardas."', failed_text='"El control rechaza la hora. Pitido largo."', reach="1.4")
k.label("ControlLabel", "Details", (2.7, 1.68, -0.64), "CONTROL ADMINISTRATIVO", 16, (0.85, 0.78, 0.6))
k.pickup("DeskAmmo", (-3.4, 0.0, 2.2), "ammo_9mm", 8)
k.infected("Clerk", (2.4, 0.05, 1.8), yaw=-2.0, kind="infected_worker")
k.infected("NightShift", (0.6, 0.05, -0.3), yaw=0.5, state="lying", kind="infected_pale")
k.leo_hint("LeoAdmin", (-0.8, 0.0, -0.6), ["Leo: El control pide una hora, Isabella.", "Leo: En la pizarra de la garita: a qué hora salió el tren y cuánto tardó.",
          "Leo: 4:10 más 17 minutos. 0427."], hide_if="unlocked:maestranza_sello_azul")
cams(k, 2, 1)
finish(k, me, "office", 804, extra=8, avoid_rects=[(1.2, 4.1, -3.1, -0.8)], fill=0)
