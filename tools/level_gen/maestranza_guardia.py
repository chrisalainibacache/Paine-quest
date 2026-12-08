import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math
from mz import *
# Puesto de guardia (10 x 7, techo 4,2): tablero de llaves (la llave del portón de maniobras, la única del capítulo), pizarra de recepción,
# radio de Paz, gabinete y ARMERO abiertos (munición) y plataforma de observación a 1,5 m.
k = new_room("MaestranzaGuardia", "Puesto de guardia", 10.0, 7.0, 4.2, ambience="office", wall="plaster_wall", wainscot="olive")
link(k, "maestranza_guardia", "W", 0.5, "maestranza_acceso", prompt="VOLVER")
link(k, "maestranza_guardia", "E", 1.2, "patio_herramientas", prompt="SEGUIR", marker="PATIO DE HERRAMIENTAS")
link(k, "maestranza_guardia", "S", -2.0, "maestranza_oficina", prompt="ENTRAR", marker="ADMINISTRACIÓN")
k.prop("Desk", "Props", "office_desk", (-3.6, 0.0, -2.4), rot=(0.0, 0.2, 0.0))
k.prop("Radio", "Props", "field_radio", (-3.6, 0.8, -2.4))
k.block("MapBoard", "Details", (-1.4, 1.8, -3.44), (3.0, 1.8, 0.1), "wood", solid=False)
# Tablero de llaves: panel de madera con ganchos y llaves colgadas (se ve como lo que es).
k.block("KeyRack", "Details", (-1.4, 1.5, -3.4), (1.1, 0.6, 0.05), "planks", solid=False)
for i in range(5):
    k.block("RackKey%d" % i, "Details", (-1.8 + i * 0.2, 1.45, -3.36), (0.05, 0.16, 0.02), "metal", solid=False)
k.container("KeyBoard", (-1.4, 0.0, -3.1), "maestranza_a1_llaves", item_ids=("maestranza_llave_porton",), counts=(1,), reach=1.3)
k.label("KeyBoardLabel", "Details", (-1.4, 1.1, -3.34), "LLAVES", 18, (0.85, 0.78, 0.6))
k.examine("DeliveryLog", (-2.6, 0.0, -3.1), ["Registro de entrega de llaves: «Portón del patio de maniobras — tablero de guardia, gancho 2».",
          "Debajo, a lápiz: «Nadie abre el portón de maniobras sin orden del capitán.»"], reach=1.4)
# Pizarra de recepción (ambientación).
rb = fix(k, "N", 2.5, "ReceptionBoard", "RECEPCIÓN", w=1.6, h=1.2, mat="wood")
k.examine("ReceptionBoardLook", rb, ["RECEPCIÓN DE CARGA. Tren especial desde Buin: salió 4:10. Los enfermos van al pasillo de cuarentena; la carga, al patio de maniobras. — Turno noche."], reach=1.4)
k.note("RadioTranscript", (-4.4, 0.9, -2.4), "maestranza_radio_transcript", paper_scale=0.72)
k.reserve((-3.6, 0.0, -1.5))   # aquí estaba el zócalo de la batería: la radio de guardia funciona
k.note("PazTape1", (-3.0, 0.9, -2.9), "maestranza_paz_tape_1", paper_scale=0.65)
# Gabinete de la radio y ARMERO (pegados al muro sur, a la vista): abiertos, con munición y una curación.
p = fix(k, "S", 0.6, "RadioCabinet", "RADIO", kind="cabinet", mat="metal")
k.container("RadioCabinet", p, "maestranza_a5_gabinete", item_ids=("handroll", "ammo_9mm"), counts=(1, 15), reach=1.3)
p = fix(k, "S", 3.2, "GuardArmory", "ARMERO", w=1.0, kind="locker", mat="metal")
k.container("GuardArmory", p, "maestranza_a7_armero", item_ids=("ammo_rifle", "ammo_grenades"), counts=(20, 4), reach=1.3)
k.pickup("ShotgunAmmo", (3.8, 0.0, 1.6), "ammo_shells", 4)
k.infected("Guard", (0.8, 0.05, 1.5), yaw=-1.0, kind="infected_worker")
k.infected("Sleeper", (-1.0, 0.05, -0.6), yaw=0.4, state="lying", kind="infected_pale")
hint(k, "LeoGuard", (-0.6, 0.0, -1.2),
     "Leo se sienta frente al tablero de llaves.",
     "Una de esas llaves abre el portón del patio de maniobras.",
     "Registra el tablero de llaves de la garita: ahí está la llave del portón.")
k.leo_hint("LeoArmory", (3.2, 0.0, 1.6), ["Leo: El armero de los guardias quedó abierto.", "Leo: Registra el ARMERO y el gabinete de la radio: hay balas."], hide_if="puzzle:maestranza_a7_armero:container_searched")
vertical.balcony(k, "Lookout", 2.0, 4.9, -3.4, -1.6, y=1.5, rail_sides="SW", gap=("W", -2.9, -1.9))
vertical.stairs(k, "LookoutStairs", 0.0, -2.4, "+x", width=1.0, rise=1.5)
cams(k, 2, 1, top=1.5)
finish(k, "maestranza_guardia", "guard", 802, extra=10, avoid_rects=[(1.8, 5.1, -3.6, -1.4), (-0.4, 2.4, -3.0, -1.8)], fill=0)
