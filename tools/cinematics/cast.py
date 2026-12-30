"""Las personas de las escenas en vivo y cómo se pone de pie cada una (choreo.py)."""
import numpy as np
from choreo import *

DATA = "/home/user/cine"   # clips.npz, esqueletos y reposos (no van al repositorio: se rehacen con rocketbox_extract.py y dump_skeleton.gd)
SIDES = (("Left", "L"), ("Right", "R"))
MIXAMO = {"Hips": "Pelvis", "Spine": "Spine", "Chest": "Spine1", "UpperChest": "Spine2", "Neck": "Neck", "Head": "Head"}
FINGERS = {"Thumb": ("0", "Metacarpal", "Proximal", "Distal"), "Index": ("1", "Proximal", "Intermediate", "Distal"), "Middle": ("2", "Proximal", "Intermediate", "Distal"),
           "Ring": ("3", "Proximal", "Intermediate", "Distal"), "Little": ("4", "Proximal", "Intermediate", "Distal")}
for g, r in SIDES:
    MIXAMO.update({g + "Shoulder": r + " Clavicle", g + "UpperArm": r + " UpperArm", g + "LowerArm": r + " Forearm", g + "Hand": r + " Hand",
                   g + "UpperLeg": r + " Thigh", g + "LowerLeg": r + " Calf", g + "Foot": r + " Foot"})
    for f, (n, a, b, c) in FINGERS.items(): MIXAMO.update({g + f + a: "%s Finger%s" % (r, n), g + f + b: "%s Finger%s1" % (r, n), "Bip01 %s Finger%s2" % (r, n): "%s Finger%s2" % (r, n)})   # la última falange conserva su nombre de origen
ALIGN = []
for g, r in SIDES:
    ALIGN += [(g + "UpperArm", g + "LowerArm", "Bip01 %s UpperArm" % r, "Bip01 %s Forearm" % r), (g + "LowerArm", g + "Hand", "Bip01 %s Forearm" % r, "Bip01 %s Hand" % r),
              (g + "Hand", g + "MiddleProximal", "Bip01 %s Hand" % r, "Bip01 %s Finger2" % r),
              (g + "UpperLeg", g + "LowerLeg", "Bip01 %s Thigh" % r, "Bip01 %s Calf" % r), (g + "LowerLeg", g + "Foot", "Bip01 %s Calf" % r, "Bip01 %s Foot" % r)]
    for f, (n, a, b, c) in FINGERS.items():
        last = "Bip01 %s Finger%s2" % (r, n)   # cada falange parte del giro de la anterior: así solo se dobla, no se tuerce
        ALIGN += [(g + f + a, g + f + b, "Bip01 %s Finger%s" % (r, n), "Bip01 %s Finger%s1" % (r, n), g + "Hand"), (g + f + b, last, "Bip01 %s Finger%s1" % (r, n), last, g + f + a),
                  (last, None, "Bip01 %s Finger%s1" % (r, n), last, g + f + b)]

SALINAS = Body(DATA + "/sk_salinas.json", DATA + "/rest_m.npz", {n: n for n in np.load(DATA + "/rest_m.npz")["names"]})
ISABELLA = Body(DATA + "/sk_isabella.json", DATA + "/rest_f.npz", {k: "Bip01 " + v for k, v in MIXAMO.items()}, ALIGN)
_clips = {}


def clip(name):
    if name not in _clips: _clips[name] = Clip(DATA + "/clips", name)
    return _clips[name]


class Actor:
    """Nombres de huesos por función, para escribir la escena sin pensar en qué esqueleto es."""
    def __init__(self, body, rocketbox):
        self.b = body; B = (lambda a, c: body.i(a)) if rocketbox else (lambda a, c: body.i(c))
        self.spine = B("Bip01 Spine2", "UpperChest"); self.neck = B("Bip01 Neck", "Neck"); self.head = B("Bip01 Head", "Head")
        self.eyes = [B("Bip01 LEye", "Bip01 LEye"), B("Bip01 REye", "Bip01 REye")]
        self.arm = {s: [B("Bip01 %s %s" % (s, a), g + c) for a, c in (("UpperArm", "UpperArm"), ("Forearm", "LowerArm"), ("Hand", "Hand"))] for g, s in SIDES}
        self.leg = {s: [B("Bip01 %s %s" % (s, a), g + c) for a, c in (("Thigh", "UpperLeg"), ("Calf", "LowerLeg"), ("Foot", "Foot"))] for g, s in SIDES}
        self.scale = body.P0[0][1] / 0.895 if rocketbox else (body.P0[0][1] - body.P0[self.leg["L"][2]][1]) / 0.83


