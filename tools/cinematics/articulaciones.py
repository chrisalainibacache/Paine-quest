"""Brazos como los de una persona. La mano ya está donde y como la pide la escena; aquí se decide lo demás: hacia dónde apunta el codo, cuánto rota el
antebrazo y cuánto queda en la muñeca. Antes el giro completo caía en la muñeca (el antebrazo no pronaba) y se veía quebrada.
Medidas (grados): flex (+ hacia la palma), desv (+ hacia el pulgar), prona (0 = pulgar hacia el hombro; + palma hacia afuera), codo (0 = derecho)."""
import json, struct
import numpy as np
from cast import *
from choreo import Pose, FPS, gauss, qaxis_v, frame

FLEX, DESV, PRONA, CODO = (-65, 70), (-32, 22), (-85, 80), (0, 148)   # lo que puede una persona sin esfuerzo raro
_mem = {}


def _dot(a, b): return (a * b).sum(-1, keepdims=True)
def _perp(a, axis): return unit(a - axis * _dot(a, axis))
def _signed(a, b, axis): return np.arctan2((np.cross(a, b) * axis).sum(-1), (a * b).sum(-1))


def reposo(who, side):
    """ejes propios de cada hueso del brazo, en el reposo del modelo."""
    key = (id(who), side)
    if key not in _mem:
        b = who.b; up, lo, h = who.arm[side]; m = 1. if side == "R" else -1.; x = unit(b.P0[bone(who, side, "Middle", "Proximal")] - b.P0[h]); l = b.P0[bone(who, side, "Index", "Proximal")] - b.P0[bone(who, side, "Little", "Proximal")]; l = unit(l - x * (l @ x))
        n = unit(np.cross(x, l) * (1 if side == "L" else -1)); a1, a2 = unit(b.P0[lo] - b.P0[up]), unit(b.P0[h] - b.P0[lo]); f = np.array([0, 0, 1.])   # en reposo el codo apunta hacia atrás y dobla hacia adelante
        q = qbetween(x, a2); tau0 = m * _signed(_perp(f, a2), _perp(qr(q, l), a2), a2)
        _mem[key] = dict(m=m, x=x, l=l, n=n, a1=a1, a2=a2, f1=_perp(f, a1), f2=_perp(f, a2), tau0=float(tau0), l1=np.linalg.norm(b.P0[lo] - b.P0[up]), l2=np.linalg.norm(b.P0[h] - b.P0[lo]))
    return _mem[key]


def _mano(p, who, side):
    b = who.b; h = who.arm[side][2]; R = reposo(who, side); H = qm(p.G[:, h], np.broadcast_to(qc(b.R[h]), (len(p.t), 4))); F = len(p.t); return [qr(H, np.broadcast_to(R[k], (F, 3))) for k in "xln"]


def medir(S, E, W, x, l, n, m):
    """ángulos de muñeca y antebrazo para hombro, codo y muñeca dados (cualquier forma con eje final 3)."""
    a = unit(W - E); s = unit(S - E); u = s - a * _dot(s, a); u = u / np.maximum(np.linalg.norm(u, axis=-1, keepdims=True), 1e-6); flex = np.arctan2(-(a * n).sum(-1), (a * x).sum(-1)); desv = np.arcsin(np.clip(-(a * l).sum(-1), -1, 1)); l0 = _perp(qr(qbetween(np.broadcast_to(x, a.shape), a), np.broadcast_to(l, a.shape)), a)
    return np.degrees(flex), np.degrees(desv), np.degrees(m * _signed(u, l0, a)), np.degrees(np.arccos(np.clip(-(a * s).sum(-1), -1, 1)))


def brazo(p, who, side):
    """las cuatro medidas de un brazo, por cuadro, de la actuación como está."""
    up, lo, h = who.arm[side]; return medir(p.P[:, up], p.P[:, lo], p.P[:, h], *_mano(p, who, side), reposo(who, side)["m"])


