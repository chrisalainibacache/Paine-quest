"""Busca cómo se cierra la mano sobre el teléfono sin atravesarlo y sin doblar nada hacia atrás. Escribe agarre.json (lo lee reel.py).
Todo en el sistema del teléfono, mano derecha: X = canto derecho, Y = arriba, Z = hacia quien mira la pantalla. Uso: python3 resolver_agarre.py"""
import json
from reel import *
HW, HH, HZ = .0365, .0760, .0042; R = (.0080, .0072, .0062); b = ELLA.b; S = "R"; h = ELLA.arm[S][2]; rng = np.random.default_rng(4)
def sdf(p): q = np.abs(p) - np.array([HW, HH, HZ]); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0)
def rot(ax, deg): return qaxis_v(np.broadcast_to(ax, np.shape(deg) + (3,)), np.radians(np.asarray(deg, float)))
mid = unit(b.P0[bone(ELLA, S, "Middle", "Proximal")] - b.P0[h]); lat = unit(b.P0[bone(ELLA, S, "Index", "Proximal")] - b.P0[bone(ELLA, S, "Little", "Proximal")]); lat = unit(lat - mid * (lat @ mid)); pal = np.cross(lat, mid)   # hacia la palma
if pal[1] > 0: pal = -pal
I = {f: [bone(ELLA, S, f, j) for j in FINGERS[f][1:]] for f in FINGERS}; TIP = {"Index": .021, "Middle": .021, "Ring": .0195, "Little": .0155, "Thumb": .0215}
def hand_frame(fd, up): return qm(frame(unit(fd)[None], up[None])[0], qc(frame(mid[None], pal[None])[0]))
G1, G2, K3, SP = [x.ravel() for x in np.meshgrid(np.arange(-8, 80, 4.), np.arange(8, 108, 5.), (.45, .58, .70), (-1., 0., 1.), indexing="ij")]
def fingers_(H, W, want, wy_free=True):
    out, cost = {}, 0
    for f in ("Index", "Middle", "Ring", "Little"):
        s = np.radians(SPREAD[f] + SP * 5); d = mid * np.cos(s)[:, None] + lat * np.sin(s)[:, None]; a = np.cross(d, pal); a /= np.linalg.norm(a, axis=1, keepdims=True); G3 = G2 * K3
        P = [np.broadcast_to(W + qr(H, b.P0[I[f][0]] - b.P0[h]), d.shape)]; L = [np.linalg.norm(b.P0[I[f][1]] - b.P0[I[f][0]]), np.linalg.norm(b.P0[I[f][2]] - b.P0[I[f][1]]), TIP[f]]; pen = 0
        for k, tot in enumerate((G1, G1 + G2, G1 + G2 + G3)):
            e = qr(np.broadcast_to(H, d.shape[:1] + (4,)), qr(rot(a, tot) if False else qaxis_v(a, np.radians(tot)), d)); 
            for u in (.25, .5, .75, 1.): pen = pen + np.maximum(0, R[k] * (1.0 if u < 1 or k < 2 else .8) - sdf(P[-1] + e * L[k] * u)) ** 2
            P.append(P[-1] + e * L[k])
        tip = P[3]; pad = sdf(tip); t = want[f]; c = pen * 6e5 + ((tip[:, 0] - t[0]) / .004) ** 2 + ((tip[:, 2] - t[1]) / .004) ** 2 + .15 * ((P[2][:, 2] + .004) / .010) ** 2 + .00025 * (G1 - 28) ** 2 + .00015 * (G2 - 55) ** 2 + .12 * SP ** 2 + (np.maximum(0, sdf(P[1]) - R[0] - .004) / .012) ** 2 * .5
        j = c.argmin(); out[f] = [round(float(x[j]), 1) for x in (G1, G2, G3)] + [round(float(SPREAD[f] + SP[j] * 5), 1)]; cost += c[j]; out[f + "_"] = [round(float(x) * 1000, 1) for x in tip[j]] + [round(float(pen[j]) * 1e6, 1)]
    return out, cost
def palm_pen(H, W):
    c = 0
    for f in ("Index", "Middle", "Ring", "Little"):
        m = W + qr(H, b.P0[I[f][0]] - b.P0[h])
        for u in (.35, .7, 1.): q = W * (1 - u) + m * u; s = sdf(q) - .0125; c += (np.maximum(0, -s) / .003) ** 2 + (np.maximum(0, s - .004) / .012) ** 2 * .3
    return c
