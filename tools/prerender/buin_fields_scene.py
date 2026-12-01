#!/usr/bin/env python3
"""Escenas de detalle SOLO para el render del Potrero y la Viña (no se cargan en el teléfono).
Reemplazan los árboles y cerros de cajas/conos del juego por vegetación real de Poly Haven (CC0): árboles,
arbustos, pasto, helechos, rocas y cerros lejanos, con cielo de amanecer. Uso: python3 tools/prerender/buin_fields_scene.py
Antes: python3 tools/prerender/fetch_polyhaven.py tree_small_02 island_tree_01 island_tree_02 shrub_01 shrub_03 grass_bermuda_01 fern_02 mountainside
"""
import math, os, random, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "level_gen"))
from tscn import Scene, v3, col, fmt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from room_details import model_res, extras_items, scatter_items
from skyline import skyline

import subprocess
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
PH = "res://render_src/polyhaven/%s/%s_1k.gltf"
PI = math.pi
LITE = ("tree_small_02", "island_tree_01", "island_tree_02", "shrub_01")   # los modelos de Poly Haven traen millones de triángulos: se simplifican


def ensure_lite():
    gt = os.environ.get("GLTF_TRANSFORM", "gltf-transform")
    os.makedirs(ROOT + "/render_src/polyhaven_lite", exist_ok=True)
    for n in LITE:
        out = "%s/render_src/polyhaven_lite/%s.glb" % (ROOT, n)
        if not os.path.exists(out):
            subprocess.run([gt, "simplify", "%s/render_src/polyhaven/%s/%s_1k.gltf" % (ROOT, n, n), out, "--ratio", "0.03", "--error", "0.03"], check=True)


ensure_lite()


