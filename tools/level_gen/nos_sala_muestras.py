import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Sala de muestras (10 x 7, techo 5,0): ala A, llave de Investigación. Tablero de custodia (sello + tubo), muestra del Dr. Elías. Pasarela a 2,3 m.
k = new_room("NosMuestras", "Sala de muestras", 10.0, 7.0, 5.0, ambience="service_corridor", floor="tiles_wall", wall="tiles_wall", wainscot="metal")
me = "nos_sala_muestras"
link(k, me, "N", -3.0, "nos_laboratorio_humedo", prompt="VOLVER")
link(k, me, "W", -0.5, "nos_archivo", prompt="VOLVER", marker="ARCHIVO CLÍNICO")
sk = loft(k, 2.3, side="E", slab=2.6, name="Walk")
k.pickup("WalkShells", (k._loft[2], 2.3, -2.5), "ammo_shells", 4)
S = Slots(k, skip_n=sk)
w, pos = S.next(); p = fix(k, w, pos, "CustodyBoard", "SELLO + RECIPIENTE", w=1.6, mat="metal")
fuse(k, "CustodyBoard", p, "nos_a4_tablero_custodia", unlock_id="nos_llave_investigacion", prompt="DEPOSITAR MUESTRA",
     missing="Placa: «SELLO + RECIPIENTE». Falta el sello de custodia o el recipiente estéril.",
     solved="La muestra queda bajo custodia. El cajón de seguridad se libera.", reach=1.4)
w, pos = S.next(); p = fix(k, w, pos, "BioCabinet", "BIOSEGURIDAD")
k.container("BioCabinet", p, "nos_a4_muestra", item_ids=("nos_muestra_elias",), counts=(1,), required_flag="unlocked:nos_llave_investigacion", reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "SafeDrawer", "CAJÓN DE SEGURIDAD")
k.container("SafeDrawer", p, "nos_a4_llave_paso", item_ids=("nos_llave_paso_investigacion",), counts=(1,), required_flag="unlocked:nos_llave_investigacion", reach=1.3)
w, pos = S.next(); p = fix(k, w, pos, "CalibrationCabinet", "CALIBRACIÓN")
k.container("CalibrationCabinet", p, "nos_a_sushi", item_ids=("sushi",), counts=(1,), reach=1.3)
k.block("AutopsyTable", "Props", (0.0, 0.5, 0.4), (2.2, 1.0, 0.9), "metal")
k.examine("PazRadio", (-3.0, 0.0, 1.5), ["Paz (radio): Si el registro habla de una muestra, no la confundas con la del vagón. Son dos cosas distintas."], reach=1.4)
k.prop("Radio", "Props", "field_radio", (-3.0, 0.8, 2.4))
foe(k, "Sleeper", "infected_pale", "lying", 1); foe(k, "Orderly", "infected_worker", "idle", 2)
hint(k, "LeoSamples", (0.0, 0.0, 1.8), "Leo se sienta frente al tablero y toca con una pata el borde.", "Primero hay que dejarlo bien cerrado.",
     "Instala el sello de custodia y el tubo estéril en el tablero.")
cams(k, 2, 1, top=2.3)
finish(k, me, "storage", 904, extra=26, fill=6, dir=D)
