# Piezas comunes de las salas exteriores del capítulo 2 (la vía de noche).
import math
from roomkit import *

def night(k, fog=0.05):
    # Noche legible en el teléfono: ambiente y luna fuertes, niebla azulada (no negra).
    k.env((0.07, 0.08, 0.11), (0.42, 0.45, 0.55), 1.0, (0.13, 0.14, 0.19), fog * 0.7)
    k.s.node("Moon", "DirectionalLight3D", ".", rotation=v3((-0.95, 0.6, 0)), light_color=col((0.6, 0.68, 0.88)), light_energy="0.75")

def track_bed(k, x0, x1, z0, z1, track_z=None, track_len=None, track_x=None, track_rot=0.0):
    W, D = x1 - x0, z1 - z0
    k.block("Ground", "Ground", ((x0 + x1) / 2, -0.5, (z0 + z1) / 2), (W + 0.6, 1, D + 0.6), "gravel")
    if track_z is not None:
        length = track_len or W
        cx = track_x if track_x is not None else (x0 + x1) / 2
        p = {"position": v3((cx, 0.0, track_z)), "script": k.s.res("res://levels/kit/rail_track.gd", "Script"),
             "length": fmt(float(length)), "sleeper_material": k.s.res(M("wood"), "Material"), "rail_material": k.s.res(M("metal"), "Material")}
        if track_rot: p["rotation"] = v3((0, track_rot, 0))
        k.s.node("Track%s" % fmt(float(cx)).replace("-", "m").replace(".", "_"), "Node3D", "Ground", **p)

def mouth_debris(k, x, z, side, prefix="Mouth", solid=False):
    """Escombros y una reja caída en la boca de un túnel cerrado (sirve a la pared invisible de detrás).
    `x`: cara interior del muro; `side` = +1 si la sala queda hacia +X (boca oeste), -1 si hacia -X. Va en Interactables (en vivo)."""
    cx = x + side * 0.5
    k.block(prefix + "Mound", "Interactables", (cx, 0.28, z), (0.9, 0.56, 3.0), "concrete_wall", solid=solid)
    k.block(prefix + "SlabA", "Interactables", (cx + side * 0.05, 0.66, z - 0.7), (0.5, 0.25, 1.1), "concrete_wall", solid=False, rot=(0, 0.3, 0.35 * side))
    k.block(prefix + "SlabB", "Interactables", (cx, 0.74, z + 0.75), (0.45, 0.25, 1.0), "old_bricks_wall", solid=False, rot=(0.3, -0.2, -0.3 * side))
    for i in range(8):   # reja caída: el pie en el suelo y apoyada en el canto del montón
        k.block("%sBar%d" % (prefix, i), "Interactables", (cx + side * 0.3, 0.835, z - 1.4 + i * 0.4), (0.05, 1.9, 0.05), "rust", solid=False, rot=(0, 0, 0.5 * side))
    for j, h in enumerate((0.4, 1.3)):   # travesaños sobre los barrotes, a la inclinación de la reja
        k.block("%sRail%d" % (prefix, j), "Interactables", (cx + side * (0.76 - h * math.tan(0.5)), h, z), (0.06, 0.06, 3.1), "metal", solid=False, rot=(0, 0, 0.5 * side))

def walls(k, x0, x1, z0, z1, h=5.8, north="old_bricks_wall", south="concrete_wall", west="concrete_wall", east="concrete_wall", skip=()):
    W, D = x1 - x0, z1 - z0
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    k.block("NorthWall", "Walls", (cx, h / 2 - 0.3, z0 - 0.15), (W + 0.6, h, 0.3), north)
    k.block("SouthWall", "Walls", (cx, h / 2 - 0.3, z1 + 0.15), (W + 0.6, h, 0.3), south)
    if "W" not in skip:
        k.block("WestWall", "Walls", (x0 - 0.15, h / 2 - 0.3, cz), (0.3, h, D), west)
    if "E" not in skip:
        k.block("EastWall", "Walls", (x1 + 0.15, h / 2 - 0.3, cz), (0.3, h, D), east)

def fence_top(k, x0, x1, z, y, prefix="Fence"):
    n = int((x1 - x0) / 1.8) + 1
    for i in range(n):
        k.block("%sPost%d" % (prefix, i), "Walls", (x0 + i * 1.8, y + 0.5, z), (0.06, 1.0, 0.06), "metal", solid=False)
    k.block("%sRail" % prefix, "Walls", ((x0 + x1) / 2, y + 0.95, z), (x1 - x0, 0.05, 0.05), "metal", solid=False)
    k.block("%sRail2" % prefix, "Walls", ((x0 + x1) / 2, y + 0.5, z), (x1 - x0, 0.04, 0.04), "metal", solid=False)

def luggage(k, name, pos, rot=0.0, size=(0.6, 0.4, 0.35), mat="planks"):
    k.block(name, "Props", (pos[0], size[1] / 2, pos[2]), size, mat, solid=False, rot=(0, rot, 0))
