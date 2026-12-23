"""Escenas hechas de planos (live_reel.gd): cada plano trae su cámara, su actuación, sus objetos y sus luces. Escribe data/live/<id>/escena.json y
los .bin que bake_clips.gd vuelve animaciones. Todo por cuadro: las metas de manos, teléfono y mirada pueden moverse (F, 3)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast import *

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
WORK = "/home/user/cine/planos"
def _cuerpo(quien, sexo): return Actor(Body("%s/sk_%s.json" % (DATA, quien), "%s/rest_%s.npz" % (DATA, sexo), {n: n for n in np.load("%s/rest_%s.npz" % (DATA, sexo))["names"]}), True)
FUENTES, ARTURO, MUCHACHA, HERNAN = _cuerpo("fuentes", "m"), _cuerpo("arturo", "m"), _cuerpo("muchacha", "f"), _cuerpo("hernan", "m")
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


class Reel:
    def __init__(s, name, length, people, props=None, hide=(), brazos=False, **extra):
        """`brazos`: pasa cada brazo por articulaciones.py. En shot, `tiene` = {objeto: (persona, lado)} para lo que va en la mano (lado "RL": a dos manos) y `toca` = {(persona, lado): punto} para lo que no debe soltar;
        `pegado` = [(persona, lado)] si esa mano va fija a la cabeza."""
        s.name = name; s.brazos = brazos; s.corre = 0.;   # `corre`: segundos que se atrasa todo lo que viene (un plano que se agrega al medio)
        s.out = REPO + "/data/live/" + name; s.bin = WORK + "/" + name; os.makedirs(s.out, exist_ok=True); os.makedirs(s.bin, exist_ok=True)
        s.d = dict(length=length, people=people, props=props or {}, hide=list(hide), shots=[], lines=[], cues=[], **extra)
    def time(s, a, b): s.at = a + s.corre; s.dur = b - a; return np.arange(0, s.dur + 2.5 / FPS, 1 / FPS)
    def shot(s, cam, aim, fov, people=None, objects=None, show=(), room=1.0, lights=(), to_cam=None, to_aim=None, to_fov=None, up=None, shake=.35, tiene=None, toca=None, pegado=(), **extra):
        k = len(s.d["shots"]); d = dict(at=round(s.at, 4), pos=quat(cam), look=quat(aim), fov=fov, shake=shake, room=room, people={}, show=list(show) + [o for o in (objects or {}) if o in s.d["props"]], lights=list(lights), **extra)
        for key, val in (("to_pos", to_cam), ("to_look", to_aim), ("up", up)):
            if val is not None: d[key] = quat(val)
        if to_fov: d["to_fov"] = to_fov
        for who, (p, _) in (people or {}).items() if s.brazos else ():
            import articulaciones as art
            quien = [a for a in (ELLA, TENIENTE, FUENTES, ARTURO, MUCHACHA, HERNAN) if a.b is p.b][0]
            F = len(p.t); dos = {n: s_ for n, (w_, s_) in (tiene or {}).items() if w_ == who and len(s_) == 2}   # a dos manos: manda la primera y la otra acompaña al objeto
            for side in ([x[0] for x in dos.values()] + [x[1] for x in dos.values()] if dos else "LR"):
                pun = (toca or {}).get((who, side)); lleva = [n for n, (w_, s_) in (tiene or {}).items() if w_ == who and s_[0] == side]
                if any(x[1] == side for x in dos.values()): pun = many(objects[[n for n, x in dos.items() if x[1] == side][0]][0], F)
                h_ = quien.arm[side][2]; q = art.natural_arm(p, quien, side, [objects[n] for n in lleva], pun, pegado=quien.head if (who, side) in pegado else None)
                for n, x in zip(lleva, q):
                    if n in dos:
                        c0, q0 = many(objects[n][0], F), np.broadcast_to(objects[n][1], (F, 4)); D = qm(x[1], qc(q0)); a = quien.arm[dos[n][1]]; W = p.P[:, a[2]].copy(); g = qm(D, p.G[:, a[2]]); p.reach(a[0], a[1], a[2], x[0] + qr(D, W - c0), None, 1.); p.orient(a[2], g, 1.)
                    objects[n] = x
        for who, (p, shapes) in (people or {}).items(): clip = f"{who}_{k}"; p.save(f"{s.bin}/{clip}.bin", shapes); d["people"][who] = clip
        if objects: F = len(next(iter(objects.values()))[0]); save_nodes(f"{s.bin}/objetos_{k}.bin", {n: (many(a, F), np.broadcast_to(q, (F, 4))) for n, (a, q) in objects.items()}); d["objects"] = f"objetos_{k}"
        s.d["shots"].append(d)
    def say(s, at, until, text, *segun, **cond):
        """`segun`: (bandera, texto) por si la partida va distinta; vale la primera bandera que esté puesta, y si no hay ninguna, `text`. `si=` y `no=` (también en shot): solo con, o sin, esa bandera."""
        for x in (text,) + tuple(b for _, b in segun): assert len(x) <= 70, x
        s.d["lines"].append(dict(at=round(at + s.corre, 3), until=round(until + s.corre, 3), text=text, **(dict(segun=[list(x) for x in segun]) if segun else {}), **cond))
    def cue(s, at, *c): s.d["cues"].append([round(at + s.corre, 3)] + list(c))
    def write(s):
        usados = {c + ".bin" for d in s.d["shots"] for c in list(d["people"].values()) + ([d["objects"]] if "objects" in d else [])}
        for viejo in (set(os.listdir(s.bin)) - usados): os.remove(s.bin + "/" + viejo)   # lo de versiones anteriores no se hornea
        s.d["cues"].sort(key=lambda c: c[0]); s.d["lines"].sort(key=lambda c: c["at"])
        json.dump(s.d, open(s.out + "/escena.json", "w"), ensure_ascii=False, indent=1, default=lambda o: o.tolist() if hasattr(o, "tolist") else float(o)); print(s.name, len(s.d["shots"]), "planos", s.d["length"], "s")


def light(p, c, e, r=5, **k): return dict(p=quat(p), c=list(c), e=e, r=r, **k)
