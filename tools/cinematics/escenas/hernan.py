"""Hernán (oficina del jefe, encuentro E2). Busca a su señora; ahora se le ve la cara. Misma marca y bandera del encuentro.
Uso: python3 tools/cinematics/escenas/hernan.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *

ISA = "res://assets/characters/isabella/isabella.glb"; A = HERNAN; IS = (-2.90, 3.0); HE = (-1.40, 1.95); YI, YH = 125, -55
E = Reel("hernan", 25.8, {"hernan": dict(model="res://assets/characters/hernan/hernan.glb"), "isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)},
         dict(Pistola=dict(escena="res://actors/player/pistol.tscn"), Foto=dict(piezas=[dict(cuadro=[.130, .100], png="foto_senora.jpg", rug=.55, doble=False), dict(caja=[.130, .100, .0008], p=[0, 0, -.0008], col=[.80, .77, .69], rug=.9)])),
         sala="res://levels/station/oficina_jefe.tscn", hide=[], brazos=True)
CI = v(IS[0], 1.58, IS[1]); CH = v(HE[0], 1.70, HE[1]); PUERTA = v(4.6, 1.4, .0); R0 = 1.0
q_ = lambda ax, a: qaxis(ax, np.array([a]))
GQ = qm(qm(q_((0, 1., 0), -1.732), q_((1., 0, 0), -1.3828)), q_((0, 0, 1.), .1165)); GP = v(.022, .045, 0)   # dónde va la empuñadura dentro de pistol.tscn


def isa(t, yaw, gaze, clip="f_idle_nervous_01", start=2., at=IS, **k): return look(act(ELLA, t, [(clip, start, .7, None, True)], at, yaw), ELLA, gaze, **k)
def he(t, yaw, gaze, layers=(("m_idle_nervous_01", 1.5, .8, None, True),), at=HE, eyes=None, w=.85, plant=True, **k): return look(act(A, t, list(layers), at, yaw, plant), A, gaze, eyes, w, max_head=1.0, **k)
def pistol(p, O, D, w=1.0):
    """pistola a dos manos: O el centro de la empuñadura, D hacia dónde apunta."""
    F = len(p.t); D = unit(many(D, F)); r = unit(np.cross(D, UP)); u = np.cross(r, D); O = many(O, F)
    ax = unit(u * .955 + D * .295)   # la empuñadura va inclinada
    hold(p, ELLA, "R", O - u * .004, D * .98 - u * .10, -r, r * .7 - u * 1.0 - D * .2, w, 62, .014, (22, 34, 22)); thumb(p, ELLA, "R", (6, -4, 20, 22, 18), w)
    hold(p, ELLA, "L", O - u * .046 - r * .020, D * .92 - u * .20 + r * .12, r - D * .12, -r * .8 - u * 1.0 - D * .1, w, 58, .030); thumb(p, ELLA, "L", (4, -4, 14, 16, 12), w)
    R = frame(-r, u); q = qm(R, np.repeat(np.array([GQ[0, 0], *(-GQ[0, 1:])])[None], F, 0)); return O + u * .012 + D * .015 - qr(q, np.repeat(GP[None], F, 0)), q
def up_hands(p, t, w, side):
    f, l = dir_(YH); s = 1 if side == "L" else -1; sh = p.P[:, A.arm[side][0]]
    hand(p, A, side, sh + l * s * .16 + f * .26 + v(0, .10, 0) + sway(t, .008, 5 + s, 1.6), l * s * .8 + v(0, -1, 0), w); palm(p, A, side, v(0, 1, 0) + l * s * .12, f, w); curl(p, A, side, 9, 6, w=w, spread=1.3)
def photo(p, c, face_, w=1.0):
    """la sujeta por la esquina de abajo: índice y medio por detrás, el pulgar por delante; el anular y el meñique quedan fuera, a la vista."""
    F = len(p.t); U, N = axes(many(face_, F)); X = np.cross(U, N); c = many(c, F)
    hand(p, A, "R", c - X * .062 - U * .124 - N * .026, X * .5 - U, w); palm(p, A, "R", unit(U + X * .10), N, w)
    for f, g, k in (("Index", (-14, 8, 4), 3.), ("Middle", (-12, 8, 6), 0.), ("Ring", (22, 30, 18), -5.), ("Little", (30, 36, 22), -9.)): finger(p, A, "R", f, g, k, w)
    thumb(p, A, "R", (-12, 6.5, -17.5, 43, 23), w); return pose_of(c, U, N)
def at_chest(p, c, w=1.0):
    """la foto apretada contra el pecho, bajo la mano abierta."""
    F = len(p.t); c = many(c, F); N = many(-fH, F); d = unit(lH * .88 + v(0, .48, 0)); U = many(unit(np.cross(fH, d)), F)
    hand(p, A, "R", c + fH * .024 - d * .095, -lH * .9 + v(0, -.7, 0) + fH * .3, w); palm(p, A, "R", d, -fH, w); curl(p, A, "R", 7, w=w, spread=.8); thumb(p, A, "R", (-24, 14, 0, 10, 10), w); return pose_of(c, U, N)


fI, lI = dir_(YI); fH, lH = dir_(YH)
# 1. Suena la puerta de la cabina: ella apunta y él sale con las manos en alto.
t = E.time(0, 3.6); F = len(t); yaw = -67; p = act(A, t, [("m_walk_bruised", .2, .80, None, False)], (3.1, .72), yaw, False); f, l = dir_(yaw); s0 = (p.root[-3] - p.root[0]) @ f; p.root += (v(-.10, 0, 2.10) - v(3.1, 0, .72))[None] * 1.0 - f * s0; p.fk(); look(p, A, CI, w=.9, max_head=1.)
for sd in "LR":
    s = 1 if sd == "L" else -1; sh = p.P[:, A.arm[sd][0]]; hand(p, A, sd, sh + l * s * .17 + f * .22 + v(0, .16, 0), l * s * .8 + v(0, -1, 0)); palm(p, A, sd, v(0, 1, 0) + l * s * .12, f); curl(p, A, sd, 9, 6, spread=1.3)
face(p, t, [(1.5, .7, "¡No dispare!"), (2.4, .7, "Estoy vivo.")], worry=.8, brow=.4, lids=-.2, jaw=.05)
e = isa(t, 112, mix(many(PUERTA, F), v(.6, 1.6, 1.8), ease(t, .5, 2.8)), start=3.); f1, l1 = dir_(112); lift = ease(t, .10, .95); D = unit(mix(many(f1 + v(0, -.75, 0), F), v(.6, 1.35, 1.8) - v(IS[0], 1.42, IS[1]), lift)); O = v(IS[0], 1.40, IS[1]) + f1 * .46 - v(0, .30, 0) * (1 - lift)[:, None] + sway(t, .003, 7, 2.)
G1 = pistol(e, O, D)
E.shot((-4.22, 1.66, 2.30), (.6, 1.12, 1.78), 44, {"hernan": (p, None), "isabella": (e, her_face(t))}, {"Pistola": G1}, (), R0, [light((.2, 2.3, 2.6), CAL, .9, 4.5, solo=True), light((-3.6, 2.2, 1.6), CAL, .5, 3.0, solo=True)], to_cam=(-4.08, 1.64, 2.30), to_fov=41, tiene={"Pistola": ("isabella", "RL")})
E.say(1.4, 3.5, "Hernán: ¡No dispare! Estoy vivo."); E.cue(0, "hush", E.d["length"] + 3); E.cue(.05, "door_close", -8, [4.6, 1., 0]); E.cue(.2, "cloth_move", -14, [-2.8, 1.2, 3.], 1.05)
for k in range(5): E.cue(.35 + k * .66, "step_wood", -14 + k * .8, [3.0 - k * .6, 0, .8 + k * .25])

# 2. Ella, sin bajar el arma.
t = E.time(3.6, 5.9); F = len(t); e = isa(t, YI, CH, start=8., jitter=.03); dn = ease(t, 1.15, 2.2); D = unit(mix(many(CH - v(0, .32, 0) - v(IS[0], 1.42, IS[1]), F), fI + v(0, -.62, 0), dn)); O = v(IS[0], 1.42, IS[1]) + fI * .47 - v(0, .30, 0) * dn[:, None] + sway(t, .004, 9, 2.4)
E.shot((-1.62, 1.47, 2.42), (-2.88, 1.42, 2.99), 40, {"cerca": (e, her_face(t, [], (.35, 1.6), fear=.75 * (1 - .7 * dn), doubt=.5 * dn, gasp=.15 * (1 - dn)))}, {"Pistola": pistol(e, O, D)}, (), R0, [light((-1.9, 1.9, 2.0), CAL, .7, 3.2, solo=True)], to_fov=37, tiene={"Pistola": ("cerca", "RL")})
E.cue(4.8, "cloth_move", -17, [-2.8, 1.2, 3.], 1.05)

# 3. Hernán baja una mano y saca la foto.
t = E.time(5.9, 9.5); F = len(t); bol = v(HE[0], 1.34, HE[1]) + fH * .17 + lH * .10; fin = v(HE[0], 1.44, HE[1]) + fH * .31 - lH * .03   # el antebrazo sube y la muñeca queda descansada; ab = v(HE[0], 1.10, HE[1]) + fH * .25
pe = v(HE[0], 1.31, HE[1]) + fH * .150 + lH * .01
c = keys(t, [(0, bol), (.75, bol), (1.6, fin), (5, fin)]) + sway(t, .003, 4, 1.4); go = ease(t, 0, .55); out = ease(t, .8, 1.5)
mir = keys(t, [(0, CI), (.30, CI), (.55, bol), (1.35, bol), (1.8, CI), (5, CI)]); p = he(t, YH, CI, eyes=mir, seed=9); up_hands(p, t, 1 - ease(t, .8, 3.0) * .999, "L")
# la derecha pasa por cinco posturas: arriba, los dedos adentro del bolsillo del pecho, saliendo, de canto y mostrando; la foto recién aparece cuando los dedos ya la tienen, y viaja pegada a ellos: sale tapada por la mano y él la corre hacia la punta para mostrarla
BOCA = v(HE[0], 1.335, HE[1]) + fH * .150 + lH * .085; DB = unit(lH * .80 - UP * .46 - fH * .36)
def postura(k):
    q = he(t, YH, CI, eyes=mir, seed=9); h = A.arm["R"][2]; o = None
    if k == 0: up_hands(q, t, 1., "R")
    if k in (1, 4): hand(q, A, "R", BOCA + fH * .030 - DB * (.080 if k == 1 else .215) + (fH * .02 if k == 4 else 0), -lH * .9 + v(0, .05, 0) + fH * .45); palm(q, A, "R", DB, -fH - lH * .25)
    if k == 2: d = unit(UP * .72 + lH * .42 + fH * .30); hand(q, A, "R", v(HE[0], 1.27, HE[1]) + fH * .27 - lH * .02, v(0, -1, 0) - lH * .4); palm(q, A, "R", d, unit(lH - fH * .25))
    if k == 5: d = unit(UP * .72 + lH * .50 + fH * .42); hand(q, A, "R", v(HE[0], 1.37, HE[1]) + fH * .30 - lH * .13, v(0, -.8, 0) - lH * .7); palm(q, A, "R", d, unit(lH * .95 - fH * .10 - UP * .3))   # de camino: la palma mira al costado, para que la muñeca no dé la vuelta de golpe
    if k == 3: o = photo(q, c, fH + v(0, .10, 0)); 
    return q.P[:, h], q.G[:, h], o
K = [postura(k) for k in range(6)]; c = many(fin, F) + sway(t, .003, 4, 1.4); K[3] = postura(3); W, G = K[0][:2]
for k, x, y in ((5, .0, .36), (4, .22, .56), (1, .42, .78), (4, 1.02, 1.42), (2, 1.32, 1.80), (3, 1.62, 2.25)): w = ease(t, x, y); W = mix(W, K[k][0], w); G = qmix(G, K[k][1] * (-1. if (G[int((x + y) * 15)] * K[k][1][int((x + y) * 15)]).sum() < 0 else 1.), w)
a_ = A.arm["R"]; p.reach(a_[0], a_[1], a_[2], W, None, 1.); p.orient(a_[2], G, 1.); W, G = p.P[:, a_[2]], p.G[:, a_[2]]; go = ease(t, .74, .98)
for f, g, k in (("Index", (-14, 8, 4), 3.), ("Middle", (-12, 8, 6), 0.), ("Ring", (22, 30, 18), -5.), ("Little", (30, 36, 22), -9.)): finger(p, A, "R", f, [x * go + 8 * (1 - go) for x in g], k)
thumb(p, A, "R", (-12, 6.5, -17.5, 43, 23), go); c4, q4 = K[3][2]; q4 = np.broadcast_to(q4, (F, 4)); F3 = (W + qr(G, qr(qc(K[3][1]), c4 - K[3][0] - np.cross(*axes(many(fH + v(0, .10, 0), F))) * (.050 * (1 - ease(t, 1.40, 2.05)))[:, None])) - UP * (6. * (t < .90))[:, None], qm(G, qm(qc(K[3][1]), q4)))
face(p, t, [(1.45, 1.05, "Busco a mi señora."), (2.65, .75, "Abrigo rojo.")], worry=.85, brow=.1, jaw=.05)
E.shot((-2.68, 1.60, 2.52), (-1.42, 1.40, 1.98), 42, {"hernan": (p, None)}, {"Foto": F3}, (), R0, [light((-2.3, 2.0, 2.7), CAL, .7, 3.4, solo=True)], to_fov=39, tiene={"Foto": ("hernan", "R")})
E.say(7.15, 11.2, "Hernán: Busco a mi señora. Abrigo rojo. Venía en el 6:30."); E.cue(6.55, "cloth_move", -12, [-1.4, 1.3, 2.], .95); E.cue(7.0, "cloth_move", -14, [-1.4, 1.3, 2.], 1.1)

# 4. La foto, desde los ojos de ella.
t = E.time(9.5, 11.6); F = len(t); p = he(t, YH, CI, start_ := (("m_idle_nervous_01", 4., .8, None, True),)); c = fin + sway(t, .004, 14, 1.8); eye = v(-2.10, 1.50, 2.44); F4 = photo(p, c, eye - fin, 1.); face(p, t, [(.1, 1.1, "Venía en el 6:30.")], worry=.8)
E.shot(eye, fin - v(0, .030, 0) - lH * .022, 30, {"hernan": (p, None)}, {"Foto": F4}, (), R0, [light((-2.2, 1.95, 2.3), CAL, .55, 2.6)], to_fov=27, shake=.6, tiene={"Foto": ("hernan", "R")})

# 5. De cerca: lo que vio en Buin.
t = E.time(11.6, 15.4); F = len(t); lo = v(HE[0], 1.22, HE[1]) + fH * .30; p = he(t, YH, CI, (("m_gestic_talk_sad_01", 1.0, .6, None, True),), eyes=keys(t, [(0, CI), (1.55, CI), (1.85, lo), (2.9, lo), (3.2, CI), (5, CI)]), seed=11)
F5 = at_chest(p, pe - v(0, .16, 0) + fH * .04 + sway(t, .003, 4, 1.4)); p.turn(A.head, qaxis((0, 1., 0), .13 * np.sin((t - 2.0) * 6.) * ease(t, 2.0, 2.2) * (1 - ease(t, 2.8, 3.1))))
face(p, t, [(.2, 1.6, "En Buin juntan a la gente en el andén."), (2.2, .9, "Ella no estaba.")], worry=1., lids=.15, jaw=.05, blinks=(1.7, 3.25))
E.shot((-2.02, 1.60, 2.40), (-1.40, 1.63, 1.975), 36, {"hernan": (p, None)}, {"Foto": F5}, (), R0, [light((-2.2, 1.95, 2.0), CAL, .6, 3.0, solo=True)], to_fov=31.5, tiene={"Foto": ("hernan", "R")})
E.say(11.75, 15.25, "Hernán: En Buin juntan a la gente en el andén. Ella no estaba.")

# 6. Los dos: se guarda la foto contra el pecho.
t = E.time(15.4, 20.6); F = len(t); g = ease(t, 1.3, 2.3); p = he(t, YH, CI, (("m_idle_neutral_03", 2.0, .8, None, True),), eyes=keys(t, [(0, CI), (1.7, CI), (1.95, v(1.5, 1.4, .8)), (3.1, v(1.5, 1.4, .8)), (3.5, CI), (6, CI)]))
F6 = at_chest(p, mix(many(pe - v(0, .12, 0) + fH * .10, F), pe, g)); face(p, t, [(1.95, 1.15, "Yo vine por el camino."), (3.45, 1.2, "Así que está en la vía.")], worry=.7, jaw=.04)
e = isa(t, YI, CH, start=14.); O = v(IS[0], 1.02, IS[1]) + fI * .30 + sway(t, .003, 9, 1.); G6 = pistol(e, O, fI + v(0, -.62, 0))
E.shot((-2.30, 1.50, .45), (-2.10, 1.24, 2.55), 50, {"hernan": (p, None), "isabella": (e, her_face(t, [(.25, 1.05, "Yo no la he visto.")], (1.6, 3.6), cry=.25))}, {"Foto": F6, "Pistola": G6}, (), R0, [light((-2.3, 2.1, 1.3), CAL, .6, 3.6, solo=True)], to_fov=47, tiene={"Foto": ("hernan", "R"), "Pistola": ("isabella", "RL")})
E.say(15.5, 17.05, "Isabella: «Yo no la he visto.»"); E.say(17.2, 20.4, "Hernán: Yo vine por el camino. Así que está en la vía."); E.cue(16.9, "cloth_move", -16, [-1.4, 1.3, 2.], .95)

# 7. «Viva.»
t = E.time(20.6, 22.6); F = len(t); p = he(t, YH, CI, (("m_idle_neutral_03", 6.0, .7, None, True),), seed=21); F7 = at_chest(p, pe); face(p, t, [(.55, .6, "Viva.")], worry=.9, brow=.25, jaw=.04, blinks=(.25, 1.55))
E.shot((-1.98, 1.62, 2.33), (-1.40, 1.655, 1.965), 32, {"hernan": (p, None)}, {"Foto": F7}, (), R0, [light((-2.2, 1.95, 2.0), CAL, .6, 3.0, solo=True)], to_fov=28, tiene={"Foto": ("hernan", "R")})
E.say(21, 22.5, "Hernán: Viva.")

# 8. Se va por donde vino; al otro lado del baño, alguien tose.
t = E.time(22.6, 25.8); F = len(t); yb = 106; p = act(A, t, [("m_walk_bruised", .1, 1.0, None, False)], (0, 0), yb, False); f, l = dir_(yb); p.root += v(-.55, 0, 1.75) - p.root[0] * v(1, 0, 1); p.fk(); look(p, A, PUERTA, w=.4)
e, y8 = girar(ELLA, t, [("f_idle_nervous_01", 20., .7, None, True)], IS, 110, 172, 1.95, 3.0); gy = np.radians(98 + 140 * ease(t, 1.72, 2.65)); ge = np.radians(98 + 140 * ease(t, 1.62, 2.30)); mi = lambda g: CI + np.stack([np.sin(g) * 3, g * 0 - .1, np.cos(g) * 3], -1); look(e, ELLA, mi(gy), eyes_at=mi(ge), max_head=1.1)   # tosen a su espalda: primero los ojos, la cabeza, y los pies acompañan
y8r = np.radians(y8); f8 = np.stack([np.sin(y8r), 0 * y8r, np.cos(y8r)], -1); O = v(IS[0], 1.02, IS[1]) + f8 * .30 + sway(t, .003, 9, 1.); G8 = pistol(e, O, f8 + v(0, -.62, 0))
E.shot((-4.05, 1.58, 2.12), (-2.0, 1.30, 2.62), 48, {"hernan": (p, None), "isabella": (e, her_face(t, [], (1.7,), fear=.45 * ease(t, 1.7, 2.1)))}, {"Pistola": G8}, (), R0, [light((-3.3, 2.1, 1.9), CAL, .6, 3.4, solo=True)], to_fov=45, tiene={"Pistola": ("isabella", "RL")})
for k in range(4): E.cue(22.70 + k * .52, "step_wood", -10 - k * 1.8, [-.4 + k * .7, 0, 1.7 - k * .2])
E.say(22.75, 25.6, "Hernán: Le anoté mi número ahí, en la mesa. Si la ve, me llama.")   # de espaldas, yéndose: por esto ella lo puede llamar en «Contesta» (dev-49)
E.cue(24.15, "cough_man", -9, [-5., 1.2, 2.3]); E.cue(25.00, "door_close", -12, [4.6, 1., 0])
# Música: entra cuando ella baja la guardia.
E.music("explore_day", 3, 50., [2.6, -60], [4.5, 0], [25.8, 0])
E.write()
