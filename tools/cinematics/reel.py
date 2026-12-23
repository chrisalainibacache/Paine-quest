"""Escenas hechas de planos (live_reel.gd): cada plano trae su cámara, su actuación, sus objetos y sus luces. Escribe data/live/<id>/escena.json y
los .bin que bake_clips.gd vuelve animaciones. Todo por cuadro: las metas de manos, teléfono y mirada pueden moverse (F, 3)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast import *

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
WORK = "/home/user/cine/planos"
FUENTES = Actor(Body(DATA + "/sk_fuentes.json", DATA + "/rest_m.npz", {n: n for n in np.load(DATA + "/rest_m.npz")["names"]}), True)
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
def bone(who, side, finger, joint):
    g = "Left" if side == "L" else "Right"; num = FINGERS[finger][0]; k = FINGERS[finger].index(joint) - 1; n = [g + finger + joint, f"Bip01 {side} Finger{num}" + ("" if k == 0 else str(k))]
    return [i for i, x in enumerate(who.b.names) if x in n][0]
def palm(p, who, side, fingers, normal, w=1.0):
    """orienta la mano: hacia dónde apuntan los dedos y hacia dónde mira la palma."""
    F = len(p.t); h = who.arm[side][2]; b = who.b; x0 = unit(b.P0[bone(who, side, "Middle", "Proximal")] - b.P0[h]); l = b.P0[bone(who, side, "Index", "Proximal")] - b.P0[bone(who, side, "Little", "Proximal")]
    n0 = unit(np.cross(x0, l) * (1 if side == "L" else -1)); F0 = frame(x0[None], n0[None])[0]; F1 = frame(unit(many(fingers, F)), many(normal, F))
    p.orient(h, qm(qm(F1, np.broadcast_to(qc(F0), (F, 4))), np.broadcast_to(b.R[h], (F, 4))), w)
def knuckles(p, who, side, finger, angles):
    b = who.b; F = len(p.t); eje = unit(b.P0[bone(who, side, "Index", "Proximal")] - b.P0[bone(who, side, "Little", "Proximal")]) * (1 if side == "R" else -1)
    for f, a in zip(FINGERS[finger][1:], angles):
        i = bone(who, side, finger, f); q = qm(p.G[:, i], np.broadcast_to(qc(b.R[i]), (F, 4))); p.turn(i, qaxis_v(qr(q, np.broadcast_to(eje, (F, 3))), np.broadcast_to(np.radians(a), (F,)).astype(float)), fk=False)
    p.fk()
def curl(p, who, side, g, thumb=None):
    for f in FINGERS: knuckles(p, who, side, f, [(g if f != "Thumb" else (g * .5 if thumb is None else thumb))] * 3)
def aim_bone(p, i, child, goal):
    a = p.P[:, i]; d0 = unit(p.P[:, child] - a if child is not None else a - p.P[:, p.b.par[i]]); d1 = unit(many(goal, len(p.t)) - a); ax = np.cross(d0, d1); s = np.linalg.norm(ax, axis=-1)
    p.turn(i, qaxis_v(np.where(s[:, None] > 1e-6, ax, UP), np.arctan2(s, (d0 * d1).sum(-1))))
def axes(face, up=UP):
    """pantalla hacia `face`, borde superior lo más cerca posible de `up` -> (U, N) por cuadro."""
    N = unit(face); N = N[None] if N.ndim == 1 else N; up = np.broadcast_to(up, N.shape); return unit(up - N * (up * N).sum(-1, keepdims=True)), N


THUMB = ((.050, -.058, .004), (.034, -.042, .0165), (.013, -.039, .0150))
def grip(p, who, side, c, U, N, pole, incl=.55, wx=.070, wy=-.110, wz=-.037, curls=((10, 62, 42), (8, 66, 46), (10, 68, 48), (14, 66, 44)), thumb=THUMB, roll=(-35, -35)):
    """mano cerrada sobre el teléfono: dorso en la palma, cuatro dedos dando la vuelta al canto y el pulgar por delante (`thumb` puede moverse)."""
    F = len(p.t); m = 1 if side == "R" else -1; U = np.broadcast_to(U, (F, 3)); N = np.broadcast_to(N, (F, 3)); X = np.cross(U, N) * m; c = many(c, F)
    L = lambda q: c + X * many(q, F)[:, :1] + U * many(q, F)[:, 1:2] + N * many(q, F)[:, 2:]
    hand(p, who, side, L((wx, wy, wz)), pole); palm(p, who, side, -X * np.sqrt(1 - incl ** 2) + U * incl + N * .10, N)
    for d, a in zip(("Index", "Middle", "Ring", "Little"), curls): knuckles(p, who, side, d, a)
    i, j, k = [bone(who, side, "Thumb", f) for f in FINGERS["Thumb"][1:]]; aim_bone(p, i, j, L(thumb[0])); aim_bone(p, j, k, L(thumb[1])); aim_bone(p, k, None, L(thumb[2]))
    for b_, g_ in zip((j, k), roll):
        h = [x for x in range(who.b.n) if who.b.par[x] == b_]; ax = p.P[:, h[0]] - p.P[:, b_] if h else p.P[:, b_] - p.P[:, who.b.par[b_]]; p.turn(b_, qaxis_v(ax, np.full(F, np.radians(g_ * m))))
def in_hand(p, c, face, side="R", who=ELLA, pole=None, thumb=THUMB):
    """teléfono en la mano, con la pantalla hacia `face`; si el brazo no llega, el teléfono se acerca -> (c, U, N)."""
    F = len(p.t); U, N = axes(many(face, F)); m = 1 if side == "R" else -1; X = np.cross(U, N); c = many(c, F); a = who.arm[side]; b = who.b
    reach = sum(np.linalg.norm(b.P0[a[i + 1]] - b.P0[a[i]]) for i in (0, 1)) * .965; h = p.P[:, a[0]]
    for _ in range(6): d = c + X * m * .070 - U * .110 - N * .037 - h; n = np.linalg.norm(d, axis=1); k = n.argmax(); c = c - d[k:k + 1] * max(0, 1 - reach / n[k])   # el cuadro en que el hombro queda más lejos manda
    grip(p, who, side, c, U, N, -U + X * m * .55 - N * .1 if pole is None else pole, thumb=thumb); return c, U, N
def to_ear(p, side="R", who=ELLA):
    f = p.forward(who.head); h = p.P[:, who.head]; l = unit(np.cross(np.broadcast_to(UP, f.shape), f)); u = np.cross(f, l); s = l * (-1 if side == "R" else 1); U, N = axes(-s * .96 + f * .24, u * .86 - f * .50)
    front = qr(p.yawq, np.broadcast_to([0, 0, 1.], f.shape)); out = np.cross(np.broadcast_to(UP, f.shape), front) * (-1 if side == "R" else 1)   # el codo sale del cuerpo, no de la cabeza
    c = h + u * .028 + f * .050 + s * .090; grip(p, who, side, c, U, N, out * .55 + front * .75 + v(0, -1.0, 0), incl=.80, wx=.050, wy=-.098, thumb=((.047, -.036, .000), (.043, -.010, .006), (.036, .012, .0075))); return c, U, N
def pose_of(c, U, N): return c, frame(np.cross(U, N), U)   # posición y giro de un objeto cuya cara mira a N
def along(direction, up=UP):
    """giro de un arma o linterna cuyo +Z va por `direction`."""
    d = unit(direction); x = unit(np.cross(np.broadcast_to(up, d.shape), d)); return frame(x, np.cross(d, x))
def pipe(direction): d = unit(direction); return frame(np.cross(d, np.broadcast_to([.1, .2, 1.], d.shape)), d)   # cilindro cuyo eje Y va por `direction`
def foot(p, who, side, goal, knee, toe, tilt=0.0):
    a = who.leg[side]; p.reach(a[0], a[1], a[2], many(goal, len(p.t)), many(knee, len(p.t)), 1.0); r = np.cross(UP, unit(toe)); q = qm(frame(r[None], UP[None])[0], qaxis((1., 0, 0), np.radians(tilt)))
    p.orient(a[2], qm(q[None], who.b.R[a[2]][None])[0], 1.0)
def seated(who, t, at, yaw, back=12, hips=.13, feet=((.17, .62, .0), (-.16, .80, .0)), knees=(.42, .10), breath=.012):
    """sentado en el suelo con la espalda en el muro; el pecho respira."""
    p = act(who, t, [("m_idle_neutral_03", 1.0, 1.0, None, True)], at, yaw, False); f, r = dir_(yaw); p.root = p.root * 0 + v(at[0], hips, at[1]); p.fk(); p.turn(0, qaxis(tuple(r), np.radians(-back - 6)))
    s1 = who.b.i("Bip01 Spine1"); p.turn(s1, qaxis(tuple(r), np.radians(back * .9 + 4) + breath * np.sin(t * 2 * np.pi * .42)))
    for side, (la, di, gi), k in zip("LR", feet, knees):
        g = v(at[0], 0, at[1]) + f * di + r * la; g[1] = who.b.P0[who.leg[side][2]][1]; foot(p, who, side, g, f * .3 + v(0, 1, 0) * (k * 4) + r * (la * 1.2), f + r * gi, -6)
    return p
def lean(p, who, deg):
    """inclina el tronco hacia adelante."""
    for n in ("Spine", "Chest", "UpperChest"):
        i = [k for k, m in enumerate(who.b.names) if m == n]
        if i: p.turn(i[0], qaxis_v(p.forward(0, (1., 0, 0)), np.broadcast_to(np.radians(deg), (len(p.t),)).astype(float)))
    return p


class Reel:
    def __init__(s, name, length, people, props=None, hide=(), **extra):
        s.name = name; s.out = REPO + "/data/live/" + name; s.bin = WORK + "/" + name; os.makedirs(s.out, exist_ok=True); os.makedirs(s.bin, exist_ok=True)
        s.d = dict(length=length, people=people, props=props or {}, hide=list(hide), shots=[], lines=[], cues=[], **extra)
    def time(s, a, b): s.at = a; s.dur = b - a; return np.arange(0, s.dur + 2.5 / FPS, 1 / FPS)
    def shot(s, cam, aim, fov, people=None, objects=None, show=(), room=1.0, lights=(), to_cam=None, to_aim=None, to_fov=None, up=None, shake=.35, **extra):
        k = len(s.d["shots"]); d = dict(at=round(s.at, 4), pos=quat(cam), look=quat(aim), fov=fov, shake=shake, room=room, people={}, show=list(show) + [o for o in (objects or {}) if o in s.d["props"]], lights=list(lights), **extra)
        for key, val in (("to_pos", to_cam), ("to_look", to_aim), ("up", up)):
            if val is not None: d[key] = quat(val)
        if to_fov: d["to_fov"] = to_fov
        for who, (p, shapes) in (people or {}).items(): clip = f"{who}_{k}"; p.save(f"{s.bin}/{clip}.bin", shapes); d["people"][who] = clip
        if objects: F = len(next(iter(objects.values()))[0]); save_nodes(f"{s.bin}/objetos_{k}.bin", {n: (many(a, F), np.broadcast_to(q, (F, 4))) for n, (a, q) in objects.items()}); d["objects"] = f"objetos_{k}"
        s.d["shots"].append(d)
    def say(s, at, until, text): assert len(text) <= 70, text; s.d["lines"].append(dict(at=at, until=until, text=text))
    def cue(s, *c): s.d["cues"].append(list(c))
    def write(s):
        s.d["cues"].sort(key=lambda c: c[0]); s.d["lines"].sort(key=lambda c: c["at"])
        json.dump(s.d, open(s.out + "/escena.json", "w"), ensure_ascii=False, indent=1, default=lambda o: o.tolist() if hasattr(o, "tolist") else float(o)); print(s.name, len(s.d["shots"]), "planos", s.d["length"], "s")


def light(p, c, e, r=5, **k): return dict(p=quat(p), c=list(c), e=e, r=r, **k)
