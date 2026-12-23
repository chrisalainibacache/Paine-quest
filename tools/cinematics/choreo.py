"""Coreografía de escenas en vivo: mezcla clips de captura (Rocketbox, sacados con rocketbox_extract.py) y los pasa al esqueleto del juego.
Todo va por cuadro (30 por segundo) y en vectores de numpy. Encima de la captura se suman mirada, ojos, boca y manos apoyadas (IK).
Coordenadas de Godot: Y arriba, la persona mira hacia +Z con yaw 0."""
import json, struct
import numpy as np

FPS = 30.0


# --- cuaterniones (w, x, y, z) ------------------------------------------------------------------------------------------------
def qn(q): return q / np.linalg.norm(q, axis=-1, keepdims=True)
def qc(q): return q * np.array([1, -1, -1, -1.0])
def qm(a, b):
    aw, ax, ay, az = np.moveaxis(a, -1, 0); bw, bx, by, bz = np.moveaxis(b, -1, 0)
    return np.stack([aw*bw-ax*bx-ay*by-az*bz, aw*bx+ax*bw+ay*bz-az*by, aw*by-ax*bz+ay*bw+az*bx, aw*bz+ax*by-ay*bx+az*bw], -1)
def qr(q, v):
    u = q[..., 1:]; w = q[..., :1]; t = 2 * np.cross(u, v)
    return v + w * t + np.cross(u, t)
def qaxis(axis, ang):
    axis = np.broadcast_to(np.asarray(axis, float), np.shape(ang) + (3,)); h = np.asarray(ang)[..., None] / 2
    return np.concatenate([np.cos(h), axis * np.sin(h)], -1)
def qbetween(a, b):
    a = a / np.linalg.norm(a, axis=-1, keepdims=True); b = b / np.linalg.norm(b, axis=-1, keepdims=True)
    w = 1 + (a * b).sum(-1, keepdims=True)
    return qn(np.concatenate([np.maximum(w, 1e-6), np.cross(a, b)], -1))
def qpow(q, t):
    """fracción t de un giro (t por cuadro)."""
    q = np.where(q[..., :1] < 0, -q, q); a = np.arccos(np.clip(q[..., 0], -1, 1)); s = np.sin(a); t = np.asarray(t)
    k = np.where(s < 1e-6, t, np.sin(a * t) / np.maximum(s, 1e-9))
    return np.concatenate([np.cos(a * t)[..., None], q[..., 1:] * k[..., None]], -1)
def qmix(a, b, w):
    b = np.where((a * b).sum(-1, keepdims=True) < 0, -b, b); w = np.asarray(w)[..., None]
    return qn(a * (1 - w) + b * w)
def limit(q, max_ang):
    q = np.where(q[..., :1] < 0, -q, q); ang = 2 * np.arccos(np.clip(q[..., 0], -1, 1))
    return qpow(q, np.where(ang > max_ang, max_ang / np.maximum(ang, 1e-6), 1.0))


# --- curvas -----------------------------------------------------------------------------------------------------------------
def smooth(x): x = np.clip(x, 0, 1); return x * x * x * (x * (6 * x - 15) + 10)
def ease(t, a, b): return smooth((t - a) / max(b - a, 1e-6))
def keys(t, pts):
    """[(tiempo, valor o vector)] con entrada y salida suaves entre claves."""
    v = [np.atleast_1d(np.asarray(p[1], float)) for p in pts]; out = np.repeat(v[0][None], len(t), 0)
    for i in range(1, len(pts)):
        w = ease(t, pts[i - 1][0], pts[i][0])[:, None]; out = out * (1 - w) + v[i] * w if i == 1 else np.where((t >= pts[i - 1][0])[:, None], v[i - 1] * (1 - w) + v[i] * w, out)
    return out[:, 0] if out.shape[1] == 1 else out
def gauss(x, sigma):
    n = max(int(sigma * 4), 1); k = np.exp(-0.5 * (np.arange(-n, n + 1) / max(sigma, 1e-6)) ** 2); k /= k.sum()
    pad = np.pad(x, [(n, n)] + [(0, 0)] * (x.ndim - 1), mode="edge")
    return np.apply_along_axis(lambda c: np.convolve(c, k, "valid"), 0, pad)
def noise(t, freq, seed):
    r = np.random.RandomState(seed); out = 0
    for i in range(4): out = out + np.sin(2 * np.pi * freq * (0.6 + 0.45 * i) * t + r.rand() * 6.28) / (1.5 + i)
    return out / 1.6


