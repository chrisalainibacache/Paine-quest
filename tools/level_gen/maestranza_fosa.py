import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Fosa de mantenimiento (18 x 9, techo 6,2): ala C. El eje oxidado completa la manivela (manija de la reja) -> fusible B; con luz, el panel
# (llave del panel) y dos palancas (desvío, bloqueo) dan el sello verde. Pasarela de servicio a 2,2 m. Atajo al hub (se abre desde aquí).
k = new_room("MaestranzaFosa", "Fosa de mantenimiento", 18.0, 9.0, 6.2, ambience="underpass", wall="old_bricks_wall", wainscot="rust")
me = "maestranza_fosa"
link(k, me, "W", -0.5, "maestranza_cuarto_herramientas", prompt="VOLVER")
link(k, me, "W", 2.5, "maestranza_taller", prompt="SUBIR", marker="TALLER")
link(k, me, "E", 0.0, "patio_herramientas", prompt="ABRIR COMPUERTA", lock_id="maestranza_atajo_fosa", one_way=True, origin=True, marker="PATIO DE HERRAMIENTAS")
k.container("InspectionLog", (-6.5, 0.0, 3.8), "maestranza_c4_registro", item_ids=("eje_oxidado",), counts=(1,), kind="drawers", reach=1.3)
k.label("LogLabel", "Details", (-6.5, 1.5, 4.4), "REGISTRO DE FOSA", 16, (0.85, 0.78, 0.6), rot=(0, math.pi, 0))
fuse(k, "ServiceGrate", (6.5, 0.0, 3.8), "maestranza_c5_reja", unlock_id="maestranza_reja_fosa", prompt="USAR MANIJA",
     missing="Una reja de mantenimiento con un eje cuadrado sin manija. Hace falta una manija.",
     solved="La manija gira. La reja de mantenimiento se abre con un chirrido.")
k.container("GridBox", (8.2, 0.0, 2.6), "maestranza_c5_caja_b", item_ids=("maestranza_fusible_b",), counts=(1,), required_flag="unlocked:maestranza_reja_fosa", kind="toolbox", reach=1.3)
k.label("GridBoxLabel", "Details", (8.2, 1.5, 3.1), "CIRCUITO B", 16, (0.85, 0.78, 0.6), rot=(0, math.pi, 0))
fuse(k, "ServicePanel", (0.5, 0.0, 3.8), "maestranza_c7_panel", unlock_id="maestranza_panel_fosa", required_flag="unlocked:maestranza_energia",
     prompt="ABRIR PANEL", missing="El panel de mantenimiento tiene una cerradura con la placa «PANEL FOSA». Falta la llave.",
     solved="La llave gira y el panel se abre: dos palancas, DESVÍO y BLOQUEO.", blocked="El panel está muerto. Sin energía en el taller no responde.")
k.interact("DiversionSequence", "lever_sequence", (2.0, 0.0, 3.8), puzzle=k._puzzle_resource("maestranza_c7_desvio"), reach="1.5")
lever(k, "LeverDesvio", (3.2, 0.0, 3.8), "maestranza_c7_desvio", "desvio", unlock_id="maestranza_sello_verde", required_flag="unlocked:maestranza_panel_fosa",
      blocked="Las palancas están tras la tapa del panel. Falta abrirla.")
lever(k, "LeverBloqueo", (4.4, 0.0, 3.8), "maestranza_c7_desvio", "bloqueo", unlock_id="maestranza_sello_verde", required_flag="unlocked:maestranza_panel_fosa",
      blocked="Las palancas están tras la tapa del panel. Falta abrirla.")
k.examine("CircuitMarks", (7.5, 0.0, -1.2), ["Marcas de pintura en el muro: «CIRCUITO B → CAJA DE LA REJA». Un cable baja por aquí hacia el taller.",
          "La pintura es fresca. Alguien revisó esta línea poco antes del cierre."], reach=1.5)
k.examine("PanelSign", (-1.2, 0.0, 3.8), ["Una señal de servicio: «PANEL DE DESVÍO — ENERGIZADO DESDE EL TALLER»."], reach=1.3)
k.infected("Drowned1", (-2.0, 0.05, 0.4), yaw=1.0)
k.infected("Drowned2", (4.0, 0.05, -0.4), yaw=-2.0)
k.infected("Runner", (-5.0, 0.05, -0.8), yaw=0.6, kind="infected_fast")
k.infected("Scorched", (3.5, 0.05, 0.9), yaw=2.4, kind="infected_burnt")
hint(k, "LeoPit", (1.0, 0.0, 1.0),
     "Leo mira la reja y el panel de la pared.",
     "El eje oxidado completa la manivela.",
     "Combina manivela y eje; úsala en la reja (fusible B); con la luz puesta, abre el panel y acciona desvío y bloqueo.")
vertical.balcony(k, "ServiceWalk", -8.0, 2.4, -4.4, -2.9, y=2.2, rail_sides="SW", gap=None)
vertical.stairs(k, "ServiceStairs", 6.0, -3.65, "-x", width=1.2, rise=2.2)
k.pickup("WalkAmmo", (-6.0, 2.2, -3.6), "ammo_shells", 4)
cams(k, 3, 1, top=2.2)
finish(k, me, "workshop", 811, extra=16, avoid_rects=[(-8.2, 2.6, -4.6, -2.7), (2.2, 6.3, -4.3, -3.0)], fill=6)
