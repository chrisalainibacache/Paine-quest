"""El recuerdo de Isabella en la escena de la muchacha: don Arturo boca abajo entre los durmientes, con su maletín (vía norte). No es una escena del juego:
se escribe, se fotografía una vez y queda la imagen data/live/muchacha/recuerdo.jpg. Uso: python3 tools/cinematics/escenas/recuerdo.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
from arturo_maletin import MALETIN
A = ARTURO
E = Reel("zz_recuerdo", 3.0, {"arturo": dict(model="res://assets/characters/arturo/arturo.glb")}, dict(Maletin=MALETIN), sala="res://levels/tracks/track_north.tscn", hide=["Interactables/ArturoCase"])
t = E.time(0, 2.0); F = len(t); p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], (-1.9, .15), -90, False); f, l = dir_(-90)
p.root = p.root * 0 + v(-1.9, .235, .15); p.fk(); p.turn(0, qaxis(tuple(l), np.radians(88))); p.turn(A.spine, qaxis(tuple(l), np.radians(-3)))   # cae hacia adelante
g = lambda n, off: hand(p, A, n[0], off, n[1])
hand(p, A, "R", p.P[:, A.arm["R"][0]] + f * .38 - l * .22 + v(0, -.10, 0), -l + v(0, .3, 0)); palm(p, A, "R", f * .9 - l * .3, v(0, -1, 0)); curl(p, A, "R", 26, 12)
H = p.P[:, A.arm["L"][0]] - f * .30 + l * .34; H[:, 1] = .23; hand(p, A, "L", H, l + v(0, .5, 0)); palm(p, A, "L", v(0, -1, 0) + l * .35, f); curl(p, A, "L", 60, spread=.3)
for s, m in (("L", 1), ("R", -1)):
    a = A.leg[s]; ft = p.P[:, 0] - f * (.80 if m > 0 else .72) + l * m * (.16 if m > 0 else .30); ft[:, 1] = .16; p.reach(a[0], a[1], a[2], ft, v(0, -1, 0) + l * m * .8, 1.0); p.orient(a[2], qm(np.broadcast_to(qaxis(tuple(l), np.radians(150)), (F, 4)), np.broadcast_to(qm(qaxis((0, 1., 0), np.radians(-90.)), A.b.R[a[2]]), (F, 4))), 1.0)
p.turn(A.head, qaxis(tuple(f), np.radians(0))); p.turn(A.neck, qaxis((0, 1., 0), np.radians(38))); face(p, t, [], lids=1., jaw=.2, blinks=(9.,))
hp = p.P[:, A.arm["L"][2]]; M = hp + v(0, -.055, 0) + l * .05; M[:, 1] = .185
q = np.broadcast_to(frame(unit(-f * .92 + l * .3)[None], unit(v(0, .12, 0) - l * 1. - f * .3)[None])[0], (F, 4))
E.shot((-3.50, .98, .62), (-1.98, .10, .10), 46, {"arturo": (p, None)}, {"Maletin": (M, q)}, (), 1.0, [light((-3.0, 1.9, 1.0), NEU, .85, 4.5)], shake=0)
E.say(.1, 1.9, "Isabella: «…»"); E.write()
