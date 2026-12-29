"""El vagón (final del capítulo 2). La lista con su nombre, la mano hundida que calza con la suya, y él que vuelve a buscar un cadáver que no estaba muerto.
El teléfono la delata. Uso: python3 tools/cinematics/escenas/vagon.py"""
import os, sys, json; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ISA = "res://assets/characters/isabella/isabella.glb"; A = SOLDADO; CAM = (-2.6, -.55); DED = .86; dedos_cortos(ELLA, DED)   # de cerca, los dedos del modelo se veían larguísimos
E = Reel("vagon", 42.4, {"isabella": dict(model=ISA, hands=["isabella", "cerca"], dedos=DED), "cerca": dict(model=ISA, close_up=True, hands=["isabella", "cerca"], dedos=DED), "primera": dict(model=ISA, without=["Cara"], hands=["isabella", "primera"], dedos=DED), "soldado": dict(model="res://assets/characters/milicia/soldado.glb")}, {},
         sala="res://levels/tracks/vagon_reventado.tscn", hide=["Enemies/Muerto1", "Interactables/ListBoard", "Interactables/ListSheet"], brazos=True, bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"), fin=[-1.7, .05, .45, 200], negro=41.92)
P = E.d["props"]; LUN = (.50, .64, 1.); FUE = (1., .50, .17); FAR = (1., .80, .52); R0 = .8
# ---- la nómina ----
im = Image.new("RGB", (1000, 1400), (205, 197, 172)); d = ImageDraw.Draw(im); r_ = np.random.RandomState(8); MQ = lambda s: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf", s); TI = (44, 42, 46)
d.text((90, 80), "NÓMINA", font=MQ(58), fill=TI); d.line((90, 160, 910, 160), fill=TI, width=4)
FILAS = [("200", "PINTO, ELISEO"), ("201", "REYES, JUANA"), ("202", "FUENTEALBA, M."), ("203", "SILVA, RAMÓN"), ("204", "AGUILERA, JOSÉ"), ("205", "CÁCERES, TITO"), ("206", "SRA. AGUILERA"), ("207", "DONOSO, PEDRO"), ("208", "RIQUELME, N."), ("209", "VERGARA, LUIS"), ("210", "DONOSO, H."), ("211", "—"), ("212", "ISABELLA")]
Y0, DY = 214, 86
for i, (n, s) in enumerate(FILAS):
    y = Y0 + i * DY; d.line((90, y + 66, 910, y + 66), fill=(160, 152, 130), width=2); d.text((100 + r_.randint(-2, 3), y + r_.randint(-2, 3)), n, font=MQ(48), fill=TI); d.text((270 + r_.randint(-2, 3), y + r_.randint(-2, 3)), s, font=MQ(48), fill=TI)
    if i < 11: d.line((255, y + 32 + r_.randint(-3, 4), 290 + 29 * len(s), y + 28 + r_.randint(-3, 4)), fill=(120, 30, 26), width=6)
q_ = np.asarray(im).astype(float); n_ = np.asarray(Image.fromarray((r_.rand(40, 28) * 255).astype("u1")).resize(im.size, Image.BICUBIC)) / 255.; yy, xx = np.mgrid[:1400, :1000]; man = np.clip(1.25 - np.hypot((xx - 860) / 190., (yy - 1290) / 150.) + (n_ - .5) * .9, 0, 1)[..., None]; q_ = q_ * (.90 + .14 * n_[..., None]) * (1 - man * np.array([.35, .72, .76])); Image.fromarray(np.clip(q_, 0, 255).astype("u1")).save(E.out + "/nomina.png")
P["Tabla"] = dict(piezas=[dict(caja=[.222, .312, .004], col=[.20, .13, .075], p=[0, 0, -.004], rug=.7), dict(caja=[.07, .020, .012], col=[.45, .45, .44], met=.7, rug=.35, p=[0, .148, .004])]); P["Nomina"] = dict(cuadro=[.200, .280], png="nomina.png", rug=.95, sombra=False)
for n_ in ("Armazon", "Corredera", "Cargador"): P[n_] = dict(escena="res://levels/kit/live/pistola/%s.tscn" % n_.lower())

def isa(t, at, yaw, gaze, start=2., clip="f_idle_nervous_01", eyes=None, w=.9, **k): return look(act(ELLA, t, [(clip, start, .7, None, True)], at, yaw), ELLA, gaze, eyes, w, **k)
def skull(clip, ruta, desde=0., vel=1., giros=None, brasa=None, lazo=True): return dict(clip=clip, ruta=[list(map(float, r)) for r in ruta], desde=desde, vel=vel, lazo=lazo, giros=giros or {}, **(dict(brasa=brasa) if brasa else {}))
LN = light((2.9, 2.0, 1.0), LUN, .9, 3.6)

# 1. En primera persona: el dedo baja por los nombres. El último es el de ella.
t = E.time(0, 4.4); F = len(t); I1 = (-1.75, .45); Y1 = 200; f1, l1 = dir_(Y1); e = act(ELLA, t, [("f_idle_nervous_01", 2., .5, None, True)], I1, Y1); CB = v(I1[0], 1.55, I1[1]); vis = unit(-f1 * .72 + UP * .69); c = many(CB + f1 * .40 - UP * .30 + l1 * .015, F) + sway(t, .003, 3, .35); U, N = axes(many(vis, F) + sway(t, .008, 8, .3)); X = np.cross(U, N)
hold(e, ELLA, "L", c + X * (-.096) - U * .085, X * .85 + U * .20 - N * .3, N, l1 * .8 - UP, 1., 26, .010); thumb(e, ELLA, "L", (14, -4, 10, 14, 10))
fila = keys(t, [(0, 3.2), (.5, 3.2), (1.9, 8.2), (2.3, 9.3), (2.75, 11.95), (3.0, 12.0), (5, 12.0)]) if False else np.interp(t, [0, .4, 1.8, 2.2, 2.8, 5], [3.2, 3.2, 8.4, 9.2, 12., 12.]); fila = gauss(np.pad(fila, 9, "edge"), 3.)[9:-9]
yt = .140 - (Y0 + fila * DY + 42) / 1400 * .280; punta = c + X * (.016 + .012 * np.sin(t * 2.1))[:, None] * 1. - U * (-yt)[:, None] + N * .004; dedo = unit(U * .62 - X * .52 - N * .42)
W = punta - dedo * .175
for _ in range(5):
    hand(e, ELLA, "R", W, -l1 * .8 - UP * .9); palm(e, ELLA, "R", dedo, -N * .85 - X * .25 - U * .1); curl(e, ELLA, "R", 58, 26, spread=.4); finger(e, ELLA, "R", "Index", (12, 10, 6), 0.); thumb(e, ELLA, "R", (26, -6, 14, 26, 24)); a, b = e.P[:, bone(ELLA, "R", "Index", "Intermediate")], e.P[:, bone(ELLA, "R", "Index", "Distal")]; W = W + punta - (b + unit(b - a) * .020 * DED)
o = c[0] + N[0] * .36 + U[0] * .01
E.shot(o, o - N[0] - U[0] * .02, 41, {"primera": (e, None)}, {"Tabla": pose_of(c, U, N), "Nomina": pose_of(c + N * .001, U, N)}, (), R0, [light(o + v(.1, .35, .1), FAR, .55, 1.8)], to_aim=o - N[0] - U[0] * .20, to_fov=30, shake=.5, tiene={"Tabla": ("primera", "L")}, toca={("primera", "R"): punta})

# 2. La mano hundida en el fierro, desde adentro. Pone la suya y calza.
I2 = (1.63, 1.00); MK = v(1.42, 1.42, 1.345); fz = v(0, 0, 1.); lx = v(1., 0, 0)
def apoya(t, at, w):
    """la derecha abierta sobre el fierro, dedos hacia arriba."""
    e = isa(t, I2, 2, at, start=5.); g = many(MK - UP * .085 + v(0, 0, -.030), len(t)); lejos = v(1.36, 1.14, 1.27); hand(e, ELLA, "R", mix(many(lejos, len(t)), g, w), -lx * .8 - UP * .9); palm(e, ELLA, "R", unit(UP * 1. + lx * .06 + fz * (.25 * (1 - w) - .16 * w)[:, None]), unit(fz + UP * .16)); curl(e, ELLA, "R", 7 + 15 * (1 - w), 5, spread=1.1); return e
t = E.time(4.4, 6.6); F = len(t); w = ease(t, .55, 1.35); e = apoya(t, MK, w)
E.shot((.90, 1.50, .70), (1.45, 1.41, 1.34), 40, {"isabella": (e, None)}, None, (), R0, [light((2.1, 1.15, 1.0), LUN, .75, 1.8), light((.8, 1.75, .8), FAR, .45, 2.2)], to_cam=(.98, 1.49, .78), to_fov=36, toca={("isabella", "R"): MK})
# la marca se dibuja con sus propios dedos: por eso calza
S = 512; m_ = Image.new("L", (S, S), 0); dm = ImageDraw.Draw(m_); q3 = e.P[int(round(E.dur * FPS)) - 1]; a2 = lambda p: ((MK[0] - p[0]) / .36 * S + S / 2, (MK[1] - p[1]) / .36 * S + S / 2); base = []
for n in FINGERS:
    J = [q3[bone(ELLA, "R", n, j)] for j in FINGERS[n][1:]]; J.append(J[-1] + unit(J[-1] - J[-2]) * .021 * (1 if n == "Thumb" else DED)); base.append(a2(J[0])); an = int((.0205 if n == "Thumb" else .0165) / .36 * S)
    pass
    for p0, p1 in zip(J, J[1:]): p0, p1 = a2(p0), a2(p1); dm.line((*p0, *p1), fill=255, width=an); [dm.ellipse((x - an / 2, y - an / 2, x + an / 2, y + an / 2), fill=255) for x, y in (p0, p1)]
wr = a2(q3[ELLA.arm["R"][2]]); dm.polygon([(wr[0] - 34, wr[1]), base[0], base[1], base[2], base[3], base[4], (wr[0] + 34, wr[1])], fill=255); dm.line([base[1], base[2], base[3], base[4]], fill=255, width=30)
baja = np.clip((wr[1] + 14 - np.arange(S)) / 74., 0, 1)[:, None]; baja = baja * baja * (3 - 2 * baja)   # hacia la muñeca la mano ya no apretaba
hz = np.asarray(m_.filter(ImageFilter.GaussianBlur(6))).astype(float) / 255 * baja; an_ = np.asarray(m_.filter(ImageFilter.GaussianBlur(26))).astype(float) / 255 * baja; H_ = -(hz * 1. + an_ * .8); gy, gx = np.gradient(H_ * 26.); nn = unit(np.stack([-gx, gy, np.ones_like(gx)], -1)); Image.fromarray(((nn * .5 + .5) * 255).astype("u1")).save(E.out + "/mano_n.png")
luz = np.clip(nn @ unit(v(-.35, -.75, .55)), 0, 1); col_ = np.stack([.060 + .30 * luz * k for k in (1., .94, .86)], -1) * (1 - .45 * hz)[..., None]; bor = np.clip(1 - np.maximum(np.abs(np.linspace(-1, 1, S))[None], np.abs(np.linspace(-1, 1, S))[:, None]), 0, .2) / .2; al = np.clip(hz * .85 + an_ * .75, 0, .92) * bor; Image.fromarray((np.dstack([col_, al]) * 255).astype("u1")).save(E.out + "/mano.png")

# 3. Calza entera. Ella la saca como si quemara.
t = E.time(6.6, 9.2); F = len(t); w = 1 - ease(t, 1.75, 2.1); e = apoya(t, mix(many(MK, F), many(MK + UP * .04, F), ease(t, .2, .6)), w)
E.shot((.66, 1.52, 1.16), (1.52, 1.46, 1.02), 42, {"cerca": (e, her_face(t, [(.55, 1.15, "No. Yo no estuve aquí.")], (.35, 1.9), fear=.45 + .3 * ease(t, 1.5, 1.9), doubt=.35 * (1 - ease(t, 1.4, 1.8)), cry=.2))}, None, (), R0, [light((.7, 1.7, 1.0), FAR, .55, 2.0, solo=True), light((2.4, 1.6, .9), LUN, .55, 2.4, solo=True)], to_fov=38, toca={("cerca", "R"): MK})
E.say(7.0, 8.95, "Isabella: «No. Yo no estuve aquí.»")

def cadaver(t, pel=None, rum=None, tob=None, vivo=None, mira=None, lines=()):
    """el miliciano boca abajo. `tob`: por dónde lo llevan (el tobillo derecho); `vivo`: despierta y araña el suelo."""
    F = len(t); z = np.zeros(F); vivo = z if vivo is None else vivo; pel = many(v(1.75, .125, -.92), F) if pel is None else pel; rum = np.full(F, -90.) if rum is None else rum; y = np.radians(rum); f = np.stack([np.sin(y), 0 * y, np.cos(y)], -1); l = np.stack([np.cos(y), 0 * y, -np.sin(y)], -1)
    p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], (0, 0), rum, False); p.root = pel.copy(); p.fk(); p.turn(0, qaxis_v(l, np.full(F, np.radians(88.)))); p.turn(A.spine, qaxis_v(l, np.radians(-3. - 13. * vivo))); p.turn(A.neck, qaxis_v(l, np.radians(-32. * vivo))); p.turn(A.neck, qaxis_v(np.broadcast_to(UP, (F, 3)).astype(float), np.radians(34.) * (1 - vivo)))
    sue = lambda q, h: q * v(1, 0, 1) + UP * h
    hand_ = {}
    for sd, m, fa in (("L", 1, 0.), ("R", -1, .5)):
        a = A.arm[sd]; s = p.P[:, a[0]]; fz_ = (t * 1.25 + fa) % 1.; tira = np.where(fz_ < .72, 1 - 2 * fz_ / .72, -1 + 2 * (fz_ - .72) / .28); alza = np.where(fz_ < .72, 0, np.sin(np.pi * (fz_ - .72) / .28)); g = sue(s + f * (.36 + .09 * tira * vivo)[:, None] + l * m * (.20 - .04 * vivo)[:, None], .045) + UP * (.07 * alza * vivo)[:, None]
        hand(p, A, sd, g, l * m * .9 + UP * .5); palm(p, A, sd, unit(f + l * m * .15 - UP * .05), v(0, -1, 0)); curl(p, A, sd, 16 + 30 * vivo * (tira < .6), 10); hand_[sd] = g
    for sd, m in (("L", 1), ("R", -1)):
        a = A.leg[sd]; ft = pel - f * .82 + l * m * .16 + v(0, -.045, 0); ft = ft if sd == "L" or tob is None else tob; p.reach(a[0], a[1], a[2], ft, many(v(0, -1, 0), F) + l * m * .6, 1.); p.orient(a[2], qm(qaxis_v(l, np.full(F, np.radians(150. if sd == "L" or tob is None else 118.))), qm(qaxis_v(np.broadcast_to(UP, (F, 3)).astype(float), y), np.broadcast_to(A.b.R[a[2]], (F, 4)))), 1.)
    if mira is not None: look(p, A, mira, w=.9 * vivo, max_head=.9)
    face(p, t, lines, worry=.9 * vivo, pain=.55 * vivo, jaw=.12 + .10 * vivo, lids=1. - 1.15 * vivo, blinks=(9.,)); return p, None

