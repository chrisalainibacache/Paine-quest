"""Skull en el tren descarrilado: la primera vez que se le ve entero. Isabella recoge un fierro para abrir la puerta del vagón, oye otro
fierro arriba, sobre el coche volcado, y él le cae al frente: se agacha con el golpe, se endereza de a poco y ruge. No la salva la escena: termina con ella mirando la puerta y el control vuelve al jugador
(Isabella en (-3,4; 1,35) mirando al oeste, Skull en (4,8; 0,75) de pie).
Uso: python3 tools/cinematics/escenas/skull_tren.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
from PIL import Image

ISA = "res://assets/characters/isabella/isabella.glb"; IS = (-3.4, 1.35); SK = (4.8, .75); PUERTA = v(-10.1, 1.45, 2.4); N, M = 44, 32   # chispas y tramos de la raya
E = Reel("skull_tren", 22.3, {"isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)},
         dict(Fierro=dict(piezas=[dict(cil=[.0155, .0155, .70], col=[.42, .37, .33], rug=.38, met=.55), dict(cil=[.0155, .011, .12], p=[0, .385, .032], rot=[38, 0, 0], col=[.52, .48, .44], rug=.32, met=.6), dict(cil=[.011, .0155, .07], p=[0, -.372, 0], col=[.52, .48, .44], rug=.32, met=.6)]),
              Manilla=dict(piezas=[dict(cil=[.012, .012, .20], rot=[0, 0, 90], col=[.55, .56, .58], met=.7, rug=.4), dict(caja=[.05, .12, .02], p=[.09, 0, .025], col=[.30, .31, .33], met=.6, rug=.5)], p=[-10.02, 1.98, 2.555]),
              **{"Chispa%d" % i: dict(cuadro=[.05 + .11 * ((i * 7) % 11) / 10, .0075 + .004 * (i % 3)], png="chispa.png", col=[1.] * 3, plano=True, suma=True, sombra=False, orden=3) for i in range(N)},
              **{"Raya%d" % i: dict(cuadro=[.115, .021], png="raya.png", alfa=True, col=[1., 1., 1.], rug=.35, met=.2, sombra=False, orden=1) for i in range(M)},
              Polvo=dict(polvo=True, radio=1.45, p=[SK[0], .05, SK[1]]), Estela=dict(cuadro=[.42, .034], png="chispa.png", plano=True, suma=True, sombra=False, orden=2), Fogon=dict(cuadro=[.30, .30], png="fogon.png", plano=True, suma=True, sombra=False, orden=3)),
         sala="res://levels/tracks/derailed_train.tscn", hide=["Trains/WreckTipped/Wagon/TailLamp1", "Trains/CoachWest/Wagon/TailLamp-1", "Trains/CoachWest/SootUpperS", "Trains/FreightJammed/Wagon/TailLamp-1", "Trains/FreightJammed/Wagon/TailLamp1"], bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"), brazos=True)
y_, x_ = np.mgrid[-1:1:32j, 0:1:256j]; k_ = np.clip(1 - np.abs(y_) / (.12 + .88 * x_), 0, 1) * x_ ** 1.4 * np.clip((1 - x_) / .05, 0, 1)   # la cabeza de la chispa va adelante y la cola se apaga
Image.fromarray((np.dstack([np.clip(k_ * 2.2, 0, 1), np.clip(k_ * 1.9 - .22, 0, .92), np.clip(k_ * 2.4 - 1.05, 0, .75), k_ ** .5]) * 255).astype("u1")).save(E.out + "/chispa.png")
y_, x_ = np.mgrid[-1:1:128j, -1:1:128j]; k_ = np.clip(1 - np.hypot(x_, y_), 0, 1); Image.fromarray((np.dstack([np.clip(k_ ** 2.2 * 1.6, 0, 1), np.clip(k_ ** 3 * 1.5, 0, 1), np.clip(k_ ** 6 * 1.6, 0, 1), np.clip(k_ * 3, 0, 1)]) * 255).astype("u1")).save(E.out + "/fogon.png")
r_ = np.random.RandomState(9); y_, x_ = np.mgrid[-1:1:48j, 0:1:256j]; w_ = np.convolve(np.pad(r_.rand(256), 12, "wrap"), np.ones(25) / 25, "valid"); b_ = np.clip((.30 + 1.1 * (w_ - .5) - np.abs(y_ - .25 * (w_ - .5))) / .10, 0, 1); g_ = .62 + .30 * r_.rand(48)[:, None] + .08 * r_.rand(48, 256); c_ = np.clip((.72 - np.abs(y_)) / .25, 0, 1)   # metal pelado al centro, pintura levantada en los bordes
Image.fromarray((np.dstack([b_ * g_ + (1 - b_) * .10, b_ * g_ * .97 + (1 - b_) * .07, b_ * g_ * .92 + (1 - b_) * .05, np.maximum(b_, c_ * .75)]) * 255).astype("u1")).save(E.out + "/raya.png")
CI = v(IS[0], 1.58, IS[1]); CS = v(SK[0], 2.25, SK[1]); FUE = (1., .46, .18); LUN = (.55, .68, 1.); LAM = (1., .80, .5)
LLEVA = {"Fierro": ("isabella", "R")}; LLEVA_C = {"Fierro": ("cerca", "R")}
W = .6004; CIC = 2.5; PISA = (.04, 1.249)   # su andar lento (clip acechar): metros por segundo, lo que dura el ciclo y cuándo apoya cada pie
RUGE = 2.65   # segundo del clip gritar en que suelta el rugido
CAE, DEPIE = .80, 3.70   # segundos del clip caer: toca el suelo, ya está de pie
LOMO, FILA = 2.98, -2.45   # alto y fila por donde anda sobre el coche volcado


def isa(t, yaw, gaze, clip="f_idle_nervous_01", start=2., at=IS, **k): return look(act(ELLA, t, [(clip, start, .7, None, True)], at, yaw), ELLA, gaze, **k)
def rumbo_a(t, y0, y1, a, b, h0, h1, d=6.):
    """la mirada barre de un rumbo a otro por el lado en que gira el cuerpo, nunca por detrás de la cabeza."""
    w = ease(t, a, b); y = np.radians(y0 + (y1 - y0) * w); return CI + np.stack([np.sin(y) * d, h0 + (h1 - h0) * w, np.cos(y) * d], -1)
def skull(clip, ruta, desde=0., vel=1., giros=None, brasa=None, lazo=True): return dict(clip=clip, ruta=[list(map(float, r)) for r in ruta], desde=desde, vel=vel, lazo=lazo, giros=giros or {}, **(dict(brasa=brasa) if brasa else {}))
def fierro(p, at, eje, palma):
    """el fierro empuñado en la mano derecha: `at` el centro del puño, `eje` hacia dónde va la punta."""
    F = len(p.t); d = unit(many(eje, F)); n = unit(many(palma, F)); n = unit(n - d * (n * d).sum(-1, keepdims=True)); dedos = np.cross(n, d); c = hold(p, ELLA, "R", at, dedos, n, v(0, -1, 0) + .3 * -n, 1., 60, .013); return c + d * .20, pipe(d)
def abajo(p, t, yaw):
    """el brazo suelto al costado, con el fierro hacia adelante y abajo."""
    F = len(t); yaw = np.broadcast_to(np.asarray(yaw, float), (F,)); y = np.radians(yaw); f = np.stack([np.sin(y), 0 * y, np.cos(y)], -1); l = np.stack([np.cos(y), 0 * y, -np.sin(y)], -1); sh = p.P[:, ELLA.arm["R"][0]]
    return fierro(p, sh - UP * .50 - l * .10 + f * .10 + sway(t, .004, 3), f * .80 - UP * .55, l)


# 1. Recogió el fierro y mira la puerta. Atrás, arriba del coche volcado, anda una brasa que ella no ve.
t = E.time(0, 3.2); F = len(t); yaw = -90; f, l = dir_(yaw); b = ease(t, 1.2, 2.0); sube = v(IS[0], 1.20, IS[1]) + f * .33 - l * .08
p = isa(t, yaw, mix(many(sube + f * .1, F), PUERTA, b), start=1.); G = fierro(p, mix(many(sube, F), v(IS[0], 1.14, IS[1]) + f * .29 - l * .10, b) + sway(t, .004, 3), mix(many(l * .72 + UP * .66 + f * .10, F), l * .50 + UP * .80 + f * .22, b), f * .5 + l * .8)
E.shot((-5.55, 1.42, .72), (-2.2, 1.56, 1.22), 44, {"isabella": (p, her_face(t, [], (.9, 2.4), firm=.35))}, {"Fierro": G}, tiene=LLEVA, show=(), room=1.0,
       lights=[light((-4.6, 2.2, .3), LUN, .8, 3.6, solo=True), light((-2.2, 1.8, .2), FUE, .5, 3., solo=True), light((8.3, 4.6, -1.2), FUE, 1.6, 4.5, solo=True)], to_cam=(-5.3, 1.42, .76), bestia=skull("acechar", [[0, 8.4, LOMO, -1.55, -90], [3.2, 8.4 - 3.2 * W, LOMO, -1.55, -90, 1]], brasa=[[0, .5], [2.0, 2.6]]))

# 2. Arriba: el gancho raya la lata del coche y saca chispas.
t = E.time(3.2, 5.6); F = len(t); x0 = 6.45; RO = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "skull_roce.json"))); TT = np.arange(len(RO["p"])) * .1; r = np.random.RandomState(4); O2 = {}   # skull_roce.gd: el brazo sigue una línea del lomo
TRONCO = {"spine_01": [[0, 27, 0, -16]], "spine_02": [[0, 22, 0, -16]], "head": [[0, -34, 0, 20]]}
ROCE = {b_: [[round(k * .1, 2)] + [float(a) for a in g[q:q + 3]] + [1, 1] for k, g in enumerate(RO["g"])] for b_, q in (("upperarm_l", 0), ("lowerarm_l", 3))}
P_ = np.array(RO["p"]); PUN = lambda s: np.stack([np.interp(s, TT, P_[:, i]) if i else np.where(s < 0, P_[0, 0] - s * W, np.interp(s, TT, P_[:, 0])) for i in range(3)], -1); TOPE = 2.905; C2 = v(3.6, 3.24, -.85)
for i in range(N):   # cada chispa sale del roce, cae y se renueva
    vida = .16 + r.rand() * .34; fase = r.rand(); k = np.floor(t / vida + fase); s_ = (t / vida + fase - k) * vida; rr = np.array([np.random.RandomState(int(a) * 31 + i).rand(4) for a in k]); fu = 1.2 + 3.0 * rr[:, 3] ** 2
    vel = np.stack([(.75 * rr[:, 0] + .10) * fu, (.25 + .75 * rr[:, 1]) * fu, (.9 * rr[:, 2] - .35) * fu], -1); c = PUN(t - s_); c[:, 1] = TOPE + .012; c = c + vel * s_[:, None] - UP * (4.9 * s_ ** 2)[:, None]; d = unit(vel - UP * (9.8 * s_)[:, None]); n = unit(C2 - c); n = unit(n - d * (n * d).sum(-1, keepdims=True)); O2["Chispa%d" % i] = (c, frame(d, np.cross(n, d)))
for i in range(M):   # la raya que va quedando: antes de que empiece el plano ya venía rayando
    s0 = -1.05 + i * .117; a, b = PUN(np.array([s0])), PUN(np.array([s0 + .117])); m = ((a + b) / 2)[0]; m[1] = TOPE + .004; d = unit((a - b)[0] * v(1, 0, 1) + v(1e-4, 0, 0)); O2["Raya%d" % i] = (np.where((t > s0 + .06)[:, None], m, v(0, -3, 0)), np.repeat(frame(-d[None], np.cross(UP, -d)[None]), F, 0))
c = PUN(t); q = PUN(t - .05); d = unit((c - q) * v(1, 0, 1) - v(1e-4, 0, 0)); c[:, 1] = TOPE + .008; O2["Estela"] = (c - d * .20, frame(d, np.cross(np.broadcast_to(UP, d.shape), d))); n = unit(C2 - c); O2["Fogon"] = (c + n * .05 + sway(t, .006, 3, 14), frame(unit(np.cross(np.broadcast_to(UP, n.shape), n)), unit(np.cross(n, np.cross(np.broadcast_to(UP, n.shape), n)))))
E.shot((3.75, 3.24, -.85), (6.05, 3.34, -1.90), 44, None, O2, (), 1.0, [light((4.0, 4.6, -.6), LUN, 2.4, 5.), light((6.9, 3.9, -.9), FUE, 2.4, 4.), light((5.9, 3.05, -1.35), (1., .62, .28), 1.2, 1.5, curva=[[k * .05, .5 + 1.6 * r.rand()] for k in range(50)])],
       to_cam=(3.35, 3.24, -.85), to_aim=(5.10, 3.36, -1.90), bestia=skull("acechar", [[0, x0, LOMO, FILA, -90], [2.4, x0 - 2.4 * W, LOMO, FILA, -90, 1]], .5, giros={**TRONCO, **ROCE}))

# 3. Lo oye arriba. Se da vuelta y levanta la vista.
t = E.time(5.6, 7.7); F = len(t); e, y3 = girar(ELLA, t, [("f_idle_nervous_01", 6., .7, None, True)], IS, -90, -185, .75, 1.95); look(e, ELLA, rumbo_a(t, -81, -268, .45, 1.60, -.1, 1.75), max_head=1.15); G = abajo(e, t, y3)
E.shot((-2.30, 1.57, .42), (-3.4, 1.55, 1.34), 35, {"cerca": (e, her_face(t, [], (.3,), fear=.35 + .6 * ease(t, 1.0, 1.9), gasp=.45 * ease(t, 1.35, 1.9)))}, {"Fierro": G}, tiene=LLEVA_C, show=(), room=1.0,
       lights=[light((-3.6, 2.0, .1), LUN, .8, 3.2, solo=True), light((-1.6, 1.7, 1.2), FUE, .9, 3.6, solo=True)], to_fov=31)

# 4. Le cae al frente desde el coche: abre los brazos en el aire y se agacha con el golpe. La cámara se le va encima mientras cae.
t = E.time(7.7, 9.6); F = len(t); y0 = v(5.15, LOMO, -1.60); ty = np.linspace(0, CAE, 11); vy = (.1 - LOMO + 4.9 * CAE ** 2) / CAE   # caída libre de verdad: 2,9 m en 0,8 s
SALTO = [[a_, y0[0] + (SK[0] - y0[0]) * a_ / CAE, LOMO + vy * a_ - 4.9 * a_ ** 2, y0[2] + (SK[1] - y0[2]) * a_ / CAE, -90 + 48 * (1 - a_ / CAE) ** 2, 1] for a_ in ty] + [[9, SK[0], .1, SK[1], -90, 1]]
mira = np.stack([np.interp(t, [r_[0] for r_ in SALTO], [r_[k_] for r_ in SALTO]) for k_ in (1, 2, 3)], -1) + UP * mix(many(v(0, 1.9, 0), F), many(v(0, 1.35, 0), F), ease(t, .7, 1.1))[:, 1:2]
e = isa(t, 90, mira, start=9.); lean(e, ELLA, -7 * ease(t, .72, .95) + 3 * ease(t, 1.1, 1.8)); G = abajo(e, t, 90)
E.shot((-5.85, 2.02, .62), (2.4, 2.45, .30), 46, {"isabella": (e, her_face(t, fear=.9))}, {"Fierro": G}, tiene=LLEVA, show=("Polvo",), room=1.0, polvo={"Polvo": CAE}, lights=[light((6.9, 2.6, .2), FUE, 4.5, 6.), light((2.6, 2.6, 1.5), LUN, 5.0, 6.), light((3.4, 1.0, .1), FUE, 1.4, 4.), light((-2.8, 2.1, .3), FUE, .5, 3., solo=True)],
       to_cam=(-5.05, 1.86, .78), to_aim=(4.35, 1.02, .86), to_fov=25, bestia=skull("caer", SALTO, lazo=False))

# 5. Abajo, entre el polvo: se queda un momento agachado y se endereza de a poco, primero las piernas y al final la cara.
E.time(9.6, 12.1)
E.shot((1.70, .62, 1.62), (4.75, 1.12, .72), 50, None, None, ("Polvo",), 1.0, [light((2.8, 2.9, 1.9), LUN, 2.4, 5.), light((6.7, 2.2, .1), FUE, 3.8, 5.5), light((3.3, .8, -.5), FUE, .8, 4.)], to_cam=(1.45, .74, 1.50), to_aim=(4.75, 1.54, .74), polvo={"Polvo": -.80}, shake=.6,
       bestia=skull("caer", [[0, SK[0], .1, SK[1], -90]], 1.40, lazo=False, brasa=[[0, .8], [2.5, 1.2]]))

# 5b. De frente: abre los brazos despacio, se echa atrás y ruge. No avanza.
E.time(12.1, 16.3); D5 = .55; g5 = RUGE - D5
E.shot((1.30, .92, .99), (4.72, 1.52, .76), 51, None, None, ("Polvo",), 1.0, [light((2.6, 3.1, 1.7), LUN, 2.4, 6.), light((6.8, 2.6, .2), FUE, 3.6, 5.5), light((2.8, .9, -.3), FUE, .9, 4.5)], to_cam=(2.05, 1.05, .93), to_aim=(4.72, 1.72, .76), to_fov=50, shake=.8, polvo={"Polvo": -3.3},
       bestia=skull("gritar", [[0, SK[0], .1, SK[1], -90]], D5, lazo=False, brasa=[[0, 1.2], [g5 - .5, 1.2], [g5 + .1, 2.8], [4.2, 2.2]]))

# 6. Ella: el susto, y los ojos se van a la puerta.
t = E.time(16.3, 18.1); F = len(t); g = ease(t, 1.02, 1.68); lado = v(-4.6, 1.5, 3.4); e = isa(t, 72, mix(many(CS, F), lado, g), eyes_at=mix(many(CS, F), PUERTA, ease(t, 1.0, 1.15)), start=14., max_head=.9); G = abajo(e, t, 72)
E.shot((-2.30, 1.60, 2.02), (-3.4, 1.56, 1.36), 36, {"cerca": (e, her_face(t, [], (1.02,), fear=1. - .35 * g, gasp=.7 * (1 - g), firm=.4 * g))}, {"Fierro": G}, tiene=LLEVA_C, show=(), room=1.0,
       lights=[light((-2.2, 1.9, 1.2), FUE, .9, 3.4, solo=True), light((-4.2, 2.3, .5), LUN, .7, 3.2, solo=True)], to_fov=33)

# 7. La puerta del vagón, al fondo.
E.time(18.1, 19.4)
E.shot((-7.7, 1.56, .10), (-10.15, 1.86, 2.58), 44, None, None, ("Manilla",), 1.0, [light((-9.6, 2.5, 1.3), LAM, 4.0, 3.6)], to_cam=(-8.35, 1.56, .30), to_fov=42, shake=.9)

# 8. Los dos. Él todavía no corre. El control vuelve aquí.
t = E.time(19.4, 22.3); F = len(t); e, y8 = girar(ELLA, t, [("f_idle_nervous_01", 17., .7, None, True)], IS, 72, -90, .25, 1.75); look(e, ELLA, rumbo_a(t, 92, -81, .10, 1.25, .5, -.1), max_head=1.15); G = abajo(e, t, y8)
E.shot((7.7, 1.72, 2.08), (-3.4, 1.22, .55), 31, {"isabella": (e, her_face(t, fear=.8))}, {"Fierro": G}, tiene=LLEVA, show=(), room=.75, lights=[light((-2.6, 2.6, .6), LUN, 6.0, 4.5), light((6.6, 2.9, .2), FUE, 1.1, 3.4, solo=True), light((-9.7, 2.3, 1.5), LAM, 2.2, 3.4)],
       bestia=skull("quieto", [[0, SK[0], .1, SK[1], -90]], 2.6, brasa=[[0, 1.4]]))

# Sonido: el fierro contra el coche se oye antes de que ella se dé vuelta; pisa cuando apoya el pie, y con el rugido se corta el ambiente.
def pisadas(desde, hasta, d, db, x, z=1.):
    for q in PISA:
        for n in range(4):
            k = q + n * CIC - d
            if 0 <= k < hasta - desde: E.cue(desde + k, "heavy_step", db, [x - k * W, 0, z], .78); E.cue(desde + k + .02, "jolt", .10 if db > -7 else .04)
E.cue(.25, "cloth_move", -14, [-3.4, 1.2, 1.3], 1.05); E.cue(2.3, "creature_breath", -16, [7.5, 4.4, -2.], .8); pisadas(0, 3.2, 0., -14, 8.9, -2.)
for q in PISA: E.cue(q + .02, "impact_metal", -18, [8.2, 2.9, -2.], .5); E.cue(q + CIC + .02, "impact_metal", -16, [7., 2.9, -2.], .5) if q + CIC < 3.2 else None
for k in range(4): E.cue(3.25 + k * .58, "impact_metal", -9 + k, [6.4 - k * .35, 2.9, -1.7], .62 + .05 * (k % 2))
E.cue(3.3, "gate_chain", -12, [7.2, 3.9, -2.], .8); pisadas(3.2, 5.6, .5, -8, 6.45, -2.); E.cue(5.65, "impact_metal", -5, [5., 2.9, -1.7], .55)
E.cue(6.95, "breath_low", -10, [-3.4, 1.5, 1.3], 1.25); E.cue(7.70, "impact_metal", -4, [5.7, 2.9, -1.6], .48); E.cue(7.85, "gate_chain", -8, [5.2, 2.5, 0], .8)
s_ = 7.7 + CAE; E.cue(s_, "impact_metal", 1, [4.8, 0, .8], .40); E.cue(s_, "heavy_step", 5, [4.8, 0, .8], .58); E.cue(s_ + .02, "fall", 3, [4.8, 0, .8], .62); E.cue(s_ + .01, "jolt", 1.); E.cue(s_ + .25, "step_gravel", -4, [4.2, 0, 1.4], .7); E.cue(s_ + .55, "step_gravel", -8, [5.3, 0, 1.6], .85)
E.cue(10.1, "creature_breath", -6, [4.6, 1.3, .8], .66); E.cue(11.2, "gate_chain", -11, [4.8, 1., 1.6], .75); E.cue(12.6, "creature_breath", -4, [4.6, 2.2, .8], .62); E.cue(13.4, "hush", 3.4); E.cue(12.1 + g5 - .08, "creature_roar_far", 4, [4.4, 2.2, .8], 1.0); E.cue(12.1 + g5 + .05, "jolt", .9); E.cue(16.4, "breath_low", -8, [-3.4, 1.5, 1.3], 1.3)
E.cue(19.7, "creature_breath", -6, [4.8, 2.2, .8], .8); E.cue(20.8, "gate_chain", -10, [4.8, 1., 1.6], .8); E.cue(21.6, "heavy_step", -3, [4.4, 0, .8], .8)
E.write()
