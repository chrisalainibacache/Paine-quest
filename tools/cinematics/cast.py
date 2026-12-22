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
    for f, (n, a, b, c) in FINGERS.items(): MIXAMO.update({g + f + a: "%s Finger%s" % (r, n), g + f + b: "%s Finger%s1" % (r, n), g + f + c: "%s Finger%s2" % (r, n)})
ALIGN = []
for g, r in SIDES:
    ALIGN += [(g + "UpperArm", g + "LowerArm", "Bip01 %s UpperArm" % r, "Bip01 %s Forearm" % r), (g + "LowerArm", g + "Hand", "Bip01 %s Forearm" % r, "Bip01 %s Hand" % r),
              (g + "Hand", g + "MiddleProximal", "Bip01 %s Hand" % r, "Bip01 %s Finger2" % r),
              (g + "UpperLeg", g + "LowerLeg", "Bip01 %s Thigh" % r, "Bip01 %s Calf" % r), (g + "LowerLeg", g + "Foot", "Bip01 %s Calf" % r, "Bip01 %s Foot" % r)]
    for f, (n, a, b, c) in FINGERS.items():
        ALIGN += [(g + f + a, g + f + b, "Bip01 %s Finger%s" % (r, n), "Bip01 %s Finger%s1" % (r, n)), (g + f + b, g + f + c, "Bip01 %s Finger%s1" % (r, n), "Bip01 %s Finger%s2" % (r, n)),
                  (g + f + c, "mixamorig_%sHand%s4" % (g, {"Little": "Pinky"}.get(f, f)), "Bip01 %s Finger%s1" % (r, n), "Bip01 %s Finger%s2" % (r, n))]

SALINAS = Body(DATA + "/sk_salinas.json", DATA + "/rest_m.npz", {n: n for n in np.load(DATA + "/rest_m.npz")["names"]})
ISABELLA = Body(DATA + "/sk_cony.json", DATA + "/rest_f.npz", {k: "Bip01 " + v for k, v in MIXAMO.items()}, ALIGN)
_clips = {}


def clip(name):
    if name not in _clips: _clips[name] = Clip(DATA + "/clips", name)
    return _clips[name]


class Actor:
    """Nombres de huesos por función, para escribir la escena sin pensar en qué esqueleto es."""
    def __init__(self, body, rocketbox):
        self.b = body; B = (lambda a, c: body.i(a)) if rocketbox else (lambda a, c: body.i(c))
        self.spine = B("Bip01 Spine2", "UpperChest"); self.neck = B("Bip01 Neck", "Neck"); self.head = B("Bip01 Head", "Head")
        self.eyes = [B("Bip01 LEye", "LeftEye"), B("Bip01 REye", "RightEye")]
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
    return pose


def plant_feet(who, pose, base):
    """los pies se quedan donde los pone la captura de base (`base`), aunque encima se mezclen otras."""
    for s in "LR":
        up, lo, foot = who.leg[s]; spot = np.median(base.P[:, foot], 0); spot[1] = who.b.P0[foot][1]
        q = base.G[:, foot]; q = np.where((q * q[:1]).sum(-1, keepdims=True) < 0, -q, q); q = qn(np.median(q, 0))
        fwd = pose.forward(who.leg[s][1]); pose.reach(up, lo, foot, spot, fwd, 1.0); pose.orient(foot, q, 1.0)


def face(pose, t, lines=(), blinks=(), brow=0.0, worry=0.0, jaw=0.0, lids=0.0, seed=1):
    """Cara del teniente: boca según el texto, pestañeo, cejas. brow: baja (−) o sube (+); worry: sube solo el centro; lids: párpados caídos 0..1."""
    b = pose.b; F = len(t); one = np.ones(F); I = lambda n: b.i("Bip01 " + n); op, wide, closed = mouth(t, lines)
    op = op * (1 - closed); drop = np.radians(13.5) * np.maximum(op * 0.8, jaw * one)
    pose.local(I("MJaw"), (1, 0, 0), drop)
    def mv(name, x=0.0, y=0.0, z=0.0):   # metros en el eje de la cabeza (x: hacia su izquierda, y arriba, z adelante) -> eje del hueso padre
        i = I(name); v = np.stack([x * one, y * one, z * one], -1); p = b.par[i]
        pose.O[:, i] += qr(np.broadcast_to(qc(b.R[p]), (F, 4)), v)
    for s, sx in (("L", 1.0), ("R", -1.0)):
        mv(s + "MouthCorner", x=sx * wide * 0.0035 * (0.3 + op), y=-0.004 * op - 0.0015 * worry, z=-0.002 * np.abs(wide))
        mv(s + "InnerEyebrow", y=0.006 * brow + 0.007 * worry); mv(s + "OuterEyebrow", y=0.005 * brow - 0.002 * worry)
        mv(s + "Upperlip", y=0.0015 * op)
    mv("MMiddleEyebrow", y=0.006 * brow + 0.005 * worry); mv("MUpperLip", y=0.0015 * op, z=-0.002 * closed); mv("MBottomLip", y=0.002 * closed)
    shut = np.clip(lids * one, -0.3, 1)
    rng = np.random.RandomState(seed); times = list(blinks)
    if blinks == ():
        x = 0.8 + rng.rand()
        while x < t[-1]: times.append(x); x += 1.8 + rng.rand() * 2.6
    for x in times: shut = np.maximum(shut, np.exp(-((t - x) / 0.055) ** 2))
    for s in "LR": mv(s + "EyeBlinkTop", y=-0.0125 * shut, z=0.001 * shut); mv(s + "EyeBlinkBottom", y=0.0015 * shut)
    return shut
