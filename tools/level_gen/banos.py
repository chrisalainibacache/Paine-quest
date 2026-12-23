import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail

k = Kit("Bathrooms", "Baños", ambience="service_corridor")
k.env((0.015, 0.016, 0.018), (0.28, 0.3, 0.34), 0.48, (0.035, 0.045, 0.06), 0.065)
H = 2.8
k.shell(-4.5, 4.5, -4.0, 4.0, H, floor="tiles_wall", wall="plaster_wall",
        ceiling="concrete_wall", wainscot="tiles_wall", walls={"N": "old_bricks_wall"})
# Tres cubículos en fila contra el muro norte: tabiques de 2,1 m, puerta con 18 cm de luz abajo (por ahí se ven los zapatos del tercero).
# El primero quedó con la puerta abierta: adentro se ve el inodoro.
Z_BACK, Z_FRONT = -4.0, -2.35
for index, x in enumerate((-2.05, -0.55, 0.95, 2.45)):
    k.block("StallSide%d" % index, "Architecture", (x, 1.05, (Z_BACK + Z_FRONT) / 2), (0.08, 2.1, Z_FRONT - Z_BACK), "tiles_wall")
for index, x in enumerate((-1.3, 0.2, 1.7)):
    for tag, dx in (("L", -0.56), ("R", 0.56)):
        k.block("StallFront%d%s" % (index, tag), "Architecture", (x + dx, 1.05, Z_FRONT), (0.38, 2.1, 0.08), "tiles_wall")
    k.block("StallHead%d" % index, "Architecture", (x, 2.05, Z_FRONT), (0.74, 0.1, 0.08), "wood", solid=False)
    k.prop("Toilet%d" % index, "Fixtures", "toilet", (x, 0, Z_BACK + 0.36))
    if index == 0:   # abierta hacia adentro
        k.block("StallDoor0", "Architecture", (x - 0.31, 1.09, Z_FRONT - 0.36), (0.04, 1.82, 0.7), "wood", solid=False)
    else:
        k.block("StallDoor%d" % index, "Architecture", (x, 1.09, Z_FRONT), (0.72, 1.82, 0.05), "wood")
        k.block("StallLatch%d" % index, "Architecture", (x + 0.28, 1.05, Z_FRONT + 0.035), (0.04, 0.1, 0.03), "metal", solid=False)
k.prop("StallShoes", "Fixtures", "shoes", (1.72, 0, Z_FRONT - 0.12))
# Lavamanos con su espejo encima (muro sur). El cuarto espejo es el roto de Rosa.
for index, x in enumerate((-3.2, -1.7, -0.2)):
    detail.against(k, "Washbasin%d" % index, "Fixtures", "washbasin", "-z", x, wainscot=0.04)
    detail.against(k, "Mirror%d" % index, "Fixtures", "mirror", "-z", x, y=1.65)
detail.against(k, "Washbasin3", "Fixtures", "washbasin", "-z", 2.8, wainscot=0.04)
detail.against(k, "BrokenMirror", "Fixtures", "mirror_broken", "-z", 2.8, y=1.65)
# Cañería de agua a la vista, pegada al muro oeste sobre la puerta.
for index, z in enumerate((-2.5, 0.5, 2.5)):
    detail.against(k, "WaterPipe%d" % index, "Fixtures", "wall_pipe", "+x", z, y=2.62)
# Puertas, spawns y conexión del hub.
k.door_frame("ToWaiting", -4.5, 1.0, "z", width=1.1, wall_side=1)
k.door_frame("ToService", 4.5, -0.1, "z", width=1.1, wall_side=-1, panel="metal")
k.label("WaitingSign", "Signs", (-4.42, 2.25, 1.0), "SALA DE ESPERA", 24, (0.75, 0.68, 0.52), rot=(0, math.pi / 2, 0))
k.label("ServiceSign", "Signs", (4.42, 2.25, -0.1), "SERVICIO", 24, (0.75, 0.68, 0.52), rot=(0, -math.pi / 2, 0))
k.door("door_banos_espera", (-4.1, 0, 1.0), "res://levels/station/waiting_room.tscn", "from_banos", prompt="VOLVER")
k.door("door_banos_pasillo", (4.1, 0, -0.1), "res://levels/station/service_corridor.tscn", "from_banos")
k.spawn("from_waiting_room", (-3.75, 0.05, 1.0), (1, 0))
k.spawn("from_service_corridor", (3.75, 0.05, -0.1), (-1, 0))
# Sala de paso y de susto: sin puzles.
k.examine("ClosedStall", (1.75, 0, -1.0), ["Un cubículo cerrado por dentro. Abajo se ven dos zapatos.", "No se mueven.", "Leo: Ese no. Sigue."], reach=1.2)   # F5
k.examine("BrokenMirror", (2.8, 0, 3.7), ["El espejo está roto desde adentro. Marcas de dedos húmedos.", "Con lápiz labial: «ME FUI A BUIN POR LA VÍA. — ROSA»", "Y abajo, más chico: «NO ME ESPEREN.»"])
# Sin relleno: dos lámparas a tamaño real colgando del techo y el balde del aseo en el rincón.
detail.dress(k, -4.5, 4.5, -4.0, 4.0, H, theme="bathroom", seed=501, windows=False, furniture=False, extinguisher=False, dado=False)
k.prop("LampA", "Props", "hanging_lamp", (-2.0, H, 0.6))
k.prop("LampB", "Props", "hanging_lamp", (2.0, H, 0.6))
k.prop("MopBucket", "Props", "mop_bucket", (4.0, 0, -3.7))
camera_specs = [
    ("Entry", (-3.0, 1.5, 1.0), (5.0, 3.0, 5.5), (0.0, 3.0, 4.8), (-3.4, 0.5, 0.2)),
    ("Cubicles", (0.0, 1.5, -2.0), (5.5, 3.0, 5.5), (-2.8, 3.0, 1.0), (1.2, 0.5, -2.5)),
    ("Cistern", (-3.2, 1.5, -0.2), (5.0, 3.0, 5.5), (0.5, 3.0, 2.2), (-3.2, 0.5, -0.2)),
    ("Service", (3.0, 1.5, 0.0), (5.5, 3.0, 5.5), (-1.0, 3.0, -1.0), (3.8, 0.5, 0.0)),
]
for camera_name, zone_center, zone_size, camera_pos, camera_target in camera_specs:
    k.camera(camera_name, zone_center, zone_size, camera_pos, camera_target, fov=62)
k.light("BathroomWarm", "Lights", (-3.0, 2.4, 2.5), (1.0, 0.72, 0.42), 0.9, 4.0)
k.light("BathroomCool", "Lights", (3.0, 2.4, -2.5), (0.58, 0.72, 1.0), 0.75, 4.0, flicker=True)
k.light("BathroomEmergency", "Lights", (0.0, 2.2, 0.0), (0.65, 0.08, 0.05), 0.5, 3.0, flicker=True)
k.save(REPO + "/levels/station/banos.tscn")
print("banos ok")
