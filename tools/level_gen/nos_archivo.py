import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Archivo clínico (8 x 6, techo 4,0, en L): ala A. Fichas 17/08 y 04/11 sobre archivadores, cerradura de código 1708 y el cajón de custodia
# con la LLAVE DE PASO A y el registro del asiento 15.
k = new_room("NosArchivo", "Archivo clínico", 8.0, 6.0, 4.0, ambience="office", wall="plaster_wall", wainscot="wood")
me = "nos_archivo"
link(k, me, "S", -2.0, "nos_laboratorio_humedo", prompt="VOLVER")
link(k, me, "E", 0.5, "nos_sala_muestras", prompt="ENTRAR", marker="SALA DE MUESTRAS")
vertical.block_corner(k, "Stacks", -4.0, -1.6, -3.0, -0.6, h=4.0, mat="bricks_wall")
S = Slots(k)
S.list = [s for s in S.list if s != ("N", -2.7) and s[0] != "W"]       # el muro NO está ocupado por las estanterías
w, pos = S.next(); p = fix(k, w, pos, "TransferCabinet", "CLASIFICADOR DE TRASLADOS", h=1.0, kind="drawers")
k.note("Transfer", wall_pt(w, (p[0], 1.04, p[2]), 0.35), "nos_ficha_fecha_2", paper_scale=0.65, reach=1.3)
w, pos = ("N", -0.8); p = fix(k, w, pos, "IntakeCabinet", "FICHAS DE INGRESO", h=1.0, kind="drawers")
k.note("Intake", wall_pt(w, (p[0], 1.04, p[2]), 0.35), "nos_ficha_fecha_1", paper_scale=0.65, reach=1.3)
# Cajón de custodia (archivador grande) con teclado numérico en el frente: el código 1708 es el día y mes de ingreso.
w, pos = ("N", 1.1); p = fix(k, w, pos, "CustodyCabinet", "CAJÓN DE CUSTODIA · DÍA Y MES DE INGRESO", w=1.2, h=1.1, kind="drawers")
kp = wall_pt(w, (p[0], 0.85, p[2]), 0.62, -0.45)
k.block("DrawerKeypad", "Details", kp, (0.22, 0.3, 0.06), "soot", solid=False)
k.interact("DrawerLock", "code_lock", wall_pt(w, (p[0], 0.0, p[2]), 1.0, -0.45), puzzle=k._puzzle_resource("nos_a2_codigo_fechas"), unlock_id='"nos_archivo_cajon"',
           solved_text='"El pestillo se retrae. El cajón de custodia está abierto."', failed_text='"La cerradura emite un tono grave."', reach="1.4")
k.container("CustodyDrawer", wall_pt(w, (p[0], 0.0, p[2]), 1.0, 0.4), "nos_a2_cajon_custodia", item_ids=("nos_llave_paso_investigacion",), counts=(1,),
            required_flag="unlocked:nos_archivo_cajon", locked_text="El cajón de custodia tiene cerradura numérica.", reach=1.3)
k.note("Seat15", wall_pt(w, (p[0], 1.14, p[2]), 0.35, 0.3), "nos_asiento15_registro", paper_scale=0.7, required_flag="unlocked:nos_archivo_cajon",
       locked_text="El cajón de custodia está cerrado con código.")
foe(k, "Reader", None, "feeding", 1)
hint(k, "LeoArchive", (0.0, 0.0, 0.5), "Leo se encarama al carro de fichas y mira el cajón de custodia.", "Una fecha no es lo mismo que la otra.",
     "Ingresa 1708: día y mes de la ficha de ingreso 17/08. Adentro está la llave de paso A.")
cams(k, 2, 1)
finish(k, me, "office", 903, extra=8, fill=0, windows=False, dir=D)
