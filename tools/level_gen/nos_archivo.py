import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Archivo clínico (8 x 6, techo 4,0, en L): ala A. Ficha 04/11, cerradura de código 1708 y el cajón de custodia con el registro del asiento 15.
k = new_room("NosArchivo", "Archivo clínico", 8.0, 6.0, 4.0, ambience="office", wall="plaster_wall", wainscot="wood")
me = "nos_archivo"
link(k, me, "S", -2.0, "nos_laboratorio_humedo", prompt="VOLVER")
link(k, me, "E", 0.5, "nos_sala_muestras", prompt="ENTRAR", marker="SALA DE MUESTRAS", key="nos_llave_archivo", lock_id="nos_archivo",
     locked_text="La puerta del archivo está cerrada con llave.")
vertical.block_corner(k, "Stacks", -4.0, -1.6, -3.0, -0.6, h=4.0, mat="bricks_wall")
k.prop("Clock", "Props", "wall_clock", (1.5, 2.2, -2.94))
S = Slots(k)
w, pos = S.next(); p = fix(k, w, pos, "TransferCabinet", "CLASIFICADOR DE TRASLADOS")
k.note("Transfer", (p[0], 1.05, p[2]), "nos_ficha_fecha_2", paper_scale=0.65, reach=1.3)
k.interact("DrawerLock", "code_lock", (2.2, 0.0, -1.8), puzzle=k._puzzle_resource("nos_a2_codigo_fechas"), unlock_id='"nos_archivo_cajon"',
           solved_text='"El pestillo se retrae. El cajón de custodia está abierto."', failed_text='"La cerradura emite un tono grave."', reach="1.4")
k.label("DrawerLockLabel", "Details", (2.2, 1.4, -2.5), "CAJÓN DE CUSTODIA · DÍA Y MES DE INGRESO", 14, (0.88, 0.84, 0.66))
k.container("CustodyDrawer", (3.2, 0.0, -1.2), "nos_a2_cajon_custodia", kind="drawers", item_ids=("nos_sello_custodia",), counts=(1,), required_flag="unlocked:nos_archivo_cajon", reach=1.3)
k.note("Seat15", (3.2, 1.05, -2.0), "nos_asiento15_registro", paper_scale=0.7, required_flag="unlocked:nos_archivo_cajon",
       locked_text="El cajón de custodia está cerrado con código.")
foe(k, "Reader", None, "feeding", 1)
hint(k, "LeoArchive", (0.0, 0.0, 0.5), "Leo se encarama al carro de fichas y mira el cajón inferior.", "Una fecha no es lo mismo que la otra.",
     "Ingresa 1708: día y mes de la ficha de ingreso 17/08.")
cams(k, 2, 1)
finish(k, me, "office", 903, extra=40, fill=10, dir=D)