class Clip:
    def __init__(self, folder, name):
        d = np.load("%s/%s.npz" % (folder, name)); self.q = d["q"].astype(float); self.p = d["p"].astype(float); self.n = len(self.q); self.name = name
    def at(self, t, start, speed=1.0, loop=False):
        f = (np.asarray(t) * speed + start) * FPS
        if loop:   # ida y vuelta: nunca salta
            m = 2 * (self.n - 1); f = np.mod(f, m); f = np.where(f > self.n - 1, m - f, f)
        f = np.clip(f, 0, self.n - 1.001); i = f.astype(int); w = f - i
        return qmix(self.q[i], self.q[i + 1], np.repeat(w[:, None], self.q.shape[1], 1)), self.p[i] * (1 - w)[:, None, None] + self.p[i + 1] * w[:, None, None]


class Body:
    """Un cuerpo del juego (esqueleto de Godot en reposo) que recibe la captura."""
    def __init__(self, skeleton_json, source_rest, mapping, align=None):
        sk = json.load(open(skeleton_json)); self.names = [b[0] for b in sk]; self.par = [b[1] for b in sk]
        self.off = np.array([b[2] for b in sk], float); self.lrot = np.array([b[3] for b in sk], float); n = len(sk); self.n = n
        self.R = np.zeros((n, 4)); self.P0 = np.zeros((n, 3))
        for i in range(n):
            p = self.par[i]
            if p < 0: self.R[i] = self.lrot[i]; self.P0[i] = self.off[i]
            else: self.R[i] = qm(self.R[p], self.lrot[i]); self.P0[i] = self.P0[p] + qr(self.R[p], self.off[i])
        s = np.load(source_rest); self.sn = list(s["names"]); self.sp = s["pos"]
        self.map = {}; self.A = {}
        for t, src in mapping.items():
            if t in self.names and src in self.sn: self.map[self.names.index(t)] = self.sn.index(src); self.A[self.names.index(t)] = np.array([1.0, 0, 0, 0])
        for t, child_t, src, child_s, *base in (align or []):   # brazos, piernas y dedos: el reposo del juego (T) no es el de la captura (A)
            a = self.names.index(t); c, d = self.sn.index(src), self.sn.index(child_s); B = self.A[self.names.index(base[0])] if base else np.array([1.0, 0, 0, 0])
            to = self.P0[self.names.index(child_t)] - self.P0[a] if child_t else self.P0[a] - self.P0[self.par[a]]   # sin hijo (última falange): sigue derecha
            self.A[a] = qm(qbetween(qr(B, to), self.sp[d] - self.sp[c]), B)
        self.kids = [[j for j in range(n) if self._under(j, i)] for i in range(n)]
    def _under(self, j, i):
        while j >= 0:
            if j == i: return True
            j = self.par[j]
        return False
    def i(self, name): return self.names.index(name)


