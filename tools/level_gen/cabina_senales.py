import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail

k = Kit("SignalCabin", "Cabina de señales", ambience="office")
k.env((0.018, 0.016, 0.014), (0.32, 0.3, 0.26), 0.5, (0.05, 0.04, 0.03), 0.06)
H = 2.9
k.shell(-4.0, 4.0, -4.0, 4.0, H, floor="planks", wall="old_bricks_wall",
        ceiling="concrete_wall", wainscot="wood")
# Forma en L: cabina de mando al norte y brazo estrecho hacia el andén sur.
# Panel de señales con tres palancas soldadas (decorado) y diagrama enmarcado.
k.block("SignalPanel", "SignalControls", (-1.1, 1.6, -3.9), (3.4, 2.1, 0.18), "metal")
# Bastidor de las palancas: apoya en el piso y llega hasta el panel.
k.block("LeverFrame", "SignalControls", (-1.1, 0.385, -3.54), (3.0, 0.77, 0.86), "metal")
k.prop("TrackDiagram", "SignalControls", "track_diagram", (-1.1, 2.22, -3.81))
for index, x in enumerate((-2.0, -1.1, -0.2)):
    k.block("LeverBase%d" % index, "SignalControls", (x, 0.85, -3.35), (0.5, 0.16, 0.5), "iron_green")
    k.block("LeverStem%d" % index, "SignalControls", (x, 1.2, -3.35), (0.08, 0.65, 0.08), "metal", solid=False)
    k.block("LeverHandle%d" % index, "SignalControls", (x, 1.55, -3.35), (0.28, 0.12, 0.12), "rust", solid=False)
    k.label("LeverLabel%d" % index, "SignalControls", (x, 1.76, -3.8),
            ["1 · LIBRE", "2 · DESVÍO", "3 · BLOQUEO"][index], 18, (0.8, 0.7, 0.5))
