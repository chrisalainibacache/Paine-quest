"""La sangre del final de «El vagón». Cada gota se lanza de verdad (velocidad y caída); donde pega deja su mancha, y las gordas chorrean. Escribe en
data/live/vagon: gotas.json (lo que vuela) y sangre_<superficie>.png (rojo: en qué segundo se moja cada punto; verde: cuánta sangre hay).
Las dibuja levels/kit/live/blood_flood.gd. El segundo 0 es el comienzo del plano en que sacan al miliciano.   Uso: python3 tools/cinematics/sangre_vagon.py"""
import json, os
import numpy as np
from PIL import Image, ImageFilter
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")); OUT = REPO + "/data/live/vagon/"
LARGO = 12.; r_ = np.random.RandomState(41); v = lambda *a: np.array(a, float); PM = 380
GOLPES = (2.30, 2.85, 3.30, 3.95)
# superficie: eje fijo y dónde está; de qué lado viene la sangre (signo); u y w (metros) que cubre. La puerta es la hoja que quedó en su riel.
SUP = dict(piso=dict(eje=1, en=0., sg=1, u=(0, -1.4, 4.2), w=(2, -1.4, 1.68)), hoja=dict(eje=2, en=1.349, sg=-1, u=(0, 1.01, 1.985), w=(1, .02, 2.22)), norte=dict(eje=2, en=-1.399, sg=1, u=(0, -.6, 4.55), w=(1, 0., 2.5)), este=dict(eje=0, en=4.549, sg=-1, u=(2, -1.4, 1.4), w=(1, 0., 2.5)))


def lanza(n, t0, dur, desde, rumbo, alto, vel, abre, chorros, tam):
    """un golpe: `chorros` hilos que barren un arco mientras dura, y gotas sueltas alrededor. rumbo y alto en grados (rumbo 0 = hacia -Z, + hacia +X)."""
    P = []; V = []; T = []; R = []
    for c in range(chorros):
        k = int(n * .72 / chorros); a0, a1 = r_.uniform(*rumbo, 2); a1 = a0 + (a1 - a0) * .45; e0 = r_.uniform(*alto); s0 = r_.uniform(*vel); ini = t0 + r_.uniform(0, dur * .5); u = np.sort(r_.rand(k)); pulso = 1 - .35 * u
        a = np.radians(a0 + (a1 - a0) * u + r_.randn(k) * abre * .16); e = np.radians(e0 + 9 * np.sin(u * 3 + c) + r_.randn(k) * abre * .16); s = s0 * pulso * (1 + r_.randn(k) * .035)
        V.append(np.stack([np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e)], -1) * s[:, None]); P.append(desde + r_.randn(k, 3) * .02); T.append(ini + u * dur * .55); R.append(tam * np.exp(r_.randn(k) * .60 - .15) * (1.3 - .6 * u))
    k = n - sum(len(x) for x in T); a = np.radians(r_.uniform(*rumbo, k) + r_.randn(k) * abre); e = np.radians(r_.uniform(*alto, k) + r_.randn(k) * abre); s = r_.uniform(*vel, k) * r_.uniform(.45, 1.1, k)
    V.append(np.stack([np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e)], -1) * s[:, None]); P.append(desde + r_.randn(k, 3) * .05); T.append(t0 + r_.rand(k) ** 1.6 * dur); R.append(tam * .42 * np.exp(r_.randn(k) * .75)); return [np.concatenate(x) for x in (P, V, T, R)]


