"""Skull en el tren descarrilado: la primera vez que se le ve entero. Isabella recoge un fierro para abrir la puerta del vagón, oye otro
fierro contra el coche y él sale del incendio. No la salva la escena: termina con ella mirando la puerta y el control vuelve al jugador
(Isabella en (-3,4; 1,35) mirando al oeste, Skull en (4,8; 1,0) de pie).
Uso: python3 tools/cinematics/escenas/skull_tren.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *

ISA = "res://assets/characters/isabella/isabella.glb"; IS = (-3.4, 1.35); SK = (4.8, 1.0); PUERTA = v(-10.1, 1.45, 2.4); N = 18   # chispas
E = Reel("skull_tren", 18.2, {"isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)},
         dict(Fierro=dict(piezas=[dict(cil=[.013, .013, .62], col=[.23, .15, .11], rug=.55, met=.6), dict(cil=[.013, .009, .09], p=[0, .335, .022], rot=[35, 0, 0], col=[.23, .15, .11], rug=.55, met=.6)]),
              Manilla=dict(piezas=[dict(cil=[.012, .012, .20], rot=[0, 0, 90], col=[.55, .56, .58], met=.7, rug=.4), dict(caja=[.05, .12, .02], p=[.09, 0, .025], col=[.30, .31, .33], met=.6, rug=.5)], p=[-10.02, 1.98, 2.555]),
              **{"Chispa%d" % i: dict(cil=[.0022, .0022, .05], col=[1., .62, .22], plano=True, suma=True, sombra=False) for i in range(N)}),
         sala="res://levels/tracks/derailed_train.tscn", hide=["Trains/WreckTipped/Wagon/TailLamp1", "Trains/CoachWest/Wagon/TailLamp-1", "Trains/CoachWest/SootUpperS", "Trains/FreightJammed/Wagon/TailLamp-1", "Trains/FreightJammed/Wagon/TailLamp1"], bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"))
CI = v(IS[0], 1.58, IS[1]); CS = v(SK[0], 2.25, SK[1]); FUE = (1., .46, .18); LUN = (.55, .68, 1.); LAM = (1., .80, .5)
W = .958   # metros por segundo de su caminar


def isa(t, yaw, gaze, clip="f_idle_nervous_01", start=2., at=IS, **k): return look(act(ELLA, t, [(clip, start, .7, None, True)], at, yaw), ELLA, gaze, **k)
def skull(clip, ruta, desde=0., vel=1., giros=None, brasa=None, lazo=True): return dict(clip=clip, ruta=[list(map(float, r)) for r in ruta], desde=desde, vel=vel, lazo=lazo, giros=giros or {}, **(dict(brasa=brasa) if brasa else {}))
def fierro(p, at, eje, palma):
    """el fierro empuñado en la mano derecha: `at` el centro del puño, `eje` hacia dónde va la punta."""
    F = len(p.t); d = unit(many(eje, F)); n = unit(many(palma, F)); n = unit(n - d * (n * d).sum(-1, keepdims=True)); dedos = np.cross(n, d); c = hold(p, ELLA, "R", at, dedos, n, v(0, -1, 0) + .3 * -n, 1., 60, .013); return c + d * .20, pipe(d)
def abajo(p, t, yaw):
    """el brazo suelto al costado, con el fierro hacia adelante y abajo."""
    F = len(t); yaw = np.broadcast_to(np.asarray(yaw, float), (F,)); y = np.radians(yaw); f = np.stack([np.sin(y), 0 * y, np.cos(y)], -1); l = np.stack([np.cos(y), 0 * y, -np.sin(y)], -1); sh = p.P[:, ELLA.arm["R"][0]]
    return fierro(p, sh - UP * .50 - l * .10 + f * .10 + sway(t, .004, 3), f * .80 - UP * .55, l)


# 1. Recogió el fierro y mira la puerta. Atrás, entre los vagones, se enciende una brasa que ella no ve.
t = E.time(0, 3.2); F = len(t); yaw = -90; f, l = dir_(yaw); b = ease(t, 1.2, 2.0); sube = v(IS[0], 1.16, IS[1]) + f * .33 - l * .10
p = isa(t, yaw, mix(many(sube + f * .1, F), PUERTA, b), start=1.); G = fierro(p, mix(many(sube, F), v(IS[0], .98, IS[1]) + f * .22 - l * .20, b) + sway(t, .004, 3), mix(many(l * .55 + UP * .75 + f * .2, F), f * .8 - UP * .3 + l * .1, b), l)
E.shot((-5.55, 1.50, .55), (-2.2, 1.34, 1.32), 42, {"isabella": (p, her_face(t, [], (.9, 2.4), firm=.35))}, {"Fierro": G}, (), 1.0,
       [light((-4.6, 2.2, .3), LUN, .8, 3.6, solo=True), light((-2.2, 1.8, .2), FUE, .5, 3., solo=True)], to_cam=(-5.3, 1.50, .60), bestia=skull("caminar", [[0, 10.3, .1, -2.0, -62], [3.2, 8.35, .1, -.10, -62, 1]], brasa=[[0, .3], [2.2, 2.4]]))

# 2. El gancho raya el costado del coche y saca chispas.
t = E.time(3.2, 4.9); F = len(t); x0 = 7.6; ROCE = {"upperarm_l": [[0, 0, 0, 17]], "lowerarm_l": [[0, 0, 0, 8]]}; r = np.random.RandomState(4); O2 = {}
PUNTA = np.array([[7.496, 7.454, 7.402, 7.333, 7.216, 7.034, 6.857, 6.792, 6.837, 6.880, 6.804, 6.649, 6.492, 6.326, 6.162, 6.042, 5.979, 5.940], [.80, .80, .80, .79, .76, .75, .79, .84, .86, .84, .77, .70, .70, .72, .76, .79, .79, .80]])   # la punta del gancho cada 0,1 s
for i in range(N):
    vida = .22 + r.rand() * .2; fase = r.rand(); k = np.floor(t / vida + fase); s_ = (t / vida + fase - k) * vida; rr = np.array([np.random.RandomState(int(a) * 31 + i).rand(4) for a in k]); vel = np.stack([.6 + 1.6 * rr[:, 0], .9 * rr[:, 1] - .1, -.5 - 1.5 * rr[:, 2]], -1)
    c = np.stack([np.interp(t - s_, np.arange(18) * .1, q) for q in PUNTA] + [2.40 + 0 * t], -1); c = c + vel * s_[:, None] - UP * (4.9 * s_ ** 2)[:, None]; O2["Chispa%d" % i] = (c, pipe(vel - UP * (9.8 * s_)[:, None]))
E.shot((5.5, 1.05, .80), (6.75, 1.08, 2.30), 46, None, O2, (), 1.0, [light((5.6, 2.3, .6), LUN, 1.0, 4.), light((7.6, 1.5, .7), FUE, 2.0, 4.), light((6.5, .85, 2.1), (1., .6, .25), 1.2, 1.6, curva=[[k * .07, .5 + 1.4 * r.rand()] for k in range(26)])],
       to_cam=(4.45, 1.05, .80), to_aim=(5.55, 1.08, 2.30), bestia=skull("caminar", [[0, x0, .1, 1.05, -90], [1.7, x0 - 1.7 * W, .1, 1.05, -90, 1]], .5, giros=ROCE))

# 3. Lo oye. Da vuelta la cara de a poco.
t = E.time(4.9, 7.1); F = len(t); w = ease(t, .7, 1.7); y3 = -90 - 95 * w; e = isa(t, y3, mix(many(PUERTA, F), CS, ease(t, .45, 1.35)), start=6., max_head=1.25); G = abajo(e, t, y3)
E.shot((-2.30, 1.57, .42), (-3.4, 1.55, 1.34), 35, {"cerca": (e, her_face(t, [], (.3,), fear=.35 + .6 * ease(t, 1.0, 1.9), gasp=.45 * ease(t, 1.35, 1.9)))}, {"Fierro": G}, (), 1.0,
       [light((-3.6, 2.0, .1), LUN, .8, 3.2, solo=True), light((-1.6, 1.7, 1.2), FUE, .9, 3.6, solo=True)], to_fov=31)

# 4. Lo que ella ve: sale entero, con el fuego atrás.
t = E.time(7.1, 9.6); F = len(t); e = isa(t, 90, CS, start=9.); G = abajo(e, t, 90)
E.shot((-4.75, 1.60, 1.80), (4.8, 1.38, .93), 27, {"isabella": (e, her_face(t, fear=.8))}, {"Fierro": G}, (), 1.0, [light((7.6, 2.4, .3), FUE, 4.0, 6.), light((3.0, 3.2, 1.8), LUN, 2.6, 6.), light((-2.8, 2.1, .3), FUE, .5, 3., solo=True)], to_fov=24,
       bestia=skull("caminar", [[0, SK[0] + 2.5 * W, .1, SK[1], -90], [2.5, SK[0], .1, SK[1], -90, 1]], .2))

# 5. Levanta la cara y grita.
E.time(9.6, 11.9)
E.shot((2.95, .95, .45), (4.72, 2.02, 1.06), 46, None, None, (), 1.0, [light((3.0, 2.9, 2.0), LUN, 2.0, 5.), light((6.6, 2.6, .2), FUE, 3.6, 5.), light((3.2, 1.3, .1), FUE, .8, 4.)], to_fov=41, shake=.9,
       bestia=skull("quieto", [[0, SK[0], .1, SK[1], -90]], .4, brasa=[[0, 1.], [.7, 1.], [1.1, 2.6]], giros={"spine_03": [[0, 8, 0, 0], [.5, 8, 0, 0], [1.0, -12, 0, 0]], "head": [[0, 14, 0, 0], [.5, 14, 0, 0], [1.0, -16, 0, 0]], "jaw": [[0, -14, 0, 0], [.6, -14, 0, 0], [1.0, 14, 0, 0]]}))

# 6. Ella: el susto, y los ojos se van a la puerta.
t = E.time(11.9, 13.8); F = len(t); g = ease(t, 1.05, 1.45); lado = v(-4.6, 1.5, 3.4); e = isa(t, 72, mix(many(CS, F), lado, g), eyes_at=mix(many(CS, F), PUERTA, ease(t, 1.0, 1.15)), start=14., max_head=.9); G = abajo(e, t, 72)
E.shot((-2.30, 1.60, 2.02), (-3.4, 1.56, 1.36), 36, {"cerca": (e, her_face(t, [], (1.02,), fear=1. - .35 * g, gasp=.7 * (1 - g), firm=.4 * g))}, {"Fierro": G}, (), 1.0,
       [light((-2.2, 1.9, 1.2), FUE, .9, 3.4, solo=True), light((-4.2, 2.3, .5), LUN, .7, 3.2, solo=True)], to_fov=33)

# 7. La puerta del vagón, al fondo.
E.time(13.8, 15.1)
E.shot((-7.7, 1.56, .10), (-10.15, 1.86, 2.58), 44, None, None, ("Manilla",), 1.0, [light((-9.6, 2.5, 1.3), LAM, 4.0, 3.6)], to_cam=(-8.35, 1.56, .30), to_fov=42, shake=.9)

# 8. Los dos. Él todavía no corre. El control vuelve aquí.
t = E.time(15.1, 18.2); F = len(t); w = ease(t, .2, 1.0); y8 = 72 - 162 * w; e = isa(t, y8, mix(many(CS, F), PUERTA, ease(t, 0, .5)), start=17.); G = abajo(e, t, y8)
E.shot((7.7, 1.72, 2.08), (-3.4, 1.22, .55), 31, {"isabella": (e, her_face(t, fear=.8))}, {"Fierro": G}, (), .75, [light((-2.6, 2.6, .6), LUN, 6.0, 4.5), light((6.6, 2.9, .2), FUE, 1.1, 3.4, solo=True), light((-9.7, 2.3, 1.5), LAM, 2.2, 3.4)],
       bestia=skull("quieto", [[0, SK[0], .1, SK[1], -90]], 2.6, brasa=[[0, 1.4]]))

# Sonido: el fierro contra el coche se oye antes de que ella se dé vuelta; con el grito se corta el ambiente.
E.cue(.25, "cloth_move", -14, [-3.4, 1.2, 1.3], 1.05); E.cue(2.3, "creature_breath", -16, [8.5, 1.5, .0], .8)
for k in range(4): E.cue(3.25 + k * .38, "impact_metal", -9 + k, [7.4 - k * .4, .9, 2.4], .62 + .05 * (k % 2))
E.cue(3.3, "gate_chain", -12, [7.2, 1., 1.3], .8); E.cue(4.95, "impact_metal", -4, [5.8, .9, 2.4], .55)
for k in range(5): E.cue(3.4 + k * .78, "heavy_step", -11 + k, [7.6 - k * .4, 0, 1.], .85)
E.cue(6.35, "breath_low", -10, [-3.4, 1.5, 1.3], 1.25)
for k in range(3): E.cue(7.35 + k * .78, "heavy_step", -6 + k, [6.8 - k * .7, 0, 1.], .82)
E.cue(9.5, "hush", 2.6); E.cue(10.25, "creature_roar_far", 3, [4.6, 2.2, 1.], 1.12); E.cue(10.35, "jolt", .7); E.cue(12.0, "breath_low", -8, [-3.4, 1.5, 1.3], 1.3)
E.cue(15.4, "creature_breath", -6, [4.8, 2.2, 1.], .8); E.cue(16.6, "gate_chain", -10, [4.8, 1., 1.6], .8); E.cue(17.5, "heavy_step", -3, [4.4, 0, 1.], .8)
E.write()
