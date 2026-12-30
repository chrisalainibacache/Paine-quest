"""«Cumplí» (bodega). El cabo Fuentes, mordido, pregunta por su teniente, deja un recado y entrega la escopeta. Después se queda quieto.
Uso: python3 tools/cinematics/escenas/cumpli.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *

ISA = "res://assets/characters/isabella/isabella.glb"
E = Reel("cumpli", 30.0, {
    "fuentes": dict(model="res://assets/characters/milicia/fuentes.glb", skins=dict(fuentes_body="fuentes_body.jpg", fuentes_head="fuentes_head.jpg")),
    "isabella": dict(model=ISA, close_up=True), "cerca": dict(model=ISA, close_up=True, hands=["isabella", "cerca"])},
    dict(Escopeta=dict(escena="res://assets/weapons/shotgun.glb"), Charco=dict(cuadro=[1.0, 1.0], png="sangre.png", alfa=True, p=[-3.0, .012, -.80], rot=[-90, 0, 20], rug=.25, sombra=False)),
    sala="res://levels/station/storeroom.tscn")
F0 = (-3.22, -.95); Y = 80; f0, l0 = dir_(Y); A = FUENTES; HF = v(-3.12, .84, -.90)   # cabeza de Fuentes


def fuentes(t, gaze, neck=1.0, low=0.0, floor=0.0, jaw=.16, lids=.32, lines=(), left=None, w=.8, eyes=None, dead=None, seed=3, pain=.5):
    """neck/low/floor: cuánto tiene la mano derecha en el cuello, abajo mostrando la herida, o caída en el suelo."""
    F = len(t); p = seated(A, t, F0, Y, breath=.030 * (1 if dead is None else 1 - dead), rate=.85); dead = np.zeros(F) if dead is None else dead; one = np.ones(F)
    look(p, A, gaze, eyes, w * (1 - dead), max_head=.9, seed=seed, jitter=.012)
    nk = p.b.i("Bip01 Neck"); p.turn(nk, qaxis(tuple(l0), .62 * dead)); p.turn(p.b.i("Bip01 Head"), qaxis(tuple(f0), -.30 * dead)); p.turn(A.head, qaxis(tuple(f0), .03 * noise(t, .4, seed) * (1 - dead)))
    c = p.P[:, A.head] + v(0, -.055, 0) - l0 * .075 + f0 * .035; low = low * one; floor = floor * one; n_ = np.clip(1 - low - floor, 0, 1)[:, None]; low = low[:, None]; fl = floor[:, None]
    goal = (c + f0 * .045 - l0 * .055 + v(0, -.07, 0)) * n_ + (c + f0 * .27 - l0 * .06 + v(0, -.20, 0)) * low + (v(F0[0], .055, F0[1]) + f0 * .20 - l0 * .40) * fl
    hand(p, A, "R", goal + sway(t, .003, seed, .8) * (1 - fl), -l0 + v(0, -.8, 0) * (1 - fl) + f0 * .4 * n_ + (v(0, .5, 0) - f0 * .3) * fl)
    palm(p, A, "R", (v(0, .75, 0) - f0 * .55 + l0 * .05) * n_ + (v(0, .6, 0) + f0 * .5 + l0 * .5) * low + (f0 * .6 - l0 * .6) * fl, (l0 * .85 - f0 * .35) * n_ + (-f0 * .7 + v(0, .45, 0) - l0 * .2) * low + v(0, 1, 0) * fl)
    curl(p, A, "R", 14 * n_[:, 0] + 26 * low[:, 0] + 30 * floor, 10 * n_[:, 0] + 15 * low[:, 0] + 15 * floor)
    if left is None: hand(p, A, "L", v(F0[0], .055, F0[1]) + f0 * .30 + l0 * .40, l0 + v(0, .4, 0)); palm(p, A, "L", f0 * .8 + l0 * .2, v(0, -1, 0)); curl(p, A, "L", 22)
    else: left(p)
    face(p, t, lines, worry=.7 * (1 - dead), brow=.1, pain=pain * (.75 + .25 * noise(t, .5, seed)) * (1 - dead), jaw=np.maximum(jaw * .7 + .05 * np.sin(t * 2 * np.pi * .85), .34 * dead), lids=np.clip(lids * one + (.95 - lids) * dead, 0, 1), seed=seed, blinks=() if dead.max() == 0 else (.5,)); return p, None


def gun(ref, direction, F): return many(ref, F), np.broadcast_to(along(np.broadcast_to(v(*direction), (F, 3)), v(0, 1, 0)), (F, 4))
def ground(t): F = len(t); d = unit(v(-.25, 0, -1)); return {"Escopeta": (many(v(-2.55, .035, -1.10), F), np.broadcast_to(along(d[None], v(1, .12, 0)), (F, 4)))}
def isa(t, at, yaw, gaze, clip="f_idle_nervous_01", start=2., **k): e = act(ELLA, t, [(clip, start, .8, None, True)], at, yaw); return look(e, ELLA, gaze, **k)
FILL = light((-1.7, 1.7, .2), CAL, 1.1, 4.5, solo=True); R0 = .7

# 1. Fuentes contra la pared; ella no se acerca.
t = E.time(0, 4.5); F = len(t); fr, lf = dir_(205); e = isa(t, (-2.27, .90), 205, HF, start=4.); step(e, ELLA, (-fr * .30)[[0, 2]], .95, "R"); lean(e, ELLA, 8 * (1 - ease(t, .75, 1.2))); look(e, ELLA, HF)
sh = e.P[:, ELLA.arm["R"][0]]; back = ease(t, .75, 1.25)[:, None]; rest_ = ease(t, 3.2, 4.4)[:, None]   # iba a ayudarlo: la mano se le queda a medio camino
hand(e, ELLA, "R", (sh + fr * .40 + v(0, -.24, 0)) * (1 - back) + (sh + fr * .27 - lf * .03 + v(0, -.16 - .0, 0) + sway(t, .004, 71, 1.2)) * back - UP * .10 * rest_, -lf + v(0, -1, 0)); palm(e, ELLA, "R", (fr + v(0, -.15, 0) + lf * .15) * (1 - back) + (v(0, .95, 0) + fr * .40) * back, (v(0, -1, 0) + lf * .4) * (1 - back) + (fr * .9 - v(0, .35, 0)) * back); curl(e, ELLA, "R", 16 + 8 * noise(t, .7, 72), 8)
p = fuentes(t, v(-2.2, 1.5, 1.2), lines=[(.7, 3.1, "No me toque, señorita. Me mordieron en el andén.")], w=.8 * ease(t, .1, .6), lids=.62 - .30 * ease(t, .1, .5))
E.shot((.85, 1.62, -1.45), (-2.62, .74, -.12), 44, {"fuentes": p, "isabella": (e, her_face(t, [], (1.4, 3.6), fear=.15 + .55 * ease(t, .7, 1.0), doubt=.3 * ease(t, 2.4, 3.2)))}, ground(t), ["Charco"], R0, [FILL], to_cam=(.45, 1.58, -1.32), to_fov=42)
E.say(.55, 4.92, "Fuentes: No me toque, señorita. Me mordieron en el andén.")
E.cue(0, "hush", E.d["length"] + 3); E.cue(.05, "breath_man", 0, [-3.1, .8, -.9]); E.cue(2.6, "drip", -14, [-2.9, .1, -.7])

# 2. Saca la mano: la mordida del cuello.
t = E.time(4.5, 8.3); low = ease(t, .15, .95) * (1 - ease(t, 3.0, 3.75)); p = fuentes(t, v(-2.3, 1.15, .4), low=low, lines=[(.75, 2.6, "Ya ni me miran, ¿cachó? Saben que soy de ellos.")], lids=.25, w=.55, eyes=keys(t, [(0, v(-2.3, 1.2, .5)), (.5, v(-2.5, .6, -.3)), (1.2, v(-2.5, .6, -.3)), (1.7, v(-2.3, 1.2, .5)), (4, v(-2.3, 1.2, .5))]), seed=9)
E.shot((-2.35, .88, -.02), (-3.08, .80, -.84), 34, {"fuentes": p}, None, ["Charco"], R0, [light((-2.2, 1.35, .3), CAL, 1.3, 3.5, solo=True)], to_cam=(-2.42, .88, -.10), to_fov=31)
E.say(4.95, 9.37, "Fuentes: Ya ni me miran, ¿cachó? Saben que soy de ellos.")
E.cue(4.9, "breath_man", -1, [-3.1, .8, -.9]); E.cue(6.3, "groan_far", -17, [3.5, 1.2, 4.5]); E.cue(5.4, "drip", -12, [-2.9, .1, -.7])

# 3. Ella se agacha para quedar a su altura.
def crouched(t, at, yaw, gaze, down, hands=True, w=.9, **k):
    e = act(ELLA, t, [("f_idle_breathe_01", 1., .5, None, True), ("m_crouch_idle", 1., .5, down, True)], at, yaw); fr, lf = dir_(yaw); e = look(lean(e, ELLA, -16 * np.clip(down, 0, 1)), ELLA, gaze, w=w, **k)
    if hands:
        for s, m in (("L", 1), ("R", -1)):
            kn = e.P[:, ELLA.leg[s][1]]; hand(e, ELLA, s, kn + v(0, .075, 0) - fr * .02, lf * m + v(0, -.3, 0) - fr * .4, down); palm(e, ELLA, s, fr * .8 + v(0, -.45, 0) - lf * .35 * m, v(0, -1, 0) - fr * .3, down); curl(e, ELLA, s, 22, w=down)
    return e
t = E.time(8.3, 14.9); down = ease(t, -1.7, .6); hd = v(-2.42, .98, -.42); e = crouched(t, (-2.30, -.40), 238, HF + v(0, .02, 0), down, seed=11); e.turn(ELLA.head, qaxis((0, 1., 0), .20 * np.sin((t - 2.15) * 7.2) * ease(t, 2.1, 2.35) * (1 - ease(t, 2.95, 3.2))))   # dice que no con la cabeza
p = fuentes(t, hd, lines=[(.95, 1.2, "¿La mandó mi teniente?"), (4.55, 1.7, "Mi sargento, Rojas, quedó en el tren volcado.")], seed=15, eyes=keys(t, [(0, hd), (4.2, hd), (4.6, v(-2.2, .5, -.2)), (6.2, v(-2.3, .7, -.3)), (6.7, v(-2.3, .7, -.3))]))
E.shot((-3.02, 1.05, .98), (-2.62, .76, -.62), 45, {"fuentes": p, "isabella": (e, her_face(t, [(2.55, 1.35, "No. Busco a mi hermana.")], (.5, 2.3, 5.2), firm=.2 * (1 - ease(t, 2.4, 2.9)), cry=.1 + .4 * ease(t, 2.6, 3.2)))}, ground(t), ["Charco"], R0, [light((-2.5, 1.5, .8), CAL, 1.1, 4, solo=True)], to_cam=(-2.98, 1.02, .88), to_fov=43, pack=[.03, .06, 8])
E.say(9.4, 10.9, "Fuentes: ¿La mandó mi teniente?"); E.say(10.95, 12.42, "Isabella: «No. Busco a mi hermana.»"); E.say(12.45, 15.55, "Fuentes: Mi sargento, Rojas, quedó en el tren volcado.")
E.cue(8.35, "cloth_move", -14, [-2.3, .5, -.4])

# 4. Su cara: el recado.
t = E.time(14.9, 18.8); p = fuentes(t, v(-2.42, .98, -.42), lines=[(.2, 1.65, "Si lo ve, dígale que llegué a Paine."), (2.75, .8, "Que cumplí.")], lids=.30 + .3 * ease(t, 1.9, 2.1) * (1 - ease(t, 2.5, 2.7)), pain=.45 + .5 * ease(t, 1.8, 2.0) * (1 - ease(t, 2.4, 2.8)), w=.75, seed=21, eyes=keys(t, [(0, v(-2.42, 1.0, -.42)), (1.8, v(-2.42, 1.0, -.42)), (2.05, v(-2.6, .55, -.45)), (2.5, v(-2.6, .55, -.45)), (2.7, v(-2.42, 1.0, -.42)), (4.2, v(-2.42, 1.0, -.42))]))
E.shot((-2.44, .92, -.12), (-3.10, .84, -.87), 29, {"fuentes": p}, None, ["Charco"], R0, [light((-2.2, 1.35, .3), CAL, 1.25, 3.5, solo=True)], to_fov=26)
E.say(15.6, 19.1, "Fuentes: Si lo ve, dígale que llegué a Paine. Que cumplí.")

# 5. Ella le promete; él le pasa la escopeta, con la culata hacia ella.
t = E.time(18.8, 25); F = len(t); D = unit(v(-.66, .16, -.72)); O = keys(t, [(0, v(-2.74, .40, -.80)), (1.7, v(-2.74, .40, -.80)), (3.0, v(-2.52, .60, -.60)), (3.9, v(-2.52, .60, -.60)), (5.2, v(-2.40, .66, -.52)), (7, v(-2.40, .66, -.52))]) + sway(t, .003, 30, .9)
S1 = unit(np.cross(D, UP)); give = 1 - ease(t, 4.0, 5.2)
def left(p):
    rest_ = v(F0[0], .055, F0[1]) + f0 * .30 + l0 * .40; g = O + D * .42 + v(-.035, -.055, 0); hand(p, A, "L", mix(many(rest_, F), g, give), mix(many(l0 + v(0, .4, 0), F), many(v(0, -1, -.6), F), give)); palm(p, A, "L", mix(many(f0 * .8 + l0 * .2, F), many(v(.6, .35, -.35), F), give), mix(many(v(0, -1, 0), F), many(v(.3, .8, .3), F), give)); curl(p, A, "L", 22 * (1 - give) + 50 * give, 11 + 14 * give)
p = fuentes(t, v(-2.40, 1.0, -.40), left=left, lids=.3, lines=[(2.05, 3.3, "Tome la escopeta. Le quedan cinco. A la cabeza, si me paro.")], seed=33, eyes=keys(t, [(0, v(-2.4, 1., -.4)), (1.6, v(-2.4, 1., -.4)), (2.0, v(-2.5, .5, -.6)), (2.9, v(-2.4, 1., -.4)), (7, v(-2.4, 1., -.4))]))
take = ease(t, 2.5, 3.5); takeL = ease(t, 3.3, 4.2); ey = mix(many(HF, F), O + D * .1, np.clip(ease(t, 2.0, 2.5) - ease(t, 4.6, 5.0), 0, 1)); e = crouched(t, (-2.20, -.35), 240, HF, np.ones(F), eyes_at=ey, w=.85, seed=36); fr, lf = dir_(240)
hold(e, ELLA, "R", O - D * .085 + v(0, -.012, 0), D * .55 + v(0, -.75, 0) - S1 * .25, -S1 + v(0, .15, 0), v(.6, -.6, -.6), take, 58)   # la garganta de la culata
hold(e, ELLA, "L", O + D * .17 + v(0, -.012, 0), S1 * .9 + D * .30, v(0, 1, 0) + S1 * .15, v(.2, -1, .9), takeL, 50, .022)
E.shot((-3.05, 1.10, .80), (-2.60, .76, -.62), 47, {"fuentes": p, "cerca": (e, her_face(t, [(.3, 1.1, "Se lo digo, cabo.")], (1.8, 4.7), cry=.5 - .2 * ease(t, 1.9, 2.6), fear=.15 + .3 * ease(t, 4.2, 4.8)))}, {"Escopeta": gun(O, D, F)}, ["Charco"], R0, [light((-2.5, 1.5, .7), CAL, 1.1, 4, solo=True)], to_cam=(-3.00, 1.06, .70), to_fov=44, pack=[.05, .06, 9])
E.say(19.1, 20.6, "Isabella: «Se lo digo, cabo.»"); E.say(20.7, 26.15, "Fuentes: Tome la escopeta. Le quedan cinco. A la cabeza, si me paro.")
E.cue(20.55, "weapon_equip", -13, [-2.6, .5, -.7], .85); E.cue(23.3, "weapon_equip", -9, [-2.4, .7, -.5])

# 6. Deja de respirar.
t = E.time(25, 26.9); dead = ease(t, .45, 1.45); p = fuentes(t, v(-2.42, 1.0, -.42), lids=.42, jaw=.2, w=.75, dead=dead, floor=ease(t, .75, 1.45), seed=41)
E.shot((-2.44, .92, -.12), (-3.10, .80, -.87), 30, {"fuentes": p}, None, ["Charco"], R0 * .9, [light((-2.2, 1.35, .3), CAL, 1.2, 3.5, solo=True)])
E.cue(25.05, "breath_man", 2, [-3.1, .8, -.9], .95); E.cue(26, "cloth_move", -13, [-3.1, .6, -.9], .8)

# 7. Se queda un momento más agachada, mirándolo; recién después se para. Desde arriba, igual que al volver el control.
t = E.time(26.9, 30.0); F = len(t); p = fuentes(t, v(-2.55, .10, -.75), floor=1.0, dead=np.ones(F), lids=.95, w=1.0, seed=44); down = 1 - ease(t, .75, 1.85); e = crouched(t, (-2.20, -.35), 240, HF, down, hands=False, w=.85, seed=36); lean(e, ELLA, 9 * np.sin(np.pi * (1 - down))); fr, lf = dir_(240)
O = e.P[:, ELLA.spine] + fr * .25 - lf * .06 + v(0, -.24, 0) + sway(t, .004, 50, .6); D = unit(lf * .70 + fr * .42 + v(0, -.42, 0)); S1 = unit(np.cross(D, UP))
hold(e, ELLA, "R", O - D * .085 + v(0, -.012, 0), D * .55 + v(0, -.75, 0) - S1 * .25, -S1 + v(0, .15, 0), -lf * .8 + v(0, -1, 0), 1., 58); hold(e, ELLA, "L", O + D * .30 + v(0, -.010, 0), S1 * .9 + D * .3, v(0, 1, 0) + S1 * .15, lf * .8 + v(0, -1, 0), 1., 50, .022); look(e, ELLA, HF, w=.85)
E.shot((.40, 2.05, -1.55), (-2.50, .82, -.42), 47, {"fuentes": p, "isabella": (e, her_face(t, [], (1.1,), cry=.7, shut=.8 * ease(t, .15, .3) * (1 - ease(t, .5, .7))))}, {"Escopeta": gun(O, D, F)}, ["Charco"], R0, [FILL], to_fov=45, pack=[.04, .05, 7])
E.cue(27.9, "cloth_move", -13, [-2.2, .6, -.4]); E.cue(28.6, "drip", -10, [-2.9, .1, -.7])
# Música: «Heartbreaking» hasta su última respiración (25,1). Después, solo la gotera.
E.music("leo", 7, 29., [0, -60], [2, 0], [5.5, 3], [20.5, 3], [21, 0], [24.6, 0], [25.5, -60])
E.write()