def torsion(p, who, side):
    """cuánto se tuerce la piel (grados) en la muñeca y en el codo: el giro de cada hueso sobre su eje respecto del anterior."""
    b = who.b; up, lo, h = who.arm[side]; R = reposo(who, side); out = []; F = len(p.t); q = lambda i: qm(p.G[:, i], np.broadcast_to(qc(b.R[i]), (F, 4)))
    for i, j, ax in ((lo, h, R["a2"]), (up, lo, R["a1"])): r = qm(qc(q(i)), q(j)); r = np.where(r[:, :1] < 0, -r, r); out.append(np.degrees(2 * np.arctan2((r[:, 1:] * ax).sum(-1), r[:, 0])))
    return out


def _fuera(x, lim, soft): return np.maximum(0, np.maximum(lim[0] + soft - x, x - lim[1] + soft))


def acomodar(p, who, sides="LR", cerca=.35, antebrazo=.55, w=1.0):
    """elige el codo por cuadro (suave en el tiempo) y reparte la rotación: `antebrazo` es la parte que toma el antebrazo; lo demás queda en la muñeca.
    La mano no se mueve ni gira."""
    b = who.b; F = len(p.t); K = 72; fi = np.arange(K) * 2 * np.pi / K; Y = p.yawq; fwd = qr(p.G[:, who.spine], np.broadcast_to(qr(qc(b.R[who.spine]), np.array([0, 0, 1.])), (F, 3))); top = qr(p.G[:, who.spine], np.broadcast_to(qr(qc(b.R[who.spine]), np.array([0, 1., 0])), (F, 3))); left = np.cross(top, fwd)
    for side in sides:
        up, lo, h = who.arm[side]; R = reposo(who, side); m = R["m"]; out = left * -m; S, E0, W = p.P[:, up].copy(), p.P[:, lo].copy(), p.P[:, h].copy(); x, l, n = _mano(p, who, side)
        d = W - S; L = np.linalg.norm(d, axis=1); u = d / L[:, None]; Lc = np.minimum(L, (R["l1"] + R["l2"]) * .9995); c = (R["l1"] ** 2 + Lc ** 2 - R["l2"] ** 2) / (2 * R["l1"] * Lc); r = np.sqrt(np.maximum(1 - c * c, 1e-5)) * R["l1"]
        e1 = _perp(-top + fwd * -.05, u); e2 = np.cross(u, e1); dirs = e1[:, None] * np.cos(fi)[None, :, None] + e2[:, None] * np.sin(fi)[None, :, None]; E = S[:, None] + (u * (c * R["l1"])[:, None])[:, None] + dirs * r[:, None, None]; X = lambda a: np.broadcast_to(a[:, None], E.shape)
        s1 = unit(X(S) - E); a = unit(X(W) - E); up_ = dirs * -1.   # con el brazo casi estirado, el lado del codo lo da el círculo
        flex = np.degrees(np.arctan2(-(a * X(n)).sum(-1), (a * X(x)).sum(-1))); desv = np.degrees(np.arcsin(np.clip(-(a * X(l)).sum(-1), -1, 1))); l0 = _perp(qr(qbetween(X(x), a), X(l)), a); pro = np.degrees(m * _signed(_perp(up_, a), l0, a))
        cost = (_fuera(flex, FLEX, 18) / 14) ** 2 + (_fuera(desv, DESV, 8) / 9) ** 2 + (_fuera(pro, PRONA, 22) / 16) ** 2 + (pro / 90) ** 2 * .25
        rel = (E - X(S)) / R["l1"]; lat = (rel * X(out)).sum(-1); alto = (rel * X(top)).sum(-1); ade = (rel * X(fwd)).sum(-1); cost += np.maximum(0, -lat - .28) ** 2 * 30 + np.maximum(0, alto - .10) ** 2 * 9 + np.maximum(0, -ade - .55) ** 2 * 20 + (.35 - lat) ** 2 * .10
        cu = E0 - S; cu = cu - u * _dot(cu, u); has = np.linalg.norm(cu, axis=1); f0 = np.arctan2((cu * e2).sum(-1), (cu * e1).sum(-1)); dif = np.abs((fi[None] - f0[:, None] + np.pi) % (2 * np.pi) - np.pi); cost += cerca * np.minimum(has / .05, 1)[:, None] * dif ** 2
        giro = np.abs((fi[:, None] - fi[None] + np.pi) % (2 * np.pi) - np.pi); tr = (giro / np.radians(7)) ** 2 * .22; best = cost[0].copy(); back = np.zeros((F, K), int)
        for k in range(1, F): q = best[None] + tr; back[k] = q.argmin(1); best = q.min(1) + cost[k]
        j = int(best.argmin()); path = [j]
        for k in range(F - 1, 0, -1): j = back[k][j]; path.append(j)
        ang = np.unwrap(fi[np.array(path[::-1])]); ang = gauss(ang, 2.2); dd = e1 * np.cos(ang)[:, None] + e2 * np.sin(ang)[:, None]; En = S + u * (c * R["l1"])[:, None] + dd * r[:, None]
        a1, a2 = unit(En - S), unit(W - En); f1, f2 = _perp(-dd, a1), _perp(-dd, a2); l0 = _perp(qr(qbetween(x, a2), l), a2); tau = m * _signed(f2, l0, a2) - R["tau0"]; tau = (tau + np.pi) % (2 * np.pi) - np.pi
        keep = p.G[:, b.kids[h]].copy(); G1 = qm(frame(a1, f1), np.broadcast_to(qc(frame(R["a1"][None], R["f1"][None])[0]), (F, 4))); G2 = qm(frame(a2, f2), np.broadcast_to(qc(frame(R["a2"][None], R["f2"][None])[0]), (F, 4))); G2 = qm(qaxis_v(a2, m * tau * antebrazo), G2)
        p.orient(up, qm(G1, np.broadcast_to(b.R[up], (F, 4))), w); p.orient(lo, qm(G2, np.broadcast_to(b.R[lo], (F, 4))), w); p.G[:, b.kids[h]] = keep; p.fk()
    return p