def build(room, x0, x1, z0, z1, extra_rows=False):
    rng = random.Random(hash(room) % 1000)
    s = Scene()
    # Se oculta lo de cajas del juego que se reemplaza: árboles y cerros de relleno y las cajas de cielo (el cielo es el del entorno).
    hide = ["Props/Trunk%d" % i for i in range(32)] + ["Props/Crown%d" % i for i in range(32)]
    hide += ["Backdrop/HillN", "Backdrop/HillS", "Backdrop/SkyN", "Backdrop/SkyS", "Backdrop/SkyW", "Backdrop/SkyE", "Backdrop/SkyTop"]
    s.node("%sDetail" % room.capitalize(), "Node3D", **{"metadata/hide": "[%s]" % ", ".join('"%s"' % h for h in hide), "metadata/sky": "true", "metadata/fog": "0.004"})

    def ph(name, pos, yaw=0.0, sc=1.0):
        if name.startswith("pk:"):
            inst = model_res(s, name)
        else:
            path = ("res://render_src/polyhaven_lite/%s.glb" % name) if name in LITE else (PH % (name, name))
            inst = s.res(path, "PackedScene")
        s.node("%s_%d" % (name.replace("pk:", "").replace("/", "_"), len(s.nodes)), None, ".", instance=inst,
               position=v3(pos), rotation=v3((0, yaw, 0)), scale=v3((sc,) * 3))

    W = x1 - x0
    # Árboles a los lados (norte y sur), por delante de los cerros.
    forest = ["pk:forest/Spurce_1", "pk:forest/Spurce_2", "pk:forest/Pine_1", "pk:forest/Pine_2", "pk:forest/Spurce_3"]
    trees = ["tree_small_02", "island_tree_01", "island_tree_02"] + forest * 2          # mezcla: olivos y pinos/abetos del paquete de bosque
    under = ["pk:forest/Fern", "pk:forest/Fern", "pk:forest/BlueberryBush", "pk:forest/Stump_2", "pk:forest/Stump_3", "pk:forest/Log_1", "pk:forest/Log_4",
             "pk:forest/StumpWithMushroom", "pk:forest/Mushroom_1", "pk:forest/PieceOfWood"]
    for side in (-1, 1):
        for i in range(7):
            x = x0 - 3 + i * ((W + 6) / 6) + rng.uniform(-1.2, 1.2)
            z = (z0 - 5.5 - rng.uniform(0, 4)) if side < 0 else (z1 + 5.5 + rng.uniform(0, 4))
            ph(rng.choice(trees), (x, 0.0, z), rng.uniform(0, 2 * PI), rng.uniform(1.3, 2.0))
    # Segunda fila de árboles, más lejos, para que la línea del horizonte quede tapada.
    for side in (-1, 1):
        for i in range(9):
            x = x0 - 8 + i * ((W + 16) / 8) + rng.uniform(-1.5, 1.5)
            z = (z0 - 12 - rng.uniform(0, 5)) if side < 0 else (z1 + 12 + rng.uniform(0, 5))
            ph(rng.choice(trees), (x, 0.0, z), rng.uniform(0, 2 * PI), rng.uniform(1.6, 2.4))
    # Manchones de pasto seco repartidos por el campo (rompen la tierra lisa; el cielo y la neblina hacen de lejanía).
    for i in range(34):
        ph(rng.choice(["grass_medium_01", "grass_bermuda_01", "weed_plant_02"]),
           (rng.uniform(x0 + 0.5, x1 - 0.5), 0.0, rng.uniform(z0 + 0.8, z1 - 0.8)), rng.uniform(0, 2 * PI), rng.uniform(0.6, 1.1))
    # Pasto, maleza y helechos pegados al cerco por fuera, y manchones por dentro.
    for i in range(90):
        side = rng.choice((-1, 1))
        z = (z0 - rng.uniform(0.3, 6.0)) if side < 0 else (z1 + rng.uniform(0.3, 6.0))
        ph(rng.choice(["grass_medium_01", "grass_bermuda_01", "shrub_03", "fern_02", "weed_plant_02", "nettle_plant"]),
           (rng.uniform(x0 - 6, x1 + 6), 0.0, z), rng.uniform(0, 2 * PI), rng.uniform(0.9, 1.7))
    for side in (-1, 1):
        for i in range(8):
            x = rng.uniform(x0 - 2, x1 + 2)
            z = (z0 - 2.2 - rng.uniform(0, 2.5)) if side < 0 else (z1 + 2.2 + rng.uniform(0, 2.5))
            ph("shrub_01", (x, 0.0, z), rng.uniform(0, 2 * PI), rng.uniform(1.6, 2.6))
    for i in range(22):  # pasto seco dentro del campo, en manchones junto al cerco
        side = rng.choice((-1, 1))
        z = (z0 + rng.uniform(0.3, 1.2)) if side < 0 else (z1 - rng.uniform(0.3, 1.2))
        ph(rng.choice(["grass_medium_01", "grass_bermuda_01"]), (rng.uniform(x0 + 1, x1 - 1), 0.0, z), rng.uniform(0, 2 * PI), rng.uniform(0.8, 1.3))
    for i in range(10):
        ph(rng.choice(["rock_07", "rock_09", "boulder_01", "rock_moss_set_01"]),
           (rng.uniform(x0 - 4, x1 + 4), 0.0, (z0 - rng.uniform(1, 4)) if rng.random() < 0.5 else (z1 + rng.uniform(1, 4))), rng.uniform(0, 2 * PI), rng.uniform(0.5, 1.1))
    if extra_rows:  # la viña sigue más allá del cerco
        vine = "res://levels/kit/props/vine_row.tscn"
        for j, zz in enumerate((z0 - 3.0, z0 - 5.0, z1 + 3.0, z1 + 5.0)):
            for xx in (-6.0, 2.0):
                s.node("OuterVines%d_%d" % (j, int(xx)), None, ".", instance=s.res(vine, "PackedScene"), position=v3((xx, 0.0, zz)))
    # Sotobosque (helechos, tocones, troncos caídos) por fuera del cerco, y un par de autos abandonados en el camino junto a los portones.
    for i in range(34):
        side = rng.choice((-1, 1))
        z = (z0 - rng.uniform(0.8, 7.0)) if side < 0 else (z1 + rng.uniform(0.8, 7.0))
        ph(rng.choice(under), (rng.uniform(x0 - 6, x1 + 6), 0.0, z), rng.uniform(0, 2 * PI), rng.uniform(1.2, 2.4))
    for name, ax, az, ay in (("pk:cars/Car_03", x1 + 3.5, 1.4, 0.35), ("pk:cars/Car_05", x0 - 4.5, -1.2, 2.9)):
        ph(name, (ax, 0.0, az), ay, 0.8)
    _base = scatter_items(room)                      # barriles, cajas, canastos, herramientas a lo largo del cerco (Poly Haven)
    for m, pos, yaw, sc in _base + extras_items(room, [(p[0], p[1], p[2]) for _, p, _, _ in _base]):   # + casquillos y basura
        ph(m, pos, yaw, sc)
    if room == "vineyard":
        # Vendimia interrumpida: barricada improvisada junto al portón este (barriles, cajas, tablas, bloques) y mesa de selección con canastos.
        for m, x, z, yw, sc in (("wine_barrel_01", 8.4, 2.5, 0.2, 1.0), ("wooden_barrels_01", 8.9, -2.6, 1.0, 1.0), ("wooden_crate_02", 7.6, 2.9, 0.6, 1.0),
                                ("wooden_crate_02", 7.9, -3.0, 2.0, 1.0), ("wicker_basket_01", 6.4, 3.1, 0.3, 1.0), ("wicker_basket_01", -6.2, -3.2, 1.5, 1.0),
                                ("hand_truck", -8.4, 2.9, 2.6, 1.0), ("watering_can_metal_01", -7.2, -2.8, 0.4, 1.0), ("planter_box_01", 5.0, -3.4, 0.0, 1.0),
                                ("wine_bottles_01", -3.6, 3.3, 0.8, 1.0), ("wooden_barrels_01", -9.0, -2.9, 2.2, 1.0), ("wine_barrel_01", 1.6, -3.5, 1.1, 1.0)):
            ph(m, (m_x := x, 0.0, z), yw, sc)
        for m, x, z, yw, sc in (("pk:trash/Wooden_Plank_1", 8.2, 1.9, 0.5, 1.0), ("pk:trash/Wooden_Plank_3", 8.0, -1.9, 2.4, 1.0), ("pk:trash/Cinder_Block_1", 7.2, 2.2, 0.3, 1.0),
                                ("pk:trash/Cinder_Block_2", 7.4, -2.3, 1.2, 1.0), ("pk:trash/Sheet_Metal_1", 8.7, 0.9, 0.8, 1.0), ("pk:trash/TrashBag_1", -5.0, 3.4, 0.4, 1.0)):
            ph(m, (x, 0.0, z), yw, sc)
    # Luz de amanecer: el Sol del juego ya proyecta sombras; un relleno cálido bajo y niebla suave con luz.
    s.node("DawnFill", "OmniLight3D", ".", position=v3((0.0, 6.0, 0.0)), light_color=col((1.0, 0.86, 0.7)), light_energy="5.0",
           omni_range="30.0", shadow_enabled="false")
    s.node("SkyFill", "DirectionalLight3D", ".", rotation=v3((-1.2, 0.8, 0.0)), light_color=col((0.85, 0.9, 1.0)), light_energy="0.9", shadow_enabled="false")
    s.node("MistFog", "FogVolume", ".", position=v3(((x0 + x1) / 2, 1.2, (z0 + z1) / 2)), size=v3((W + 30, 3.0, (z1 - z0) + 30)),
           material=s.subres("FogMaterial", {"density": "0.008", "albedo": col((0.85, 0.85, 0.88)), "emission": col((0.18, 0.17, 0.15)),
                                             "height_falloff": "1.4", "edge_fade": "0.4"}))
    skyline(s, 9 if room == "field" else 10, 0.0, radius=235, north=-PI / 2, arc=3.2)    # ciudad destruida muy a lo lejos, al norte
    os.makedirs(ROOT + "/render_src/scenes", exist_ok=True)
    s.save(ROOT + "/render_src/scenes/%s_detail.tscn" % room)
    print("detalle %s: %d nodos" % (room, len(s.nodes)))


build("field", -10.0, 10.0, -6.0, 6.0)
build("vineyard", -10.0, 10.0, -5.0, 5.0, extra_rows=True)
