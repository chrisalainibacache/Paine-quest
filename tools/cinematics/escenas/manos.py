"""«Las manos» (andén sur). Isabella lee a Paz; un infectado se le viene por detrás y lo bota un disparo que no es de ella. Aparece Salinas.
Uso: python3 tools/cinematics/escenas/manos.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image, ImageDraw, ImageFont

ISA = "res://assets/characters/isabella/isabella.glb"; SAL = "res://assets/characters/salinas/salinas.glb"; A = TENIENTE
E = Reel("manos", 31.4, {
    "primera": dict(model=ISA, without=["Cara"], hands=["isabella", "primera"]), "isabella": dict(model=ISA, close_up=True), "cerca": dict(model=ISA, close_up=True, hands=["isabella", "cerca"]),
    "salinas": dict(model=SAL), "escribe": dict(model=SAL, hands=["salinas", "cerca"])}, sala="res://levels/station/south_platform.tscn", infected=dict(kind="infected_laborer"), banderas=["talked:fuentes"], hide=["Interactables/Typewriter", "Walls/EastTunnelPortal/EndGlow"], brazos=True)
P = E.d["props"]; IS = (-2.1, 1.0); R0 = .75; ANT = quat(qaxis(v(1., 0, 0), np.radians(90.)))

# ---- pantalla, linterna, libreta ----
tl.mensajes("00:31", 8, None, "última vez 00:29", [("<", "NO vengas a Alameda"), ("h", "00:29"), (">", "Ya voy caminando, tonta"), ("x", "No enviado")], pie="Sin señal").save(E.out + "/paz.png")
y, x = np.mgrid[-1:1:256j, -1:1:256j]; r = np.hypot(x, y); a = np.clip(np.exp(-(r / .10) ** 2) + .42 * np.exp(-(r / .30) ** 2) + .22 * np.exp(-np.abs(y) / .012) * np.clip(1 - np.abs(x), 0, 1) ** 2 + .10 * np.clip(1 - r, 0, 1) ** 2, 0, 1) * np.clip((1 - r) * 6, 0, 1)
Image.fromarray(np.dstack([np.full((256, 256), 255.), np.full((256, 256), 244.), np.full((256, 256), 220.), a * 255]).astype("u1")).save(E.out + "/brillo.png")
FONT = ImageFont.truetype(REPO + "/assets/fonts/PatrickHand.ttf", 62); INK = (52, 50, 56)
im = Image.new("RGB", (1024, 1400), (206, 196, 168)); d = ImageDraw.Draw(im); R = np.random.RandomState(4)
for i in range(18): d.line((0, 120 + i * 70, 1024, 122 + i * 70), fill=(150, 166, 190), width=3)
d.line((150, 0, 150, 1400), fill=(176, 96, 92), width=4)
for i, (n, s, k) in enumerate([("196", "Berta Jara", 1), ("197", "C. Lillo", 0), ("198", "J. Vidal", 1), ("199", "Una guagua", 0), ("200", "E. Pinto", 1), ("201", "J. Reyes", 0), ("202", "M. Fuentealba", 0), ("203", "R. Silva", 1), ("204", "J. Aguilera", 0), ("205", "T. Cáceres", 0), ("206", "Sra. Aguilera", 1), ("207", "P. Donoso", 0), ("208", "N. Riquelme", 0), ("209", "L. Vergara", 1), ("210", "H. Donoso", 0), ("211", "", 0)]):
    yy = 52 + i * 70; d.text((34 + R.randint(-4, 5), yy), n, font=FONT, fill=INK); xx = 182 + R.randint(-6, 14); d.text((xx, yy + R.randint(-3, 4)), s, font=FONT, fill=INK); w = d.textlength(s, font=FONT)
    if k: d.line((xx - 12, yy + 42 + R.randint(-6, 6), xx + w + 14, yy + 38 + R.randint(-6, 6)), fill=(46, 44, 52), width=7)
NAME = "Isabella"; X0, Y0 = 186, 52 + 15 * 70; im.save(E.out + "/libreta_0.png"); ends = [0.]
for k in range(1, 9): z = im.copy(); q = ImageDraw.Draw(z); q.text((X0, Y0), NAME[:k], font=FONT, fill=INK); z.save(E.out + f"/libreta_{k}.png"); ends.append(q.textlength(NAME[:k], font=FONT))
P["Telefono"] = dict(telefono="paz.png")
P["FusilEspalda"] = FUSIL_ESPALDA
P["Fusil"] = dict(escena="res://assets/weapons/assault_rifle.glb")
P["Linterna"] = dict(piezas=[dict(cil=[.022, .018, .14], rot=[90, 0, 0], p=[0, 0, 0], col=[.05, .05, .05]), dict(cil=[.020, .020, .004], rot=[90, 0, 0], p=[0, 0, .071], col=[1., .97, .88], plano=True)])
P["Brillo"] = dict(cuadro=[2.0, 2.0], png="brillo.png", suma=True, plano=True, mira_camara=True, sombra=False)
P["BrilloChico"] = dict(cuadro=[.45, .45], png="brillo.png", suma=True, plano=True, mira_camara=True, sombra=False)
P["Chorro"] = dict(cuadro=[.75, .75], png="chorro.png", alfa=True, mira_camara=True, sombra=False)
P["Libreta"] = dict(piezas=[dict(caja=[.118, .160, .010], col=[.07, .06, .055], p=[0, 0, -.008])])
P["Hoja"] = dict(cuadro=[.110, .152], png="libreta_0.png", rug=.95, sombra=False)
# Lápiz: cuerpo amarillo, cono de madera y punta de grafito. El origen es la punta; el cuerpo va hacia +Y.
P["Lapiz"] = dict(piezas=[dict(cil=[.0036, .0036, .118], p=[0, .079, 0], col=[.62, .40, .08], rug=.45), dict(cil=[.0036, .0011, .014], p=[0, .013, 0], col=[.72, .55, .36]), dict(cil=[.0011, .0002, .006], p=[0, .003, 0], col=[.05, .05, .055], rug=.4), dict(cil=[.0037, .0037, .008], p=[0, .142, 0], col=[.55, .53, .48], met=.6, rug=.4), dict(cil=[.0035, .0035, .010], p=[0, .151, 0], col=[.55, .22, .20])])


def still(p, F): return many(p, F), np.broadcast_to([1., 0, 0, 0], (F, 4))
def isa(t, yaw, gaze, clip="f_idle_nervous_01", start=2., at=IS, **k): return look(act(ELLA, t, [(clip, start, .8, None, True)], at, yaw), ELLA, gaze, **k)
def brillo(e, r=1.3): return dict(en="Telefono", p=[0, 0, .10], c=[.95, .80, .58], e=e, r=r, esp=.05)
def sal(t, yaw, gaze, clip="m_idle_neutral_03", start=1.5, at=(1.75, .62), eyes=None, w=.9, speed=.8, loop=True, plant=True, extra=(), **k): return look(act(A, t, [(clip, start, speed, None, loop)] + list(extra), at, yaw, plant), A, gaze, eyes, w, max_head=1.0, **k)

# 1. En primera persona: lo que le escribió Paz.
t = E.time(0, 2.7); e = isa(t, 80, v(-1.6, 1.1, .9), w=.7); vis = v(-.80, .42, .10); c, U, N = in_hand(e, v(-1.70, 1.34, .92) + sway(t, .0035, 3, .35), vis + sway(t, .012, 8, .3)); o = c[0] + N[0] * .35
E.shot(o, o - N[0], 35, {"primera": (e, None)}, {"Telefono": pose_of(c, U, N)}, (), R0, [brillo(.05)], to_fov=32.5, shake=.5, tiene={"Telefono": ("primera", "R")}, screens=[[0, "Telefono", "paz.png"]])
E.cue(0, "hush", E.d["length"] + 3); E.cue(.25, "phone_buzz", -13); E.cue(.25, "vibrate", 200); E.cue(1.75, "step_concrete", -21, [-4.2, 0, 3.4], .85)

# 2. No ve al que viene detrás.
def walker(t, p0, p1, yaw): F = len(t); w = np.clip(t / t[-1], 0, 1); return {"Infectado": (mix(many(v(*p0), F), v(*p1), w), np.broadcast_to(qaxis((0, 1., 0), np.radians(yaw)), (F, 4)))}
t = E.time(2.7, 5.0); down = ease(t, 1.5, 2.1); e = isa(t, 80, v(-1.6, 1.1, .9), start=5., w=.7, eyes_at=mix(many(v(-1.68, 1.24, .96), len(t)), v(-.6, 1.4, 1.0), down)); c, U, N = in_hand(e, v(-1.70, 1.24, .96) + sway(t, .004, 4, .4), v(-.75, .50, 0))
E.shot((.15, 1.50, .55), (-2.35, 1.22, 1.28), 36, {"isabella": (e, her_face(t, [], (.8,), fear=.1 + .2 * down))}, {"Telefono": pose_of(c, U, N), **walker(t, (-4.15, 0, 2.62), (-3.05, 0, 1.92), 117)}, (), R0, [brillo(.18)], to_cam=(.02, 1.50, .60), to_fov=34, infected=dict(clip="z/Zombie_Walk_Fwd", loop=True, speed=.95, **{"from": .2}), tiene={"Telefono": ("isabella", "R")}, screens=[[0, "Telefono", "paz.png"]])
E.cue(2.95, "groan_far", -12, [-3.8, 1.5, 2.4]); E.cue(3.35, "step_concrete", -13, [-3.6, 0, 2.3], .85); E.cue(4.0, "step_concrete", -10, [-3.4, 0, 2.1], .8); E.cue(4.6, "groan_short", -5, [-3.1, 1.5, 1.9])

# 3. Un disparo que no es de ella lo bota.
t = E.time(5.0, 7.0); F = len(t); SHOT = .42; hit = ease(t, SHOT, SHOT + .12); turn = ease(t, SHOT + .55, SHOT + 1.15)
e = act(ELLA, t, [("f_idle_nervous_01", 3., .8, None, True)], IS, 118); e.turn(ELLA.spine, qaxis((0, 1., 0), -.62 * (1 - ease(t, .05, .40)))); duck = hit * (1 - .55 * ease(t, .9, 1.7)); fw, lf = dir_(118)
e.turn(ELLA.spine, qaxis(tuple(lf), .30 * duck)); look(e, ELLA, mix(many(v(-1.75, 1.5, 2.3), F), v(3.0, 1.5, .2), turn), eyes_at=mix(many(v(-2.6, 1.5, 2.1), F), v(3.0, 1.5, .2), ease(t, SHOT + .4, SHOT + .7)), w=.95, max_head=1.25)
hc = e.P[:, ELLA.head]
alz = ease(t, SHOT + .02, SHOT + .50); hand(e, ELLA, "L", hc + fw * .20 + lf * .17 + v(0, -.12, 0) - UP * (.35 * (1 - alz))[:, None], lf + v(0, -1, 0), alz); palm(e, ELLA, "L", v(0, 1, 0) + fw * .2, fw * .4 - lf * .6, alz); curl(e, ELLA, "L", 20, w=alz)
# la derecha no suelta el teléfono: se cubre con él en la mano y, ya erguida, lo guarda en el bolsillo de atrás
sv = ease(t, 1.05, 2.1); bow = np.sin(np.pi * sv); c0 = v(-1.72, 1.22, .98); c1 = hc + fw * .17 - lf * .20 + v(0, -.10, 0); c2 = e.P[:, 0] - fw * .115 - lf * .085 + v(0, -.03, 0)
c = mix(mix(many(c0, F), c1, alz), c2, sv) - lf * (.16 * bow)[:, None]; N_ = unit(mix(mix(many(v(-.75, .5, 0), F), many(-fw + v(0, .25, 0), F), alz), many(-fw, F), sv) - lf * (.6 * bow)[:, None])
c, U, N = in_hand(e, c, N_, pole=mix(many(v(0, -1, 0) - lf * .6, F), many(-fw * .8 - lf * .8 + v(0, -.2, 0), F), sv))
fall = np.clip((t - SHOT) / .75, 0, 1); b = v(-2.98, 0, 1.88); ax = unit(v(.25, 0, 1.)); push = np.clip((t - SHOT) / .5, 0, 1) ** .6
near = np.where(t < SHOT, -.12 * (1 - t / SHOT), 0.)
E.shot((.10, 1.35, .95), (-2.75, 1.08, 1.45), 46, {"isabella": (e, her_face(t, [], (SHOT + .05,), fear=.3 + .7 * hit, gasp=.8 * hit * (1 - ease(t, 1.2, 1.9)), shut=.8 * np.exp(-((t - SHOT - .1) / .12) ** 2)))}, {"Infectado": (b + near[:, None] * v(.89, 0, -.45) + push[:, None] * v(-.42, 0, .20), np.broadcast_to(qaxis((0, 1., 0), np.radians(117.)), (F, 4))), "Chorro": still((-3.42, 1.48, 2.15), F), "Telefono": pose_of(c, U, N)}, (), R0, [light((.2, 1.7, .1), NEU, 1.0, 4.5)], shake=1.2,
       infected=dict(clip="z/Zombie_Walk_Fwd", loop=True, speed=.95, **{"from": 1.05}, then=dict(at=SHOT, clip="z/Death01", speed=1.6, brazos=[.45, .95], **{"from": .20})), screens=[[0, "Telefono", "paz.png"]], fades=[["Chorro", [[0, 0], [SHOT, 0], [SHOT + .03, 1], [SHOT + .26, 0]]]], tiene={"Telefono": ("isabella", "R")})
E.cue(5.0 + SHOT, "rifle_far", 4); E.cue(5.0 + SHOT, "jolt", .55); E.cue(5.0 + SHOT + .06, "hit_heavy", -3, [-2.9, 1.4, 1.8]); E.cue(5.0 + SHOT + .35, "hurt", -9, [-2.1, 1.5, 1.0]); E.cue(5.0 + SHOT + .68, "fall", -3, [-3.3, .1, 2.0])

# 4. La linterna la encandila: un hombre armado avanza hacia ella.
def aiming(p, target, w=1.0):
    F = len(p.t); h = p.P[:, A.head]; f = unit(target - h); d = unit(np.cross(f, UP)); O = p.P[:, A.arm["R"][0]] + f * .30 + v(0, .045, 0) - d * .045
    hold(p, A, "R", O - f * .055 + v(0, -.045, 0), f * .75 + v(0, .05, 0) - d * .2, -d, d * .9 + v(0, -.8, 0), w, 58, .016, (28, 30, 18))
    hold(p, A, "L", O + f * .30 + v(0, -.020, 0), d * .9 + f * .35, v(0, 1, 0) + d * .2, v(0, -1, 0) - d * .5, w, 50, .022); p.empuna = {"R": O - f * .055 + v(0, -.045, 0), "L": O + f * .30 + v(0, -.020, 0)}; return O, f
EY = v(IS[0] + .06, 1.58, IS[1])
t = E.time(7.0, 9.7); F = len(t); p = act(A, t, [("m_walk_bruised", 0., .62, None, True)], (1.45, .60), -94, False); p.look(A.neck, A.head, [], EY, .9, 0, max_head=1.); p.look(A.neck, A.head, A.eyes, EY, 0, 1); O, f = aiming(p, EY + sway(t, .03, 61, .7)); LF = O + f * .52 + v(0, -.015, 0)
face(p, t, [(.35, 2.1, "¡Las manos! ¡Muéstreme las manos!")], jaw=.1, brow=-.4); e = isa(t, 98, v(1.6, 1.6, .6), start=8.); raise_ = ease(t, 1.5, 2.6); fw, lf = dir_(98); hc = e.P[:, ELLA.head]
for s, m in (("L", 1), ("R", -1)): hand(e, ELLA, s, hc + fw * .24 + lf * m * .27 + v(0, -.22, 0), lf * m * .8 + v(0, -1, 0) - fw * .2, raise_)
E.shot((-2.78, 1.64, 1.38), (1.75, 1.30, .50), 34, {"salinas": (p, None), "isabella": (e, her_face(t, [], (.3,), fear=.8))}, {"Fusil": (O, along(f)), "Linterna": (LF, along(f)), "Brillo": (LF + f * .12, np.broadcast_to([1., 0, 0, 0], (F, 4)))}, (), .32,
       [dict(en="Linterna", p=[0, 0, .10], d=[0, 0, 1], c=[1., .96, .86], e=9., r=9., ang=16., sombra=True)], shake=.9, to_fov=32, toca={("salinas", k): q for k, q in p.empuna.items()})
E.say(7.25, 9.6, "Salinas: ¡Las manos! ¡Muéstreme las manos!"); E.cue(7.02, "click", -6, [1.6, 1.4, .6], .8)
for k in range(5): E.cue(7.2 + k * .55, "step_concrete", -9 + k, [1.9 - k * .25, 0, .6], .92)

# 5. Ella muestra las palmas y las da vuelta.
t = E.time(9.7, 12.4); F = len(t); e = isa(t, 92, v(1.4, 1.60, .5), start=14.); fw, lf = dir_(92); hc = e.P[:, ELLA.head]; up_ = ease(t, -.6, .5); flip = ease(t, .30, 1.45) * (1 - ease(t, 1.60, 2.75))
for s, m in (("L", 1), ("R", -1)):
    hand(e, ELLA, s, hc + fw * .24 + lf * m * .27 + v(0, -.16, 0) - UP * (.10 * (1 - up_))[:, None] + sway(t, .004, 70 + m, 1.4), lf * m * .8 + v(0, -1, 0) - fw * .2)
    an = np.pi * flip * m; palm(e, ELLA, s, v(0, 1, 0) + lf * m * .18, fw * np.cos(an)[:, None] - lf * m * np.abs(np.sin(an))[:, None] + v(0, 0, 0)); curl(e, ELLA, s, 10 + 5 * noise(t, .8, 80), 4)
E.shot((-.75, 1.55, .78), (-2.1, 1.44, 1.02), 34, {"cerca": (e, her_face(t, [(.75, 1.2, "No me mordieron.")], (.35, 2.2), fear=.7, cry=.2))}, None, (), .45, [dict(p=[1.0, 1.45, .55], d=[-1., .02, .15], c=[1., .96, .86], e=3.4, r=8., ang=17., sombra=True, curva=[[0, 3.4], [2.3, 3.4], [2.7, 1.4]])], to_fov=32)
E.say(10.3, 12.2, "Isabella: «No me mordieron.»")

# 6. Él baja el arma: una cara cansada.
t = E.time(12.4, 15.9); F = len(t); low = ease(t, .1, 1.1); tg = v(-.8, 1.52, .55); p = sal(t, -88, tg, at=(-.35, .55), start=4., eyes=keys(t, [(0, tg), (1.2, tg), (1.5, v(-1.2, 1.0, .6)), (1.9, tg), (3.6, tg)]), w=.9)
f_, l_ = dir_(-88); f0 = unit(tg - v(-.35, 1.62, .55)); O0 = p.P[:, A.arm["R"][0]] + f0 * .30 + v(0, .02, 0); O1 = p.P[:, A.spine] + f_ * .26 + v(0, -.22, 0) - l_ * .05; D1 = unit(f_ * .25 + v(0, -.72, 0) + l_ * .62); D = unit(mix(many(f0, F), many(D1, F), low)); O = mix(O0, O1, low)
d_ = unit(np.cross(D, UP)); u_ = np.cross(d_, D)
hold(p, A, "R", O - D * .055 - u_ * .045, D * .75 - u_ * .1 - d_ * .2, -d_, -l_ + v(0, -.6, 0) - f_ * .3, 1., 58, .016, (28, 30, 18)); hold(p, A, "L", O + D * .28 - u_ * .020, d_ * .9 + D * .35, u_ + d_ * .2, l_ + v(0, -.8, 0), 1., 50, .022)
face(p, t, [(1.0, 2.2, "Perdone. Teniente Salinas, milicia de Buin.")], worry=.3 + .45 * low, brow=-.3 * (1 - low) + .05, lids=.30 * low, jaw=.10, blinks=(.75, 2.0, 3.2))
E.shot((-1.38, 1.62, .86), (-.35, 1.60, .50), 37, {"salinas": (p, None)}, {"Fusil": (O, along(D))}, (), R0, [light((-1.2, 2.0, 1.4), CAL, 1.0, 3.2, solo=True)], to_fov=34, sin_sombra=True, toca={("salinas", "R"): O - D * .055 - u_ * .045, ("salinas", "L"): O + D * .28 - u_ * .020})
E.say(13.3, 15.8, "Salinas: Perdone. Teniente Salinas, milicia de Buin."); E.cue(12.5, "weapon_equip", -10, [-.6, 1.2, .5], .9); E.cue(12.55, "click", -10, [-.6, 1.2, .5], .8)

# 7. Saca la libreta. Busca a dos: ella baja la vista.
HM = (-.95, .72); f_, l_ = dir_(-84)
def pinch(p): tip = lambda n: p.P[:, p.b.i(f"Bip01 R Finger{n}2")] + qr(p.G[:, p.b.i(f"Bip01 R Finger{n}2")], np.broadcast_to([.022, 0, 0], (len(p.t), 3))); return (tip("0") + tip("1")) / 2
def writing(t, tip_of, gaze, eyes, w=.55, start=6.0, **k):
    """Salinas con la libreta en la izquierda y el lápiz en la derecha; `tip_of(PG, across, down, nor)` dice dónde va la punta."""
    F = len(t); p = act(A, t, [("m_documents_note", start, .35, None, True)], HM, -84); PG = np.broadcast_to(p.P[:1, A.spine] + f_ * .33 + v(0, -.10, 0) + l_ * .02, (F, 3)) + sway(t, .0015, 90, .4); nor = unit(v(0, .86, 0) - f_ * .50); ade = unit(f_ * .86 + v(0, .5, 0)); across = -l_
    hand(p, A, "L", PG - ade * .02 + l_ * .075 + v(0, -.045, 0), l_ + v(0, -.9, 0)); palm(p, A, "L", f_ * .6 - l_ * .6 + v(0, .1, 0), v(0, 1, 0)); curl(p, A, "L", 30, 15); PT = tip_of(PG, across, -ade, nor)
    for _ in range(3): hand(p, A, "R", p.P[:, A.arm["R"][2]] + (PT + v(0, .05, 0) - l_ * .02 - pinch(p)), -l_ * .8 + v(0, -1, 0))
    look(p, A, mix(many(PG[0], F), v(IS[0], 1.60, IS[1]), gaze), mix(many(PG[0], F), v(IS[0], 1.60, IS[1]), eyes), w + .35 * gaze, max_eye=.6, **k); qp = frame(many(across, F), many(ade, F)); lap = unit(pinch(p) - PT)
    return p, PG, nor, ade, {"Libreta": (PG, qp), "Hoja": (PG + nor * .0, qp), "Lapiz": (PT, pipe(lap)), "FusilEspalda": on_back(p, A)}
def LIB(ob, quien="salinas"): return {(quien, "L"): ob["Libreta"][0], (quien, "R"): ob["Lapiz"][0]}
def at_px(px, py): return lambda PG, ac, dn, nor: PG + ac * ((np.asarray(px) / 1024 - .5) * .110)[..., None] + dn * ((np.asarray(py) / 1400 - .5) * .152)[..., None] + nor * .0005
t = E.time(15.9, 18.8); F = len(t); g = np.clip(1 - ease(t, 1.9, 2.3), 0, 1); p, PG, nor, ade, ob = writing(t, at_px(np.full(F, 150.) + 6 * noise(t, .7, 5), np.full(F, Y0 - 20.) + 6 * noise(t, .6, 6)), g * .55, g)
face(p, t, [(.35, 1.9, "Busco a dos míos. Un cabo y un sargento.")], worry=.4, lids=.12, jaw=.08, blinks=(.6, 1.95)); hm = many(v(HM[0], 1.55, HM[1]), F); ab = ease(t, 2.1, 2.7)
e = isa(t, 96, mix(hm, v(-1.3, .95, 1.6), ab * .6), start=20., eyes_at=mix(hm, v(-1.3, .85, 1.5), ab))
E.shot((-1.45, 1.52, 2.95), (-1.52, 1.33, .85), 37, {"salinas": (p, None), "isabella": (e, her_face(t, [], (1.2,), fear=.2 * (1 - ab), cry=.4 * ab))}, ob, (), R0, [light((-1.5, 1.9, 2.3), CAL, 1.0, 4, solo=True)], to_cam=(-1.48, 1.50, 2.78), to_fov=36, pack=[.02, .03, 3], toca=LIB(ob))
E.say(16.1, 18.6, "Salinas: Busco a dos míos. Un cabo y un sargento."); E.cue(16.0, "page", -12, [-1.0, 1.3, .7])

# 7b. Le cuesta decírselo: primero mira el suelo, y el segundo se lo dice a los ojos.
t = E.time(18.8, 22.2); F = len(t); up_ = ease(t, 1.55, 1.95); fl = v(-1.35, .85, 1.35); hm = many(v(HM[0], 1.60, HM[1]), F)
e = isa(t, 96, mix(many(v(-1.2, 1.25, 1.1), F), hm, up_), start=23., eyes_at=mix(many(fl, F), hm, ease(t, 1.45, 1.7)), w=.8)
E.shot((-.98, 1.56, 1.42), (IS[0] + .13, 1.49, IS[1] - .16), 31, {"cerca": (e, her_face(t, [(.35, 1.2, "El cabo murió en la bodega."), (1.75, 1.35, "El sargento quedó en el tren.")], (.2, 1.5, 3.1), cry=.6 - .15 * up_, fear=.12))}, None, (), R0, [light((-1.0, 1.95, 1.9), CAL, 1.15, 3, solo=True)], to_fov=29, shake=.25, sin_sombra=True)
E.say(19.0, 22.05, "Isabella: «En la bodega hay uno de los suyos. Está mordido.»", ("talked:fuentes", "Isabella: «El cabo murió en la bodega. El sargento quedó en el tren.»"))

# 7c. Él se traga la noticia un segundo y vuelve a la lista.
t = E.time(22.2, 25.0); F = len(t); g = np.clip(1 - ease(t, .55, 1.0) + ease(t, 1.15, 1.4), 0, 1); p, PG, nor, ade, ob = writing(t, at_px(np.full(F, 150.) + 3 * noise(t, .7, 5), np.full(F, Y0 - 20.) + 3 * noise(t, .6, 6)), g * .55, g)
sw = np.exp(-((t - .8) / .22) ** 2); face(p, t, [(1.3, .9, "¿Su nombre?")], worry=.75 - .35 * ease(t, 1.0, 1.4), lids=.16 + .25 * ease(t, .4, .8) * (1 - ease(t, 1.0, 1.3)), jaw=.09 * (1 - sw), blinks=(.45, 1.1, 2.5))
E.shot((-1.78, 1.58, 1.34), (HM[0] - .10, 1.53, HM[1] - .06), 32, {"salinas": (p, None)}, ob, (), R0, [light((-1.75, 2.0, 1.9), NEU, .30, 3, solo=True)], to_fov=30, shake=.25, sin_sombra=True, toca=LIB(ob))
E.say(23.4, 24.85, "Salinas: ¿Su nombre?")

# 8. El lápiz se detiene al oír el nombre; recién después escribe.
t = E.time(25.0, 28.7); F = len(t); W0, W1 = 1.25, 3.05; u = np.clip((t - W0) / (W1 - W0), 0, 1); on = (t > W0) & (t < W1); k = u * 8; i = np.minimum(k.astype(int), 7); px = X0 + np.array(ends)[i] + (np.array(ends)[i + 1] - np.array(ends)[i]) * (k - i)
px = np.where(t < W0, X0 + 4 + 5 * noise(t, 1.2, 7) * (t < .35), px + 5 * np.sin(k * 2 * np.pi * 1.5) * on); py = Y0 + 46 + on * 15 * np.sin(k * 2 * np.pi * 1.0) - 26 * ease(t, W1, W1 + .4); PXS = gauss(np.stack([px, py], -1), 1.2)
p, PG, nor, ade, ob = writing(t, at_px(PXS[:, 0], PXS[:, 1]), 0 * t, 0 * t); del ob["FusilEspalda"]; pg = PG[0]
E.shot(pg + nor * .27 + ade * .05, pg - l_ * .02, 38, {"escribe": (p, None)}, ob, (), R0, [light(pg + nor * .4 + l_ * .25, CAL, .26, 1.6)], up=ade, to_fov=33, shake=.25, tiene={"Lapiz": ("escribe", "R")}, toca=LIB(ob, "escribe"), screens=[[0, "Hoja", "libreta_0.png"]] + [[W0 + (W1 - W0) * (n - .35) / 8, "Hoja", f"libreta_{n}.png"] for n in range(1, 9)])
E.say(25.1, 26.5, "Isabella: «Isabella.»"); E.say(27.15, 28.6, "Salinas: Una más."); E.cue(25.0 + W0, "pencil", -5); E.cue(25.0 + W0 + 1.0, "pencil", -6, None, 1.04)

# 9. Ya en la vía, la guía con la linterna.
t = E.time(28.7, 31.4); F = len(t); AV = (-.75, -2.65); BZ = (-1.75, -.74); p, _ = girar(A, t, [("m_idle_neutral_03", 9., .7, None, True)], AV, -50, 40, 1.35, 2.6); p.root = p.root + v(0, -.95, 0); p.fk()   # se da vuelta con todo el cuerpo hacia la vía
gy = np.radians(-28 + 123 * ease(t, 1.15, 2.25)); look(p, A, v(AV[0], .75, AV[1]) + np.stack([np.sin(gy) * 3, .5 * np.cos(gy), np.cos(gy) * 3], -1), w=.95, max_head=1.1, seed=99); wave = np.sin((t - .3) * 6.0) * ease(t, .2, .5) * (1 - ease(t, 1.2, 1.6)); DL = unit(v(.93, -.20, .10) + v(-.10, .10, .25) * wave[:, None]); LM = p.P[:, A.arm["L"][0]] + v(.24, -.24, .20) + v(.02, .03, .05) * wave[:, None]
DS = unit(np.cross(UP, DL)); LM = hold(p, A, "L", LM, DS * -.9 + v(0, .1, 0), v(0, 1, 0) + DL * .1, v(.2, -1, -.2), 1., 58, .016); face(p, t, [(.25, 2.2, "Yo bajo por la vía. Usted salga por la reja.")], worry=.3)
e = isa(t, 170, v(AV[0], .72, AV[1]), at=BZ, start=30.); f2, l2 = dir_(178); lean(e, ELLA, 8); RIEL = lambda m: v(BZ[0], 1.10, -1.12) + l2 * m * .22   # las dos manos apoyadas arriba de la baranda
for s, m in (("L", 1), ("R", -1)): hand(e, ELLA, s, RIEL(m) + v(0, .035, .075), l2 * m * .6 + v(0, -1, 0) - f2 * .5); palm(e, ELLA, s, f2 * .95 - l2 * m * .15 + v(0, -.12, 0), v(0, -1, 0) - f2 * .12); curl(e, ELLA, s, 38, 20)
sf, sl = dir_(-50)
E.shot((-3.75, 1.95, -.55), (-.95, .73, -1.95), 45, {"salinas": (p, None), "isabella": (e, her_face(t, [], (1.5,), fear=.35))}, {"FusilEspalda": on_back(p, A), "Linterna": (LM + DL * .04, along(DL)), "BrilloChico": (LM + DL * .16, np.broadcast_to([1., 0, 0, 0], (F, 4)))}, (), R0,
       [dict(en="Linterna", p=[0, 0, .10], d=[0, 0, 1], c=[1., .96, .86], e=9., r=11., ang=20., sombra=True), light((-2.3, 1.7, -2.6), CAL, 1.1, 4., solo=True), light((-1.2, 1.2, -1.6), CAL, .5, 2.5, solo=True)], to_fov=42, pack=[.05, .02, 14], tiene={}, toca={("salinas", "L"): LM, **{("isabella", s): RIEL(m) for s, m in (("L", 1), ("R", -1))}})
E.say(28.85, 31.3, "Salinas: Yo bajo por la vía. Usted salga por la reja."); E.cue(28.75, "step_gravel", -6, [-.8, -1, -2.6]); E.cue(30.6, "step_gravel", -8, [-.6, -1, -2.6])
# Música: la cuerda sube hasta el disparo y se corta para «¡Las manos!». Cuando él baja el arma entra su tema, y en «Una más.» se enfría.
E.music("tension", 2, 53.1, [0, -60], [1, 1], [5.4, 0], [7, -3], [7.8, -60])
E.music("explore_day", 0, 43., [12.2, -60], [14.5, 0], [26.4, 0], [28.2, -60])
E.music("title", 1, 23.1, [26.6, -60], [28, 0], [31.4, 1])
E.write()
