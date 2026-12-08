import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Control de contención (13 x 9, techo 5,2): ala C. Armario de módulos (abierto) con la LLAVE DEL PREAISLAMIENTO, la única del capítulo.
# Entrepiso a 2,4 m. Pestillo del atajo hacia el pasillo técnico.
k = new_room("NosControl", "Control de contención", 13.0, 9.0, 5.2, ambience="office", wall="concrete_wall", wainscot="iron_green")
me = "nos_control_contencion"
link(k, me, "W", 0.5, "nos_celdas", prompt="VOLVER")
link(k, me, "E", 2.0, "nos_transferencia", prompt="SEGUIR", marker="PASILLO DE TRANSFERENCIA")
link(k, me, "S", -2.0, "nos_anden_vagon", prompt="SEGUIR", marker="ANDÉN DEL VAGÓN")
link(k, me, "S", 3.0, "nos_pasillo_tecnico", prompt="LIBERAR PESTILLO", lock_id="nos_atajo_control", one_way=True, origin=True, marker="PASILLO TÉCNICO")
sk = loft(k, 2.4, side="E", slab=2.6, name="Supervision")
k.pickup("SupervisionShells", (k._loft[2], 2.4, -3.0), "ammo_shells", 4)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "ModuleCabinet", "ARMARIO DE MÓDULOS · LLAVE C — CONTENCIÓN", w=1.2, kind="cabinet")
k.container("ModuleCabinet", p, "nos_c2_armario_modulos", item_ids=("nos_llave_preaislamiento", "ammo_rifle"), counts=(1, 10), reach=1.3)
# La consola de enclavamiento (horneada en el fondo) ya no tiene palancas activas: el precinto del vagón quedó suelto.
w, pos = S.next(); q = fix(k, w, pos, "LeverConsole", "ENCLAVAMIENTO · VAGÓN DE TRASLADO", w=3.2, h=1.1, mat="metal")
k.examine("InterlockSequence", (q[0], 0.0, q[2]), ["La consola de enclavamiento del vagón. Las palancas están bajas y el panel, muerto.",
          "El precinto del vagón ya se soltó: el andén queda al sur."], reach=1.6)
for nm, lid, lat, col in (("LeverLiberar", "liberar", -0.7, "paint_red"), ("LeverAislar", "aislar", 0.0, "safety_yellow"), ("LeverConfirmar", "confirmar", 0.7, "iron_green")):
    b = wall_pt(w, (q[0], 1.1, q[2]), 0.3, lat)
    k.block(nm + "Base", "Props", (b[0], 1.15, b[2]), (0.3, 0.1, 0.3), "soot", solid=False)
    k.block(nm + "Stalk", "Props", (b[0], 1.5, b[2]), (0.07, 0.6, 0.07), "metal", solid=False)
    k.block(nm + "Knob", "Props", (b[0], 1.86, b[2]), (0.16, 0.16, 0.16), col, solid=False)
    k.reserve(wall_pt(w, (q[0], 0.0, q[2]), 1.0, lat))   # aquí estaba la palanca
k.reserve(wall_pt(w, (q[0], 1.14, q[2]), 0.3, 1.3))       # y aquí el protocolo
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", wall_pt(w, (p[0], 1.0, p[2]), 0.3))
k.examine("PazRadio", p, ["Paz (radio): En el andén quedó el vagón de la escolta. El precinto está suelto: lo que traían adentro es para ti."], reach=1.4)
k.prop("Extinguisher2", "Props", "extinguisher", (-5.9, 0.0, 3.7))
foe(k, "Operator", "infected_worker", "idle", 1); foe(k, "Runner", "infected_fast", "idle", 2)
k.leo_hint("LeoControl", (0.0, 0.0, 0.8), ["Leo mira el armario de módulos.", "Leo: Ahí guardaban la llave del preaislamiento.",
    "Leo: Registra el armario de módulos y vuelve al atrio: la puerta está al norte."], hide_if="puzzle:nos_c2_armario_modulos:container_searched")
cams(k, 2, 1, top=2.4)
finish(k, me, "office", 922, extra=10, fill=0, windows=False, dir=D)
