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
