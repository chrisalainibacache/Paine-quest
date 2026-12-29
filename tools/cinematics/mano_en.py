"""Cómo toma Isabella la pistola de cerca: busca la muñeca y los dedos que la tocan sin meterse en ella (tramos con grosor contra los sólidos del arma) y
escribe agarre_pistola.json, que usa reel.py (`empuna`). «empuna»: la derecha en el mango, índice estirado fuera del gatillo. «corre»: la izquierda por
encima de la corredera, para echarla atrás. Coordenadas del arma: cañón +Z, arriba +Y, izquierda +X.   Uso: python3 tools/cinematics/mano_en.py [empuna corre]"""
import json, os, sys
from multiprocessing import Pool
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast import *
from pistola import INC, mango_z
from reel import dedos_cortos
DED = .86; dedos_cortos(ELLA, DED); SALIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "agarre_pistola.json")
R = dict(Thumb=(.0125, .0098, .0085), Index=(.0092, .0080, .0070), Middle=(.0094, .0082, .0072), Ring=(.0090, .0078, .0068), Little=(.0080, .0068, .0060))


def caja(p, c, h, r=.002): q = np.abs(p - np.array(c)) - np.array(h) + r; return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def arma(p, corrida=0.):
    """distancia al arma (negativa adentro)."""
    y = np.clip(p[..., 1], -.083, .02); q = np.stack([p[..., 0], np.abs(p[..., 1] + .031) - .054 + .003, p[..., 2] - mango_z(y)], -1); g = np.stack([np.abs(q[..., 0]) - .0148 + .009, q[..., 1], np.abs(q[..., 2]) - .0240 + .009], -1); g = np.linalg.norm(np.maximum(g, 0), axis=-1) + np.minimum(g.max(-1), 0) - .009
    d = np.minimum(g, caja(p, (0, .0185, .036), (.0122, .0078, .084))); d = np.minimum(d, caja(p, (0, .040, .042 - corrida), (.0128, .0142, .092), .003)); d = np.minimum(d, caja(p, (0, .021, -.052), (.0108, .0040, .0085)))
    C = np.array([(.0645, .011), (.0648, -.001), (.0600, -.012), (.0480, -.0168), (.023, -.0174), (.0, -.012)])
    for a, b in zip(C, C[1:]):
        a, b = np.array([0, a[1], a[0]]), np.array([0, b[1], b[0]]); e = b - a; k = np.clip(((p - a) @ e) / (e @ e), 0, 1); w = p - a - e * k[..., None]; d = np.minimum(d, np.linalg.norm(np.stack([np.maximum(np.abs(w[..., 0]) - .0035, 0), w[..., 1], w[..., 2]], -1), axis=-1) - .0016)
    return d


que = lambda side: side if DERECHA is None or side == "R" else "A"
DERECHA = None   # tramos de la mano derecha ya puesta: estorban a la izquierda que la apoya
def con_derecha(p):
    d = arma(p)
    for a, b, r_ in DERECHA: e = b - a; k = np.clip(((p - a) @ e) / (e @ e), 0, 1); d = np.minimum(d, np.linalg.norm(p - a - e * k[..., None], axis=-1) - r_)
    return d
def pon_derecha(g):
    """los dedos de la derecha en el mango, según lo guardado."""
    global DERECHA; x = np.concatenate([g["muneca"], g["giro"], g["dobla"]["Middle"][:2], g["dobla"]["Ring"][:2], g["dobla"]["Little"][:2], g["dobla"]["Index"][:3], [3.], g["pulgar"]])[None]; _, _, J, _, _ = mano("R", x); DERECHA = [(J[d][0, k], J[d][0, k + 1], R[d][k]) for d in FINGERS for k in range(3)] + [(x[0, :3], J[d][0, 0], .013) for d in ("Index", "Middle", "Ring", "Little")]