# 4. Un golpe de fierro afuera y la luz naranja se le viene encima: mira a la puerta.
t = E.time(9.2, 10.3); F = len(t); puerta = v(3.0, 1.45, 2.6); g = ease(t, .20, .46); e, cu = girar(ELLA, t, [("f_idle_nervous_01", 9., .7, None, True)], I2, 2, -70, .62, 1.35); f_ = np.stack([np.sin(np.radians(cu)), 0 * t, np.cos(np.radians(cu))], -1)
look(e, ELLA, mix(e.P[:, ELLA.head] + f_ * 2. - UP * .15, many(puerta, F), g), eyes_at=mix(e.P[:, ELLA.head] + f_ * 2., many(puerta, F), ease(t, .16, .30)), w=.9, max_head=1.15); lean(e, ELLA, -2.5 * ease(t, .20, .42) * (1 - ease(t, .8, 1.1)))
E.shot((3.02, 1.52, .62), (1.62, 1.47, .98), 34, {"cerca": (e, her_face(t, [], (.18,), fear=.35 + .65 * ease(t, .2, .45), gasp=.6 * ease(t, .25, .5)))}, None, (), .42, [light((2.6, 1.7, .5), FAR, .20, 2.4, solo=True), light((.9, 2.0, .2), LUN, .45, 2.4, solo=True), light((2.7, 1.30, 2.0), FUE, 0, 3.6, solo=True, curva=[[0, 0], [.16, .1], [.5, .42], [1.1, .60]]), light((3.4, 1.3, 2.5), FUE, 0, 5.0, curva=[[0, 0], [.16, .3], [.55, 3.0], [1.1, 5.0]])], to_fov=31, shake=.7)
# 4b. Corre a la camilla. De lado y de cuerpo entero: se ven los pasos.
t = E.time(10.3, 12.0); F = len(t); YC = -100.; e = corre(ELLA, t, (1.52, .92), YC, .25, 1.2); look(e, ELLA, many(v(-2.2, .95, -.10), F), w=.55, max_head=.6)
E.shot((.25, 1.02, -1.27), (1.30, .94, .84), 65, {"isabella": (e, her_face(t, [], (), fear=1., gasp=.4)), "soldado": cadaver(t)}, None, (), 1.0, [light((.1, 1.9, -.9), LUN, 1.1, 3.8), light((-1.6, 1.7, .5), FAR, .9, 3.6), light((3.6, 1.4, 1.9), FUE, 3.0, 5.4, curva=[[0, 2.2], [.6, 3.4], [1.2, 4.6], [1.7, 5.4]])], to_aim=(-.85, .90, .46), shake=.9, captura=("isabella",))
PIES = [e.P[:, ELLA.leg[q][2]] for q in "LR"]; PISA = sorted(round(10.3 + t[k], 3) for x in PIES for k in range(2, F) if x[k, 1] < x[0, 1] + .022 and x[k - 1, 1] >= x[0, 1] + .022 and t[k] < 1.7); print("pisa en", PISA)
# ---- debajo de la camilla ----
YT = 90; TE = v(-2.58, .150, -.56); fT, lT = dir_(YT); LEO = [[-1.80, 0, -.735], 90, "LieIdle", [2.7, .9, 1.5]]   # echada a su lado, entre ella y el fierro de la camilla, mirando la puerta
def sobre_leo(p, donde=None, rumbo=None, cae=None, dobla=None):
    """la mano izquierda encima del lomo de la gata, sin apretarla."""
    hand(p, ELLA, "L", v(*(donde or MANO_LEO)), lT * .8 + UP * .25); r_ = np.radians(RUMBO_LEO if rumbo is None else rumbo); fd = fT * np.cos(r_) - lT * np.sin(r_); c_ = CAE_LEO if cae is None else cae; palm(p, ELLA, "L", unit(fd - UP * c_), unit(-UP - fd * c_)); curl(p, ELLA, "L", DOBLA_LEO if dobla is None else dobla, 8)
