import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
import math
# Fosa de mantenimiento (18 x 9, techo 6,2): ala C, sala de combate con munición (las palancas del desvío están cortadas; el sello verde se
# consigue en el tablero del taller). Pasarela de servicio a 2,2 m. Atajo al hub (se abre desde aquí).
k = new_room("MaestranzaFosa", "Fosa de mantenimiento", 18.0, 9.0, 6.2, ambience="underpass", wall="old_bricks_wall", wainscot="rust")
me = "maestranza_fosa"
link(k, me, "W", -0.5, "maestranza_cuarto_herramientas", prompt="VOLVER")
link(k, me, "W", 2.5, "maestranza_taller", prompt="SUBIR", marker="TALLER")
link(k, me, "E", 0.0, "patio_herramientas", prompt="ABRIR COMPUERTA", lock_id="maestranza_atajo_fosa", one_way=True, origin=True, marker="PATIO DE HERRAMIENTAS")
# Las palancas del desvío están cortadas: la fosa es sala de combate con munición (ya no hay puzle aquí).
k.examine("PitLevers", (3.8, 0.0, 3.4), ["Las palancas del desvío están cortadas con esmeril. Alguien quiso asegurarse de que ningún tren saliera de aquí."], reach=1.5)
k.infected("Drowned1", (-2.0, 0.05, 0.4), yaw=1.0)
k.infected("Drowned2", (4.0, 0.05, -0.4), yaw=-2.0)
k.infected("Runner", (-5.0, 0.05, -0.8), yaw=0.6, kind="infected_fast")
k.infected("Scorched", (3.5, 0.05, 0.9), yaw=2.4, kind="infected_burnt")
hint(k, "LeoPit", (1.0, 0.0, 1.0),
     "Leo mira las palancas cortadas y luego la compuerta del fondo.",
     "Nadie va a mover ese desvío.",
     "Aquí no hay nada que arreglar: busca munición y sigue; el sello verde está en el tablero del taller.")
vertical.balcony(k, "ServiceWalk", -8.0, 2.4, -4.4, -2.9, y=2.2, rail_sides="SW", gap=None)
vertical.stairs(k, "ServiceStairs", 6.0, -3.65, "-x", width=1.2, rise=2.2)
k.pickup("WalkAmmo", (-6.0, 2.2, -3.6), "ammo_shells", 4)
cams(k, 3, 1, top=2.2)
finish(k, me, "workshop", 811, extra=16, avoid_rects=[(-8.2, 2.6, -4.6, -2.7), (2.2, 6.3, -4.3, -3.0)], fill=6, windows=False)