def mano(side, X):
    """X (candidatos, D): muñeca 3, giro 3, medio 2, anular 2, meñique 2, índice 4, pulgar 5 -> puntos por dedo en el espacio del arma."""
    F = len(X); p = Pose(ELLA.b, np.zeros(F), np.tile(np.array([1., 0, 0, 0]), (F, len(ELLA.b.sn), 1)), np.zeros((F, 3)), 0.); h = ELLA.arm[side][2]
    ang = np.linalg.norm(X[:, 3:6], axis=1); G = qaxis_v(X[:, 3:6] + np.array([1e-9, 0, 0]), ang); f0, n0 = BASE[que(side)]; f = qr(G, np.broadcast_to(f0, (F, 3))); n = qr(G, np.broadcast_to(n0, (F, 3))); palm(p, ELLA, side, f, n)
    for i, d in enumerate(("Middle", "Ring", "Little")): a, b = X[:, 6 + 2 * i], X[:, 7 + 2 * i]; finger(p, ELLA, side, d, (a, b, b * .62), (0., -5., -11.)[i] * ABRE[side])
    finger(p, ELLA, side, "Index", (X[:, 12], X[:, 13], X[:, 14]), 3.); thumb(p, ELLA, side, X[:, 16:21])
    off = X[:, :3] - p.P[:, h]; J = {}
    for d in FINGERS:
        ids = [bone(ELLA, side, d, j) for j in FINGERS[d][1:]]; q = [p.P[:, i] + off for i in ids]; q.append(q[2] + qr(p.G[:, ids[2]], np.broadcast_to([1., 0, 0], (F, 3))) * (.0205 if d == "Thumb" else .019 * DED)); J[d] = np.stack(q, 1)
    return p, off, J, f, n
def tramo(J, k, n=5): u = np.linspace(0, 1, n)[None, :, None]; return J[:, k, None] * (1 - u) + J[:, k + 1, None] * u


