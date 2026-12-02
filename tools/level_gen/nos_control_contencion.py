import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Control de contención (10 x 8, techo 5,2): ala C. Armario con llave de celda (módulo y cinta), tablero de enclavamiento y tres palancas.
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
w, pos = S.next(); p = fix(k, w, pos, "ModuleCabinet", "MÓDULO DE ENCLAVAMIENTO", w=1.2, kind="cabinet")
k.container("ModuleCabinet", p, "nos_c2_modulo", item_ids=("nos_modulo_enclavamiento", "nos_cinta_codigo"), counts=(1, 1),
            key_item="nos_llave_celda", lock_id="nos_armario_control", reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "InterlockBoard", "TABLERO DE ENCLAVAMIENTO", w=2.0, h=1.2, y0=0.9, mat="metal")
fuse(k, "InterlockBoard", p, "nos_c4_enclavamiento_tablero", unlock_id="nos_enclavamiento_listo", prompt="INSTALAR PIEZAS", reach=1.4,
     missing="El tablero tiene dos ranuras vacías: MÓDULO y CINTA CALIBRADA. Faltan piezas.",
     solved="Las piezas encajan. Se encienden tres pilotos sobre las palancas.")
q = fix(k, *S.next(), "Pilots", "PILOTOS DE ENCLAVAMIENTO", w=2.6, h=1.6, mat="metal")
k.interact("InterlockSequence", "lever_sequence", (q[0], 0.0, q[2]), puzzle=k._puzzle_resource("nos_c4_secuencia_enclavamiento"), reach="1.6")
for nm, lid, dx in (("LeverLiberar", "liberar", -0.8), ("LeverAislar", "aislar", 0.0), ("LeverConfirmar", "confirmar", 0.8)):
    lever(k, nm, (q[0] + dx, 0.0, q[2]), "nos_c4_secuencia_enclavamiento", lid, unlock_id="nos_llave_contencion",
          required_flag="unlocked:nos_enclavamiento_listo", blocked="Los pilotos están apagados. Faltan piezas en el tablero de enclavamiento.",
          solved="Un golpe sordo recorre el edificio. En el andén, el precinto del vagón se suelta.")
w, pos = S.next(); p = fix(k, w, pos, "SafeDrawer", "CAJÓN DE SEGURIDAD")
k.container("SafeDrawer", p, "nos_c4_llave_paso", item_ids=("nos_llave_paso_contencion",), counts=(1,), required_flag="unlocked:nos_llave_contencion", reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", wall_pt(w, (p[0], 1.0, p[2]), 0.3))
k.examine("PazRadio", p, ["Paz (radio): El orden de la secuencia estaba en un diagrama, en el pasillo de transferencia. Yo no puedo llegar hasta allá."], reach=1.4)
k.prop("Extinguisher2", "Props", "extinguisher", (-5.9, 0.0, 3.7))
foe(k, "Operator", "infected_worker", "idle", 1); foe(k, "Runner", "infected_fast", "idle", 2)
hint(k, "LeoControl", (0.0, 0.0, 0.8), "Leo mira el panel y después la ranura vacía del módulo.", "Sin las piezas, no va a responder.",
     "Abre el armario con la llave de celda; instala módulo y cinta calibrada; acciona las palancas en orden.")
cams(k, 2, 1, top=2.4)
finish(k, me, "office", 922, extra=10, fill=0, windows=False, dir=D)