MANO_LEO = (-1.92, .18, -.80); RUMBO_LEO = 25.; CAE_LEO = 0.; DOBLA_LEO = 20
def tendida(t, gaze, eyes=None, start=1., w=.7, seed=5):
    """de guata bajo la camilla, el pecho despegado del suelo: la izquierda rodeando a la gata y la derecha en el suelo (en la boca, de cerca, los
    dedos se veían larguísimos)."""
    F = len(t); p = act(ELLA, t, [("f_idle_breathe_01", start, .6, None, True)], (TE[0], TE[2]), YT, False); p.root = p.root * 0 + TE; p.fk(); p.turn(0, qaxis(tuple(lT), np.radians(86.))); p.turn(ELLA.spine, qaxis_v(np.broadcast_to(lT, (F, 3)).astype(float), np.radians(-20. + .8 * np.sin(t * 2 * np.pi * .75)))); p.turn(ELLA.neck, qaxis(tuple(lT), np.radians(-30.))); p.turn(ELLA.head, qaxis(tuple(lT), np.radians(-22.)))
    for sd, m, k in (("L", 1, .84), ("R", -1, .80)): a = ELLA.leg[sd]; ft = TE - fT * k + lT * m * .11 + v(0, -.045, 0); p.reach(a[0], a[1], a[2], many(ft, F), many(v(0, -1, 0) + lT * m * .5, F), 1.); p.orient(a[2], qm(np.broadcast_to(qaxis(tuple(lT), np.radians(150.)), (F, 4)), np.broadcast_to(qm(qaxis((0, 1., 0), np.radians(float(YT))), ELLA.b.R[a[2]]), (F, 4))), 1.)
    look(p, ELLA, gaze, eyes, w, max_head=.7, seed=seed, jitter=.012); sobre_leo(p)
    hand(p, ELLA, "R", v(-1.86, .05, -.36), -lT * .8 + UP * .5); palm(p, ELLA, "R", unit(fT + lT * .15), v(0, -1, 0)); curl(p, ELLA, "R", 14, 8)
    return p
