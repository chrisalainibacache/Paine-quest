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
k.block("SignalPanel", "SignalControls", (-1.1, 1.55, -3.65), (3.4, 1.9, 0.18), "metal")
for index, x in enumerate((-2.0, -1.1, -0.2)):
    k.block("LeverBase%d" % index, "SignalControls", (x, 0.85, -3.35), (0.5, 0.16, 0.5), "iron_green")
    k.block("LeverStem%d" % index, "SignalControls", (x, 1.2, -3.35), (0.08, 0.65, 0.08), "metal", solid=False)
    k.block("LeverHandle%d" % index, "SignalControls", (x, 1.55, -3.35), (0.28, 0.12, 0.12), "rust", solid=False)
    k.label("LeverLabel%d" % index, "SignalControls", (x, 2.1, -3.55),
            ["1 · LIBRE", "2 · DESVÍO", "3 · BLOQUEO"][index], 18, (0.8, 0.7, 0.5))
k.block("DiagramFrame", "SignalControls", (1.0, 1.75, -3.65), (1.8, 1.3, 0.12), "wood", solid=False)
# Consola, silla y teléfono de emergencia.
k.block("ConsoleTop", "Furniture", (-1.2, 0.85, -1.8), (3.2, 0.08, 0.85), "wood")
k.block("ConsoleFront", "Furniture", (-1.2, 0.48, -1.45), (3.0, 0.72, 0.12), "metal")
k.block("ConsoleSideL", "Furniture", (-2.65, 0.48, -1.8), (0.12, 0.72, 0.8), "metal")
k.block("ConsoleSideR", "Furniture", (0.25, 0.48, -1.8), (0.12, 0.72, 0.8), "metal")
k.block("PhoneBase", "Furniture", (1.9, 0.85, -1.8), (0.5, 0.08, 0.35), "metal", solid=False)
k.block("PhoneHandset", "Furniture", (1.9, 1.05, -1.8), (0.12, 0.28, 0.08), "rust", solid=False)
k.block("ChairSeat", "Furniture", (-1.2, 0.45, -0.4), (0.7, 0.08, 0.7), "wood")
k.block("ChairBack", "Furniture", (-1.2, 0.85, -0.75), (0.7, 0.8, 0.08), "wood", solid=False)
# Puertas hacia las tres conexiones.
k.door_frame("ToOffice", 0.0, 3.85, "x", width=1.1, wall_side=-1)
k.door_frame("ToTicket", -3.85, 0.0, "z", width=1.1, wall_side=1)
k.door_frame("ToSouth", 3.85, 1.0, "z", width=1.1, wall_side=-1)
k.door("door_cabina_oficina", (0.0, 0, 3.6), "res://levels/station/oficina_jefe.tscn", "from_signal_cabin", prompt="VOLVER")
k.door("door_cabina_boleteria", (-3.6, 0, 0.0), "res://levels/station/ticket_office.tscn", "from_signal_cabin")
k.door("door_cabina_sur", (3.6, 0, 1.0), "res://levels/station/south_platform.tscn", "from_signal_cabin")
k.spawn("from_office", (0.0, 0.05, 3.0), (0, -1))
k.spawn("from_ticket_office", (-3.0, 0.05, 0.0), (1, 0))
k.spawn("from_south_platform", (3.0, 0.05, 1.0), (-1, 0))
# Depósito de herramientas: sin candado (las palancas del panel están soldadas, son decorado).
k.container("SignalToolbox", (2.4, 0, 2.3), "station_signal_toolbox", kind="toolbox",
            item_ids=("ammo_9mm",), counts=(6,), reach=1.3)
# F4: el libro de turnos (mismo punto de antes) y un manual, sobre la consola.
k.note("ShiftLog", (-1.2, 0, -1.2), "signal_shift_book", paper_rot=(0, 0.4, 0), paper_offset=(0, 0.9, -0.6), reach=1.1, kind="ledger", paper_scale=1.2)
k.note("SignalManual", (-2.2, 0, -1.2), "signal_manual", paper_rot=(0, -0.3, 0), paper_offset=(0, 0.9, -0.6), reach=1.0, kind="book", paper_scale=1.2)
k.examine("Levers", (-1.1, 0, -2.9), ["Palancas soldadas. Nadie mueve esto desde los setenta.", "El panel lleva años muerto: el cable se pierde en la pared."], reach=1.3)
# Pasada oficial de detalle de oficina, evitando panel, puertas y caja de herramientas.
detail.dress(k, -3.7, 3.7, -3.7, 3.7, H, theme="office", seed=503,
             avoid=[(-1.1, -3.65, 1.5), (0.0, -3.2, 1.4), (2.4, 2.3, 1.0),
                    (0.0, 3.6, 0.9), (-3.6, 0.0, 0.9), (3.6, 1.0, 0.9)])
own_props = [
    ("ControlDesk", "office_desk", (-1.2, 0.0, -1.8)),
    ("Board", "notice_board", (2.8, 0.0, 2.6)), ("Shelf", "shelf_unit", (-3.0, 0.0, 2.6)),
    ("Radio", "field_radio", (1.8, 0.9, -1.8)),
    ("LampA", "hanging_lamp", (-1.8, 2.5, 0.0)), ("LampB", "hanging_lamp", (1.8, 2.5, 0.0)),
    ("Lantern", "wall_lantern", (-3.8, 2.2, 1.8)),
    ("PipeRack", "pipe_rack", (-3.8, 0.0, -2.6)), ("Extinguisher", "extinguisher", (3.5, 0.0, -2.6)),
]
for prop_name, scene_name, prop_pos in own_props:
    k.prop(prop_name, "Props", scene_name, prop_pos, scale=v3((0.48, 0.48, 0.48)))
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
k.story_beat('StoryPaz1', ["El teléfono vibra. Paz, 23:52.", "Paz: «¿Ya estás arriba del tren? En Alameda se cortó la luz.»", "Paz: «Hay militares en la puerta. No dejan salir a nadie.»", "Le escribo: «No hay ningún tren.» Una raya de señal. No sale.", "Leo: Va a llegar. Lo que importa siempre encuentra el camino."], requires_flag='found:pistol', once_flag='beat:paz_1')
with k.untracked():
    k.examine("TrackWindow", (3.3, 0, -0.6), ["Desde aquí se ve la vía, hacia el norte.", "Muy lejos, una linterna entre los durmientes. Va hacia Buin.", "La luz se detiene. Como si alguien se diera vuelta a mirar.", "Isabella: «¿Rosa?»"], reach=1.3)
k.save(REPO + "/levels/station/cabina_senales.tscn")
print("cabina_senales ok")