TENIENTE = Actor(SALINAS, True)
ELLA = Actor(ISABELLA, False)


def act(who, t, layers, at, yaw, plant=True):
    """Pone a `who` en `at` (x, z) mirando a `yaw` grados con la captura de `layers`; los pies quedan clavados donde los puso el clip."""
    D, P = mix_layers(t, [(clip(l[0]),) + tuple(l[1:]) for l in layers], who.b.sn); F = len(t)
    yaw_r = np.radians(np.broadcast_to(np.asarray(yaw, float), (F,))); pel = P[:, 0].copy()
    home = np.median(pel, 0); rel = pel - np.array([home[0], 0, home[2]]); base = 0.919 if who is ELLA else 0.895
    top = who.b.P0[0][1]; rel[:, 1] = top + (rel[:, 1] - base) * who.scale; rel[:, 0] *= who.scale; rel[:, 2] *= who.scale
    xz = np.broadcast_to(np.asarray(at, float), (F, 2)); root = qr(qaxis((0, 1, 0), yaw_r), rel); root[:, 0] += xz[:, 0]; root[:, 2] += xz[:, 1]
    pose = Pose(who.b, t, D, root, yaw_r)
    if plant: plant_feet(who, pose, pose if len(layers) == 1 else act(who, t, layers[:1], at, yaw, False))
    natural(pose, who); return pose


def plant_feet(who, pose, base):
    """los pies se quedan donde los pone la captura de base (`base`), aunque encima se mezclen otras."""
    for s in "LR":
        up, lo, foot = who.leg[s]; spot = np.median(base.P[:, foot], 0); spot[1] = who.b.P0[foot][1]
        q = base.G[:, foot]; q = np.where((q * q[:1]).sum(-1, keepdims=True) < 0, -q, q); q = qn(np.median(q, 0))
        fwd = pose.forward(who.leg[s][1]); pose.reach(up, lo, foot, spot, fwd, 1.0); pose.orient(foot, q, 1.0)


def girar(who, t, layers, at, y0, y1, a, b, pasos=None):
    """Se da vuelta como una persona: pie, pie, y la cadera va entre los dos (nunca el tronco solo). De `y0` a `y1` grados entre los segundos `a` y `b`.
    Devuelve (actuación, rumbo del cuerpo por cuadro)."""
    dy = y1 - y0; N = pasos or max(2, int(np.ceil(abs(dy) / 50.)) + 1); F = len(t); d = (b - a) / (N * .72 + .28); orden = "LR" if dy > 0 else "RL"   # parte el pie del lado hacia el que gira
    rum = {s: np.full(F, float(y0)) for s in "LR"}; alza = {s: np.zeros(F) for s in "LR"}
    for k in range(N):
        s = orden[k % 2]; w = ease(t, a + k * d * .72, a + k * d * .72 + d); meta = y0 + dy * min(1., (k + 1) / (N - 1.)); ant = y0 + dy * min(1., max(0., (k - 1) / (N - 1.))) if k > 1 else y0
        rum[s] += (meta - ant) * w; alza[s] = np.maximum(alza[s], np.sin(np.pi * w) * .045)
    cuerpo = gauss(np.pad((rum["L"] + rum["R"]) / 2, 12, "edge"), 2.2)[12:-12]; base = act(who, t, layers, (0, 0), 0.); p = act(who, t, layers, at, cuerpo, False); apoyo = gauss(np.pad(alza["R"] - alza["L"], 12, "edge"), 2.)[12:-12] / .045
    r = np.radians(cuerpo); p.root = p.root + np.stack([np.cos(r) * apoyo * .022, -.012 * np.abs(apoyo), -np.sin(r) * apoyo * .022], -1); p.fk()
    for s in "LR":
        up, lo, ft = who.leg[s]; Y = qaxis((0, 1., 0), np.radians(rum[s])); g = qr(Y, np.broadcast_to(np.median(base.P[:, ft], 0) * v(1, 0, 1), (F, 3))) + v(at[0], 0, at[1]); g[:, 1] = who.b.P0[ft][1] + alza[s]; q = base.G[:, ft]; q = np.where((q * q[:1]).sum(-1, keepdims=True) < 0, -q, q); q = qn(np.median(q, 0))
        rod = qr(qaxis((0, 1., 0), np.radians(rum[s] * .5 + cuerpo * .5)), np.broadcast_to([0, 0, 1.], (F, 3))); p.reach(up, lo, ft, g, rod, 1.); p.orient(ft, qm(Y, np.broadcast_to(q, (F, 4))), 1.)
    natural(p, who); return p, cuerpo