OJ = v(-1.90, .27, -.55)
# 5. Leo apretada contra el pecho.
t = E.time(12.0, 14.0); F = len(t); e = tendida(t, v(2.6, .55, .9), start=2.)
CU = lambda e, d=0.: np.mean(e.P[:, ELLA.head], 0) + fT * .06 + UP * (.045 + d)
E.shot((-.98, .30, -.24), CU(e, -.03) - v(0, 0, .05), 38, {"cerca": (e, her_face(t, [], (.9,), fear=1.))}, None, (), .55, [light((-1.15, .70, .05), LUN, .60, 1.9, solo=True), light((.2, .5, .6), FUE, 0, 3., curva=[[0, .15], [2.2, .55]])], to_fov=34, leo=LEO)

# 6. A ras de suelo, con ella: las botas y el gancho. Pasan de largo.
W_ = .6004; VEL = 1.75; t = E.time(14.0, 18.8)
CP = (-1.52, .165, -.40); PISO = light((2.3, 1.1, 1.0), LUN, 1.5, 3.9)
E.shot(CP, (2.2, .40, .42), 44, {"soldado": cadaver(t)}, None, (), .55, [PISO, light((3.2, .5, .2), LUN, .5, 2.2)], to_aim=(2.2, .38, .52), shake=.5, bestia=skull("acechar", [[0, 3.05, 0, .72, -90], [4.8, 3.05 - W_ * VEL * 4.8, 0, .60, -90, 1]], .3, VEL, brasa=[[0, 1.6]]))

# 7. A la vuelta engancha a uno de los muertos. No estaba muerto.
G = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "skull_gancho.json"))); PT = np.array(G["punta"]); LA = G["largo"]; YS = 20.; fs, ls = dir_(YS); VA = .63; S0 = v(2.46, 0, .12)
t = E.time(18.8, 24.0); F = len(t); av = np.maximum(0, t - .35) * VA; Sx = S0 + fs * av[:, None]; tg = (t % LA) * 30.; off = np.stack([np.interp(tg, np.arange(len(PT)), gauss(np.pad(PT[:, i], 6, "wrap"), 1.2)[6:-6]) for i in range(3)], -1); tob = Sx + ls * off[:, :1] + UP * off[:, 1:2] + fs * off[:, 2:3] - UP * .05
pel = np.zeros((F, 3)); cab = np.zeros((F, 3)); pel[0] = v(1.80, 0, -.92); cab[0] = pel[0] + v(-.62, 0, .02)
for k in range(F):   # el cuerpo va detrás del tobillo como un carro detrás de su lanza
    if k: pel[k], cab[k] = pel[k - 1], cab[k - 1]
    q = tob[k] * v(1, 0, 1); dd = q - pel[k]; n = np.linalg.norm(dd); pel[k] += dd * max(0, 1 - .80 / n); dd = pel[k] - cab[k]; n = np.linalg.norm(dd); cab[k] += dd * (1 - .62 / n)