def _tope(x, lo, hi, blando=14.):
    """limita sin escalón: cerca del borde va frenando."""
    a, b = lo + blando, hi - blando; return np.where(x > b, b + blando * np.tanh((x - b) / blando), np.where(x < a, a - blando * np.tanh((a - x) / blando), x))


COMODO = ((-52, 58), (-26, 19), (-80, 76))
def natural_arm(p, who, side, objs=(), punto=None, limites=COMODO, vueltas=4, pegado=None, **k):
    """Deja el brazo entero dentro de lo que puede una persona: codo, antebrazo y, si no basta, gira la mano lo que sobre. `objs`: [(posición, giro)] que
    van en esa mano y giran con ella; `punto`: lugar del mundo que la mano está tocando y no debe soltar (F, 3). `pegado`: hueso
    con el que la mano se mueve en bloque (la cabeza, con el teléfono al oído). Devuelve los objetos corregidos."""
    b = who.b; F = len(p.t); up, lo, h = who.arm[side]; R = reposo(who, side); m = R["m"]; f, d, pr, _ = brazo(p, who, side); t0, _ = torsion(p, who, side)
    mal = (f < -50) | (f > 55) | (d < -24) | (d > 20) | (np.abs(pr) > 72) | (np.abs(t0) > 38)
    if not mal.any(): return objs   # la captura ya venía bien: no se toca
    kids = b.kids[up]; G0, W0 = p.G.copy(), p.P[:, h].copy(); H0_ = p.G[:, h].copy()
    for v_ in range(vueltas):
        acomodar(p, who, side, **k); f, d, pr, _ = brazo(p, who, side); nf, nd, np_ = (_tope(x, *l) for x, l in zip((f, d, pr), limites))
        if max(np.abs(nf - f).max(), np.abs(nd - d).max(), np.abs(np_ - pr).max()) < 1.5: break
        E, W = p.P[:, lo], p.P[:, h].copy(); a = unit(W - E); u = _perp(p.P[:, up] - E, a); rf, rd = np.radians(nf), np.radians(nd); ah = R["x"] * (np.cos(rd) * np.cos(rf))[:, None] - R["l"] * np.sin(rd)[:, None] - R["n"] * (np.cos(rd) * np.sin(rf))[:, None]
        lh = _perp(qr(qbetween(np.broadcast_to(R["x"], ah.shape), ah), np.broadcast_to(R["l"], ah.shape)), ah); tw = qr(qaxis_v(a, m * np.radians(np_)), u); Hn = qm(frame(a, tw), qc(frame(ah, lh))); H0 = qm(p.G[:, h], np.broadcast_to(qc(b.R[h]), (F, 4))); D = qm(Hn, qc(H0)); D = np.where(D[:, :1] < 0, -D, D); D = qn(gauss(D, 1.6))
        p.orient(h, qm(D, p.G[:, h]), 1.0); C = W if punto is None else many_(punto, F); p.reach(up, lo, h, C + qr(D, W - C), p.P[:, lo] - p.P[:, up], 1.0)
    if pegado is not None:   # la postura del cuadro más cómodo vale para todos: la mano no resbala por la cara
        f, d, pr, _ = brazo(p, who, side); j = int(gauss((f / 60) ** 2 + (d / 25) ** 2 + (pr / 80) ** 2, 4.).argmin()); B, P_ = p.G[:, pegado], p.P[:, pegado]; Q = qm(B, np.broadcast_to(qm(qc(B[j]), p.G[j, h]), (F, 4)))
        W = P_ + qr(B, np.broadcast_to(qr(qc(B[j]), p.P[j, h] - P_[j]), (F, 3))); p.reach(up, lo, h, W, p.P[:, lo] - p.P[:, up], 1.0); p.orient(h, Q, 1.0)
    acomodar(p, who, side, **k)
    if pegado is None and not mal.all():   # lejos del problema manda la captura; se entra y se sale de a poco
        w = np.convolve(np.pad(mal.astype(float), 12, "edge"), np.ones(25), "valid") > .5; w = np.clip(gauss(w.astype(float), 5.), 0, 1); L = lambda G: {i: G[:, i] if i == up else qm(qc(G[:, b.par[i]]), G[:, i]) for i in kids}
        A0, A1 = L(G0), L(p.G); new = {}
        for i in kids: q = qmix(A0[i], A1[i], w); new[i] = q if i == up else qm(new[b.par[i]], q)
        for i in kids: p.G[:, i] = new[i]
        p.fk()
    D = qm(p.G[:, h], qc(H0_)); return [(p.P[:, h] + qr(D, many_(a_, F) - W0), qm(D, np.broadcast_to(q, (F, 4)))) for a_, q in objs]