def vuela(P, V, T, R):
    """hasta dónde llega cada una: (segundos de vuelo, superficie o None, lugar)."""
    n = len(T); vida = np.full(n, 1.6); sup = np.full(n, "", object); Q = P.copy(); viva = np.ones(n, bool); p, q = P.copy(), V.copy(); dt = 1 / 240.
    for k in range(int(1.6 / dt)):
        a = p; p = p + q * dt; q = q - v(0, 9.8 * dt, 0); t = (k + 1) * dt
        cruza = viva & ((a[:, 2] > 1.40) != (p[:, 2] > 1.40)); mal = cruza & ~((p[:, 0] > 2.06) & (p[:, 0] < 3.74) & (p[:, 1] > .0) & (p[:, 1] < 2.24)); viva[mal] = False; vida[mal] = t   # solo entra por el hueco de la puerta
        adentro = p[:, 2] < 1.70
        for nombre, s in SUP.items():
            i = s["eje"]; pega = viva & adentro & ((a[:, i] - s["en"]) * s["sg"] > 0) & ((p[:, i] - s["en"]) * s["sg"] <= 0) & (p[:, s["u"][0]] > s["u"][1]) & (p[:, s["u"][0]] < s["u"][2]) & (p[:, s["w"][0]] > s["w"][1]) & (p[:, s["w"][0]] < s["w"][2])
            viva[pega] = False; vida[pega] = t; sup[pega] = nombre; Q[pega] = p[pega]
        fuera = viva & ((p[:, 1] < -1.) | (p[:, 1] > 2.55) | (p[:, 2] < -1.45) | (p[:, 0] > 5.5)); viva[fuera] = False; vida[fuera] = t
    return vida, sup, Q, V - v(0, 9.8, 0) * vida[:, None]


