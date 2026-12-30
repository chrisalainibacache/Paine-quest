"""Escenas hechas de planos (live_reel.gd): cada plano trae su cámara, su actuación, sus objetos y sus luces. Escribe data/live/<id>/escena.json y
los .bin que bake_clips.gd vuelve animaciones. Todo por cuadro: las metas de manos, teléfono y mirada pueden moverse (F, 3)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast import *

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
WORK = "/home/user/cine/planos"
def _cuerpo(quien, sexo): return Actor(Body("%s/sk_%s.json" % (DATA, quien), "%s/rest_%s.npz" % (DATA, sexo), {n: n for n in np.load("%s/rest_%s.npz" % (DATA, sexo))["names"]}), True)
FUENTES, ARTURO, MUCHACHA, HERNAN, SENORA, ROJAS, SOLDADO, PASAJERO = _cuerpo("fuentes", "m"), _cuerpo("arturo", "m"), _cuerpo("muchacha", "f"), _cuerpo("hernan", "m"), _cuerpo("senora", "f"), _cuerpo("rojas", "m"), _cuerpo("soldado", "m"), _cuerpo("pasajero", "m")
UP = np.array([0, 1.0, 0]); CAL = (1., .86, .70); FRI = (.62, .74, 1.); NEU = (1., .95, .9)


def v(*x): return np.array(x, float)
def dir_(yaw): y = np.radians(yaw); return v(np.sin(y), 0, np.cos(y)), v(np.cos(y), 0, -np.sin(y))   # adelante, izquierda de la persona
def unit(a): a = np.asarray(a, float); return a / np.linalg.norm(a, axis=-1, keepdims=True)
def many(a, F): a = np.asarray(a, float); return np.broadcast_to(a, (F, 3)).copy() if a.ndim == 1 else a
def mix(a, b, w): return a * (1 - np.asarray(w)[:, None]) + b * np.asarray(w)[:, None]
def quat(q): return list(map(float, q))
def sway(t, amp, seed, f=0.5): return np.stack([amp * noise(t, f, seed + i) for i in range(3)], -1)
def saccades(t, amp, seed):
    r = np.random.RandomState(seed); times = np.cumsum(0.45 + r.rand(80) * 0.95); out = (r.normal(0, 1, (81, 3)) * amp)[np.searchsorted(times, t)]
    return np.stack([np.convolve(np.pad(out[:, i], 1, "edge"), [0.25, 0.5, 0.25], "valid") for i in range(3)], -1)
def look(p, who, head_at, eyes_at=None, w=.9, max_head=1.1, max_eye=.42, seed=5, jitter=.02):
    F = len(p.t); head_at = many(head_at, F); eyes_at = head_at if eyes_at is None else many(eyes_at, F)
    p.look(who.neck, who.head, [], head_at, w, 0, max_head=max_head); p.look(who.neck, who.head, who.eyes, eyes_at + saccades(p.t, jitter, seed), 0, 1, max_eye=max_eye); return p
def hand(p, who, side, goal, pole=None, w=1.0): a = who.arm[side]; p.reach(a[0], a[1], a[2], many(goal, len(p.t)), None if pole is None else many(pole, len(p.t)), w)
def axes(face, up=UP):
    """pantalla hacia `face`, borde superior lo más cerca posible de `up` -> (U, N) por cuadro."""
    N = unit(face); N = N[None] if N.ndim == 1 else N; up = np.broadcast_to(up, N.shape); return unit(up - N * (up * N).sum(-1, keepdims=True)), N


AGARRE = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "agarre.json")))   # resolver_agarre.py
def grip(p, who, side, c, U, N, pole, como="leer", pulgar=None):
    """mano cerrada sobre el teléfono, resuelta por resolver_agarre.py. `pulgar`: {pose: peso por cuadro} para que baje a tocar la pantalla."""
    A = AGARRE[como]; F = len(p.t); m = 1 if side == "R" else -1; U = np.broadcast_to(U, (F, 3)); N = np.broadcast_to(N, (F, 3)); X = np.cross(U, N) * m; c = many(c, F); k = lambda q: X * q[0] + U * q[1] + N * q[2]
    hand(p, who, side, c + k(A["wrist"]), pole); palm(p, who, side, k(A["fingers"]), N)
    for f, q in A["bends"].items(): finger(p, who, side, f, q[:3], q[3])
    T = {n: np.array(q) for n, q in A["thumb"].items()}; q = np.repeat(T["rest"][None], F, 0)
    for n, w in (pulgar or {}).items(): q = q * (1 - w)[:, None] + T[n] * w[:, None]
    thumb(p, who, side, q)
def in_hand(p, c, face, side="R", who=ELLA, pole=None, pulgar=None):
    """teléfono en la mano, con la pantalla hacia `face`; si el brazo no llega, el teléfono se acerca -> (c, U, N)."""
    F = len(p.t); U, N = axes(many(face, F)); m = 1 if side == "R" else -1; X = np.cross(U, N); c = many(c, F); a = who.arm[side]; b = who.b; W = AGARRE["leer"]["wrist"]
    reach = sum(np.linalg.norm(b.P0[a[i + 1]] - b.P0[a[i]]) for i in (0, 1)) * .965; h = p.P[:, a[0]]
    for _ in range(6): d = c + X * m * W[0] + U * W[1] + N * W[2] - h; n = np.linalg.norm(d, axis=1); k = n.argmax(); c = c - d[k:k + 1] * max(0, 1 - reach / n[k])   # el cuadro en que el hombro queda más lejos manda
    grip(p, who, side, c, U, N, -U + X * m * .55 - N * .1 if pole is None else pole, pulgar=pulgar); return c, U, N
def to_ear(p, side="R", who=ELLA, fuera=0.):   # `fuera`: metros que se despega, para que el pelo no lo atraviese
    f = p.forward(who.head); h = p.P[:, who.head]; l = unit(np.cross(np.broadcast_to(UP, f.shape), f)); u = np.cross(f, l); s = l * (-1 if side == "R" else 1); U, N = axes(-s * .95 - f * .30, u * .86 - f * .50)   # la pantalla va contra la mejilla: por fuera solo se ve la tapa
    front = qr(p.yawq, np.broadcast_to([0, 0, 1.], f.shape)); out = np.cross(np.broadcast_to(UP, f.shape), front) * (-1 if side == "R" else 1)   # el codo sale del cuerpo, no de la cabeza
    c = h + u * .028 + f * .050 + s * (.084 + fuera); grip(p, who, side, c, U, N, out * .55 + front * .75 + v(0, -1.0, 0), "oido"); return c, U, N
def hold(p, who, side, at, fingers, normal, pole, w=1.0, g=56, radius=.017, index=None):
    """empuña algo cilíndrico (culata, guardamano, linterna) que pasa por `at`: los dedos salen hacia `fingers`, la palma mira a `normal`
    y se cierran alrededor; el pulgar da la vuelta por el otro lado. `index`: dedo índice estirado junto al gatillo."""
    F = len(p.t); n = unit(many(normal, F)); f = unit(many(fingers, F)); f = unit(f - n * (f * n).sum(-1, keepdims=True)); w_ = np.broadcast_to(np.asarray(w, float), (F,))
    goal = many(at, F) - f * .088 - n * (.012 + radius); hand(p, who, side, goal, pole, w_); off = p.P[:, who.arm[side][2]] - goal; palm(p, who, side, f, n, w_); curl(p, who, side, g, w=w_, spread=.4)
    if index is not None: finger(p, who, side, "Index", index, 2., w_)
    thumb(p, who, side, (22, -14, 26, 18, 30), w_); return many(at, F) + off   # si el brazo no alcanza, dónde quedó de verdad
PISTOLA = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "agarre_pistola.json")))   # mano_en.py
def en_pistola(p, who, como, pos, giro, pole, w=1.0, corrida=0., fuera=None, abre=0., wd=None):
    """la mano en la pistola (tools/cinematics/pistola.py): «empuna» (derecha), «apoya» (izquierda sobre la derecha) o «corre» (izquierda en la corredera, `corrida` metros atrás).
    `fuera`: metros que se aparta, en los ejes del arma (por cuadro); `abre`: 0 a 1, dedos abiertos mientras va o viene; `wd`: el peso de los dedos, si no es `w`."""
    A = PISTOLA[como]; side = A["lado"]; F = len(p.t); k = lambda q: qr(giro, np.broadcast_to(np.asarray(q, float), (F, 3))); goal = many(pos, F) + k(A["muneca"]) - k((0, 0, 1.)) * (np.asarray(corrida) * np.ones(F))[:, None]; goal = goal if fuera is None else goal + qr(giro, many(fuera, F)); ab = 1 - .72 * np.asarray(abre) * np.ones(F); wd = w if wd is None else wd
    hand(p, who, side, goal, pole, w); palm(p, who, side, k(A["dedos"]), k(A["palma"]), w)
    for f, q in A["dobla"].items(): finger(p, who, side, f, [x * ab for x in q[:3]], q[3], wd)
    thumb(p, who, side, np.array(A["pulgar"])[None] * np.stack([ab, 1 + 0 * ab, 1 + 0 * ab, ab, ab], -1), wd)
def pose_of(c, U, N): return c, frame(np.cross(U, N), U)   # posición y giro de un objeto cuya cara mira a N
def along(direction, up=UP):
    """giro de un arma o linterna cuyo +Z va por `direction`."""
    d = unit(direction); x = unit(np.cross(np.broadcast_to(up, d.shape), d)); return frame(x, np.cross(d, x))
TERCIADO = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "correa.json")))   # correa.py
FUSIL_ESPALDA = dict(piezas=TERCIADO["correa"] + [dict(escena="res://assets/weapons/assault_rifle.glb", **TERCIADO["fusil"])])
def on_back(p, who):
    """dónde va FUSIL_ESPALDA: pegado al pecho, se mueve con el torso."""
    return p.P[:, who.spine], qm(p.G[:, who.spine], np.broadcast_to(qc(who.b.R[who.spine]), (len(p.t), 4)))
def pipe(direction): d = unit(direction); return frame(np.cross(d, np.broadcast_to([.1, .2, 1.], d.shape)), d)   # cilindro cuyo eje Y va por `direction`
def foot(p, who, side, goal, knee, toe, tilt=0.0):
    a = who.leg[side]; p.reach(a[0], a[1], a[2], many(goal, len(p.t)), many(knee, len(p.t)), 1.0); r = np.cross(UP, unit(toe)); q = qm(frame(r[None], UP[None])[0], qaxis((1., 0, 0), np.radians(tilt)))
    p.orient(a[2], qm(q[None], who.b.R[a[2]][None])[0], 1.0)
def seated(who, t, at, yaw, back=12, hips=.13, feet=((.17, .62, .0), (-.16, .80, .0)), knees=(.42, .10), breath=.012, rate=.42):
    """sentado en el suelo con la espalda en el muro; el pecho respira."""
    p = act(who, t, [("m_idle_neutral_03", 1.0, 1.0, None, True)], at, yaw, False); f, r = dir_(yaw); p.root = p.root * 0 + v(at[0], hips, at[1]); p.fk(); p.turn(0, qaxis(tuple(r), np.radians(-back - 6)))
    s1 = who.b.i("Bip01 Spine1"); p.turn(s1, qaxis(tuple(r), np.radians(back * .9 + 4) + breath * np.sin(t * 2 * np.pi * rate)))
    for side, (la, di, gi), k in zip("LR", feet, knees):
        g = v(at[0], 0, at[1]) + f * di + r * la; g[1] = who.b.P0[who.leg[side][2]][1]; foot(p, who, side, g, f * .3 + v(0, 1, 0) * (k * 4) + r * (la * 1.2), f + r * gi, -6)
    return p
def step(p, who, way, at=.0, first="L", dur=.42, lift=.05):
    """un paso corto: el cuerpo se corre `way` (x, z) y los pies van uno detrás del otro."""
    t = p.t; way = v(way[0], 0, way[1]); feet = {s: (p.P[:, who.leg[s][2]].copy(), p.G[:, who.leg[s][2]].copy()) for s in "LR"}; p.root = p.root + way * .80 * ease(t, at + .05, at + dur * 1.9)[:, None] + v(0, -.012, 0); p.fk(); f = qr(p.yawq, np.broadcast_to([0, 0, 1.], p.root.shape))
    for k, s in enumerate((first, "R" if first == "L" else "L")):
        a = who.leg[s]; w = ease(t, at + k * dur * .85, at + k * dur * .85 + dur); g = feet[s][0] + way * w[:, None] + UP * (lift * np.sin(np.pi * w))[:, None]; p.reach(a[0], a[1], a[2], g, f, 1.0); p.orient(a[2], feet[s][1], 1.0)
    return p
def lean(p, who, deg):
    """inclina el tronco hacia adelante."""
    for n in ("Spine", "Chest", "UpperChest"):
        i = [k for k, m in enumerate(who.b.names) if m == n]
        if i: p.turn(i[0], qaxis_v(p.forward(0, (1., 0, 0)), np.broadcast_to(np.radians(deg), (len(p.t),)).astype(float)))
    return p


def camina(who, t, clip_, desde, vel, at, yaw):
    """camina sin parar: repite la captura y junta los metros de cada vuelta. `at`: dónde está la cadera en t = 0."""
    q = clip(clip_); ciclo = (len(q.q if hasattr(q, "q") else np.load("/home/user/cine/clips/%s.npz" % clip_)["q"]) - 1) / 30.; p = act(who, (desde + t * vel) % ciclo, [(clip_, 0., 1., None, False)], (0, 0), yaw, False); p.t = t; d = np.diff(p.root, axis=0); f = dir_(float(np.ravel(yaw)[0]))[0]; av = d @ f; salta = np.abs(av - np.median(av)) > .10; d[salta] = f * np.median(av); r = np.concatenate([[[0, 0, 0.]], np.cumsum(d, axis=0)])
    p.root[:, 0] = at[0] + r[:, 0]; p.root[:, 2] = at[1] + r[:, 2]; p.fk(); return p
def funde(p, q, w):
    """de una actuación a otra (la misma persona, los mismos cuadros): `w` de 0 a 1. Los dedos se mezclan respecto de su mano."""
    F = len(p.t); w = np.broadcast_to(np.asarray(w, float), (F,)); b = p.b; Lp, Lq = p.G.copy(), q.G.copy(); G = qmix(p.G, q.G, np.repeat(w[:, None], b.n, 1))
    for i in range(b.n):
        a = b.par[i]
        if a >= 0 and any(x in b.names[i] for x in ("Finger", "Thumb", "Index", "Middle", "Ring", "Little")): G[:, i] = qm(G[:, a], qmix(qm(qc(Lp[:, a]), Lp[:, i]), qm(qc(Lq[:, a]), Lq[:, i]), w))
    p.G = G; p.O = p.O * (1 - w)[:, None, None] + q.O * w[:, None, None]; p.root = mix(p.root, q.root, w); p.fk(); return p
def calza(a, u, b, hasta=.7):
    """en qué segundo de la captura `b` (en su primer `hasta`) las piernas van más parecidas a la captura `a` en el segundo `u`: ahí se pasa de una a otra sin tropezar."""
    A, B = clip(a), clip(b); n = [str(x) for x in np.load("%s/rest_%s.npz" % (DATA, "f" if a[0] == "f" else "m"))["names"]]; J = [n.index("Bip01 %s %s" % (l, x)) for l in "LR" for x in ("Thigh", "Calf", "Foot")]
    q = lambda C, k: C.q[np.clip(int(round(k)), 0, C.n - 1)][J]; g = lambda x, y: (1 - np.abs((x * y).sum(-1))).sum(); k0 = u * FPS
    return min(range(int(B.n * hasta)), key=lambda k: g(q(A, k0), q(B, k)) + g(q(A, k0 + 4), q(B, k + 4)) + g(q(A, k0 + 8), q(B, k + 8))) / FPS
def encadena(who, t, at, yaw, piezas):
    """varias capturas seguidas, como una sola: [(captura, desde, vel, cuándo parte, cuánto demora el cambio[, repite])]. Los metros salen de cada captura,
    así que el cuerpo avanza y frena como avanzó la persona. `at`: dónde está la cadera en t = 0. `yaw` puede variar por cuadro."""
    F = len(t); out = None; vel = np.zeros((F - 1, 3)); yr = np.broadcast_to(np.asarray(yaw, float), (F,))
    for clip_, desde, v_, ini, fun, *rep in piezas:
        u = desde + np.maximum(0, t - ini) * v_ if out is not None else desde + (t - ini) * v_; ciclo = (clip(clip_).n - 1) / FPS; u = u % ciclo if rep and rep[0] else np.minimum(u, ciclo)
        p = act(who, u, [(clip_, 0., 1., None, False)], (0, 0), 0., False); d = np.diff(p.root, axis=0); av = np.linalg.norm(d[:, [0, 2]], axis=1); malo = av > np.median(av) * 3 + .03; d[malo] = np.median(d[~malo], axis=0) if (~malo).any() else 0
        Y = np.radians(yr); q_ = qaxis((0, 1, 0), Y); alto = p.root[:, 1].copy(); d = qr(q_[1:], d); p = act(who, u, [(clip_, 0., 1., None, False)], (0, 0), yr, False); p.root[:, 0] = 0; p.root[:, 2] = 0; p.root[:, 1] = alto; p.t = t
        w = np.ones(F) if out is None else ease(t, ini, ini + max(fun, 1e-3)); out = p if out is None else funde(out, p, w); vel = vel * (1 - w[1:])[:, None] + d * w[1:][:, None]
    r = np.concatenate([[[0, 0, 0.]], np.cumsum(vel, axis=0)]); out.root[:, 0] = at[0] + r[:, 0]; out.root[:, 2] = at[1] + r[:, 2]; out.fk(); return out
def dedos_cortos(who, s):
    """dedos `s` veces más cortos (menos el pulgar). En la escena, la persona lleva `dedos=s` para que el juego acorte la malla igual (live_troupe.gd)."""
    for side in "LR":
        for f in ("Index", "Middle", "Ring", "Little"):
            for j in FINGERS[f][2:]: who.b.off[bone(who, side, f, j)] *= s
    for i in range(who.b.n):
        if who.b.par[i] >= 0: who.b.P0[i] = who.b.P0[who.b.par[i]] + qr(who.b.R[who.b.par[i]], who.b.off[i])
def corre(who, t, at, yaw, desde=0., vel=1.):
    """parte a correr desde quieta y sigue corriendo: la partida y la carrera son capturas de una persona (Rocketbox f_run_start y f_run_slow_01), unidas en el
    mismo punto del paso. Los metros salen de la captura, así que ningún pie resbala. `at`: dónde está la cadera en t = 0; `desde`: segundo de la partida."""
    a, b = clip("f_run_start"), clip("f_run_slow_01"); u = desde + t * vel; fin = (a.n - 1) / FPS; ciclo = (b.n - 1) / FPS; F = len(t)
    fase = u - fin; vuelta = np.floor(fase / ciclo); w = ease(u, fin - .20, fin); D1, P1 = a.at(u, 0.); D2, P2 = b.at(fase - vuelta * ciclo, 0.); D = qmix(D1, D2, np.repeat(w[:, None], D1.shape[1], 1))
    for i, j in FINGER_PARENTS(who.b.sn): own = qmix(qm(qc(D1[:, j]), D1[:, i]), qm(qc(D2[:, j]), D2[:, i]), w); D[:, i] = qm(D[:, j], own)
    z1 = np.interp(u, np.arange(a.n) / FPS, a.p[:, 0, 2]); z1 = z1 + np.maximum(0, u - fin) * 2.27; z2 = P2[:, 0, 2] + vuelta * (b.p[-1, 0, 2] - b.p[0, 0, 2])
    av = np.concatenate([[0], np.cumsum(np.diff(z1) * (1 - w[1:]) + np.diff(z2) * w[1:])]) * who.scale; f, l = dir_(yaw); lado = (P1[:, 0, 0] * (1 - w) + P2[:, 0, 0] * w) * who.scale
    root = v(at[0], 0, at[1]) + f * av[:, None] + l * lado[:, None]; root[:, 1] = who.b.P0[0][1] + (P1[:, 0, 1] * (1 - w) + P2[:, 0, 1] * w - (.919 if who is ELLA else .895)) * who.scale
    p = Pose(who.b, t, D, root, np.full(F, np.radians(yaw))); natural(p, who); return p
def _capsulas(p, who):
    """el cuerpo en tramos (inicio, fin, radio): tronco y cabeza primero."""
    n = {x: i for i, x in enumerate(who.b.names)}; P = p.P; c = [(P[:, 0], P[:, who.neck], .125), (P[:, who.head], P[:, who.head] + p.forward(who.head) * .03 + UP * .08, .085)]
    for s_ in "LR": a, l = who.arm[s_], who.leg[s_]; c += [(P[:, a[0]], P[:, a[1]], .045), (P[:, a[1]], P[:, a[2]], .035), (P[:, l[0]], P[:, l[1]], .07), (P[:, l[1]], P[:, l[2]], .05)]
    return c
def _entre(a, b, c, d):
    """distancia entre dos tramos, por cuadro."""
    k = np.linspace(0, 1, 9)[None, :, None]; x = (a[:, None] + (b - a)[:, None] * k)[:, :, None]; y = (c[:, None] + (d - c)[:, None] * k)[:, None]; return np.linalg.norm(x - y, axis=-1).min((1, 2))
def se_meten(p, a, q, b):
    """cuántos metros se mete un cuerpo en el tronco o la cabeza del otro, por cuadro."""
    A, B = _capsulas(p, a), _capsulas(q, b); F = min(len(p.t), len(q.t)); out = np.zeros(F)
    for i, (x, y, r) in enumerate(A):
        for j, (u, w, s_) in enumerate(B):
            if i < 2 or j < 2: out = np.maximum(out, r + s_ - _entre(x[:F], y[:F], u[:F], w[:F]))
    return out
def en_cuadro(x, cam, aim, fov, margen=.94):
    """qué puntos (n, 3) caen dentro de lo que se ve: 16:7,2 con las franjas negras tapando arriba y abajo."""
    z = unit(np.asarray(aim, float) - cam); r = unit(np.cross(z, UP)); u = np.cross(r, z); d = np.asarray(x) - cam; f = d @ z; k = np.tan(np.radians(fov) / 2) * np.maximum(f, 1e-6); return (f > .15) & (np.abs(d @ u) < k * 560 / 720 * margen) & (np.abs(d @ r) < k * 1600 / 720 * margen)
def _cajas(spec):
    """las piezas de un objeto como cajas: [(centro, giro, medio lado)]; None si es un modelo."""
    if "telefono" in spec: return [(v(0, 0, 0), np.eye(3), v(.0365, .076, .0042))]
    if "piezas" in spec: q = [_cajas(p) for p in spec["piezas"]]; return None if any(x is None for x in q) else sum(q, [])
    if "caja" in spec: h = v(*spec["caja"]) / 2
    elif "cuadro" in spec: h = v(spec["cuadro"][0] / 2, spec["cuadro"][1] / 2, .0005)
    elif "cil" in spec: h = v(max(spec["cil"][:2]), spec["cil"][2] / 2, max(spec["cil"][:2]))
    else: return None
    a, b, c = np.radians(spec.get("rot", [0, 0, 0])); X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]]); Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]]); Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return [(v(*spec.get("p", [0, 0, 0])), Y @ X @ Z, h)]
def suelto(p, who, side, spec, pos, giro):
    """por cuadro, cuántos metros separan al objeto de la yema del pulgar y de la del dedo más cercano (lo que esté peor)."""
    cajas = _cajas(spec)
    if cajas is None: return None
    F = len(p.t); giro = np.broadcast_to(giro, (F, 4)); pos = many(pos, F); out = []
    for d in ("Thumb", "Index", "Middle", "Ring"):
        a, b = p.P[:, bone(who, side, d, "Intermediate" if d != "Thumb" else "Proximal")], p.P[:, bone(who, side, d, "Distal")]; e = unit(b - a); mejor = np.full(F, 9.)
        for k in np.linspace(-.012, .024, 7):
            x = qr(qc(giro), b + e * k - pos)
            for c, R, h in cajas: mejor = np.minimum(mejor, np.linalg.norm(np.maximum(np.abs((x - c) @ R) - h, 0), axis=1))
        out.append(mejor)
    return np.where(pos[:, 1] < -1, 0, np.maximum(out[0], np.min(out[1:], axis=0)))


class Reel:
    def __init__(s, name, length, people, props=None, hide=(), brazos=False, **extra):
        """`brazos`: pasa cada brazo por articulaciones.py. En shot, `tiene` = {objeto: (persona, lado)} para lo que va en la mano (lado "RL": a dos manos) y `toca` = {(persona, lado): punto} para lo que no debe soltar;
        `pegado` = [(persona, lado)] si esa mano va fija a la cabeza; `captura` = (persona,) si sus brazos van tal como los trae la captura."""
        s.name = name; s.brazos = brazos; s.corre = 0.; s.rev = []; s.fallas = [];   # `corre`: segundos que se atrasa todo lo que viene (un plano que se agrega al medio)
        s.out = REPO + "/data/live/" + name; s.bin = WORK + "/" + name; os.makedirs(s.out, exist_ok=True); os.makedirs(s.bin, exist_ok=True)
        s.d = dict(length=length, people=people, props=props or {}, hide=list(hide), shots=[], lines=[], cues=[], **extra)
    def time(s, a, b): s.at = a + s.corre; s.dur = b - a; return np.arange(0, s.dur + 2.5 / FPS, 1 / FPS)
    def shot(s, cam, aim, fov, people=None, objects=None, show=(), room=1.0, lights=(), to_cam=None, to_aim=None, to_fov=None, up=None, shake=.35, tiene=None, toca=None, pegado=(), captura=(), **extra):
        k = len(s.d["shots"]); d = dict(at=round(s.at, 4), pos=quat(cam), look=quat(aim), fov=fov, shake=shake, room=room, people={}, show=list(show) + [o for o in (objects or {}) if o in s.d["props"]], lights=list(lights), **extra)
        for key, val in (("to_pos", to_cam), ("to_look", to_aim), ("up", up)):
            if val is not None: d[key] = quat(val)
        if to_fov: d["to_fov"] = to_fov
        for who, (p, _) in (people or {}).items() if s.brazos else ():
            if who in captura: continue   # la captura ya trae los brazos de una persona: corregirlos le mete un tirón
            import articulaciones as art
            quien = [a for a in (ELLA, TENIENTE, FUENTES, ARTURO, MUCHACHA, HERNAN, SENORA, ROJAS, SOLDADO, PASAJERO) if a.b is p.b][0]
            F = len(p.t); dos = {n: s_ for n, (w_, s_) in (tiene or {}).items() if w_ == who and len(s_) == 2}   # a dos manos: manda la primera y la otra acompaña al objeto
            for side in ([x[0] for x in dos.values()] + [x[1] for x in dos.values()] if dos else "LR"):
                pun = (toca or {}).get((who, side)); lleva = [n for n, (w_, s_) in (tiene or {}).items() if w_ == who and s_[0] == side]
                if any(x[1] == side for x in dos.values()): pun = many(objects[[n for n, x in dos.items() if x[1] == side][0]][0], F)
                h_ = quien.arm[side][2]; q = art.natural_arm(p, quien, side, [objects[n] for n in lleva], pun, pegado=quien.head if (who, side) in pegado else None)
                for n, x in zip(lleva, q):
                    if n in dos:
                        c0, q0 = many(objects[n][0], F), np.broadcast_to(objects[n][1], (F, 4)); D = qm(x[1], qc(q0)); a = quien.arm[dos[n][1]]; W = p.P[:, a[2]].copy(); g = qm(D, p.G[:, a[2]]); p.reach(a[0], a[1], a[2], x[0] + qr(D, W - c0), None, 1.); p.orient(a[2], g, 1.)
                    objects[n] = x
        for n, (w_, lados) in (tiene or {}).items():   # lo que va en la mano no se despega de los dedos
            p = people[w_][0]; quien = [a for a in (ELLA, TENIENTE, FUENTES, ARTURO, MUCHACHA, HERNAN, SENORA, ROJAS, SOLDADO, PASAJERO) if a.b is p.b][0]; g = suelto(p, quien, lados[0], s.d["props"][n], *objects[n])
            if g is not None and g.max() > .020: s.fallas.append("plano %d, %.2f s: %s queda a %.1f cm de los dedos de %s (%d cuadros)" % (k + 1, s.at + p.t[g.argmax()], n, g.max() * 100, w_, (g > .020).sum()))
        gente = [(w_, p, [a for a in (ELLA, TENIENTE, FUENTES, ARTURO, MUCHACHA, HERNAN, SENORA, ROJAS, SOLDADO, PASAJERO) if a.b is p.b][0]) for w_, (p, _) in (people or {}).items()]
        for i, (w1, p1, a1) in enumerate(gente):   # dos cuerpos nunca se atraviesan
            for w2, p2, a2 in gente[i + 1:]:
                m = se_meten(p1, a1, p2, a2)
                if m.max() > .02: s.fallas.append("plano %d, %.2f s: %s se mete %.1f cm en %s (%d cuadros)" % (k + 1, s.at + p1.t[m.argmax()], w1, m.max() * 100, w2, (m > .02).sum()))
            if "bestia" in extra:   # Skull: un tronco de 45 cm de radio y brazos que alcanzan 1,6 m al abrirlos
                R = np.array([x[:4] for x in extra["bestia"]["ruta"]], float); xz = np.stack([np.interp(p1.t, R[:, 0], R[:, 1]), np.interp(p1.t, R[:, 0], R[:, 3])], -1); lejos = np.linalg.norm(p1.P[:, 0][:, [0, 2]] - xz, axis=1); lim = 1.9 if extra["bestia"]["clip"] in ("gritar", "caer", "golpe") else .95
                if lejos.min() < lim: s.fallas.append("plano %d, %.2f s: Skull queda a %.2f m de %s" % (k + 1, s.at + p1.t[lejos.argmin()], lejos.min(), w1))
        ALIAS = dict(cerca="isabella", primera="isabella", escribe="salinas", muerto="rojas"); s.rev.append(dict(ini=(v(*cam), v(*aim), fov), fin=(v(*(cam if to_cam is None else to_cam)), v(*(aim if to_aim is None else to_aim)), to_fov or fov), gente={ALIAS.get(w_, w_): (p.P[0], p.P[int(round(s.dur * FPS)) - 1]) for w_, (p, _) in (people or {}).items()}, si=extra.get("si"), no=extra.get("no"), sale=extra.pop("sale", ()), mira={ALIAS.get(w_, w_): p.forward(0)[int(round(s.dur * FPS)) - 1] for w_, (p, _) in (people or {}).items()})); d.pop("sale", None)
        for who, (p, shapes) in (people or {}).items(): clip = f"{who}_{k}"; p.save(f"{s.bin}/{clip}.bin", shapes); d["people"][who] = clip
        if objects: F = len(next(iter(objects.values()))[0]); save_nodes(f"{s.bin}/objetos_{k}.bin", {n: (many(a, F), np.broadcast_to(q, (F, 4))) for n, (a, q) in objects.items()}); d["objects"] = f"objetos_{k}"
        s.d["shots"].append(d)
    def say(s, at, until, text, *segun, **cond):
        """`segun`: (bandera, texto) por si la partida va distinta; vale la primera bandera que esté puesta, y si no hay ninguna, `text`. `si=` y `no=` (también en shot): solo con, o sin, esa bandera."""
        for x in (text,) + tuple(b for _, b in segun): assert len(x) <= 70, x
        s.d["lines"].append(dict(at=round(at + s.corre, 3), until=round(until + s.corre, 3), text=text, **(dict(segun=[list(x) for x in segun]) if segun else {}), **cond))
    def cue(s, at, *c): s.d["cues"].append([round(at + s.corre, 3)] + list(c))
    def music(s, tema, db, desde, *curva):
        """El tema de assets/audio/music, en el bus de la música: suena desde su segundo `desde` al partir la escena, por donde la curva lo deja (dB en segundos de la escena ya montada, sin `corre`; -60 es callado)."""
        s.d.setdefault("pistas", []).append(["res://assets/audio/music/%s.ogg" % tema, "Music", db, desde, [list(p) for p in curva]])
    def revisar(s):
        """nadie aparece ni desaparece dentro de cuadro en un corte. `sale=("quien",)` en el plano donde ya no está: se fue por una puerta o lo tapa una pared."""
        for con in {x["si"] or x["no"] for x in s.rev} - {None} or {None}:
            for tiene_ in (True, False):
                R = [(k, x) for k, x in enumerate(s.rev) if (x["si"] is None or tiene_) and (x["no"] is None or not tiene_)]
                for (i, a), (j, b) in zip(R, R[1:]):
                    for q, x, y, cam, m in [(q, a, b, b["ini"], "desaparece") for q in a["gente"]] + [(q, b, a, a["fin"], "aparece") for q in b["gente"]]:
                        P = x["gente"][q][1 if x is a else 0]
                        if q not in y["gente"] and q not in b["sale"] and en_cuadro(P[[0, len(P) // 4]], *cam).any(): f = "corte %d a %d: %s %s dentro de cuadro" % (i + 1, j + 1, q, m); s.fallas += [f] if f not in s.fallas else []
        for f in s.fallas: print("  OJO", s.name, f)
    def final(s):
        """dónde queda Isabella al volver el control: el último plano en que sale, salvo que la escena traiga `fin`."""
        for x in reversed(s.rev):
            if "isabella" in x["gente"]: P = x["gente"]["isabella"][1][0]; m = x["mira"]["isabella"]; return [round(float(P[0]), 3), .05, round(float(P[2]), 3), round(float(np.degrees(np.arctan2(m[0], m[2]))), 1)]
    def write(s):
        s.revisar(); s.d.setdefault("fin", s.final())
        usados = {c + ".bin" for d in s.d["shots"] for c in list(d["people"].values()) + ([d["objects"]] if "objects" in d else [])} | {x + ".bin" for x in getattr(s, "extra", [])}   # `extra`: actuaciones que usa la sala después de la escena
        for viejo in (set(os.listdir(s.bin)) - usados): os.remove(s.bin + "/" + viejo)   # lo de versiones anteriores no se hornea
        s.d["cues"].sort(key=lambda c: c[0]); s.d["lines"].sort(key=lambda c: c["at"])
        json.dump(s.d, open(s.out + "/escena.json", "w"), ensure_ascii=False, indent=1, default=lambda o: o.tolist() if hasattr(o, "tolist") else float(o)); print(s.name, len(s.d["shots"]), "planos", s.d["length"], "s")


def vuelta(at, rumbo, *pasos, antes=.12):
    """Skull se da vuelta parado: `pasos` (segundo en que levanta, segundo en que pisa, "l"/"r", rumbo adonde llega esa bota). El cuerpo mira siempre entre las dos botas, un poco adelantado;
    el tronco y los brazos llegan después, como cosa pesada. -> dict(ruta, pasos, giros)"""
    def bota(lado, t):
        r = rumbo
        for a, b, l, hasta in pasos:
            if l == lado: u = np.clip((t - a) / (b - a), 0, 1); r = r + (hasta - r) * u * u * (3 - 2 * u)
        return r
    def atras(y, w, z):   # resorte: lo que le falta para alcanzar a la cadera
        x, vel, out = y[0], 0., []
        for g in y: vel += (w * w * (g - x) - 2 * z * w * vel) * h; x += vel * h; out.append(x - g)
        return np.array(out)
    h = .005; T = np.arange(0, pasos[-1][1] + 1.2, h); c = np.array([(bota("l", t + antes) + bota("r", t + antes)) / 2 for t in T]); n = np.hanning(33); c = np.convolve(np.pad(c, 16, "edge"), n / n.sum(), "valid")
    def puntos(*x):   # solo los que hacen falta: entre uno y otro va parejo
        x = np.stack(x, -1); K = [0]
        for k in range(10, len(T), 10):
            j = np.arange(K[-1], k + 1); w = ((j - j[0]) / (j[-1] - j[0]))[:, None]
            if abs(x[j] - (x[j[0]] * (1 - w) + x[j[-1]] * w)).max() > .06: K.append(k - 10 if k - 10 > K[-1] else k)
        return [[round(float(T[k]), 3), *[round(float(q), 2) for q in x[k]], 1.] for k in dict.fromkeys(K + [len(T) - 1])]
    tr, br = atras(c, 13., .85), atras(c, 8., .5); o = 0 * T; g = lambda x, y, z: puntos(x, y, z)
    return dict(ruta=puntos(*[o + q for q in at], c), pasos=[list(p) for p in pasos],
                giros={"spine_01": g(o, .35 * tr, o), "spine_03": g(o, .5 * tr, o), "upperarm_l": g(.8 * br, .3 * tr, .25 * abs(br)), "upperarm_r": g(-.8 * br, .3 * tr, -.25 * abs(br)), "lowerarm_l": g(.5 * br, o, o), "lowerarm_r": g(-.5 * br, o, o)})
def light(p, c, e, r=5, **k): return dict(p=quat(p), c=list(c), e=e, r=r, **k)