def andar(who, t, layers, claves, plomo=2.2):
    """Se desplaza y gira pisando de verdad. `claves`: [(x, z, rumbo)] de partida y después [(a, b, x, z, rumbo, pasos, pie que parte)]: entre los segundos
    `a` y `b` llega ahí dando esos pasos, uno tras otro; el cuerpo va entre los dos pies. Devuelve (actuación, cuerpo x z rumbo por cuadro)."""
    F = len(t); va = np.array(claves[0], float); pie = {s: np.tile(va, (F, 1)) for s in "LR"}; alza = {s: np.zeros(F) for s in "LR"}
    for a, b, x, z, y, N, prim in claves[1:]:
        de, a_, d = va, np.array([x, z, y], float), (b - a) / (N * .72 + .28); orden = "LR" if prim == "L" else "RL"
        for k in range(N):
            s = orden[k % 2]; w = ease(t, a + k * d * .72, a + k * d * .72 + d); f1 = min(1., (k + 1) / (N - 1.)); f0 = min(1., max(0., (k - 1) / (N - 1.))) if k > 1 else 0.
            pie[s] = pie[s] + (a_ - de) * (f1 - f0) * w[:, None]; alza[s] = np.maximum(alza[s], np.sin(np.pi * w) * (.035 + .05 * min(1., np.hypot(*(a_ - de)[:2]) / N / .30)))
        va = a_
    G = lambda x: gauss(np.pad(x, 12, "edge"), plomo)[12:-12]; c = (pie["L"] + pie["R"]) / 2; c = np.stack([G(c[:, i]) for i in range(3)], -1); base = act(who, t, layers, (0, 0), 0.); p = act(who, t, layers, c[:, :2], c[:, 2], False); apoyo = G(alza["R"] - alza["L"]) / .06
    r = np.radians(c[:, 2]); p.root = p.root + np.stack([np.cos(r) * apoyo * .022, -.014 * np.abs(apoyo), -np.sin(r) * apoyo * .022], -1); p.fk()
    for s in "LR":
        up, lo, ft = who.leg[s]; Y = qaxis((0, 1., 0), np.radians(pie[s][:, 2])); g = qr(Y, np.broadcast_to(np.median(base.P[:, ft], 0) * v(1, 0, 1), (F, 3))) + np.stack([pie[s][:, 0], 0 * t, pie[s][:, 1]], -1); g[:, 1] = who.b.P0[ft][1] + alza[s]; q = base.G[:, ft]; q = np.where((q * q[:1]).sum(-1, keepdims=True) < 0, -q, q); q = qn(np.median(q, 0))
        rod = qr(qaxis((0, 1., 0), np.radians(pie[s][:, 2] * .5 + c[:, 2] * .5)), np.broadcast_to([0, 0, 1.], (F, 3))); p.reach(up, lo, ft, g, rod, 1.); p.orient(ft, qm(Y, np.broadcast_to(q, (F, 4))), 1.)
    natural(p, who); return p, c


