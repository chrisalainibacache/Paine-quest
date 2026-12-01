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
