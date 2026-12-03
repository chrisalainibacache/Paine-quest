import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
import math
# Cuarentena de Tomás (8 x 7, techo 3,8, en L): sala opcional del ala B. Tomás (7 años) tiene fiebre y no se transforma.
# Ayudarlo con el suero abre el atajo al hub y le da a Isabella la llave del armero de la garita (premio opcional: rifle de francotirador).
k = new_room("MaestranzaTomas", "Cuarentena de Tomás", 8.0, 7.0, 3.8, ambience="service_corridor", wall="plaster_wall", wainscot="tiles_wall")
me = "maestranza_cuarentena_tomas"
link(k, me, "W", 0.5, "maestranza_pasillo_cuarentena", prompt="VOLVER")
link(k, me, "S", -1.5, "patio_herramientas", prompt="ABRIR PESTILLO", lock_id="maestranza_atajo_tomas", one_way=True, origin=True, marker="PATIO DE HERRAMIENTAS")
vertical.block_corner(k, "Annex", 1.6, 4.0, 1.2, 3.5, h=3.8, mat="plaster_wall")
k.block("TomasBed", "Props", (1.5, 0.4, -1.9), (2.0, 0.8, 1.0), "metal")
k.block("TomasMattress", "Props", (1.5, 0.88, -1.9), (1.8, 0.16, 0.9), "canvas", solid=False)
k.block("Blanket", "Props", (1.9, 0.98, -1.9), (1.0, 0.08, 0.8), "olive", solid=False)
k.label("RoomSign", "Details", (-1.0, 2.6, -3.44), "OBSERVACIÓN", 22, (0.82, 0.88, 0.86))
fuse(k, "TomasCare", (1.5, 0.0, -0.8), "maestranza_b6_tomas", unlock_id="maestranza_tomas_ayudado", prompt="AYUDAR A TOMÁS",
     missing="Tomás tiembla de fiebre en la camilla. Necesita suero y aquí no hay.",
     solved="Le pones el suero. Tomás abre los ojos.\\nTomás respira mejor. «Gracias… Mi papá cuidaba la garita y me dejó su llave del armero. Toma. Hay un rifle con mira. No dejes que esas cosas se te acerquen.»\\nTomás: La gata se quedó conmigo toda la noche.")
k.container("TomasGift", (3.0, 0.0, -2.8), "maestranza_b8_tomas_premio", kind="drawers", face="+z", item_ids=("maestranza_llave_armero", "handroll"), counts=(1, 1),
            required_flag="unlocked:maestranza_tomas_ayudado", locked_text="Es la mesita de Tomás. Antes de revolver sus cosas, hay que ayudarlo.", reach=1.8)
k.infected("Resident", (0.0, 0.05, 0.3), yaw=0.6, state="corpse", kind="infected_worker")
hint(k, "LeoTomas", (0.5, 0.0, -0.2),
     "Leo se sienta junto a la camilla y no se mueve.",
     "Primero ayudémoslo. El niño guarda algo del guardia de la garita.",
     "Usa el suero con Tomás; después revisa su mesita para tomar la llave del armero.")
cams(k, 2, 1)
finish(k, me, "infirmary", 808, extra=4, avoid_rects=[(1.4, 4.1, 1.0, 3.6), (0.4, 2.7, -2.5, -1.3)], fill=0)
