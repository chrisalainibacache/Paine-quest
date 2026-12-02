import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Mortuorio (11 x 7, techo 4,8): ala B. La lista de los guardados. Atajo al atrio (se abre desde aquí). Pasarela superior a 2,2 m.
k = new_room("NosMortuorio", "Mortuorio", 11.0, 7.0, 4.8, ambience="underpass", floor="tiles_wall", wall="tiles_wall", wainscot="metal")
me = "nos_mortuorio"
link(k, me, "W", 0.5, "nos_quirofano", prompt="VOLVER")
link(k, me, "S", 3.0, "nos_camara_fria", prompt="ENTRAR", marker="CÁMARA FRIGORÍFICA", key="nos_llave_frio", lock_id="nos_frio",
     locked_text="La puerta de la cámara frigorífica está cerrada con llave.")
link(k, me, "N", -3.0, "nos_atrio", prompt="ABRIR BARRA", lock_id="nos_atajo_mortuorio", one_way=True, origin=True, marker="ATRIO")
sk = loft(k, 2.2, side="E", slab=2.6, name="Upper")
k.pickup("UpperAmmo", (k._loft[2], 2.2, -2.5), "ammo_rifle", 8)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "RegistryDrawer", "REGISTRO CLÍNICO", w=1.2, h=1.0, kind="drawers")
k.note("GuardedList", wall_pt(w, (p[0], 1.04, p[2]), 0.35), "nos_lista_guardados", paper_scale=0.7, required_flag="unlocked:nos_llave_atencion",
       locked_text="El cajón del registro clínico no cede. El circuito clínico sigue sin cerrar.")
w, pos = S.next(); p = fix(k, w, pos, "TempPanel", "PANEL DE TEMPERATURA", w=1.4, h=1.2, y0=0.9, mat="metal")
k.examine("TempPanelNote", p, ["Todas las gavetas marcan la misma temperatura. Tres están vacías y sin etiqueta.", "Una cuarta lleva escrita a mano la palabra «guardada»."], reach=1.4)
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", wall_pt(w, (p[0], 1.0, p[2]), 0.3))
k.examine("PazRadio", p, ["Paz (radio): Vi la lista. No me gusta esa palabra: guardados. No parece una forma de decir que están muertos."], reach=1.4)
for i, x in enumerate((-1.0, 0.8, 2.6)):
    k.block("Drawers%d" % i, "Props", (x, 0.6, 0.2), (1.4, 1.2, 0.9), "metal")
foe(k, "Resting", "infected_pale", "lying", 1); foe(k, "Feeding", None, "feeding", 2)
hint(k, "LeoMorgue", (0.0, 0.0, 1.5), "Leo se queda inmóvil ante el cajón de registros y maúlla bajo.", "Hay nombres que siguen esperando.",
     "Después de cerrar el circuito clínico, registra el cajón del mortuorio y lee la lista.")
cams(k, 2, 1, top=2.2)
finish(k, me, "infirmary", 913, extra=24, fill=0, windows=False, dir=D)