def face(pose, t, lines=(), blinks=(), brow=0.0, worry=0.0, jaw=0.0, lids=0.0, seed=1, pain=0.0, amp=1.0):
    """Cara del teniente: boca según el texto, pestañeo, cejas. brow: baja (−) o sube (+); worry: sube solo el centro; lids: párpados caídos 0..1;
    pain: ceño junto, ojos apretados y labios estirados sobre los dientes."""
    b = pose.b; F = len(t); one = np.ones(F); I = lambda n: b.i("Bip01 " + n); op, wide, closed = mouth(t, lines)
    op = op * (1 - closed) * amp; pain = pain * one; jaw = np.maximum(jaw * one, .10 * pain); drop = np.radians(13.5) * np.maximum(op * 0.8, jaw * one)
    pose.local(I("MJaw"), (1, 0, 0), drop)
    def mv(name, x=0.0, y=0.0, z=0.0):   # metros en el eje de la cabeza (x: hacia su izquierda, y arriba, z adelante) -> eje del hueso padre
        i = I(name); v = np.stack([x * one, y * one, z * one], -1); p = b.par[i]
        pose.O[:, i] += qr(np.broadcast_to(qc(b.R[p]), (F, 4)), v)
    for s, sx in (("L", 1.0), ("R", -1.0)):
        mv(s + "MouthCorner", x=sx * (wide * 0.0035 * (0.3 + op) + 0.0055 * pain), y=-0.004 * op - 0.0015 * worry - 0.002 * pain, z=-0.002 * np.abs(wide))
        mv(s + "InnerEyebrow", x=-sx * 0.003 * pain, y=0.006 * brow + 0.007 * worry - 0.006 * pain); mv(s + "OuterEyebrow", y=0.005 * brow - 0.002 * worry - 0.001 * pain)
        mv(s + "Upperlip", y=0.0015 * op + 0.0035 * pain)
    mv("MMiddleEyebrow", y=0.006 * brow + 0.005 * worry - 0.005 * pain); mv("MUpperLip", y=0.0015 * op + 0.003 * pain, z=-0.002 * closed); mv("MBottomLip", y=0.002 * closed)
    shut = np.clip(np.maximum(lids * one, .55 * pain), -0.3, 1)
    rng = np.random.RandomState(seed); times = list(blinks)
    if blinks == ():
        x = 0.8 + rng.rand()
        while x < t[-1]: times.append(x); x += 1.8 + rng.rand() * 2.6
    for x in times: shut = np.maximum(shut, np.exp(-((t - x) / 0.055) ** 2))
    for s in "LR": mv(s + "EyeBlinkTop", y=-0.0125 * shut, z=0.001 * shut); mv(s + "EyeBlinkBottom", y=0.0015 * shut)
    return shut


def on_leg(p, who, side, w=1.0, dx=.038):
    """carga el peso en una pierna: la cadera se corre hacia ese lado y se ladea, los pies no se mueven y la otra rodilla se suelta."""
    F = len(p.t); w = np.broadcast_to(np.asarray(w, float), (F,)); m = 1 if side == "L" else -1; feet = {s: (p.P[:, who.leg[s][2]].copy(), p.G[:, who.leg[s][2]].copy()) for s in "LR"}
    f = qr(p.yawq, np.broadcast_to([0, 0, 1.], (F, 3))); l = np.cross(np.broadcast_to([0, 1., 0], (F, 3)), f); p.root = p.root + (l * m * dx + np.array([0, -.010, 0])) * w[:, None]; p.fk()
    p.turn(0, qaxis_v(f, -m * .060 * w)); p.turn(who.spine, qaxis_v(f, m * .075 * w))
    for s in "LR":
        a = who.leg[s]; loose = f * (1.6 if s != side else 1.0) + l * (.25 if s == "L" else -.25); p.reach(a[0], a[1], a[2], feet[s][0], loose, 1.0); p.orient(a[2], feet[s][1], 1.0)
    return p


def on_strap(p, who, side, w=1.0):
    """la mano cerrada en la correa de la mochila, a la altura del pecho."""
    F = len(p.t); f = qr(p.yawq, np.broadcast_to([0, 0, 1.], (F, 3))); m = 1 if side == "L" else -1; l = np.cross(np.broadcast_to([0, 1., 0], (F, 3)), f) * m; up = np.array([0, 1., 0]); a = who.arm[side]
    p.reach(a[0], a[1], a[2], p.P[:, a[0]] + f * .150 - l * .040 - up * .135, l * .5 - up, w); palm(p, who, side, up * .92 - l * .38, -f, w); curl(p, who, side, 62, 20, w); thumb(p, who, side, (16, -6, 20, 20, 26), w); return p


