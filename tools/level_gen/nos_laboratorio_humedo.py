import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Laboratorio húmedo (13 x 8, techo 5,2): ala A. Tablero de llaves, ficha 17/08, armario de tubos estériles. Plataforma técnica a 2,4 m.
k = new_room("NosLab", "Laboratorio húmedo", 13.0, 8.0, 5.2, ambience="service_corridor", floor="tiles_wall", wall="tiles_wall", wainscot="paint_red")
me = "nos_laboratorio_humedo"
link(k, me, "E", 0.5, "nos_atrio", prompt="VOLVER")
link(k, me, "N", -3.0, "nos_archivo", prompt="ENTRAR", marker="ARCHIVO CLÍNICO", key="nos_llave_archivo", lock_id="nos_archivo",
     locked_text="La puerta del archivo clínico está cerrada con llave.")
link(k, me, "S", 3.0, "nos_sala_muestras", prompt="ENTRAR", marker="SALA DE MUESTRAS")
sk = loft(k, 2.4, side="E", slab=3.0, name="Platform")
k.pickup("PlatformAmmo", (k._loft[2], 2.4, -2.9), "ammo_9mm", 8)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "KeyBoard", "TABLERO DE LLAVES — ARCHIVO CLÍNICO", w=1.6, h=1.0, y0=0.7)
k.container("KeyBoard", p, "nos_a1_tablero_llaves", item_ids=("nos_llave_archivo",), counts=(1,), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "TubeCabinet", "TUBOS ESTÉRILES", kind="cabinet")
k.container("TubeCabinet", p, "nos_a3_armario", item_ids=("nos_tubo_esteril",), counts=(1,), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "ReagentCabinet", "REACTIVOS", kind="cabinet")
k.container("ReagentCabinet", p, "nos_a_reactivos", item_ids=("ammo_9mm", "handroll"), counts=(10, 1), required_flag="unlocked:nos_llave_investigacion", reach=1.3)
for nm, doc, off in (("IntakeTray", "nos_ficha_fecha_1", -0.6), ("ProtocolSheet", "nos_protocolo_bioseguridad", 0.6)):
    k.block(nm + "Table", "Props", (off * 2.2 - 1.0, 0.5, 0.2), (0.9, 1.0, 0.8), "metal")
    k.note(nm, (off * 2.2 - 1.0, 1.04, 0.2), doc, paper_scale=0.65)
k.block("ShiftBoard", "Props", (-3.8, 0.5, 2.6), (0.9, 1.0, 0.8), "metal")
k.note("ShiftNotes", (-3.8, 1.04, 2.6), "nos_notas_turno", paper_scale=0.65)
k.block("Bench", "Props", (1.2, 0.5, -1.4), (2.6, 1.0, 0.9), "metal")
foe(k, "Technician", "infected_worker", "idle", 1); foe(k, "Resting", "infected_pale", "lying", 2)
hint(k, "LeoLab", (0.0, 0.0, 0.0), "Leo olfatea la bandeja y luego el armario de tubos.", "Lo que se guarda necesita un recipiente.",
     "Registra la bandeja para leer la ficha 17/08 y abre el armario de tubos estériles.")
cams(k, 2, 1, top=2.4)
finish(k, me, "storage", 902, extra=22, fill=0, windows=False, dir=D)
