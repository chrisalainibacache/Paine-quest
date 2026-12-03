import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
import math
# Puesto sanitario (14 x 10, techo 4,8): sala segura. Reencuentro con Paz (se abre con dos sellos). Balcón de almacenamiento a 1,8 m.
k = new_room("MaestranzaPuestoSanitario", "Puesto sanitario", 14.0, 10.0, 4.8, ambience="military", wall="plaster_wall", wainscot="tiles_wall")
me = "maestranza_puesto_sanitario"
link(k, me, "N", -5.5, "patio_herramientas", prompt="VOLVER")
k.prop("MedicalDesk", "Props", "typewriter_desk", (-3.2, 0.0, -2.0), rot=(0.0, 0.2, 0.0))
k.prop("Radio", "Props", "field_radio", (-3.2, 0.8, -2.0))
k.block("Bed", "Props", (-3.0, 0.42, 2.8), (2.6, 0.84, 1.1), "metal")
k.block("Mattress", "Props", (-3.0, 0.92, 2.8), (2.3, 0.16, 0.9), "canvas", solid=False)
k.label("SafeSign", "Details", (-1.5, 3.0, -4.9), "PUESTO SANITARIO", 28, (0.76, 0.9, 0.82))
k.note("PazTape3", (-3.9, 0.9, -2.0), "maestranza_paz_tape_3", paper_scale=0.65)
# Guardado (sala segura): máquina de escribir sobre el escritorio médico y baúl de almacenamiento.
k.interact("Typewriter", "typewriter", (-2.85, 0.8, -2.0), reach="1.4")
k.storage_chest("StorageChest", (2.0, 0.45, -1.0))
k.interact("PazMeeting", "voice_door", (0.0, 0.0, 0.8), reach="1.6", sets_flag='"talked:paz"', prompt='"HABLAR CON PAZ"',
    lines="PackedStringArray(%s)" % ", ".join('"%s"' % l for l in [
        "Paz: Isabella...", "Isabella: Paz.", "Paz: Pensé que no iba a volver a verte.", "Isabella: Yo también pensé que no llegaría hasta aquí.",
        "(Paz se acerca y las dos se abrazan.)", "Paz: Estás aquí... estás viva.", "Isabella: No estaba sola.", "(Leo se acerca a Paz y maúlla.)",
        "Paz: Tenías la gata. Siempre la tenías.", "Isabella: No me dejó sola ni un momento.", "(Paz se separa suavemente y le entrega una credencial.)",
        "Paz: Toma. Quiero que la tengas.", "(Isabella recibe la credencial del Centro de Nos. Paz no explica qué significa.)", "(Leo vuelve a maullar. Paz la acaricia.)"]),
    repeat_lines="PackedStringArray(%s)" % ", ".join('"%s"' % l for l in [
        "Paz: Descansa un momento. Cuando tengas los tres sellos, el portón del patio de maniobras se abrirá. Yo te espero aquí."]))
k.block("SupplyTable", "Props", (3.0, 0.48, 1.2), (1.0, 0.96, 0.7), "wood")
k.pickup("MedicalSupplies", (3.0, 1.0, 1.2), "handroll")
k.pickup("SafeAmmo", (4.8, 0.0, 3.4), "ammo_9mm", 12)
hint(k, "LeoPaz", (0.0, 0.0, 2.6),
     "Leo se echa junto a la camilla.",
     "Aquí podemos respirar un momento.",
     "Habla con Paz para recibir la credencial; vuelve al hub cuando tengas el tercer sello.")
vertical.balcony(k, "Storage", 3.0, 6.9, -4.9, -3.2, y=1.8, rail_sides="SW", gap=("W", -4.5, -3.5))
vertical.stairs(k, "StorageStairs", 0.0, -4.0, "+x", width=1.0, rise=1.8)
k.pickup("StorageShells", (5.5, 1.8, -4.0), "ammo_shells", 4)
cams(k, 2, 1, top=1.8)
finish(k, me, "infirmary", 812, extra=6, avoid_rects=[(2.8, 7.1, -5.1, -3.0), (-0.3, 3.2, -4.6, -3.4), (2.3, 3.7, 0.7, 1.7)])
