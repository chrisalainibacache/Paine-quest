"""Un trozo de captura de la CMU (mocap.cs.cmu.edu, uso libre; en BVH) -> clip .npz igual a los de Rocketbox, para usarlo con act().
Uso: python3 tools/cinematics/cmu_clip.py 69_75.bvh nombre desde hasta (cuadros a 30 por segundo) [m|f]. Queda mirando a +Z al terminar el trozo."""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cast import *
MAPA = {"Pelvis": "Hips", "Spine": "LowerBack", "Spine1": "Spine", "Spine2": "Spine1", "Neck": "Neck1", "Head": "Head"}
for a, b in (("L", "Left"), ("R", "Right")): MAPA.update({a + " Thigh": b + "UpLeg", a + " Calf": b + "Leg", a + " Foot": b + "Foot", a + " Toe0": b + "ToeBase", a + " Clavicle": b + "Shoulder", a + " UpperArm": b + "Arm", a + " Forearm": b + "ForeArm", a + " Hand": b + "Hand"})
SIGUE = {"Thigh": "Calf", "Calf": "Foot", "UpperArm": "Forearm", "Forearm": "Hand"}


def bvh(path):
    L = open(path).read().split("\n"); names, par, off, ch, pila, i, cur = [], [], [], [], [], 0, -1
    while not L[i].startswith("MOTION"):
        w = L[i].split(); i += 1
        if not w: continue
        if w[0] in ("ROOT", "JOINT"): names.append(w[1]); par.append(pila[-1] if pila else -1); cur = len(names) - 1; off.append(None); ch.append(None)
        elif w[0] == "End": cur = -1
        elif w[0] == "{": pila.append(cur)
        elif w[0] == "}": pila.pop()
        elif w[0] == "OFFSET" and cur >= 0: off[cur] = [float(x) for x in w[1:4]]
        elif w[0] == "CHANNELS": ch[cur] = w[2:]
    n = int(L[i + 1].split()[1]); dt = float(L[i + 2].split()[2]); D = np.array([[float(x) for x in l.split()] for l in L[i + 4:i + 3 + n]])[::max(1, round(1 / dt / FPS))]   # el primer cuadro es la T
    F = len(D); G = np.zeros((F, len(names), 4)); P = np.zeros((F, len(names), 3)); O = np.array(off, float); c = 0
    for j in range(len(names)):
        q = np.broadcast_to([1., 0, 0, 0], (F, 4)); T = np.broadcast_to(O[j], (F, 3)).copy()
        for h in ch[j]:
            a = "XYZ".index(h[0]); x = D[:, c]; c += 1
            if h.endswith("position"): T[:, a] = x
            else: q = qm(q, qaxis(tuple(np.eye(3)[a]), np.radians(x)))
        p = par[j]; G[:, j] = q if p < 0 else qm(G[:, p], q); P[:, j] = T if p < 0 else P[:, p] + qr(G[:, p], T)
    return names, O, G, P


def convierte(path, a, b, sexo="f", frente=None):
    n, O, G, P = bvh(path); r = np.load("%s/rest_%s.npz" % (DATA, sexo)); rn = list(r["names"]); rp = r["pos"]; I = n.index; J = lambda x: rn.index("Bip01 " + x); F = b - a; G, P = G[a:b], P[a:b]
    pierna = sum(np.linalg.norm(O[I(x)]) for x in ("LeftLeg", "LeftFoot")); k = (np.linalg.norm(rp[J("L Calf")] - rp[J("L Thigh")]) + np.linalg.norm(rp[J("L Foot")] - rp[J("L Calf")])) / pierna
    f = qr(G[-1 if frente is None else frente, I("Hips")][None], v(0, 0, 1.)[None])[0]; Y = qaxis((0, 1., 0), np.array([-np.arctan2(f[0], f[2])]))
    q = np.zeros((F, len(rn), 4)); q[..., 0] = 1; hecho = {}
    for m, s in MAPA.items():
        al = np.array([1., 0, 0, 0]); hueso = m.split()[-1]
        if hueso in SIGUE: d = m.split()[0] + " " + SIGUE[hueso]; al = qbetween(rp[J(d)] - rp[J(m)], O[I(MAPA[d])])
        elif hueso in ("Hand",): al = hecho[m[0]]
        if hueso == "Forearm": hecho[m[0]] = al
        q[:, J(m)] = qm(qm(np.broadcast_to(Y, (F, 4)), G[:, I(s)]), np.broadcast_to(al, (F, 4)))
    pares = list(r["parents"])
    for i, x in enumerate(rn):
        if x.replace("Bip01 ", "") not in MAPA and pares[i] >= 0: q[:, i] = q[:, pares[i]]   # dedos y cara siguen a su hueso
    p = np.zeros((F, len(rn), 3)); pel = qr(np.broadcast_to(Y, (F, 4)), P[:, 0]) * k; pie = min(P[:, I("LeftFoot"), 1].min(), P[:, I("RightFoot"), 1].min()) * k
    pel[:, 1] += rp[J("L Foot")][1] - pie; pel[:, [0, 2]] -= pel[-1, [0, 2]]; p[:, 0] = pel
    return q.astype("f4"), p.astype("f4")


if __name__ == "__main__":
    path, nombre, a, b = sys.argv[1:5]; q, p = convierte(path, int(a), int(b), *(sys.argv[5:6])); np.savez("%s/clips/%s.npz" % (DATA, nombre), q=q, p=p); print(nombre, q.shape, "cadera", p[[0, len(p) // 2, -1], 0].round(2).tolist())