def many_(a, F): a = np.asarray(a, float); return np.broadcast_to(a, (F, 3)).copy() if a.ndim == 1 else a


def leer(path, body):
    """una actuación ya guardada (.bin) -> Pose para medir."""
    raw = open(path, "rb").read(); k = struct.unpack("<I", raw[:4])[0]; d = json.loads(raw[4:4 + k]); F = d["frames"]; a = np.frombuffer(raw, "<f4", offset=4 + k); L = np.broadcast_to(body.lrot, (F, body.n, 4)).copy(); o = 0; O = np.broadcast_to(body.off, (F, body.n, 3)).copy()
    for nme in d["rot"]: q = a[o:o + F * 4].reshape(F, 4); L[:, body.names.index(nme)] = q[:, [3, 0, 1, 2]]; o += F * 4
    for nme in d["pos"]: O[:, body.names.index(nme)] = a[o:o + F * 3].reshape(F, 3); o += F * 3
    p = object.__new__(Pose); p.b = body; p.t = np.arange(F) / FPS; p.G = np.zeros((F, body.n, 4)); p.P = np.zeros((F, body.n, 3)); p.yawq = None
    for i in range(body.n):
        j = body.par[i]; p.G[:, i] = L[:, i] if j < 0 else qm(p.G[:, j], L[:, i]); p.P[:, i] = O[:, i] if j < 0 else p.P[:, j] + qr(p.G[:, j], O[:, i])
    p.root = p.P[:, 0]; return p
