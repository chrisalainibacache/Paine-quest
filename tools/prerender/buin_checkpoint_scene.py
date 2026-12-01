#!/usr/bin/env python3
"""Escena de detalle SOLO para el render del Control militar (no se carga en el teléfono).
El muro oeste de «cielo» se reemplaza por una reja y el campo que sigue afuera: pasto, árboles y cerros lejanos con cielo de
amanecer. Mantiene el detalle repartido de room_details.py. Uso: python3 tools/prerender/buin_checkpoint_scene.py
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from room_details import ROOT, PH, scatter_items, extras_items, model_res
from tscn import Scene, v3, col
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skyline import skyline

PI = math.pi
LITE = "res://render_src/polyhaven_lite/%s.glb"
rng = random.Random(23)
X0, X1, Z0, Z1 = -9.0, 9.0, -5.0, 5.0
s = Scene()
s.node("CheckpointDetail", "Node3D", **{"metadata/hide": '["Walls/WestWall"]', "metadata/sky": "true", "metadata/fog": "0.006"})


def box(name, pos, size, mat, yaw=0.0):
    s.node(name, "MeshInstance3D", ".", position=v3(pos), rotation=v3((0, yaw, 0)), mesh=s.subres("BoxMesh", {"size": v3(size)}), material_override=mat)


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


grass = s.subres("StandardMaterial3D", {"albedo_color": col((0.24, 0.27, 0.1)), "roughness": "1.0"})
metal = s.res("res://levels/kit/materials/metal.tres", "Material")
box("OuterGround", (0, -0.56, 0), (240, 0.1, 240), grass)
# Reja de alambre en el costado oeste (donde antes había una caja de cielo), con postes y dos travesaños.
for i in range(int((Z1 - Z0) / 1.25) + 1):
    box("WPost%d" % i, (X0 - 0.12, 1.0, Z0 + i * 1.25), (0.1, 2.0, 0.1), metal)
for j, y in enumerate((0.5, 1.0, 1.5, 1.95)):
    box("WRail%d" % j, (X0 - 0.12, y, 0), (0.05, 0.05, Z1 - Z0), metal)
trees = ["tree_small_02", "island_tree_01", "island_tree_02"]
for i in range(26):  # árboles por fuera: al oeste (el campo que sigue), y algunos al norte y al sur detrás de los muros
    ph(rng.choice(FOREST) if rng.random() < 0.75 else rng.choice(trees), (-rng.uniform(14, 36), -0.5, rng.uniform(-18, 18)), rng.uniform(0, 2 * PI), rng.uniform(1.2, 2.0))
for sz in (-1, 1):
    for i in range(10):
        ph(rng.choice(FOREST) if rng.random() < 0.75 else rng.choice(trees), (rng.uniform(-30, 30), -0.5, sz * rng.uniform(9, 20)), rng.uniform(0, 2 * PI), rng.uniform(1.2, 2.0))
for i in range(60):
    ph(rng.choice(["grass_medium_01", "grass_bermuda_01", "shrub_01", "weed_plant_02", "nettle_plant"]),
       (-rng.uniform(9.5, 22), -0.5, rng.uniform(-8, 8)), rng.uniform(0, 2 * PI), rng.uniform(0.9, 1.7))
for i in range(5):
    s.node("Hills%d" % i, None, ".", instance=s.res(PH % ("mountainside", "mountainside"), "PackedScene"),
           position=v3((-75, -3.0, -70 + i * 35)), rotation=v3((0, PI / 2, 0)), scale=v3((9, 9, 9)))
for i in range(26):   # sotobosque en el campo de afuera (helechos, tocones, troncos, hongos)
    ph(rng.choice(UNDERGROWTH), (-rng.uniform(9.6, 24), -0.5, rng.uniform(-9, 9)), rng.uniform(0, 2 * PI), rng.uniform(1.2, 2.4))
# Autos abandonados en el campo, detrás de la reja: gente que intentó huir por el retén (uno desarmado, una camioneta con la puerta abierta).
for name, x, z, yaw in (("pk:cars/Car_04", -13.5, 3.2, 0.5), ("pk:cars/Car_02", -17.0, -4.6, 2.4), ("pk:cars/Car_01", -11.5, -7.5, 1.1)):
    ph(name, (x, -0.5, z), yaw, 0.8)
_deck = scatter_items("checkpoint")
for i, (m, pos, yaw, sc) in enumerate(_deck + extras_items("checkpoint", [(p[0], p[1], p[2]) for _, p, _, _ in _deck])):
    ph(m, pos, yaw, sc)
s.node("DawnFill", "OmniLight3D", ".", position=v3((0.0, 7.0, 0.0)), light_color=col((1.0, 0.86, 0.7)), light_energy="4.0", omni_range="30.0", shadow_enabled="false")
s.node("SkyFill", "DirectionalLight3D", ".", rotation=v3((-1.2, 0.8, 0.0)), light_color=col((0.85, 0.9, 1.0)), light_energy="0.9", shadow_enabled="false")
os.makedirs(ROOT + "/render_src/scenes", exist_ok=True)
skyline(s, 6, -0.5, radius=240, north=math.pi, arc=3.2)
s.save(ROOT + "/render_src/scenes/checkpoint_detail.tscn")
print("detalle checkpoint:", len(s.nodes), "nodos")
