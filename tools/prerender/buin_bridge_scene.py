#!/usr/bin/env python3
"""Escena de detalle SOLO para el render del Puente del Maipo (no se carga en el teléfono).
Reemplaza el cielo de cajas y el «vacío» gris por un valle: río abajo, terraplenes con la vía que sigue a ambos lados,
árboles en las riberas y cerros lejanos, con cielo de amanecer. Mantiene el detalle repartido de room_details.py.
Uso: python3 tools/prerender/buin_bridge_scene.py
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from room_details import ROOT, PH, scatter_items, extras_items, model_res
from tscn import Scene, v3, col
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skyline import skyline

PI = math.pi
LITE = "res://render_src/polyhaven_lite/%s.glb"
rng = random.Random(11)
s = Scene()
hide = ["Backdrop/SkyN", "Backdrop/SkyS", "Backdrop/SkyW", "Backdrop/SkyE", "Backdrop/River", "Ends/EndW", "Ends/EndE"]
s.node("BridgeDetail", "Node3D", **{"metadata/hide": "[%s]" % ", ".join('"%s"' % h for h in hide), "metadata/sky": "true", "metadata/fog": "0.02"})


def box(name, pos, size, mat):
    s.node(name, "MeshInstance3D", ".", position=v3(pos), mesh=s.subres("BoxMesh", {"size": v3(size)}), material_override=mat)


def ph(name, pos, yaw=0.0, sc=1.0):
    if name.startswith("pk:"):
        inst = model_res(s, name)
    else:
        path = (LITE % name) if name in ("tree_small_02", "island_tree_01", "island_tree_02", "shrub_01") else (PH % (name, name))
        inst = s.res(path, "PackedScene")
    s.node("%s_%d" % (name.replace("pk:", "").replace("/", "_"), len(s.nodes)), None, ".", instance=inst,
           position=v3(pos), rotation=v3((0, yaw, 0)), scale=v3((sc,) * 3))


FOREST = ["pk:forest/Spurce_1", "pk:forest/Spurce_2", "pk:forest/Pine_1", "pk:forest/Pine_2", "pk:forest/Spurce_3"]
UNDERGROWTH = ["pk:forest/Fern", "pk:forest/Fern", "pk:forest/BlueberryBush", "pk:forest/Stump_2", "pk:forest/Stump_3", "pk:forest/Log_1", "pk:forest/Log_4",
               "pk:forest/StumpWithMushroom", "pk:forest/Mushroom_1", "pk:forest/PieceOfWood"]


water = s.subres("StandardMaterial3D", {"albedo_color": col((0.16, 0.22, 0.2)), "roughness": "0.15", "metallic": "0.3"})
dirt = s.subres("StandardMaterial3D", {"albedo_color": col((0.24, 0.27, 0.1)), "roughness": "1.0"})
gravel = s.res("res://levels/kit/materials/gravel.tres", "Material")
# Valle bajo el puente: llanura a -5,5 m con el río cruzando por debajo (a lo largo de Z), y terraplén de vía a cada lado que baja
# en rampa hacia la llanura. Todo muy ancho: los bordes quedan lejos y la neblina los borra (nada de cajas con esquinas a la vista).
GY = -5.5
box("Plain", (0, GY - 0.1, 0), (500, 0.2, 500), dirt)
box("River", (0, GY + 0.12, 0), (23.0, 0.12, 500), water)
SLOPE_Z = 16.0
ang = math.atan2(-GY, SLOPE_Z)
for sx in (-1, 1):
    # núcleo del terraplén y su cara hacia el río (estribo de concreto)
    box("Embank%d" % sx, (sx * (11.5 + 24), GY / 2 - 0.0, 0), (48, -GY, 10.0), dirt)
    box("Abut%d" % sx, (sx * 11.6, GY / 2, 0), (0.4, -GY, 7.0), s.res("res://levels/kit/materials/concrete_wall.tres", "Material"))
    box("Ballast%d" % sx, (sx * (11.5 + 24), -0.03, 0), (48, 0.06, 3.4), gravel)
    s.node("Track%d" % sx, "Node3D", ".", position=v3((sx * (11.5 + 24), 0.0, 0.0)), script=s.res("res://levels/kit/rail_track.gd", "Script"),
           length="48.0", sleeper_material=s.res("res://levels/kit/materials/wood.tres", "Material"),
           rail_material=s.res("res://levels/kit/materials/metal.tres", "Material"))
    # rampas a los costados del terraplén (hacia ±Z)
    for sz in (-1, 1):
        ln = math.hypot(SLOPE_Z, -GY)
        s.node("Slope%d_%d" % (sx, sz), "MeshInstance3D", ".", position=v3((sx * (11.5 + 24), GY / 2, sz * (5.0 + SLOPE_Z / 2))),
               rotation=v3((sz * ang, 0, 0)), mesh=s.subres("BoxMesh", {"size": v3((48, 0.3, ln))}), material_override=dirt)
trees = ["tree_small_02", "island_tree_01", "island_tree_02"]
for i in range(36):   # árboles de la llanura (a los lados del río y en las orillas)
    x = rng.uniform(-60, 60)
    z = rng.choice((-1, 1)) * rng.uniform(14, 60)
    ph(rng.choice(FOREST) if rng.random() < 0.75 else rng.choice(trees), (x, GY, z), rng.uniform(0, 2 * PI), rng.uniform(1.6, 2.6))
for sx in (-1, 1):
    for i in range(12):   # árboles sobre el terraplén, más allá del puente
        ph(rng.choice(FOREST) if rng.random() < 0.75 else rng.choice(trees), (sx * rng.uniform(16, 50), 0.0, rng.choice((-1, 1)) * rng.uniform(4.5, 7)), rng.uniform(0, 2 * PI), rng.uniform(1.0, 1.7))
    for i in range(18):   # sotobosque pegado a la vía, sobre el terraplén (helechos, tocones, troncos caídos, hongos)
        ph(rng.choice(UNDERGROWTH), (sx * rng.uniform(12.5, 40), 0.0, rng.choice((-1, 1)) * rng.uniform(2.7, 4.6)), rng.uniform(0, 2 * PI), rng.uniform(1.2, 2.4))
    for i in range(26):
        ph(rng.choice(["grass_medium_01", "grass_bermuda_01", "shrub_01", "weed_plant_02"]),
           (sx * rng.uniform(11.8, 44), 0.0, rng.choice((-1, 1)) * rng.uniform(2.6, 4.4)), rng.uniform(0, 2 * PI), rng.uniform(0.8, 1.6))
for i in range(60):   # matorrales de la llanura
    ph(rng.choice(["grass_medium_01", "grass_bermuda_01", "shrub_01", "weed_plant_02"]),
       (rng.uniform(-50, 50), GY, rng.choice((-1, 1)) * rng.uniform(8, 50)), rng.uniform(0, 2 * PI), rng.uniform(1.2, 2.4))
for i in range(6):    # cerros lejanos, tapados por la neblina
    s.node("Hills%d" % i, None, ".", instance=s.res(PH % ("mountainside", "mountainside"), "PackedScene"),
           position=v3((-110 + i * 45, -9.0, -105 if i % 2 else 105)), rotation=v3((0, 0 if i % 2 else PI, 0)), scale=v3((12, 12, 12)))
# Detalle repartido sobre el tablero (cajas, bidones...).
_deck = scatter_items("bridge")
for i, (m, pos, yaw, sc) in enumerate(_deck + extras_items("bridge", [(p[0], p[1], p[2]) for _, p, _, _ in _deck])):
    ph(m, pos, yaw, sc)
s.node("DawnFill", "OmniLight3D", ".", position=v3((0.0, 7.0, 0.0)), light_color=col((1.0, 0.86, 0.7)), light_energy="4.0", omni_range="34.0", shadow_enabled="false")
s.node("SkyFill", "DirectionalLight3D", ".", rotation=v3((-1.2, 0.8, 0.0)), light_color=col((0.85, 0.9, 1.0)), light_energy="0.9", shadow_enabled="false")
os.makedirs(ROOT + "/render_src/scenes", exist_ok=True)
skyline(s, 5, -5.5, radius=215, north=0.0, arc=3.0, far_ground=False)
s.save(ROOT + "/render_src/scenes/bridge_detail.tscn")
print("detalle bridge:", len(s.nodes), "nodos")
