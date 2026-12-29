"""La muchacha (casa de cambios, encuentro E3). Pregunta por su papá; Isabella ya sabe quién es y no se lo dice. Se va por el paso bajo nivel, por donde ella entró:
va a pasar al lado de él. Las respuestas cambian según lo que Isabella sepa (seen:arturo_dead, met:arturo); el video es la partida en que vio el cuerpo.
Uso: python3 tools/cinematics/escenas/muchacha.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *

ISA = "res://assets/characters/isabella/isabella.glb"; A = MUCHACHA; IS = (-1.45, .05); MU = (.25, .0); AG = (.75, -1.55)
VIO = "seen:arturo_dead"; CON = "met:arturo"
PARA = 2.3   # lo que dura verla pararse
E = Reel("muchacha", 24.4 + PARA + 1.3, {"muchacha": dict(model="res://assets/characters/muchacha/muchacha.glb"), "isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)}, sala="res://levels/tracks/switch_house.tscn", hide=[], cortes=[[VIO, 20.0 + PARA + 1.3]], banderas=[VIO, CON], brazos=True)
E.d["props"]["Recuerdo"] = dict(cuadro=[1.66, .57], png="recuerdo.jpg", plano=True, sombra=False, p=[0, 30, 0])   # recuerdo.py
CI = v(IS[0], 1.58, IS[1]); CM = v(MU[0], 1.57, MU[1]); f_, l_ = dir_(-90); R0 = .54; RS = .95   # sin sombras, la luz de la sala rinde menos


def isa(t, yaw, gaze, clip="f_idle_nervous_01", start=2., at=IS, **k): return look(act(ELLA, t, [(clip, start, .8, None, True)], at, yaw), ELLA, gaze, **k)
def mu(t, yaw, gaze, clip="f_idle_nervous_01", start=1.5, at=MU, eyes=None, w=.85, speed=.8, **k): return look(act(A, t, [(clip, start, speed, None, True)], at, yaw), A, gaze, eyes, w, max_head=1.0, **k)
def crouched(t, yaw, gaze, w=1.0, eyes=None, **k):
    """agachada junto a las palancas: una mano en la boca (w) y la otra en la rodilla; tirita."""
    p = mu(t, yaw, gaze, "m_crouch_idle", 1.0, AG, eyes, speed=.7, **k); f, l = dir_(yaw); p.turn(A.spine, qaxis((0, 1., 0), .010 * np.sin(t * 2 * np.pi * 6.5) * (.5 + .5 * noise(t, .5, 3))))
    hand(p, A, "L", p.P[:, A.leg["L"][1]] + f * .01 + v(0, .075, 0) - l * .02, l * .8 + v(0, -.4, 0)); palm(p, A, "L", f * .75 + v(0, -.55, 0), v(0, -1, 0) - f * .4); curl(p, A, "L", 24, 12)
    knee = p.P[:, A.leg["R"][1]] + f * .01 + v(0, .075, 0) + l * .02; hand(p, A, "R", knee, -l * .8 + v(0, -.4, 0)); palm(p, A, "R", f * .75 + v(0, -.55, 0), v(0, -1, 0) - f * .4); curl(p, A, "R", 24, 12); cover_mouth(p, w, "R", who=A); return p
def boca(p): return p.P[:, A.b.i("Bip01 MUpperLip")] + p.forward(A.head) * .012
def rumbo(p, hueso=0): f = p.forward(hueso); return np.degrees(np.unwrap(np.arctan2(f[:, 0], f[:, 2])))
def se_para(t, yaw, desde=.30, vel=.62):
    """de agachada a de pie con la captura de una persona que se levanta (CMU 69_71, cmu_clip.py): los pies no se mueven, empuja con las manos en las rodillas y las suelta."""
    s = .27 + np.maximum(0, t - desde) * vel; s = np.minimum(s, 1.13); q = gauss(s, 1.5); dt_ = [("cmu_se_para", 0., 1., None, False)]
    p0 = act(A, q, dt_, AG, 0, False); p = act(A, q, dt_, AG, np.asarray(yaw) - gauss(rumbo(p0), 3.), False); p.t = t; pies = {k: p.P[:, A.leg[k][2]].copy() for k in "LR"}; g = {k: p.G[:, A.leg[k][2]].copy() for k in "LR"}
    baja = min(x[:, 1].min() for x in pies.values()) - A.b.P0[A.leg["L"][2]][1]; f, l = dir_(-55); p.root = p.root - UP * baja; p.root[:, [0, 2]] += (v(*AG) - p.root[:, [0, 2]][0]) * (1 - ease(t, .5, 1.6))[:, None]; p.fk()
    for k, m in (("L", 1), ("R", -1)):
        a = A.leg[k]; x = many(v(AG[0], 0, AG[1]) + l * m * .085 + f * (.13 if k == "L" else .04), len(t)); x[:, 1] = np.maximum(pies[k][:, 1] - baja, A.b.P0[a[2]][1]); p.reach(a[0], a[1], a[2], x, f + UP * .35 + l * m * .10, 1.)   # las rodillas juntas: va con falda
        p.orient(a[2], qm(np.broadcast_to(qaxis((0, 1., 0), np.radians(m * 9.)), (len(t), 4)), qm(p.yawq * 0 + qaxis((0, 1., 0), np.radians(-55.)), qm(qaxis_v(np.broadcast_to([1., 0, 0], (len(t), 3)), np.arcsin(np.clip((x[:, 1] - A.b.P0[a[2]][1]) / .15, 0, .8))), np.broadcast_to(A.b.R[a[2]], (len(t), 4))))), 1.)
    return p


# 1. Isabella entra y la encuentra agachada.
t = E.time(0, 3.3); F = len(t); p = crouched(t, -55, mix(many(v(1.0, .42, .1), F), v(-2.3, 1.5, .03), ease(t, .9, 1.35)), eyes=mix(many(v(1.0, .42, .1), F), v(-2.3, 1.5, .03), ease(t, .75, .95)), seed=3); face(p, t, [], worry=.8, jaw=.03, amp=.6)
e = act(ELLA, t, [("f_walk_slow_01", .1, .62, None, False), ("f_idle_nervous_01", 4., .8, ease(t, 1.5, 2.3), True)], (0, .02), 98, False); x = -2.62 + .70 * ease(t, -1.2, 2.2); e.root[:, 0] += x - e.root[:, 0]; e.fk(); look(e, ELLA, mix(many(v(.5, 1.4, .3), F), v(AG[0], .95, AG[1]), ease(t, .8, 1.5)))
E.shot((2.55, 2.35, 1.95), (-.55, .55, -.75), 58, {"muchacha": (p, None), "isabella": (e, her_face(t, [], (2.1,), fear=.3 * ease(t, .9, 1.3)))}, None, (), R0, [light((.6, 2.0, -.3), CAL, .4, 3.5, solo=True)], to_cam=(2.45, 2.25, 1.80), to_fov=54, toca={("muchacha", "R"): boca(p)}, leo=[[-1.6, 0, -.35], -136.8, "", [0.0, 1.4, 0.0]])
E.cue(0, "hush", E.d["length"] + 3); E.cue(.05, "door_close", -12, [-3., 1., 0]); E.cue(.45, "step_wood", -11, [-2.5, 0, 0]); E.cue(1.15, "step_wood", -12, [-2.1, 0, 0]); E.cue(1.0, "cloth_move", -13, [.8, .5, -1.5], 1.1)

# 2. De cerca: se destapa la boca.
t = E.time(3.3, 6.5); F = len(t); un = 1 - ease(t, .35, 1.15); at_ = v(-1.45, 1.50, -.15); p = crouched(t, -50, at_, un, eyes=keys(t, [(0, at_), (1.2, at_), (1.5, v(-1.45, 1.0, -.1)), (2.1, v(-1.45, 1.0, -.1)), (2.4, at_), (4, at_)]), seed=8, jitter=.03)
face(p, t, [(.75, .3, "¡Ay!"), (1.2, .7, "¿Estái mordida?"), (2.1, .65, "¿Estái viva?")], worry=.95, brow=.35, lids=-.25, jaw=.05, blinks=(.6, 2.0), amp=.6)
E.shot((-.55, 1.02, -.62), (.72, .88, -1.55), 40, {"muchacha": (p, None)}, None, (), RS, [light((-.2, 1.6, -.5), CAL, .5, 2.8, solo=True)], to_fov=36, sin_sombra=True, shake=.5, toca={("muchacha", "R"): boca(p)}, leo=[[-.25, 0, -1.35], -176.8, "", [0.0, 1.4, 0.0]])
E.say(3.95, 6.35, "Muchacha: ¡Ay! ¿Estái mordida? ¿Estái viva?"); E.cue(3.7, "cloth_move", -14, [.7, .8, -1.5], 1.15)

# 3. Se para: se ve entero, de agachada a de pie, y da el primer paso.
t = E.time(6.5, 6.5 + PARA); F = len(t); p = se_para(t, -55); su = 1 - ease(t, .75, 1.25)
for s, m in (("L", 1), ("R", -1)):
    f, l = dir_(-55); knee = p.P[:, A.leg[s][1]] + f * .01 + v(0, .075, 0) - l * .02 * m; hand(p, A, s, knee, l * m * .8 + v(0, -.4, 0), su); palm(p, A, s, f * .75 + v(0, -.55, 0), v(0, -1, 0) - f * .4, su); curl(p, A, s, 24 - 8 * ease(t, 1., 1.5), 10)
look(p, A, mix(many(v(-1.45, 1.40, -.1), F), CI, ease(t, .4, 1.4)), w=.8, max_head=1.0); face(p, t, [], worry=.8, jaw=.05, blinks=(.35, 1.6), amp=.6)
E.shot((-1.05, 1.22, .10), (.75, .62, -1.50), 46, {"muchacha": (p, None)}, None, (), .80, [light((-.2, 2.0, -.4), CAL, .55, 3.6, solo=True)], to_cam=(-1.10, 1.34, .16), to_aim=(.72, 1.02, -1.45), sin_sombra=True, shake=.5, leo=[[-.25, 0, -1.35], -176.8, "", [0.0, 1.4, 0.0]])
E.cue(6.85, "cloth_move", -9, [.7, .8, -1.5], 1.0); E.cue(8.05, "step_wood", -13, [.7, 0, -1.4], 1.05); E.corre = PARA

# 3b. Se acerca un paso, con las manos adelante.
t = E.time(6.5, 9.5); F = len(t); ll = ease(t, -.35, .75); p = look(act(A, t, [("f_walk_slow_01", .25, .8, None, False), ("f_gestic_talk_nervous_01", 1.0, .8, ease(t, .25, .85), True)], MU, -60 - 30 * ll, False), A, CI, None, .85, max_head=1.0, seed=12); p.root[:, 0] = MU[0] + .20 * (1 - ll) + gauss(p.root[:, 0] - p.root[:, 0].mean(), 6.) * .3; p.root[:, 2] = MU[1] - .62 * (1 - ll); p.fk(); ab = ease(t, 1.7, 2.6)
for s, k in (("L", 1), ("R", -1)):
    sh = p.P[:, A.arm[s][0]]; hand(p, A, s, sh + f_ * .30 + l_ * k * .06 + v(0, -.20, 0) - UP * (.10 * ab)[:, None] + sway(t, .008, 20 + k, 1.3), l_ * k * .5 + v(0, -1, 0) - f_ * .3); palm(p, A, s, unit(v(0, .9, 0) + f_ * .45), f_ - UP * .15); curl(p, A, s, 12 + 5 * noise(t, .9, 30 + k), 6)
face(p, t, [(.15, .8, "Vengo de Buin."), (1.1, .7, "No bajes allá."), (2.0, .6, "Los cuentan.")], worry=.7, jaw=.05, blinks=(1.0, 1.9), amp=.6)
E.shot((-2.18, 1.62, .52), (.2, 1.18, -.12), 44, {"muchacha": (p, None), "isabella": (isa(t, 90, CM, start=8.), her_face(t))}, None, (), RS, [light((-.8, 2.0, .5), CAL, .75, 3.4, solo=True)], to_fov=41, sin_sombra=True)
E.say(6.6, 9.35, "Muchacha: Vengo de Buin. No bajes allá. Los cuentan.")

# 4. El caballero de terno gris.
t = E.time(9.5, 12.2); F = len(t); p = mu(t, -84, CI, "f_gestic_talk_nervous_01", 5.0, seed=16); up = ease(t, .1, .7); sh = p.P[:, A.arm["R"][0]]
hand(p, A, "R", sh + f_ * .33 + l_ * .02 + v(0, -.20, 0) + UP * (.045 * ease(t, .5, 1.0) * (1 - ease(t, 1.4, 2.0)))[:, None] + sway(t, .006, 40, 1.), -l_ * .5 + v(0, -1, 0), up); palm(p, A, "R", f_ * .9 - l_ * .25 + v(0, .15, 0), v(0, 1, 0) + l_ * .25, up); curl(p, A, "R", 16, 6, w=up)
face(p, t, [(.15, 1.3, "¿Viste a un caballero de terno gris?"), (1.65, .7, "Con maletín.")], worry=.55, brow=.25, jaw=.04, blinks=(1.55,), amp=.6)
E.shot((-.80, 1.60, .38), (.27, 1.455, -.02), 42, {"muchacha": (p, None)}, None, (), RS, [light((-.5, 1.95, .5), CAL, .72, 2.8, solo=True)], to_fov=39, sin_sombra=True)
E.say(9.6, 12.05, "Muchacha: ¿Viste a un caballero de terno gris? Con maletín.")

# 5. Isabella sabe, y no le dice. Con el cuerpo visto: lo recuerda un segundo y baja los ojos. Sin eso, le contesta lo que sepa.
def calla(t):
    dw = v(-.35, .95, .10); hd_ = ease(t, .55, 1.1); return isa(t, 86, mix(many(CM, len(t)), dw, .75 * hd_), start=4., eyes_at=keys(t, [(0, CM), (.45, CM), (.7, dw), (4, dw)])), her_face(t, [], (.55, 2.45), cry=.10 + .50 * ease(t, .5, 1.2), fear=.10)
CAM5 = ((-.68, 1.55, -.30), (-1.46, 1.53, .05)); L5 = [light((-.7, 1.95, -.3), CAL, .4, 2.6, solo=True)]
t = E.time(12.2, 13.25); E.shot(*CAM5, 35, {"cerca": calla(t)}, None, (), RS, L5, to_fov=34, sin_sombra=True, si=VIO, sale=("muchacha",))
t = E.time(13.25, 14.15); E.shot((0, 30, 1.0), (0, 30, 0), 40, None, None, ["Recuerdo"], .0, to_cam=(.012, 30.004, .955), shake=.15, si=VIO)
t = E.time(14.15, 15.2); E.shot(*CAM5, 33, {"cerca": calla(t + 1.95)}, None, (), RS, L5, to_fov=32, sin_sombra=True, si=VIO)
t = E.time(12.21, 15.2); e = isa(t, 86, CM, start=4., eyes_at=keys(t, [(0, CM), (1.5, CM), (1.75, v(-.5, 1.3, .6)), (2.1, v(-.5, 1.3, .6)), (2.35, CM), (4, CM)]))
E.shot(*CAM5, 35, {"cerca": (e, her_face(t, [(.4, 2.0, "Se fue por la vía. Te anda buscando.")], (.25, 1.6, 2.7), doubt=.25, cry=.12))}, None, (), RS, L5, to_fov=32, sin_sombra=True, no=VIO)
E.say(12.6, 15.0, "Isabella: «No he visto a nadie así.»", (VIO, "Isabella: «…»"), (CON, "Isabella: «Se fue por la vía. Te anda buscando.»"))

# 6. Se acomoda la correa: todavía lo espera.
t = E.time(15.2, 17.7); p = mu(t, -92, CI, "f_idle_breathe_01", 1.0, seed=22); go = ease(t, -.6, .30); c = p.P[:, A.arm["L"][0]]; hand(p, A, "L", c + f_ * .150 - l_ * .022 + v(0, -.135, 0) + UP * (.03 * ease(t, .5, .9))[:, None], l_ * .5 + v(0, -1, 0), go); palm(p, A, "L", v(0, .92, 0) - l_ * .38, -f_, go); curl(p, A, "L", 62, 20, w=go); thumb(p, A, "L", (16, -6, 20, 20, 26), go)
face(p, t, [(.15, .6, "Es mi papá."), (.95, 1.3, "Me debe estar esperando en Paine.")], worry=.4, brow=.15, jaw=.03, blinks=(.8, 2.3), amp=.6)
E.shot((-1.75, 1.63, .45), (.26, 1.40, -.02), 30, {"muchacha": (p, None), "isabella": (isa(t, 90, CM, start=12.), her_face(t))}, None, (), RS, [light((-.5, 1.95, .5), CAL, .72, 2.8, solo=True)], to_fov=28, sin_sombra=True)
E.say(15.3, 17.55, "Muchacha: Es mi papá. Me debe estar esperando en Paine.", (VIO, "Muchacha: Es mi papá. Me debe estar esperando en Paine."), (CON, "Muchacha: Es mi papá. Si anda por la vía, me lo topo.")); E.cue(15.35, "cloth_move", -16, [.2, 1.2, 0], 1.1)

# 7. Desde la puerta: pasa por su lado, viene hacia la cámara y sale de cuadro caminando. Isabella, de espaldas, no se da vuelta. Se oye que abre, sale y cierra.
CAM7 = ((.02, 1.56, -.62), (-1.75, 1.42, .26)); L7 = [light((-.6, 1.95, -.5), CAL, .55, 3., solo=True)]; SALE = 1.3
t = E.time(17.7, 20.0 + SALE); F = len(t); p = camina(A, t, "f_walk_slow_01", .02, .93, (-.45, .66), -90); look(p, A, v(-3.9, 1.45, .55), w=.8); face(p, t, [], worry=.35, jaw=.03, blinks=(.7, 1.9), amp=.5)
e = isa(t, 84, mix(many(CM, F), v(-.3, .75, .15), ease(t, 1.1, 2.1) * .5), start=17., w=.75)
E.shot((-2.86, 1.50, -.20), (-1.40, 1.36, .56), 44, {"muchacha": (p, None), "isabella": (e, None)}, None, (), RS, [light((-2.2, 2.0, .2), CAL, .60, 3.2, solo=True)], to_fov=41, sin_sombra=True)
for k in range(4): E.cue(17.95 + k * .56, "step_wood", -11 + k * .8, [-.8 - k * .5, 0, .6 - .08 * k], 1.05)
E.cue(20.1, "door", -9, [-3., 1., 0], 1.0); E.cue(20.65, "step_wood", -15, [-3.1, 0, 0], 1.05); E.cue(21.05, "door_close", -8, [-3., 1., 0]); E.corre = PARA + SALE

# 8. Ya sola: lo dice en voz baja, para nadie.
t = E.time(20.0, 24.4); F = len(t); fl = v(-.45, .85, .1); dr = v(-1.2, 1.35, 1.6); tw = ease(t, .35, .95) * (1 - ease(t, 2.35, 2.95)); e = isa(t, 84, mix(many(fl, F), dr, .55 * tw), start=20., eyes_at=mix(many(fl, F), dr, ease(t, .2, .5) * (1 - ease(t, 2.2, 2.45))), w=.8)
E.shot(CAM7[0], CAM7[1], 42, {"cerca": (e, her_face(t, [(.95, 1.35, "Va a pasar al lado de él."), (2.65, 1.1, "No supe decírselo.")], (.3, 2.3, 3.9), cry=.5, shut=.55 * ease(t, 3.95, 4.3)))}, None, (), RS, L7, to_cam=(-.30, 1.56, -.50), to_aim=(-1.55, 1.49, .10), to_fov=34, sin_sombra=True, si=VIO, sale=("muchacha",))
E.say(20.85, 24.1, "Isabella: «Va a pasar al lado de él. No supe decírselo.»", si=VIO)
E.cue(20.9, "hush", 5)
# Música: en «Es mi papá» entra la misma frase que sonó con don Arturo; la siguiente cae en «Va a pasar al lado de él».
E.music("explore_day", 3, 0., [3.4, -60], [5.5, 0], [16.4, 0], [18, -60])
E.music("leo", 7, 4.6, [16.2, -60], [17.4, 1], [28, 1])
E.write()
