import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math
from mz import *
# Puesto de guardia (10 x 7, techo 4,2): ala A. Tablero de llaves (llave de la oficina), radio de Paz y plataforma de observación a 1,5 m.
k = new_room("MaestranzaGuardia", "Puesto de guardia", 10.0, 7.0, 4.2, ambience="office", wall="plaster_wall", wainscot="olive")
link(k, "maestranza_guardia", "W", 0.5, "maestranza_acceso", prompt="VOLVER")
link(k, "maestranza_guardia", "E", 1.2, "patio_herramientas", prompt="SEGUIR", marker="PATIO DE HERRAMIENTAS")
link(k, "maestranza_guardia", "S", -2.0, "maestranza_oficina", prompt="ENTRAR", marker="ADMINISTRACIÓN")
k.prop("Desk", "Props", "office_desk", (-3.6, 0.0, -2.4), rot=(0.0, 0.2, 0.0))
k.prop("Radio", "Props", "field_radio", (-3.6, 0.8, -2.4))
k.prop("Bench", "Props", "bench", (3.0, 0.0, 2.6), rot=(0.0, 3.14, 0.0))
k.block("MapBoard", "Details", (-1.4, 1.8, -3.44), (3.0, 1.8, 0.1), "wood", solid=False)
k.container("KeyBoard", (-1.4, 0.0, -3.1), "maestranza_a1_llaves", item_ids=("maestranza_llave_oficina",), counts=(1,), reach=1.3)
k.label("KeyBoardLabel", "Details", (-1.4, 1.3, -3.4), "LLAVES", 18, (0.85, 0.78, 0.6))
k.examine("DeliveryLog", (-2.6, 0.0, -3.1), ["Registro de entrega de llaves: «Oficina — llave de ARCHIVADOR — tablero de guardia, gancho 2».",
          "Debajo, a lápiz: «Cierre administrativo: el control pide la hora en que llegó el convoy sanitario. Sello y firma al final.»"], reach=1.4)
# Pizarra de recepción: da el trayecto (17 min) que se suma a la salida del tren desde Buin (4:10) para el código 0427.
rb = fix(k, "N", 2.5, "ReceptionBoard", "RECEPCIÓN", w=1.6, h=1.2, mat="wood")
k.examine("ReceptionBoardLook", rb, ["Pizarra de recepción: «CONVOY SANITARIO DESDE BUIN — trayecto 17 min — 23 trasladados».",
          "La hora de llegada está borrada con el codo."], reach=1.4)
k.note("RadioTranscript", (-4.4, 0.9, -2.4), "maestranza_radio_transcript", paper_scale=0.72)
fuse(k, "RadioInstall", (-3.6, 0.0, -1.5), "maestranza_a5_radio", unlock_id="maestranza_radio", prompt="INSTALAR BATERÍA",
     missing="La radio tiene una etiqueta: 12 V. Le falta la batería.",
     solved="La batería encaja. La radio cobra vida y se oye una grabación guardada.", reach=1.3)
k.note("PazTape1", (-3.0, 0.9, -2.9), "maestranza_paz_tape_1", paper_scale=0.65, required_flag="unlocked:maestranza_radio",
       locked_text="La radio no tiene energía: no hay nada que escuchar.")
k.container("RadioCabinet", (4.4, 0.0, -2.2), "maestranza_a5_gabinete", kind="cabinet", mat="metal", item_ids=("maestranza_bateria_radio",), counts=(1,),
            key_item="maestranza_llave_oficina", lock_id="maestranza_gabinete_garita", reach=1.3)
k.container("SupplyCabinet", (4.4, 0.0, 0.2), "maestranza_a6_armario", item_ids=("handroll", "ammo_9mm"), counts=(1, 10),
            key_item="maestranza_llave_oficina", lock_id="maestranza_gabinete_garita", kind="cabinet", mat="metal", reach=1.3)
k.pickup("GuardSniperRifle", (3.0, 0.72, 2.6), "sniper_rifle", rot=(0, 0.5, 0), sets_flag="found:sniper_rifle")
k.pickup("ShotgunAmmo", (3.8, 0.0, 1.6), "ammo_shells", 4)
k.infected("Guard", (0.8, 0.05, 1.5), yaw=-1.0, kind="infected_worker")
k.infected("Sleeper", (-1.0, 0.05, -0.6), yaw=0.4, state="lying", kind="infected_pale")
hint(k, "LeoGuard", (-0.6, 0.0, -1.2),
     "Leo se sienta frente al tablero de llaves.",
     "Las llaves cuelgan donde se anotan las entregas.",
     "Registra el tablero de llaves de la garita para obtener la llave de la oficina.")
vertical.balcony(k, "Lookout", 2.0, 4.9, -3.4, -1.6, y=1.5, rail_sides="SW", gap=("W", -2.9, -1.9))
vertical.stairs(k, "LookoutStairs", 0.0, -2.4, "+x", width=1.0, rise=1.5)
cams(k, 2, 1, top=1.5)
finish(k, "maestranza_guardia", "guard", 802, extra=10, avoid_rects=[(1.8, 5.1, -3.6, -1.4), (-0.4, 2.4, -3.0, -1.8)], fill=0)
