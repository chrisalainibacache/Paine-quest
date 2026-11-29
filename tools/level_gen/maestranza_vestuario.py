import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Vestuario (9 x 7, techo 3,8): ala B. El casillero con la etiqueta «REJILLA» guarda la llave de la rejilla de Tomás.
k = new_room("MaestranzaVestuario", "Vestuario del personal", 9.0, 7.0, 3.8, ambience="service_corridor", wall="plaster_wall", wainscot="olive")
me = "maestranza_vestuario"
link(k, me, "W", 0.5, "maestranza_enfermeria", prompt="VOLVER")
link(k, me, "E", 0.5, "maestranza_pasillo_cuarentena", prompt="SEGUIR", marker="PASILLO DE CUARENTENA")
for i, x in enumerate((-3.4, -1.6, 0.2, 2.0)):
    k.block("Locker%d" % i, "Props", (x, 1.15, -3.0), (1.5, 2.3, 0.6), "iron_green")
    k.block("LockerDoor%d" % i, "Details", (x, 1.15, -2.68), (1.38, 2.15, 0.05), "metal", solid=False)
    k.label("LockerNumber%d" % i, "Details", (x, 2.1, -2.62), "0%d" % (i + 1), 16, (0.9, 0.82, 0.62))
k.label("RejillaTag", "Details", (2.0, 1.55, -2.6), "REJILLA", 16, (0.95, 0.4, 0.35))
k.container("RejillaLocker", (2.0, 0.0, -2.2), "maestranza_b3_rejilla", item_ids=("maestranza_llave_rejilla",), counts=(1,), reach=1.3)
k.container("LightLocker", (-1.6, 0.0, -2.2), "maestranza_v1_casillero_luz", item_ids=("ammo_shells", "handroll"), counts=(4, 1),
            required_flag="unlocked:maestranza_energia", reach=1.3)
k.prop("Bench", "Props", "bench", (2.6, 0.0, 1.9), rot=(0.0, 1.57, 0.0))
k.note("UnsentLetter", (-3.4, 0.9, 2.2), "maestranza_worker_letter", paper_scale=0.72)
k.examine("WorkerTestimony", (3.6, 0.0, 1.0), [
    "Operario: La vi al fondo, detrás del vidrio. Pelo gris recogido, chaqueta verde oliva.",
    "Operario: No parecía perdida; miraba como si estuviera esperando a alguien.",
    "Operario: Cuando el infectado salió, se apartó para dejarla pasar. Yo me escondí antes de verle la cara."])
k.pickup("Ammo", (-3.6, 0.0, 0.0), "ammo_9mm", 10)
k.infected("Runner", (0.2, 0.05, 1.4), yaw=2.2, kind="infected_fast")
k.infected("Janitor", (1.2, 0.05, -0.9), yaw=-0.6, kind="infected_worker")
hint(k, "LeoLocker", (2.6, 0.0, -0.8),
     "Leo araña un casillero que tiene una etiqueta.",
     "Busca el casillero con la etiqueta de rejilla.",
     "Registra el casillero «REJILLA» para obtener la llave de la rejilla.")
cams(k, 2, 1)
finish(k, me, "locker", 806, extra=40, avoid_rects=[(-4.2, 2.9, -3.4, -2.0)], fill=10)
