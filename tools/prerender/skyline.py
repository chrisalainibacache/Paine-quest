"""Horizonte de ciudad destruida, muy lejos y pequeña, para los fondos con cielo a la vista (puente, potrero, viña, retén, tren descarrilado,
convoy). Siluetas de edificios con las puntas quebradas, columnas de humo y brasas, bajo la niebla del render. Solo se usa al renderizar.
Uso: skyline(s, seed, ground_y, radius=240, north=-math.pi/2, arc=2.6, far_ground=True)"""
import math, random
from tscn import v3, col


def skyline(s, seed: int, ground_y: float = 0.0, radius: float = 240.0, north: float = -math.pi / 2, arc: float = 2.6, far_ground: bool = True,
            n: int = 70) -> None:
    rng = random.Random(seed)
    slate = s.subres("StandardMaterial3D", {"albedo_color": col((0.13, 0.15, 0.2)), "roughness": "1.0"})
    slate2 = s.subres("StandardMaterial3D", {"albedo_color": col((0.17, 0.18, 0.22)), "roughness": "1.0"})
    ember = s.subres("StandardMaterial3D", {"albedo_color": col((0.05, 0.03, 0.02)), "emission_enabled": "true", "emission": col((1.0, 0.45, 0.12)),
                                            "emission_energy_multiplier": "2.2"})
    smoke = s.subres("StandardMaterial3D", {"albedo_color": col((0.1, 0.1, 0.11, 0.3)), "transparency": "1", "shading_mode": "0", "cull_mode": "2"})
    if far_ground:   # suelo hasta el horizonte (si no, los edificios flotan sobre el vacío)
        floor = s.subres("StandardMaterial3D", {"albedo_color": col((0.2, 0.21, 0.13)), "roughness": "1.0"})
        s.node("FarGround", "MeshInstance3D", ".", position=v3((0, ground_y - 0.62, 0)), mesh=s.subres("BoxMesh", {"size": v3((1400, 0.2, 1400))}),
               material_override=floor)

    def box(name, pos, size, mat, rot=(0.0, 0.0, 0.0)):
        s.node(name, "MeshInstance3D", ".", position=v3(pos), rotation=v3(rot), mesh=s.subres("BoxMesh", {"size": v3(size)}), material_override=mat)

    for i in range(n):
        az = north + rng.uniform(-arc / 2, arc / 2)
        r = radius + rng.uniform(-30, 55)
        x, z = math.cos(az) * r, math.sin(az) * r
        w, d = rng.uniform(10, 26), rng.uniform(10, 22)
        h = rng.uniform(14, 70) * (1.0 - 0.45 * abs(az - north) / (arc / 2))     # los más altos al centro de la ciudad
        yaw = -az + rng.uniform(-0.25, 0.25)
        mat = slate if i % 2 else slate2
        box("Bldg%d" % i, (x, ground_y + h / 2, z), (w, h, d), mat, (0.0, yaw, 0.0))
        roll = rng.random()
        if roll < 0.4:       # parte superior quebrada: un bloque más angosto inclinado sobre el techo
            box("Broken%d" % i, (x, ground_y + h + 3, z), (w * 0.55, 8, d * 0.6), mat, (rng.uniform(-0.5, 0.5), yaw, rng.uniform(-0.6, 0.6)))
        if roll > 0.88:      # brasas: un fuego pequeño en el edificio
            box("Ember%d" % i, (x, ground_y + h * rng.uniform(0.5, 0.9), z), (3, 2, 0.6), ember, (0.0, yaw, 0.0))
    for k in range(6):       # columnas de humo
        az = north + rng.uniform(-arc / 3, arc / 3)
        r = radius + rng.uniform(-10, 40)
        s.node("Smoke%d" % k, "MeshInstance3D", ".", position=v3((math.cos(az) * r, ground_y + 70, math.sin(az) * r)),
               rotation=v3((rng.uniform(-0.1, 0.1), 0.0, rng.uniform(-0.18, 0.18))),
               mesh=s.subres("CylinderMesh", {"top_radius": "16.0", "bottom_radius": "5.0", "height": "150.0", "radial_segments": "10"}), material_override=smoke)