# Consola, silla y teléfono de emergencia.
k.block("ConsoleTop", "Furniture", (-1.2, 0.85, -1.8), (3.2, 0.08, 0.85), "wood")
k.block("ConsoleFront", "Furniture", (-1.2, 0.405, -1.45), (3.0, 0.81, 0.12), "metal")
k.block("ConsoleSideL", "Furniture", (-2.65, 0.405, -1.8), (0.12, 0.81, 0.8), "metal")
k.block("ConsoleSideR", "Furniture", (0.25, 0.405, -1.8), (0.12, 0.81, 0.8), "metal")
k.prop("ConsolePhone", "Furniture", "desk_phone", (-0.35, 0.89, -1.75), rot=(0, 0.25, 0))
k.prop("ConsoleRadio", "Furniture", "field_radio", (0.12, 0.89, -1.9), rot=(0, 0.5, 0), scale=v3((0.6, 0.6, 0.6)))
k.prop("ConsoleChair", "Furniture", "office_chair", (-1.2, 0, -0.42), rot=(0, math.pi + 0.5, 0))
# Puertas hacia las tres conexiones.
k.door_frame("ToOffice", 0.0, 4.0, "x", width=1.1, wall_side=-1)
k.door_frame("ToTicket", -4.0, 0.0, "z", width=1.1, wall_side=1)
k.door_frame("ToSouth", 4.0, 1.0, "z", width=1.1, wall_side=-1)
k.door("door_cabina_oficina", (0.0, 0, 3.6), "res://levels/station/oficina_jefe.tscn", "from_signal_cabin", prompt="VOLVER")
k.door("door_cabina_boleteria", (-3.6, 0, 0.0), "res://levels/station/ticket_office.tscn", "from_signal_cabin")
k.door("door_cabina_sur", (3.6, 0, 1.0), "res://levels/station/south_platform.tscn", "from_signal_cabin")
k.spawn("from_office", (0.0, 0.05, 3.0), (0, -1))
k.spawn("from_ticket_office", (-3.0, 0.05, 0.0), (1, 0))
k.spawn("from_south_platform", (3.0, 0.05, 1.0), (-1, 0))
# Depósito de herramientas: sin candado (las palancas del panel están soldadas, son decorado). Va sobre el banco de trabajo.
k.furniture("toolbox", "SignalToolbox", (3.15, 0.935, 3.52), face="-z")   # al lado, no encima, de las herramientas del banco
k.container("SignalToolbox", (3.1, 0, 3.1), "station_signal_toolbox", item_ids=("ammo_9mm",), counts=(6,), reach=1.3)
# F4: el libro de turnos (mismo punto de antes) y un manual, sobre la consola.
k.note("ShiftLog", (-1.2, 0, -1.2), "signal_shift_book", paper_rot=(0, 0.4, 0), paper_offset=(0, 0.9, -0.6), reach=1.1, kind="ledger", paper_scale=1.2)
k.note("SignalManual", (-2.2, 0, -1.2), "signal_manual", paper_rot=(0, -0.3, 0), paper_offset=(0, 0.9, -0.6), reach=1.0, kind="book", paper_scale=1.2)
k.examine("Levers", (-1.1, 0, -2.9), ["Palancas soldadas. Nadie mueve esto desde los setenta.", "El panel lleva años muerto: el cable se pierde en la pared."], reach=1.3)
# Zócalo y luces de la pasada de detalle; los muebles van a mano para que la sala se lea como cabina de señales.
detail.dress(k, -4.0, 4.0, -4.0, 4.0, H, theme="office", seed=503, windows=False, furniture=False, extinguisher=False)
detail.wall_window(k, "TrackPane", 4.0, -0.7, "-x", width=1.7, y=1.75, height=1.1)   # la ventana del punto «TrackWindow»
k.prop("ReportDesk", "Props", "office_desk", (-1.95, 0, 3.58), rot=(0, math.pi, 0))
k.prop("ReportComputer", "Props", "crt_computer_signals", (-1.95, 0.77, 3.62), rot=(0, math.pi - 0.15, 0))
k.prop("Shelf", "Props", "shelf_unit", (-3.72, 0, 2.35), rot=(0, math.pi / 2, 0))
k.prop("Archive", "Props", "filing_cabinet", (-3.68, 0, 1.25), rot=(0, math.pi / 2, 0))
k.prop("ToolBench", "Props", "workbench", (2.6, 0, 3.58), rot=(0, math.pi, 0))
k.prop("Board", "Props", "notice_board", (2.5, 0.1, 3.96), rot=(0, math.pi, 0))
k.prop("Extinguisher", "Props", "extinguisher", (3.94, 0.1, 2.05), rot=(0, -math.pi / 2, 0))
k.prop("Lantern", "Props", "wall_lantern", (-4.0, 2.2, 1.25), rot=(0, math.pi / 2, 0))
k.prop("LampA", "Props", "hanging_lamp", (-2.4, H, 0.9))
k.prop("LampB", "Props", "hanging_lamp", (0.6, H, 1.6))
camera_specs = [
    ("Panel", (-1.2, 1.5, -2.8), (5.5, 3.0, 5.5), (2.0, 3.0, 2.5), (-1.1, 0.5, -3.3)),
    ("Console", (-1.5, 1.5, -1.0), (5.5, 3.0, 5.5), (2.5, 3.0, 1.8), (-1.0, 0.5, -1.8)),
    ("Ticket", (-3.0, 1.5, 0.0), (5.0, 3.0, 5.5), (0.0, 3.0, 3.8), (-3.4, 0.5, 0.0)),
    ("South", (3.0, 1.5, 1.2), (5.0, 3.0, 5.5), (-1.0, 3.0, 3.5), (3.4, 0.5, 1.0)),
]
for camera_name, zone_center, zone_size, camera_pos, camera_target in camera_specs:
    k.camera(camera_name, zone_center, zone_size, camera_pos, camera_target, fov=62)
k.light("SignalWarm", "Lights", (-3.0, 2.5, 2.5), (1.0, 0.72, 0.42), 0.9, 4.0)
k.light("SignalCool", "Lights", (3.0, 2.5, -2.5), (0.58, 0.72, 1.0), 0.75, 4.0, flicker=True)
k.light("SignalEmergency", "Lights", (0.0, 2.2, 0.0), (0.65, 0.08, 0.05), 0.5, 3.0, flicker=True)
k.story_beat('StoryPaz1', ["El teléfono vibra. Paz, 23:52.", "Paz: «¿Ya estás arriba del tren? En Alameda se cortó la luz.»", "Paz: «Hay militares en la puerta. No dejan salir a nadie.»", "Le escribo: «No hay ningún tren.» Una raya de señal. No sale.", "Leo: Va a llegar. Lo que importa siempre encuentra el camino."], requires_flag='found:pistol', once_flag='beat:paz_1', phone=True)
with k.untracked():
    k.examine("TrackWindow", (3.3, 0, -0.6), ["Desde aquí se ve la vía, hacia el norte.", "Muy lejos, una linterna entre los durmientes. Va hacia Buin.", "La luz se detiene. Como si alguien se diera vuelta a mirar.", "Isabella: «¿Rosa?»"], reach=1.3)
k.save(REPO + "/levels/station/cabina_senales.tscn")
print("cabina_senales ok")
