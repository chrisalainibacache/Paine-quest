import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
k = Kit("TicketOffice", "Boletería", ambience="office")
k.env((0.02, 0.02, 0.025), (0.34, 0.32, 0.3), 0.5, (0.04, 0.035, 0.03), 0.05)
H = 2.9
k.shell(-4.0, 4.0, -3.5, 3.5, H, floor="planks", wall="plaster_wall", ceiling="concrete_wall", wainscot="wood")
# Planta en U: el mostrador divide la entrada y la caja fuerte queda en un rincón.
# Mesón de atención con las ventanillas (muro sur, mirando a la sala de espera).
k.block("Counter", "Office", (-0.93, 0.5, 2.96), (3.94, 1.0, 1.02), "wood")
k.block("CounterTop", "Office", (-0.93, 1.02, 2.93), (4.04, 0.05, 1.1), "planks", solid=False)
for i, x in enumerate((-2.2, 0.0)):
    k.mesh("Window%d" % i, "Office", (1.2, 0.85, 0.02), k.s.res(M("window_glow"), "Material"), (x, 1.6, 3.48))
    for j in range(5):
        k.block("Bar%d_%d" % (i, j), "Office", (x - 0.5 + j * 0.25, 1.6, 3.43), (0.03, 0.85, 0.03), "metal", solid=False)
    k.block("WindowHead%d" % i, "Office", (x, 2.07, 3.45), (1.4, 0.09, 0.1), "wood", solid=False)
    k.block("WindowSill%d" % i, "Office", (x, 1.13, 3.45), (1.4, 0.09, 0.1), "wood", solid=False)
# Puesto de Rosa: silla, computador de venta, impresora de boletos y teléfono sobre el mesón.
k.prop("CounterChair", "Office", "office_chair", (-0.8, 0, 2.02), rot=(0, 0.45, 0))
k.prop("CounterComputer", "Office", "crt_computer", (-0.35, 1.045, 3.05), rot=(0, math.pi + 0.3, 0))
k.prop("CounterPrinter", "Office", "ticket_printer", (-1.35, 1.045, 3.12), rot=(0, math.pi, 0))
k.prop("CounterPhone", "Office", "desk_phone", (0.6, 1.045, 2.8), rot=(0, math.pi - 0.3, 0))
# Estantes con rollos de boletos y una caja fuerte (muro norte).
for i, y in enumerate((0.45, 1.15, 1.85)):
    k.block("Shelf%d" % i, "Office", (-0.6, y, -3.29), (2.6, 0.05, 0.4), "wood")
    for j in range(5):
        k.block("Tickets%d_%d" % (i, j), "Office", (-1.6 + j * 0.5, y + 0.12, -3.29), (0.25, 0.2, 0.25), "planks", solid=False)
for i, x in enumerate((-1.9, 0.7)):
    k.block("Upright%d" % i, "Office", (x, 1.1, -3.29), (0.06, 2.2, 0.4), "wood")
k.block("Safe", "Office", (2.8, 0.45, -3.17), (0.7, 0.9, 0.6), "metal")
# Escritorio del guardia (muro oeste) con la pistola y las balas.
k.block("DeskTop", "Office", (-3.43, 0.74, -0.15), (1.06, 0.05, 2.0), "wood")
for i, z in enumerate((-1.05, 0.75)):
    k.block("DeskLeg%d" % i, "Office", (-3.45, 0.36, z), (0.94, 0.72, 0.06), "wood")
k.block("DeskBack", "Office", (-3.9, 0.45, -0.15), (0.04, 0.5, 1.74), "wood", solid=False)
k.prop("DeskComputer", "Office", "crt_computer", (-3.66, 0.765, -0.3), rot=(0, math.pi / 2 - 0.12, 0))
k.mesh("LampShade", "Office", (0.18, 0.1, 0.18), k.emissive((0.3, 0.6, 0.35), 0.4), (-3.72, 1.05, 0.62))
k.block("LampArm", "Office", (-3.72, 0.9, 0.62), (0.03, 0.3, 0.03), "metal", solid=False)
k.light("DeskLight", "Lights", (-3.2, 1.25, 0.35), (1.0, 0.85, 0.6), 1.1, 4.0)
k.light("CeilingBulb", "Lights", (0.6, 2.6, 0.0), (1.0, 0.75, 0.5), 0.7, 5.0, flicker=True)
k.prop("Stain0", "Props", "stain", (0.4, 0.012, -0.4), rot=(0, 2.3, 0), scale=v3((1.1, 1, 1.1)))
# Puertas: a la sala de espera (sur) y al pasillo de servicio (este).
k.door_frame("ToWaiting", 1.7, 3.5, "x", width=1.0, wall_side=-1)
k.door_frame("ToCorridor", 4.0, -0.6, "z", width=1.0, wall_side=-1)
k.label("CorridorSign", "Office", (3.95, 1.75, -0.6), "JEFATURA", 26, (0.8, 0.75, 0.6), rot=(0, -math.pi / 2, 0))
k.door("DoorToWaitingRoom", (1.7, 0, 3.1), "res://levels/station/waiting_room.tscn", "from_ticket_office", prompt="VOLVER")
k.door("DoorToCorridor", (3.6, 0, -0.6), "res://levels/station/oficina_jefe.tscn", "from_ticket_office", marker="JEFATURA")
k.door("door_boleteria_cabina", (-3.6, 0, -2.2), "res://levels/station/cabina_senales.tscn", "from_ticket_office")
# «¿Quién está contigo?»: con la pistola en la mano entra la llamada de Paz. Reemplaza al primer mensaje (StoryPaz1, en el pasillo).
k.live_cue("SceneBoleteria", "boleteria", requires=("found:pistol",), forbid=("beat:paz_1",), sets=("beat:paz_1",), delay=0.8)
k.pickup("GuardPistol", (-3.25, 0.78, -0.3), "pistol", rot=(0, 0.5, 0), sets_flag="found:pistol")
k.pickup("GuardAmmo", (-3.2, 0.77, -0.65), "ammo_9mm", 12, rot=(0, 0.5, 0))
k.pickup("Ammo", (-3.25, 0.77, -0.05), "ammo_9mm", 15, rot=(0, 1.2, 0))
# El fusil de don Héctor ya no está aquí: quedó en la banca del pasillo, y sus balas en el casillero (service_corridor.py, código 0712).
k.note("Log", (-1.3, 1.05, 2.55), "ticket_log", paper_rot=(0, 0.2, 0), kind="ledger", paper_scale=0.9)
# Caja fuerte (frente en z=-2.87, espalda al muro): quedó abierta (sin puzle). Encima, el papel de Rosa: la pista del casillero de don Héctor (código 0712).
k.container("SafeContents", (2.55, 0, -3.0), "station_safe",
            item_ids=("ammo_9mm", "handroll"), counts=(15, 1), reach=1.2, focus_penalty=0.6)
