"""Bórrese (vagón). El sargento Rojas pregunta por Fuentes, le advierte de la lista de Salinas y se muere a mitad de la palabra. La cabeza vuelve a subir en
la misma toma. Uso: python3 tools/cinematics/escenas/borrese.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
from PIL import Image, ImageDraw, ImageFilter

ISA = "res://assets/characters/isabella/isabella.glb"; A = ROJAS; RO = (-5.00, 1.15); YR = -92; IS = (-5.72, -.42); YI = 24
E = Reel("borrese", 24.0, {"rojas": dict(model="res://assets/characters/milicia/rojas.glb"), "muerto": dict(model="res://assets/characters/milicia/rojas.glb", skins=dict(rojas_head="rojas_muerto.jpg")), "isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True)}, {},
         sala="res://levels/tracks/wagon_interior.tscn", hide=["Enemies/Rojas"], brazos=True, banderas=["talked:fuentes", "cinematic:cafe"])
# la cara de después: sin sangre bajo la piel, venas que salen de la mordida y los ojos lechosos
im = Image.open(REPO + "/assets/characters/milicia/rojas_rojas_head.jpg").convert("RGB"); a = np.asarray(im).astype(float); g_ = a.mean(-1, keepdims=True); piel = (a * .38 + g_ * .62) * np.array([.96, 1.06, 1.04]) * 1.02; sangre = (a[..., 0] > a[..., 1] * 2.2)[..., None]; b_ = np.where(sangre, a * .55, piel)
ven = Image.new("L", im.size, 0); d_ = ImageDraw.Draw(ven); r_ = np.random.RandomState(12)
for (x0, y0, an, n) in [(410, 600, -1.9 + k * .32, 26) for k in range(8)] + [(ex + r_.randint(-30, 30), 300 + r_.randint(-6, 14), r_.uniform(.3, 2.8), 9) for ex in (440, 585) for _ in range(9)]:
    x, y = float(x0), float(y0)
    for i in range(n): an += r_.normal(0, .38); x1, y1 = x + 11 * np.cos(an), y + 11 * np.sin(an); d_.line((x, y, x1, y1), fill=int(190 * (1 - i / n) + 40), width=3 if i < n / 2 else 2); x, y = x1, y1
V_ = (np.asarray(ven.filter(ImageFilter.GaussianBlur(1.6))) / 255.)[..., None] * .62; b_ = b_ * (1 - V_) + np.array([44., 34., 52.]) * V_
yy, xx = np.mgrid[:im.size[1], :im.size[0]]; cr_ = np.clip((np.hypot((xx - 512) * .9, yy - 390) - 235) / 90., 0, 1)[..., None] * (yy < 700)[..., None]; b_ = b_ * (1 - .72 * cr_) + a * .72 * cr_   # el cráneo casi no cambia: es lo único que se ve en el empalme
oj = np.exp(-((np.hypot(xx - 269, yy - 953) / 21.) ** 6))[..., None]; b_ = b_ * (1 - .82 * oj) + np.array([176., 178., 160.]) * .82 * oj; Image.fromarray(np.clip(b_, 0, 255).astype("u1")).save(E.out + "/rojas_muerto.jpg", quality=93)
fR, lR = dir_(YR); fI, lI = dir_(YI); CR = v(RO[0], 1.28, RO[1]) + fR * .06; CI = v(IS[0], 1.58, IS[1]); LAM = (1., .90, .72); AZU = (.55, .66, 1.); R0 = .75
MAUSER = v(-5.75, 1.78, 1.05); PISO = v(-5.7, .35, .75)


def rojas(t, gaze, lines=(), eyes=None, start=1., cae=None, sube=None, seed=5, w=.85, lids=.35, **cara):
    """sentado contra el respaldo, la izquierda apretada en el costado. `cae`: se le va la cabeza y se le suelta la mano; `sube`: algo la vuelve a levantar."""
    F = len(t); z = np.zeros(F); cae = z if cae is None else cae; sube = z if sube is None else sube; muerto = np.clip(cae, 0, 1)
    p = act(A, t, [("m_sit_chair_breathe_01", start, .55, None, True)], RO, YR); hondo = .020 * np.sin(t * 2 * np.pi * .55) * (1 - muerto); p.turn(A.spine, qaxis_v(np.broadcast_to(lR, (F, 3)).astype(float), np.radians(-4.) + hondo + np.radians(15.) * cae - np.radians(8.) * sube)); p.turn(A.spine, qaxis_v(np.broadcast_to(fR, (F, 3)).astype(float), np.radians(5.) + np.radians(4.) * cae))
    look(p, A, gaze, eyes, w * (1 - cae * (1 - sube)), max_head=1.0, seed=seed, jitter=.02); ladea = cae * (1 - .55 * sube)
    p.turn(A.neck, qaxis_v(np.broadcast_to(lR, (F, 3)).astype(float), np.radians(34.) * cae * (1 - sube))); p.turn(A.head, qaxis_v(np.broadcast_to(lR, (F, 3)).astype(float), np.radians(22.) * cae * (1 - sube))); p.turn(A.head, qaxis_v(np.broadcast_to(fR, (F, 3)).astype(float), np.radians(17.) * ladea))
    # la izquierda aprieta la herida del costado; cuando muere se desliza y cuelga al lado de la pierna
    her = p.P[:, 0] * .45 + p.P[:, A.spine] * .55 + fR * .125 + lR * .085; k = p.P[:, A.leg["L"][0]] * .45 + p.P[:, A.leg["L"][1]] * .55 + UP * .10 + lR * .02; g = mix(her, k, muerto)
    hand(p, A, "L", g + lR * .03, lR + v(0, -.6, 0) - fR * .3); palm(p, A, "L", unit(mix(many(-lR * .85 + UP * .10 + fR * .25, F), many(fR * .85 - lR * .35 - UP * .2, F), muerto)), unit(mix(many(-fR - UP * .1, F), many(-UP - fR * .1, F), muerto))); curl(p, A, "L", 24 + 6 * muerto, 10, spread=.6)
    k = p.P[:, A.leg["R"][0]] * .38 + p.P[:, A.leg["R"][1]] * .62; hand(p, A, "R", k + UP * .105 - fR * .06, -lR * .8 + v(0, -.7, 0) - fR * .4); palm(p, A, "R", unit(fR * .9 + lR * .35 - UP * .2), unit(v(0, -1, 0) - fR * .15)); curl(p, A, "R", 26, 12)
    cara.setdefault("pain", .30); cara.setdefault("worry", .25); q = 1 - muerto
    face(p, t, lines, seed=seed, pain=cara["pain"] * q, worry=cara["worry"] * q, brow=cara.get("brow", 0.) * q, jaw=np.maximum(cara.get("jaw", .10) * q, .55 * cae * (1 - .25 * sube)), lids=lids * q + .92 * cae * (1 - 1.25 * sube), blinks=cara.get("blinks", ())); return p, None
def isa(t, gaze, start=2., yaw=YI, eyes=None, w=.9, **k): return look(act(ELLA, t, [("f_idle_nervous_01", start, .7, None, True)], IS, yaw), ELLA, gaze, eyes, w, **k)
LV = light((-5.0, 2.15, .15), LAM, .9, 3.4)


# 1. El sargento, solo en su asiento. No se mueve hasta que ella está encima.
t = E.time(0, 4.6); F = len(t); a_ = ease(t, .5, 1.2); g = mix(many(PISO, F), many(CI, F), a_); p = rojas(t, g, [(1.35, 1.05, "¿Viene de Paine?"), (2.65, 1.5, "¿Llegó el cabro Fuentes?")], lids=.75 - .45 * a_, start=2.)
e = isa(t, CR, start=3.); step(e, ELLA, (fI * .30)[[0, 2]], .1, "R")
E.shot((-6.88, 1.50, .52), (-5.30, 1.08, .55), 48, {"rojas": p, "isabella": (e, her_face(t, [], (1.1,), fear=.25, doubt=.2))}, None, (), R0, [LV, light((-5.9, 1.6, .2), LAM, .45, 2.4, solo=True)], to_cam=(-6.76, 1.48, .54), to_fov=45)
E.say(1.25, 4.5, "Rojas: ¿Viene de Paine? ¿Llegó el cabro Fuentes?")

# 2. Ella le entrega el recado (o lo que sabe).
t = E.time(4.6, 7.9); F = len(t); e = isa(t, CR, start=8.)
E.shot((-5.18, 1.44, .62), (-5.66, 1.46, -.30), 40, {"cerca": (e, her_face(t, [(.35, 2.2, "Llegó, sargento. Me pidió decirle que cumplió.")], (.2, 2.8), cry=.35, firm=.1))}, None, (), R0, [LV, light((-5.0, 1.7, .5), LAM, .55, 2.4, solo=True)], to_fov=36)
E.say(4.85, 7.8, "Isabella: «Había un miliciano en la bodega, sargento.»", ("talked:fuentes", "Isabella: «Llegó, sargento. Me pidió decirle que cumplió.»"))

# 3. Se le afloja la cara. Con eso le basta.
t = E.time(7.9, 11.7); F = len(t); b = ease(t, 1.7, 2.1); mi = mix(many(CI, F), many(MAUSER, F), .52 * b * (1 - ease(t, 3.0, 3.4))); p = rojas(t, mix(many(CI, F), many(MAUSER, F), .34 * b), [(.45, .9, "Buen cabro ese."), (2.05, 1.5, "Mi Mauser está arriba. Lléveselo.")], eyes=mi, start=8., seed=9, pain=.12, brow=.25 * ease(t, .2, .8), worry=.45, lids=.40)
E.shot((-5.92, 1.30, .52), (-5.02, 1.24, 1.12), 34, {"rojas": p}, None, (), R0, [LV, light((-5.9, 1.35, .35), LAM, .55, 2.2, solo=True)], to_fov=32)
E.say(8.2, 9.75, "Rojas: Buen cabro ese."); E.say(9.85, 11.65, "Rojas: Mi Mauser está arriba. Lléveselo.")

# 4. Se acuerda de algo y se apura. No alcanza. En la misma toma, la cabeza vuelve a subir.
MU, CORTE = 5.55, 7.5   # segundos de la toma en que muere y en que, con la cara tapada, la piel cambia
def toma(t):
    F = len(t); cae = np.clip((t - MU) / .62, 0, 1) ** 2; cae = cae * (1 - .06 * np.exp(-((t - MU - .75) / .10) ** 2)); sube = ease(t, 7.95, 9.45); apuro = ease(t, 2.0, 2.5) * (1 - cae)
    q = rojas(t, many(CI, F), [(.45, 1.1, "¿Salinas la anotó?"), (2.65, 1.75, "Bórrese de esa lista, señorita."), (4.85, .62, "Bórre")], start=14., seed=15, cae=cae, sube=sube, pain=.25 + .25 * apuro, worry=.5, brow=.3 * ease(t, .2, .5), lids=.30 - .25 * apuro, jaw=.05, blinks=(1.8, 3.4))[0]
    q.turn(A.spine, qaxis_v(np.broadcast_to(lR, (F, 3)).astype(float), np.radians(7.) * apuro * (1 - cae))); q.t = t - t[0]; return q, None
k_ = lambda x: x / 10.5; c0, c1, a0, a1 = v(-6.02, 1.32, .42), v(-5.80, 1.26, .58), v(-5.03, 1.22, 1.12), v(-5.06, 1.245, 1.10); cm, am = c0 + (c1 - c0) * k_(CORTE), a0 + (a1 - a0) * k_(CORTE); fm = 36 - 5 * k_(CORTE); LR = light((-5.9, 1.35, .35), LAM, .50, 2.2, solo=True)
t = E.time(11.7, 11.7 + CORTE); E.shot(c0, a0, 36, {"rojas": toma(t)}, None, (), R0, [{**LV, "curva": [[0, .9], [CORTE - .30, .9], [CORTE - .22, .2], [CORTE - .15, .7], [CORTE - .04, .0], [CORTE + 1, .0]]}, {**LR, "curva": [[0, .5], [CORTE - .15, .5], [CORTE - .04, .05], [CORTE + 1, .05]]}], to_cam=cm, to_aim=am, to_fov=fm, linear=True)
t = E.time(11.7 + CORTE, 22.2); E.shot(cm, am, fm, {"muerto": toma(t + CORTE)}, None, (), R0, [{**LV, "curva": [[0, .0], [.10, .0], [.18, .75], [.30, .2], [.42, .85], [.8, .28], [.9, .70], [3, .70]]}, {**LR, "curva": [[0, .05], [.10, .05], [.25, .5], [3, .5]]}], to_cam=c1, to_aim=a1, to_fov=31, linear=True)
E.say(12.0, 13.5, "Rojas: ¿Salinas la anotó?"); E.say(14.2, 16.4, "Rojas: Bórrese de esa lista, señorita."); E.say(16.5, 17.95, "Rojas: Bórre…")

# 5. Ella ya sabe lo que es eso.
t = E.time(22.2, 24.0); F = len(t); e = isa(t, CR, start=14.); step(e, ELLA, (-fI * .26)[[0, 2]], .25, "L"); p = rojas(t, CI, start=20., cae=np.ones(F), sube=np.ones(F), seed=30)
E.shot((-4.40, 1.62, .10), (-5.70, 1.36, -.12), 42, {"cerca": (e, her_face(t, [], (), fear=1., gasp=.45))}, None, (), R0, [LV, light((-4.9, 1.8, .2), LAM, .6, 2.6, solo=True)], to_fov=39, sale=("rojas",))
# Sonido: la respiración de él llena el coche; cuando muere, se corta y queda el zumbido de las luces.
ER = [-5.0, 1.2, 1.1]; EI = [-5.7, 1.4, -.4]
E.cue(0, "hush", E.d["length"] + 1.5)
for a, db in ((.2, -6), (3.9, -8), (7.0, -11), (9.5, -8), (13.6, -5)): E.cue(a, "breath_man", db, ER)
E.cue(.35, "step_wood", -13, [-5.7, 0, -.5]); E.cue(.75, "step_wood", -14, [-5.6, 0, -.3], .95); E.cue(17.95, "cloth_move", -8, ER); E.cue(18.35, "impact_wood", -20, ER, 1.4); E.cue(20.3, "groan_short", -4, ER, .82); E.cue(20.35, "jolt", .20); E.cue(22.35, "breath_low", -7, EI); E.cue(22.55, "step_wood", -9, EI); E.cue(22.95, "step_wood", -9, EI, .95)
# Música: «Heartbreaking», la misma parte que en «Cumplí» (Fuentes y Rojas). Se apaga con él; silencio, y el golpe cuando levanta la cabeza.
E.music("leo", 6, 45., [0, -60], [2.5, 0], [16.5, 0], [18.2, -60])
E.music("tension", 2, 38.15, [18.9, -60], [20.3, 1], [22, -2], [23, -60])
E.write()
