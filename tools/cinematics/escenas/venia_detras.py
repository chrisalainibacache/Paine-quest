"""«El que venía detrás» (túnel oeste de la vía norte): el paso al capítulo 2. Isabella va saliendo cuando un pasajero herido la alcanza. Una cadena rasca los
rieles en lo oscuro y se calla. Ella le da la mano; el celular parpadea y Skull ya está detrás de él: le atraviesa el pecho con el gancho y lo levanta.
A ella se le cae el celular, que queda alumbrando de lado: lo que sigue se ve en la sombra de la pared. Sale gateando, se para y corre. El túnel queda abierto.
Los movimientos son capturas de personas: Rocketbox, y CMU 133_02 (gatear y pararse), 90_18 (caer de espaldas) y 90_16 (el cuerpo de boca).
Uso: python3 tools/cinematics/escenas/venia_detras.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image

ISA = "res://assets/characters/isabella/isabella.glb"; A = PASAJERO; DED = .86; dedos_cortos(ELLA, DED)   # los dedos de «El vagón»
E = Reel("venia_detras", 37.2, {"isabella": dict(model=ISA, mochila_blanda=True, hands=["isabella", "cerca"], dedos=DED), "cerca": dict(model=ISA, close_up=True, mochila_blanda=True, hands=["isabella", "cerca"], dedos=DED), "pasajero": dict(model="res://assets/characters/pasajero/pasajero.glb")},
         dict(Telefono=dict(telefono="pantalla.png"), Haz=dict(caja=[.001, .001, .001], sombra=False), Destello=dict(cuadro=[.62, .62], png="destello.png", suma=True, plano=True, mira_camara=True, sombra=False), Sangre=dict(sangre=True, p=[-13.24, 1.30, .02], rot=[0, 180, 0]), Rastro=dict(cuadro=[.46, 2.3], png="rastro.png", alfa=True, rug=.8, orden=1, sombra=False, p=[-14.75, .070, .0], rot=[-90, 0, 90])),
         sala="res://levels/tracks/track_north.tscn", bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"), brazos=True, fin=[-7.4, .05, .8, -112.])
tl.mensajes("00:46", 6, None, "última vez 00:29", [("<", "NO vengas a Alameda"), ("h", "00:46"), (">", "Ya salí de la estación"), ("x", "No enviado")], pie="Sin señal").save(E.out + "/pantalla.png")
y_, x_ = np.mgrid[:256, :256] / 127.5 - 1.; r_ = np.hypot(x_, y_); q_ = np.clip(np.exp(-(r_ / .055) ** 2) * 1.2 + .34 * np.exp(-r_ / .11) + .16 * np.exp(-np.abs(y_) / .012) * np.exp(-np.abs(x_) / .30), 0, 1) * np.clip((1 - r_) / .3, 0, 1)
Image.fromarray(np.concatenate([np.full((256, 256, 3), (236, 244, 255), "u1"), (q_ * 255).astype("u1")[..., None]], -1)).save(E.out + "/destello.png")   # el flash del celular, visto de frente
# el rastro que deja el cuerpo: parte en un charco y se va cortando a lo largo
xs, ys = np.mgrid[:1024, :256]; u_ = xs / 1023.; k_ = (ys / 255. - .5) * 2; rg = np.random.RandomState(7); on = lambda n, e: np.interp(u_, np.linspace(0, 1, n), rg.rand(n)) * e; vetas = np.interp(ys / 255., np.linspace(0, 1, 46), rg.rand(46)); ancho = .74 - .20 * u_ + on(24, .22) - .11
al = np.clip((ancho - np.abs(k_ - on(9, .3) + .15)) / .22, 0, 1) * np.clip(1.25 - 1.0 * u_ - (vetas > .74) * (.2 + .8 * u_), 0, 1) * np.clip(u_ / .04, 0, 1) * np.clip((1 - u_) / .08, 0, 1) * (.72 + on(60, .28)); charco = np.clip(1.15 - np.hypot((u_ - .13) / .115, k_ / (.62 + on(40, .2))), 0, .35) / .35; al = np.clip(np.maximum(al * .9, charco), 0, .95)
Image.fromarray((np.dstack([np.full_like(al, .13) - .05 * al, .004 * np.ones_like(al), .006 * np.ones_like(al), al]) * 255).astype("u1")).save(E.out + "/rastro.png")
FUE = (1., .46, .18); LUN = (.55, .68, 1.); TEL = (.93, .96, 1.); NEGRO = .20   # cuánta de la luz pareja de la noche entra al túnel
SK = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "skull_poses.json")))   # skull_gancho.gd


def skull(clip, ruta, desde=0., vel=1., giros=None, brasa=None, lazo=True): return dict(clip=clip, ruta=[list(map(float, r)) for r in ruta], desde=desde, vel=vel, lazo=lazo, giros=giros or {}, **(dict(brasa=brasa) if brasa else {}))
MIRA = {"head": [[0, 0, 0, 6], [.75, -4, 0, 10], [1.2, 40, 10, 0]], "neck_01": [[0, 0, 0, 0], [.75, 0, 0, 4], [1.2, 28, 6, 0]]}   # la mira ladeando la cabeza, y después baja la vista a su presa
def pose_skull(n, at, brasa, yaw=90.): return dict(SK[n]["spec"], ruta=[[0, *map(float, at), yaw]], brasa=brasa)
def muneca(n, at, t):
    """la muñeca del gancho de Skull (parado en `at`, mirando a +X) en cada cuadro."""
    q = np.array(SK[n]["base"]); q = np.stack([np.interp(t * 30, np.arange(len(q)), q[:, i]) for i in range(3)], -1); return v(*at) + np.stack([q[:, 2], q[:, 1], -q[:, 0]], -1)
def linterna(e=9., curva=None, ang=30., r=13.): return dict(en="Haz", p=[0, 0, 0], d=[0, 0, -1.], c=list(TEL), e=e, r=r, ang=ang, sombra=True, esp=.3, **(dict(curva=curva) if curva else {}))
def alumbra(p, c, hacia, side="L", who=ELLA):
    """el celular de linterna: la pantalla hacia ella y la luz, que sale por atrás, hacia `hacia`. El haz va aparte: no tiembla con la muñeca."""
    d = unit(np.asarray(hacia, float) - c); c, U, N = in_hand(p, c, -d, side, who); h = c + U * .07 + d * .16; return dict(Telefono=pose_of(c, U, N), Haz=(h, along(-unit(np.asarray(hacia, float) - h))))
def en_puno(p, side="L", w=1.):
    """el celular apretado en la mano, donde la lleve la captura: sale de cómo van la muñeca y los nudillos -> (lugar, giro)."""
    G_ = AGARRE["leer"]; m = 1 if side == "R" else -1; F = len(p.t); b = lambda f, j: p.P[:, bone(ELLA, side, f, j)]; f = unit(b("Middle", "Proximal") - p.P[:, ELLA.arm[side][2]]); N = m * np.cross(b("Index", "Proximal") - b("Little", "Proximal"), f); N = unit(N); J = lambda x: np.cross(N, x) * m
    a_, b_ = G_["fingers"][:2]; X = unit(a_ * f - b_ * J(f)); U = J(X); k = lambda q: X * q[0] + U * q[1] + N * q[2]
    for n, q in G_["bends"].items(): finger(p, ELLA, side, n, q[:3], q[3], w)
    thumb(p, ELLA, side, G_["thumb"]["rest"], w); return pose_of(p.P[:, ELLA.arm[side][2]] - k(G_["wrist"]), U, N)
def quieta(p, who, side, w=1.):
    """la mano derecha sobre su antebrazo, sin doblar ni torcer la muñeca."""
    a = who.arm[side]; p.orient(a[2], qm(p.G[:, a[1]], np.broadcast_to(qm(qc(who.b.R[a[1]]), who.b.R[a[2]]), (len(p.t), 4))), w)
def pecho(p, yaw, ad=.34, la=.16, al=1.22):
    """delante del pecho, al lado izquierdo."""
    f, l = dir_(yaw); return p.root * v(1, 0, 1) + f * ad + l * la + UP * al
def isa(t, at, yaw, gaze, clip="f_idle_nervous_01", start=2., eyes=None, w=.9, **k): return look(act(ELLA, t, [(clip, start, .7, None, True)], at, yaw), ELLA, gaze, eyes, w, **k)
def herida(p, yaw, side="L", w=1.):
    """la mano apretada en el costado."""
    f, l = dir_(yaw); m = 1 if side == "L" else -1; s = p.P[:, A.spine]; hand(p, A, side, s + f * .135 + l * .060 * m - UP * .20, l * m * .9 - UP * .5 - f * .3, w); palm(p, A, side, -l * m * .95 - UP * .30 + f * .10, -f, w); curl(p, A, side, 20, 12, w)
def dobla(p, grados, lado=0., cabeza=0.):
    """inclina el tronco del pasajero (sus huesos no se llaman como los de ella, así que `lean` no lo toca): adelante `grados`, hacia su izquierda `lado`."""
    F = len(p.t); g = np.broadcast_to(np.asarray(grados, float), (F,)); h = np.broadcast_to(np.asarray(lado, float), (F,)); k = np.broadcast_to(np.asarray(cabeza, float), (F,)); X = p.forward(0, (1., 0, 0)); Z = p.forward(0)
    for n, w in (("Bip01 Spine", .40), ("Bip01 Spine1", .35), ("Bip01 Spine2", .25)): b = A.b.i(n); p.turn(b, qm(qaxis_v(X, np.radians(g * w)), qaxis_v(Z, np.radians(-h * w))), fk=False)
    p.turn(A.neck, qaxis_v(X, np.radians(k * .4)), fk=False); p.turn(A.head, qaxis_v(X, np.radians(k * .6))); return p
def rengo(t, x0, vel, z=0., desde=.3):
    """cojea con una mano en la herida; a cada paso el cuerpo se le va hacia la pierna buena."""
    p = camina(A, t, "m_walk_bruised", desde, vel, (x0, z), 90); ciclo = (clip("m_walk_bruised").n - 1) / FPS; paso = np.sin((desde + t * vel) / ciclo * 2 * np.pi); dobla(p, 15 + 4 * paso, 5 * paso, -8); herida(p, 90); return p


# 1. Va saliendo. Viene hacia la cámara con la luz del celular; atrás, en lo negro, una cadena rasca los rieles. Frena. Una voz.
t = E.time(0, 4.0); F = len(t); X1 = -15.9; oye = ease(t, 2.35, 2.85); u1 = (.1 + 2.1 * 1.2) % ((clip("f_walk_slow_01").n - 1) / FPS)
e = encadena(ELLA, t, (X1, .05), 90, [("f_walk_slow_01", .1, 1.2, 0., 0., True), ("f_walk_stop", calza("f_walk_slow_01", u1, "f_walk_stop", .45), 1., 2.1, .35)]); cab = e.P[:, ELLA.head]; fr = v(1., 0, 0)
look(e, ELLA, mix(cab + fr * 3 - UP * .35, cab + v(.25, .05, -1.5), oye), eyes_at=mix(cab + fr * 3 - UP * .35, cab + v(-1.2, .0, -1.5), ease(t, 2.25, 2.45)), w=.85, max_head=1.2); c = pecho(e, 90) + sway(t, .012, 4, 1.3); T_ = alumbra(e, c, c + fr * 3 - UP * 1.25 + sway(t, .25, 9, .8))
T_["Destello"] = (T_["Haz"][0], np.zeros((F, 4)) + v(0, 0, 0, 1.))
E.shot((-13.0, 1.40, .62), (-16.0, 1.36, 0), 40, {"isabella": (e, her_face(t, [], (.8, 2.9), fear=.35 + .45 * oye, firm=.2))}, T_, (), .10, [linterna(9., ang=34.), light((-10.0, 2.2, .7), LUN, 4.6, 8.), light((-13.2, 1.8, 1.0), LUN, 1.7, 5., solo=True), light((-13.4, .9, -.6), TEL, .5, 3.5, solo=True)],
       to_cam=(-10.6, 1.40, .58), to_aim=(-13.6, 1.40, 0), tiene={"Telefono": ("isabella", "L")}, aire=NEGRO * 1.5, shake=.7)
E.say(2.9, 4.6, "Pasajero: ¡Señorita! ¡Espéreme!")

# 2. Se da vuelta: por encima de su hombro, la luz lo encuentra. Viene cojeando con la mano estirada.
I2 = (-12.0, .10); t = E.time(4.0, 6.9); F = len(t); p = rengo(t, -17.7, 1.35, -.05); hp = p.P[:, A.head]; e = isa(t, I2, -90, hp, start=8.); c = pecho(e, -90, .36, .20, 1.26) + sway(t, .008, 5, 1.1); T_ = alumbra(e, c, mix(many(v(-15.2, .1, .5), F), hp - UP * .55, ease(t, .15, .75)))
look(p, A, many(v(I2[0], 1.55, I2[1]), F), w=.75); pide = ease(t, .7, 1.5); s_ = p.P[:, A.arm["R"][0]]; hand(p, A, "R", mix(p.P[:, A.arm["R"][2]], s_ + v(.47, -.02, .02) + sway(t, .035, 21, .9), pide), v(-.2, -1, .5)); palm(p, A, "R", v(1, .10, 0), v(0, .55, -.8), pide); curl(p, A, "R", 16, 12)
face(p, t, [(.75, 1.7, "No me deje aquí. Por favor.")], worry=.8, pain=.35 + .2 * noise(t, .6, 3), jaw=.05, blinks=(.4, 2.2))
E.shot((-11.15, 1.66, -.62), (-15.5, 1.22, .06), 38, {"isabella": (e, None), "pasajero": (p, None)}, T_, (), .10, [linterna(10., ang=26., r=9.5), light((-11.6, 2.1, -.3), LUN, .7, 2.6, solo=True)], to_aim=(-14.6, 1.30, .02), to_fov=35, tiene={"Telefono": ("isabella", "L")}, aire=NEGRO, shake=.8)
E.say(4.75, 6.85, "Pasajero: No me deje aquí. Por favor.")

# 3. Ella le da la mano. Él llega dando el último paso y se le apoya. La cadena deja de sonar.
I3 = (-12.52, -.02); P3 = (-13.42, .03); t = E.time(6.9, 9.5); F = len(t); toma = ease(t, .45, 1.15); H = v(-12.99, 1.06, .0); apoya = ease(t, 1.15, 1.6) * (1 - .5 * ease(t, 1.7, 2.3))
def suyo(t, a=0., ini=1.5, que="m_idle_cough_02"):   # de pie, sin aire: se balancea y tose; `a`: cuánto se apoya en ella
    q = act(A, t, [(que, ini, .8, None, True)], P3, 90); dobla(q, 13 + 4 * a + 1.5 * np.sin(t * 2 * np.pi * .45), 3 * noise(t, .35, 8), -9); herida(q, 90); return q
q = suyo(t, apoya); llega = encadena(A, t, (P3[0] - .62, P3[1]), 90, [("m_walk_bruised", .3, 1.2, -.05, 0., True)]); dobla(llega, 14, 0, -8); herida(llega, 90); p = funde(llega, q, ease(t, .42, .95)); m = ease(t, 0, .75); p.root[:, 0] = q.root[:, 0] - .52 * (1 - m); p.root[:, 2] = q.root[:, 2]; p.fk()
pie = {s: q.P[:, A.leg[s][2]] for s in "LR"}
for s, a0, a1 in (("L", .05, .42), ("R", .36, .74)): w = ease(t, a0, a1); a = A.leg[s]; g = pie[s] - v(.52 if s == "L" else .40, 0, 0) * (1 - w)[:, None] + UP * (.06 * np.sin(np.pi * w))[:, None]; p.reach(a[0], a[1], a[2], g, many(v(1., 0, .1), F), 1.); p.orient(a[2], q.G[:, a[2]], 1.)
e = isa(t, I3, -90, p.P[:, A.head], start=11., w=.8); lean(e, ELLA, 7 * toma + 3 * apoya); look(e, ELLA, mix(many(H, F), p.P[:, A.head], ease(t, .55, 1.0)), w=.5)
hand(p, A, "R", mix(p.P[:, A.arm["R"][0]] + v(.30, -.36, .06), H + v(-.075, -.004, .022) - UP * (.03 * apoya)[:, None] + sway(t, .006, 7), toma), v(-.5, -1, .5)); palm(p, A, "R", v(1, .06, 0), v(0, 0, -1.)); curl(p, A, "R", 14 + 26 * toma, 14)
hand(e, ELLA, "R", mix(e.P[:, ELLA.arm["R"][0]] + v(-.24, -.34, -.03), H + v(.075, .004, -.022) - UP * (.03 * apoya)[:, None] + sway(t, .006, 7), toma), v(.5, -1, -.5)); palm(e, ELLA, "R", v(-1, .04, 0), v(0, 0, 1.)); curl(e, ELLA, "R", 12 + 28 * toma, 14)
c = pecho(e, -90, .24, .27, 1.30) + sway(t, .006, 5, 1.); T_ = alumbra(e, c, many(v(-13.6, 1.15, .1), F)); look(p, A, e.P[:, ELLA.head], w=.7); face(p, t, [], worry=.7, pain=.3 + .25 * apoya, jaw=.07, blinks=(.6, 1.9))
E.shot((-12.86, 1.50, -1.46), (-12.98, 1.33, 0), 60, {"cerca": (e, her_face(t, [(.55, 1.6, "Deme la mano. Falta poco.")], (.3, 2.1), fear=.25, firm=.5)), "pasajero": (p, None)}, T_, (), .10, [linterna(1.5, ang=46.), light((-12.0, 1.9, -.9), LUN, 1.0, 3., solo=True), light((-13.6, 1.9, -1.0), TEL, .30, 2.4, solo=True), light((-12.6, 2.2, -.6), LUN, .8, 4.)],
       to_cam=(-12.90, 1.47, -1.36), to_fov=56, tiene={"Telefono": ("cerca", "L")}, toca={("cerca", "R"): e.P[:, ELLA.arm["R"][2]], ("pasajero", "R"): p.P[:, A.arm["R"][2]], ("pasajero", "L"): p.P[:, A.arm["L"][2]]}, aire=NEGRO)
E.say(7.35, 9.4, "Isabella: «Deme la mano. Falta poco.»")

# 4. Su cara: por fin respira. Silencio total. El celular parpadea, se corta… y al volver la luz, Skull está parado detrás de él.
SK4 = v(-14.52, 0, .06); LUZ = [[0, 1.], [2.62, 1.], [2.64, .15], [2.70, .15], [2.72, 1.], [2.86, 1.], [2.88, 0], [9., 0]]; por = lambda k: [[x, y * k] for x, y in LUZ]
t = E.time(9.5, 12.7); F = len(t); p = suyo(t, .3, .4, "m_idle_nervous_01"); ojo = v(I3[0], 1.56, I3[1]); alivio = ease(t, .3, 1.0); calla = ease(t, 2.0, 2.4); look(p, A, many(ojo, F), eyes_at=mix(many(ojo, F), many(v(-13.0, 1.5, 1.2), F), calla), w=.8); face(p, t, [(.55, 1.9, "Gracias. Ya no lo escucho.")], worry=.75 - .35 * alivio + .5 * calla, pain=.3 * (1 - alivio), jaw=.06, lids=.16 * alivio * (1 - calla) - .2 * calla, blinks=(.35, 1.5), amp=.9)
E.shot((-12.50, 1.52, -.30), (-13.44, 1.58, .06), 42, {"pasajero": (p, None)}, None, (), .08, [light((-12.55, 1.30, .30), TEL, .9, 2.4, solo=True, curva=por(.9)), light((-12.7, 1.9, -.6), LUN, .30, 2.2, solo=True, curva=por(.30))], to_cam=(-12.55, 1.52, -.27), to_fov=39, aire=NEGRO * .6, shake=.5)
E.say(10.05, 12.0, "Pasajero: Gracias. Ya no lo escucho.")
t = E.time(12.7, 13.65); F = len(t); p = suyo(t, .3, 2.96, "m_idle_nervous_01"); siente = ease(t, .42, .62); look(p, A, many(ojo, F), eyes_at=mix(many(ojo, F), many(v(-13.2, 1.5, 1.4), F), siente), w=.8); face(p, t, [], worry=.9 + .4 * siente, pain=0, jaw=.07 + .12 * siente, lids=-.25 * siente, blinks=(9.,))
VUELVE = [[0, 0], [.16, 0], [.18, 1.], [.25, 1.], [.27, .1], [.32, .1], [.34, 1.], [9., 1.]]; vu = lambda k: [[x, y * k] for x, y in VUELVE]
E.shot((-12.55, 1.50, -.27), (-13.50, 1.72, .05), 46, {"pasajero": (p, None)}, None, (), .08, [light((-12.55, 1.30, .30), TEL, 0, 2.4, solo=True, curva=vu(.9)), light((-12.7, 1.9, -.6), LUN, 0, 2.2, solo=True, curva=vu(.30)), light((-13.35, 1.05, .95), TEL, 0, 3.0, solo=True, curva=vu(1.5)), light((-15.4, 2.5, .9), FUE, 0, 3.0, solo=True, curva=vu(1.4))],
       to_cam=(-12.50, 1.49, -.28), to_aim=(-13.50, 1.76, .05), to_fov=44, aire=NEGRO * .6, shake=.9, bestia=dict(clip="golpe", lazo=False, reloj=[[0, .02], [.55, .05], [.95, .36]], giros=dict(head=[[0, 14, 6, 0]]), ruta=[[0, *map(float, SK4), 90.]], brasa=[[0, 0], [.16, 0], [.18, 1.7], [9., 1.9]]))


def clavado(p, donde, w):
    """el pecho va donde va el gancho."""
    p.root = p.root + (donde + v(-.03, -.09, 0) - p.P[:, A.spine]) * np.broadcast_to(w, (len(p.t),))[:, None]; p.fk(); return p
def al_gancho(p, G_, w, lados="LR"):
    """las manos se le van al fierro que le sale del pecho."""
    for sd in lados: m = 1 if sd == "L" else -1; hand(p, A, sd, G_ + v(.21, -.03 + .05 * m, -.055 * m), v(-.3, -1, -.8 * m), w); palm(p, A, sd, v(.35, .45, .75 * m), v(-.35, .25, .75 * m), w); curl(p, A, sd, 48, 16, w)


# 5. El gancho le sale por el pecho.
t = E.time(13.65, 15.05); F = len(t); G5 = muneca("clava", SK4, t); hit = ease(t, .09, .25); tras = ease(t, .55, 1.05); suel = ease(t, .70, 1.18); braz = ease(t, .10, .36)
p = suyo(t, .3, 3.72, "m_idle_nervous_01"); PIE = {s: (p.P[:, A.leg[s][2]].copy(), p.G[:, A.leg[s][2]].copy()) for s in "LR"}; dobla(p, -30 * hit + 16 * tras, 0, -34 * hit * (1 - tras) + 26 * tras); p.root = p.root + UP * (.035 * hit)[:, None]; p.fk(); clavado(p, G5, hit)
for s in "LR": a = A.leg[s]; p.reach(a[0], a[1], a[2], PIE[s][0] + v(.02, .05, 0) * hit[:, None], many(v(1., 0, .1 if s == "L" else -.1), F), 1.); p.orient(a[2], qm(qaxis_v(np.broadcast_to(v(0, 0, -1.), (F, 3)), np.radians(26. * hit)), PIE[s][1]), 1.)
s_ = p.P[:, A.arm["L"][0]]; hand(p, A, "L", s_ + v(.36, -.02, -.30), v(-.4, -.6, -.6), braz); quieta(p, A, "L", braz); curl(p, A, "L", 14, 8, braz); al_gancho(p, G5, tras, "L")
tir = v(-.06, .10, 0) * hit[:, None]; H5 = H - UP * .02 + tir + sway(t, .010, 31, 4.) * hit[:, None]; hand(p, A, "R", H5 + v(-.075, -.004, .022) - v(.02, .16, -.03) * suel[:, None], v(-.5, -1, .5)); palm(p, A, "R", v(1, .06, 0), v(0, 0, -1.)); quieta(p, A, "R", .3 + .7 * suel); curl(p, A, "R", 44 - 30 * suel, 14)
face(p, t, [], worry=.8, pain=.75 * hit * (1 - .4 * tras), jaw=.10 + .38 * hit, lids=-.35 * hit + .55 * tras, blinks=(9.,))
e = isa(t, I3, -90, p.P[:, A.head], start=14., w=.8); atras = ease(t, .16, .60); lean(e, ELLA, 7 - 22 * atras); e.root = e.root + v(.17, -.02, 0) * atras[:, None]; e.fk(); look(e, ELLA, mix(p.P[:, A.head], G5 + v(.3, 0, 0), hit), w=.6)
hand(e, ELLA, "R", mix(H5 + v(.075, .004, -.022), e.P[:, ELLA.arm["R"][0]] + v(-.33, -.02, -.02), suel), v(.5, -1, -.35)); palm(e, ELLA, "R", v(-1, .04, 0) + v(.75, .9, 0) * suel[:, None], v(0, 0, 1.) + v(-1.1, .1, -.6) * suel[:, None]); curl(e, ELLA, "R", 42 - 26 * suel, 14); c = pecho(e, -90, .24, .27, 1.30) + sway(t, .02, 5, 3.); T_ = alumbra(e, c, many(v(-13.6, 1.25, .1), F))
E.shot((-12.78, 1.44, -1.40), (-13.05, 1.36, 0), 58, {"cerca": (e, her_face(t, [(.36, .4, "¡No!")], (), fear=.3 + .7 * hit, gasp=.6 * hit, shut=.8 * np.exp(-((t - .22) / .09) ** 2))), "pasajero": (p, None)}, T_, ("Sangre",), .10, [linterna(1.7, ang=46.), light((-12.0, 1.9, -.9), LUN, 1.0, 3., solo=True), light((-13.7, 1.7, -1.2), TEL, .55, 2.4, solo=True), light((-15.2, 1.6, -.9), FUE, 1.2, 3., solo=True)],
       to_cam=(-12.74, 1.42, -1.22), to_aim=(-13.12, 1.38, 0), to_fov=50, tiene={"Telefono": ("cerca", "L")}, aire=NEGRO, shake=2.4, captura=("pasajero",), toca={("cerca", "R"): e.P[:, ELLA.arm["R"][2]]}, polvo={"Sangre": .15}, herida={"pasajero": ["Bip01 Spine2", [0, 1.30, .13], [[0, 0], [.15, 0], [.24, .05], [1.4, .10]]]},
       bestia=pose_skull("clava", SK4, [[0, 1.6], [.2, 2.4], [1.4, 1.8]]))
E.say(13.95, 15.4, "Isabella: «¡No!»")

def gatea(t, at, desde, vel, gira=71.):
    """gatea, se para y sigue de pie: la captura entera (CMU 133_02). Las palmas y las rodillas quedan sobre el ripio."""
    F = len(t); e = encadena(ELLA, t, at, gira, [("f_gateo", desde, vel, 0., 0.)]); k = (desde + t * vel) * FPS; baja = np.interp(k, [0, 30, 185, 205], [.18, .205, .205, .165]); sm = {s: e.P[:, ELLA.arm[s][2]].copy() for s in "LR"}; e.root = e.root - UP * baja[:, None]; e.fk(); suelo_ = 1 - ease(k, 172, 188)
    for s in "LR":
        a = ELLA.leg[s]; q0 = e.G[:, a[2]].copy(); g = e.P[:, a[2]].copy(); g[:, 1] = np.where(suelo_ > 0, g[:, 1] * (1 - suelo_) + np.maximum(.075, g[:, 1] * .62 - .03) * suelo_, g[:, 1]); g[:, 1] = np.maximum(g[:, 1], .072); e.reach(a[0], a[1], a[2], g, None, 1.); e.orient(a[2], q0, 1.)
    f_, l_ = dir_(90.)
    for s, m in (("L", 1), ("R", -1)):   # la palma abierta y plana mientras carga el cuerpo; en el aire, como venga en la captura
        a = ELLA.arm[s]; g = e.P[:, a[2]].copy(); y = g[:, 1].copy(); w = gauss(np.pad(suelo_ * (1 - ease(y, .15, .34)), 12, "edge"), 5.2)[12:-12]; g[:, 1] = np.where(suelo_ > .01, np.maximum(y, .066 + .02 * (1 - w)), y); abajo = suelo_ * gauss(np.pad(1 - ease(y, .085, .13), 9, "edge"), 1.6)[9:-9]; g[:, 1] = g[:, 1] * (1 - abajo) + .066 * abajo; hand(e, ELLA, s, g, -f_ * .8 + l_ * m * .55, suelo_)
        for _ in range(3):   # con el brazo a plomo la palma entera obligaría a la muñeca a 90 grados: el talón de la mano se levanta lo que falta
            d = unit(e.P[:, a[2]] - e.P[:, a[1]]); f0 = unit(np.broadcast_to(f_ + l_ * m * .22, (F, 3))); ang = np.degrees(np.arccos(np.clip((d * f0).sum(-1), -1, 1))); sobra = np.clip(ang - 60., 0, 60); eje = unit(np.cross(f0, d)); fd = qr(qaxis_v(eje, np.radians(sobra)), f0); h_ = g.copy(); h_[:, 1] += np.maximum(0, -fd[:, 1]) * .085 * abajo; hand(e, ELLA, s, h_, -f_ * .8 + l_ * m * .55, suelo_)
        palm(e, ELLA, s, fd, unit(np.cross(np.cross(fd, UP), fd)) * -1., w); curl(e, ELLA, s, 7, 10, w, 1.2)
        loc = qm(qc(e.G[:, a[1]]), e.G[:, a[2]]); loc = loc * np.cumprod(np.concatenate([[1.], np.where((loc[1:] * loc[:-1]).sum(-1) < 0, -1., 1.)]))[:, None]; e.orient(a[2], qm(e.G[:, a[1]], qn(gauss(loc, 1.8))), 1.)   # entre la mano de la captura y la palma puesta hay casi media vuelta: que la muñeca no la dé de un cuadro a otro
    return e, k


# 6. Lo levanta del suelo. A ella se le suelta la mano, cae de espaldas y el celular se le va.
D8, V8 = 2.4, 1.75; g0, _ = gatea(np.arange(0, 2.2, 1 / FPS), (-12.35, .02), D8, V8); TG = (4.83 - D8) / V8; CEL = g0.P[int(TG * FPS), ELLA.arm["L"][2]] * v(1, 0, 1) + v(.085, .012, .0); APUNTA = v(-14.55, 1.15, -.50); print("celular en", CEL.round(2))
t = E.time(15.05, 17.0); F = len(t); G6 = muneca("alza", SK4, t); sube = ease(t, .05, .8); TW = np.sin(t * 27) * np.exp(-((t - 1.0) / .35) ** 2)


def colgado(t, G_, sube, tw, brazo=None, alto=.12):
    """cuelga del gancho: las piernas sueltas, la cabeza caída y un temblor que se le va."""
    F = len(t); p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], P3, 90, False); dobla(p, -12 + 3 * tw, 9 * sube + 4 * np.sin(t * 2.6), 34 + 6 * np.sin(t * 2.2) + 4 * tw); p.turn(A.neck, qaxis_v(p.forward(0), np.radians(-(20 + 5 * np.sin(t * 2.4)) * sube)), fk=False); p.turn(0, qaxis_v(np.broadcast_to(UP, (F, 3)).astype(float), np.radians(7 * np.sin(t * 1.7 + .4) * sube))); clavado(p, G_ + UP * alto, 1.); c = p.P[:, 0]
    for s, m, d in (("L", 1, .0), ("R", -1, .9)):
        a = A.leg[s]; g = c + (v(.15, -.71, -.11) if s == "L" else v(-.10, -.79, .08)) + np.stack([.07 * np.sin(t * 3.1 + d) + .05 * tw * m, 0 * t + .02 * m, .02 * np.sin(t * 2.3 + d)], -1); q0 = p.G[:, a[2]].copy(); piso = P3[0] + .06 * m; g = mix(np.stack([0 * t + piso, 0 * t + .13, 0 * t + P3[1] - .10 * m], -1), g, sube); g[:, 1] = np.maximum(g[:, 1], .13); p.reach(a[0], a[1], a[2], g, many(v(1., 0, -.1 * m), F), 1.); p.orient(a[2], qm(qaxis_v(np.broadcast_to(v(0, 0, -1.), (F, 3)), np.radians(46. * sube + 6 * np.sin(t * 3 + d))), q0), 1.)
        b = A.arm[s]; w = 1. if brazo is None or s == "L" else brazo; cae = p.P[:, b[0]] + (v(.17, -.46, -.12) if s == "L" else v(.02, -.52, .07)) + np.stack([.05 * np.sin(t * 2.9 + d) + .04 * tw, 0 * t, .03 * np.sin(t * 2.1 + d)], -1); hand(p, A, s, cae, v(-1, -.2, -.3 * m), w); palm(p, A, s, v(.15, -1, 0), v(-.3, 0, .9 * m), w); curl(p, A, s, 26, 14)
    return p


p = colgado(t, G6, sube, TW); al_gancho(p, G6, 1 - ease(t, .15, .7), "L"); est = 1 - ease(t, .25, .95); hand(p, A, "R", p.P[:, A.arm["R"][0]] + v(.46, -.10, .06), v(-.4, -1, .4), est); palm(p, A, "R", v(1, -.1, 0), v(0, -.3, -.9), est); curl(p, A, "R", 18, 12); face(p, t, [], worry=.6, pain=.3 * (1 - sube), jaw=.30, lids=.25 + .4 * ease(t, .9, 1.5), blinks=(9.,))
e = encadena(ELLA, t, (I3[0] + .02, I3[1] + .04), 90, [("f_cae_espalda", .52, .95, 0., 0.)]); solt = .42
alza_ = ease(t, .85, 1.65); lean(e, ELLA, 17 * alza_); piso = {s: e.P[:, ELLA.arm[s][0]] * v(1, 0, 1) + v(-.16, .07, -.20 if s == "R" else .20) for s in "LR"}   # en el suelo se incorpora en los codos para mirar
hand(e, ELLA, "L", piso["L"], v(.6, -.4, .6), alza_); quieta(e, ELLA, "L", alza_); hand(e, ELLA, "R", e.P[:, ELLA.arm["R"][0]] + v(-.36, .20, -.04) + sway(t, .02, 9, 2.), v(.2, -.5, -1.), alza_); quieta(e, ELLA, "R", alza_); curl(e, ELLA, "R", 14, 10); curl(e, ELLA, "L", 10, 8)
for s, corre_, d in (("L", .06, 0.), ("R", .30, .12)):   # en la captura el piso es una colchoneta: aquí los talones quedan sobre el ripio, y recoge una pierna para empujarse
    b = ELLA.leg[s]; q0 = e.G[:, b[2]].copy(); g = e.P[:, b[2]].copy(); w_ = ease(t, .62 + d, 1.2 + d); g[:, 1] = .085 + .5 * ((g[:, 1] - .085) + np.sqrt((g[:, 1] - .085) ** 2 + .0016)); g = g + v(corre_, 0, 0) * w_[:, None]
    e.reach(b[0], b[1], b[2], g, v(-.35, 1., -.10 if s == "R" else .10), ease(t, .38, .75)); e.orient(b[2], qmix(q0, np.broadcast_to(e.G[0, b[2]], (F, 4)), w_ * (.9 if s == "R" else .25)), 1.)
look(e, ELLA, p.P[:, A.head], w=.55, max_head=.7); m6 = e.P[:, ELLA.arm["L"][2]]; K = int(solt * FPS); c = pecho(e, -90, .24, .27, 1.30); wfin = ease(t, solt, solt + .46); vuelo = mix(m6 + v(-.05, .06, 0), many(CEL, F), wfin) + UP * (.34 * np.sin(np.pi * np.clip((t - solt) / .46, 0, 1)) * (1 - .3 * wfin))[:, None]; bota = np.where(t > solt + .46, .05 * np.abs(np.sin((t - solt - .46) * 14)) * np.exp(-(t - solt - .46) * 7), 0); vuelo[:, 1] += bota
QS = pose_of(None, *axes(v(.12, 1., .1), v(-1, 0, 0)))[1]; Q0 = pose_of(None, *axes(v(1., .15, 0)))[1]; gira = np.radians(np.interp(t, [0, solt, solt + .46, 9], [0, 0, 540, 540])); ej = np.broadcast_to(unit(v(.2, .35, 1.)), (F, 3)); QT = qm(qaxis_v(ej, gira), qmix(np.broadcast_to(Q0, (F, 4)), np.broadcast_to(QS, (F, 4)), wfin)); QT = np.where((wfin >= .999)[:, None], np.broadcast_to(QS, (F, 4)), QT)
def haz_suelo(F, c=None, a=APUNTA): o = (CEL if c is None else c) + v(-.06, .10, -.04); return many(o, F), np.broadcast_to(along(-unit(a - o)[None]), (F, 4))
hd = mix(many(v(-13.5, 1.6, 0), F), many(APUNTA, F), wfin) + np.stack([np.sin(gira) * 1.6, np.cos(gira * 1.3) * 1.2 - 1.2, np.sin(gira * .7) * 1.5], -1) * np.sin(np.pi * wfin)[:, None]; ho = vuelo + UP * .10; T6 = dict(Telefono=(vuelo, QT), Haz=(ho, along(-unit(hd - ho))))
E.shot((-9.75, .62, 1.02), (-13.0, 1.10, -.10), 49, {"isabella": (e, None), "pasajero": (p, None)}, T6, (), .10, [linterna(7., ang=36.), light((-11.4, 1.8, .9), LUN, .8, 3.4, solo=True), light((-15.6, 2.2, .6), FUE, 1.4, 3.4)], to_aim=(-13.0, 1.14, -.06), to_fov=52, aire=NEGRO, shake=2.0, captura=("isabella", "pasajero"), herida={"pasajero": ["Bip01 Spine2", [0, 1.30, .13], [[0, .10], [1.9, .17]]]}, bestia=pose_skull("alza", SK4, [[0, 1.8], [1.9, 2.2]]))

# 7. El celular quedó alumbrando de lado. En la pared, la sombra: lo sacude, lo suelta, y gira la cabeza hacia acá.
t = E.time(17.0, 19.7); F = len(t); C7 = v(-12.9, .012, .44); S7 = v(-14.45, 0, -.95); G7 = muneca("sombra", S7, t); solt7 = 1.55; G7[int(solt7 * FPS):] = G7[int(solt7 * FPS)]; p = colgado(t, G7, np.ones(F), np.sin(t * 13) * (t < 1.4) * .9, alto=-.06); cae7 = np.clip((t - solt7) / .46, 0, 1) ** 2; b0 = p.root.copy(); p.root = mix(p.root, p.root * v(1, 0, 1) + v(.10, .40, 0), cae7); p.fk(); p.turn(0, qaxis_v(np.broadcast_to(v(0, 0, -1.), (F, 3)), np.radians(78. * cae7)))
E.shot((-11.75, .66, 1.12), (-14.75, 1.74, -1.6), 55, {"pasajero": (p, None)}, dict(Telefono=(many(C7, F), np.broadcast_to(QS, (F, 4))), Haz=haz_suelo(F, C7, v(-14.7, 1.35, -1.5))), (), .10, [linterna(9., ang=52., curva=[[0, 9.], [.55, 9.], [.57, 5.], [.62, 9.], [1.98, 9.], [2.0, 5.5], [2.06, 9.]]), light((-12.3, .5, 1.0), TEL, .25, 1.6)], to_cam=(-11.85, .64, 1.08), to_aim=(-14.85, 1.76, -1.6), to_fov=53, aire=NEGRO * .7, shake=1.3, captura=("pasajero",), solo_sombra=["Skull", "pasajero"], sale=("isabella",),
       bestia=pose_skull("sombra", S7, [[0, .6], [3., .6]]))


# 8. Gatea entre los rieles hacia la salida y manotea el celular. Atrás, él viene caminando.
T8 = 2.0; cp_ = lambda t: act(A, t * 0, [("m_cae_boca", 3.9, 1., None, False)], (-13.95, -.60), 70, False); t = E.time(19.7, 19.7 + T8); F = len(t); X8 = (-12.35, .02); W8 = {"pasajero": ["Bip01 Spine2", [0, 1.30, .13], [[0, .19]]]}
W9 = {"pasajero": ["Bip01 Spine2", [0, 1.33, -.11], [[0, .115]]]}   # la espalda, por donde entró el gancho
def huye(t):
    """gatea, agarra el celular, se para y parte a correr: una sola toma en dos planos -> (actuación, celular y luz)."""
    F = len(t); e, k = gatea(t, X8, D8, V8); tr = (196 / FPS - D8) / V8; r = corre(ELLA, np.maximum(0, t - tr + .05), (0, 0), 90., .26, 1.12); r.t = t; w = ease(t, tr - .05, tr + .42); d = np.diff(e.root, axis=0) * (1 - w[1:])[:, None] + np.diff(r.root, axis=0) * w[1:][:, None]; y = e.root[:, 1] * (1 - w) + r.root[:, 1] * w; o = e.root[0].copy()
    e = funde(e, r, w); e.root = np.concatenate([o[None], o + np.cumsum(d, axis=0)]); e.root[:, 1] = y; e.fk(); lean(e, ELLA, 11 * ease(t, tr - .25, tr + .1)); look(e, ELLA, mix(e.P[:, ELLA.head] + v(3., -.35, .25), many(CEL + UP * .1, F), np.exp(-((t - TG + .25) / .35) ** 2)) + sway(t, .4, 13, .8), w=.75, max_head=.9); curl(e, ELLA, "R", 30, 8, w)
    toma = ease(t, TG - .06, TG + .14); c, q = en_puno(e, "L", toma); fijo = np.broadcast_to(QS, (F, 4)); q = np.where((q * fijo).sum(-1, keepdims=True) < 0, -q, q); c = mix(many(CEL, F), c, toma); q = qmix(fijo, q, toma); h0, a0 = haz_suelo(F); va = unit(v(1., -.42, .05) + np.stack([0 * t, .30 * np.sin(t * 8.5), .42 * np.sin(t * 6.1 + 1)], -1)); suelta_ = ease(t, TG + .05, TG + .45)
    d0 = unit(APUNTA - h0[0]); di = unit(mix(many(d0, F), va, suelta_) + v(0, -.5, .35) * np.sin(np.pi * suelta_)[:, None]); return e, dict(Telefono=(c, q), Haz=(mix(h0, c + di * .14, toma), along(-di)))
corta = lambda p, T_, n: ([setattr(p, x, getattr(p, x)[n:]) for x in ("t", "G", "P", "O", "root", "yawq")], {k_: (x[0][n:], x[1][n:]) for k_, x in T_.items()})[1]


e, O8 = huye(t); cp = cp_(t); face(cp, t, [], jaw=.1, lids=.6, blinks=(9.,))
E.shot((-9.95, .40, .92), (-11.9, .52, .06), 44, {"cerca": (e, her_face(t, [], (1.1,), fear=1., gasp=.45 + .25 * np.sin(t * 9), cry=.55)), "pasajero": (cp, None)}, O8, (), .12, [linterna(5.5, ang=42.), light((-9.0, 1.5, .9), LUN, 1.6, 4.6), light((-15.8, 1.6, .5), FUE, 1.2, 3.6)],
       to_cam=(-8.95, .52, .98), to_aim=(-11.2, .66, .06), to_fov=44, aire=NEGRO * 1.2, shake=1.5, captura=("cerca",), herida=W8, sale=("isabella",), bestia=skull("caminar", [[0, -16.6, 0, .10, 90], [2.0, -15.3, 0, .10, 90, 1]], 0., .95, brasa=[[0, 1.4], [2., 1.8]]))
t = np.arange(0, 3.8 + 2.5 / FPS, 1 / FPS); e, O8 = huye(t); O8 = corta(e, O8, int(T8 * FPS)); t = E.time(19.7 + T8, 23.5); t = t[:len(e.t)]; e.t = t; F = len(t); cp = cp_(t); face(cp, t, [], jaw=.1, lids=.6, blinks=(9.,))
E.shot((-8.55, .62, .95), (-11.1, .72, .06), 46, {"cerca": (e, her_face(t, [], (.3,), fear=1., gasp=.6 + .25 * np.sin(t * 9), cry=.3)), "pasajero": (cp, None)}, O8, (), .12, [linterna(7., ang=38.), light((-9.0, 1.7, .9), LUN, 2.2, 5.0), light((-15.4, 1.6, .5), FUE, 1.6, 4.)],
       to_cam=(-8.15, .95, .95), to_aim=(-9.9, 1.22, .12), to_fov=48, aire=NEGRO * 1.4, shake=1.8, captura=("cerca",), herida=W8, bestia=skull("caminar", [[0, -15.3, 0, .10, 90]], 1.9, 0., brasa=[[0, 1.8], [1.8, 2.2]]))

# 8b. Ella ya salió. Skull la mira irse, sin seguirla: baja la cabeza. A sus pies está su presa.
PRESA = (-15.35, 0, .05); t = E.time(23.5, 25.2); F = len(t); cp = cp_(t); face(cp, t, [], jaw=.1, lids=.6, blinks=(9.,))
E.shot((-11.30, .62, .84), (-15.0, 1.22, -.12), 50, {"pasajero": (cp, None)}, None, (), .12, [light((-12.6, 1.7, .9), LUN, 1.3, 4.2, solo=True), light((-13.6, 1.0, .5), TEL, .45, 2.2, solo=True), light((-16.7, 2.3, -.7), FUE, 1.6, 3.4)],
       to_cam=(-11.55, .60, .78), to_aim=(-14.95, 1.16, -.15), to_fov=49, aire=NEGRO, shake=.7, herida=W8, sale=("cerca",), bestia=skull("quieto", [[0, *PRESA, 90]], .4, 1., giros=MIRA, brasa=[[0, 2.2], [1.7, 1.6]]))

# 8c. Lo engancha por la espalda y se lo lleva arrastrando hacia lo oscuro.
def llevado(t, G_, rum=-90.):
    """el muerto boca abajo, colgado del gancho por la espalda alta: el pecho en el aire, la cabeza caída, y las piernas y las manos arrastrando."""
    F = len(t); f, l = dir_(rum); m_ = lambda a: many(a, F); pel = G_ * v(1, 0, 1) - f * .47 + UP * (.125 + .012 * np.abs(np.sin(G_[:, :1] * np.pi / .6))); vai = np.sin(t * 5.1) * .5 + np.sin(t * 8.3 + 1) * .25
    p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], (0, 0), rum, False); p.root = pel.copy(); p.fk(); p.turn(0, qaxis_v(m_(l), np.full(F, np.radians(84.))))
    for n, g in (("Bip01 Spine", 14.), ("Bip01 Spine1", 16.), ("Bip01 Spine2", 12.)): p.turn(A.b.i(n), qaxis_v(m_(l), np.radians(-g - 1.5 * vai)))
    sube = (G_ - UP * .07 - p.P[:, A.b.i("Bip01 Spine2")]) * v(1, 1, 1); p.root = p.root + sube * v(1, .35, 1); p.fk(); p.turn(A.neck, qaxis_v(m_(l), np.radians(30. + 5 * vai))); p.turn(A.neck, qaxis_v(m_(UP), np.radians(16. + 6 * vai)))
    for sd, m, fa in (("L", 1, 0.), ("R", -1, 1.3)):
        a = A.arm[sd]; h = p.P[:, a[0]]; g = h * v(1, 0, 1) - f * .40 + l * m * (.12 + .03 * np.sin(t * 4.2 + fa))[:, None] + UP * (.05 + .02 * np.abs(np.sin(G_[:, 0] * np.pi / .6 + fa)))[:, None]; hand(p, A, sd, g, l * m * .8 + UP * .5); palm(p, A, sd, -f + l * m * .1, UP * .7 - l * m * .7); curl(p, A, sd, 24, 14)
        b = A.leg[sd]; pp = p.P[:, b[0]]; ft = pp * v(1, 0, 1) - f * .82 + l * m * (.07 + .03 * np.sin(t * 3.4 + fa))[:, None] + UP * (.085 + .015 * np.abs(np.sin(G_[:, 0] * np.pi / .6 + 2 * fa)))[:, None]; p.reach(b[0], b[1], b[2], ft, m_(v(0, -1, 0) + l * m * .5), 1.); p.orient(b[2], qm(qaxis_v(m_(l), np.full(F, np.radians(146.))), qm(qaxis_v(m_(UP), np.full(F, np.radians(rum))), np.broadcast_to(A.b.R[b[2]], (F, 4)))), 1.)
    face(p, t, [], jaw=.2, lids=.8, blinks=(9.,)); return p


GA = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "skull_gancho.json"))); PT = np.array(GA["punta"]); LA = GA["largo"]; VEL8 = 1.3; VA = .63 * VEL8; X0 = v(-15.45, 0, -.50)   # vagon.py: la punta del gancho mientras arrastra
t = E.time(25.2, 27.9); F = len(t); f8, l8 = dir_(-90.); tg = (t * VEL8 % LA) * 30.; off = np.stack([np.interp(tg, np.arange(len(PT)), gauss(np.pad(PT[:, i], 6, "wrap"), 1.2)[6:-6]) for i in range(3)], -1); G8 = X0 + f8 * (VA * t)[:, None] + l8 * off[:, :1] + UP * off[:, 1:2] + f8 * off[:, 2:3]
p = llevado(t, G8)
E.shot((-11.45, .60, .46), (-15.2, .92, -.22), 50, {"pasajero": (p, None)}, None, ("Rastro",), .12, [light((-12.4, 1.5, .5), LUN, 1.9, 4.6, solo=True), light((-14.5, 2.3, .9), FUE, 1.5, 4.2, solo=True), light((-17.2, 1.5, -.3), FUE, 1.8, 4.2), light((-19.2, 1.3, -.3), FUE, 0, 3.8, curva=[[0, 0], [1.0, .2], [2.7, 1.2]])],
       to_cam=(-11.95, .58, .40), to_aim=(-16.0, .84, -.22), to_fov=43, aire=NEGRO * .8, shake=1.0, captura=("pasajero",), herida=W9, bestia=skull("arrastrar", [[0, *X0, 270], [2.7, *(X0 + f8 * VA * 2.7), 270, 1]], 0., VEL8, brasa=[[0, 1.6]]))

# 9. Afuera: sale a tropezones por la boca del túnel.
t = E.time(27.9, 29.3); F = len(t); e = corre(ELLA, t, (-10.3, .05), 72., 1.35, 1.10); lean(e, ELLA, 8 + 6 * np.sin(t * 4)); look(e, ELLA, many(v(-4., 1.3, 2.4), F), w=.5, max_head=.6); curl(e, ELLA, "R", 34, 10); LEO = [[-8.05, 0, -.95], -40]
def en_mano(e, rum): c, q = en_puno(e, "L"); f, l = dir_(rum); d = unit(f - UP * .5 + np.stack([0 * e.t, .22 * np.sin(e.t * 9), .35 * np.sin(e.t * 6)], -1)); return dict(Telefono=(c, q), Haz=(c + d * .14, along(-d)))
E.shot((-4.9, 1.05, 2.05), (-9.2, 1.42, .10), 48, {"isabella": (e, her_face(t, [], (), fear=1., gasp=.7))}, en_mano(e, 72.), (), 1.0, [linterna(3.5, ang=34.), light((-7.4, 2.6, 1.6), LUN, 2.2, 5.)], to_aim=(-7.9, 1.30, .50), shake=2.0, captura=("isabella",), sale=("pasajero",), leo=LEO)

# 10. Frena y se da vuelta. El túnel está ahí, abierto. Leo llega a su lado.
I0 = (-7.4, .8); t = E.time(29.3, 31.8); F = len(t); e = encadena(ELLA, t, (0, 0), 68, [("f_walk_stop", .55, 1.15, 0., 0.), ("f_turn_left_180", 0., 1.15, .55, .35), ("f_idle_nervous_03", 0., .8, 9., .1)]); e.root = e.root + v(I0[0], 0, I0[1]) * 1. - e.root[-1] * v(1, 0, 1); e.fk(); lean(e, ELLA, 13 + 3.5 * np.sin(t * 2 * np.pi * .8)); look(e, ELLA, many(v(-12., 1.25, .0), F), w=.8 * ease(t, .9, 1.7), max_head=1.0)
T10 = en_mano(e, 68.); d_ = unit(e.forward(0) * v(1, 0, 1)); d_ = unit(d_ + np.cross(UP, d_) * .18 - UP * .62); T10["Haz"] = (T10["Telefono"][0] + d_ * .22 + np.cross(UP, d_) * .10, along(-d_))
E.shot((-4.55, 1.55, 2.60), (-8.4, 1.12, .40), 50, {"isabella": (e, None)}, T10, (), 1.0, [linterna(3., ang=34.), light((-6.9, 2.5, 1.9), LUN, 1.5, 4.5)], to_cam=(-4.95, 1.55, 2.30), to_aim=(-8.7, 1.16, .30), to_fov=45, aire=1.0, shake=.7, captura=("isabella",), leo=LEO)

# 11. Se mira la mano. Y adentro vuelve a rascar la cadena.
t = E.time(31.8, 34.6); F = len(t); e = isa(t, I0, -112, v(-9.6, 1.25, .1), start=17., w=.8); lean(e, ELLA, 8 + 2.5 * np.sin(t * 2 * np.pi * .7)); f_, l_ = dir_(-112); m = e.P[:, ELLA.arm["R"][0]] * v(1, 0, 1) + f_ * .30 + l_ * .13 + UP * (1.24 + .02 * ease(t, .2, .9))[:, None] + sway(t, .006, 3, 2.4)
hand(e, ELLA, "R", m, -l_ * .7 - UP); palm(e, ELLA, "R", UP * .85 + l_ * .55, -f_ + UP * .35 + l_ * .2); curl(e, ELLA, "R", 22 + 5 * np.sin(t * 9) * .4, 12); ojos = mix(m + UP * .05, many(v(-9.6, 1.45, .1), F), ease(t, 2.05, 2.30)); look(e, ELLA, ojos, w=.75)
E.shot((-8.62, 1.40, .52), (-7.42, 1.45, .78), 39, {"cerca": (e, her_face(t, [(.65, 1.15, "Le solté la mano.")], (.4, 1.9), cry=.5, fear=.25 + .6 * ease(t, 2.05, 2.35), gasp=.4 * ease(t, 2.05, 2.35)))}, None, (), 1.0, [light((-8.6, 2.3, -.4), LUN, 1.6, 4.), light((-6.4, 2.0, 1.6), LUN, 1.0, 3., solo=True)], to_fov=35, aire=1.0, shake=.5)
E.say(32.4, 34.2, "Isabella: «Le solté la mano.»")

# 12. El túnel abierto. Al fondo él sigue ahí, con su presa: se detiene, da vuelta la cabeza y la mira. No viene. Y se apaga.
RL = [[0, .20], [.85, 1.18], [1.1, 1.27], [1.85, 1.27], [2.1, 1.40], [2.6, 2.05]]; t = E.time(34.6, 37.2); F = len(t); e = isa(t, I0, -112, v(-12., 1.3, .0), start=20., w=.9); lean(e, ELLA, 6)
sm = lambda t, k: np.interp(t, *zip(*k)); fino = np.arange(0, 2.6 + 3 / FPS, .002); suave = np.zeros_like(fino)   # el mismo reloj que live_beast.gd: suave entre punto y punto
for (t0, a0), (t1, a1) in zip(RL, RL[1:]): w_ = np.clip((fino - t0) / (t1 - t0), 0, 1); suave = np.where(fino >= t0, a0 + (a1 - a0) * w_ * w_ * (3 - 2 * w_), suave)
rj = np.interp(t, fino, suave); X9 = v(-17.2, 0, -.50); an9 = .63 * (rj - RL[0][1]); tg = (rj % LA) * 30.; off = np.stack([np.interp(tg, np.arange(len(PT)), gauss(np.pad(PT[:, i], 6, "wrap"), 1.2)[6:-6]) for i in range(3)], -1); G9 = X9 + f8 * an9[:, None] + l8 * off[:, :1] + UP * off[:, 1:2] + f8 * off[:, 2:3]
VOLTEA = lambda g, x: [[0, 0, 0, 0], [.82, 0, 0, 0], [1.10, x, g, 0], [1.85, x, g, 0], [2.15, 0, 0, 0]]
E.shot((-6.55, 1.52, 1.42), (-10.7, 1.18, .05), 37, {"isabella": (e, None), "pasajero": (llevado(t, G9), None)}, None, (), .9, [light((-8.3, 2.2, .6), LUN, 1.4, 4.), light((-16.3, 2.0, .6), FUE, 0, 3.6, curva=[[0, 0], [.15, 0], [.40, 2.4], [1.85, 2.4], [2.3, 0]]), light((-18.6, 1.4, -.3), FUE, 0, 3.6, curva=[[0, 0], [.15, 0], [.40, 1.3], [1.9, 1.3], [2.4, 0]])], to_aim=(-11.6, 1.16, .10), to_fov=28, aire=.8, shake=.8, herida=W9,
       bestia=dict(skull("arrastrar", [[0, *X9, 270]] + [[k[0], *(X9 + f8 * .63 * (k[1] - RL[0][1])), 270] for k in RL[1:]], 0., 1., giros={"neck_01": VOLTEA(58, 0), "head": VOLTEA(80, -14)}, brasa=[[0, 0], [.15, 0], [.45, 1.8], [1.8, 1.8], [2.2, .1]]), reloj=RL))

# ---- sonidos ----
def pasos(a, b, cada, x0, vel, z, db, tono=1., que="step_gravel"):
    for k, q in enumerate(np.arange(a, b, cada)): E.cue(float(q), que, db, [float(x0 + vel * (q - a)), 0, z], tono + .04 * (k % 3))
E.cue(0, "hush", 38.); E.cue(.1, "shed_wind", -18, [-9., 2., 0], .8); pasos(.35, 2.6, .55, -15.8, 1.2, 0, -9)
E.cue(.55, "chain_drag", -11, [-21., .1, .5], .92)   # la cadena rasca los rieles, lejos; ella todavía no la nota
E.cue(2.95, "breath_low", -12, [-13., 1.5, 0], 1.3)
for k in range(5): q = 3.0 + k * .80; E.cue(q, "step_gravel", -10 + k, [-19. + k * 1.1, 0, 0], .92); E.cue(q + .30, "cloth_move", -13 + k, [-19. + k * 1.1, .2, 0], .7)   # un pie pisa y el otro arrastra
E.cue(5.15, "chain_drag", -5, [-18.5, .1, .5], .88); E.cue(6.6, "hurt_low", -11, [-14.2, 1.4, 0], 1.)
E.cue(7.05, "step_gravel", -9, [-13.7, 0, 0], .9); E.cue(7.42, "step_gravel", -10, [-13.5, 0, 0], .95); E.cue(7.7, "cloth_move", -12, [-13., 1.1, 0], 1.1); E.cue(8.5, "breath_low", -10, [-13.4, 1.5, 0], .85)
E.cue(8.75, "dead_silence", 18.6)   # de aquí a que vuelve la luz no suena nada: ni la cadena, ni los perros de lejos; afuera vuelve la noche
E.cue(12.12, "click", -17, [-12.6, 1.3, .3], 1.4); E.cue(12.38, "click", -14, [-12.6, 1.3, .3], 1.1)
E.cue(12.86, "heavy_step", 6, [-14.4, .5, 0], .50); E.cue(12.86, "impact_metal", 3, [-14.2, 1., 0], .42); E.cue(12.88, "creature_breath", 5, [-14.3, 2., 0], .62); E.cue(12.88, "jolt", .55)
E.cue(13.50, "gate_chain", -5, [-14.6, 1.2, -.5], .8); E.cue(13.66, "throw_whoosh", 5, [-14., 1.4, 0], .6)
E.cue(13.80, "hit_heavy", 5, [-13.4, 1.3, 0], .74); E.cue(13.81, "bite", 4, [-13.3, 1.3, 0], .66); E.cue(13.82, "jolt", .75); E.cue(13.86, "hurt_low", 5, [-13.4, 1.5, 0], .88); E.cue(13.95, "bite", -2, [-13.2, 1.2, 0], .95); E.cue(14.02, "hurt", -3, [-12.4, 1.5, 0], 1.12)
E.cue(14.55, "groan_short", -5, [-13.4, 1.5, 0], 1.12); E.cue(14.75, "gate_chain", -4, [-14., 1.2, 0], .75)
E.cue(15.08, "gate_chain", 0, [-14., 1.6, 0], .68); E.cue(15.15, "creature_breath", 2, [-14.5, 2., 0], .58); E.cue(15.35, "hurt", -3, [-12.4, 1.2, 0], 1.08); E.cue(15.45, "cloth_move", -2, [-12.3, .6, 0], 1.); E.cue(15.62, "fall", 1, [-12.2, 0, 0], 1.05); E.cue(15.63, "step_gravel", -1, [-12.2, 0, 0], .85); E.cue(15.64, "jolt", .30)
E.cue(15.95, "impact_metal", -8, [-10.8, 0, -.1], 1.75); E.cue(16.12, "impact_metal", -14, [-10.8, 0, -.1], 1.9); E.cue(16.3, "hurt_low", -5, [-13.4, 1.9, 0], .92); E.cue(16.5, "breath_low", -5, [-12.2, .5, 0], 1.45)
for q in (17.25, 17.72, 18.12): E.cue(q, "gate_chain", -1, [-14.4, 1.8, -.6], .72); E.cue(q + .04, "jolt", .16); E.cue(q + .06, "cloth_move", -3, [-13.6, 1.6, -.6], .8)
E.cue(17.4, "hurt_low", -3, [-13.5, 1.9, -.6], 1.02); E.cue(18.0, "death", -5, [-13.5, 1.9, -.6], .94); E.cue(18.55, "bite", -3, [-13.5, 1.5, -.6], .6); E.cue(18.97, "fall", 3, [-13.8, 0, -.8], .78); E.cue(18.98, "step_gravel", 0, [-13.8, 0, -.8], .62); E.cue(18.99, "jolt", .32); E.cue(19.3, "creature_breath", 3, [-14.4, 2., -.3], .6)
for k, q in enumerate((19.85, 20.72, 21.58)): E.cue(q, "heavy_step", 1 + k * .8, [-16.4 + k * .5, 0, .1], .70); E.cue(q + .02, "jolt", .14 + .04 * k)
E.cue(19.72, "chain_drag", -3, [-15.8, .1, .5], .95)
for k, q in enumerate(np.arange(19.78, 21.75, .27)): E.cue(float(q), "step_gravel", -4 - 2 * (k % 2), [-12.2 + .65 * (q - 19.7), 0, 0], 1.18 + .06 * (k % 3)); E.cue(float(q) + .1, "cloth_move", -9, [-12.2 + .65 * (q - 19.7), .4, 0], 1.2)
for q, d_ in ((19.95, -4), (20.8, -4), (21.65, -3), (22.5, -3)): E.cue(q, "breath_low", d_, [-11.5, .9, 0], 1.5)
E.cue(21.08, "impact_metal", -13, [-10.9, 0, 0], 1.8); E.cue(21.95, "creature_roar_far", 8, [-14.8, 2., 0], .95); E.cue(22.0, "jolt", .5)
pasos(22.25, 23.8, .31, -10.6, 1.35, .1, -5)
E.cue(23.75, "creature_breath", 4, [-15.2, 2., 0], .58); E.cue(24.55, "gate_chain", -7, [-15., 1.2, .4], .72); E.cue(24.9, "creature_breath", -1, [-15.2, 1.6, 0], .52)
E.cue(25.22, "bite", -1, [-14.5, .4, -.1], .62); E.cue(25.24, "chain_drag", 0, [-15., .1, 0], .86); E.cue(26.75, "chain_drag", -4, [-16.4, .1, 0], .82); E.cue(25.3, "cloth_move", 0, [-14.4, .1, -.1], .7)
for k, q in enumerate(np.arange(25.45, 27.9, .74)): E.cue(float(q), "heavy_step", 1 - 1.5 * k, [-15.6 - .6 * k, 0, -.6], .70); E.cue(float(q) + .02, "jolt", .16 - .03 * k)
for k, q in enumerate(np.arange(25.5, 27.9, .42)): E.cue(float(q), "step_gravel", -5 - k, [-14.2 - .34 * k, 0, -.1], .60 + .04 * (k % 2)); E.cue(float(q) + .2, "cloth_move", -6 - k, [-14.2 - .34 * k, .1, -.1], .72)
D9 = 4.4   # lo de afuera
pasos(27.95, 29.35, .31, -9.6, 1.35, .1, -5)
E.cue(25.12 + D9, "step_gravel", -8, [-7.5, 0, .7], .95); E.cue(25.75 + D9, "step_gravel", -10, [-7.4, 0, .8], 1.); E.cue(26.3 + D9, "step_gravel", -11, [-7.4, 0, .8], .92)
for q, d_ in ((25.15, -3), (26.05, -4), (26.95, -6), (27.95, -8)): E.cue(q + D9, "breath_low", d_, [-7.4, 1.5, .8], 1.42)
E.cue(29.35 + D9, "chain_drag", -5, [-18.5, .1, .5], .90)   # adentro, otra vez
E.cue(35.75, "creature_breath", 3, [-18.4, 1.8, 0], .60); E.cue(34.75, "heavy_step", -2, [-17.4, 0, 0], .72); E.cue(35.4, "heavy_step", 0, [-17.8, 0, 0], .72); E.cue(36.5, "chain_drag", -3, [-18.4, .1, 0], .84); E.cue(36.7, "heavy_step", -3, [-18.6, 0, 0], .70)   # sigue ahí: es lo que se oye en el juego si ella intenta volver
E.write()
