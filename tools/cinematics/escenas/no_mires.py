"""No mires (pasarela). Le escriben «No mires». La pantalla le alumbra la cara, y al fondo del corredor algo muy alto gira hacia esa luz. Ella apaga.
Oscuridad: un paso, otro paso, y nada. Uso: python3 tools/cinematics/escenas/no_mires.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl

ISA = "res://assets/characters/isabella/isabella.glb"; PY = 2.6; IS = (-6.35, .10); YI = 84; SK = 5.6
E = Reel("no_mires", 23.0, {"isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True), "primera": dict(model=ISA, without=["Cara"], hands=["isabella", "primera"])}, {"Telefono": dict(telefono="mira.png")},
         sala="res://levels/tracks/pasarela_convoy.tscn", hide=["Interactables/WalkwayNote", "Lights/TubeWest", "Lights/TubeMid", "Lights/TubeEast"], brazos=True, bestia=dict(model="res://assets/characters/maquinista/maquinista.glb"), fin=[IS[0], PY + .05, IS[1], YI])
tl.mensajes("00:54", 3, "1 raya", "en línea", [("h", "00:54"), ("<", "Isa"), ("<", "No mires")]).save(E.out + "/mira.png"); Image = tl.Image; Image.new("RGB", (64, 128), (2, 2, 3)).save(E.out + "/apagado.png")
fI, lI = dir_(YI); CI = v(IS[0], PY + 1.58, IS[1]); CS = v(SK, PY + 2.02, 0); LUN = (.50, .64, 1.); FUE = (1., .46, .18); LAM = (1., .84, .6); OSC = .05


def isa(t, gaze, start=2., yaw=YI, eyes=None, w=.9, clip="f_idle_nervous_01", **k):
    p = act(ELLA, t, [(clip, start, .7, None, True)], IS, yaw); p.root = p.root + UP * PY; p.fk(); return look(p, ELLA, gaze, eyes, w, **k)
def skull(clip, ruta, desde=0., vel=1., giros=None, brasa=None, lazo=True): return dict(clip=clip, ruta=[list(map(float, r)) for r in ruta], desde=desde, vel=vel, lazo=lazo, giros=giros or {}, **(dict(brasa=brasa) if brasa else {}))
def pantalla(e, r=1.7): return dict(en="Telefono", p=[0, 0, .10], c=[.80, .88, 1.], e=e, r=r, esp=.05)
def tel(e, c, face_, **k): return in_hand(e, c, face_, **k)
VEN = [light((-7.0, PY + 2.0, -1.2), LUN, .55, 3.4), light((-2.4, PY + 2.0, -1.2), LUN, .5, 3.2)]   # la luna por los ventanales
C0 = CI + fI * .37 - UP * .18 - lI * .06

# 1. El corredor a oscuras. Vibra el teléfono y la pantalla le prende la cara.
t = E.time(0, 3.4); F = len(t); s_ = ease(t, .75, 1.75); lej = v(2., PY + 1.4, .2); g = ease(t, 1.1, 1.7); e = isa(t, mix(many(lej, F), C0, g), eyes=mix(many(lej, F), C0, ease(t, .95, 1.25)), start=3., max_head=.8)
c = mix(many(CI + fI * .16 - UP * .72 - lI * .20, F), many(C0, F), s_) + sway(t, .003, 3, .5); c, U, N = tel(e, c, mix(many(unit(-fI * .5 + UP * .9), F), many(unit(-fI + UP * .28), F), s_))
E.shot((-5.02, PY + 1.46, -.98), (-6.24, PY + 1.42, .06), 42, {"cerca": (e, her_face(t, [], (.6, 2.6), fear=.2, doubt=.35 * g))}, {"Telefono": pose_of(c, U, N)}, (), OSC, VEN + [{**pantalla(.42), "curva": [[0, 0], [.45, 0], [.55, .42], [9, .42]]}], to_cam=(-5.22, PY + 1.48, -.86), to_fov=37, tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "apagado.png"], [.5, "Telefono", "mira.png"]], luna=.2)

# 2. En primera persona. Detrás del teléfono, muy al fondo, hay una brasa.
t = E.time(3.4, 6.6); F = len(t); vis = unit(-fI * .92 + UP * .30); e = isa(t, C0, start=6.); b = ease(t, 1.9, 2.7); c, U, N = tel(e, many(CI + fI * .54 - UP * .15 + lI * .02, F) + sway(t, .003, 4, .35) - UP * (.045 * b)[:, None], many(vis, F) + sway(t, .010, 8, .3)); o = c[0] + N[0] * .35
E.shot(o, o - N[0] * .35 + U[0] * .036, 19, {"primera": (e, None)}, {"Telefono": pose_of(c, U, N)}, (), OSC, VEN + [pantalla(.05)], to_aim=o + unit(CS - UP * .8 - o), to_fov=34, shake=.5, tiene={"Telefono": ("primera", "R")}, screens=[[0, "Telefono", "mira.png"]], luna=.2,
       bestia=skull("quieto", [[0, SK, PY, 0, 90]], .4, brasa=[[0, .7]]))

# 3. Mira igual. Primero los ojos.
t = E.time(6.6, 8.6); F = len(t); g = ease(t, .75, 1.25); e = isa(t, mix(C0 * np.ones((F, 3)), many(CS, F), g), eyes=mix(many(C0, F), many(CS, F), ease(t, .45, .6)), start=9., max_head=.8); c, U, N = tel(e, many(C0 - UP * .03, F) + sway(t, .003, 5, .5), unit(-fI + UP * .28))
E.shot((-5.30, PY + 1.55, .40), (-6.30, PY + 1.55, .10), 34, {"cerca": (e, her_face(t, [], (.45,), fear=.95 * ease(t, .9, 1.5), gasp=.35 * ease(t, 1.1, 1.7)))}, {"Telefono": pose_of(c, U, N)}, (), OSC, VEN + [pantalla(.46)], to_fov=31, tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "mira.png"]], luna=.2)

# 4. De espaldas, al fondo. Oye el teléfono con la cabeza, se da vuelta paso a paso, cargando el peso en cada bota, y se queda mirando la luz.
t = E.time(8.6, 14.0); PASOS = [(.80, 1.32, "r", 40), (1.42, 1.98, "l", 5), (2.10, 2.66, "r", -50), (2.78, 3.34, "l", -90), (3.48, 3.84, "r", -90)]; V = vuelta((SK, PY, 0), 97, *PASOS); FV = PASOS[-1][1]
E.shot((-.10, PY + 1.42, .42), (5.6, PY + 1.16, .0), 38, None, None, (), OSC, [light((3.6, PY + 2.6, -1.1), LUN, 1.9, 4.6), light((4.0, PY + 1.3, .9), LUN, .8, 3.6), light((7.3, PY + 2.2, .3), FUE, 1.5, 3.2)], to_cam=(.20, PY + 1.42, .40), to_aim=(5.6, PY + 1.24, .0), to_fov=37, shake=.6, luna=.2,
       bestia={**skull("quieto", V["ruta"], .4, brasa=[[0, .8], [FV, 1.1], [4.15, 1.2], [4.6, 2.6], [5.6, 2.8]], giros={**V["giros"], "neck_01": [[0, 0, 0, 0], [.35, 0, 0, 0], [.95, 0, -20, 0], [2.4, 0, -14, 0], [3.5, 0, 0, 0]],
           "head": [[0, 6, 0, 0], [.30, 6, 0, 0], [.85, 3, -30, -4], [2.4, 4, -20, 0], [3.5, 2, 0, 0], [4.1, 8, 0, 0], [4.75, 10, 0, 11], [9, 10, 0, 11]]}), "pasos": V["pasos"]})

# 5. Ella aprieta el botón. Negro.
t = E.time(14.0, 15.8); F = len(t); a_ = ease(t, .35, .85); e = isa(t, CS, start=12., max_head=.8); pe = CI + fI * .165 - UP * .40 + lI * .02; c, U, N = tel(e, mix(many(C0 - UP * .03, F), many(pe, F), a_), mix(many(unit(-fI + UP * .28), F), many(unit(-fI * .95 + UP * .22), F), a_))
AP = .95
E.shot((-5.30, PY + 1.50, .40), (-6.30, PY + 1.46, .10), 38, {"cerca": (e, her_face(t, [], (), fear=1., gasp=.6 * (1 - a_), firm=.3 * a_))}, {"Telefono": pose_of(c, U, N)}, (), OSC, [{**VEN[0], "curva": [[0, .55], [AP - .02, .55], [AP + .03, .16], [9, .16]]}, {**pantalla(.46), "curva": [[0, .46], [AP - .02, .46], [AP + .02, 0], [9, 0]]}], tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "mira.png"], [AP, "Telefono", "apagado.png"]], luna=.2, toca={("cerca", "R"): pe})

# 6. A oscuras. Un paso. Otro. La brasa le sube por la cara, se detiene, y se va.
t = E.time(15.8, 20.6); F = len(t); e = isa(t, mix(many(CS, F), many(v(-3.4, PY + 1.9, .2), F), ease(t, .4, 1.6)), eyes=mix(many(CS, F), many(v(-4.2, PY + 2.1, .1), F), ease(t, .4, 1.4)), start=16., max_head=.7, clip="f_idle_breathe_01"); c, U, N = tel(e, pe, unit(-fI * .95 + UP * .22), side="L")   # sin la mano en la boca: de cerca los dedos se veían larguísimos (Christopher, 26-12)
E.shot((-5.42, PY + 1.52, .52), (-6.32, PY + 1.52, .10), 36, {"cerca": (e, her_face(t, [], (3.6,), fear=1., shut=.0))}, {"Telefono": pose_of(c, U, N)}, (), OSC, [{**VEN[0], "e": .14}, light((-4.7, PY + 1.35, -.15), FUE, 0, 2.6, curva=[[0, 0], [.55, .10], [1.0, .16], [1.75, .45], [2.1, .62], [2.9, .80], [3.35, .74], [3.9, .10], [4.2, 0], [9, 0]])], to_fov=31, tiene={"Telefono": ("cerca", "L")}, screens=[[0, "Telefono", "apagado.png"]], luna=.2)

# 7. Vuelve la luz. No hay nadie.
t = E.time(20.6, 23.0); F = len(t); e = isa(t, v(3., PY + 1.5, 0), start=20.); LV = [[0, 0], [.35, 0], [.42, .9], [.55, .1], [.75, .1], [.82, .85], [9, .9]]
E.shot((-7.75, PY + 1.72, -.62), (-3.0, PY + 1.25, .10), 48, {"isabella": (e, None)}, None, (), OSC, [light((-4.4, 5.1, -1.), LAM, .9, 6.5, curva=LV), light((4.4, 5.1, 1.), LAM, .9, 6.5, curva=LV)], to_fov=45, luna=.2, leo=[[-1.7, PY, -.35], -156.6, "", [2.6, 3.1, -1.2696]])

# Sonido: con la pantalla prendida, el corredor cruje; apagada, solo él.
ES = [SK, PY + 1.4, 0]; EI = [-6.3, PY + 1.4, .1]
E.cue(0, "hush", E.d["length"] + 2); E.cue(.45, "phone_buzz", -10); E.cue(.45, "vibrate", 200); E.cue(2.4, "phone_buzz", -14); E.cue(4.9, "creature_breath", -22, ES, .7); E.cue(7.3, "gate_chain", -18, ES, .92); E.cue(8.0, "breath_low", -8, EI)
E.cue(8.7, "creature_breath", -12, ES, .66); E.cue(12.8, "gate_chain", -12, ES, .92); E.cue(13.0, "creature_breath", -5, ES, .62); E.cue(13.0, "jolt", .15)
for (_, pisa, _, _), db, tono in zip(PASOS, (-9, -8, -8, -7, -13), (.75, .72, .76, .72, .8)): E.cue(8.6 + pisa, "heavy_step", db, ES, tono)   # cada bota suena cuando pisa
E.cue(14.95, "click", -6, EI); E.cue(16.35, "heavy_step", -5, [1., PY, 0], .75); E.cue(16.37, "jolt", .10); E.cue(17.55, "heavy_step", 1, [-3.4, PY, 0], .72); E.cue(17.57, "jolt", .28); E.cue(18.3, "creature_breath", -1, [-4.6, PY + 1.8, 0], .60)
E.cue(20.95, "click", -14, [-4.4, 5.1, -1.]); E.cue(21.4, "click", -14, [4.4, 5.1, 1.]); E.cue(21.6, "breath_low", -7, EI)
# Música: mientras la pantalla alumbra. Al apagarla se corta: a oscuras solo se lo oye a él. Con la luz queda un resto.
E.music("tension", 4, 20., [0, -60], [2, 3], [6.5, 3], [8.4, 0], [14, 3], [14.95, -60])
E.music("title", 1, 40., [20.8, -60], [22, -2], [23, -2])
E.write()