pel, cab = gauss(np.pad(pel, ((9, 9), (0, 0)), "edge"), 3.)[9:-9] if False else pel, cab; dr = cab - pel; rum = np.degrees(np.unwrap(np.arctan2(dr[:, 0], dr[:, 2]))); pel = pel + UP * .125; vivo = ease(t, 1.0, 1.7)
E.shot(CP, (2.0, .34, -.10), 40, {"soldado": cadaver(t, pel, rum, tob, vivo, many(v(-1.75, .30, -.52), F), [(2.15, .85, "Señorita…"), (3.25, .8, "ayúdeme.")])}, None, (), .55, [PISO, light((1.0, .75, -.1), LUN, .45, 2.4), light((2.7, 1.0, .3), FUE, .5, 2.4)], to_aim=(2.35, .36, .45), to_fov=30, shake=.6, bestia=skull("arrastrar", [[0, *S0, YS], [.35, *S0, YS, 1], [5.2, *(S0 + fs * VA * 4.85), YS, 1]], 0., brasa=[[0, 1.6]]))
E.say(20.8, 23.7, "Miliciano: Señorita… ayúdeme.")

from articulaciones import acomodar, brazo, _mano
LADEA = 1.
# 8. Lo saca. Alcanza a agarrarse del canto de la puerta; los dedos resbalan. Lo que le hace afuera no se ve: se oye, y entra la sangre.
P["Sangre"] = dict(sangrerio=True)   # sangre_vagon.py: su segundo 0 es el comienzo de este plano
def colgado(t, pel, rum, incl, izq, der, mira, lines=(), miedo=1.):
    """el miliciano de guata, saliendo de espaldas por la puerta. `incl`: 88 es tendido; menos, las piernas ya cuelgan afuera. `izq`, `der`: (muñeca, dedos, palma, cierre)."""
    F = len(t); y = np.radians(rum * np.ones(F)); f = np.stack([np.sin(y), 0 * y, np.cos(y)], -1); l = np.stack([np.cos(y), 0 * y, -np.sin(y)], -1); incl = np.radians(incl * np.ones(F))
    p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], (0, 0), rum, False); p.root = pel.copy(); p.fk(); p.turn(0, qaxis_v(l, incl)); p.turn(A.spine, qaxis_v(l, np.radians(-14. * np.ones(F)))); p.turn(A.neck, qaxis_v(l, np.radians(-30. * np.ones(F))))
    look(p, A, mira, w=.9, max_head=.9, seed=3)   # antes que los brazos: las clavículas cuelgan del cuello
    for sd, m in (("L", 1), ("R", -1)):
        a = A.leg[sd]; d = -(f * np.sin(incl)[:, None] + UP * np.cos(incl)[:, None]); p.reach(a[0], a[1], a[2], pel + d * .80 + l * m * .13, l * m * .5 - f * .2 + v(0, -.6, 0), 1.)
        w_, de, pa, g = izq if sd == "L" else der; hand(p, A, sd, w_, l * m * .8 + UP * .35); palm(p, A, sd, de, pa); curl(p, A, sd, g, 14)
    face(p, t, lines, worry=1. * miedo, pain=.85 * miedo, jaw=.30, lids=-.2, blinks=(9.,)); return p, None
NOC = (.70, .80, 1.); t = E.time(24.0, 28.6); F = len(t); tir = ease(t, 1.60, 1.86); pel = keys(t, [(0, v(2.62, .12, 1.50)), (.55, v(2.74, .05, 1.80)), (.78, v(2.75, .05, 1.80)), (.88, v(2.78, .02, 1.89)), (1.02, v(2.77, .03, 1.86)), (1.20, v(2.77, .03, 1.86)), (1.30, v(2.81, -.01, 1.97)), (1.44, v(2.80, .00, 1.94)), (1.62, v(2.80, .00, 1.95)), (1.86, v(2.95, -.62, 3.15)), (9, v(2.95, -.62, 3.15))]); incl = keys(t, [(0, 86.), (.55, 70.), (1.5, 64.), (1.86, 84.), (9, 84.)])
xd = np.interp(t, [0, .5, .62, 1.50, 1.62, 1.75], [1.88, 1.83, 1.80, 1.93, 1.985, 2.3]); xd = gauss(xd, 1.5); ag = np.stack([xd + .150, .405 + .03 * tir, 1.290 + .02 * np.sin(t * 40) * (1 - tir) * .15 + 1.6 * tir], -1); bw = ease(t, .15, .5)
gd = keys(t, [(0, v(2.47, .045, .67)), (.4, v(2.66, .045, 1.05)), (.55, v(2.62, .10, 1.0)), (.75, v(2.56, .045, .98)), (1.5, v(2.72, .045, 1.30)), (1.62, v(2.74, .06, 1.38)), (1.86, v(2.8, -.3, 2.6)), (9, v(2.8, -.3, 2.6))])
sol = colgado(t, pel, -152., incl, (ag, v(-1., .10, .10), v(.10, 0, 1.), 10 + 14 * bw), (gd, v(-.45, -.10, -.9), v(0, -1, 0), 30), many(v(-1.7, .45, -.5), F), [(.55, .5, "¡No!")]); acomodar(sol[0], A)
r3 = np.random.RandomState(4); par = [[k * .1, .5 + 1.5 * r3.rand()] for k in range(60)]
E.shot((.34, .24, -.66), (2.26, .42, 1.20), 30, {"soldado": sol}, {}, ("Sangre",), .40, [light((1.2, 1.35, -.3), NOC, .55, 3.0, esp=.9), light((3.9, 1.7, 4.4), LUN, 1.8, 3.2, esp=.8), light((3.0, .5, 1.75), FUE, 1., 2.4, esp=.9, curva=par), light((1.0, 1.0, .1), (1., .84, .74), .75, 2.8, esp=.9)], to_cam=(.44, .25, -.54), to_aim=(2.20, .50, 1.10), to_fov=35, shake=.7, polvo={"Sangre": 0.}, sale=("soldado",), captura=("soldado",), bestia=skull("arrastrar", [[0, 3.30, -.85, 2.85, 20], [.76, 3.30, -.85, 2.88, 20, 1], [.88, 3.32, -.85, 2.99, 23, 1], [1.18, 3.31, -.85, 2.98, 20, 1], [1.30, 3.34, -.85, 3.09, 24, 1], [1.55, 3.32, -.85, 3.05, 20, 1], [2.05, 2.75, -.85, 3.7, -10, 1], [5., 2.5, -.85, 3.75, -20, 1]], 1.2, brasa=[[0, 1.6]]))

