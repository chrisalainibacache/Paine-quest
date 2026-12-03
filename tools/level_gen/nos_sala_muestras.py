import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Sala de muestras (10 x 7, techo 5,0): ala A, sala de paso opcional: taquilla del personal (comida), radio de Paz y munición. Pasarela a 2,3 m.
k = new_room("NosMuestras", "Sala de muestras", 10.0, 7.0, 5.0, ambience="service_corridor", floor="tiles_wall", wall="tiles_wall", wainscot="metal")
me = "nos_sala_muestras"
link(k, me, "N", -3.0, "nos_laboratorio_humedo", prompt="VOLVER")
link(k, me, "W", -0.5, "nos_archivo", prompt="VOLVER", marker="ARCHIVO CLÍNICO")
sk = loft(k, 2.3, side="E", slab=2.6, name="Walk")
k.pickup("WalkShells", (k._loft[2], 2.3, -2.5), "ammo_shells", 4)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "CalibrationCabinet", "TAQUILLA DEL PERSONAL", kind="locker")
k.container("CalibrationCabinet", p, "nos_a_sushi", item_ids=("sushi",), counts=(1,), reach=1.3)
k.block("AutopsyTable", "Props", (0.0, 0.5, 0.4), (2.2, 1.0, 0.9), "metal")
w, pos = S.next(); p = fix(k, w, pos, "RadioShelf", "RADIO", w=1.2, h=1.0, mat="wood")
k.prop("Radio", "Props", "field_radio", wall_pt(w, (p[0], 1.0, p[2]), 0.3))
k.examine("PazRadio", p, ["Paz (radio): La llave de paso de Investigación está en el archivo, en el cajón de custodia. Tiene cerradura de código: busca las fechas de ingreso."], reach=1.4)
foe(k, "Sleeper", "infected_pale", "lying", 1); foe(k, "Orderly", "infected_worker", "idle", 2)
hint(k, "LeoSamples", (0.0, 0.0, 1.8), "Leo se sienta frente a la taquilla del personal.", "Aquí no hay nada que te frene.",
     "Revisa la taquilla del personal y sigue al archivo clínico.")
cams(k, 2, 1, top=2.3)
finish(k, me, "storage", 904, extra=26, fill=0, windows=False, dir=D)
