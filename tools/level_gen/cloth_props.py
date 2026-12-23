import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
# Cosas blandas con malla propia: sacos llenos y un abrigo botado. Con cápsulas y cajas parecían panes y tablas negras.
# Mallas en assets/props/cloth/*.obj; piezas en levels/kit/props/ (sack_pallet, coat_bottle). Origen: en el piso, al centro.
MESH_DIR = "assets/props/cloth/"
OUT = REPO + "/levels/kit/props/"

class Cloth:
    def __init__(self): self.v, self.f = [], []
    def pillow(self, half, at, yaw=0.0, folds=0.006, seed=0.0, tilt=0.0, bend=0.0, flat=0.72, nu=16, nv=10):
        """Bolsa cosida de medias medidas (largo, alto, ancho): guatona al medio, aplastada abajo y con las cuatro puntas salidas."""
        L, H, W = half; cy, sy = math.cos(yaw), math.sin(yaw); base = {}
        def point(i, j, up):
            s, q = 2 * i / nu - 1, 2 * j / nv - 1
            puff = (max(0.0, 1 - abs(s) ** 3) * max(0.0, 1 - abs(q) ** 2.6)) ** 0.55
            x = L * s * (1 - 0.09 * (1 - q * q) * abs(s)); z = W * q * (1 - 0.07 * (1 - s * s) * abs(q))
            wr = folds * (math.sin(9 * q + 3 * s + seed) * abs(s) + 0.6 * math.sin(7 * s + 2.5 * q + 2 * seed) + 0.4 * math.sin(13 * s * q + seed))
            y = (H * puff + wr * min(1, 3 * puff)) if up else -H * flat * puff
            z += bend * s * s; y += tilt * s * L
            return (at[0] + x * cy + z * sy, at[1] + y, at[2] - x * sy + z * cy)
        for up in (True, False):
            for i in range(nu + 1):
                for j in range(nv + 1):
                    if not up and (i in (0, nu) or j in (0, nv)): base[(up, i, j)] = base[(True, i, j)]; continue
                    base[(up, i, j)] = len(self.v); self.v.append(point(i, j, up))
            for i in range(nu):
                for j in range(nv):
                    a, b, c, d = (base[(up, i, j)], base[(up, i, j + 1)], base[(up, i + 1, j + 1)], base[(up, i + 1, j)])
                    self.f += [(a, b, c), (a, c, d)] if up else [(a, c, b), (a, d, c)]
    def loft(self, rings):
        """Cuerpo que une anillos de puntos (del mismo largo) y cierra los extremos en su centro."""
        m = len(rings[0]); start = len(self.v); self.v += [p for r in rings for p in r]
        at = lambda i, j: start + i * m + j % m
        for i in range(len(rings) - 1):
            for j in range(m): self.f += [(at(i, j), at(i, j + 1), at(i + 1, j + 1)), (at(i, j), at(i + 1, j + 1), at(i + 1, j))]
        for i, flip in ((0, True), (len(rings) - 1, False)):
            c = len(self.v); self.v.append(tuple(sum(p[k] for p in rings[i]) / m for k in range(3)))
            for j in range(m): self.f.append((c, at(i, j + 1), at(i, j)) if flip else (c, at(i, j), at(i, j + 1)))
    def band(self, path, across, w, t=0.006):
        """Correa: cinta de ancho w que sigue una curva. across = dirección del ancho; None = de canto en el plano XY (un asa pegada al costado)."""
        rings = []; flat = across
        for i, p in enumerate(path):
            a, b = path[max(0, i - 1)], path[min(len(path) - 1, i + 1)]; d = [b[k] - a[k] for k in range(3)]
            if flat is None: h = math.hypot(d[0], d[1]) or 1.0; across = (-d[1] / h, d[0] / h, 0.0)
            n = [d[1] * across[2] - d[2] * across[1], d[2] * across[0] - d[0] * across[2], d[0] * across[1] - d[1] * across[0]]
            l = math.sqrt(sum(x * x for x in n)) or 1.0; n = [x / l * t for x in n]
            rings.append([tuple(p[k] + s * across[k] * w / 2 + q * n[k] for k in range(3)) for s, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        self.loft(rings)
    def save(self, name):
        n = [[0.0, 0.0, 0.0] for _ in self.v]
        for a, b, c in self.f:
            p, q, r = self.v[a], self.v[b], self.v[c]; e, g = [q[k] - p[k] for k in range(3)], [r[k] - p[k] for k in range(3)]
            w = (e[1] * g[2] - e[2] * g[1], e[2] * g[0] - e[0] * g[2], e[0] * g[1] - e[1] * g[0])
            for i in (a, b, c):
                for k in range(3): n[i][k] += w[k]
        out = ["# generado por tools/level_gen/cloth_props.py", "o " + name] + ["v %.4f %.4f %.4f" % p for p in self.v]
        for w in n:
            l = math.sqrt(sum(x * x for x in w)) or 1.0; out.append("vn %.3f %.3f %.3f" % tuple(x / l for x in w))
        out += ["f %d//%d %d//%d %d//%d" % (a + 1, a + 1, b + 1, b + 1, c + 1, c + 1) for a, b, c in self.f]
        os.makedirs(os.path.join(REPO, MESH_DIR), exist_ok=True)
        open(os.path.join(REPO, MESH_DIR, name + ".obj"), "w").write("\n".join(out) + "\n")
        return "res://" + MESH_DIR + name + ".obj"

def tex(s, name): return s.res("res://levels/kit/materials/%s.tres" % name, "Material")
def smat(s, c, rough): return s.subres("StandardMaterial3D", {"albedo_color": col(c), "roughness": fmt(rough), "metallic": "0.0"})
def prim(s, name, kind, props, mat, pos, rot=None):
    p = {"position": v3(pos), "mesh": s.subres(kind, props), "material_override": mat}
    if rot: p["rotation"] = v3(rot)
    s.node(name, "MeshInstance3D", ".", **p)

# --- Sacos de ripio (50 × 38 × 15 cm) trabados sobre un pallet de 1,2 × 1,0 m
QUARTER = math.pi / 2
c = Cloth(); n = 0
for y, sacks in ((0.215, ((-0.29, -0.23, 0.05), (0.29, -0.24, -0.04), (-0.28, 0.23, -0.06), (0.3, 0.24, 0.03))),
                 (0.345, ((-0.38, 0.0, QUARTER + 0.05), (0.02, 0.02, QUARTER - 0.07), (0.4, -0.03, QUARTER + 0.04))),
                 (0.475, ((-0.17, 0.02, 0.12), (0.33, 0.05, QUARTER - 0.2)))):
    for x, z, yaw in sacks:
        c.pillow((0.31, 0.085, 0.22), (x, y, z), yaw, seed=n * 1.7, folds=0.008); n += 1
s = Scene(); s.node("SackPallet", "Node3D"); wood = tex(s, "planks")
for i in range(5): prim(s, "Deck%d" % i, "BoxMesh", {"size": v3((1.2, 0.025, 0.14))}, wood, (0, 0.1325, -0.42 + i * 0.21))
for i, z in enumerate((-0.42, 0.0, 0.42)): prim(s, "Runner%d" % i, "BoxMesh", {"size": v3((1.2, 0.12, 0.09))}, wood, (0, 0.06, z))
s.node("Sacks", "MeshInstance3D", ".", mesh=s.res(c.save("sacks"), "ArrayMesh"), material_override=tex(s, "canvas"))
s.node("Col", "StaticBody3D", ".", position=v3((0, 0.3, 0)))
s.node("Shape", "CollisionShape3D", "Col", shape=s.subres("BoxShape3D", {"size": v3((1.2, 0.6, 1.0))}))
s.save(OUT + "sack_pallet.tscn")

# --- Abrigo botado (espalda, dos mangas y cuello) y botella de pisco vacía
c = Cloth()
c.pillow((0.38, 0.06, 0.22), (0, 0.04, 0), 0.15, folds=0.03, seed=0.6, nu=26, nv=18)
c.pillow((0.24, 0.05, 0.2), (0.14, 0.075, 0.02), -0.5, folds=0.026, seed=3.0, nu=20, nv=16)
c.pillow((0.29, 0.045, 0.08), (0.06, 0.05, 0.27), -0.35, folds=0.014, seed=2.0, bend=0.1)
c.pillow((0.26, 0.045, 0.08), (0.24, 0.045, -0.22), 0.9, folds=0.014, seed=4.1, bend=-0.08)
c.pillow((0.13, 0.03, 0.05), (0.33, 0.1, -0.02), QUARTER - 0.1, folds=0.006, seed=1.0, nu=10, nv=6)
s = Scene(); s.node("CoatBottle", "Node3D"); glass = smat(s, (0.24, 0.36, 0.2), 0.2)
s.node("Coat", "MeshInstance3D", ".", mesh=s.res(c.save("coat"), "ArrayMesh"), material_override=smat(s, (0.2, 0.16, 0.13), 0.95))
prim(s, "Bottle", "CylinderMesh", {"top_radius": "0.038", "bottom_radius": "0.038", "height": "0.2", "radial_segments": "10", "rings": "1"}, glass, (-0.45, 0.038, 0.12), (QUARTER, 0, 0.7))
prim(s, "Neck", "CylinderMesh", {"top_radius": "0.015", "bottom_radius": "0.015", "height": "0.09", "radial_segments": "8", "rings": "1"}, glass, (-0.543, 0.038, 0.231), (QUARTER, 0, 0.7))
s.save(OUT + "coat_bottle.tscn")

def superellipse(a, b, n, seg):
    """Contorno cerrado de medias medidas a × b; con n grande las esquinas se cuadran."""
    out = []
    for i in range(seg):
        c, d = math.cos(2 * math.pi * i / seg), math.sin(2 * math.pi * i / seg)
        out.append((a * math.copysign(abs(c) ** (2 / n), c), b * math.copysign(abs(d) ** (2 / n), d)))
    return out

def bag(name, body, trim, color, color_trim):
    s = Scene(); s.node("Bag", "Node3D")
    s.node("Body", "MeshInstance3D", ".", mesh=s.res(body.save(name), "ArrayMesh"), material_override=smat(s, color, 0.9))
    s.node("Trim", "MeshInstance3D", ".", mesh=s.res(trim.save(name + "_correas"), "ArrayMesh"), material_override=smat(s, color_trim, 0.75))
    s.save(OUT + name + ".tscn")

# --- Bolso de viaje de lona (56 × 27 × 28 cm) con cierre, dos asas caídas y punteras
def duffel(x, grow=0.0):
    k = max(0.0, 1 - abs(x / 0.285) ** 7) ** 0.5; sag = 0.018 * math.cos(x * 17) - 0.012 * abs(x) / 0.28
    return [(x, max(0.0, 0.128 + (0.118 + sag + grow) * k * q + 0.004 * math.sin(31 * x + 5 * z) * k), (0.135 + grow) * k * z) for z, q in superellipse(1, 1, 2.5, 20)][::-1]
b = Cloth(); b.loft([duffel(-0.28 + 0.56 * i / 22) for i in range(23)])
t = Cloth()
for x0, x1 in ((-0.262, -0.2), (0.2, 0.262)): t.loft([duffel(x0 + (x1 - x0) * i / 4, 0.004) for i in range(5)])
t.band([(-0.19 + 0.38 * i / 12, 0.128 + 0.118 + 0.018 * math.cos((-0.19 + 0.38 * i / 12) * 17) + 0.004, 0.0) for i in range(13)], (0, 0, 1), 0.022, 0.003)
for side in (-1, 1):                                                                     # asas: suben por el costado y caen hacia afuera
    arc = [(-0.1, 0.02, 0.112), (-0.1, 0.08, 0.137), (-0.1, 0.16, 0.136), (-0.095, 0.225, 0.108), (-0.07, 0.272, 0.1), (-0.03, 0.29, 0.108), (0.03, 0.29, 0.108), (0.07, 0.272, 0.1),
           (0.095, 0.225, 0.108), (0.1, 0.16, 0.136), (0.1, 0.08, 0.137), (0.1, 0.02, 0.112)]
    t.band([(x, y, side * z) for x, y, z in arc][::side], None, 0.026, 0.004)
bag("bag_bolso", b, t, (0.38, 0.13, 0.1), (0.62, 0.5, 0.33))

# --- Mochila de lona (30 × 43 × 20 cm) parada, con bolsillo, tapa, asa y tirantes
def pack(y, w, d, z, n=3.2): return [(w * a, y, z + d * c) for a, c in superellipse(1, 1, n, 20)][::-1]
b = Cloth()
b.loft([pack(0.43 * i / 18, 0.15 * k * (1 - 0.12 * i / 18), 0.095 * k * (1 - 0.2 * i / 18), -0.01 * i / 18) for i in range(19) for k in [max(0.05, 1 - abs(2 * i / 18 - 1) ** 9) ** 0.5]])
b.loft([pack(0.03 + 0.19 * i / 10, 0.115 * k, 0.045 * k, 0.092) for i in range(11) for k in [max(0.05, 1 - abs(2 * i / 10 - 1) ** 7) ** 0.5]])
t = Cloth()
t.loft([pack(0.3 + 0.137 * i / 8, 0.152 * k * (1 - 0.1 * i / 8), 0.1 * k * (1 - 0.1 * i / 8), -0.005) for i in range(9) for k in [max(0.05, 1 - (i / 8) ** 9) ** 0.5]])
for x in (-0.06, 0.06):
    t.band([(x, 0.31, 0.098), (x, 0.24, 0.1), (x, 0.21, 0.142), (x, 0.08, 0.142)], (1, 0, 0), 0.022, 0.004)
    t.band([(x, 0.4, -0.09), (x * 1.3, 0.3, -0.125), (x * 1.5, 0.15, -0.12), (x * 1.6, 0.03, -0.09)], (1, 0, 0), 0.045, 0.006)
t.band([(-0.04, 0.43, -0.05), (-0.03, 0.46, -0.05), (0.03, 0.46, -0.05), (0.04, 0.43, -0.05)], (0, 0, 1), 0.022, 0.005)
bag("bag_mochila", b, t, (0.27, 0.29, 0.17), (0.16, 0.13, 0.1))

# --- Maleta rígida acostada (68 × 21 × 46 cm) con junta, cantoneras, broches y asa al frente (+Z)
def shell(y0, y1, grow=0.0, n=9.0, steps=8):
    out = []
    for i in range(steps + 1):
        q = 2 * i / steps - 1; k = 1 - 0.045 * abs(q) ** 6
        out.append([((0.34 + grow) * k * a, y0 + (y1 - y0) * i / steps, (0.225 + grow) * k * c) for a, c in superellipse(1, 1, n, 28)][::-1])
    return out
b = Cloth(); b.loft(shell(0.0, 0.2))
t = Cloth(); t.loft(shell(0.106, 0.118, 0.004, steps=2))
for x in (-0.2, 0.2):
    t.band([(x, 0.0, -0.232), (x, 0.206, -0.23), (x, 0.206, 0.23), (x, 0.0, 0.232)][::-1], (1, 0, 0), 0.035, 0.004)
    t.loft([[(x * 0.55 + a, 0.085 + 0.05 * i / 2, 0.232 + c) for a, c in superellipse(0.022, 0.008, 6, 12)][::-1] for i in range(3)])
t.band([(-0.07, 0.112, 0.225), (-0.06, 0.112, 0.262), (0.06, 0.112, 0.262), (0.07, 0.112, 0.225)], (0, 1, 0), 0.026, 0.007)
bag("suitcase", b, t, (0.36, 0.21, 0.11), (0.5, 0.42, 0.28))
