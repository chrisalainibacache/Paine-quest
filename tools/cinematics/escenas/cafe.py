"""Café (caseta de combustible). La única pausa del capítulo: Salinas comparte el termo del maquinista y habla de su hija. Ella le nombra Alameda y él
demora en contestar. Uso: python3 tools/cinematics/escenas/cafe.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import articulaciones as art
from reel import *
from PIL import Image

ISA = "res://assets/characters/isabella/isabella.glb"; A = TENIENTE; SA = (.86, 2.95); YS = -152; IS = (-.62, 1.55); YI = 46
E = Reel("cafe", 27.0, {"salinas": dict(model="res://assets/characters/salinas/salinas.glb"), "isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)}, {},
         sala="res://levels/tracks/sala_locomotora.tscn", hide=["Interactables/Termo", "Interactables/Taza", "Interactables/SalinasSentado"], brazos=True)
P = E.d["props"]; fS, lS = dir_(YS); fI, lI = dir_(YI); CS = v(SA[0], 1.33, SA[1]) + fS * .06; CI = v(IS[0], 1.58, IS[1])
P["Termo"] = dict(p=[-.10, .535, 3.10], piezas=[dict(escena="res://levels/kit/props/thermos.tscn", p=[0, -.115, 0])]); P["Taza"] = dict(piezas=[dict(escena="res://levels/kit/props/tin_cup.tscn", p=[0, -.036, 0])])
P["Chorro"] = dict(cil=[.0035, .0022, .10], col=[.10, .045, .02], rug=.15, sombra=False)
y, x = np.mgrid[-1:1:128j, -1:1:64j]; r_ = np.random.RandomState(3); w_ = .32 * np.sin(y * 3.1 + .6) + .12 * np.sin(y * 7.3); L = np.exp(-((x - w_) / (.20 + .16 * (1 - y))) ** 2) * np.clip(1 - np.abs(y), 0, 1) ** 1.2; L = L * np.clip((1 - np.abs(x)) / .25, 0, 1)
Image.fromarray(np.dstack([np.full((128, 64, 3), 255.), L * 255]).astype("u1")).save(E.out + "/vaho.png"); V = 4
for i in range(V): P["Vaho%d" % i] = dict(cuadro=[.075, .15], png="vaho.png", alfa=True, plano=True, mira_camara=True, col=[.86, .78, .68], sombra=False, orden=2)
FUE = (1., .56, .27); R0 = .85; MESA = v(-.10, .535, 3.10)


def still(c, F): return many(c, F), np.broadcast_to([1., 0, 0, 0], (F, 4))
def vaho(t, c, fuerza=.30, vida=1.7):
    """el vapor sube de la taza: cuatro hebras que se turnan -> (objetos, opacidades)."""
    c = many(c, len(t)); O, fades = {}, []
    for i in range(V):
        s = (t / vida + i / V) % 1.; g = c + UP * (.075 + .15 * s)[:, None] + v(1, 0, 0) * (.010 * np.sin(6.3 * s + i * 2))[:, None]; O["Vaho%d" % i] = (g, np.broadcast_to([1., 0, 0, 0], (len(t), 4)))
        fades.append(["Vaho%d" % i, [[round(float(k), 2), float(fuerza * np.sin(np.pi * ((k / vida + i / V) % 1.)) ** 1.5 * (1 - .35 * ((k / vida + i / V) % 1.)))] for k in np.arange(0, t[-1], .1)]])
    return O, fades
def sal(t, gaze, lines=(), lean_=6., eyes=None, start=1., w=.85, seed=5, **cara):
    """sentado en la banca; sin nada en las manos, los antebrazos descansan en los muslos."""
    p = act(A, t, [("m_sit_chair_breathe_01", start, .8, None, True)], SA, YS); p.turn(A.spine, qaxis_v(np.broadcast_to(lS, (len(t), 3)).astype(float), np.radians(lean_ * np.ones(len(t))))); look(p, A, gaze, eyes, w, max_head=1.0, seed=seed); face(p, t, lines, seed=seed, **cara); return p
def descansa(p, side, w=1.0):
    m = 1 if side == "L" else -1; a = A.leg[side]; k = p.P[:, a[0]] * .30 + p.P[:, a[1]] * .70; hand(p, A, side, k + UP * .115 - fS * .06 + lS * m * .005, lS * m * .8 + v(0, -.7, 0) - fS * .5, w); palm(p, A, side, unit(fS * .9 - lS * m * .45 - UP * .22), unit(v(0, -1, 0) - fS * .22), w); curl(p, A, side, 20, 10, w)
def juntas(p, t):
    """los codos en las rodillas y una mano sobre la otra."""
    c = v(SA[0], 0, SA[1]) + fS * .50 + UP * .665 + sway(t, .003, 9, .4)
    for s, m, o in (("R", -1, v(0, 0, 0)), ("L", 1, UP * .034 + fS * .012)): hand(p, A, s, c + o + lS * m * .055 - fS * .055, lS * m + v(0, -.55, 0) - fS * .4); palm(p, A, s, unit(fS * .75 - lS * m * .72 - UP * .10), unit(v(0, -1, 0) - fS * .1 - lS * m * .1)); curl(p, A, s, 20, 8, spread=.6)
def isa(t, gaze, start=2., yaw=YI, eyes=None, w=.9, **k): return look(act(ELLA, t, [("f_idle_breathe_01", start, .8, None, True)], IS, yaw), ELLA, gaze, eyes, w, **k)
def taza(p, who, side, c, f, l, m, r=.036):
    """toma la taza por el cuerpo: los dedos dan la vuelta y el pulgar cierra. m: +1 si la palma mira hacia la izquierda de la persona."""
    return hold(p, who, side, c, f + l * m * .25, l * m - f * .10, -l * m * .8 + v(0, -1, 0) - f * .3, 1., 34, r)


# 1. Ella llega a la caseta y no hay nadie que correr: un hombre sirviendo café.
t = E.time(0, 5.0); F = len(t); vuelca = ease(t, .1, .7) * (1 - ease(t, 2.5, 3.1)); da = ease(t, 3.1, 4.1); mi = keys(t, [(0, v(.45, .75, 2.4)), (.7, v(.45, .75, 2.4)), (1.15, CI), (1.9, CI), (2.2, v(.45, .8, 2.4)), (2.9, v(.45, .8, 2.4)), (3.3, CI), (6, CI)])
p = sal(t, mi, [(1.0, .55, "Pase."), (1.75, 2.9, "El maquinista dejó su termo. Sigue tibio.")], start=2., brow=.15, lids=.05)
ct = v(SA[0], .80, SA[1]) + fS * .36 - lS * .10; ct = mix(many(ct, F), many(v(SA[0], .98, SA[1]) + fS * .56 + lS * .05, F), da) + sway(t, .002, 3, .7); taza(p, A, "R", ct, fS, lS, 1)
ang = np.radians(16 + 92 * vuelca); ax = unit(-lS * np.sin(ang)[:, None] + UP * np.cos(ang)[:, None]); boca = ct + UP * (.105 + .10 * (1 - vuelca))[:, None] + lS * (.035 + .05 * (1 - vuelca))[:, None]; ce = boca - ax * .150; baja = ease(t, 3.2, 4.3)[:, None]; ce = ce * (1 - baja) + (v(SA[0], .72, SA[1]) + fS * .30 + lS * .16) * baja
n1 = unit(np.cross(ax, np.broadcast_to(fS, (F, 3)))); hold(p, A, "L", ce, fS, np.where((n1 @ -lS + n1 @ -UP)[:, None] > 0, n1, -n1), lS * .9 + v(0, -.7, 0) - fS * .2, 1., 34, .040)
e = isa(t, CS, start=3.); step(e, ELLA, (fI * .34)[[0, 2]], .5, "R"); ho, op = vaho(t, ct, .22); cae = (vuelca > .93)
O = {"Taza": (ct, np.broadcast_to([1., 0, 0, 0], (F, 4))), "Termo": (ce, frame(unit(np.cross(ax, np.broadcast_to(fS, (F, 3)))), ax)), "Chorro": (boca - UP * .052 - UP * (6. * ~cae)[:, None], np.broadcast_to([1., 0, 0, 0], (F, 4))), **ho}
LV = light((1.1, 2.3, 2.7), FUE, 1.4, 3.8); QT = np.array([1., 0, 0, 0])
E.shot((2.75, 1.42, .45), (-.10, .98, 2.25), 44, {"salinas": (p, None), "isabella": (e, her_face(t, [], (1.2,), doubt=.35))}, O, (), R0, [LV, light((.9, 1.9, .9), CAL, .9, 3.2, solo=True)], to_cam=(2.50, 1.38, .62), to_fov=41, fades=op, tiene={"Taza": ("salinas", "R")})
E.say(.95, 4.8, "Salinas: Pase. El maquinista dejó su termo. Sigue tibio.")

# 2. La taza entre las manos de ella. Hace rato que nadie le pasaba algo.
def con_taza(t, gaze, c, start=2., eyes=None, **k):
    """la taza a dos manos, a la altura del pecho."""
    e = isa(t, gaze, start, eyes=eyes, **k); c = many(c, len(t)); taza(e, ELLA, "R", c, fI, lI, 1); hold(e, ELLA, "L", c - UP * .012 + lI * .010, fI * 1. - lI * .30, -lI - fI * .25, lI * .8 + v(0, -1, 0) - fI * .3, 1., 26, .042); return e
KT = v(IS[0], 1.17, IS[1]) + fI * .27 - lI * .01
t = E.time(5.0, 8.2); F = len(t); b = ease(t, 1.5, 2.2); c = many(KT, F) + UP * (.10 * ease(t, .2, 1.1))[:, None] + sway(t, .002, 5, .5); e = con_taza(t, mix(c, many(CS, F), b), c, start=5., eyes=mix(c, many(CS, F), ease(t, 1.35, 1.55)), max_head=.8); ho, op = vaho(t, c, .34)
E.shot((.55, 1.46, 2.02), (-.58, 1.37, 1.60), 38, {"cerca": (e, her_face(t, [(1.95, .6, "Gracias.")], (.5, 1.45), shut=.55 * ease(t, .5, .8) * (1 - ease(t, 1.2, 1.4)), lie=.15 * b))}, {"Taza": still(c, F), **ho}, (), R0, [LV, light((.5, 1.9, 2.3), FUE, .8, 2.6, solo=True)], to_fov=34, fades=op, tiene={"Taza": ("cerca", "R")})
E.say(6.75, 8.15, "Isabella: «Gracias.»")

# 3. Él habla de su hija y se le va la sonrisa.
t = E.time(8.2, 12.2); F = len(t); piso = v(-.05, .55, 1.9); mi = keys(t, [(0, piso), (.9, piso), (1.3, CI), (2.7, CI), (3.2, piso), (5, piso)]); p = sal(t, mix(many(piso, F), many(CI, F), .55 * ease(t, .9, 1.6) * (1 - ease(t, 2.8, 3.5))), [(.75, 2.3, "Mi hija prometió esperarme despierta.")], 17., eyes=mi, start=5., seed=8, brow=.35 * ease(t, .4, .9) * (1 - ease(t, 3.0, 3.6)), worry=.15 + .55 * ease(t, 2.9, 3.6), lids=.12); juntas(p, t)
E.shot((-.20, 1.16, 1.78), (.74, 1.12, 2.80), 36, {"salinas": (p, None)}, {"Termo": still(MESA, F), "Taza": still(MESA - UP * 6, F)}, (), R0, [LV, light((-.35, 1.22, 1.75), CAL, 1.15, 2.8, solo=True)], to_fov=32)
E.say(8.85, 11.9, "Salinas: Mi hija prometió esperarme despierta.")

# 4. Ella pregunta.
t = E.time(12.2, 14.4); F = len(t); c = many(KT, F) + UP * .02 + sway(t, .002, 6, .5); e = con_taza(t, CS, c, start=9., max_head=.8); ho, op = vaho(t, c, .28)
E.shot((.62, 1.42, 2.12), (-.58, 1.42, 1.60), 36, {"cerca": (e, her_face(t, [(.35, 1.35, "¿Encontró a sus hombres?")], (.2, 1.9), doubt=.25))}, {"Taza": still(c, F), **ho}, (), R0, [LV, light((.5, 1.9, 2.3), FUE, .8, 2.6, solo=True)], to_fov=34.5, fades=op, tiene={"Taza": ("cerca", "R")})
E.say(12.45, 14.3, "Isabella: «¿Encontró a sus hombres?»")

# 5. A uno. No le habló, y no la mira para decirlo.
t = E.time(14.4, 18.2); F = len(t); puerta = v(-4.0, 1.1, .3); a_ = ease(t, .1, .8); b = ease(t, 2.5, 3.1); mi = mix(mix(many(CI, F), many(puerta, F), a_), many(piso, F), b); p = sal(t, mi, [(.55, .6, "A Rojas."), (1.35, 1.7, "Está en el vagón. No quise hablarle.")], 15., eyes=mi, start=9., seed=13, worry=.35 + .3 * b, lids=.15 + .1 * b, jaw=.02); juntas(p, t)
E.shot((-.62, 1.24, 2.42), (.76, 1.12, 2.86), 36, {"salinas": (p, None)}, {"Termo": still(MESA, F), "Taza": still(MESA - UP * 6, F)}, (), R0, [LV, light((-.8, 1.25, 2.2), CAL, 1.15, 2.8, solo=True)], to_fov=33)
E.say(14.8, 18.0, "Salinas: A Rojas. Está en el vagón. No quise hablarle.")

# 6. Ella le cuenta.
t = E.time(18.2, 21.0); F = len(t); c = many(KT, F) + UP * .01 + sway(t, .002, 8, .5); g = ease(t, .15, .5); e = con_taza(t, mix(c, many(CS, F), g), c, start=13., max_head=.8); ho, op = vaho(t, c, .22)
E.shot((.50, 1.45, 1.92), (-.58, 1.44, 1.58), 32, {"cerca": (e, her_face(t, [(.45, 2.0, "Yo busco a mi hermana. La sacaron de Alameda.")], (.3, 2.5), cry=.30, firm=.1))}, {"Taza": still(c, F), **ho}, (), R0, [LV, light((.5, 1.9, 2.3), FUE, .8, 2.6, solo=True)], to_fov=29, fades=op, tiene={"Taza": ("cerca", "R")})
E.say(18.55, 20.95, "Isabella: «Yo busco a mi hermana. La sacaron de Alameda.»")

# 7. Él conoce ese lugar. Se toca el bolsillo donde guarda la libreta y tarda demasiado.
t = E.time(21.0, 25.0); F = len(t); q = ease(t, .25, .45); b = ease(t, .9, 1.6); r2 = ease(t, 2.35, 2.75); mi = mix(mix(many(CI, F), many(piso, F), b), many(CI, F), r2); p = sal(t, mix(many(CI, F), mi, .7 * np.ones(F)), [(1.55, .75, "Alameda…"), (2.55, .95, "Sí. Vamos a ver.")], 13. - 5 * q, eyes=mi, start=15., seed=21, worry=.75 * q * (1 - .5 * r2), brow=.35 * q * (1 - b), lids=.05 + .2 * b * (1 - r2), jaw=.05 * q)
descansa(p, "L"); descansa(p, "R", 1. - ease(t, .75, 1.7) * .999); w = ease(t, .75, 1.75); pecho = p.P[:, A.spine] + fS * .165 + lS * .085 + UP * .020; hand(p, A, "R", pecho - lS * .085 + fS * .010 - UP * .03, -lS * .9 + v(0, -.8, 0) + fS * .4, w); palm(p, A, "R", unit(lS * .90 + UP * .42), unit(-fS - UP * .05), w); curl(p, A, "R", 10, 8, w, spread=.5)
E.shot((-.22, 1.30, 1.78), (.74, 1.16, 2.80), 36, {"salinas": (p, None)}, {"Termo": still(MESA, F), "Taza": still(MESA - UP * 6, F)}, (), R0, [LV, light((-.35, 1.22, 1.75), CAL, 1.15, 2.8, solo=True)], to_fov=30)
E.say(22.4, 25.7, "Salinas: Alameda… Sí. Vamos a ver.")

# 8. Leo no se le acerca.
t = E.time(25.0, 27.0); F = len(t); p = sal(t, CI, start=20., seed=30, lids=.1); descansa(p, "L"); descansa(p, "R"); e = isa(t, CS, start=20.); T1 = still(v(.06, .456, 2.98), F)
E.shot((1.25, .46, -.95), (.22, .70, 2.40), 40, {"salinas": (p, None), "isabella": (e, her_face(t))}, {"Taza": T1, "Termo": still(MESA, F)}, (), R0, [LV, light((.4, 1.5, .3), CAL, .7, 3.0)], to_cam=(1.18, .46, -.80), to_fov=38, leo=[[1.30, 0, 1.05], 107.2, "", [0.0, 1.4, 0.0]])
# la persona que sigue en la sala usa esta actuación, ida y vuelta
t = np.arange(0, 6.0, 1 / FPS); p = sal(t, v(-1.0, 1.35, 1.4), start=2., seed=41, lids=.12); descansa(p, "L"); descansa(p, "R"); [art.natural_arm(p, A, s_) for s_ in "LR"]; p.save(E.bin + "/salinas_quieto.bin", None); E.extra = ["salinas_quieto"]

# Sonido: el fuego de afuera, el café, la lata. Sin música: es la única pausa.
EL = [.8, 1.2, 2.9]; EI = [-.6, 1.4, 1.6]
E.cue(0, "hush", E.d["length"] + 2); E.cue(.55, "drip", -10, EL, 1.5); E.cue(4.9, "cloth_move", -14, EI, 1.1); E.cue(.55, "step_concrete", -14, [-1.0, 0, 1.2]); E.cue(.95, "step_concrete", -15, [-.7, 0, 1.4], .95); E.cue(5.7, "breath_low", -15, EI); E.cue(16.9, "cloth_move", -15, EL); E.cue(21.8, "cloth_move", -11, EL); E.cue(24.6, "breath_man", -14, EL); E.cue(24.95, "impact_metal", -26, [0, .45, 3.0], 2.2)
# Música: «Lightless Dawn», la del teniente: un rato de calma. En «Alameda… Sí.» entra otra por debajo, y ya no calza.
E.music("explore_day", 0, 1.5, [0, -60], [2.5, 0], [21.8, 0], [23.5, -60])
E.music("title", 1, 27.6, [22.2, -60], [23.5, 0], [27, 0])
E.write()