class Pose:
    """La actuación completa (F cuadros). G = giros en el mundo, P = posiciones, O = corrimiento propio de huesos de la cara."""
    def __init__(self, body, t, D, root, yaw):
        self.b = body; self.t = t; F = len(t); n = body.n; Y = qaxis((0, 1, 0), np.broadcast_to(np.asarray(yaw, float), (F,)))
        self.yawq = Y; self.G = np.zeros((F, n, 4)); self.O = np.zeros((F, n, 3)); self.root = root
        for i in range(n):
            if i in body.map: self.G[:, i] = qm(qm(Y, D[:, body.map[i]]), np.broadcast_to(qm(body.A[i], body.R[i]), (F, 4)))
            else:
                p = body.par[i]
                self.G[:, i] = qm(self.G[:, p], np.broadcast_to(body.lrot[i], (F, 4))) if p >= 0 else qm(Y, np.broadcast_to(body.R[i], (F, 4)))
        self.fk()
    def fk(self):
        F = len(self.t); self.P = np.zeros((F, self.b.n, 3))
        for i in range(self.b.n):
            p = self.b.par[i]
            self.P[:, i] = self.root if p < 0 else self.P[:, p] + qr(self.G[:, p], np.broadcast_to(self.b.off[i], (F, 3)))
    def turn(self, bone, r, fk=True):
        """gira un hueso (y todo lo que cuelga de él) en el mundo."""
        for j in self.b.kids[bone]: self.G[:, j] = qm(r, self.G[:, j])
        if fk: self.fk()
    def forward(self, bone, axis=(0, 0, 1.0)):
        """hacia dónde mira un hueso que en reposo mira hacia +Z."""
        return qr(qm(self.G[:, bone], np.broadcast_to(qc(self.b.R[bone]), (len(self.t), 4))), np.broadcast_to(np.asarray(axis, float), (len(self.t), 3)))
    def local(self, bone, axis, ang):
        """giro sobre un eje propio del hueso (en su reposo)."""
        self.turn(bone, qaxis_v(self.forward(bone, axis), np.broadcast_to(ang, (len(self.t),))))
    def look(self, neck, head, eyes, target, w_head, w_eyes, max_head=1.0, max_eye=0.42, spine=None, w_spine=0.0):
        target = np.broadcast_to(target, (len(self.t), 3))
        for bone, share in ([(spine, w_spine)] if spine is not None else []) + [(neck, 0.4), (head, 1.0)]:
            r = limit(qbetween(self.forward(head), target - self.P[:, head] - np.array([0, 0.09, 0])), max_head)
            self.turn(bone, qpow(r, np.broadcast_to(np.asarray(w_head) * share, (len(self.t),))))
        for e in eyes:
            r = limit(qbetween(self.forward(e), target - self.P[:, e]), max_eye)
            self.turn(e, qpow(r, np.broadcast_to(w_eyes, (len(self.t),))), fk=False)
        self.fk()
    def reach(self, up, lo, end, target, pole, w):
        """dos huesos (brazo o pierna) hasta `target`; el codo o la rodilla apunta hacia `pole`."""
        F = len(self.t); w = np.broadcast_to(np.asarray(w, float), (F,)); a = self.P[:, up]
        goal = self.P[:, end] * (1 - w)[:, None] + np.broadcast_to(target, (F, 3)) * w[:, None]
        l1 = np.linalg.norm(self.P[:, lo] - a, axis=-1); l2 = np.linalg.norm(self.P[:, end] - self.P[:, lo], axis=-1)
        d = goal - a; L = np.linalg.norm(d, axis=-1); Lc = np.clip(L, abs(l1 - l2) + 1e-4, (l1 + l2) * 0.999); u = d / L[:, None]; goal = a + u * Lc[:, None]
        cur = self.P[:, lo] - a; pole = cur if pole is None else np.broadcast_to(np.asarray(pole, float), (F, 3))
        side = cur * (1 - w)[:, None] / l1[:, None] + pole * w[:, None]; side = side - (side * u).sum(-1, keepdims=True) * u; side /= np.maximum(np.linalg.norm(side, axis=-1, keepdims=True), 1e-6)
        c = (l1**2 + Lc**2 - l2**2) / (2 * l1 * Lc); s = np.sqrt(np.maximum(1 - c**2, 0)); knee = a + (u * c[:, None] + side * s[:, None]) * l1[:, None]
        keep = self.G[:, self.b.kids[end]].copy()
        self.turn(up, qbetween(cur, knee - a)); self.turn(lo, qbetween(self.P[:, end] - self.P[:, lo], goal - self.P[:, lo]))
        self.G[:, self.b.kids[end]] = keep; self.fk()
    def orient(self, bone, world_q, w):
        """lleva el hueso a un giro del mundo (los hijos lo siguen)."""
        r = qm(np.broadcast_to(world_q, (len(self.t), 4)), qc(self.G[:, bone])); self.turn(bone, qpow(r, np.broadcast_to(w, (len(self.t),))))
    def save(self, path, shapes=None):
        """giros y posiciones locales, listos para bake_clips.gd."""
        F, n = len(self.t), self.b.n; L = np.zeros((F, n, 4))
        for i in range(n):
            p = self.b.par[i]; L[:, i] = self.G[:, i] if p < 0 else qm(qc(self.G[:, p]), self.G[:, i])
        L = qn(L)
        for k in range(1, F):
            s = np.where((L[k] * L[k - 1]).sum(-1) < 0, -1.0, 1.0); L[k] *= s[:, None]
        still = [bool(np.abs(L[:, i] - L[:1, i]).max() < 1e-4 and np.abs(L[0, i] - self.b.lrot[i] * np.sign((L[0, i] * self.b.lrot[i]).sum())).max() < 1e-4) for i in range(n)]
        rot = [i for i in range(n) if not still[i]]; pos = [i for i in range(n) if self.b.par[i] < 0 or np.abs(self.O[:, i]).max() > 1e-5]
        head = json.dumps({"fps": FPS, "frames": F, "rot": [self.b.names[i] for i in rot], "pos": [self.b.names[i] for i in pos], "shapes": list(shapes or {})}).encode()
        with open(path, "wb") as f:
            f.write(struct.pack("<I", len(head))); f.write(head)
            for i in rot: f.write(L[:, i][:, [1, 2, 3, 0]].astype("<f4").tobytes())
            for i in pos:
                v = self.root if self.b.par[i] < 0 else np.broadcast_to(self.b.off[i], (F, 3)) + self.O[:, i]
                f.write(v.astype("<f4").tobytes())
            for v in (shapes or {}).values(): f.write(np.clip(v, 0, 1).astype("<f4").tobytes())


