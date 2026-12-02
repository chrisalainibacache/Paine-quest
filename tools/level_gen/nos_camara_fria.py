import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Cámara frigorífica (8 x 6, techo 4,4, en L): ala B. Fusible térmico (armario con llave), tablero de cierre clínico (tarjeta + fusible), llave de paso y arma opcional.
k = new_room("NosCamaraFria", "Cámara frigorífica", 8.0, 6.0, 4.4, ambience="underpass", floor="tiles_wall", wall="tiles_wall", wainscot="metal")
me = "nos_camara_fria"
link(k, me, "N", -2.0, "nos_enfermeria", prompt="VOLVER")
link(k, me, "E", -1.2, "nos_quirofano", prompt="SEGUIR", marker="QUIRÓFANO")
link(k, me, "W", 0.5, "nos_mortuorio", prompt="SEGUIR", marker="MORTUORIO")
vertical.block_corner(k, "Compressors", 1.4, 4.0, 0.6, 3.0, h=4.4, mat="metal")
S = Slots(k)
w, pos = S.next(); p = fix(k, w, pos, "ThermalCabinet", "CONTROL TÉRMICO — 10 A", kind="cabinet")
k.container("ThermalCabinet", p, "nos_b3_fusible", item_ids=("nos_fusible_frio",), counts=(1,), key_item="nos_llave_frio", lock_id="nos_armario_frio", reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "ClinicBoard", "TARJETA + FUSIBLE", w=1.6, h=1.2, y0=0.9, mat="metal")
fuse(k, "ClinicBoard", p, "nos_b4_tablero_cierre_clinico", unlock_id="nos_llave_atencion", prompt="CERRAR CIRCUITO",
     missing="Placa: “TARJETA + FUSIBLE”. Faltan piezas en las dos ranuras.",
     solved="El circuito clínico queda cerrado. Se libera la llave de paso.", reach=1.4)
w, pos = S.next(); p = fix(k, w, pos, "SafeDrawer", "CAJÓN DE SEGURIDAD", h=1.0, kind="drawers")
k.container("SafeDrawer", p, "nos_b4_llave_paso", item_ids=("nos_llave_paso_atencion",), counts=(1,), required_flag="unlocked:nos_llave_atencion", reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "IsolatedCabinet", "DECOMISO — EJÉRCITO DE CHILE", h=2.0, kind="cabinet")
k.container("IsolatedCabinet", p, "nos_b_arma", item_ids=("bazooka", "ammo_rockets"), counts=(1, 2), reach=1.3)
k.examine("IsolatedLabel", wall_pt(w, p, 1.0, 0.7), ["Una etiqueta: “Material requisado en el control de Buin. No abrir sin orden”."], reach=1.1)
k.prop("Cable", "Props", "cable_drum", (3.1, 0.0, -2.4))
foe(k, "Burnt", "infected_burnt", "idle", 1); foe(k, "HeavyDown", "infected_heavy", "lying", 2)
hint(k, "LeoCold", (-1.0, 0.0, 0.0), "Leo mira el cajón del tablero de servicio.", "El tablero pide dos piezas, no tres.",
     "La tarjeta está en el cajón del tablero de servicio del quirófano; el fusible, en el armario térmico.")
cams(k, 2, 1, top=1.0)
finish(k, me, "storage", 914, extra=6, fill=0, windows=False, dir=D)
