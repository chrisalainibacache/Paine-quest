import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail

k = Kit("MachineRoom", "Sala de máquinas", ambience="service_corridor")
k.env((0.012, 0.014, 0.016), (0.26, 0.29, 0.33), 0.42, (0.035, 0.045, 0.06), 0.07)
H = 3.1
k.shell(-4.5, 4.5, -4.0, 4.0, H, floor="concrete_floor", wall="concrete_wall",
        ceiling="concrete_wall", wainscot="tiles_wall", walls={"E": "old_bricks_wall"})
# Planta en U: dos brazos técnicos y un tablero central protegido.
# Tablero de señales, transformadores y canaletas.
k.block("PowerBoard", "Electrical", (0.0, 1.5, -3.91), (2.4, 2.2, 0.18), "metal")
for index, x in enumerate((-0.85, 0.0, 0.85)):
    k.block("FuseSlot%d" % index, "Electrical", (x, 1.6, -3.78), (0.42, 0.62, 0.08), "rust", solid=False)
    k.block("FuseLabel%d" % index, "Electrical", (x, 2.05, -3.80), (0.38, 0.08, 0.04), "wood", solid=False)
k.block("MainSwitch", "Electrical", (1.65, 1.3, -3.90), (0.42, 0.85, 0.16), "iron_green")
k.block("Transformer", "Electrical", (-2.8, 0.9, -2.4), (1.0, 1.8, 1.0), "rust")
k.block("TransformerTop", "Electrical", (-2.8, 1.85, -2.4), (1.1, 0.08, 1.1), "metal", solid=False)
# Canaleta de cables: sale del tablero y baja al transformador, pegada al muro.
k.block("CableTrayWall", "Electrical", (-2.0, 2.35, -3.95), (1.7, 0.1, 0.1), "metal", solid=False)
k.block("CableTrayDrop", "Electrical", (-2.8, 2.12, -3.95), (0.1, 0.46, 0.1), "metal", solid=False)
k.block("CableTrayOut", "Electrical", (-2.8, 1.93, -3.4), (0.1, 0.1, 1.1), "metal", solid=False)
k.decal("TransformerHand", "blood_handprint", (-2.295, 1.25, -2.2), 0.3, "+x", rot=0.3)   # la mano que nombra el texto
# Dos rejillas de ventilación en el muro sur, sobre los estantes.
for index, x in enumerate((-2.6, 2.6)):
    k.block("VentFrame%d" % index, "Architecture", (x, 2.55, 3.98), (0.8, 0.5, 0.04), "rust", solid=False)
    for slat in range(4):
        k.block("VentSlat%d_%d" % (index, slat), "Architecture", (x, 2.37 + slat * 0.12, 3.95), (0.68, 0.05, 0.04), "metal", solid=False)
# Puertas de la ala de máquinas.
k.door_frame("ToOffice", 0.0, 4.0, "x", width=1.1, wall_side=-1, sign="OFICINA")
k.door_frame("ToSouth", 4.5, 1.0, "z", width=1.1, wall_side=-1, sign="ANDÉN SUR")
k.door_frame("ToCorridor", -4.5, -0.1, "z", width=1.1, wall_side=1, panel="metal", sign="SERVICIO")
k.door("door_maquinas_oficina", (0.0, 0, 3.6), "res://levels/station/oficina_jefe.tscn", "from_machine_room", prompt="VOLVER")
k.door("door_maquinas_sur", (4.1, 0, 1.0), "res://levels/station/south_platform.tscn", "from_machine_room")
k.door("door_maquinas_pasillo", (-4.1, 0, -0.1), "res://levels/station/service_corridor.tscn", "from_machine_room",
       lock_id="station_atajo_maquinas", one_way=True, one_way_origin=True)
k.spawn("from_office", (0.0, 0.05, 3.0), (0, -1))
k.spawn("from_south_platform", (3.95, 0.05, 1.0), (-1, 0))
k.spawn("from_service_corridor", (-3.95, 0.05, -0.1), (1, 0))
# El tablero de señales está quemado: solo se examina (sin puzle).
k.examine("FuseBoard", (0.0, 0, -3.25), ["El tablero de señales. Fusibles negros, derretidos.", "Isabella: «Ya nadie va a mandar trenes. Ni a recogernos.»"], reach=1.5)
k.examine("Transformer", (-2.0, 0, -2.4), ["Un transformador. La carcasa está tibia.", "Alguien se apoyó aquí hace poco. Hay una mano de sangre."])
k.container("MachineCache", (-2.8, 0, -1.6), "station_machine_cache", kind="toolbox", face="+z",
            item_ids=("ammo_9mm", "ammo_rifle"), counts=(10, 15), reach=1.3)
# Muebles de taller, a tamaño real, de espaldas al muro y mirando a la sala.
detail.dress(k, -4.5, 4.5, -4.0, 4.0, H, theme="workshop", seed=502, windows=False, furniture=False, extinguisher=False, dado=False)
detail.against(k, "Workbench", "Props", "workbench", "-z", -3.2, wainscot=0.04)
detail.against(k, "ShelfA", "Props", "shelf_unit", "-z", -1.6, wainscot=0.04)
detail.against(k, "ShelfB", "Props", "shelf_unit", "-z", 2.4, wainscot=0.04)
detail.against(k, "ShelfC", "Props", "shelf_unit", "-z", 3.65, wainscot=0.04)
detail.against(k, "Ladder", "Props", "ladder", "-x", -0.6)
detail.against(k, "Extinguisher", "Props", "extinguisher", "-x", 2.0, y=0.1, wainscot=0.04)
detail.against(k, "CableDrum", "Props", "cable_drum", "-x", -3.2, wainscot=0.04)
k.prop("OilBarrel", "Props", "oil_barrel", (-4.05, 0, -3.5))
k.prop("LampA", "Props", "hanging_lamp", (-1.8, H, 0.5))
k.prop("LampB", "Props", "hanging_lamp", (1.8, H, 0.5))
camera_specs = [
    ("Board", (0.0, 1.5, -2.8), (6.0, 3.0, 5.5), (0.5, 3.0, 2.8), (0.0, 0.5, -3.4)),
    ("West", (-3.0, 1.5, 0.0), (5.5, 3.0, 5.5), (0.0, 3.0, 3.0), (-3.2, 0.5, -0.2)),
    ("South", (3.0, 1.5, 1.4), (5.5, 3.0, 5.5), (-1.0, 3.0, 3.8), (3.5, 0.5, 1.2)),
    ("Entry", (0.0, 1.5, 3.0), (5.5, 3.0, 5.5), (3.8, 3.0, 3.8), (-0.2, 0.5, 2.8)),
]
for camera_name, zone_center, zone_size, camera_pos, camera_target in camera_specs:
    k.camera(camera_name, zone_center, zone_size, camera_pos, camera_target, fov=62)
k.light("MachineWarm", "Lights", (-3.0, 2.5, 2.5), (1.0, 0.72, 0.42), 0.9, 4.0)
k.light("MachineCool", "Lights", (3.0, 2.5, -2.5), (0.58, 0.72, 1.0), 0.75, 4.0, flicker=True)
k.light("MachineEmergency", "Lights", (0.0, 2.2, 0.0), (0.65, 0.08, 0.05), 0.5, 3.0, flicker=True)
k.save(REPO + "/levels/station/sala_maquinas.tscn")
print("sala_maquinas ok")
