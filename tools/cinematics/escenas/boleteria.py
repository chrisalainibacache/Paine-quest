"""«¿Quién está contigo?» (boletería). Paz llama, oye respirar a alguien que Isabella no ve; la manilla baja y hay dos pies bajo la puerta.
Uso: python3 tools/cinematics/escenas/boleteria.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl
from PIL import Image, ImageDraw, ImageFilter

ISA = "res://assets/characters/isabella/isabella.glb"
E = Reel("boleteria", 27.0, {
    "primera": dict(model=ISA, without=["Cara"], hands=["isabella", "primera"]),
    "isabella": dict(model=ISA, close_up=True),
    "cerca": dict(model=ISA, close_up=True, hands=["isabella", "cerca"])},
    sala="res://levels/station/ticket_office.tscn", hide=["Doors/ToCorridorHandle", "Doors/ToCorridorSill"], brazos=True)
P = E.d["props"]; AT = (2.02, -2.72)

# ---- pantallas ----
M = [("<", "¿Ya estás arriba del tren?"), ("<", "En Alameda se cortó la luz."), ("<", "Hay militares en la puerta.\nNo dejan salir a nadie."), ("h", "23:52"), (">", "No hay ningún tren."), ("x", "No enviado")]
for n, pie in (("sms_a", "Busca señal"), ("sms_b", "Llamando…"), ("sms_c", "Sin señal")): tl.mensajes("23:58", 9, None, "última vez 23:52", M, btn="LLAMAR A PAZ", pie=pie).save(f"{E.out}/{n}.png")
tl.entrante("Paz", "23:59", 9).save(E.out + "/entra.png"); Image.new("RGB", (64, 128), (3, 3, 4)).save(E.out + "/oido.png")   # al oído la pantalla se apaga
tl.mensajes("00:00", 9, None, "última vez 23:59", M[:4] + [("-", "Paz eliminó este mensaje")], btn="LLAMAR A PAZ", pie="Sin señal").save(E.out + "/borrado.png")
P["Telefono"] = dict(telefono="sms_a.png")

# ---- puerta: manilla que gira, luz por debajo y dos pies ----
ZP, YP = -.235, 1.05; BR = dict(col=[.62, .52, .30], met=.75, rug=.30)
P["Placa"] = dict(piezas=[dict(caja=[.006, .20, .048], p=[3.904, YP - .035, ZP], col=[.40, .33, .20], met=.7, rug=.42), dict(cil=[.010, .012, .045], p=[3.885, YP, ZP], rot=[0, 0, 90], **BR), dict(caja=[.0065, .016, .005], p=[3.9035, YP - .095, ZP], col=[1, .8, .5], plano=True)])
P["Manilla"] = dict(piezas=[dict(cil=[.0095, .0115, .125], p=[0, 0, -.062], rot=[-90, 0, 0], **BR), dict(esfera=.0115, p=[0, 0, -.125], **BR), dict(esfera=.0125, p=[0, 0, 0], **BR)])
W, H = 1024, 384; y, x = np.mgrid[0:1:H * 1j, 0:1:W * 1j]; L = (1 - y) ** 1.35 * np.clip(np.minimum(x, 1 - x) / .08, 0, 1)
Image.fromarray(np.dstack([np.full((H, W, 3), 255.), L * 255]).astype("u1")).save(E.out + "/raya.png")
s = np.clip((1 - np.abs(x - .5) / (.30 + .16 * y)) * (6 - 4.4 * y), 0, 1) * (1 - y) ** .55; Image.fromarray(np.dstack([np.zeros((H, W, 3)), s * 255]).astype("u1")).resize((256, 256)).save(E.out + "/sombra_pie.png")
im = Image.new("L", (256, 128), 0); d = ImageDraw.Draw(im); d.rounded_rectangle((26, 30, 230, 190), 58, fill=255); d.rectangle((18, 108, 238, 128), fill=255); a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.5))); Image.fromarray(np.dstack([np.full((128, 256, 3), 6), a]).astype("u1")).save(E.out + "/zapato.png")
piso = quat(frame(v(0, 0, 1)[None], v(1, 0, 0)[None])[0])
P["Raya"] = dict(cuadro=[.98, 1.25], png="raya.png", suma=True, plano=True, col=[1., .72, .38], p=[3.225, .013, -.6], q=piso, sombra=False)
P["Umbral"] = dict(piezas=[dict(caja=[.012, .085, 1.0], col=[.01, .008, .006], p=[3.842, .0425, -.6]), dict(caja=[.004, .078, .97], plano=True, col=[1., .80, .50], p=[3.835, .042, -.6], sombra=False)])
for n in ("Pie1", "Pie2"):
    P[n] = dict(piezas=[dict(cuadro=[.125, .066], png="zapato.png", alfa=True, plano=True, p=[-.006, .036, 0], rot=[0, -90, 0], sombra=False, orden=2),
                        dict(cuadro=[.34, 1.10], png="sombra_pie.png", alfa=True, plano=True, col=[0, 0, 0, .93], p=[-.545, .016, 0], q=piso, sombra=False, orden=2)])
PUERTA = ["Placa", "Raya", "Umbral"]; PZ = (-.735, -.475)
def pies(t, z1=0., z2=0.): F = len(t); q = np.broadcast_to([1., 0, 0, 0], (F, 4)); return {n: (np.stack([np.full(F, 3.832), np.zeros(F), c + np.broadcast_to(dz, (F,))], -1), q) for n, c, dz in (("Pie1", PZ[0], z1), ("Pie2", PZ[1], z2))}
def manilla(t, deg): F = len(t); return {"Manilla": (np.broadcast_to([3.865, YP, ZP], (F, 3)), qaxis((1., 0, 0), -np.radians(np.broadcast_to(deg, (F,)))))}

VEN = light((1.75, 2.2, -3.2), FRI, 1.0, 3.2); TIBIA = light((1.2, 1.9, -1.6), CAL, .55, 3.2, solo=True)
def brillo(e, r=1.3): return dict(en="Telefono", p=[0, 0, .10], c=[.95, .80, .58], e=e, r=r, esp=.05)
def oido(t, yaw, gaze, eyes=None, start=2.0, w=.9, clip="f_idle_nervous_01", **k):
    e = act(ELLA, t, [(clip, start, .8, None, True)], AT, yaw); return look(e, ELLA, gaze, eyes, w, **k)

def oreja(e): h, f = e.P[:, ELLA.head], e.forward(ELLA.head); l = unit(np.cross(np.broadcast_to(UP, f.shape), f)); return h + np.cross(f, l) * .06 + f * .02 + l * .090   # el auricular no se despega de la oreja
def labios(e): return e.P[:, e.b.i("Bip01 MUpperLip")] + e.forward(ELLA.head) * .015
OI = [[0, "Telefono", "oido.png"]]

# 1. En primera persona: aprieta LLAMAR, no hay señal; en eso entra Paz.
t = E.time(0, 3.9); e = act(ELLA, t, [("f_idle_nervous_01", 2., .5, None, True)], (1.95, -2.35), 62); vis = v(-.80, .40, -.46)
c0 = v(2.40, 1.36, -2.12); U0, N0 = axes(vis); X0 = np.cross(U0, N0)[0]; press = np.exp(-((t - .95) / .16) ** 2) + np.exp(-((t - 1.75) / .15) ** 2); near = np.clip(ease(t, .25, .7) * (1 - ease(t, 2.1, 2.6)), 0, 1); ans = ease(t, 3.2, 3.55)
buzz = ((t > 2.62) & (t < 3.62)) * .0011; c, U, N = in_hand(e, c0 + sway(t, .0035, 3, .35) + np.sin(t * 2 * np.pi * 14)[:, None] * buzz[:, None] * X0, vis + sway(t, .012, 8, .3), pulgar=dict(over=np.maximum(near, ans), push=np.clip(press, 0, 1), contesta=np.exp(-((t - 3.66) / .16) ** 2)))
o = c0 * 0 + c[0] + N0[0] * .37
E.shot(o, o - N0[0], 33, {"primera": (e, None)}, {"Telefono": pose_of(c, U, N), **manilla(t, 0)}, ["Placa"], .55, [VEN, brillo(.14)], to_fov=31, shake=.5, screens=[[0, "Telefono", "sms_a.png"], [1.0, "Telefono", "sms_b.png"], [1.45, "Telefono", "sms_c.png"], [1.8, "Telefono", "sms_b.png"], [2.2, "Telefono", "sms_c.png"], [2.6, "Telefono", "entra.png"]], tiene={"Telefono": ("primera", "R")})
E.say(.35, 2.35, "Isabella: «Sale, po. Sale.»")
E.cue(0, "hush", E.d["length"] + 4); E.cue(.95, "click", -16, None, 1.5); E.cue(1.75, "click", -16, None, 1.5); E.cue(2.62, "phone_buzz", -9); E.cue(2.62, "vibrate", 300); E.cue(3.22, "phone_buzz", -9); E.cue(3.68, "click", -14, None, 1.4)

# 2. En la ventana, con el teléfono al oído.
t = E.time(3.9, 8.1); gz = keys(t, [(0, v(1.55, 1.75, -3.9)), (1.9, v(1.55, 1.75, -3.9)), (2.6, v(2.1, 1.5, -3.9)), (4.2, v(1.4, 1.6, -3.9))]); e = oido(t, 205, gz, start=3.); c, U, N = to_ear(e, "L", fuera=.012)
E.shot((.55, 1.55, -1.35), (2.85, 1.38, -2.32), 42, {"isabella": (e, her_face(t, [(1.95, 1.9, "Aquí no hay ningún tren, Paz.")], (1.2, 3.1), firm=.22, cry=.15))}, {"Telefono": pose_of(c, U, N), **manilla(t, 0)}, ["Placa"], .55, [VEN, TIBIA, brillo(.19)], to_cam=(.72, 1.55, -1.45), pack=[.045, .05, 7], to_fov=40, screens=OI, tiene={"Telefono": ("isabella", "L")}, pegado=[("isabella", "L")], toca={("isabella", "L"): oreja(e)})
E.say(4.05, 5.65, "Paz: ¿Isa? ¿Dónde estái?"); E.say(5.8, 8.0, "Isabella: «Aquí no hay ningún tren, Paz.»")
E.cue(3.95, "radio_static", -24, None, 1.25)

# 3. De cerca: el vagón que Paz no debía nombrar.
CA = (1.42, 1.60, -3.12); LC = [light((1.2, 2.1, -3.2), FRI, .25, 2.2, solo=True), light((1.05, 1.72, -3.0), (1., .87, .72), .78, 2.2, solo=True), light((1.6, 1.5, -2.0), CAL, .5, 2.0, solo=True), brillo(.12)]   # la cara la llena una luz tibia de frente; el teléfono solo tiñe
t = E.time(8.1, 13.3); gz = keys(t, [(0, v(1.35, 1.55, -3.4)), (2.4, v(1.35, 1.55, -3.4)), (2.9, v(1.05, 1.52, -3.0)), (5.2, v(1.15, 1.5, -3.1))]); e = oido(t, 222, gz, start=9.); c, U, N = to_ear(e, "L", fuera=.012)
E.shot(CA, (2.12, 1.52, -2.62), 38, {"cerca": (e, her_face(t, [(2.75, .9, "¿Qué vagón?")], (.7, 2.3, 4.4), fear=.12, doubt=.15 + .8 * ease(t, 1.7, 2.3) - .35 * ease(t, 4.3, 5.0)))}, {"Telefono": pose_of(c, U, N), **manilla(t, 0)}, ["Placa"], .55, LC, to_fov=36, screens=OI, tiene={"Telefono": ("cerca", "L")}, pegado=[("cerca", "L")], toca={("cerca", "L"): oreja(e)})
E.say(8.8, 10.6, "Paz: ¿Viste un vagón cerrado?"); E.say(10.75, 12.0, "Isabella: «¿Qué vagón?»"); E.d["lines"][-1]["until"] = 12.15; E.say(12.2, 13.6, "Paz: Nada. Olvídalo.")

# 4. Un poco más cerca, quieta: alguien está respirando.
t = E.time(13.7 - .1, 18.5); turn = ease(t, 3.5, 4.4); gz = mix(many(v(1.30, 1.55, -3.3), len(t)), many(v(1.75, 1.55, -3.9), len(t)), turn); f4 = ease(t, 3.25, 3.65); tq = np.minimum(t, 3.45) + .02 * np.maximum(t - 3.45, 0)   # al oírlo deja de respirar: el cuerpo se detiene
e = act(ELLA, tq, [("f_idle_nervous_01", 16., .8 * 1., None, True)], AT, 222); look(e, ELLA, gz, None, .9, jitter=.004); e.t = t; c, U, N = to_ear(e, "L", fuera=.012)
E.shot((1.50, 1.60, -3.06), (2.10, 1.53, -2.63), 34, {"cerca": (e, her_face(t, [(1.75, .55, "Nadie.")], (.9,), firm=.65 * ease(t, .9, 1.4) * (1 - f4), fear=f4, gasp=.16 * f4))}, {"Telefono": pose_of(c, U, N), **manilla(t, 0)}, ["Placa"], .5, LC, to_fov=30.5, screens=OI, tiene={"Telefono": ("cerca", "L")}, pegado=[("cerca", "L")], toca={("cerca", "L"): oreja(e)})
E.say(13.75, 15.2, "Paz: ¿Quién está contigo?"); E.say(15.3, 16.7, "Isabella: «Nadie.»"); E.say(16.8, 18.45, "Paz: Isa. Alguien está respirando.")
E.cue(14.2, "breath_low", -5, [4.2, 1.5, -.6], .82); E.cue(16.75, "breath_low", 1, [4.2, 1.5, -.6], .80)

# 5. Se tapa la boca y mira la puerta de reojo. La respiración sigue: no es la de ella.
t = E.time(18.5, 21.4); e = act(ELLA, t, [("f_idle_breathe_01", .5, .25, None, True)], AT, 215); e.look(ELLA.neck, ELLA.head, [], np.array([1.42, 1.6, -3.4]), .6, 0, max_head=1.1); h = e.P[:, ELLA.head]; f = e.forward(ELLA.head); l = unit(np.cross(np.broadcast_to(UP, f.shape), f)); w = ease(t, .55, 1.25)
e.look(ELLA.neck, ELLA.head, [], h + f + l * (.42 * w)[:, None] + UP * .03, 1., 0, max_head=.55); e.look(ELLA.neck, ELLA.head, ELLA.eyes, h + f * .8 + l * (1.25 * ease(t, .4, .75))[:, None] + UP * .07 + saccades(t, .012, 4), 0, 1, max_eye=.5)
c, U, N = to_ear(e, "L", fuera=.012); cover_mouth(e, ease(t, -.25, .55), "R", .008)
E.shot((1.45, 1.60, -3.10), (2.12, 1.50, -2.62), 34, {"cerca": (e, her_face(t, [], (1.9,), fear=1., cry=.3 * ease(t, .5, 2)))}, {"Telefono": pose_of(c, U, N), **manilla(t, 0), **pies(t)}, PUERTA, .4, LC, to_fov=31, screens=OI, tiene={"Telefono": ("cerca", "L")}, pegado=[("cerca", "L")], toca={("cerca", "L"): oreja(e), ("cerca", "R"): labios(e)})
E.cue(18.6, "breath_low", 4, [4.1, 1.5, -.6], .78)

# 6. La manilla baja sola.
t = E.time(21.4, 23.5); g = 38 * ease(t, .35, 1.65) - 3 * np.exp(-((t - 1.75) / .12) ** 2)
E.shot((3.22, 1.17, -.78), (3.90, 1.005, -.33), 30, None, {**manilla(t, g), **pies(t)}, PUERTA, .22, [light((3.45, 1.30, -.05), CAL, .55, 1.2, esp=.8), light((3.5, .75, -.6), (1., .72, .40), .35, 1.2)], to_fov=27.5, shake=.6)
E.cue(21.55, "handle_creak", -4, [3.8, 1.0, -.3]); E.cue(21.5, "breath_low", -11, [4.1, 1.5, -.6], .76)

# 7. Hay alguien parado al otro lado. Cambia el peso de un pie a otro; la llamada se corta.
t = E.time(23.5, 25.2); g = 38 * (1 - ease(t, .7, 1.25))
E.shot((1.80, .74, -1.06), (3.95, .50, -.58), 45, None, {**manilla(t, g), **pies(t, .028 * ease(t, .5, .95), .012 * ease(t, .7, 1.1))}, PUERTA, .20, [light((3.50, .12, -.6), (1., .72, .40), .35, 1.1), light((3.55, 1.25, -.15), CAL, .40, .8, esp=.8)], to_cam=(1.98, .70, -1.03), shake=.6)
E.cue(24.05, "step_wood", -12, [4.1, .1, -.5], .8); E.cue(24.45, "phone_cut", -14)

# 8. En primera persona: Paz borró un mensaje y los pies siguen ahí.
t = E.time(25.2, 27.0); e = act(ELLA, t, [("f_idle_nervous_01", 6., .5, None, True)], (1.95, -2.35), 62); vis = v(-.80, .62, -.60); c, U, N = in_hand(e, v(2.40, 1.36, -2.10) + sway(t, .004, 13, .4), vis + sway(t, .014, 18, .3)); X = np.cross(U, N)[0]; o = c[0] + N[0] * .31
E.shot(o, o - N[0] + X * .20 - U[0] * .02, 46, {"primera": (e, None)}, {"Telefono": pose_of(c, U, N), **manilla(t, 0), **pies(t, .028, .012)}, PUERTA, .35, [VEN, brillo(.14)], shake=.6, screens=[[0, "Telefono", "borrado.png"]], tiene={"Telefono": ("primera", "R")})
E.cue(25.25, "phone_buzz", -13)
E.write()
