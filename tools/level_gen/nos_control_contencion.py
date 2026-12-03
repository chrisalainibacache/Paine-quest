import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Control de contención (13 x 9, techo 5,2): ala C. Armario de módulos (llave de celda) con la LLAVE DE PASO C y, opcional, consola de tres palancas (precinto del vagón).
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
k.container("ModuleCabinet", p, "nos_c2_armario_modulos", item_ids=("nos_llave_paso_contencion",), counts=(1,),
            key_item="nos_llave_celda", lock_id="nos_armario_control", reach=1.3)
# OPCIONAL: consola con las tres palancas (aislar → liberar → confirmar) y el protocolo pegado al lado. Suelta el precinto del vagón.
w, pos = S.next(); q = fix(k, w, pos, "LeverConsole", "ENCLAVAMIENTO · VAGÓN DE TRASLADO", w=3.2, h=1.1, mat="metal")
k.interact("InterlockSequence", "lever_sequence", (q[0], 0.0, q[2]), puzzle=k._puzzle_resource("nos_c4_secuencia_enclavamiento"), reach="1.6")
for nm, lid, lat, col in (("LeverLiberar", "liberar", -0.7, "paint_red"), ("LeverAislar", "aislar", 0.0, "safety_yellow"), ("LeverConfirmar", "confirmar", 0.7, "iron_green")):
    b = wall_pt(w, (q[0], 1.1, q[2]), 0.3, lat)
    k.block(nm + "Base", "Props", (b[0], 1.15, b[2]), (0.3, 0.1, 0.3), "soot", solid=False)
    k.block(nm + "Stalk", "Props", (b[0], 1.5, b[2]), (0.07, 0.6, 0.07), "metal", solid=False)
    k.block(nm + "Knob", "Props", (b[0], 1.86, b[2]), (0.16, 0.16, 0.16), col, solid=False)
    lever(k, nm, wall_pt(w, (q[0], 0.0, q[2]), 1.0, lat), "nos_c4_secuencia_enclavamiento", lid, unlock_id="nos_precinto_vagon",
          solved="Un golpe sordo recorre el edificio. En el andén, el precinto del vagón se suelta.")
d = wall_pt(w, (q[0], 1.14, q[2]), 0.3, 1.3)
k.note("InterlockDiagram", d, "nos_diagrama_transferencia", paper_scale=0.65, reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", wall_pt(w, (p[0], 1.0, p[2]), 0.3))
k.examine("PazRadio", p, ["Paz (radio): Esas palancas no son del panel: sueltan el precinto del vagón de la escolta. El procedimiento está pegado en la consola, junto a ellas."], reach=1.4)
k.prop("Extinguisher2", "Props", "extinguisher", (-5.9, 0.0, 3.7))
foe(k, "Operator", "infected_worker", "idle", 1); foe(k, "Runner", "infected_fast", "idle", 2)
k.leo_hint("LeoControl", (0.0, 0.0, 0.8), ["Leo mira el armario de módulos.", "Leo: Cada jefe de ala guardaba su llave de paso en su propio armario.",
    "Leo: Abre el armario de módulos con la llave de celda: adentro está la llave de paso C."], hide_if="puzzle:nos_c2_armario_modulos:container_searched")
k.leo_hint("LeoInterlock", (0.0, 0.0, 0.8), ["Leo se queda mirando las palancas.", "Leo: Esas palancas no son para el panel, Isabella. Son para el vagón de afuera.",
    "Leo: El papel de la pared dice el orden. Y dice \"material de escolta\".", "Leo: Aislar, liberar, confirmar. Después anda al vagón."],
    show_if="puzzle:nos_c2_armario_modulos:container_searched", hide_if="unlocked:nos_precinto_vagon")
cams(k, 2, 1, top=2.4)
finish(k, me, "office", 922, extra=10, fill=0, windows=False, dir=D)