# 9. Debajo de la camilla. Aprieta los ojos con el último golpe, los abre, saca la pistola y se arrastra hacia afuera.
t = E.time(28.6, 30.0); F = len(t); PTA = v(2.7, .95, 1.5); sale_ = ease(t, .98, 2.1); e = tendida(t, mix(many(v(2.6, .5, 1.5), F), many(v(2.6, .75, 1.4), F), ease(t, .5, .9)), start=6., seed=11, w=.75); e.root = e.root + (fT * .27 + UP * .05)[None] * sale_[:, None]; e.fk()
sobre_leo(e)
sac = ease(t, .38, .92); g0, g1 = v(-2.12, .085, -.34), v(-1.70, .092, -.425); gp = mix(many(g0, F), many(g1, F), sac) + UP * (.035 * np.sin(np.pi * sac))[:, None] + (fT * .16 + UP * .03)[None] * sale_[:, None]; gd_ = unit(mix(many(v(.95, .16, .30), F), many(v(.97, .10, .22), F), sac)); gq = along(gd_, unit(UP * .75 - lT * .66)); en_pistola(e, ELLA, "empuna", gp, gq, -lT * .75 + UP * .55); acomodar(e, ELLA, "R")
ab_ = ease(t, .26, .44); E.shot((-.86, .36, -.40), (-1.80, .268, -.50), 43, {"cerca": (e, caras(her_face(t, [], (), fear=.55, cry=.45 * (1 - ab_), shut=.95 * (1 - ab_)), firme(t, (1.0,)), ease(t, .42, 1.05)))}, {"Armazon": (gp, gq), "Cargador": (gp, gq), "Corredera": (gp, gq)}, ("Sangre",), .50, [light((-1.10, .75, .10), NOC, .62, 1.9, solo=True, esp=.6), light((-.9, .55, -.1), NOC, .30, 1.6, esp=.9), light((-.4, .40, .35), FUE, 0, 2.4, curva=[[k * .1, .30 + .8 * r3.rand()] for k in range(24)])], to_fov=38, shake=.6, polvo={"Sangre": -4.6}, leo=LEO, captura=("cerca",))

# 10. Se levanta delante de la camilla, con una rodilla en el suelo, y pasa bala sin dejar de mirar la puerta.
KI = (-1.12, -.28); YK = 64.; fK, lK = dir_(YK)
def pasa_bala(t, desde, sube=99., nace=None, gaze=PTA, listo=(.30, .075, -.035), mira=(.47, .09, -.02), abajo=(.22, -.12, -.03), sube_a=(.95, .10, .25), hacia=.20):
    """con una rodilla en el suelo (tronco de la captura m_crouch_idle) y la pistola delante del pecho. La izquierda suelta la empuñadura, sube por fuera a la corredera, la echa atrás en `desde`,
    la suelta y vuelve. Los ojos bajan un instante al arma. `nace`: hasta qué segundo se está levantando; `sube`: cuándo apunta."""
    F = len(t); alza = np.ones(F) if nace is None else ease(t, nace - .85, nace); tir = ease(t, desde, desde + .17) * (1 - ease(t, desde + .235, desde + .270)); suel = desde + .235; golpe = np.exp(-((t - suel - .045) / .035) ** 2) * (t > suel - .02)
    e = act(ELLA, t, [("f_idle_breathe_01", 1., .5, None, True), ("m_crouch_idle", 1., .5, np.ones(F), True)], KI, YK); e.root = e.root * v(1, 0, 1) + (UP * .515)[None] - (fK * .17 + UP * .20)[None] * (1 - alza)[:, None]; e.fk(); lean(e, ELLA, -13. + 34. * (1 - alza) + 2.5 * tir); e.turn(ELLA.spine, qaxis_v(np.broadcast_to(UP, (F, 3)).astype(float), np.radians(5. * tir - 2. * golpe))); pk = v(KI[0], 0, KI[1])
    foot(e, ELLA, "L", pk + fK * .40 + lK * .13 + UP * ELLA.b.P0[ELLA.leg["L"][2]][1], fK + UP * .9 + lK * .25, fK + lK * .25); foot(e, ELLA, "R", pk - fK * .36 - lK * .10 + UP * .155, fK * .9 - UP * .8 - lK * .1, fK, 62)   # la rodilla derecha en el suelo
    pecho = gauss(e.P[:, ELLA.spine], 3.); up_ = ease(t, sube, sube + .50); baja = ease(t, desde - .42, desde - .16) * (1 - ease(t, desde + .20, desde + .42)); arma_ = pecho + fK * .27 + UP * .06
    look(e, ELLA, mix(many(gaze - UP * .55, F), arma_ - UP * .05, .38 * baja), mix(many(gaze, F), arma_, baja), w=.9, seed=9, jitter=.008)   # la frente abajo y los ojos arriba: ya no se esconde
    p0, p1, p_ = (pecho + fK * a + UP * b + lK * c for a, b, c in (listo, mira, abajo))
    pos = mix(mix(p_, p0, alza), p1, up_) + sway(t, .003, 4, .5) + fK * (.016 * tir + .013 * golpe)[:, None]; dir0 = unit(fK * .92 + lK * hacia + UP * .17); dirb = unit(fK * sube_a[0] + lK * sube_a[1] + UP * sube_a[2]); d = unit(mix(mix(many(dirb, F), many(dir0, F), alza), unit(gaze - p1), up_) + UP * (.045 * golpe)[:, None]); giro = along(d, unit(UP - lK * .25)); COR = .038
    en_pistola(e, ELLA, "empuna", pos, giro, -lK * .55 - UP * .85 - fK * .1)
    va = ease(t, desde - .46, desde - .06); arco = np.sin(np.pi * va); vu = ease(t, suel + .13, suel + .58); arcv = np.sin(np.pi * vu); cod = lK * .75 - UP * .45; seg = ease(t, suel + .005, suel + .13)
    en_pistola(e, ELLA, "apoya", pos, giro, cod, abre=arco, fuera=np.stack([.075 * arco, .015 * arco, .02 * arco], -1))
    en_pistola(e, ELLA, "corre", pos, giro, cod, w=va, corrida=np.where(t < suel, COR * tir, COR + .050 * seg), abre=np.maximum(arco, .55 * seg), fuera=np.stack([.030 * arco + .012 * seg, .030 * arco + .022 * seg, 0 * t], -1))
    en_pistola(e, ELLA, "apoya", pos, giro, cod, w=vu, abre=arcv, fuera=np.stack([.060 * arcv, .010 * arcv, 0 * t], -1))
    acomodar(e, ELLA, cerca=1.)   # el codo y el giro del antebrazo que dejan derechas las muñecas; las manos no se mueven del arma
    for _ in range(2):   # en el aire, la izquierda pasaba con la muñeca ladeada de más
        x_, l_, n_ = _mano(e, ELLA, "L"); d_ = brazo(e, ELLA, "L")[1]; e.orient(ELLA.arm["L"][2], qm(qaxis_v(n_, LADEA * np.radians(gauss(np.maximum(0, -33. - d_), 1.6)) * (((t > desde - .47) & (t < suel + .58)) | (t < .5))), e.G[:, ELLA.arm["L"][2]]), 1.)
    return e, {"Armazon": (pos, giro), "Cargador": (pos, giro), "Corredera": (pos - qr(giro, np.broadcast_to([0, 0, 1.], (F, 3))) * (COR * tir)[:, None], giro)}
