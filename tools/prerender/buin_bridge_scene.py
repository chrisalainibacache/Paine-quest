#!/usr/bin/env python3
"""Escena de detalle SOLO para el render del Puente del Maipo (no se carga en el teléfono).
Reemplaza el cielo de cajas y el «vacío» gris por un valle: río abajo, terraplenes con la vía que sigue a ambos lados,
árboles en las riberas y cerros lejanos, con cielo de amanecer. Mantiene el detalle repartido de room_details.py.
Uso: python3 tools/prerender/buin_bridge_scene.py
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from room_details import ROOT, PH, scatter_items
from tscn import Scene, v3, col

PI = math.pi
LITE = "res://render_src/polyhaven_lite/%s.glb"
rng = random.Random(11)
s = Scene()
hide = ["Backdrop/SkyN", "Backdrop/SkyS", "Backdrop/SkyW", "Backdrop/SkyE", "Backdrop/River", "Ends/EndW", "Ends/EndE"]
s.node("BridgeDetail", "Node3D", **{"metadata/hide": "[%s]" % ", ".join('"%s"' % h for h in hide), "metadata/sky": "true", "metadata/fog": "0.006"})


def box(name, pos, size, mat):
    s.node(name, "MeshInstance3D", ".", position=v3(pos), mesh=s.subres("BoxMesh", {"size": v3(size)}), material_override=mat)


def ph(name, pos, yaw=0.0, sc=1.0):
    path = (LITE % name) if name in ("tree_small_02", "island_tree_01", "island_tree_02", "shrub_01") else (PH % (name, name))
    s.node("%s_%d" % (name, len(s.nodes)), None, ".", instance=s.res(path, "PackedScene"),
           position=v3(pos), rotation=v3((0, yaw, 0)), scale=v3((sc,) * 3))


water = s.subres("StandardMaterial3D", {"albedo_color": col((0.16, 0.22, 0.2)), "roughness": "0.15", "metallic": "0.3"})
dirt = s.subres("StandardMaterial3D", {"albedo_color": col((0.24, 0.27, 0.1)), "roughness": "1.0"})
gravel = s.res("res://levels/kit/materials/gravel.tres", "Material")
# Río a unos 7 m bajo el tablero y terraplenes de tierra en cada extremo, con la vía que continúa.
box("River", (0, -7.0, 0), (260, 0.4, 260), water)
for sx in (-1, 1):
    box("Bank%d" % sx, (sx * (11.5 + 21), -3.6, 0), (42, 7.2, 34), dirt)
    box("Ballast%d" % sx, (sx * (11.5 + 21), -0.03, 0), (42, 0.06, 3.4), gravel)
    s.node("Track%d" % sx, "Node3D", ".", position=v3((sx * (11.5 + 21), 0.0, 0.0)), script=s.res("res://levels/kit/rail_track.gd", "Script"),
           length="42.0", sleeper_material=s.res("res://levels/kit/materials/wood.tres", "Material"),
           rail_material=s.res("res://levels/kit/materials/metal.tres", "Material"))
# Riberas altas a los lados del río (norte y sur) con árboles y cerros al fondo.
for sz in (-1, 1):
    box("Shore%d" % sz, (0, -4.0, sz * 30), (260, 6.0, 30), dirt)
trees = ["tree_small_02", "island_tree_01", "island_tree_02"]
for sz in (-1, 1):
    for i in range(16):
        ph(rng.choice(trees), (rng.uniform(-45, 45), -1.0, sz * rng.uniform(17, 34)), rng.uniform(0, 2 * PI), rng.uniform(1.6, 2.6))
for sx in (-1, 1):
    for i in range(14):
        ph(rng.choice(trees), (sx * rng.uniform(14, 44), 0.0, rng.uniform(-14, 14) if i % 2 else rng.choice((-1, 1)) * rng.uniform(6, 14)),
           rng.uniform(0, 2 * PI), rng.uniform(1.4, 2.2))
    for i in range(26):
        ph(rng.choice(["grass_medium_01", "grass_bermuda_01", "shrub_01", "weed_plant_02"]),
           (sx * rng.uniform(11.8, 40), 0.0, rng.uniform(-5, 5) if abs(rng.uniform(-5, 5)) > 2 else rng.choice((-1, 1)) * rng.uniform(2.6, 6)),
           rng.uniform(0, 2 * PI), rng.uniform(0.8, 1.6))
for i in range(5):
    s.node("Hills%d" % i, None, ".", instance=s.res(PH % ("mountainside", "mountainside"), "PackedScene"),
           position=v3((-70 + i * 35, -9.0, -75 if i % 2 else 75)), rotation=v3((0, 0 if i % 2 else PI, 0)), scale=v3((9, 9, 9)))
# Detalle repartido sobre el tablero (cajas, bidones...).
for i, (m, pos, yaw, sc) in enumerate(scatter_items("bridge")):
    ph(m, pos, yaw, sc)
s.node("DawnFill", "OmniLight3D", ".", position=v3((0.0, 7.0, 0.0)), light_color=col((1.0, 0.86, 0.7)), light_energy="4.0", omni_range="34.0", shadow_enabled="false")
s.node("SkyFill", "DirectionalLight3D", ".", rotation=v3((-1.2, 0.8, 0.0)), light_color=col((0.85, 0.9, 1.0)), light_energy="0.9", shadow_enabled="false")
os.makedirs(ROOT + "/render_src/scenes", exist_ok=True)
s.save(ROOT + "/render_src/scenes/bridge_detail.tscn")
print("detalle bridge:", len(s.nodes), "nodos")
