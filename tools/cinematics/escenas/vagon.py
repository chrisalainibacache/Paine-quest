"""El vagón (final del capítulo 2). La lista con su nombre, la mano hundida que calza con la suya, y él que vuelve a buscar un cadáver que no estaba muerto.
El teléfono la delata. Uso: python3 tools/cinematics/escenas/vagon.py"""
import os, sys, json; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ISA = "res://assets/characters/isabella/isabella.glb"; A = SOLDADO; CAM = (-2.6, -.55); DED = .86; dedos_cortos(ELLA, DED)   # de cerca, los dedos del modelo se veían larguísimos
E = Reel("vagon", 34.0, {"isabella": dict(model=ISA, hands=["isabella", "cerca"], dedos=DED), "cerca": dict(model=ISA, close_up=True, hands=["isabella", "cerca"], dedos=DED), "primera": dict(model=ISA, without=["Cara"], hands=["isabella", "primera"], dedos=DED), "soldado": dict(model="res://assets/characters/milicia/soldado.glb")}, {},
         sala="res://levels/tracks/vagon_reventado.tscn", hide=["Enemies/Muerto1", "Interactables/ListBoard", "Interactables/ListSheet"], brazos=True, bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"), fin=[-1.7, .05, .45, 200], negro=33.62)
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
tl.mensajes("01:02", 1, "1 raya", "en línea", [("h", "00:54"), ("<", "Isa"), ("<", "No mires"), ("h", "01:02"), ("<", "Isabella, encontré ayuda."), ("<", "Respóndeme.")]).save(E.out + "/ayuda.png"); P["Telefono"] = dict(telefono="ayuda.png")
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
YT = 90; TE = v(-2.58, .150, -.56); fT, lT = dir_(YT); LEO = [[-1.98, 0, -.92], -112, "LieIdle"]
def tendida(t, gaze, eyes=None, start=1., w=.7, seed=5):
    """de guata bajo la camilla, el pecho despegado del suelo: la izquierda rodeando a la gata y la derecha en el suelo (en la boca, de cerca, los
    dedos se veían larguísimos)."""
    F = len(t); p = act(ELLA, t, [("f_idle_breathe_01", start, .6, None, True)], (TE[0], TE[2]), YT, False); p.root = p.root * 0 + TE; p.fk(); p.turn(0, qaxis(tuple(lT), np.radians(86.))); p.turn(ELLA.spine, qaxis_v(np.broadcast_to(lT, (F, 3)).astype(float), np.radians(-20. + .8 * np.sin(t * 2 * np.pi * .75)))); p.turn(ELLA.neck, qaxis(tuple(lT), np.radians(-30.))); p.turn(ELLA.head, qaxis(tuple(lT), np.radians(-22.)))
    for sd, m, k in (("L", 1, .84), ("R", -1, .80)): a = ELLA.leg[sd]; ft = TE - fT * k + lT * m * .11 + v(0, -.045, 0); p.reach(a[0], a[1], a[2], many(ft, F), many(v(0, -1, 0) + lT * m * .5, F), 1.); p.orient(a[2], qm(np.broadcast_to(qaxis(tuple(lT), np.radians(150.)), (F, 4)), np.broadcast_to(qm(qaxis((0, 1., 0), np.radians(float(YT))), ELLA.b.R[a[2]]), (F, 4))), 1.)
    look(p, ELLA, gaze, eyes, w, max_head=.7, seed=seed, jitter=.012); hand(p, ELLA, "L", v(-2.10, .175, -.84), lT * .9 + v(0, -.4, 0) - fT * .3); palm(p, ELLA, "L", unit(fT * .92 + lT * .10 + UP * .10), unit(-lT * .45 - UP * .9)); curl(p, ELLA, "L", 24, 10)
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

# 8. No puede hacer nada. Lo oye todo.
t = E.time(24.0, 27.6); F = len(t); aq = v(2.9, .6, 1.8); r2 = np.random.RandomState(6); e = tendida(t, aq, start=6., seed=11); cr = ease(t, 1.5, 2.6)
E.shot((-1.10, .34, -.36), CU(e), 29, {"cerca": (e, her_face(t, [], (), fear=1. - .5 * cr, cry=.55 * cr, shut=.9 * ease(t, 1.55, 1.75) * (1 - ease(t, 2.7, 2.95))))}, None, (), .45, [light((-1.15, .70, .05), LUN, .55, 1.9, solo=True), light((-.4, .45, .3), FUE, 0, 2.4, curva=[[k * .12, .25 + .75 * r2.rand()] for k in range(31)])], to_fov=26, leo=LEO)

# 9. El teléfono.
t = E.time(27.6, 30.2); F = len(t); TP = v(-1.60, .012, -.56); vi = unit(v(-.42, .90, .02)); U, N = axes(many(vi, F), v(1, .2, 0)); tib = many(TP, F) + v(0, .001, 0) * 1. + np.stack([.0016 * np.sin(t * 160), 0 * t, .0012 * np.sin(t * 143)], -1) * (t < 1.95)[:, None]; ob = TP + N[0] * .31 + U[0] * .022
e = tendida(t, v(-1.2, .0, -.55), start=9.); w = ease(t, 1.55, 1.95); hand(e, ELLA, "R", mix(many(v(-1.80, .10, -.30), F), many(TP + v(-.070, .046, .012), F), w) + UP * (.05 * np.sin(np.pi * w))[:, None], -lT * .8 + UP * .6); palm(e, ELLA, "R", unit(fT * .98 + lT * .12), v(0, -1, 0)); curl(e, ELLA, "R", 22, 12, spread=.35)
E.shot(ob, ob - N[0], 34, {"primera": (e, None)}, {"Telefono": pose_of(tib, U, N)}, (), .45, [dict(en="Telefono", p=[0, 0, .10], c=[.95, .85, .70], e=.10, r=1.2, esp=.05, curva=[[0, .10], [1.75, .10], [1.95, .02], [9, .02]]), light((-1.0, .6, 0.), LUN, .22, 1.6)], up=U[0], to_fov=30, shake=.7)

# 10. Los gritos ya no están. Los pasos vuelven, y la luz le sube por la cara.
t = E.time(30.2, 34.0); F = len(t); e = tendida(t, mix(many(v(2.6, .4, 1.0), F), many(v(.4, 1.1, .3), F), ease(t, 1.0, 2.8)), start=12., seed=17, w=.7)
E.shot((-1.08, .32, -.38), CU(e, -.01), 30, {"cerca": (e, her_face(t, [], (.5,), fear=1., gasp=.35, cry=.25))}, None, (), .40, [light((-1.15, .70, .05), LUN, .45, 1.9, solo=True), light((-.75, .20, .05), FUE, 0, 2.2, curva=[[0, 0], [.9, .05], [1.7, .35], [2.3, .75], [3.2, 1.9], [3.36, 2.2], [3.42, 0], [9, 0]])], to_fov=26, leo=LEO)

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
E.cue(24.15, "fall", -3, EP, .8); E.cue(24.35, "pain_man", 1, EP); E.cue(24.9, "impact_metal", -4, EP, .6); E.cue(25.15, "death", 2, EP, .92); E.cue(25.7, "bite", -1, EP, .7); E.cue(26.1, "pain_man", 0, EP, .95); E.cue(26.5, "bite", 0, EP, .65); E.cue(26.8, "death", 0, EP, .82); E.cue(26.2, "breath_low", -10, EI)
E.cue(27.65, "phone_ring", 2, [-1.6, .1, -.6]); E.cue(27.65, "vibrate", 400); E.cue(28.0, "death", -2, EP, .75)
E.cue(30.9, "drip", -12, EP, .7); E.cue(31.5, "heavy_step", -3, [2.6, 0, 1.2], .74); E.cue(32.3, "heavy_step", 1, [1.2, 0, .7], .74); E.cue(32.32, "jolt", .15); E.cue(33.1, "heavy_step", 5, [-.3, 0, .4], .72); E.cue(33.12, "jolt", .35); E.cue(32.7, "creature_breath", -1, [.2, 1.6, .5], .6); E.cue(33.38, "impact_metal", 3, [-.6, .7, 0.], .45)
# Música: crece con la nómina y la marca; el golpe afuera; la cuerda debajo de la camilla. Calla en «Señorita… ayúdeme.» y con el teléfono, y vuelve con los pasos.
E.music("title", 1, 0., [0, -60], [1.5, 3], [6, 3], [9.2, 5], [9.35, -60])
E.music("tension", 2, 49.15, [9.25, -60], [9.35, 1], [11.2, -2], [11.8, -60])
E.music("tension", 2, 8., [11.2, -60], [12.2, 3], [18.5, 5], [20, 3], [20.75, -60])
E.music("tension", 2, 34.4, [23, -60], [24.05, 0], [25.6, -1], [26.6, -60])
E.music("title", 1, 31., [30.3, -60], [31.5, 0], [33.4, 4], [33.62, -60])
E.write()
