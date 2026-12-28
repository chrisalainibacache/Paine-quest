"""Pedazos de un túnel de ladrillo y hormigón que se vino abajo: trozos de bóveda, hormigón partido, piedras de la tierra de arriba, ladrillos sueltos,
durmientes y un riel. Cada uno es un bloque cortado por planos al azar (así se parte la piedra), con la cara de la rotura áspera.
Uso: python3 tools/cinematics/escombros.py <salida.json>; después tools/cinematics/escombros_cae.gd los hace caer y guarda la caída."""
import json, sys
import numpy as np


def poly_box(s):
    x, y, z = np.array(s) / 2; c = [np.array([a, b, d], float) for a in (-x, x) for b in (-y, y) for d in (-z, z)]
    return [[c[i] for i in f] for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
def cut(faces, n, d):
    """deja lo que queda de este lado del plano n·x = d y tapa el corte."""
    out, edge = [], []
    for f in faces:
        g = []
        for a, b in zip(f, f[1:] + f[:1]):
            da, db = a @ n - d, b @ n - d
            if da <= 0: g.append(a)
            if (da < 0 < db) or (db < 0 < da): p = a + (b - a) * (da / (da - db)); g.append(p); edge.append(p)
            elif da == 0: edge.append(a)
        if len(g) >= 3: out.append(g)
    if len(edge) >= 3:
        c = np.mean(edge, 0); u = np.cross(n, [.31, .77, .55]); u /= np.linalg.norm(u); w = np.cross(n, u); edge.sort(key=lambda p: np.arctan2((p - c) @ w, (p - c) @ u)); g = [edge[0]]
        for p in edge[1:]:
            if np.linalg.norm(p - g[-1]) > 1e-4: g.append(p)
        if len(g) >= 3: out.append(g)
    return out
def noise3(p, seed):
    """ruido suave (suma de ondas en direcciones al azar), para que las caras no queden lisas."""
    r = np.random.RandomState(seed); v = np.zeros(len(p))
    for f, a in ((5, .5), (11, .3), (23, .2)):
        for _ in range(4): k = r.normal(size=3); k *= f / np.linalg.norm(k); v += a / 4 * np.sin(p @ k + r.rand() * 6.28)
    return v
def piece(size, cuts, seed, rough=.03, detail=1, tile=2.0, keep=.62, chip=True):
    """keep: qué tan afuera pasan los cortes (1 = apenas las esquinas)."""
    r = np.random.RandomState(seed); s = np.array(size, float); f = poly_box(s)
    for _ in range(cuts):
        n = r.normal(size=3); n /= np.linalg.norm(n); f = cut(f, n, np.abs(n) @ (s / 2) * (keep + (.98 - keep) * r.rand()))
    tri = [];  hull = np.unique(np.round(np.concatenate([np.array(x) for x in f]), 4), axis=0)
    for g in f:
        c = np.mean(g, 0)
        if len(g) == 3: tri.append(g); continue
        for a, b in zip(g, g[1:] + g[:1]): tri.append([a, b, c])
    for _ in range(detail): tri = [t for a, b, c in tri for t in ((a, (a + b) / 2, (a + c) / 2), ((a + b) / 2, b, (b + c) / 2), ((a + c) / 2, (b + c) / 2, c), ((a + b) / 2, (b + c) / 2, (a + c) / 2))]
    T = np.array(tri); T = T[np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-6]; flat = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); flat /= np.linalg.norm(flat, axis=1, keepdims=True) + 1e-9; mid = T.mean(1); sign = np.sign((flat * mid).sum(1)); flat *= sign[:, None]; bad = sign < 0; T[bad] = T[bad][:, ::-1]
    V = T.reshape(-1, 3); k = np.round(V, 4); u, inv = np.unique(k, axis=0, return_inverse=True); inv = inv.reshape(-1); d = u / (np.linalg.norm(u, axis=1, keepdims=True) + 1e-9); u2 = u + d * (noise3(u * 1.0 + seed, seed) * rough)[:, None]; T = u2[inv].reshape(-1, 3, 3)
    fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-9
    N = np.repeat(fn, 3, 0); acc = {}   # normales suaves solo entre caras casi paralelas: los cantos quedan vivos
    for i, q in enumerate(inv): acc.setdefault(q, []).append(i)
    S = N.copy()
    for q, L in acc.items():
        for i in L: S[i] = sum(N[j] for j in L if N[i] @ N[j] > .80)
    S = np.where(np.linalg.norm(S, axis=1, keepdims=True) > 1e-6, S, np.repeat(flat, 3, 0)); S /= np.linalg.norm(S, axis=1, keepdims=True); ax = np.abs(np.repeat(flat, 3, 0)).argmax(1); P = T.reshape(-1, 3); off = r.rand(2) * 3
    UV = np.where((ax == 0)[:, None], P[:, [2, 1]], np.where((ax == 1)[:, None], P[:, [0, 2]], P[:, [0, 1]])) * np.array([1, -1]) / tile + off
    return dict(v=P[:, :].round(4).tolist(), n=S.round(3).tolist(), uv=UV.round(4).tolist(), hull=hull.round(4).tolist())


K = []
def add(mat, count, scale, *a, **k): d = piece(*a, **k); d.update(mat=mat, count=count, scale=scale); K.append(d)
for i, s in enumerate(((1.15, .42, .85), (.95, .40, .70), (.75, .38, .62), (1.05, .40, .55))): add("ladrillo", 5, (.62, 1.05), s, 13, 100 + i, rough=.07, detail=1, tile=1.5, keep=.55)      # trozos de la bóveda, con sus hiladas a la vista
for i, s in enumerate(((1.0, .45, .75), (.80, .55, .60), (.62, .42, .50))): add("hormigon", 6, (.55, 1.05), s, 16, 200 + i, rough=.10, detail=1, tile=1.1, keep=.50)
for i, s in enumerate(((.46, .30, .36), (.36, .26, .30), (.30, .22, .26))): add("hormigon", 18, (.6, 1.15), s, 13, 230 + i, rough=.035, detail=0, tile=.8, keep=.50)
for i, s in enumerate(((.60, .46, .52), (.42, .34, .38), (.28, .22, .25))): add("piedra", (8, 18, 34)[i], (.7, 1.2), s, 13, 300 + i, rough=.04, detail=1 if i == 0 else 0, tile=1.1)
for i in range(3): add("suelto", 48, (.92, 1.08), (.235, .068, .112), 3 + 2 * i, 400 + i, rough=.002, detail=0, tile=.9, keep=.80 - .12 * i)
add("durmiente", 5, (.8, 1.0), (1.9, .15, .22), 4, 500, rough=.006, detail=0, tile=1.4, keep=.90); add("riel", 2, (.8, 1.0), (2.6, .13, .065), 0, 510, rough=0, detail=0, tile=.8)
json.dump(K, open(sys.argv[1], "w")); print(len(K), "formas,", sum(k["count"] for k in K), "pedazos,", sum(k["count"] * len(k["v"]) // 3 for k in K), "triángulos")