def panorama(s, ground_y: float = 0.0, north: float = -math.pi / 2, far_ground: bool = True, radius: float = 520.0) -> None:
    """Fondo de ciudad en ruinas (imagen elegida por Chris: tools/prerender/backdrops/ciudad_destruida.jpg) como tres paneles lejanos con la niebla
    desactivada y un cielo nublado gris alrededor (en vez del cielo celeste vacío). Los paneles se desvanecen hacia el suelo."""
    import os
    import numpy as np
    from PIL import Image
    root = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    out_dir = root + "/render_src/backdrops"
    os.makedirs(out_dir, exist_ok=True)
    out = out_dir + "/ciudad.png"
    if not os.path.exists(out):
        im = Image.open(root + "/tools/prerender/backdrops/ciudad_destruida.jpg").convert("RGB").crop((0, 0, 1024, 330))
        a = np.asarray(im).astype(np.float32)
        haze = np.array([150.0, 158.0, 168.0])
        a = a * 0.72 + haze * 0.28                                   # bruma de la distancia
        alpha = np.ones(a.shape[:2], np.float32)
        for y in range(a.shape[0]):                                  # se desvanece hacia abajo (el suelo del render la recibe)
            f = (y - 215) / 115.0
            if f > 0:
                alpha[y, :] = max(0.0, 1.0 - f)
        for x in range(60):                                          # bordes laterales suaves
            alpha[:, x] *= x / 60.0
            alpha[:, -1 - x] *= x / 60.0
        rgba = np.dstack([a, alpha * 255.0]).clip(0, 255).astype(np.uint8)
        Image.fromarray(rgba, "RGBA").save(out)
    tex = s.res("res://render_src/backdrops/ciudad.png", "Texture2D")
    w = 2.0 * radius * math.tan(math.radians(31.0))
    h = w * 330.0 / 1024.0
    if far_ground:
        floor = s.subres("StandardMaterial3D", {"albedo_color": col((0.2, 0.21, 0.13)), "roughness": "1.0"})
        s.node("FarGround", "MeshInstance3D", ".", position=v3((0, ground_y - 0.62, 0)), mesh=s.subres("BoxMesh", {"size": v3((1400, 0.2, 1400))}),
               material_override=floor)
    for k, (off, flip) in enumerate(((-1.047, False), (0.0, True), (1.047, False))):
        az = north + off
        mat = s.subres("StandardMaterial3D", {"albedo_texture": tex, "shading_mode": "0", "transparency": "1", "cull_mode": "2", "disable_fog": "true",
                                              "uv1_scale": v3((-1 if flip else 1, 1, 1)), "uv1_offset": v3((1 if flip else 0, 0, 0))})
        yaw = math.atan2(-math.cos(az), -math.sin(az))
        s.node("CityPanel%d" % k, "MeshInstance3D", ".", position=v3((math.cos(az) * radius, ground_y + h / 2 - 2.0, math.sin(az) * radius)),
               rotation=v3((0.0, yaw, 0.0)), mesh=s.subres("QuadMesh", {"size": "Vector2(%.1f, %.1f)" % (w, h)}), material_override=mat)
    cloud = s.subres("StandardMaterial3D", {"albedo_color": col((0.55, 0.6, 0.66)), "shading_mode": "0", "cull_mode": "1", "disable_fog": "true"})
    s.node("CloudCeiling", "MeshInstance3D", ".", position=v3((0, ground_y + 700.0, 0)),
           mesh=s.subres("CylinderMesh", {"top_radius": "%.1f" % (radius + 80), "bottom_radius": "%.1f" % (radius + 80), "height": "1600.0", "radial_segments": "24"}),
           material_override=cloud)