def her_face_salinas(t, lines=(), blinks=(), fear=0.0, shut=0.0, cry=0.0, gasp=0.0):
    """La cara que Christopher ya aprobó en «La lista» y «El tope»; las demás escenas usan her_face. Cara de Isabella con las formas de su modelo (0..1 por cuadro). fear: ojos abiertos, cejas arriba, boca tensa; shut: ojos apretados;
    cry: comisuras abajo; gasp: mandíbula abierta. Devuelve {forma: curva} para Pose.save(shapes=...)."""
    one = np.ones(len(t)); fear, shut, cry, gasp = fear * one, shut * one, cry * one, gasp * one; op, wide, closed = mouth(t, lines); op = op * (1 - closed)
    talk = np.clip(op * 1.6, 0, 1); blink = shut.copy()
    for x in blinks: blink = np.maximum(blink, np.exp(-((t - x) / 0.055) ** 2))
    s = {"AK_25_JawOpen": np.maximum(0.24 * op, 0.36 * gasp), "AK_03_BrowInnerUp": np.maximum(fear, 0.9 * cry), "AK_32_MouthFunnel": 0.5 * np.clip(-wide, 0, 1) * op, "AK_27_MouthClose": 0.0 * one}
    pair = {"AK_%s_EyeWide": (21, fear * (1 - blink)), "AK_%s_EyeBlink": (9, blink), "AK_%s_EyeSquint": (19, np.maximum(0.8 * shut, 0.4 * cry)), "AK_%s_MouthStretch": (46, np.maximum(0.55 * fear, 0.35 * np.clip(wide, 0, 1) * op)),
            "AK_%s_MouthLowerDown": (34, np.maximum(0.35 * talk, 0.42 * gasp)), "AK_%s_MouthUpperUp": (48, np.maximum(0.28 * talk, 0.32 * gasp)), "AK_%s_BrowDown": (1, 0.30 * fear), "AK_%s_NoseSneer": (50, 0.22 * fear), "AK_%s_MouthFrown": (30, np.maximum(0.8 * cry, 0.25 * fear)), "AK_%s_MouthPress": (36, 0.6 * closed)}
    for name, (n, v) in pair.items(): s[name % ("%02d" % n) + "Left"] = v; s[name % ("%02d" % (n + 1)) + "Right"] = v
    return s


def her_face(t, lines=(), blinks=(), fear=0.0, shut=0.0, cry=0.0, gasp=0.0, doubt=0.0, lie=0.0, firm=0.0):
    """Cara de Isabella con las formas de su modelo (0..1 por cuadro). fear: ojos abiertos, cejas arriba, boca tensa; shut: ojos apretados;
    cry: comisuras abajo; gasp: mandíbula abierta; doubt: una ceja arriba y la boca hacia un lado; lie: calma fingida, labios metidos y media sonrisa que no llega
    a los ojos; firm: ceño y boca apretada. Cada estado mueve músculos distintos: así no terminan todos en la misma cara triste. Devuelve {forma: curva} para Pose.save(shapes=...)."""
    one = np.ones(len(t)); fear, shut, cry, gasp = fear * one, shut * one, cry * one, gasp * one; doubt, lie, firm = doubt * one, lie * one, firm * one; op, wide, closed = mouth(t, lines); op = op * (1 - closed)
    talk = np.clip(op * 1.6, 0, 1); blink = shut.copy()
    for x in blinks: blink = np.maximum(blink, np.exp(-((t - x) / 0.055) ** 2))
    top = np.maximum.reduce; q = 1 - 0.75 * np.clip(op * 2, 0, 1)   # al hablar, la boca manda sobre el gesto
    s = {"AK_25_JawOpen": top([0.24 * op, 0.36 * gasp, 0.07 * fear]), "AK_03_BrowInnerUp": top([0.75 * fear, 0.95 * cry, 0.25 * lie]), "AK_32_MouthFunnel": 0.5 * np.clip(-wide, 0, 1) * op, "AK_27_MouthClose": 0.0 * one,
         "AK_40_MouthRollLower": 0.65 * lie * q, "AK_41_MouthRollUpper": 0.30 * lie * q, "AK_42_MouthShrugLower": top([0.55 * cry, 0.35 * firm]) * q, "AK_33_MouthLeft": 0.55 * doubt * q,
         "AK_04_BrowOuterUpLeft": top([0.55 * fear, 0.10 * doubt, 0.35 * lie]), "AK_05_BrowOuterUpRight": top([0.55 * fear, 1.0 * doubt, 0.35 * lie])}
    pair = {"AK_%s_EyeWide": (21, fear * (1 - blink)), "AK_%s_EyeBlink": (9, np.maximum(blink, 0.22 * cry)), "AK_%s_EyeSquint": (19, top([0.8 * shut, 0.55 * cry, 0.45 * doubt, 0.55 * firm])), "AK_%s_MouthStretch": (46, top([0.75 * fear * q, 0.35 * np.clip(wide, 0, 1) * op])),
            "AK_%s_MouthLowerDown": (34, top([0.35 * talk, 0.42 * gasp, 0.30 * fear * q])), "AK_%s_MouthUpperUp": (48, np.maximum(0.28 * talk, 0.32 * gasp)), "AK_%s_NoseSneer": (50, 0.12 * fear + 0.15 * firm), "AK_%s_MouthFrown": (30, top([0.95 * cry * q, 0.10 * fear])),
            "AK_%s_MouthPress": (36, top([0.6 * closed, 0.55 * doubt * q, 0.5 * lie * q, 0.8 * firm * q])), "AK_%s_MouthDimple": (28, 0.35 * lie * q)}
    s["AK_01_BrowDownLeft"] = top([0.18 * fear, 0.75 * doubt, 0.8 * firm]); s["AK_02_BrowDownRight"] = top([0.18 * fear, 0.8 * firm]); s["AK_44_MouthSmileLeft"] = 0.10 * lie * q; s["AK_45_MouthSmileRight"] = 0.28 * lie * q
    for name, (n, v) in pair.items(): s[name % ("%02d" % n) + "Left"] = v; s[name % ("%02d" % (n + 1)) + "Right"] = v
    return s