t = E.time(30.0, 32.9); F = len(t); e, ob = pasa_bala(t, 1.45, nace=.62); CA = v(-1.10, 1.075, -.21); LUZ = [[k * .1, .30 + .5 * r3.rand()] for k in range(40)]
E.shot(CA + fK * 1.08 - lK * .54 - UP * .24, CA + fK * .10 - lK * .02 - UP * .13, 34, {"cerca": (e, firme(t, (.35, 1.22)))}, ob, ("Sangre",), .8, [light((.3, 1.3, .9), NOC, .9, 2.6, esp=.9), light((-2.0, 1.5, .8), FAR, .8, 2.6, esp=.9), light((.2, .55, .5), FUE, .45, 1.9, esp=.9, curva=LUZ)], to_aim=CA + fK * .10 - lK * .02 - UP * .10, to_fov=31, shake=.6, polvo={"Sangre": -6.0}, leo=LEO, captura=("cerca",))

# 11. Desde la puerta, a ras de la sangre: ella arrodillada delante de la camilla, apuntando.
t = E.time(32.9, 35.3); F = len(t); e, ob = pasa_bala(t, -2., .18)
E.shot((.46, .40, 1.06), (-.86, .78, -.12), 39, {"isabella": (e, firme(t, (1.5,)))}, ob, ("Sangre",), .8, [light((.6, 1.5, 1.0), NOC, 1.1, 3.4, esp=.9), light((-2.2, 1.6, .7), FAR, 1.1, 3.0, esp=.9), light((.9, .45, -.2), FUE, .9, 2.6, esp=1., curva=[[a, b * 1.9] for a, b in LUZ])], to_cam=(.30, .43, .90), to_aim=(-.90, .80, -.14), shake=.5, polvo={"Sangre": -8.9}, leo=LEO, captura=("isabella",), hasta=35.3)
# 12. El clip de Christopher (Gemini): los infectados avanzan entre la milicia muerta y pasan el cartel PAINE. zombies.ogv, 6,67 s; corta a su segundo plano en 3,125.
# Va entre las mismas franjas negras, que le tapan un pedazo: la vista parte abajo, en los muertos, y sube con los que se acercan.
sube = [[round(q, 3), round(.70 * (1 - (q / 3.12) ** 2.2), 3)] for q in np.linspace(0, 3.12, 14)]
E.d["video"] = dict(at=35.3, archivo="zombies.ogv", db=0., alto=sube + [[3.121, .44]])

# Sonido
EP = [2.9, 1.0, 2.4]; EI = [-1.9, .3, -.5]
def pasos(desde, hasta, d, db, x0, z, vel=VEL, W=W_ * VEL, tono=.74):
    for q in (.04, 1.249):
        for n in range(8):
            k = (q + n * 2.4667 - d) / vel
            if 0 <= k < hasta - desde: E.cue(desde + k, "heavy_step", db, [x0 - W * k, 0, z], tono); E.cue(desde + k + .02, "jolt", .12)
