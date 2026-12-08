import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Pasillo de cuarentena (22 x 5, techo 4,6): sala de combate. El control de cuarentena quedó desconectado (sin puzle).
# El vagón del Centro de Nos sigue sellado: solo se ve su costado y el precinto intacto. Pasarela técnica a 1,6 m al sur.
k = new_room("MaestranzaPasilloCuarentena", "Pasillo de cuarentena", 22.0, 5.0, 4.6, ambience="underpass", wall="concrete_wall", wainscot="paint_red")
me = "maestranza_pasillo_cuarentena"
link(k, me, "W", 0.0, "maestranza_vestuario", prompt="VOLVER")
link(k, me, "S", 7.5, "maestranza_enfermeria", prompt="SEGUIR", marker="ENFERMERÍA")
link(k, me, "E", -0.5, "maestranza_cuarentena_tomas", prompt="ABRIR", marker="REJILLA")
k.block("YellowRoute", "Details", (0.0, 0.015, 0.0), (20.0, 0.03, 0.8), "safety_yellow", solid=False)
k.block("NosWagonSide", "Props", (3.5, 1.7, -2.15), (7.0, 3.4, 0.5), "metal")           # costado del vagón sellado (nunca se ve el interior)
k.block("WagonBand", "Details", (3.5, 2.5, -1.88), (7.0, 0.25, 0.04), "paint_red", solid=False)
k.label("QuarantineSign", "Details", (3.5, 3.8, -2.3), "CUARENTENA — ACCESO RESTRINGIDO", 18, (0.94, 0.78, 0.46))
k.door("SealedNosWagon", (3.5, 0.0, -1.5), "", "", prompt="EXAMINAR",
       locked_text="El precinto del Centro de Nos está intacto. La orden prohíbe abrir este vagón.", reach=1.5, metal_door=True)
k.examine("Seal", (5.6, 0.0, -1.6), ["El precinto lleva el número de serie intacto.",
          "No hay golpes recientes ni daños en el sello. Nadie ha autorizado una inspección."], reach=1.3)
k.block("ClosureTable", "Props", (-2.6, 0.43, -2.1), (1.0, 0.86, 0.6), "wood")                  # las notas van sobre una mesa, no flotando
k.block("ReportTable", "Props", (8.4, 0.43, -2.1), (1.0, 0.86, 0.6), "wood")
k.note("ClosureOrder", (-2.6, 0.9, -2.0), "maestranza_closure_order", paper_scale=0.72)
k.note("SurveillanceReport", (8.4, 0.9, -2.0), "maestranza_surveillance_report", paper_scale=0.72)
qp = fix(k, "N", -4.0, "QuarantineControlPanel", "CONTROL DE CUARENTENA", w=1.2, h=1.9, kind="cabinet", mat="metal")
k.block("QuarantineTape", "Details", (-4.0, 1.2, -1.87), (1.1, 0.1, 0.02), "safety_yellow", solid=False)       # cinta amarilla sobre el control
k.examine("QuarantineControl", qp, ["El control de cuarentena está desconectado. Detrás del vidrio, alguien golpea despacio.",
          "La rejilla del fondo está abierta: ahí está la sala de observación."], reach=1.3)
k.container("SecurityCabinet", (6.6, 0.0, -2.1), "maestranza_b7_gabinete", kind="locker", item_ids=("ammo_rifle", "handroll"), counts=(15, 1), reach=1.3)
k.infected("Heavy", (-1.0, 0.05, 0.8), yaw=1.2, kind="infected_heavy")
k.infected("Patient1", (5.0, 0.05, 0.3), yaw=2.6)
k.infected("Patient2", (-6.0, 0.05, 1.0), yaw=0.2, state="lying", kind="infected_pale")
hint(k, "LeoSeal", (1.0, 0.0, 0.8),
     "Leo se aleja del vagón sellado y mira la rejilla del fondo.",
     "Detrás de la rejilla hay alguien vivo. Huele a niño.",
     "Cruza la rejilla del fondo: ahí está Tomás.")
vertical.balcony(k, "TechWalk", -9.0, -3.3, 1.1, 2.4, y=1.6, rail_sides="N", columns=True)
vertical.stairs(k, "TechStairs", -0.6, 1.75, "-x", width=1.1, rise=1.6)
k.pickup("TechAmmo", (-7.0, 1.6, 1.8), "ammo_shells", 4)
cams(k, 4, 1, top=1.6)
finish(k, me, "corridor", 807, extra=26, avoid_rects=[(-9.2, -0.4, 0.9, 2.6), (0.0, 7.2, -2.5, -1.2), (-3.3, -1.9, -2.5, -1.7), (7.7, 9.1, -2.5, -1.7)], windows=False)