TH = I["Thumb"]; d0 = unit(b.P0[TH[1]] - b.P0[TH[0]]); a0 = qr(b.R[TH[2]], v(0, 0, 1.)); a0 = unit(a0 - d0 * (a0 @ d0)); b0 = np.cross(a0, d0)
def thumb_(H, W, tip, n, press, N=60000, seed=0, near=None):
    r = np.random.default_rng(seed); lo, hi = np.array([-38, -40, -10, 2, 4.]), np.array([50, 45, 45, 50, 62.]); q = lo + (hi - lo) * r.random((N, 5))
    for it in range(5):
        Q = qm(qm(rot(d0, q[:, 2]), rot(b0, q[:, 1])), rot(a0, q[:, 0])); Hb = np.broadcast_to(H, Q.shape); Q = qm(Hb, Q); P = [np.broadcast_to(W + qr(H, b.P0[TH[0]] - b.P0[h]), (len(q), 3))]; L = [np.linalg.norm(b.P0[TH[1]] - b.P0[TH[0]]), np.linalg.norm(b.P0[TH[2]] - b.P0[TH[1]]), TIP["Thumb"]]; pen = 0
        for k, tot in enumerate((0 * q[:, 0], q[:, 3], q[:, 3] + q[:, 4])):
            e = qr(qm(Q, rot(a0, tot)), np.broadcast_to(d0, P[0].shape))
            for u in (.4, .7, 1.): pen = pen + np.maximum(0, (.0115, .0095, .0080 if press < 1 else .0070)[k] - sdf(P[-1] + e * L[k] * u)) ** 2
            P.append(P[-1] + e * L[k])
        pad = qr(qm(Q, rot(a0, q[:, 3] + q[:, 4])), np.broadcast_to(b0, P[0].shape)); c = pen * 6e5 + (np.linalg.norm(P[3] - tip, axis=1) / (.003 if press or near is not None else .006)) ** 2 + 3.0 * (1 - pad @ n) + .003 * (q[:, 3] - 16) ** 2 + .003 * (q[:, 4] - 24) ** 2 + .0025 * (q[:, :3] ** 2).sum(1)
        if near is not None: c = c + .002 * ((q - near) ** 2).sum(1)
        k = c.argsort()[:300]; best = q[k[0]]; info = [round(float(x) * 1000, 1) for x in P[3][k[0]]] + [round(float(c[k[0]]), 2), round(float(pen[k[0]]) * 1e6, 1)]
        q = np.clip(q[k][r.integers(0, 300, N // 3)] + r.normal(0, 1, (N // 3, 5)) * 9 * .5 ** it, lo, hi); q[0] = best
    return [round(float(x), 1) for x in best], info
def solve(nm, ranges, want, thumbs, n=700):
    best = None
    for it in range(n * 2):
        x = np.array([rng.uniform(*r) for r in ranges]) if it < n else best[1] + rng.normal(0, 1, len(ranges)) * np.array([(r[1] - r[0]) * .08 for r in ranges]); x = np.clip(x, [r[0] for r in ranges], [r[1] for r in ranges])
        wx, wy, wz, inc, tx = x; W = v(wx, wy, wz); fd = v(-np.sqrt(1 - inc ** 2), inc, tx); up = v(0, 0, 1.); H = hand_frame(fd, up); f, c = fingers_(H, W, want); c += palm_pen(H, W)
        if c < (best[0] if best else 1e9): c += sum(thumb_(H, W, v(*tp), unit(v(*n_)), pr, N=2500)[1][3] for tp, n_, pr in list(thumbs.values())[-2:]) * .5
        if best is None or c < best[0]: best = (c, x, f, H, W, fd)
    c, x, f, H, W, fd = best; print(nm, "costo", round(float(c), 2), x.round(3)); [print("  ", k, q) for k, q in f.items()]; out = dict(wrist=[float(round(q, 4)) for q in W], fingers=[float(round(q, 4)) for q in unit(fd)], bends={k: q for k, q in f.items() if k[-1] != "_"}, thumb={}); near = None
    for t_, (tip, n_, pr) in thumbs.items(): q, info = thumb_(H, W, v(*tip), unit(v(*n_)), pr, near=None if t_ == 'rest' else near); near = np.array(q); out["thumb"][t_] = q; print("   pulgar", t_, q, info)
    return out
A = {}
A["leer"] = solve("leer", [(.040, .110), (-.165, -.080), (-.045, -.012), (.10, .85), (-.15, .35)], {"Index": (-.0335, .0088), "Middle": (-.0320, .0092), "Ring": (-.0320, .0092), "Little": (-.0335, .0085)},
    dict(rest=((.0445, .012, .006), (-1, 0, -.4), 0), contesta=((.018, -.043, .0112), (-.4, 0, -1), 1), over=((.014, -.046, .0190), (-.5, 0, -1), 0), push=((.013, -.049, .0112), (-.4, 0, -1), 1)))
A["oido"] = solve("oido", [(.045, .110), (-.120, -.050), (-.045, -.012), (.25, .70), (-.15, .35)], {"Index": (-.0385, .0040), "Middle": (-.0375, .0060), "Ring": (-.0365, .0070), "Little": (-.0365, .0070)},
    dict(rest=((.0445, .022, .001), (-1, 0, -.2), 0)))
json.dump(A, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "agarre.json"), "w"), indent=1)