BASE = dict(R=(unit(v(-.10, .02, 1.)), unit(v(1., 0, .15))), L=(unit(v(-1., -.05, .22)), unit(v(-.1, -1., 0))), A=(unit(v(-.25, -.30, 1.)), unit(v(-1., .1, -.1)))); ABRE = dict(R=.25, L=.35)
def costo(side, X, corrida=0.):
    p, off, J, f, n = mano(side, X); c = np.zeros(len(X)); apoya = DERECHA is not None; A = con_derecha if apoya else lambda x: arma(x, corrida); info = {}
    for d in FINGERS:
        for k in range(3):
            q = tramo(J[d], k); s = A(q) - R[d][k] * .92; c += 4e6 * (np.minimum(s, 0) ** 2).sum(1); info[d, k] = s
    toca = lambda d, k, peso=1.: 2e5 * peso * (np.maximum(info[d, k].min(1), 0) ** 2 + .3 * np.maximum(info[d, k].max(1) - .003, 0) ** 2)
    nud = np.stack([J[d][:, 0] for d in ("Index", "Middle", "Ring", "Little")], 1); wr = X[:, None, :3]; palma = np.concatenate([nud * .75 + wr * .25, nud * .45 + wr * .55, nud * .95 + wr * .05], 1); sp = A(palma) - .0125; c += 4e6 * (np.minimum(sp, 0) ** 2).sum(1)
    for i, d in enumerate(("Middle", "Ring", "Little")): c += toca(d, 1) + toca(d, 2, 1.5) + .5 * toca(d, 0)
    if side == "R":
        c += 3e5 * np.maximum(np.sort(sp, 1)[:, :3].mean(1), 0) ** 2 + 6e4 * ((J["Thumb"][:, 0] * .5 + J["Index"][:, 0] * .5 - v(-.002, .002, -.052)) ** 2).sum(1)   # la horquilla bajo la cola
        t = J["Index"][:, 3]; c += toca("Index", 1) + toca("Index", 2, 1.5) + 3e5 * (np.maximum(.006 - t[:, 1], 0) ** 2 + np.maximum(t[:, 1] - .020, 0) ** 2 + np.maximum(.034 - t[:, 2], 0) ** 2)   # estirado sobre el armazón, no en el gatillo
        t = J["Thumb"][:, 3]; c += toca("Thumb", 2, 1.5) + toca("Thumb", 1) + 2e5 * (np.maximum(.012 - t[:, 0], 0) ** 2 + (t[:, 1] - .016) ** 2 + np.maximum(-.004 - t[:, 2], 0) ** 2)
        c += 2e5 * np.maximum(J["Middle"][:, 1:, 1].max(1) + .014, 0) ** 2   # el medio, bajo el arco
    elif apoya:   # la izquierda envuelve los dedos de la derecha: las yemas por delante del mango, el índice bajo el arco, el pulgar adelante por el costado
        c += 1.5e3 * np.maximum(-.12 - f[:, 1], 0) ** 2 + 6e2 * np.maximum(f[:, 0] + .10, 0) ** 2   # el antebrazo viene desde abajo y la izquierda: con los dedos tan hacia el suelo la muñeca se quebraba
        c += 2e5 * np.maximum(np.sort(sp, 1)[:, :3].mean(1), 0) ** 2 + 2e5 * (np.maximum(J["Index"][:, :, 1].max(1) + .024, 0) ** 2 + np.maximum(J["Index"][:, 1, 2] - .030, 0) ** 2)
        for d in ("Index", "Middle", "Ring", "Little"): t = J[d][:, 3]; c += 1.5e5 * np.maximum(t[:, 0] + .004, 0) ** 2
        c += toca("Index", 1) + toca("Index", 2); t = J["Thumb"][:, 3]; c += toca("Thumb", 2, 1.5) + 2e5 * (np.maximum(.012 - t[:, 0], 0) ** 2 + (t[:, 1] - .010) ** 2 + np.maximum(.012 - t[:, 2], 0) ** 2)
    else:
        for d in ("Index", "Middle", "Ring", "Little"): t = J[d][:, 3]; c += 1.5e5 * (np.maximum(t[:, 0] + .008, 0) ** 2 + np.maximum(.030 - t[:, 1], 0) ** 2 + np.maximum(t[:, 1] - .046, 0) ** 2)   # las yemas en el costado derecho
        c += toca("Index", 2, 2.) + toca("Index", 1) + 1e5 * ((J["Middle"][:, 0, 2] - (-.006 - corrida)) ** 2 + np.maximum(J["Index"][:, 3, 2] - (.022 - corrida), 0) ** 2)
        t = J["Thumb"][:, 3]; c += toca("Thumb", 2, 1.5) + 1.5e5 * (np.maximum(.010 - t[:, 0], 0) ** 2 + (t[:, 1] - .036) ** 2)
    nat = X[:, 6:].copy(); c += .005 * ((nat[:, :10] - NAT[que(side)][:10]) ** 2).sum(1) + .003 * ((nat[:, 10:] - NAT[que(side)][10:]) ** 2).sum(1) + 14. * (X[:, 3:6] ** 2).sum(1); return c, info
NAT = dict(R=np.array([62, 62, 66, 60, 66, 58, 12, 14, 8, 3, 18, -8, 14, 14, 16.]), L=np.array([48, 40, 48, 40, 50, 42, 46, 40, 24, 3, 14, 2, 10, 12, 14.]), A=np.array([58, 52, 58, 52, 58, 50, 56, 50, 30, 3, 14, 4, 8, 8, 10.]))
INI = dict(R=np.array([-.026, -.030, -.118, 0, 0, 0]), L=np.array([.062, .068, -.022, 0, 0, 0]), A=np.array([.055, -.045, -.085, 0, 0, 0])); LIM_A = np.array([5, 5, 5, 5, 5, 5, -5, 0, 0, -8, -20, -40, -30, 0, 0.]); LIM_B = np.array([92, 100, 92, 100, 92, 100, 85, 95, 60, 14, 60, 40, 50, 50, 60.])