def firme(t, blinks=(), w=1.):
    """Isabella decidida: ceño abajo, ojos apenas entornados y la boca apretada con las comisuras hacia abajo (con `firm` solo, parece que sonríe)."""
    s = her_face(t, [], blinks, firm=w); o = np.ones(len(t)) * w
    for n, sd in enumerate(("Left", "Right")): s["AK_%02d_MouthFrown%s" % (30 + n, sd)] = .55 * o; s["AK_%02d_MouthPress%s" % (36 + n, sd)] = .45 * o; s["AK_%02d_NoseSneer%s" % (50 + n, sd)] = .30 * o; s["AK_%02d_BrowDown%s" % (1 + n, sd)] = 1. * o
    return s
def caras(a, b, w):
    """de una cara a otra, por cuadro."""
    return {k: a.get(k, 0 * w) * (1 - w) + b.get(k, 0 * w) * w for k in set(a) | set(b)}


def v(*x): return np.array(x, float)
def unit(a): a = np.asarray(a, float); return a / np.linalg.norm(a, axis=-1, keepdims=True)
def bone(who, side, finger, joint):
    g = "Left" if side == "L" else "Right"; num = FINGERS[finger][0]; k = FINGERS[finger].index(joint) - 1; n = [g + finger + joint, f"Bip01 {side} Finger{num}" + ("" if k == 0 else str(k))]
    return [i for i, x in enumerate(who.b.names) if x in n][0]
def blend_chain(p, h, ids, goals, w):
    """lleva las falanges `ids` a `goals`, mezclando cada una respecto de la anterior (en el mundo, a medio camino se darían vuelta)."""
    F = len(p.t); w = np.broadcast_to(np.asarray(w, float), (F,)); up = [h] + ids[:-1]; was = [qm(qc(p.G[:, u]), p.G[:, i]) for u, i in zip(up, ids)]; to = [p.G[:, h]] + goals[:-1]
    for u, i, q0, u1, q1 in zip(up, ids, was, to, goals): p.G[:, i] = qm(p.G[:, u], qmix(q0, qm(qc(u1), q1), w))
    p.fk()
LIMITS = {"finger": ((-18, 88), (0, 105), (-3, 68)), "thumb": ((-4, 55), (-8, 68))}   # hasta dónde dobla de verdad cada articulación
def natural(p, who):
    """la captura a veces cierra de más el puño o abre de más la mano: cada articulación queda dentro de lo que puede una mano."""
    for side in "LR":
        for name in FINGERS:
            for k, (lo, hi) in enumerate(LIMITS["thumb" if name == "Thumb" else "finger"]):
                g = bends_of(who, p.P, p.G, side, (name,))[side + name][k]; g = np.where(g < -100, g + 360, g); fix = np.clip(g, lo, hi) - g
                if np.abs(fix).max() < .01: continue
                ids = [bone(who, side, name, j) for j in FINGERS[name][1:]]; i = ids[k + (name == "Thumb")]; p.turn(i, qaxis_v(qr(p.G[:, ids[2]], np.broadcast_to([0, 0, 1.], p.P[:, 0].shape)), np.radians(fix)))
