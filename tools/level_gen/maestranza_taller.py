import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Taller de mantenimiento (15 x 10, techo 6,4): ala C, sello verde. Cajón de incidencias (llave del taller) -> cajón de componentes (fusible A),
# y el tablero eléctrico que da luz a toda la Maestranza. Entrepiso a 2,8 m (escalera desde el este).
k = new_room("MaestranzaTaller", "Taller de mantenimiento", 15.0, 10.0, 6.4, ambience="office", wall="old_bricks_wall", wainscot="rust")
me = "maestranza_taller"
link(k, me, "W", 1.5, "patio_herramientas", prompt="VOLVER")
link(k, me, "E", 1.5, "maestranza_cuarto_herramientas", prompt="SEGUIR", marker="CUARTO DE HERRAMIENTAS")
link(k, me, "S", -3.0, "maestranza_fosa", prompt="BAJAR", marker="FOSA DE MANTENIMIENTO")
k.prop("ToolBench", "Props", "typewriter_desk", (-3.8, 0.0, -2.2), rot=(0.0, 0.4, 0.0))
k.prop("Radio", "Props", "field_radio", (-3.8, 0.8, -2.2))
k.block("BluePanel", "Props", (3.8, 1.7, 4.55), (1.8, 2.6, 0.22), "iron_green")
k.label("PanelLabel", "Details", (3.8, 2.3, 4.4), "TABLERO ELÉCTRICO", 20, (0.92, 0.82, 0.54), rot=(0, math.pi, 0))
for i in range(3):
    k.block("Cable%d" % i, "Details", (2.1 + i * 0.75, 2.6 - i * 0.35, 4.4), (0.07, 0.07, 0.08), "safety_yellow", solid=False)
fuse(k, "MainBoard", (3.8, 0.0, 3.9), "maestranza_c6_tablero", unlock_id="maestranza_energia", prompt="INSTALAR FUSIBLES",
     missing="El tablero tiene dos portafusibles vacíos: circuito A y circuito B. Faltan los dos fusibles.",
     solved="Los dos fusibles encajan. El tablero zumba y las luces de toda la Maestranza se encienden.", reach=1.5)
k.note("MaintenanceReport", (-3.4, 0.9, -2.0), "maestranza_maintenance_report", paper_scale=0.7)
k.container("IncidentDrawer", (-6.4, 0.0, -0.8), "maestranza_c1_incidencias", kind="drawers", item_ids=("maestranza_llave_taller",), counts=(1,), reach=1.3)
k.label("DrawerLabel", "Details", (-7.4, 1.4, -0.8), "INCIDENCIAS", 16, (0.85, 0.78, 0.6), rot=(0, math.pi / 2, 0))
k.container("ComponentDrawer", (-6.4, 0.0, 3.9), "maestranza_c2_componentes", kind="drawers", item_ids=("maestranza_fusible_a",), counts=(1,),
            key_item="maestranza_llave_taller", lock_id="maestranza_cajon_taller", reach=1.3)
k.label("ComponentLabel", "Details", (-6.4, 1.4, 4.9), "COMPONENTES · CIRCUITO A", 16, (0.85, 0.78, 0.6), rot=(0, math.pi, 0))
k.examine("PowerPanel", (3.0, 0.0, 3.2), ["El cable amarillo termina en el tablero azul. El diagrama muestra dos circuitos: A (taller) y B (fosa).",
          "Un tercer cable baja hasta la fosa de mantenimiento. «Sin luz no hay panel»."], reach=1.4)
k.pickup("RifleAmmo", (1.2, 0.0, 2.8), "ammo_rifle", 10)
k.pickup("WorkshopGrenadeLauncher", (-3.0, 0.82, -2.2), "grenade_launcher", rot=(0, 0.4, 0), sets_flag="found:grenade_launcher")
k.pickup("Grenades", (5.4, 0.0, 2.8), "ammo_grenades", 1)
k.infected("Heavy", (0.8, 0.05, 0.0), yaw=1.5, kind="infected_heavy")
k.infected("Soldier", (4.8, 0.05, -0.6), yaw=2.2, kind="infected_soldier")
k.infected("Mechanic", (-3.0, 0.05, 0.0), yaw=0.8, kind="infected_worker")
hint(k, "LeoPanel", (2.7, 0.0, 2.2),
     "Leo mira el tablero y el cajón cerrado.",
     "El tablero necesita dos fusibles, de dos circuitos.",
     "Registra el cajón de incidencias (llave del taller); esa llave abre el cajón de componentes (fusible A).")
vertical.balcony(k, "Mezzanine", -7.0, 0.0, -4.9, -2.8, y=2.8, rail_sides="SE", gap=("E", -4.5, -3.2))
vertical.stairs(k, "MezzanineStairs", 4.8, -3.85, "-x", width=1.3, rise=2.8)
k.pickup("MezzanineAmmo", (-5.5, 2.8, -3.8), "ammo_rifle", 10)
cams(k, 3, 1, top=2.8)
finish(k, me, "workshop", 809, fill=6, extra=16, avoid_rects=[(-7.3, 0.3, -5.1, -2.5), (-0.2, 5.1, -4.6, -3.1)])
