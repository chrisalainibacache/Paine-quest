"""Don Arturo (andén norte, encuentro E1). La confunde con su hija; se va a buscarla a pie. Mismas líneas del encuentro.
Uso: python3 tools/cinematics/escenas/arturo.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *

ISA = "res://assets/characters/isabella/isabella.glb"; A = ARTURO; IS = (-4.2, 3.1); AR = (-2.75, 3.15); LEO = (-3.75, 0, 2.55)
E = Reel("arturo", 18.4, {"arturo": dict(model="res://assets/characters/arturo/arturo.glb"), "isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)}, sala="res://levels/station/platform.tscn", hide=[])
# maletín de cuero: X adelante, Y arriba, el origen en el puño
CU, OSC, LAT = dict(col=[.20, .085, .04], rug=.7), dict(col=[.09, .035, .02], rug=.6), dict(col=[.55, .42, .20], met=.8, rug=.4)
pz = [dict(caja=[.42, .29, .105], p=[0, -.205, 0], **CU), dict(caja=[.425, .012, .110], p=[0, -.115, 0], **OSC), dict(caja=[.13, .018, .022], p=[0, -.004, 0], **OSC)]
for s in (-1, 1): pz += [dict(caja=[.014, .055, .020], p=[s * .062, -.032, 0], **OSC), dict(caja=[.035, .040, .112], p=[s * .13, -.118, 0], **LAT), dict(caja=[.05, .05, .108], p=[s * .187, -.327, 0], col=[.12, .05, .028], rug=.7)]
E.d["props"]["Maletin"] = dict(piezas=pz)


def isa(t, yaw, gaze, clip="f_idle_nervous_01", start=2., at=IS, **k): return look(act(ELLA, t, [(clip, start, .8, None, True)], at, yaw), ELLA, gaze, **k)
def art(t, yaw, gaze, layers=(("m_idle_neutral_03", 1.5, .8, None, True),), at=AR, eyes=None, w=.85, plant=True, **k): return look(act(A, t, list(layers), at, yaw, plant), A, gaze, eyes, w, max_head=1.0, **k)
def bag(p, yaw, swing=0.):
    """el maletín cuelga de la mano izquierda cerrada y se mece apenas."""
    F = len(p.t); f, l = dir_(yaw); sh = p.P[:, A.arm["L"][0]]; sw = np.broadcast_to(swing, (F,)) + .006 * noise(p.t, .4, 12)
    hand(p, A, "L", sh + l * .10 + v(0, -.60, 0) + f * (.05 + sw)[:, None], l * .6 - f * .5 + v(0, -.3, 0)); palm(p, A, "L", v(0, -1, 0) + f * .1, -l); curl(p, A, "L", 60, spread=.3); thumb(p, A, "L", (18, -10, 24, 20, 30))
    down = unit(v(0, -1, 0) + f * (sw * 1.1)[:, None]); return p.P[:, A.arm["L"][2]] + down * .088 - l * .020, frame(many(f, F), -down)
def open_hand(p, goal, pole, fingers, normal, w=1.0, g=12): hand(p, A, "R", goal, pole, w); palm(p, A, "R", fingers, normal, w); curl(p, A, "R", g, 6, w=w, spread=.7)
CI = v(IS[0], 1.58, IS[1]); CA = v(AR[0], 1.68, AR[1]); f_, l_ = dir_(-90); R0 = 1.0

# 1. Viene del fondo con la mano estirada: la confunde.
t = E.time(0, 3.2); F = len(t); p = act(A, t, [("m_walk_bruised", .05, .78, None, False)], (0, 3.15), -90, False); p.root[:, 0] += -2.42 - p.root[-3, 0]; p.fk(); look(p, A, CI, w=.85, max_head=1.)
up = ease(t, .7, 1.7); sh = p.P[:, A.arm["R"][0]]; open_hand(p, sh + f_ * .50 + v(0, -.03, 0) - l_ * .02 + sway(t, .006, 4, 1.6), v(0, -1, 0) - l_ * .6, f_ + v(0, .25, 0), v(0, -1, 0) + l_ * .4, up, 10); B1 = bag(p, -90, .05 * np.sin(t * 4.4))
face(p, t, [(1.55, .7, "¿Hija?")], worry=.75, brow=.3, jaw=.12)
E.shot((-3.3, 1.50, -.15), (-3.05, .97, 3.2), 48, {"arturo": (p, None), "isabella": (isa(t, 92, mix(many(v(-1.2, 1.6, 3.15), F), CA, ease(t, 0, 2.5)), start=3.), her_face(t, [], (.6,), fear=.35))}, {"Maletin": B1}, (), R0, to_aim=(-3.35, .96, 3.2), to_fov=46, leo=[LEO, 80])
E.say(1.5, 3.1, "Arturo: ¿Hija?"); E.cue(0, "hush", E.d["length"] + 3)
for k in range(4): E.cue(.25 + k * .72, "step_concrete", -13 + k * .8, [-1.0 - k * .5, 0, 3.15], .94)

# 2. Se da cuenta: niega con la cabeza y baja la mano.
t = E.time(3.2, 7.0); F = len(t); lo = v(IS[0], 1.30, IS[1]); p = art(t, -90, CI, (("m_gestic_listen_sad_01", 1.2, .7, None, True),), eyes=keys(t, [(0, CI), (.9, CI), (1.2, lo), (2.2, lo), (2.6, CI), (4, CI)])); p.turn(A.head, qaxis((0, 1., 0), .16 * np.sin(t * 6.4) * ease(t, .15, .4) * (1 - ease(t, 1.0, 1.4))))
sh = p.P[:, A.arm["R"][0]]; dn = ease(t, .5, 2.3); open_hand(p, sh + mix(many(f_ * .40 + v(0, -.10, 0) - l_ * .06, F), many(f_ * .20 + v(0, -.40, 0) - l_ * .10, F), dn), v(0, -1, 0) - l_ * .5, mix(many(f_ + v(0, .45, 0), F), many(f_ * .8 + v(0, -.25, 0) + l_ * .3, F), dn), mix(many(v(0, -.5, 0) + f_ * .5, F), many(v(0, -.6, 0) + l_ * .8, F), dn), 1., 16)
face(p, t, [(.35, .5, "No"), (1.25, 1.9, "Perdone. Con esta luz, se parecen.")], worry=.9, brow=.1, lids=.15, jaw=.06)
E.shot((-4.62, 1.62, 2.55), (-2.75, 1.42, 3.22), 40, {"arturo": (p, None), "isabella": (isa(t, 90, CA, start=6.), her_face(t))}, {"Maletin": bag(p, -90)}, (), R0, [light((-3.7, 2.0, 2.2), CAL, .6, 3.5, solo=True)], to_fov=38)
E.say(3.4, 6.8, "Arturo: No… Perdone. Con esta luz, se parecen."); E.cue(4.0, "cloth_move", -18, [-2.8, 1., 3.1], .9)

# 3. De cerca: la hija.
t = E.time(7.0, 10.3); far = v(-3.6, 1.45, 1.4); p = art(t, -90, CI, (("m_gestic_talk_sad_01", 2.0, .7, None, True),), eyes=keys(t, [(0, CI), (1.3, CI), (1.65, far), (2.7, far), (3.0, CI), (4, CI)]), seed=9)
face(p, t, [(.25, 1.0, "Estudia en Buin."), (1.55, 1.5, "Ningún tren la trajo de vuelta.")], worry=1., brow=.05, lids=.2, jaw=.06, blinks=(.9, 2.6))
E.shot((-3.60, 1.60, 2.72), (-2.78, 1.585, 3.12), 33, {"arturo": (p, None)}, {"Maletin": bag(p, -90)}, (), R0, [light((-3.5, 1.95, 2.3), CAL, .5, 3.0, solo=True)], to_fov=30)
E.say(7.15, 10.15, "Arturo: Estudia en Buin. Ningún tren la trajo de vuelta.")

# 4. Señala la vía.
t = E.time(10.3, 13.6); F = len(t); via = v(-1.8, .6, -1.2); p = art(t, -100, CI, eyes=keys(t, [(0, CI), (.25, via), (1.05, via), (1.4, CI), (4, CI)]), seed=14)
pt = ease(t, .05, .65) * (1 - ease(t, 1.45, 2.3)); sh = p.P[:, A.arm["R"][0]]; dr = unit(v(.35, -.10, -1.)); hand(p, A, "R", sh + dr * .57, v(-.5, -1, 0), pt); palm(p, A, "R", dr, v(0, -1, 0) + v(-.4, 0, 0), pt); curl(p, A, "R", 46, 24, w=pt); finger(p, A, "R", "Index", (4, 6, 4), 2., pt)
face(p, t, [(.15, .7, "Voy a pie."), (1.35, 1.7, "Usted también busca a alguien, ¿no?")], worry=.7, jaw=.06)
E.shot((-4.95, 1.60, 4.05), (-2.7, 1.30, 2.65), 44, {"arturo": (p, None), "isabella": (isa(t, 90, mix(many(CA, F), v(-2.0, 1.1, .6), .5 * pt), start=11.), her_face(t))}, {"Maletin": bag(p, -100)}, (), R0, [light((-3.7, 2.1, 3.9), CAL, .8, 3.5, solo=True)], to_fov=42)
E.say(10.4, 13.45, "Arturo: Voy a pie. Usted también busca a alguien, ¿no?"); E.cue(10.45, "cloth_move", -17, [-2.8, 1.2, 2.9])

# 5. Ella contesta.
t = E.time(13.6, 15.8); dw = v(-3.35, 1.18, 2.75); e = isa(t, 80, mix(many(CA, len(t)), dw, .55 * ease(t, .15, .6)), start=4., eyes_at=keys(t, [(0, CA), (.2, CA), (.45, dw), (1.5, dw), (1.75, CA), (3, CA)]))
E.shot((-3.42, 1.56, 2.72), (-4.22, 1.545, 3.10), 34, {"cerca": (e, her_face(t, [(.65, .9, "A mi hermana.")], (.35, 1.9), cry=.35 * ease(t, .1, .7)))}, None, (), R0, [light((-3.5, 1.9, 2.4), CAL, .9, 3.0, solo=True)], to_fov=31.5)
E.say(14.1, 15.7, "Isabella: «…A mi hermana.»")

# 6. Se va por donde vino.
t = E.time(15.8, 18.4); p = act(A, t, [("m_walk_bruised", .1, .85, None, False)], (0, 3.25), 82, False); p.root[:, 0] += -1.75 - p.root[0, 0]; p.fk(); look(p, A, v(3., 1.5, 3.7), w=.4)
e = isa(t, 72, v(-.4, 1.55, 3.5), start=26.)
E.shot((-5.35, 1.62, 2.30), (-1.2, 1.05, 3.35), 42, {"arturo": (p, None), "isabella": (e, her_face(t))}, {"Maletin": bag(p, 82, .05 * np.sin(t * 4.6))}, (), R0, [light((-3.4, 2.2, 1.7), CAL, .6, 4, solo=True)], to_fov=40, leo=[LEO, 70])
for k in range(4): E.cue(15.95 + k * .62, "step_concrete", -10 - k * 1.6, [-1.5 + k * .45, 0, 3.3], .94)
E.write()