k.note("SignalDiagram", (2.8, 0.93, -3.15), "station_safe_note", paper_rot=(0, 0.3, 0), reach=1.2, focus_penalty=0.6, kind="sticky", paper_scale=1.6)
k.leo_hint("LeoSafe", (2.2, 0, -1.6), [
    "Leo: Rosa dejó un papel sobre la caja fuerte. Es para Raúl.",
    "Leo: Rosa le dejó la clave a Raúl. Es una hora.",
    "Leo: La hora del reloj de la sala de espera. Está en el libro."
], hide_if="puzzle:station_locker_code:code_solved")
k.examine("Windows", (-0.8, 0, 2.2), ["Por la ventanilla se ve la sala de espera.", "Rosa vendía boletos aquí. Veía llegar a todo el pueblo."], reach=1.0)
# Calcomanías.
k.decal("SmearDesk", "blood_smear", (-3.985, 1.5, 0.95), (1.0, 0.5), "+x", rot=-0.2)
k.decal("Footprints", "blood_footprints", (2.2, 0.018, 1.0), (1.6, 0.8), "up", rot=1.57)
# Cámaras.
k.camera("West", (-1.1, 1.4, 0.0), (2.8, 2.8, 4.0), (2.2, 2.6, 1.7), (-1.9, 0.5, -0.7), fov=64)
k.camera("East", (1.4, 1.4, 0.0), (2.2, 2.8, 4.0), (-2.2, 2.6, -1.6), (1.8, 0.4, 1.0), fov=64)
k.spawn("from_waiting_room", (1.7, 0.05, 2.5), (0, -1))
k.spawn("from_corridor", (3.0, 0.05, -0.6), (-1, 0))
k.spawn("from_office", (3.0, 0.05, -0.6), (-1, 0))
k.spawn("from_signal_cabin", (-2.9, 0.05, -2.2), (1, 0))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoGuardDesk', (-1.5, 0, -0.65), ['Leo: El escritorio del guardia. Ahí quedó su pistola.', 'Leo: Esa pistola era de don Héctor. A él ya no le sirve.', 'Leo: Recoge la pistola y las balas del escritorio del guardia.'], hide_if='found:pistol')
k.leo_hint('LeoCorridor', (1.6, 0, -0.6), ['Leo: Esta puerta dice JEFATURA.', 'Leo: Detrás de JEFATURA respira alguien. Despacio.', 'Leo: JEFATURA da a la oficina. La bodega está al fondo del pasillo.'], show_if='found:pistol', hide_item='gate_key')
# Zócalo y luces de la pasada de detalle; los muebles van a mano para que la sala se lea como boletería.
detail.dress(k, -4.0, 4.0, -3.5, 3.5, H, theme="office", seed=507, windows=False, furniture=False, extinguisher=False)
detail.wall_window(k, "NightWindow", 1.75, -3.5, "+z", width=1.0)
k.prop("Archive", "Props", "filing_cabinet", (1.4, 0, -3.18))
k.prop("Calendar", "Props", "wall_calendar", (3.0, 1.75, -3.5))
k.prop("Avisos", "Props", "notice_board", (3.96, 0.1, -2.2), rot=(0, -math.pi / 2, 0))
k.prop("Extinguisher", "Props", "extinguisher", (3.94, 0.1, 0.55), rot=(0, -math.pi / 2, 0))
k.prop("TravelPoster", "Props", "travel_poster", (-3.97, 1.85, 2.15), rot=(0, math.pi / 2, 0))
k.door_frame("FrameCabin", -4.0, -2.2, "z", width=1.1, wall_side=1, panel="metal", group="Interactables")
k.save(REPO + "/levels/station/ticket_office.tscn")
print("ticket office ok")
