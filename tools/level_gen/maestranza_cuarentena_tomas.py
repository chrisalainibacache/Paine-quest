import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Cuarentena de Tomás (8 x 7, techo 3,8, en L): sala opcional del ala B. Tomás (7 años) tiene fiebre y no se transforma.
# Hablar con él (opcional) marca «maestranza_tomas_ayudado»: Paz lo sabrá en el jefe final. Su mesita guarda una curación y balas.
k = new_room("MaestranzaTomas", "Cuarentena de Tomás", 8.0, 7.0, 3.8, ambience="service_corridor", wall="plaster_wall", wainscot="tiles_wall")
me = "maestranza_cuarentena_tomas"
link(k, me, "W", 0.5, "maestranza_pasillo_cuarentena", prompt="VOLVER")
link(k, me, "S", -1.5, "patio_herramientas", prompt="ABRIR PESTILLO", lock_id="maestranza_atajo_tomas", one_way=True, origin=True, marker="PATIO DE HERRAMIENTAS")
vertical.block_corner(k, "Annex", 1.6, 4.0, 1.2, 3.5, h=3.8, mat="plaster_wall")
k.block("TomasBed", "Props", (1.5, 0.4, -1.9), (2.0, 0.8, 1.0), "metal")
k.block("TomasMattress", "Props", (1.5, 0.88, -1.9), (1.8, 0.16, 0.9), "canvas", solid=False)
k.block("Blanket", "Props", (1.9, 0.98, -1.9), (1.0, 0.08, 0.8), "olive", solid=False)
k.label("RoomSign", "Details", (-1.0, 2.6, -3.44), "OBSERVACIÓN", 22, (0.82, 0.88, 0.86))
k.interact("TomasCare", "voice_door", (1.5, 0.0, -0.8), reach="1.3", sets_flag='"unlocked:maestranza_tomas_ayudado"', prompt='"HABLAR CON TOMÁS"',
    lines="PackedStringArray(%s)" % ", ".join('"%s"' % l for l in [
        "Tomás tiembla de fiebre en la camilla, pero abre los ojos.",
        "Tomás: ¿Eres amiga de la doctora Paz? Ella me cuidó toda la noche.",
        "Tomás: En mi mesita hay cosas de mi papá. Llévatelas. No dejes que esas cosas se te acerquen.",
        "Tomás: La gata se quedó conmigo. Dile a Paz que estoy bien."]),
    repeat_lines='PackedStringArray("Tomás: Dile a Paz que estoy bien.")')
k.container("TomasGift", (3.0, 0.0, -2.8), "maestranza_b8_tomas_premio", kind="drawers", face="+z", item_ids=("handroll", "ammo_grenades"), counts=(1, 4), reach=1.8)
k.infected("Resident", (0.0, 0.05, 0.3), yaw=0.6, state="corpse", kind="infected_worker")
hint(k, "LeoTomas", (0.5, 0.0, -0.2),
     "Leo se sienta junto a la camilla y no se mueve.",
     "Háblale. Está asustado, pero vivo.",
     "Habla con Tomás y revisa su mesita; después abre el pestillo del atajo al patio.")
cams(k, 2, 1)
finish(k, me, "infirmary", 808, extra=4, avoid_rects=[(1.4, 4.1, 1.0, 3.6), (0.4, 2.7, -2.5, -1.3)], fill=0)