SPREAD = {"Index": 3., "Middle": 0., "Ring": -2.5, "Little": -6.}
def finger(p, who, side, name, bends, spread=None, w=1.0):
    """pone un dedo entero: `bends` son los grados que dobla cada articulación hacia la palma (0 = derecho), sin importar cómo venía de la captura.
    `spread`: apertura hacia el pulgar; `w` mezcla con la captura."""
    b = who.b; F = len(p.t); one = np.ones(F); h = who.arm[side][2]; ids = [bone(who, side, name, j) for j in FINGERS[name][1:]]; pts = [b.P0[i] for i in ids]
    H = qm(p.G[:, h], np.broadcast_to(qc(b.R[h]), (F, 4))); rest = [unit(pts[1] - pts[0]), unit(pts[2] - pts[1]), None]; rest[2] = unit(qr(b.R[ids[2]], v(1, 0, 0)))
    a = qr(b.R[ids[2]], v(0, 0, 1.))   # el eje Z de la última falange: hacia donde dobla el dedo (biped)
    if name == "Thumb": d = rest[0]
    else:
        mid = unit(b.P0[bone(who, side, "Middle", "Proximal")] - b.P0[h]); lat = unit(b.P0[bone(who, side, "Index", "Proximal")] - b.P0[bone(who, side, "Little", "Proximal")]); lat = unit(lat - mid * (lat @ mid))
        s = np.radians(SPREAD[name] if spread is None else spread); d = mid * np.cos(s) + lat * np.sin(s)
    a = unit(a - d * (a @ d)); qs = []; tot = 0 * one
    for i, r, g in zip(ids, rest, bends): tot = tot + np.radians(g) * one; qs.append(qm(qm(H, qaxis_v(np.broadcast_to(a, (F, 3)), tot)), np.broadcast_to(qm(qbetween(r, d), b.R[i]), (F, 4))))
    blend_chain(p, h, ids, qs, w)
def curl(p, who, side, g, thumb=None, w=1.0, spread=1.0):
    """cierra la mano g grados por articulación (la punta dobla menos, como en una mano real)."""
    for f, k in zip(("Index", "Middle", "Ring", "Little"), (.92, 1., 1.04, 1.06)): finger(p, who, side, f, (g * k, g * 1.12 * k, g * .72 * k), SPREAD[f] * spread, w)
    th = g * .5 if thumb is None else thumb; finger(p, who, side, "Thumb", (th * .5, th * .8, th), None, w)
def bends_of(who, P, G, sides="LR", names=tuple(FINGERS)):
    """{mano+dedo: [nudillo, media, punta]} en grados por cuadro, + hacia la palma; el pulgar da [base, punta]."""
    b = who.b; out = {}
    for side in sides:
        h = who.arm[side][2]
        for name in names:
            ids = [bone(who, side, name, j) for j in FINGERS[name][1:]]; Z = qr(G[:, ids[2]], np.broadcast_to([0, 0, 1.], P[:, 0].shape)); d = [unit(P[:, ids[1]] - P[:, ids[0]]), unit(P[:, ids[2]] - P[:, ids[1]])]
            d.append(qr(G[:, ids[2]], np.broadcast_to([1., 0, 0], P[:, 0].shape)))
            if name != "Thumb": d.insert(0, unit(P[:, bone(who, side, "Middle", "Proximal")] - P[:, h]))
            def ang(x, y): ax = unit(Z - y * (Z * y).sum(-1, keepdims=True)); return np.degrees(np.arctan2((np.cross(x, y) * ax).sum(-1), (x * y).sum(-1)))
            out[side + name] = [ang(d[k], d[k + 1]) for k in range(len(d) - 1)]
    return out
