import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Enfermería (14 x 10, techo 4,6): ala B. Casillero marcado (llave del control), armario de medicina (suero) y plataforma de almacenamiento a 1,8 m.
k = new_room("MaestranzaEnfermeria", "Enfermería", 14.0, 10.0, 4.6, ambience="service_corridor", wall="plaster_wall", wainscot="tiles_wall")
me = "maestranza_enfermeria"
link(k, me, "N", -3.0, "patio_herramientas", prompt="VOLVER")
link(k, me, "E", 1.0, "maestranza_vestuario", prompt="SEGUIR", marker="VESTUARIO")
link(k, me, "S", 3.5, "maestranza_pasillo_cuarentena", prompt="SEGUIR", marker="PASILLO DE CUARENTENA")
for i, x in enumerate((-4.0, 1.5)):
    k.block("Bed%d" % i, "Props", (x, 0.25, -1.0), (2.5, 0.5, 1.0), "metal")
    k.block("Mattress%d" % i, "Props", (x, 0.58, -1.0), (2.2, 0.16, 0.9), "canvas", solid=False)
    k.block("Curtain%d" % i, "Props", (x + 1.4, 1.4, -1.0), (0.06, 1.2, 1.8), "canvas", solid=False)
k.block("Nightstand", "Props", (-1.2, 0.4, -1.0), (0.6, 0.8, 0.5), "metal")
k.note("PatientStatement", (-1.2, 0.85, -1.0), "maestranza_patient_statement", paper_scale=0.68)
k.label("ClinicSign", "Details", (-5.0, 3.0, -4.9), "ENFERMERÍA", 28, (0.82, 0.88, 0.86))
k.block("MedicineCabinet", "Props", (-6.3, 1.1, 3.2), (0.7, 2.2, 1.4), "metal")
k.container("MedCabinet", (-5.4, 0.0, 3.2), "maestranza_b2_armario", item_ids=("maestranza_suero",), counts=(1,), reach=1.3)
k.note("NursingLog", (-5.4, 1.0, 1.9), "maestranza_nursing_log", paper_scale=0.68)
k.block("LockerMarked", "Props", (-2.0, 1.1, 4.5), (1.2, 2.2, 0.6), "iron_green")
k.label("LockerMarkedLabel", "Details", (-2.0, 1.9, 4.18), "07", 18, (0.9, 0.82, 0.62), rot=(0, math.pi, 0))
k.container("MarkedLocker", (-2.0, 0.0, 3.8), "maestranza_b1_casillero", item_ids=("maestranza_llave_cuarentena",), counts=(1,), reach=1.3)
k.block("DeskTable", "Props", (1.0, 0.5, 3.6), (2.4, 1.0, 0.9), "wood")
k.note("TomasFile", (0.4, 1.04, 3.6), "maestranza_tomas_file", paper_scale=0.7)
k.note("PazTape2", (1.6, 1.04, 3.6), "maestranza_paz_tape_2", paper_scale=0.65)
k.pickup("MedicalFood", (-6.2, 0.0, -3.6), "sushi")
k.pickup("PlatformAmmo", (5.4, 1.8, -3.9), "ammo_9mm", 8)
k.infected("Patient", (3.5, 0.05, 1.5), yaw=-1.1, state="lying", kind="infected_pale")
k.infected("Orderly", (-0.5, 0.05, 1.2), yaw=2.0)
k.infected("Body", (-4.2, 0.05, 0.4), yaw=0.3, state="corpse", kind="infected_worker")
hint(k, "LeoClinic", (0.0, 0.0, 2.2),
     "Leo olfatea un casillero marcado y la puerta del armario.",
     "Dos muebles guardan lo útil: llaves y medicina.",
     "Registra el casillero marcado (llave del control) y el armario (suero).")
vertical.balcony(k, "Storage", 3.0, 6.9, -4.9, -3.0, y=1.8, rail_sides="SW", gap=("W", -4.5, -3.4))
vertical.stairs(k, "StorageStairs", -0.1, -3.95, "+x", width=1.1, rise=1.8)
cams(k, 2, 1, top=1.8)
finish(k, me, "infirmary", 805, extra=24, avoid_rects=[(2.8, 7.1, -5.1, -2.8), (-0.4, 3.2, -4.6, -3.3)])
