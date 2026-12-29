"""La sangre del final de «El vagón». Cada gota se lanza de verdad (velocidad y caída); donde pega deja su mancha, y las gordas chorrean. Escribe en
data/live/vagon: gotas.json (lo que vuela) y sangre_<superficie>.png (rojo: en qué segundo se moja cada punto; verde: cuánta sangre hay); sangre_charco.png es lo que corre por el piso.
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


FINO = dict(hoja=1000, plancha=640, dedos=1600)   # puntos por metro donde la cámara pasa cerca
class Mapa:
    def __init__(s, nombre): s.s = SUP[nombre]; s.n = nombre; s.pm = FINO.get(nombre, PM); s.W = int((s.s["u"][2] - s.s["u"][1]) * s.pm); s.H = int((s.s["w"][2] - s.s["w"][1]) * s.pm); s.t = np.full((s.H, s.W), LARGO); s.g = np.zeros((s.H, s.W))
    def px(s, x, y): return (x - s.s["u"][1]) * s.pm, (y - s.s["w"][1]) * s.pm
    def moja(s, x0, y0, t, g):
        """pega un parche (t por punto, g cantidad) con su esquina en x0, y0."""
        h, w = g.shape; a, b = max(0, y0), max(0, x0); c, d = min(s.H, y0 + h), min(s.W, x0 + w)
        if c <= a or d <= b: return
        q = slice(a, c), slice(b, d); p = slice(a - y0, c - y0), slice(b - x0, d - x0); m = g[p] > .02; n_ = m & ((g[p] > .16) | (s.g[q] < .02)); s.t[q] = np.where(n_, np.minimum(s.t[q], t[p] if np.ndim(t) else t), s.t[q]); s.g[q] = np.where(m, np.maximum(s.g[q], g[p]) + .25 * np.minimum(s.g[q], g[p]), s.g[q])
    def mancha(s, x, y, t, r, dx, dy, est):
        """`est`: cuánto se estira por pegar de lado. De frente queda redonda con puntas; de lado, un manojo de gotas alargadas: una sola, grande y lisa, parecía un pétalo."""
        a = np.arctan2(dy, dx)
        if est < 2.0:   # casi de frente
            if r < .009: return s.redonda(x, y, t, r, a, est)
            s.redonda(x, y, t, r * .72, a, est)
            for _ in range(r_.randint(5, 12)): b = r_.uniform(0, 6.28); q = r * r_.uniform(.45, 1.15); s.redonda(x + np.cos(b) * q * est, y + np.sin(b) * q, t + .01, r * r_.uniform(.10, .38), b, 1.1)
            for _ in range(r_.randint(6, 16)): b = r_.uniform(0, 6.28); q = r * r_.uniform(1.2, 3.8); s.punto(x + np.cos(b) * q * est, y + np.sin(b) * q, t + .03, r * r_.uniform(.05, .16))
            return
        if r < .0062: return s.larga(x, y, t, r, a, est)
        ca, sa = np.cos(a), np.sin(a); s.larga(x, y, t, r * r_.uniform(.42, .58), a, est * .9)
        for _ in range(int(np.clip((r / .0042) ** 1.7, 4, 26))):
            u = r_.randn() * r * est * .95 + r * est * .25; w = r_.randn() * r * (.62 - .10 * np.clip(u / (r * est), -1, 2)); q = r * np.exp(r_.randn() * .45 - 1.45); s.larga(x + ca * u - sa * w, y + sa * u + ca * w, t + r_.uniform(0, .05), q, a + r_.randn() * .10 + w / (r * est) * .35, np.clip(est * r_.uniform(.7, 1.15), 1.4, 4.2))
        for _ in range(r_.randint(4, 11)):   # las que se adelantan
            u = r * est * r_.uniform(1.2, 4.2); b = a + r_.randn() * .16; s.punto(x + np.cos(b) * u, y + np.sin(b) * u, t + .04, r * r_.uniform(.05, .17))
    def larga(s, x, y, t, r, a, est):
        """una gota que pegó de lado: cuerpo ovalado, borde con mordiscos y una cola fina que se corta antes de la última gotita."""
        A_ = r * min(est, 3.2); T = A_ * r_.uniform(.25, 1.7) * np.clip(est - 1., 0, 1); n = int((A_ + T + r) * s.pm) + 3; cx, cy = s.px(x, y); yy, xx = np.mgrid[-n:n + 1, -n:n + 1] / s.pm; X = xx * np.cos(a) + yy * np.sin(a); Y = -xx * np.sin(a) + yy * np.cos(a)
        ej = np.linspace(-A_, A_ + T, 64); w = r * np.sqrt(np.clip(1 - (ej / A_) ** 2, 0, 1)); cola = r * r_.uniform(.14, .30) * np.clip((A_ + T - ej) / (T + A_ * .6), 0, 1) ** .6 * (ej > A_ * .2); w = np.maximum(w, cola); corte = r_.uniform(.55, .95) * T + A_ * .7; w = w * (1 - .9 * np.exp(-((ej - corte) / (r * .30)) ** 2) * (T > r))
        rug = lambda: np.interp(ej, np.linspace(-A_, A_ + T, 15), r_.uniform(.66, 1.16, 15)); arr, aba = w * rug(), w * rug(); eje = r_.randn() * .10 * (ej / A_) ** 2 * r
        W_ = np.where(Y > np.interp(X, ej, eje), np.interp(X, ej, arr, 0, 0), np.interp(X, ej, aba, 0, 0)); d = np.abs(Y - np.interp(X, ej, eje)) / np.maximum(W_, 1e-5); blando = np.clip(.0011 / np.maximum(W_, 1e-4), .22, .9); g = np.clip((1. + blando * .5 - d) / blando, 0, 1) * (W_ > .15 / s.pm) * (.42 + .30 * np.clip(d, 0, 1) ** 3 + .22 * np.clip(-X / A_, 0, 1)) * np.clip(r / .005, .55, 1.); s.moja(int(cx) - n, int(cy) - n, t + np.clip((X + A_) / A_, 0, 4) * .015, g)
    def redonda(s, x, y, t, r, a, est):
        L = r * est * 2.2 + .006; n = int(L * s.pm) + 2; cx, cy = s.px(x, y); yy, xx = np.mgrid[-n:n + 1, -n:n + 1] / s.pm; X = (xx * np.cos(a) + yy * np.sin(a) - r * est * .35) / est; Y = -xx * np.sin(a) + yy * np.cos(a)
        th = np.arctan2(Y, X); ph = r_.rand(6) * 6.28; k = r_.randint(9, 17); borde = 1 + .09 * np.sin(2 * th + ph[0]) + .07 * np.sin(3 * th + ph[1]) + .05 * np.sin(5 * th + ph[2]) + (.30 * np.clip(np.sin(k * th + ph[3]), 0, 1) ** 4 * (.35 + .65 * np.clip(np.cos(th), 0, 1)) if r > .009 else 0)
        d = np.hypot(X, Y) / (r * borde); g = np.clip((1.12 - d) / .30, 0, 1) * (.62 + .38 * np.clip(d, 0, 1) ** 3) * np.clip(r / .012, .45, 1.); s.moja(int(cx) - n, int(cy) - n, t + np.clip(d, 0, 1.3) * .05, g)
        for _ in range(int(r > .010) * r_.randint(2, 6)):   # salpican otras chicas más allá
            q = r * est * r_.uniform(1.4, 3.2); b = a + r_.randn() * .35; s.punto(x + np.cos(b) * q, y + np.sin(b) * q, t + .03, r * r_.uniform(.10, .24))
    def punto(s, x, y, t, r, g=.75):
        n = int(r * s.pm) + 3; cx, cy = s.px(x, y); fx, fy = cx - int(cx), cy - int(cy); yy, xx = (np.mgrid[-n:n + 1, -n:n + 1] - v(fy, fx)[:, None, None]) / s.pm; s.moja(int(cx) - n, int(cy) - n, np.full(xx.shape, t), np.clip((1.15 - np.hypot(xx, yy) / max(r, .0014)) / .35, 0, 1) * g)
    def chorrea(s, x, y, t, largo, ancho, vel):
        """baja frenándose, con una gota gorda en la punta."""
        n = max(4, int(largo * s.pm)); w = int(ancho * 2.2 * s.pm) + 3; j = np.arange(n) / s.pm; x_ = np.cumsum(r_.randn(n) * .10); x_ = (np.convolve(np.pad(x_, 12, "edge"), np.ones(25) / 25, "valid")) / s.pm; an = ancho * (.50 + .12 * np.sin(j * 60 + r_.rand() * 6) + .40 * np.exp(-j / .02) + .62 * np.exp(-((j - largo + ancho) / (ancho * 1.3)) ** 2)); an = an * np.clip((largo - j) / (ancho * .8), 0, 1) ** .5
        xx = np.arange(-w, w + 1)[None] / s.pm; q = np.abs(xx - x_[:, None]) / np.maximum(an[:, None], 1e-4); g = np.clip((1.15 - q) / .4, 0, 1) * (.55 + .25 * (j / largo)[:, None]); tt = t + .12 + (j / largo) ** 1.7 * largo / vel; cx, cy = s.px(x, y)
        s.moja(int(cx) - w, int(cy) - n, np.broadcast_to(tt[::-1, None], g.shape), g[::-1])
    def arrastra(s, x0, x1, y, cae, t0, t1, ancho, semilla):
        """un dedo que resbala con sangre: apoya (yema), y al correrse va dejando hebras que se cortan a medida que se seca."""
        q = np.random.RandomState(semilla); n = int((x1 - x0) * s.pm); h = int(ancho * 2.4 * s.pm); j = np.arange(-int(ancho * 1.6 * s.pm), n) / s.pm; Y = np.arange(-h, h + 1)[:, None] / s.pm; u = np.clip(j / (x1 - x0), 0, 1)
        centro = -cae * u ** 1.6 + .0030 * np.sin(u * 5 + semilla) + .0012 * np.sin(u * 17 + semilla * 2); an = ancho * (1.05 - .30 * u + .10 * np.sin(u * 11 + semilla)); d = (Y - centro) / an
        hebra = q.rand(2 * h + 1); hebra = np.convolve(np.pad(hebra, 3, "edge"), (.1, .25, .3, .25, .1), "same")[3:-3]; idx = np.clip(((d + 1.3) / 2.6 * 2 * h), 0, 2 * h).astype(int); H = hebra[idx]; H = (H - hebra.min()) / (hebra.max() - hebra.min())
        corta = np.asarray(Image.fromarray((q.rand(22, 6) * 255).astype("u1")).resize((len(j), 2 * h + 1), Image.BICUBIC)).astype(float) / 255; seco = .10 + .78 * u ** .8; g = np.clip((H * .45 + corta * .75 - seco) / .34 + .30, 0, 1) * np.clip((1.10 - np.abs(d) - .22 * u * corta) / .42, 0, 1) * (.78 - .46 * u)
        yema = np.hypot(np.minimum(j, 0) / (ancho * 1.35), d); g = g * np.where(j < 0, np.clip((1.05 - yema) / .30, 0, 1), 1); g = np.maximum(g, np.clip((1.10 - np.where(j < 0, yema, np.hypot(j / (ancho * 1.6), d))) / .35, 0, 1) * .85); g = g * np.clip((n / s.pm - j) / .012, 0, 1); cx, cy = s.px(x0, y)
        s.moja(int(cx) + int(round(j[0] * s.pm)), int(cy) - h, np.broadcast_to(t0 + (t1 - t0) * u, g.shape), g)
    def guarda(s):
        """`t` se extiende unos puntos más allá del borde: así el contorno lo da la cantidad, que es suave, y no el reloj, que es a saltos."""
        t = np.clip(s.t / LARGO, 0, 1); im = Image.fromarray((t * 255).astype("u1"))
        seco = np.asarray(im) == 255
        for _ in range(3): im = Image.fromarray(np.where(seco, np.asarray(im.filter(ImageFilter.MinFilter(3))), np.asarray(im)))   # solo hacia lo seco: si no, asoman cuadrados de manchas que llegan después
        g = np.asarray(Image.fromarray((np.clip(s.g, 0, 1) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(.8))); t = np.asarray(im); t, g = (t, g) if s.n == "piso" else (t[::-1], g[::-1]); Image.fromarray(np.dstack([t, g, 0 * g])).save(OUT + "sangre_%s.png" % s.n); print(s.n, s.W, s.H, "mojado %.0f %%" % ((s.t < LARGO).mean() * 100))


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
        s = SUP[sup[k]]; i, u, w = s["eje"], s["u"][0], s["w"][0]; f = F[k]; n_ = abs(f[i]) / np.linalg.norm(f); est = np.clip(1 / max(n_, .16), 1, 4.2); r = min(R[k], .020) * 3.3 / est ** .35; t = T[k] + vida[k]; M[sup[k]].mancha(Q[k][u], Q[k][w], t, r, f[u], f[w], est)
        if sup[k] != "piso" and R[k] > .0088 and r_.rand() < .62: M[sup[k]].chorrea(Q[k][u], Q[k][w] - r * .3, t, min(r_.uniform(.10, .75) * (R[k] / .012), Q[k][w] + .0), r * .26, r_.uniform(.16, .42))
    # La mano del miliciano arrastrada por el canto de la hoja, cuando lo sacan.
    SUP["dedos"] = dict(eje=2, en=0, sg=-1, u=(0, 1.76, 1.985), w=(1, .14, .49)); h = M["dedos"] = Mapa("dedos")   # en su propia lámina: encima de la hoja se confundía con lo que llega después
    for d, (y, an, x0, cae) in enumerate(((.446, .0068, 1.808, .016), (.418, .0078, 1.794, .014), (.388, .0074, 1.800, .012), (.361, .0060, 1.818, .008))):
        h.arrastra(x0, 1.985, y, cae, .55, 1.72, an, 11 + d)
        if d != 2: h.chorrea(x0 + .004 + .006 * d, y - .004, 1.0 + .2 * d, r_.uniform(.05, .19), .0030, .07)
    # El charco: entra por el umbral y corre por las tablas hacia ella.
    # Va aparte y con pocos puntos: guarda a cuántos metros está cada punto (0 a 2) y el shader lo compara con lo que ya avanzó; en segundos de 8 bits el borde salía en escalones.
    pm = 80; u, w = SUP["piso"]["u"], SUP["piso"]["w"]; H, W = int((w[2] - w[1]) * pm), int((u[2] - u[1]) * pm); y, x = (np.mgrid[0:H, 0:W] + .5) / pm; x += u[1]; y += w[1]; ex = np.maximum(np.maximum(2.05 - x, x - 3.70), 0); ez = np.maximum(1.30 - y, 0)
    fibra = ruido(H, W, 90, 9, 5); nube = .7 * ruido(H, W, 26, 22, 6) + .3 * ruido(H, W, 70, 48, 7)
    D_ = np.hypot(ex / (1.0 + 1.5 * np.clip(fibra * 2 - .72, 0, 1)), ez * (1.05 + .5 * nube)) * (.72 + .75 * nube); D_ = D_ + .010 * (ruido(H, W, 120, 90, 8) - .5) * np.clip(D_ / .05, 0, 1)
    Image.fromarray(np.uint8(np.clip(D_ / 2., 0, 1) * 255 + .5)).save(OUT + "sangre_charco.png")
    # La plancha desgarrada del otro lado: recibe de frente lo que cruza el hueco.
    SUP["plancha"] = dict(eje=2, en=0, sg=1, u=(0, 0., .56), w=(1, 0., 2.12)); q = M["plancha"] = Mapa("plancha")
    for k in range(150):
        g = GOLPES[[0, 1, 2, 2, 2, 3][r_.randint(6)]]; x, y_, r = r_.uniform(0, .56), 2.0 * r_.rand() ** 1.3 + .05, .006 * np.exp(r_.randn() * .75); t = g + r_.uniform(.08, .34); q.mancha(x, y_, t, min(r * 1.6, .035), r_.uniform(.2, 1), r_.uniform(-.2, 1), r_.uniform(1.1, 2.2))
        if r > .007: q.chorrea(x, y_, t, min(r_.uniform(.15, .7), y_), r * .42, r_.uniform(.16, .4))
    for q in M.values(): q.guarda()
    o = np.argsort(T); json.dump(dict(p=np.round(P[o], 3).ravel().tolist(), v=np.round(V[o], 2).ravel().tolist(), t=np.round(T[o], 3).tolist(), r=np.round(R[o], 4).tolist(), vida=np.round(vida[o], 3).tolist()), open(OUT + "gotas.json", "w")); print(len(T), "gotas;", {n: int((sup == n).sum()) for n in SUP}, os.path.getsize(OUT + "gotas.json") // 1024, "KB")


if __name__ == "__main__": main()