def thumb(p, who, side, q, w=1.0):
    """pulgar por ángulos: (cierra, abre, rueda) en la base y lo que doblan sus dos articulaciones; cada uno puede cambiar por cuadro."""
    b = who.b; F = len(p.t); h = who.arm[side][2]; ids = [bone(who, side, "Thumb", j) for j in FINGERS["Thumb"][1:]]; pts = [b.P0[i] for i in ids]; m = 1 if side == "R" else -1; q = np.broadcast_to(np.asarray(q, float), (F, 5))
    H = qm(p.G[:, h], np.broadcast_to(qc(b.R[h]), (F, 4))); d = unit(pts[1] - pts[0]); a = qr(b.R[ids[2]], v(0, 0, 1.)); a = unit(a - d * (a @ d)); o = np.cross(a, d)
    R_ = lambda ax, g: qaxis_v(np.broadcast_to(ax, (F, 3)), np.radians(g)); Q = qm(qm(qm(H, R_(d, q[:, 2] * m)), R_(o, q[:, 1] * m)), R_(a, q[:, 0])); rest = [d, unit(pts[2] - pts[1]), unit(qr(b.R[ids[2]], v(1., 0, 0)))]
    blend_chain(p, h, ids, [qm(qm(Q, R_(a, tot)), np.broadcast_to(qm(qbetween(r, d), b.R[i]), (F, 4))) for i, r, tot in zip(ids, rest, (0 * q[:, 3], q[:, 3], q[:, 3] + q[:, 4]))], w)


def palm(p, who, side, fingers, normal, w=1.0):
    """orienta la mano: hacia dónde apuntan los dedos y hacia dónde mira la palma."""
    F = len(p.t); h = who.arm[side][2]; b = who.b; x0 = unit(b.P0[bone(who, side, "Middle", "Proximal")] - b.P0[h]); l = b.P0[bone(who, side, "Index", "Proximal")] - b.P0[bone(who, side, "Little", "Proximal")]
    n0 = unit(np.cross(x0, l) * (1 if side == "L" else -1)); F0 = frame(x0[None], n0[None])[0]; F1 = frame(unit(np.broadcast_to(np.asarray(fingers, float), (F, 3))), np.broadcast_to(np.asarray(normal, float), (F, 3)))
    p.orient(h, qm(qm(F1, np.broadcast_to(qc(F0), (F, 4))), np.broadcast_to(b.R[h], (F, 4))), w)


def cover_mouth(e, w, side="R", low=0.0, who=None):
    """Se tapa la boca: los dedos juntos cruzan los labios y siguen la curva de la mejilla (w: 0 = como iba, 1 = tapada)."""
    who = who or ELLA; up, lo, hand = who.arm[side]; F = len(e.t); m = 1.0 if side == "R" else -1.0; fwd = e.forward(who.head); left = unit(np.cross(np.broadcast_to([0, 1.0, 0], fwd.shape), fwd)); top = np.cross(fwd, left)
    lips = e.P[:, e.b.i("Bip01 MUpperLip")]; along = unit(left * m * 0.86 + top * 0.48 - fwd * 0.24); mouth_at = lips + fwd * (0.012 + 0.018 * (low > 0)) - top * (0.010 + low) - left * m * 0.004
    e.reach(up, lo, hand, mouth_at - along * 0.098, np.broadcast_to([0.35, -0.9, 0.35 * m], (F, 3)), w)
    x = unit(e.b.P0[bone(who, side, "Middle", "Proximal")] - e.b.P0[hand]); l = e.b.P0[bone(who, side, "Index", "Proximal")] - e.b.P0[bone(who, side, "Little", "Proximal")]; back = np.cross(l, x) * (-1 if side == "R" else 1)   # dorso de la mano
    if back @ np.cross(x, qr(e.b.R[bone(who, side, "Index", "Distal")], v(0, 0, 1.))) < 0: back = -back
    q = qm(qm(frame(along, fwd + left * m * 0.28), np.broadcast_to(qc(frame(x[None], unit(back)[None])[0]), (F, 4))), np.broadcast_to(e.b.R[hand], (F, 4))); e.orient(hand, q, w)
    for f, a in zip(("Index", "Middle", "Ring", "Little"), ((8, 22, 14), (9, 24, 15), (10, 25, 15), (10, 26, 15))): finger(e, who, side, f, a, SPREAD[f] * 0.1, w)
    thumb(e, who, side, (4, -6, 0, 10, 16), w)
