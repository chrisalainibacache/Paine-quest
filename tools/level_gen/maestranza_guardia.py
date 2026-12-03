import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import math
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
# Puesto de guardia (10 x 7, techo 4,2): ala A. Tablero de llaves (llave de la oficina), pizarra de recepción (4:10 + 17 min), radio de Paz,
# ARMERO (opcional: lo abre la llave que lleva Tomás) y plataforma de observación a 1,5 m.
k = new_room("MaestranzaGuardia", "Puesto de guardia", 10.0, 7.0, 4.2, ambience="office", wall="plaster_wall", wainscot="olive")
link(k, "maestranza_guardia", "W", 0.5, "maestranza_acceso", prompt="VOLVER")
link(k, "maestranza_guardia", "E", 1.2, "patio_herramientas", prompt="SEGUIR", marker="PATIO DE HERRAMIENTAS")
link(k, "maestranza_guardia", "S", -2.0, "maestranza_oficina", prompt="ENTRAR", marker="ADMINISTRACIÓN", key="maestranza_llave_oficina", lock_id="maestranza_puerta_oficina",
     locked_text="La puerta de Administración está cerrada con llave. La de la oficina debe colgar del tablero de llaves de esta garita.")
k.prop("Desk", "Props", "office_desk", (-3.6, 0.0, -2.4), rot=(0.0, 0.2, 0.0))
k.prop("Radio", "Props", "field_radio", (-3.6, 0.8, -2.4))
k.block("MapBoard", "Details", (-1.4, 1.8, -3.44), (3.0, 1.8, 0.1), "wood", solid=False)
# Tablero de llaves: panel de madera con ganchos y llaves colgadas (se ve como lo que es).
k.block("KeyRack", "Details", (-1.4, 1.5, -3.4), (1.1, 0.6, 0.05), "planks", solid=False)
for i in range(5):
    k.block("RackKey%d" % i, "Details", (-1.8 + i * 0.2, 1.45, -3.36), (0.05, 0.16, 0.02), "metal", solid=False)
k.container("KeyBoard", (-1.4, 0.0, -3.1), "maestranza_a1_llaves", item_ids=("maestranza_llave_oficina",), counts=(1,), reach=1.3)
k.label("KeyBoardLabel", "Details", (-1.4, 1.1, -3.34), "LLAVES", 18, (0.85, 0.78, 0.6))
k.examine("DeliveryLog", (-2.6, 0.0, -3.1), ["Registro de entrega de llaves: «Administración (oficina) — tablero de guardia, gancho 2». El armero no figura: esa llave la lleva el guardia de turno.",
          "Debajo, a lápiz: «El control de la oficina pide la HORA DE LLEGADA del tren. Está en la pizarra de recepción.»"], reach=1.4)
# Pizarra de recepción: la hora de salida del tren desde Buin (4:10) y el trayecto (17 min) dan el código 0427 de la oficina.
rb = fix(k, "N", 2.5, "ReceptionBoard", "RECEPCIÓN", w=1.6, h=1.2, mat="wood")
k.examine("ReceptionBoardLook", rb, ["RECEPCIÓN DE CARGA. Tren especial desde Buin: salió 4:10. Trayecto hasta la maestranza: 17 min. Al llegar, anotar la HORA DE LLEGADA en el control de la oficina. — Turno noche."], reach=1.4)
k.note("RadioTranscript", (-4.4, 0.9, -2.4), "maestranza_radio_transcript", paper_scale=0.72)
fuse(k, "RadioInstall", (-3.6, 0.0, -1.5), "maestranza_a5_radio", unlock_id="maestranza_radio", prompt="INSTALAR BATERÍA",
     missing="La radio tiene una etiqueta: 12 V. Le falta la batería.",
     solved="La batería encaja. La radio cobra vida y se oye una grabación guardada.", reach=1.3)
k.note("PazTape1", (-3.0, 0.9, -2.9), "maestranza_paz_tape_1", paper_scale=0.65, required_flag="unlocked:maestranza_radio",
       locked_text="La radio no tiene energía: no hay nada que escuchar.")
# Gabinete de la radio (pegado al muro sur, a la vista) y ARMERO opcional: la llave del armero la tiene Tomás (cuarentena).
p = fix(k, "S", 0.6, "RadioCabinet", "RADIO", kind="cabinet", mat="metal")
k.container("RadioCabinet", p, "maestranza_a5_gabinete", item_ids=("maestranza_bateria_radio", "handroll", "ammo_9mm"), counts=(1, 1, 10),
            key_item="maestranza_llave_oficina", lock_id="maestranza_gabinete_garita", reach=1.3)
p = fix(k, "S", 3.2, "GuardArmory", "ARMERO", w=1.0, kind="locker", mat="metal")
k.container("GuardArmory", p, "maestranza_a7_armero", item_ids=("sniper_rifle", "ammo_rifle"), counts=(1, 15),
            key_item="maestranza_llave_armero", lock_id="maestranza_armero", reach=1.3)
k.pickup("ShotgunAmmo", (3.8, 0.0, 1.6), "ammo_shells", 4)
k.infected("Guard", (0.8, 0.05, 1.5), yaw=-1.0, kind="infected_worker")
k.infected("Sleeper", (-1.0, 0.05, -0.6), yaw=0.4, state="lying", kind="infected_pale")
hint(k, "LeoGuard", (-0.6, 0.0, -1.2),
     "Leo se sienta frente al tablero de llaves.",
     "Las llaves cuelgan donde se anotan las entregas.",
     "Registra el tablero de llaves de la garita para obtener la llave de la oficina.")
k.leo_hint("LeoArmory", (3.2, 0.0, 1.6), ["Leo: Un armero con candado. Los guardias guardaban algo grande ahí.", "Leo: La llave no está en el tablero. La tenía el guardia de turno, y ya no está.",
          "Leo: Creo que la tiene el niño de la cuarentena. Si lo ayudas, quizás te la dé."], hide_if="unlocked:maestranza_armero")
vertical.balcony(k, "Lookout", 2.0, 4.9, -3.4, -1.6, y=1.5, rail_sides="SW", gap=("W", -2.9, -1.9))
vertical.stairs(k, "LookoutStairs", 0.0, -2.4, "+x", width=1.0, rise=1.5)
cams(k, 2, 1, top=1.5)
finish(k, "maestranza_guardia", "guard", 802, extra=10, avoid_rects=[(1.8, 5.1, -3.6, -1.4), (-0.4, 2.4, -3.0, -1.8)], fill=0)
