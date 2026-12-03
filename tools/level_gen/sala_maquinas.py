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
k.block("PowerBoard", "Electrical", (0.0, 1.5, -3.75), (2.4, 2.2, 0.18), "metal")
for index, x in enumerate((-0.85, 0.0, 0.85)):
    k.block("FuseSlot%d" % index, "Electrical", (x, 1.6, -3.62), (0.42, 0.62, 0.08), "rust", solid=False)
    k.block("FuseLabel%d" % index, "Electrical", (x, 2.05, -3.62), (0.38, 0.08, 0.04), "wood", solid=False)
k.block("MainSwitch", "Electrical", (1.65, 1.0, -3.65), (0.42, 0.85, 0.16), "iron_green")
k.block("Transformer", "Electrical", (-2.8, 0.9, -2.4), (1.0, 1.8, 1.0), "rust")
k.block("TransformerTop", "Electrical", (-2.8, 1.85, -2.4), (1.1, 0.08, 1.1), "metal", solid=False)
for index, z in enumerate((-1.8, -1.2, -0.6, 0.0, 0.6, 1.2)):
    k.block("CableTray%d" % index, "Electrical", (-3.9, 2.45, z), (0.08, 0.08, 0.5), "metal", solid=False)
# Rejillas de ventilación y soportes de tubería.
for index, x in enumerate((-2.8, -1.4, 0.0, 1.4, 2.8)):
    k.block("VentFrame%d" % index, "Architecture", (x, 2.55, 3.75), (0.7, 0.12, 0.12), "rust", solid=False)
    for slat in range(4):
        k.block("VentSlat%d_%d" % (index, slat), "Architecture",
                (x, 2.35 + slat * 0.1, 3.7), (0.58, 0.035, 0.05), "metal", solid=False)
# Puertas de la ala de máquinas.
k.door_frame("ToOffice", 0.0, 3.85, "x", width=1.1, wall_side=-1, sign="OFICINA")
k.door_frame("ToSouth", 4.35, 1.0, "z", width=1.1, wall_side=-1, sign="ANDÉN SUR")
k.door_frame("ToCorridor", -4.35, -0.1, "z", width=1.1, wall_side=1, panel="metal", sign="SERVICIO")
k.door("door_maquinas_oficina", (0.0, 0, 3.6), "res://levels/station/oficina_jefe.tscn", "from_machine_room", prompt="VOLVER")
k.door("door_maquinas_sur", (4.1, 0, 1.0), "res://levels/station/south_platform.tscn", "from_machine_room")
k.door("door_maquinas_pasillo", (-4.1, 0, -0.1), "res://levels/station/service_corridor.tscn", "from_machine_room",
       lock_id="station_power", requires_flag=True, one_way=True, one_way_origin=True,
       locked_text="La compuerta eléctrica no libera el pestillo. El tablero necesita dos fusibles de 10 A.")
k.spawn("from_office", (0.0, 0.05, 3.0), (0, -1))
k.spawn("from_south_platform", (3.95, 0.05, 1.0), (-1, 0))
k.spawn("from_service_corridor", (-3.95, 0.05, -0.1), (1, 0))
# El tablero usa los fusibles de la oficina del jefe y de la bodega.
k.fuse_box("FuseBoard", (0.0, 0, -3.25), "station_fuses", unlock_id="station_power", reach=1.5,
           solved_text="Los dos fusibles encajan. Bajo el interruptor: el tablero zumba y se encienden los focos de servicio.",
           missing_text="Dos portafusibles vacíos. Placa: “Señales — 2 × 10 A”.")
k.examine("Transformer", (-2.0, 0, -2.4), ["Un transformador de señales.", "La carcasa está caliente, pero el circuito está muerto."])
k.container("MachineCache", (-2.8, 0, -1.6), "station_machine_cache", kind="toolbox", face="+z",
            item_ids=("ammo_9mm",), counts=(5,), required_flag="unlocked:station_power",
            locked_text="La caja del transformador tiene chapa eléctrica. Sin energía no suelta.", reach=1.3)
# Foco de servicio: vuelve con la energía (unlocked:station_power), en Interactables para verse en vivo.
_bulb = k.flag_toggle("ServiceBulbToggle", "unlocked:station_power")
k.mesh("ServiceBulb", _bulb, (0.3, 0.14, 0.1), k.emissive((1.0, 0.85, 0.55), 2.2), (0.0, 2.9, -3.0))
k.flag_light("ServiceBulbLight", _bulb, (0.0, 2.6, -2.6), (1.0, 0.8, 0.5), 1.1, 5.0, "unlocked:station_power")
k.leo_hint("LeoFuses", (0.0, 0, -3.2), [
    "Leo: Ese tablero está muerto, Isabella. Le faltan dos piezas.",
    "Leo: Raúl escribió que escondió fusibles. Uno en su escritorio y otro en la bodega.",
    "Leo: El cajón del escritorio del jefe y el cajón de la mesa de la bodega. Pon los dos aquí."
], hide_if="unlocked:station_power")
# Pasada oficial de detalle de taller, con espacio libre para el tablero y las puertas.
detail.dress(k, -4.2, 4.2, -3.7, 3.7, H, theme="workshop", seed=502, windows=False,
             avoid=[(0.0, -3.25, 1.4), (-2.8, -2.4, 1.2), (0.0, 3.6, 0.9),
                    (4.1, 1.0, 0.9), (-4.1, -0.1, 0.9), (1.65, -3.3, 0.8),
                    # huecos de los props propios (a escala 1,0), para que el relleno no se les encime
                    (-3.4, 2.8, 0.5), (-1.7, 3.2, 0.3), (2.8, 2.8, 0.5), (3.1, -1.9, 0.5), (-4.0, -3.4, 0.3)])
own_props = [
    ("Workbench", "workbench", (-3.4, 0.0, 2.8)), ("ShelfA", "shelf_unit", (-1.7, 0.0, 3.35)),
    ("ShelfB", "shelf_unit", (2.8, 0.0, 2.8)), ("OilBarrel", "oil_barrel", (-3.7, 0.0, -1.8)),
    ("CableDrum", "cable_drum", (-4.0, 0.0, -3.4)), ("Tire", "tire", (-3.4, 0.0, -1.0)),
    ("Ladder", "ladder", (3.6, 0.0, -2.8)), ("CrateA", "crate", (3.1, 0.0, -1.9)),
    ("CrateB", "crate", (3.1, 0.9, -1.9)),
    ("LampA", "hanging_lamp", (-1.8, 2.7, 0.5)), ("LampB", "hanging_lamp", (1.8, 2.7, 0.5)),
    ("Extinguisher", "extinguisher", (4.0, 0.0, -2.8)),
    ]
for prop_name, scene_name, prop_pos in own_props:
    k.prop(prop_name, "Props", scene_name, prop_pos)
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