def busca(side, corrida=0., gen=260, pob=140, semilla=3):
    """estrategia evolutiva con covarianza (CMA-ES corto)."""
    r = np.random.RandomState(semilla); D = 21; esc = np.concatenate([np.full(3, .012), np.full(3, .22), np.full(15, 12.)]); m = np.concatenate([INI[que(side)], NAT[que(side)]]) / esc; C = np.eye(D); sg = .8; mu = pob // 3; w = np.log(mu + .5) - np.log(np.arange(1, mu + 1)); w /= w.sum(); ef = 1 / (w ** 2).sum(); pc = np.zeros(D); ps = np.zeros(D); mejor = (1e18, None)
    cs = (ef + 2) / (D + ef + 5); cc = 4 / (D + 4); c1 = 2 / ((D + 1.3) ** 2 + ef); cm = min(1 - c1, 2 * (ef - 2 + 1 / ef) / ((D + 2) ** 2 + ef)); da = 1 + cs + 2 * max(0, np.sqrt((ef - 1) / (D + 1)) - 1); chi = np.sqrt(D) * (1 - 1 / (4 * D))
    for g in range(gen):
        e, B = np.linalg.eigh(C); e = np.sqrt(np.maximum(e, 1e-12)); Y = (r.randn(pob, D) * e) @ B.T; X = m + sg * Y; Z = X * esc; Z[:, 6:] = np.clip(Z[:, 6:], LIM_A, LIM_B); c, _ = costo(side, Z, corrida); o = np.argsort(c)
        if c[o[0]] < mejor[0]: mejor = (c[o[0]], Z[o[0]].copy())
        y = (Z[o[:mu]] / esc - m) / sg; yw = w @ y; m = m + sg * yw; ps = (1 - cs) * ps + np.sqrt(cs * (2 - cs) * ef) * (B @ ((B.T @ yw) / e)); hs = np.linalg.norm(ps) / np.sqrt(1 - (1 - cs) ** (2 * (g + 1))) < (1.4 + 2 / (D + 1)) * chi; pc = (1 - cc) * pc + hs * np.sqrt(cc * (2 - cc) * ef) * yw
        C = (1 - c1 - cm) * C + c1 * np.outer(pc, pc) + cm * (y.T * w) @ y; sg *= np.exp(cs / da * (np.linalg.norm(ps) / chi - 1))
    return mejor


if __name__ == "__main__":
    out = json.load(open(SALIDA)) if os.path.exists(SALIDA) else {}
    for n in sys.argv[1:] or ["empuna", "corre", "apoya"]:
        side = "R" if n == "empuna" else "L"; DERECHA = None; pon_derecha(out["empuna"]) if n == "apoya" else None; c, x = min(Pool(4).starmap(busca, [(side, 0., 260, 140, s) for s in (3, 8, 21, 40)]), key=lambda q: q[0]); _, info = costo(side, x[None]); p, off, J, f, n_ = mano(side, x[None])
        print(n, "costo %.2f" % c, "muñeca", np.round(x[:3], 4), "giro", np.round(np.degrees(x[3:6])), "\n ", " ".join("%s%d %.1f/%.1f" % (d[:3], k, s.min() * 1000, s.max() * 1000) for (d, k), s in info.items()), "\n  ", np.round(x[6:]))
        out[n] = dict(lado=side, muneca=x[:3].tolist(), giro=x[3:6].tolist(), dedos=f[0].tolist(), palma=n_[0].tolist(), dobla=dict(Middle=[x[6], x[7], x[7] * .62, 0.], Ring=[x[8], x[9], x[9] * .62, -5 * ABRE[side]], Little=[x[10], x[11], x[11] * .62, -11 * ABRE[side]], Index=[x[12], x[13], x[14], 3.]), pulgar=x[16:21].tolist())
    json.dump(out, open(SALIDA, "w"), indent=1)