class Mapa:
    def __init__(s, nombre): s.s = SUP[nombre]; s.n = nombre; s.W = int((s.s["u"][2] - s.s["u"][1]) * PM); s.H = int((s.s["w"][2] - s.s["w"][1]) * PM); s.t = np.full((s.H, s.W), LARGO); s.g = np.zeros((s.H, s.W))
    def px(s, x, y): return (x - s.s["u"][1]) * PM, (y - s.s["w"][1]) * PM
    def moja(s, x0, y0, t, g):
        """pega un parche (t por punto, g cantidad) con su esquina en x0, y0."""
        h, w = g.shape; a, b = max(0, y0), max(0, x0); c, d = min(s.H, y0 + h), min(s.W, x0 + w)
        if c <= a or d <= b: return
        q = slice(a, c), slice(b, d); p = slice(a - y0, c - y0), slice(b - x0, d - x0); m = g[p] > .02; s.t[q] = np.where(m, np.minimum(s.t[q], t[p] if np.ndim(t) else t), s.t[q]); s.g[q] = np.where(m, np.maximum(s.g[q], g[p]) + .25 * np.minimum(s.g[q], g[p]), s.g[q])
    def mancha(s, x, y, t, r, dx, dy, est):
        """`est`: cuánto se estira por pegar de lado; puntas hacia donde iba."""
        L = r * est * 2.6 + .006; n = int(L * PM) + 2; yy, xx = np.mgrid[-n:n + 1, -n:n + 1] / PM; cx, cy = s.px(x, y); a = np.arctan2(dy, dx); X = xx * np.cos(a) + yy * np.sin(a); Y = -xx * np.sin(a) + yy * np.cos(a); X = X - r * est * .35; X = X / est
        th = np.arctan2(Y, X); ph = r_.rand(6) * 6.28; k = r_.randint(9, 17); borde = 1 + .10 * np.sin(2 * th + ph[0]) + .08 * np.sin(3 * th + ph[1]) + .06 * np.sin(5 * th + ph[2]) + (.34 * np.clip(np.sin(k * th + ph[3]), 0, 1) ** 4 * (.35 + .65 * np.clip(np.cos(th), 0, 1)) if r > .009 else 0)
        d = np.hypot(X, Y) / (r * borde); g = np.clip(1.25 * (1 - d ** 3), 0, 1) * np.clip(r / .02, .35, 1.); s.moja(int(cx) - n, int(cy) - n, t + np.clip(d, 0, 1.3) * .05, g)
        for _ in range(int(r > .010) * r_.randint(2, 6)):   # salpican otras chicas más allá
            q = r * est * r_.uniform(1.6, 3.6); b = a + r_.randn() * .35; s.punto(x + np.cos(b) * q, y + np.sin(b) * q, t + .03, r * r_.uniform(.10, .26))
    def punto(s, x, y, t, r):
        n = int(r * PM) + 2; cx, cy = s.px(x, y); fx, fy = cx - int(cx), cy - int(cy); yy, xx = (np.mgrid[-n:n + 1, -n:n + 1] - v(fy, fx)[:, None, None]) / PM; s.moja(int(cx) - n, int(cy) - n, np.full(xx.shape, t), np.clip(1.4 * (1 - (np.hypot(xx, yy) / max(r, .0018)) ** 3), 0, 1) * .6)
    def chorrea(s, x, y, t, largo, ancho, vel):
        """baja frenándose, con una gota gorda en la punta."""
        n = max(4, int(largo * PM)); w = int(ancho * 2.2 * PM) + 3; j = np.arange(n) / PM; x_ = np.cumsum(r_.randn(n) * .10); x_ = (np.convolve(np.pad(x_, 12, "edge"), np.ones(25) / 25, "valid")) / PM; an = ancho * (.62 + .22 * np.sin(j * 60 + r_.rand() * 6) + .55 * np.exp(-((j - largo + ancho) / (ancho * 1.3)) ** 2)); an = an * np.clip((largo - j) / (ancho * .8), 0, 1) ** .5
        xx = np.arange(-w, w + 1)[None] / PM; g = np.clip(1.3 * (1 - (np.abs(xx - x_[:, None]) / np.maximum(an[:, None], 1e-4)) ** 2.5), 0, 1); tt = t + .12 + (j / largo) ** 1.7 * largo / vel; cx, cy = s.px(x, y)
        s.moja(int(cx) - w, int(cy) - n, np.broadcast_to(tt[::-1, None], g.shape), (g * .85)[::-1])
    def guarda(s):
        g = np.asarray(Image.fromarray((np.clip(s.g, 0, 1) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(1.1))).astype(float); t = s.t if s.n == "piso" else s.t[::-1]; g = g if s.n == "piso" else g[::-1]
        Image.fromarray(np.dstack([np.clip(t / LARGO, 0, 1) * 255, g, 0 * g]).astype("u1")).save(OUT + "sangre_%s.png" % s.n); print(s.n, s.W, s.H, "mojado %.0f %%" % ((s.t < LARGO).mean() * 100))


def ruido(H, W, ax, ay, semilla):
    """nubes de manchas de `ax` por `ay` puntos, de 0 a 1."""
    q = np.random.RandomState(semilla); out = 0
    for o, k in ((1, 1.), (2, .5), (4, .25)): out = out + k * np.asarray(Image.fromarray((q.rand(max(2, int(H / ay * o) + 2), max(2, int(W / ax * o) + 2)) * 255).astype("u1")).resize((W, H), Image.BICUBIC)).astype(float) / 255
    return out / 1.75


def main():
    g0, g1, g2, g3 = GOLPES; A = v(2.95, -.10, 1.98); B = v(2.72, .30, 1.86); D = v(2.42, .60, 1.20)   # afuera y abajo, afuera más arriba, y en el canto de la puerta
    L = [lanza(900, g0, .30, A, (-62, 38), (28, 66), (4.4, 7.6), 7., 10, .0060), lanza(220, g0 + .03, .22, D, (-112, -92), (-24, 56), (2.6, 6.0), 9., 5, .0050),
         lanza(900, g1, .28, B, (-58, 46), (8, 56), (4.6, 8.2), 7., 10, .0062), lanza(2600, g2, .50, B, (-72, 52), (0, 68), (4.4, 9.6), 7., 24, .0076), lanza(700, g2 + .02, .34, D, (-116, -91), (-34, 70), (2.8, 7.2), 9., 10, .0060), lanza(800, g3, .5, A, (-55, 45), (30, 70), (3.6, 7.0), 9., 9, .0062)]
    P, V, T, R = [np.concatenate(x) for x in zip(*L)]; R = np.clip(R, .0018, .019); vida, sup, Q, F = vuela(P, V, T, R); M = {n: Mapa(n) for n in SUP}
    for k in np.nonzero(sup != "")[0]:
        s = SUP[sup[k]]; i, u, w = s["eje"], s["u"][0], s["w"][0]; f = F[k]; n_ = abs(f[i]) / np.linalg.norm(f); est = np.clip(1 / max(n_, .16), 1, 5.5); r = min(R[k], .020) * 3.3 / est ** .35; t = T[k] + vida[k]; M[sup[k]].mancha(Q[k][u], Q[k][w], t, r, f[u], f[w], est)
        if sup[k] != "piso" and R[k] > .0088 and r_.rand() < .62: M[sup[k]].chorrea(Q[k][u], Q[k][w] - r * .3, t, min(r_.uniform(.10, .75) * (R[k] / .012), Q[k][w] + .0), r * .26, r_.uniform(.16, .42))
    # La mano del miliciano arrastrada por el canto de la hoja, cuando lo sacan.
    h = M["hoja"]
    for d, (y, an) in enumerate(((.445, .0095), (.412, .0105), (.380, .0100), (.352, .0085))):
        for q in np.linspace(0, 1, 90): x = 1.80 + .185 * q; h.punto(x, y - .05 * q ** 2 + .004 * np.sin(q * 9 + d), .55 + 1.35 * q, an * (.75 + .35 * r_.rand()) * (1. if r_.rand() < .94 else .5))
        h.chorrea(1.80 + .05 * d + .01, y - .01, 1.1 + .1 * d, r_.uniform(.12, .34), .0045, .12)
    # El charco: entra por el umbral y corre por las tablas hacia ella.
    m = M["piso"]; y, x = np.mgrid[0:m.H, 0:m.W] / PM; x += m.s["u"][1]; y += m.s["w"][1]; ex = np.maximum(np.maximum(2.05 - x, x - 3.70), 0); ez = np.maximum(1.30 - y, 0); fibra = ruido(m.H, m.W, 520, 26, 5); nube = ruido(m.H, m.W, 130, 90, 6)
    D_ = np.hypot(ex / (1.0 + 1.5 * np.clip(fibra * 2 - .72, 0, 1)), ez * (1.05 + .5 * nube)) * (.72 + .75 * nube); ta = g2 + .15 + (D_ / .50) ** 1.75 * .95; gg = np.clip((LARGO - ta) / 1.2, 0, 1); m.t = np.where(ta < LARGO, np.minimum(m.t, ta), m.t); m.g = np.maximum(m.g, np.where(ta < LARGO, .55 + .45 * gg, 0))
    # La plancha desgarrada del otro lado: recibe de frente lo que cruza el hueco.
    SUP["plancha"] = dict(eje=2, en=0, sg=1, u=(0, 0., .56), w=(1, 0., 2.12)); q = M["plancha"] = Mapa("plancha")
    for k in range(150):
        g = GOLPES[[0, 1, 2, 2, 2, 3][r_.randint(6)]]; x, y_, r = r_.uniform(0, .56), 2.0 * r_.rand() ** 1.3 + .05, .006 * np.exp(r_.randn() * .75); t = g + r_.uniform(.08, .34); q.mancha(x, y_, t, min(r * 1.6, .035), r_.uniform(.2, 1), r_.uniform(-.2, 1), r_.uniform(1.1, 2.2))
        if r > .007: q.chorrea(x, y_, t, min(r_.uniform(.15, .7), y_), r * .42, r_.uniform(.16, .4))
    for q in M.values(): q.guarda()
    o = np.argsort(T); json.dump(dict(p=np.round(P[o], 3).ravel().tolist(), v=np.round(V[o], 2).ravel().tolist(), t=np.round(T[o], 3).tolist(), r=np.round(R[o], 4).tolist(), vida=np.round(vida[o], 3).tolist()), open(OUT + "gotas.json", "w")); print(len(T), "gotas;", {n: int((sup == n).sum()) for n in SUP}, os.path.getsize(OUT + "gotas.json") // 1024, "KB")


if __name__ == "__main__": main()
