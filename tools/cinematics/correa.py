"""Mide el torso de Salinas y arma el fusil terciado: la correa rodea el cuerpo por encima del uniforme y el fusil va apoyado en la espalda.
Escribe correa.json: piezas en metros respecto del pecho (Bip01 Spine2), con el cuerpo en reposo. Uso: python3 tools/cinematics/correa.py"""
import os, sys, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from blender_lib import *
from mathutils.bvhtree import BVHTree
from cast import SALINAS, TENIENTE, frame
reset(); objs, _ = imp(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/characters/salinas/salinas.glb"))
V, T = [], []
for o in [o for o in objs if o.type == "MESH" and len(o.data.polygons) > 1500]:
    k = len(V); V += [o.matrix_world @ x.co for x in o.data.vertices]; T += [[k + i for i in p.vertices] for p in o.data.polygons]
tree = BVHTree.FromPolygons(V, T); C = SALINAS.P0[TENIENTE.spine]; B = lambda p: Vector((p[0], -p[2], p[1])); G = lambda p: np.array([p[0], p[2], -p[1]])
u = lambda a: np.asarray(a, float) / np.linalg.norm(a)
SH, HI = C + [.105, .20, 0], C + [-.17, -.30, 0]   # hombro izquierdo y cadera derecha
ax = u(SH - HI); mid = (SH + HI) / 2; fw = np.array([0, 0, 1.]); half = np.linalg.norm(SH - HI) / 2
def surface(o, d, far=.40):
    """último punto del torso saliendo desde adentro."""
    hit, at = None, 0.
    while at < far:
        p, n, _, dist = tree.ray_cast(B(o + d * at), B(d), far - at)
        if p is None: break
        hit = G(p); at += dist + .002
    return hit
ring = []
for a in np.linspace(0, 2 * np.pi, 48, endpoint=False):
    d = u(ax * np.cos(a) * 1.0 + fw * np.sin(a)); o = mid + ax * np.cos(a) * half * .55; h = surface(o, d); ring.append((h if h is not None else o + d * .16) + d * .007)
ring = np.array(ring); print(np.round(ring - C, 3)[::4])
for _ in range(2): ring = (ring * 2 + np.roll(ring, 1, 0) + np.roll(ring, -1, 0)) / 4
out = []; cen = ring.mean(0)
for i in range(48):
    a, b = ring[i], ring[(i + 1) % 48]; y = u(b - a); n = u((a + b) / 2 - cen); x = u(np.cross(y, n)); q = frame(x[None], y[None])[0]
    out.append(dict(caja=[.034, float(np.linalg.norm(b - a)) + .006, .004], p=[*np.round((a + b) / 2 - C, 5)], q=[*np.round(q, 5)], col=[.085, .095, .055], rug=.9))
# el fusil: de costado contra la espalda, la culata asoma sobre el hombro izquierdo
S = lambda x, y: surface(C + [x, y, 0], np.array([0, 0, -1.]))
D = u([-.46, -.89, 0])   # el cañón apunta abajo, a su cadera derecha: la misma diagonal que la correa
pts = [C + D * s for s in (-.30, -.15, 0, .15, .30)]; back = [S(*(p - C)[:2]) for p in pts]; back = [b for b in back if b is not None]; z = min(b[2] for b in back) - .034; print("espalda", np.round([b - C for b in back], 3), z - C[2])
q = frame(np.array([[0, 0, 1.]]), np.cross(D, [0, 0, 1.])[None])[0]; base = np.array([C[0], C[1] - .06, z]) - D * .234
json.dump(dict(correa=out, fusil=dict(p=[*np.round(base - C, 5)], q=[*np.round(q, 5)])), open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "correa.json"), "w"))
