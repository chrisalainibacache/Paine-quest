import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Cuarto de herramientas (7 x 5, techo 4,2): ala C. Manivela y llave del panel; el altillo (1,5 m) guarda un premio opcional.
k = new_room("MaestranzaCuarto", "Cuarto de herramientas", 7.0, 5.0, 4.2, ambience="service_corridor", wall="bricks_wall", wainscot="rust")
me = "maestranza_cuarto_herramientas"
link(k, me, "W", 0.8, "maestranza_taller", prompt="VOLVER")
link(k, me, "E", 0.8, "maestranza_fosa", prompt="SEGUIR", marker="FOSA DE MANTENIMIENTO")
k.container("ToolChest", (-2.8, 0.0, -1.9), "maestranza_c3_herramientas", item_ids=("manivela", "maestranza_llave_panel"), counts=(1, 1), reach=1.3)
k.label("ChestLabel", "Details", (-2.8, 1.5, -2.44), "MANTENIMIENTO", 16, (0.85, 0.78, 0.6))
k.examine("MechanismSketch", (-0.8, 0.0, -2.1), ["Un dibujo clavado al muro: una manivela con el extremo cuadrado y un eje corto que entra por el otro lado.",
          "Debajo, con letra apretada: «La manija de la reja de la fosa está incompleta. El eje se quedó en la fosa.»"], reach=1.4)
k.note("JorgeDiary2", (0.4, 1.04, 1.7), "maestranza_jorge_diary_2", paper_scale=0.7)
k.block("Table", "Props", (0.4, 0.5, 1.7), (1.6, 1.0, 0.8), "wood")
k.container("AtticBox", (2.3, 1.5, -1.6), "maestranza_c8_altillo", kind="chest", item_ids=("fuse_10a", "ammo_rifle"), counts=(1, 10), reach=1.3)
k.infected("Worker1", (0.8, 0.05, -0.4), yaw=-1.0, kind="infected_worker")
k.infected("Worker2", (-0.2, 0.05, 1.4), yaw=0.9, state="lying", kind="infected_pale")
hint(k, "LeoTools", (-1.0, 0.0, -0.4),
     "Leo mira la caja alta del altillo.",
     "La manivela está incompleta; la pieza que falta está en la fosa.",
     "Registra el contenedor para la manivela y la llave del panel; el eje oxidado está en la fosa.")
vertical.balcony(k, "Attic", 0.5, 3.4, -2.4, -0.8, y=1.5, rail_sides="SW", gap=("W", -1.9, -1.0))
vertical.stairs(k, "AtticStairs", -1.9, -1.45, "+x", width=0.9, rise=1.5)
# Detalle de pared y rincones (el cuarto es chico: casi no queda muro libre para el relleno automático).
k.prop("WallClock", "Props", "wall_clock", (-2.4, 2.3, 2.44), rot=(0, math.pi, 0))
k.prop("StationSign", "Props", "station_sign", (1.8, 2.5, 2.44), rot=(0, math.pi, 0))
k.prop("Poster", "Props", "travel_poster", (2.8, 1.6, 2.44), rot=(0, math.pi, 0))
k.prop("Extinguisher", "Props", "extinguisher", (3.2, 0.0, 2.1))
k.prop("PlantPot", "Props", "plant_pot", (-3.1, 0.0, 2.1))
k.prop("CableDrum", "Props", "cable_drum", (-1.4, 0.0, 2.0))
k.prop("Crate2", "Props", "crate", (2.9, 0.0, 2.0), rot=(0, 0.3, 0))
k.prop("Barrel2", "Props", "oil_barrel", (3.1, 0.0, -0.4))
k.prop("Tire", "Props", "tire", (-3.1, 0.0, -0.6))
k.prop("Sandbags2", "Props", "sandbags", (0.6, 0.0, -1.9), rot=(0, 0.5, 0))
k.prop("Ladder", "Props", "ladder", (-2.0, 0.0, 2.3), rot=(0, math.pi, 0))
k.prop("Locker2", "Props", "locker_row", (-3.15, 0.0, 1.95), rot=(0, math.pi / 2, 0))
k.prop("Poster2", "Props", "travel_poster", (-3.42, 1.6, -0.9), rot=(0, math.pi / 2, 0))
k.prop("Poster3", "Props", "travel_poster", (3.42, 1.6, -0.9), rot=(0, -math.pi / 2, 0))
k.prop("Shelf2", "Props", "shelf_unit", (3.1, 0.0, 1.95), rot=(0, -math.pi / 2, 0))
cams(k, 2, 1, top=1.5)
finish(k, me, "storage", 810, extra=70, avoid_rects=[(0.3, 3.6, -2.6, -0.6), (-2.1, 0.6, -1.95, -0.95)], fill=16)
