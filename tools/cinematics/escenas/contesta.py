"""Contesta (tren descarrilado). Isabella llama a Hernán y el teléfono suena ahí mismo, dentro del abrigo rojo de la señora que él buscaba.
Uso: python3 tools/cinematics/escenas/contesta.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image

ISA = "res://assets/characters/isabella/isabella.glb"; IS = (-9.05, 1.05); SE = v(-10.50, .150, -.24); HE = v(-10.27, .165, .34)
E = Reel("contesta", 20.0, {"hernan": dict(model="res://assets/characters/hernan/hernan.glb"), "senora": dict(model="res://assets/characters/senora/senora.glb"), "isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True), "primera": dict(model=ISA, close_up=True)},
         {}, sala="res://levels/tracks/derailed_train.tscn", hide=["Trains/WreckTipped/Wagon/TailLamp1", "Trains/CoachWest/Wagon/TailLamp-1", "Trains/FreightJammed/Wagon/TailLamp-1", "Trains/FreightJammed/Wagon/TailLamp1"], brazos=True, banderas=["met:hernan"])
P = E.d["props"]; NIDO = v(-10.60, .25, .0); CA = v(IS[0], 1.56, IS[1])
tl.llamada("Hernán", "Llamando…", "00:41", 5).save(E.out + "/llama.png"); tl.mensajes("00:41", 5, "1 raya", "última vez 00:20", [("h", "00:20"), ("<", "La encontré, señorita."), ("<", "Está helada."), ("<", "Le dejé mi teléfono\nen el abrigo.")], btn="LLAMAR A HERNÁN", pie=" ", quien="Hernán").save(E.out + "/recado.png"); tl.llamada("Hernán", "Llamada terminada", "00:41", 5).save(E.out + "/corta.png"); Image.new("RGB", (64, 128), (3, 3, 4)).save(E.out + "/oido.png")
P["Telefono"] = dict(telefono="recado.png")
y, x = np.mgrid[-1:1:128j, -1:1:128j]; L = np.clip(np.exp(-((np.abs(x) / .62) ** 2.6 + (np.abs(y) / .66) ** 2.6)) - .03, 0, 1) * np.clip((1 - np.maximum(np.abs(x), np.abs(y))) / .15, 0, 1); Image.fromarray(np.dstack([np.full((128, 128, 3), 255.), L * 255]).astype("u1")).save(E.out + "/brillo.png")
P["Brillo"] = dict(cuadro=[.125, .195], png="brillo.png", suma=True, plano=True, col=[.70, .30, .22], sombra=False, orden=3)
P["Foto"] = dict(piezas=[dict(cuadro=[.130, .100], png="foto_senora.jpg", rug=.55, doble=False), dict(caja=[.130, .100, .0008], p=[0, 0, -.0008], col=[.80, .77, .69], rug=.9)])
Image.open(REPO + "/data/live/hernan/foto_senora.jpg").save(E.out + "/foto_senora.jpg", quality=92)
FUE = (1., .50, .24); LUN = light((-10.8, 3.0, 1.6), FRI, 1.5, 5.)


def acostar(p, A, at, yaw, boca_arriba):
    f, l = dir_(yaw); p.root = p.root * 0 + at; p.fk(); p.turn(0, qaxis(tuple(l), np.radians(-88 if boca_arriba else 88))); return f, l
def pierna(p, A, s, ft, rodilla, l, deg, yaw):
    a = A.leg[s]; F = len(p.t); p.reach(a[0], a[1], a[2], many(ft, F), many(rodilla, F), 1.0); p.orient(a[2], qm(np.broadcast_to(qaxis(tuple(l), np.radians(float(deg))), (F, 4)), np.broadcast_to(qm(qaxis((0, 1., 0), np.radians(float(yaw))), A.b.R[a[2]]), (F, 4))), 1.0)
def senora(t, cierra=None, sube=None):
    """de espaldas en el ripio, el abrigo rojo abierto; `cierra`: la mano baja al bolsillo; `sube`: levanta la cabeza."""
    A = SENORA; F = len(t); p = act(A, t * 0, [("f_idle_breathe_01", 1.5, 1., None, True)], (SE[0], SE[2]), 90, False); f, l = acostar(p, A, SE, 90, True); s = np.zeros(F) if sube is None else sube
    p.turn(A.spine, qaxis_v(np.broadcast_to(l, (F, 3)).astype(float), np.radians(26.) * s))
    for sd, m, d in (("L", 1, .10), ("R", -1, .16)): pierna(p, A, sd, SE + f * .86 + l * m * d + v(0, -.045, 0), v(0, 1, 0) + l * m * .5, l, -62, 90)
    h = p.P[:, A.arm["R"][0]]; suelto_ = h + f * .30 - l * .30; suelto_[:, 1] = .10; w = np.zeros(F) if cierra is None else cierra; bol = SE + BOL - f * .10 + v(0, .055, 0)
    hand(p, A, "R", mix(suelto_, many(bol, F), w) + UP * (.10 * np.sin(np.pi * w))[:, None], -l * 1. + v(0, .6, 0)); palm(p, A, "R", unit(mix(many(f * .8 - l * .5, F), many(f * 1. + l * .1, F), w)), unit(mix(many(v(0, 1, 0) + l * .3, F), many(v(0, -1, 0) + l * .15, F), w))); curl(p, A, "R", 30 + 26 * w, 14)
    H = p.P[:, A.arm["L"][0]] + f * .26 + l * .22; H[:, 1] = .10; hand(p, A, "L", H, l + v(0, .5, 0)); palm(p, A, "L", f + l * .4, v(0, 1, 0)); curl(p, A, "L", 28, 10)
    p.turn(A.neck, qaxis(tuple(f), np.radians(26.))); p.turn(A.head, qaxis_v(np.broadcast_to(l, (F, 3)).astype(float), np.radians(20.) * s)); return p
def hernan(t):
    """boca abajo a su lado, con la mano encima de ella."""
    A = HERNAN; F = len(t); p = act(A, t * 0, [("m_idle_neutral_03", 1.5, 1., None, True)], (HE[0], HE[2]), -100, False); f, l = acostar(p, A, HE, -100, False); p.turn(A.spine, qaxis(tuple(l), np.radians(-5.)))
    hand(p, A, "R", SE + v(-.24, .140, .06), -l + v(0, .7, 0)); palm(p, A, "R", unit(-l * .9 + f * .3), v(0, -1, 0)); curl(p, A, "R", 18, 8)
    H = p.P[:, A.arm["L"][0]] - f * .32 + l * .30; H[:, 1] = .07; hand(p, A, "L", H, l + v(0, .5, 0)); palm(p, A, "L", -f + l * .3, v(0, 1, 0)); curl(p, A, "L", 34, 10)
    for sd, m, k in (("L", 1, .84), ("R", -1, .74)): pierna(p, A, sd, HE - f * k + l * m * .15 + v(0, -.05, 0), v(0, -1, 0) + l * m * .8, l, 150, -100)
    p.turn(A.neck, qaxis((0, 1., 0), np.radians(-42.))); return p
BOL = v(.06, .105, .135)   # el bolsillo derecho del abrigo, desde la cadera
def late(t, desde=0., hasta=99.): return (np.sin((t + .1) * 2 * np.pi * 1.15) > -.35) & (t >= desde) & (t < hasta)
def brillo(on): F = len(on); U = many(v(-1., .12, 0), F); N = many(unit(v(.10, .86, .50)), F); return {"Brillo": pose_of(SE + BOL - UP * (6. * ~on)[:, None], unit(U - N * (U * N).sum(-1, keepdims=True)), N)}
LB = lambda e: dict(en="Brillo", p=[0, 0, .16], c=[1., .52, .40], e=e, r=1.5, esp=.05)
def cuerpos(t, **k): h, s = hernan(t), senora(t, **k); return {"hernan": (h, None), "senora": (s, None)}
def cara(d, t, lids=1., jaw=.25): face(d["hernan"][0], t, [], lids=1., jaw=.2, blinks=(9.,)); face(d["senora"][0], t, [], lids=lids, jaw=jaw, blinks=(9.,)); return d
def foto(F): U, N = axes(many(unit(v(.1, .97, .22)), F), v(-1, 0, .3)); return {"Foto": pose_of(many(SE + v(-.10, .148, .02), F), U, N)}
def isa(t, yaw, gaze, eyes=None, start=2., w=.9, at=IS, **k): return look(act(ELLA, t, [("f_idle_nervous_01", start, .8, None, True)], at, yaw), ELLA, gaze, eyes, w, **k)
def oreja(e): h, f = e.P[:, ELLA.head], e.forward(ELLA.head); l = unit(np.cross(np.broadcast_to(UP, f.shape), f)); return h + np.cross(f, l) * .06 + f * .02 + l * .090
def pantalla(e, r=1.3): return dict(en="Telefono", p=[0, 0, .10], c=[.95, .80, .58], e=e, r=r, esp=.05)
OI = [[0, "Telefono", "oido.png"]]

# 1. En primera persona: el recado de Hernán y el dedo que aprieta LLAMAR.
t = E.time(0, 3.6); e = act(ELLA, t, [("f_idle_nervous_01", 2., .5, None, True)], IS, 62); vis = v(-.80, .40, -.46); c0 = v(IS[0] + .45, 1.36, IS[1] + .23); U0, N0 = axes(vis)
near = np.clip(ease(t, 1.5, 1.95) * (1 - ease(t, 2.5, 3.0)), 0, 1); c, U, N = in_hand(e, c0 + sway(t, .0035, 3, .35), vis + sway(t, .012, 8, .3), pulgar=dict(over=near, push=np.exp(-((t - 2.2) / .16) ** 2))); o = c[0] + N0[0] * .37
E.shot(o, o - N0[0], 33, {"primera": (e, None)}, {"Telefono": pose_of(c, U, N)}, (), .8, [light((-8.5, 2.4, 2.1), FRI, .8, 3.), pantalla(.14)], to_fov=31, shake=.5, screens=[[0, "Telefono", "recado.png"], [2.25, "Telefono", "llama.png"]], tiene={"Telefono": ("primera", "R")})

# 2. Con el teléfono al oído. Algo suena cerca: primero los ojos, después la cabeza.
t = E.time(3.6, 7.2); F = len(t); lejos = v(-10.1, 1.6, -3.); g = ease(t, 1.9, 2.6); g2 = ease(t, 1.55, 1.8); e = isa(t, 216, mix(many(lejos, F), many(v(-10.4, 1.05, .3), F), g), mix(many(lejos, F), many(NIDO, F), g2), max_head=.9, start=3.); c, U, N = to_ear(e, "L", fuera=.012)
E.shot((-10.05, 1.47, -.12), (-9.05, 1.49, 1.06), 40, {"cerca": (e, her_face(t, [(.35, .9, "A ver si suena.")], (1.4, 2.9), fear=.55 * g2, doubt=.3 * (1 - g2)))}, {"Telefono": pose_of(c, U, N)}, (), .9, [LUN, light((-9.9, 1.9, -.3), CAL, .7, 2.6, solo=True)], to_fov=36, screens=OI, tiene={"Telefono": ("cerca", "L")}, pegado=[("cerca", "L")], toca={("cerca", "L"): oreja(e)})
E.say(3.9, 5.5, "Isabella: «A ver si suena.»")
E.say(7.5, 10.1, "Isabella: «El teléfono de Hernán. Se lo dejó a ella.»")   # no es el número de la señora (dev-49)

# 3. Por sobre su hombro: el abrigo rojo y la luz que late adentro del bolsillo.
t = E.time(7.2, 10.2); F = len(t); d = cara(cuerpos(t), t); e = isa(t, -128, NIDO, start=4.); hand(e, ELLA, "R", v(IS[0] - .16, 1.14, IS[1] - .30), v(.5, -1, .5)); c, U, N = in_hand(e, v(IS[0] - .22, 1.18, IS[1] - .26), unit(v(.45, .9, .55)))
E.shot((-8.20, 1.82, .90), (-10.25, .42, .22), 46, {**d, "isabella": (e, None)}, {"Telefono": pose_of(c, U, N), **brillo(late(t)), **foto(F)}, (), .9, [LUN, LB(.7)], to_cam=(-8.32, 1.76, .82), to_fov=42, tiene={"Telefono": ("isabella", "R")}, screens=[[0, "Telefono", "llama.png"]])

# 4. De cerca: el bolsillo, la foto y la mano de él.
t = E.time(10.2, 12.6); F = len(t); d = cara(cuerpos(t), t)
E.shot((-9.85, 1.02, .52), (-10.50, .24, .00), 40, d, {**brillo(late(t)), **foto(F)}, (), .9, [LUN, LB(.45)], to_cam=(-9.95, .92, .47), to_fov=36)

# 5. Ella entiende. Corta.
t = E.time(12.6, 15.0); F = len(t); e = isa(t, -128, NIDO, start=6.); c, U, N = in_hand(e, v(IS[0] - .30, 1.24, IS[1] - .22), unit(v(.60, .72, .42)), pulgar=dict(over=ease(t, .7, 1.1), contesta=np.exp(-((t - 1.45) / .18) ** 2)))
E.shot((-10.05, 1.20, .12), (-9.08, 1.42, 1.00), 40, {"cerca": (e, her_face(t, [], (.9,), fear=.7, cry=.35))}, {"Telefono": pose_of(c, U, N)}, (), .9, [LUN, light((-10.0, 1.0, .3), FUE, .5, 2.4, solo=True), pantalla(.35)], to_fov=36, tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "llama.png"], [1.5, "Telefono", "corta.png"]])

# 6. La luz se apaga. La mano de ella se cierra sobre el bolsillo.
t = E.time(15.0, 17.6); F = len(t); d = cara(cuerpos(t, cierra=ease(t, 1.0, 1.55)), t)
E.shot((-9.90, .90, .50), (-10.48, .24, .00), 38, d, {**brillo(late(t, 0, .12)), **foto(F)}, (), .9, [LUN, LB(.45)], to_fov=34)

# 7. La cabeza que se levanta, y al fondo Isabella que retrocede.
t = E.time(17.6, 20.0); F = len(t); d = cuerpos(t, cierra=np.ones(F), sube=ease(t, .5, 1.6)); d = cara(d, t, lids=.1 + .9 * (1 - ease(t, .4, .6)), jaw=.5)
e = isa(t, -128, NIDO, start=8.); step(e, ELLA, (.36, .30), .9); hand(e, ELLA, "R", v(IS[0] + .06, 1.16, IS[1] + .02) + v(.30, 0, .24) * ease(t, .95, 1.7)[:, None] + v(-.2, 0, -.18), v(.5, -1, .5)); hh = e.P[:, ELLA.arm["R"][2]]; c, U, N = in_hand(e, hh + v(-.05, .06, -.05), unit(v(.45, .9, .55)))
E.shot((-11.62, .46, -.78), (-9.95, .72, .45), 50, {**d, "isabella": (e, her_face(t, [], (), fear=1., gasp=.4))}, {"Telefono": pose_of(c, U, N), **foto(F)}, (), .9, [LUN, light((-11.5, 1.3, -.7), FRI, 1.1, 2.4), light((-8.2, 2.0, 1.9), CAL, .6, 3., solo=True)], to_fov=45, tiene={"Telefono": ("isabella", "R")}, screens=[[0, "Telefono", "corta.png"]])
# Sonido: el tono en el oído, el teléfono dentro del abrigo y, cuando corta, el silencio.
NID = [-10.4, .25, .1]; TEL = [-9.0, 1.5, 1.0]
E.cue(0, "hush", E.d["length"] + 4); E.cue(.05, "shed_wind", -16); E.cue(2.18, "click", -8, TEL); E.cue(2.9, "phone_wait", -16, TEL); E.cue(4.6, "phone_wait", -19, TEL)
for a, db in ((5.10, -13), (7.15, -7), (9.20, -6), (11.25, -3)): E.cue(a, "phone_coat", db, NID)
E.cue(13.30, "phone_coat_cut", -8, NID); E.cue(14.02, "click", -10, TEL); E.cue(12.9, "breath_low", -9, [-9.05, 1.4, 1.05]); E.cue(6.1, "step_gravel", -14, [-9.05, .1, 1.05])
E.cue(16.05, "cloth_move", -1, NID); E.cue(16.5, "impact_wood", -22, NID, 1.6); E.cue(18.05, "groan_short", -3, [-10.5, .3, -.2], 1.35); E.cue(18.0, "jolt", .25)
E.cue(18.55, "step_gravel", -8, [-8.9, .1, 1.1]); E.cue(18.95, "step_gravel", -8, [-8.7, .1, 1.3])
# Música: calla para que se oiga el teléfono dentro del abrigo; cuando ella entiende, «Heartbreaking»; y el golpe con la cabeza que se levanta.
E.music("title", 1, 0., [0, -60], [1.5, 3], [4.5, 3], [5.1, -60])
E.music("leo", 4, 8.6, [7.6, -60], [9.5, -2], [13.3, -2], [13.6, 1], [17.1, 1], [17.8, -60])
E.music("tension", 2, 40.5, [17.9, -60], [18, 0], [20, -4])
E.write()
