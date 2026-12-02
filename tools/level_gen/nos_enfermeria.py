import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Enfermería (12 x 9, techo 4,8): ala B. Casillero 03 (llave de la cámara frigorífica); balcón de almacenamiento a 2,0 m.
k = new_room("NosEnfermeria", "Enfermería", 12.0, 9.0, 4.8, ambience="service_corridor", floor="tiles_wall", wall="plaster_wall", wainscot="tiles_wall")
me = "nos_enfermeria"
link(k, me, "N", -4.0, "nos_atrio", prompt="VOLVER")
link(k, me, "E", 1.0, "nos_quirofano", prompt="SEGUIR", marker="QUIRÓFANO")
link(k, me, "S", 3.0, "nos_camara_fria", prompt="ENTRAR", marker="CÁMARA FRIGORÍFICA", key="nos_llave_frio", lock_id="nos_frio",
     locked_text="La puerta de la cámara frigorífica está cerrada con llave.")
sk = loft(k, 2.0, side="E", slab=2.6, name="Storage")
k.pickup("StorageAmmo", (k._loft[2], 2.0, -3.4), "ammo_9mm", 8)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "ColdLockers", "CÁMARA FRIGORÍFICA — CASILLERO 03", w=1.2, kind="locker")
k.container("ColdLocker", p, "nos_b1_casillero", item_ids=("nos_llave_frio",), counts=(1,), reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "CircuitPlan", "CIRCUITO DE FRÍO / 03", w=1.4, h=1.0, y0=0.9, mat="wood")
k.examine("CircuitPlanNote", p, ["Plano del circuito de frío: «Cámara frigorífica — casillero 03». El número está marcado con lápiz rojo.", "Un pictograma de copo de nieve señala el casillero."], reach=1.4)
w, pos = S.next(); p = fix(k, w, pos, "ReceptionDesk", "MOSTRADOR DE TRIAGE", w=1.2, h=1.0, kind="drawers")
k.container("ReceptionDesk", p, "nos_b_retroceso", item_ids=("ammo_shells",), counts=(6,), required_flag="unlocked:nos_llave_atencion", reach=1.3)
for i, x in enumerate((-3.0, 0.5)):
    k.block("Bed%d" % i, "Props", (x, 0.25, -0.5), (2.4, 0.5, 1.0), "metal")
    k.block("Mattress%d" % i, "Props", (x, 0.58, -0.5), (2.1, 0.16, 0.9), "canvas", solid=False)
foe(k, "Orderly", None, "idle", 1); foe(k, "Runner", "infected_fast", "idle", 2)
hint(k, "LeoClinic", (0.0, 0.0, 1.5), "Leo olfatea los casilleros y se detiene ante el pictograma de frío.", "Busca donde guardaban lo que debía mantenerse frío.",
     "Registra el casillero 03 para obtener la llave de la cámara frigorífica.")
cams(k, 2, 1, top=2.0)
finish(k, me, "infirmary", 911, extra=22, fill=0, windows=False, dir=D)