E.cue(0, "hush", E.d["length"] + 3); E.cue(.05, "shed_wind", -17); E.cue(.3, "page", -14, [-1.7, 1.3, .3]); E.cue(5.6, "cloth_move", -15, [1.4, 1.3, 1.2]); E.cue(5.75, "impact_metal", -24, [1.4, 1.3, 1.36], 1.6); E.cue(8.4, "breath_low", -8, [1.5, 1.4, .8])
E.cue(9.35, "impact_metal", 0, EP, .55); E.cue(9.37, "jolt", .35); E.cue(9.9, "gate_chain", -8, EP, .92)
for k, q in enumerate(PISA): E.cue(q, "step_wood", -7, [1.0 - k * .6, 0, .7 - k * .2], 1.05)
E.cue(9.6, "breath_low", -9, [1.6, 1.5, 1.]); E.cue(11.2, "heavy_step", -5, EP, .76); E.cue(12.02, "fall", -13, EI, 1.2); E.cue(12.1, "cloth_move", -8, EI); E.cue(12.4, "heavy_step", -2, [3., 0, 1.5], .74); E.cue(13.4, "heavy_step", 0, [3., 0, 1.], .74); E.cue(12.7, "breath_low", -12, EI)
pasos(14.0, 18.8, .3, 2, 3.05, .66); E.cue(14.5, "gate_chain", -7, [2.4, .6, .9], .92); E.cue(15.9, "creature_breath", -2, [1., 1.8, .6], .62); E.cue(17.2, "gate_chain", -5, [-.4, .6, .9], .92)
E.cue(18.85, "gate_chain", -2, [2.6, .4, -.9], .92); E.cue(18.95, "bite", -6, [2.6, .3, -.9], .8); E.cue(19.1, "fall", -12, [1.8, 0, -.9], .9)
for k in range(5): E.cue(19.3 + k * .97, "heavy_step", -2, [2.6 + .2 * k, 0, .4 + .5 * k], .74); E.cue(19.5 + k * .97, "cloth_move", -7, [2., .1, -.6 + .3 * k], .8)
E.cue(20.4, "pain_man", -7, [1.3, .3, -.8])
# Lo saca: el agarrón de la puerta, el tirón que corta el grito, cuatro golpes afuera y la sangre contra la madera; con el último se calla la música. Skull se va arrastrándolo.
E.cue(16.9, "shed_wind", -17)
MAD, HOJ, AFU = [2.5, .1, 1.3], [1.95, .6, 1.3], [3.0, .6, 2.5]
E.cue(24.02, "cloth_move", -3, MAD, .85); E.cue(24.1, "fall", -6, MAD, .9); E.cue(24.3, "chain_drag", -6, AFU, .9); E.cue(24.42, "hit_light", -9, HOJ, .8); E.cue(24.5, "pain_man", 1, MAD); E.cue(24.82, "cloth_move", -4, MAD, .8); E.cue(24.88, "pain_man", 0, MAD, 1.06); E.cue(25.22, "cloth_move", -3, MAD, .8); E.cue(25.28, "pain_man", 1, MAD, 1.02)
E.cue(25.58, "heavy_step", 1, AFU, .74); E.cue(25.64, "cloth_move", 0, MAD); E.cue(25.66, "death", 4, AFU, 1.04); E.cue(25.66, "jolt", .3); E.cue(25.86, "fall", 0, AFU, .75)
for k, (q, voz, db, tono) in enumerate([(26.30, "pain_man", 2, .94), (26.85, "death", 3, .88), (27.30, "pain_man", -1, .82), (27.95, None, 0, 1.)]):
    E.cue(q, "head_heavy" if k == 3 else "hit_heavy", 3 + k * .5, AFU, .74); E.cue(q + .02, "bite", 1, AFU, .62); E.cue(q + .09, "blood_splat", [0, 1, 1, 4][k], HOJ if k % 2 else [2.6, .3, 1.0], 1. - .06 * k); E.cue(q + .02, "jolt", [.25, .3, .3, .5][k])
    if voz: E.cue(q + .10, voz, db, AFU, tono)
E.cue(28.36, "fall", -5, AFU, .7); E.cue(28.75, "creature_breath", -5, [3.2, 1.7, 2.8], .62); E.cue(28.74, "breath_low", -5, EI)
for q, x in ((29.25, 3.4), (30.2, 4.4), (31.1, 5.6)): E.cue(q, "heavy_step", -3 - (q - 29.) * 3., [x, 0, 3.6 + (x - 3.4)], .74); E.cue(q + .25, "chain_drag", -9 - (q - 29.) * 3., [x, 0, 3.6 + (x - 3.4)], .85)
for q, db in ((28.62, -4), (29.55, -7), (30.45, -9), (31.1, -9), (32.05, -9), (33.05, -7), (33.85, -9), (34.5, -8)): E.cue(q, "drip", db, [1.9, .1, 1.1], .8)
E.cue(29.0, "cloth_move", -7, EI); E.cue(29.2, "weapon_equip", -6, [-1.9, .1, -.4], .95); E.cue(29.7, "cloth_move", -7, EI, .92); E.cue(30.12, "cloth_move", -5, [-1.2, .5, -.4]); E.cue(30.64, "step_wood", -2, [-1.2, 0, -.4], .82)
E.cue(31.42, "slide_rack", 4, [-.9, 1.05, -.1]); E.cue(32.35, "breath_low", -4, [-1.1, 1.1, -.3]); E.cue(33.1, "cloth_move", -9, [-1.1, .9, -.3])
for q, n_, db in ((33.45, "groan_far", 0), (34.25, "groan_far", 3), (34.85, "groan", -5)): E.cue(q, n_, db, [6., 1., 4.])
E.cue(41.5, "dead_silence", 12)   # en el negro no quedan ni los grillos
# Música: crece con la nómina y la marca; el golpe afuera; la cuerda debajo de la camilla. Calla en «Señorita… ayúdeme.» y con el último golpe; vuelve cuando ella pasa bala y crece con los infectados hasta el corte a negro.
E.music("title", 1, 0., [0, -60], [1.5, 3], [6, 3], [9.2, 5], [9.35, -60])
E.music("tension", 2, 49.15, [9.25, -60], [9.35, 1], [11.2, -2], [11.8, -60])
E.music("tension", 2, 8., [11.2, -60], [12.2, 3], [18.5, 5], [20, 3], [20.75, -60])
E.music("tension", 2, 32.6, [23.9, -60], [24.05, 0], [27.93, 1], [28.05, -60])
E.music("title", 1, 22.5, [31.64, -60], [31.9, -2], [35.2, 1], [35.35, 4], [41.86, 6], [41.94, -60])
E.write()
