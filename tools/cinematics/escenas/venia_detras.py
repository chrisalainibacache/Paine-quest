"""«El que venía detrás» (túnel oeste de la vía norte): el paso al capítulo 2. Isabella va saliendo cuando un pasajero herido la alcanza y le pide la
mano. Skull lo engancha del tobillo y se lo arranca hacia lo oscuro; ella corre y el túnel se viene abajo a su espalda.
A Skull se le ve de a poco: la brasa, las botas, el gancho, su espalda perdiéndose, y al final su silueta encendida mientras cae la bóveda.
Uso: python3 tools/cinematics/escenas/venia_detras.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image

ISA = "res://assets/characters/isabella/isabella.glb"; A = PASAJERO; DED = .86; dedos_cortos(ELLA, DED)   # los dedos de «El vagón»
E = Reel("venia_detras", 31.4, {"isabella": dict(model=ISA, mochila_blanda=True, hands=["isabella", "cerca"], dedos=DED), "cerca": dict(model=ISA, close_up=True, mochila_blanda=True, hands=["isabella", "cerca"], dedos=DED), "pasajero": dict(model="res://assets/characters/pasajero/pasajero.glb")},
         dict(Telefono=dict(telefono="pantalla.png"), Haz=dict(caja=[.001, .001, .001], sombra=False), Destello=dict(cuadro=[.62, .62], png="destello.png", suma=True, plano=True, mira_camara=True, sombra=False), Polvo=dict(polvo=True, radio=2.3, p=[-9.7, .25, 0]), Nube=dict(polvo=True, radio=1.9, p=[-8.5, .75, .1])),
         sala="res://levels/tracks/track_north.tscn", bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"), derrumbe="Interactables/WestCollapse", brazos=True, fin=[-7.4, .05, .8, -112.])
tl.mensajes("00:46", 6, None, "última vez 00:29", [("<", "NO vengas a Alameda"), ("h", "00:46"), (">", "Ya salí de la estación"), ("x", "No enviado")], pie="Sin señal").save(E.out + "/pantalla.png")
y_, x_ = np.mgrid[:256, :256] / 127.5 - 1.; r_ = np.hypot(x_, y_); q_ = np.clip(np.exp(-(r_ / .055) ** 2) * 1.2 + .34 * np.exp(-r_ / .11) + .16 * np.exp(-np.abs(y_) / .012) * np.exp(-np.abs(x_) / .30), 0, 1) * np.clip((1 - r_) / .3, 0, 1)
Image.fromarray(np.concatenate([np.full((256, 256, 3), (236, 244, 255), "u1"), (q_ * 255).astype("u1")[..., None]], -1)).save(E.out + "/destello.png")   # el flash del celular, visto de frente
FUE = (1., .46, .18); LUN = (.55, .68, 1.); TEL = (.93, .96, 1.); NEGRO = .20   # cuánta de la luz pareja de la noche entra al túnel
G = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "skull_gancho.json"))); PT = np.array(G["punta"]); LA = G["largo"]


def skull(clip, ruta, desde=0., vel=1., giros=None, brasa=None, lazo=True): return dict(clip=clip, ruta=[list(map(float, r)) for r in ruta], desde=desde, vel=vel, lazo=lazo, giros=giros or {}, **(dict(brasa=brasa) if brasa else {}))
def linterna(e=9., curva=None, ang=30., r=13.): return dict(en="Haz", p=[0, 0, 0], d=[0, 0, -1.], c=list(TEL), e=e, r=r, ang=ang, sombra=True, esp=.3, **(dict(curva=curva) if curva else {}))
def alumbra(p, c, hacia, side="L", who=ELLA):
    """el celular de linterna: la pantalla hacia ella y la luz, que sale por atrás, hacia `hacia`. El haz va aparte: no tiembla con la muñeca."""
    d = unit(np.asarray(hacia, float) - c); c, U, N = in_hand(p, c, -d, side, who); h = c + U * .07 + d * .16; return dict(Telefono=pose_of(c, U, N), Haz=(h, along(-unit(np.asarray(hacia, float) - h))))
def pecho(p, yaw, ad=.34, la=.16, al=1.22):
    """delante del pecho, al lado izquierdo."""
    f, l = dir_(yaw); return p.root * v(1, 0, 1) + f * ad + l * la + UP * al
def isa(t, at, yaw, gaze, clip="f_idle_nervous_01", start=2., eyes=None, w=.9, **k): return look(act(ELLA, t, [(clip, start, .7, None, True)], at, yaw), ELLA, gaze, eyes, w, **k)
def herida(p, yaw, side="L", w=1.):
    """la mano izquierda apretada en el costado."""
    f, l = dir_(yaw); m = 1 if side == "L" else -1; s = p.P[:, A.spine]; hand(p, A, side, s + f * .135 + l * .060 * m - UP * .20, l * m * .9 - UP * .5 - f * .3, w); palm(p, A, side, -l * m * .95 - UP * .30 + f * .10, -f, w); curl(p, A, side, 20, 12, w)
def rengo(t, x0, vel, z=0., desde=.3):
    p = camina(A, t, "m_walk_bruised", desde, vel, (x0, z), 90); lean(p, A, 9); herida(p, 90); return p


# 1. Va saliendo. Viene hacia la cámara con la luz del celular; atrás, nada. Una voz.
t = E.time(0, 4.0); F = len(t); X1 = -16.4; e = camina(ELLA, t, "f_walk_slow_01", .1, 1.25, (X1, .05), 90); oye = ease(t, 2.75, 3.15); cab = e.P[:, ELLA.head]; fr = v(1., 0, 0)
look(e, ELLA, mix(cab + fr * 3 - UP * .35, cab + v(.25, .05, -1.5), oye), eyes_at=mix(cab + fr * 3 - UP * .35, cab + v(-1.2, .0, -1.5), ease(t, 2.65, 2.85)), w=.85, max_head=1.2); c = pecho(e, 90) + sway(t, .012, 4, 1.3); T_ = alumbra(e, c, c + fr * 3 - UP * 1.25 + sway(t, .25, 9, .8))
T_["Destello"] = (T_["Haz"][0], np.zeros((F, 4)) + v(0, 0, 0, 1.))
E.shot((-13.1, 1.40, .62), (-16.4, 1.38, 0), 40, {"isabella": (e, her_face(t, [], (.8, 2.6), fear=.35 + .45 * oye, firm=.2))}, T_, (), .10, [linterna(9., ang=34.), light((-10.0, 2.2, .7), LUN, 4.6, 8.), light((-13.2, 1.8, 1.0), LUN, 1.7, 5., solo=True), light((-13.4, .9, -.6), TEL, .5, 3.5, solo=True)],
       to_cam=(-9.5, 1.42, .58), to_aim=(-12.6, 1.40, 0), tiene={"Telefono": ("isabella", "L")}, aire=NEGRO * 1.5, shake=.7)
E.say(2.55, 4.6, "Pasajero: ¡Señorita! ¡Espéreme!")

# 2. Se da vuelta: por encima de su hombro, la luz lo encuentra.
I2 = (-12.0, .10); t = E.time(4.0, 6.9); F = len(t); p = rengo(t, -17.7, 1.35, -.05); hp = p.P[:, A.head]; e = isa(t, I2, -90, hp, start=8.); c = pecho(e, -90, .36, .20, 1.26) + sway(t, .008, 5, 1.1); T_ = alumbra(e, c, mix(many(v(-15.2, .1, .5), F), hp - UP * .55, ease(t, .15, .75)))
look(p, A, many(v(I2[0], 1.55, I2[1]), F), w=.75); face(p, t, [(.75, 1.7, "No me deje aquí. Por favor.")], worry=.8, pain=.35 + .2 * noise(t, .6, 3), jaw=.05, blinks=(.4, 2.2))
E.shot((-11.15, 1.66, -.62), (-15.5, 1.22, .06), 38, {"isabella": (e, None), "pasajero": (p, None)}, T_, (), .10, [linterna(10., ang=26.), light((-11.6, 2.1, -.3), LUN, .7, 2.6, solo=True)], to_aim=(-14.6, 1.30, .02), to_fov=35, tiene={"Telefono": ("isabella", "L")}, aire=NEGRO, shake=.8)
E.say(4.75, 6.85, "Pasajero: No me deje aquí. Por favor.")

# 3. Ella le da la mano.
I3 = (-12.52, -.02); P3 = (-13.42, .03); t = E.time(6.9, 9.5); F = len(t); f_, l_ = dir_(-90); toma = ease(t, .35, 1.15); H = v(-12.99, 1.06, .0)
p = act(A, t, [("m_idle_cough_01", .4, .7, None, True)], P3, 90); lean(p, A, 10); herida(p, 90); e = isa(t, I3, -90, p.P[:, A.head], start=11., w=.8)
hand(p, A, "R", mix(p.P[:, A.arm["R"][0]] + v(.18, -.42, .06), H + v(-.075, -.004, .022) + sway(t, .004, 7), toma), v(-.5, -1, .5)); palm(p, A, "R", v(1, .06, 0), v(0, 0, -1.)); curl(p, A, "R", 14 + 26 * toma, 14)
hand(e, ELLA, "R", mix(e.P[:, ELLA.arm["R"][0]] + v(-.20, -.34, -.03), H + v(.075, .004, -.022) + sway(t, .004, 7), toma), v(.5, -1, -.5)); palm(e, ELLA, "R", v(-1, .04, 0), v(0, 0, 1.)); curl(e, ELLA, "R", 12 + 28 * toma, 14)
c = pecho(e, -90, .24, .27, 1.30) + sway(t, .006, 5, 1.); T_ = alumbra(e, c, many(v(-13.6, 1.15, .1), F)); look(p, A, e.P[:, ELLA.head], w=.7); face(p, t, [], worry=.7, pain=.3, jaw=.07, blinks=(.6, 1.9))
E.shot((-12.86, 1.50, -1.46), (-12.98, 1.33, 0), 60, {"cerca": (e, her_face(t, [(.55, 1.6, "Deme la mano. Falta poco.")], (.3, 2.1), fear=.25, firm=.5)), "pasajero": (p, None)}, T_, (), .10, [linterna(1.5, ang=46.), light((-12.0, 1.9, -.9), LUN, 1.0, 3., solo=True), light((-13.6, 1.9, -1.0), TEL, .30, 2.4, solo=True), light((-12.6, 2.2, -.6), LUN, .8, 4.)],
       to_cam=(-12.90, 1.47, -1.36), to_fov=56, tiene={"Telefono": ("cerca", "L")}, toca={("cerca", "R"): e.P[:, ELLA.arm["R"][2]], ("pasajero", "R"): p.P[:, A.arm["R"][2]], ("pasajero", "L"): p.P[:, A.arm["L"][2]]}, aire=NEGRO)
E.say(7.35, 9.4, "Isabella: «Deme la mano. Falta poco.»")

# 4. Su cara. Atrás, en lo negro, se prende una brasa, y se apaga.
t = E.time(9.5, 13.1); F = len(t); p = act(A, t, [("m_idle_cough_01", 1.6, .6, None, True)], P3, 90); lean(p, A, 8); herida(p, 90); ojo = v(I3[0], 1.56, I3[1]); mi = ease(t, 1.15, 1.45)
look(p, A, mix(many(ojo, F), many(v(-12.3, 1.30, 1.1), F), mi * .55), eyes_at=mix(many(ojo, F), many(v(-13.2, 1.5, 1.6), F), ease(t, 1.05, 1.2) * (1 - ease(t, 1.95, 2.1))), w=.8); face(p, t, [(2.05, 1.35, "Yo no venía solo.")], worry=.70 + .55 * mi, pain=.25 * (1 - mi), jaw=.07 + .10 * mi, lids=-.28 * mi, blinks=(.5,), amp=.9)
E.shot((-12.62, 1.60, -.18), (-13.44, 1.55, .06), 40, {"pasajero": (p, None)}, None, (), .08, [light((-12.55, 1.42, .42), TEL, .75, 2.2, solo=True), light((-12.7, 1.9, -.6), LUN, .35, 2.2, solo=True), light((-19.0, 1.35, -.33), FUE, 0, 2.2, curva=[[0, 0], [.9, 0], [1.5, .30], [2.3, .45], [2.62, .04], [2.75, 0]])],
       to_cam=(-12.72, 1.59, -.16), to_fov=36, aire=NEGRO * .7, shake=.5, bestia=skull("quieto", [[0, -20.0, 0, -.30, 90]], 0., brasa=[[0, 0], [.9, 0], [1.5, 1.1], [2.3, 1.7], [2.62, .1], [2.75, 0]]))
E.say(11.5, 13.05, "Pasajero: Señorita… yo no venía solo.")

# 5. Abajo: las botas detrás de sus zapatos y el gancho en el tobillo.
VA = .776; YS = -90.; fs, ls = dir_(YS); VS = .85
def punta(t, vel=VS, desde=0.):
    """dónde va la punta del gancho respecto de Skull, según su andar de arrastrar."""
    k = ((desde + t * vel) % LA) * 30.; q = np.stack([np.interp(k, np.arange(len(PT)), gauss(np.pad(PT[:, i], 6, "wrap"), 1.2)[6:-6]) for i in range(3)], -1); return ls * q[:, :1] + UP * q[:, 1:2] + fs * q[:, 2:3]
def anda(S0, dur, vel=VS): return [[0, *S0, YS], [dur, *(S0 + fs * VA * vel * dur), YS, 1]]
CAZA = .42; t = E.time(13.1, 14.1); F = len(t); TOB = v(-13.60, .12, -.12); S5 = (TOB - punta(np.array([CAZA]))[0] - fs * VA * VS * CAZA) * v(1, 0, 1); gan = S5 + fs * (VA * VS * t)[:, None] + punta(t); tira = ease(t, CAZA, CAZA + .34); suj = ease(t, CAZA - .08, CAZA + .26)
p = act(A, t, [("m_idle_cough_01", 5., .6, None, True)], P3, 90); PIE = dict(L=p.P[:, A.leg["L"][2]].copy(), R=p.P[:, A.leg["R"][2]].copy(), qL=p.G[:, A.leg["L"][2]].copy()); lean(p, A, 8 + 40 * tira); p.root = p.root + v(-.22, -.34, 0) * tira[:, None]; p.fk(); a = A.leg["R"]; p.reach(a[0], a[1], a[2], mix(PIE["R"], gan + v(.06, .03, .05), suj), many(v(.6, -.6, .1), F), 1.); a = A.leg["L"]; p.reach(a[0], a[1], a[2], PIE["L"], many(v(1., 0, .15), F), 1.); p.orient(a[2], PIE["qL"], 1.)
E.shot((-12.55, .26, -.92), (-13.75, .30, -.05), 46, {"pasajero": (p, None)}, None, (), .10, [light((-12.3, 1.0, -.5), TEL, 1.6, 3.4), light((-14.9, .9, -.7), FUE, 0, 3.6, curva=[[0, .1], [.10, .5], [.34, 3.6], [1.2, 4.6]])], to_aim=(-13.95, .34, -.05), aire=NEGRO, shake=1.,
       bestia=skull("arrastrar", anda(S5, 1.2), 0., VS, brasa=[[0, .3], [.34, 2.2]]))


def tirado(t, pel, rum, tob, mano=None, mira=None, lines=(), arana=1., susto=1.):
    """de guata, arrastrado de `tob` (el tobillo derecho). `mano`: a qué se aferra la derecha; lo demás araña el ripio."""
    F = len(t); rum = np.broadcast_to(np.asarray(rum, float), (F,)); y = np.radians(rum); f = np.stack([np.sin(y), 0 * y, np.cos(y)], -1); l = np.stack([np.cos(y), 0 * y, -np.sin(y)], -1); one = np.ones(F)
    p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], (0, 0), rum, False); p.root = pel.copy(); p.fk(); p.turn(0, qaxis_v(l, np.radians(86.) * one)); p.turn(A.spine, qaxis_v(l, np.radians(-17. * one + 2. * np.sin(t * 9)))); p.turn(A.neck, qaxis_v(l, np.radians(-34. * one)))
    for sd, m, fa in (("L", 1, 0.), ("R", -1, .5)):
        a = A.arm[sd]; s = p.P[:, a[0]]; k = (t * 1.25 + fa) % 1.; tira = np.where(k < .60, np.cos(np.pi * k / .60), -np.cos(np.pi * (k - .60) / .40)); alza = np.where(k < .60, 0, np.sin(np.pi * (k - .60) / .40) ** 2); g = (s + f * (.40 + .12 * tira * arana)[:, None] + l * m * .16) * v(1, 0, 1) + UP * (.045 + .09 * alza * arana)[:, None]
        w = one * 0 if mano is None or sd == "L" else mano[1]; g = mix(g, many(mano[0], F), w) if w.max() > 0 else g; hand(p, A, sd, g, l * m * .9 + UP * .5); palm(p, A, sd, unit(f + l * m * .10 - UP * .05), mix(many(v(0, -1, 0), F), many(v(0, .35, -.95), F), w)); curl(p, A, sd, (18 + 34 * arana * (tira < .6)) * (1 - w) + 40 * w, 12)
    for sd, m in (("L", 1), ("R", -1)):
        a = A.leg[sd]; ft = pel - f * .80 + l * m * .17 + v(0, -.045, 0) + (f * .10 + UP * .10) * (np.sin(t * 7.5) * .5 + .5)[:, None]; ft = ft if sd == "L" else tob; p.reach(a[0], a[1], a[2], ft, many(v(0, -1, 0), F) + l * m * .6, 1.); p.orient(a[2], qm(qaxis_v(l, np.radians(150. if sd == "L" else 118.) * one), qm(qaxis_v(np.broadcast_to(UP, (F, 3)).astype(float), y), np.broadcast_to(A.b.R[a[2]], (F, 4)))), 1.)
    if mira is not None: look(p, A, mira, w=.85, max_head=.9)
    face(p, t, lines, worry=.9 * susto, pain=.55 * susto, jaw=.16 + .16 * susto, lids=-.15 * susto, blinks=(9.,)); return p


# 6. No lo suelta. La cadena tira más que ella.
SUELTA = 1.95; t = E.time(14.1, 16.7); F = len(t); jalon = .12 * ease(t, .30, .48) + .13 * ease(t, .95, 1.12) + .16 * ease(t, 1.60, 1.85); ido = np.maximum(0, t - SUELTA); ido = 1.5 * ido ** 1.6; X = -(jalon + ido); H6 = v(-13.06, .44, -.02) + v(1., .02, 0) * X[:, None] + sway(t, .012, 31, 3.) * (t < SUELTA)[:, None]
pel = v(-13.98, .150, .0) + v(1., 0, 0) * X[:, None]; tob = pel + v(-.80, .20, -.10); suel = ease(t, SUELTA - .10, SUELTA + .34)
p = tirado(t, pel, 90. + 3 * noise(t, 1.2, 4), tob, (H6 + v(-.075, -.01, .02) - UP * (.30 * suel)[:, None], np.ones(F)), many(v(-12.4, 1.05, .0), F), [(.35, 1.5, "¡No me suelte! ¡No me suelte!")], arana=.6)
e = act(ELLA, t, [("f_idle_nervous_01", 3., .7, None, True), ("m_crouch_idle", 1., .6, np.ones(F), True)], np.stack([-12.53 - .82 * jalon, 0 * t + .05], -1), -90, False); lean(e, ELLA, 8 + 8 * jalon / .41 - 9 * ease(t, SUELTA, SUELTA + .3)); f_, l_ = dir_(-90)
e.root = e.root + UP * .045; e.fk()   # la captura la deja con las zapatillas metidas en el ripio
for sd_, y_ in (("L", .095), ("R", .165)): j_ = ELLA.leg[sd_]; q0 = e.G[:, j_[2]].copy(); pie = e.P[:, j_[2]].copy(); pie[:, 1] = y_; e.reach(j_[0], j_[1], j_[2], pie, None, 1.); e.orient(j_[2], q0, 1.)
mh = mix(H6 + v(.075, .01, -.02), H6[int(SUELTA * FPS)] + v(.10, .06, -.02) + 0 * H6, suel); hand(e, ELLA, "R", mh, v(.4, -1, -.6)); palm(e, ELLA, "R", v(-1, -.15, 0), v(0, -.25, 1.)); curl(e, ELLA, "R", 42 - 34 * suel, 14); hand(e, ELLA, "L", mix(H6 + v(.03, .045, .075), H6[int(SUELTA * FPS)] + v(.10, .10, .12) + 0 * H6, suel), v(.4, -1, .8)); palm(e, ELLA, "L", v(-1, -.35, -.2), v(0, -.4, -1.)); curl(e, ELLA, "L", 44 - 34 * suel, 14); look(e, ELLA, p.P[:, A.head] + UP * .42, p.P[:, A.head], w=.8)
SUELO = dict(Telefono=(many(v(-12.62, .012, .62), F), np.broadcast_to(pose_of(None, *axes(v(.12, 1., .1), v(-1, 0, 0)))[1], (F, 4))), Haz=(many(v(-12.70, .16, .58), F), np.broadcast_to(along(-unit(v(-14.6, .35, -.10) - v(-12.70, .16, .58))[None]), (F, 4))))
E.shot((-13.00, .74, -1.40), (-13.16, .54, 0), 56, {"cerca": (e, her_face(t, [(.1, .9, "¡No!")], (), fear=1., gasp=.4, firm=.3)), "pasajero": (p, None)}, SUELO, (), .10, [linterna(3.0, ang=44.), light((-12.0, 1.7, -.8), LUN, 1.1, 3.2), light((-14.7, .9, -.5), FUE, 2.4, 3.4), light((-12.9, 1.0, -1.1), TEL, .35, 1.8, solo=True)],
       to_aim=(-13.45, .50, 0), to_fov=54, aire=NEGRO, shake=2.2)
E.say(14.35, 16.4, "Pasajero: ¡No me suelte! ¡No me suelte!")

# 7. Se lo lleva a lo oscuro. La luz del celular en el suelo parpadea y se corta.
V7 = 1.9; t = E.time(16.7, 20.0); F = len(t); S7 = v(-15.75, 0, -.45); S_ = S7 + fs * (VA * V7 * t)[:, None]; tob = S_ + punta(t, V7) - UP * .05; pel = np.zeros((F, 3)); cab = np.zeros((F, 3)); pel[0] = tob[0] * v(1, 0, 1) + v(.80, 0, 0); cab[0] = pel[0] + v(.62, 0, .05)
for k in range(1, F): q = tob[k] * v(1, 0, 1); d_ = q - pel[k - 1]; n = np.linalg.norm(d_); pel[k] = pel[k - 1] + d_ * max(0, 1 - .80 / n); d_ = pel[k] - cab[k - 1]; n = np.linalg.norm(d_); cab[k] = cab[k - 1] + d_ * (1 - .62 / n)
dr = cab - pel; p = tirado(t, pel + UP * .135, np.degrees(np.unwrap(np.arctan2(dr[:, 0], dr[:, 2]))), tob, None, many(v(-12.4, .8, .2), F), [(.3, 1.2, "¡Por favor! ¡Por…!")])
E.shot((-12.15, .52, .34), (-14.6, .42, -.10), 44, {"pasajero": (p, None)}, {k_: (np.repeat(x[0][:1], F, 0), np.repeat(x[1][:1], F, 0)) for k_, x in SUELO.items()}, (), .10, [linterna(3.6, ang=30., curva=[[0, 2.6], [.6, 3.6], [1.30, 4.6], [1.34, .8], [1.42, 4.8], [1.90, 5.], [1.94, .4], [2.02, 5.], [2.35, 5.], [2.40, 0], [9, 0]]), light((-12.6, 1.7, -.6), LUN, .7, 3.), dict(en="Haz", p=[0, .2, 0], c=list(TEL), e=.0, r=.1)],
       to_aim=(-15.6, .50, -.10), aire=NEGRO, shake=1.4, bestia=skull("arrastrar", [[0, *S7, YS], [3.6, *(S7 + fs * VA * V7 * 3.6), YS, 1]], 0., V7, brasa=[[0, 1.5], [2.3, 1.5], [2.8, .25], [3.4, .2]]))
E.say(16.95, 18.9, "Pasajero: ¡Por favor! ¡Por…!")

# 8. Silencio. Le queda la mano en el aire. Y la luz naranja le empieza a subir por la cara.
t = E.time(20.0, 23.0); F = len(t); I8 = np.stack([-12.42 + .10 * ease(t, 2.2, 2.7), 0 * t + .05], -1); e = act(ELLA, t, [("f_idle_nervous_01", 6., .6, None, True)], I8, -90); lean(e, ELLA, 12 - 8 * ease(t, 1.5, 2.2)); vac = v(-19., 1.2, 0); look(e, ELLA, mix(many(vac, F), many(v(-19., 2.1, 0), F), ease(t, 1.5, 2.1)), w=.85)
hand(e, ELLA, "R", e.P[:, ELLA.arm["R"][0]] + v(-.36, -.20, .10) - UP * (.22 * ease(t, .9, 1.9))[:, None] + sway(t, .006, 8, 2.2), v(.3, -1, -.4)); palm(e, ELLA, "R", v(-1, -.1, .1), v(0, -.5, .9)); curl(e, ELLA, "R", 16, 10)
E.shot((-13.42, 1.36, -.42), (-12.42, 1.45, .02), 40, {"cerca": (e, her_face(t, [], (.7,), fear=.75 + .25 * ease(t, 1.5, 2.), cry=.6 * (1 - ease(t, 1.6, 2.2)), gasp=.55 * ease(t, 1.7, 2.1)))}, None, (), .10, [light((-11.2, 2.1, .4), LUN, 1.5, 4.), light((-13.2, 1.9, .6), LUN, .55, 2.6, solo=True), light((-14.2, 1.15, -.1), FUE, 0, 4.2, curva=[[0, 0], [1.2, 0], [1.75, .4], [2.3, .9], [3., 1.7]])],
       to_cam=(-13.30, 1.37, -.40), to_fov=33, aire=NEGRO, shake=.8)

# 9. Corre hacia la boca. Atrás ruge, y el techo se viene abajo.
t = E.time(23.0, 24.7); F = len(t); e = corre(ELLA, t, (-12.20, .05), 88., .30, 1.10); look(e, ELLA, many(v(-6., 1.45, .4), F), w=.5, max_head=.6)
E.shot((-7.75, 1.18, .80), (-12.6, 1.20, .02), 40, {"isabella": (e, her_face(t, [], (), fear=1., gasp=.6))}, None, ("Nube",), .22, [light((-8.6, 2.4, .3), LUN, 3.2, 6.), light((-10.4, 1.7, .9), LUN, .9, 4., solo=True), light((-16.6, 1.5, 0), FUE, 3.8, 5.5)], to_aim=(-10.6, 1.22, .05), to_fov=46, aire=NEGRO * 1.6, shake=1.8, captura=("isabella",), cae=.55,
       polvo={"Nube": 1.55}, bestia=skull("gritar", [[0, -17.2, 0, -.20, 90]], 1.5, brasa=[[0, 1.8], [2., 2.4]], lazo=False))

# 10. Afuera: sale justo. El polvo la tapa.
t = E.time(24.7, 26.0); F = len(t); e = corre(ELLA, t, (-9.45, .10), 68., 1.35, 1.22); look(e, ELLA, many(v(-4., 1.3, 2.4), F), w=.5, max_head=.6)
E.shot((-4.6, 1.22, 2.30), (-9.0, 1.45, .10), 50, {"isabella": (e, her_face(t, [], (), fear=1., gasp=.7))}, None, ("Polvo", "Nube"), 1.0, [light((-7.4, 2.6, 1.6), LUN, 2.2, 5.)], to_aim=(-8.3, 1.32, .40), shake=2.4, captura=("isabella",), cae=-1.15, polvo={"Polvo": .05, "Nube": -.15})

# 11. Baja el polvo. No hay túnel, ni nadie. Leo llega a su lado.
I0 = (-7.4, .8); t = E.time(26.0, 28.2); F = len(t); e = isa(t, I0, -112, v(-9.6, 1.25, .1), start=14., w=.8); lean(e, ELLA, 11 + 3 * np.sin(t * 2 * np.pi * .62))
E.shot((-4.45, 1.62, 2.45), (-8.55, 1.02, .28), 50, {"isabella": (e, None)}, None, ("Polvo", "Nube"), 1.0, [light((-6.9, 2.5, 1.9), LUN, 1.5, 4.5)], to_cam=(-4.80, 1.60, 2.25), to_fov=48, aire=1.0, shake=.6, cae=-2.45, polvo={"Polvo": -1.25, "Nube": -1.45}, leo=[[-7.55, 0, .22], -100])

# 12. Se mira la mano.
t = E.time(28.2, 31.4); F = len(t); e = isa(t, I0, -112, v(-9.6, 1.25, .1), start=17., w=.8); lean(e, ELLA, 6 + 1.5 * np.sin(t * 2 * np.pi * .5)); f_, l_ = dir_(-112); m = e.P[:, ELLA.arm["R"][0]] * v(1, 0, 1) + f_ * .30 + l_ * .13 + UP * (1.24 + .02 * ease(t, .2, .9))[:, None] + sway(t, .006, 3, 2.4)
hand(e, ELLA, "R", m, -l_ * .7 - UP); palm(e, ELLA, "R", UP * .85 + l_ * .55, -f_ + UP * .35 + l_ * .2); curl(e, ELLA, "R", 22 + 5 * np.sin(t * 9) * .4, 12); ojos = mix(m + UP * .05, many(v(-9.6, 1.45, .1), F), ease(t, 2.12, 2.40)); look(e, ELLA, ojos, w=.75)
E.shot((-8.62, 1.40, .52), (-7.42, 1.45, .78), 39, {"cerca": (e, her_face(t, [(.75, 1.15, "Le solté la mano.")], (.5, 2.0), cry=.5, fear=.25 + .5 * ease(t, 2.1, 2.4), gasp=.35 * ease(t, 2.1, 2.4)))}, None, (), 1.0, [light((-8.6, 2.3, -.4), LUN, 1.6, 4.), light((-6.4, 2.0, 1.6), LUN, 1.0, 3., solo=True)], to_fov=35, aire=1.0, shake=.5, cae=-4.65)
E.say(28.9, 31.0, "Isabella: «Le solté la mano.»")

# ---- sonidos ----
def pasos(a, b, cada, x0, vel, z, db, tono=1., que="step_gravel"):
    for k, q in enumerate(np.arange(a, b, cada)): E.cue(float(q), que, db, [float(x0 + vel * (q - a)), 0, z], tono + .04 * (k % 3))
E.cue(0, "hush", 27.); E.cue(.1, "shed_wind", -16, [-9., 2., 0], .8); E.cue(1.6, "drip", -12, [-13., 3., .8]); pasos(.35, 3.0, .55, -16., 1.25, 0, -9)
E.cue(2.75, "breath_low", -12, [-13., 1.5, 0], 1.3)
for k in range(5): q = 2.9 + k * .82; E.cue(q, "step_gravel", -10 + k, [-19. + k * 1.1, 0, 0], .92); E.cue(q + .30, "cloth_move", -13 + k, [-19. + k * 1.1, .2, 0], .7)   # un pie pisa y el otro arrastra
E.cue(6.6, "hurt_low", -11, [-14.2, 1.4, 0], 1.); E.cue(7.7, "cloth_move", -12, [-13., 1.1, 0], 1.1); E.cue(9.0, "breath_low", -8, [-13.4, 1.5, 0], .85)
E.cue(10.55, "creature_breath", -13, [-19.8, 1.8, -.3], .62); E.cue(11.15, "drip", -14, [-15., 3., 0]); E.cue(12.1, "gate_chain", -13, [-17., .3, 0], .7); E.cue(12.7, "heavy_step", -10, [-16., 0, 0], .74); E.cue(12.72, "jolt", .06)
E.cue(13.12, "heavy_step", -1, [-14.6, 0, -.3], .72); E.cue(13.14, "jolt", .25); E.cue(13.30, "gate_chain", -2, [-13.9, .3, -.1], .8); E.cue(13.52, "bite", -2, [-13.6, .1, -.1], .8); E.cue(13.60, "hurt", 1, [-13.5, 1.3, 0], .92); E.cue(13.9, "heavy_step", 0, [-14.6, 0, -.3], .72); E.cue(14.02, "fall", -1, [-13.6, 0, 0], .9); E.cue(14.06, "jolt", .30)
for q in (14.42, 15.08, 15.74): E.cue(q, "gate_chain", -4, [-15., .3, -.2], .75); E.cue(q + .03, "jolt", .14); E.cue(q + .05, "step_gravel", -6, [-13.8, 0, 0], .8)
E.cue(14.5, "hurt_low", -6, [-13.4, .5, 0], 1.05); E.cue(15.5, "hurt_low", -4, [-13.5, .5, 0], 1.12); E.cue(16.05, "cloth_move", -2, [-13.4, .5, 0], 1.2); E.cue(16.12, "gate_chain", 0, [-15.2, .3, -.2], .7); E.cue(16.2, "hurt", 0, [-14., .4, 0], .95)
for k in range(5): q = 16.75 + k * .62; E.cue(q, "heavy_step", -2 - k, [-15.8 - k * .9, 0, -.4], .72); E.cue(q + .02, "jolt", .12 - .02 * k); E.cue(q + .18, "step_gravel", -5 - 2 * k, [-14.8 - k * .9, 0, 0], .62); E.cue(q + .30, "gate_chain", -7 - k, [-15.2 - k * .9, .3, -.2], .75)
E.cue(17.9, "hurt", -3, [-15.8, .3, 0], .98); E.cue(19.35, "death", -7, [-19., .4, 0], .94); E.cue(19.6, "bite", -10, [-19.5, .4, 0], .7)
E.cue(20.9, "breath_low", -7, [-12.4, 1.5, 0], 1.35); E.cue(21.45, "creature_breath", -4, [-17.5, 1.8, 0], .6); E.cue(22.3, "heavy_step", -2, [-17., 0, 0], .72); E.cue(22.32, "jolt", .15); E.cue(22.8, "heavy_step", 1, [-16.4, 0, 0], .72); E.cue(22.82, "jolt", .25)
E.cue(23.0, "creature_roar_far", 9, [-16., 2., 0], .95); E.cue(23.05, "jolt", .5); pasos(23.05, 26.0, .31, -12.4, 1.5, 0, -7, 1., "step_gravel")
E.cue(23.50, "impact_wall", 4, [-14.4, 3., 0], .55); E.cue(23.62, "explosion", 0, [-14., 2., 0], .45); E.cue(23.64, "jolt", .7)
for k, q in enumerate(np.arange(23.8, 26.1, .17)): E.cue(float(q), ("brick_thud", "impact_wall", "fall")[k % 3], (1, -1, 0)[k % 3], [-13.6 + .28 * k, .6, .5 - .5 * (k % 3)], (.62, .5, .55)[k % 3] + .05 * (k % 2))
E.cue(24.45, "wagon_crash", -3, [-12., 1., 0], .5); E.cue(24.5, "jolt", .9); E.cue(25.2, "impact_wall", 5, [-10., 1., 0], .42); E.cue(25.22, "jolt", .8)
for q, d_, x_ in ((26.35, -8, .8), (26.7, -11, 1.1), (27.25, -12, .9), (27.9, -15, 1.2), (28.8, -17, 1.3)): E.cue(q, "step_gravel", d_, [-8.8, .5, .3], x_)
E.cue(26.4, "breath_low", -6, [-7.4, 1.5, .8], 1.4); E.cue(28.3, "breath_low", -9, [-7.4, 1.5, .8], 1.2)
E.cue(30.30, "impact_wall", -5, [-11., 1., 0], .36); E.cue(30.32, "jolt", .22); E.cue(30.45, "step_gravel", -10, [-8.8, 1., .2], .9)   # algo golpea desde el otro lado
E.write()