def save_nodes(path, nodes):
    """objetos de la escena: {nombre: (posición [F,3], giro [F,4])}."""
    F = len(next(iter(nodes.values()))[0]); head = json.dumps({"fps": FPS, "frames": F, "rot": [], "pos": [], "nodes": list(nodes)}).encode()
    with open(path, "wb") as f:
        f.write(struct.pack("<I", len(head))); f.write(head)
        for p, q in nodes.values(): f.write(np.asarray(q)[:, [1, 2, 3, 0]].astype("<f4").tobytes()); f.write(np.asarray(p).astype("<f4").tobytes())


def frame(x, y):
    """giro cuyo eje X va por `x` y cuyo eje Y va lo más cerca posible de `y` (por cuadro)."""
    x = x / np.linalg.norm(x, axis=-1, keepdims=True); z = np.cross(x, y); z /= np.linalg.norm(z, axis=-1, keepdims=True); y = np.cross(z, x)
    m = np.stack([x, y, z], -1); w = np.sqrt(np.maximum(1 + m[:, 0, 0] + m[:, 1, 1] + m[:, 2, 2], 1e-9)) / 2
    q0 = np.stack([w, np.sqrt(np.maximum(1 + m[:, 0, 0] - m[:, 1, 1] - m[:, 2, 2], 0)) / 2 * np.sign(m[:, 2, 1] - m[:, 1, 2] + 1e-12),
                   np.sqrt(np.maximum(1 - m[:, 0, 0] + m[:, 1, 1] - m[:, 2, 2], 0)) / 2 * np.sign(m[:, 0, 2] - m[:, 2, 0] + 1e-12),
                   np.sqrt(np.maximum(1 - m[:, 0, 0] - m[:, 1, 1] + m[:, 2, 2], 0)) / 2 * np.sign(m[:, 1, 0] - m[:, 0, 1] + 1e-12)], -1)
    return qn(q0)


def qaxis_v(axis, ang):
    h = ang[..., None] / 2; axis = axis / np.linalg.norm(axis, axis=-1, keepdims=True)
    return np.concatenate([np.cos(h), axis * np.sin(h)], -1)


def FINGER_PARENTS(names):
    """(dedo, hueso del que cuelga), de la mano hacia la punta."""
    names = list(names); out = []
    for s in "LR":
        for f in "01234":
            for k in ("", "1", "2"):
                n = "Bip01 %s Finger%s%s" % (s, f, k)
                if n in names: out.append((names.index(n), names.index("Bip01 %s Hand" % s if k == "" else "Bip01 %s Finger%s%s" % (s, f, "" if k == "1" else "1"))))
    return out


def mix_layers(t, layers, names):
    """[(clip, inicio, velocidad, peso(t) o None, repite[, huesos])]: la primera es la base y cada una se funde sobre la anterior.
    `huesos`: trozos de nombre; la capa solo toca esos (p. ej. los dedos de una mano)."""
    D = P = None
    for clip, start, speed, w, loop, *only in layers:
        q, p = clip.at(t, start, speed, loop)
        if D is None: D, P = q, p; continue
        w = np.broadcast_to(w, (len(t),)); m = np.array([not only or any(o in n for o in only[0]) for n in names], float)
        base = D; D = qmix(D, q, w[:, None] * m[None])
        for i, j in FINGER_PARENTS(names):   # los dedos se mezclan respecto de su mano: mezclados en el mundo se dan vuelta
            own = qmix(qm(qc(base[:, j]), base[:, i]), qm(qc(q[:, j]), q[:, i]), w * m[i]); D[:, i] = qm(D[:, j], own)
        if not only: P = P * (1 - w)[:, None, None] + p * w[:, None, None]
    return D, P


VOWEL = {"a": (1.0, 0.0), "e": (0.62, 0.5), "i": (0.32, 0.9), "o": (0.72, -0.8), "u": (0.34, -1.0), "á": (1.0, 0.0), "é": (0.68, 0.5), "í": (0.34, 0.9), "ó": (0.78, -0.8), "ú": (0.36, -1.0)}
def mouth(t, lines):
    """boca según el texto: [(inicio, segundos hablando, texto)] -> (abertura 0..1, ancho -1..1, labios juntos 0..1)."""
    op = np.zeros(len(t)); wd = np.zeros(len(t)); cl = np.zeros(len(t))
    for start, dur, text in lines:
        text = text.lower(); cost = [0.0 if c in "«»¿¡" else 2.6 if c in ".,:?…" else 0.7 if c == " " else 1.0 for c in text]; total = sum(cost); x = start
        for c, k in zip(text, cost):
            d = dur * k / total; m = (t >= x) & (t < x + d)
            if c in VOWEL: op[m], wd[m] = VOWEL[c]
            elif c in "mbp": cl[m] = 1.0
            elif c.isalpha(): op[m] = 0.22
            x += d
    return np.clip(gauss(op, 1.25), 0, 1), gauss(wd, 2.0), np.clip(gauss(cl, 0.8) * 1.5, 0, 1)
