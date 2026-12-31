"""No mires (pasarela). Le escriben «No mires». Baja el teléfono: el corredor está vacío. Entonces suena un paso, y viene de atrás, del otro lado de la puerta por la que entró. Ella apaga
la pantalla y no se da vuelta. Skull no se ve: es él, que ya viene, y por esa misma puerta entra después en el juego. Uso: python3 tools/cinematics/escenas/no_mires.py"""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from reel import *
import telefono as tl

ISA = "res://assets/characters/isabella/isabella.glb"; PY = 2.6; IS = (-6.35, .10); YI = 84; PTA = -9.5   # la puerta del galpón, a su espalda
E = Reel("no_mires", 18.2, {"isabella": dict(model=ISA), "cerca": dict(model=ISA, close_up=True), "primera": dict(model=ISA, without=["Cara"], hands=["isabella", "primera"])}, {"Telefono": dict(telefono="mira.png")},
         sala="res://levels/tracks/pasarela_convoy.tscn", hide=["Interactables/WalkwayNote", "Lights/TubeWest", "Lights/TubeMid", "Lights/TubeEast"], brazos=True, fin=[IS[0], PY + .05, IS[1], YI])
tl.mensajes("00:54", 3, "1 raya", "en línea", [("h", "00:54"), ("<", "Isa"), ("<", "No mires")]).save(E.out + "/mira.png"); Image = tl.Image; Image.new("RGB", (64, 128), (2, 2, 3)).save(E.out + "/apagado.png")
fI, lI = dir_(YI); CI = v(IS[0], PY + 1.58, IS[1]); CS = v(5.6, PY + 1.75, 0); LUN = (.50, .64, 1.); FUE = (1., .46, .18); LAM = (1., .84, .6); OSC = .05


def isa(t, gaze, start=2., yaw=YI, eyes=None, w=.9, clip="f_idle_nervous_01", **k):
    p = act(ELLA, t, [(clip, start, .7, None, True)], IS, yaw); p.root = p.root + UP * PY; p.fk(); return look(p, ELLA, gaze, eyes, w, **k)
def pantalla(e, r=1.7): return dict(en="Telefono", p=[0, 0, .10], c=[.80, .88, 1.], e=e, r=r, esp=.05)
def tel(e, c, face_, **k): return in_hand(e, c, face_, **k)
VEN = [light((-7.0, PY + 2.0, -1.2), LUN, .55, 3.4), light((-2.4, PY + 2.0, -1.2), LUN, .5, 3.2)]   # la luna por los ventanales
C0 = CI + fI * .37 - UP * .18 - lI * .06

# 1. El corredor a oscuras. Vibra el teléfono y la pantalla le prende la cara.
t = E.time(0, 3.4); F = len(t); s_ = ease(t, .75, 1.75); lej = v(2., PY + 1.4, .2); g = ease(t, 1.1, 1.7); e = isa(t, mix(many(lej, F), C0, g), eyes=mix(many(lej, F), C0, ease(t, .95, 1.25)), start=3., max_head=.8)
c = mix(many(CI + fI * .16 - UP * .72 - lI * .20, F), many(C0, F), s_) + sway(t, .003, 3, .5); c, U, N = tel(e, c, mix(many(unit(-fI * .5 + UP * .9), F), many(unit(-fI + UP * .28), F), s_))
E.shot((-5.02, PY + 1.46, -.98), (-6.24, PY + 1.42, .06), 42, {"cerca": (e, her_face(t, [], (.6, 2.6), fear=.2, doubt=.35 * g))}, {"Telefono": pose_of(c, U, N)}, (), OSC, VEN + [{**pantalla(.42), "curva": [[0, 0], [.45, 0], [.55, .42], [9, .42]]}], to_cam=(-5.22, PY + 1.48, -.86), to_fov=37, tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "apagado.png"], [.5, "Telefono", "mira.png"]], luna=.2)

# 2. En primera persona. Baja el teléfono y mira el corredor: no hay nadie.
t = E.time(3.4, 6.6); F = len(t); vis = unit(-fI * .92 + UP * .30); e = isa(t, C0, start=6.); b = ease(t, 1.9, 2.7); c, U, N = tel(e, many(CI + fI * .54 - UP * .15 + lI * .02, F) + sway(t, .003, 4, .35) - UP * (.045 * b)[:, None], many(vis, F) + sway(t, .010, 8, .3)); o = c[0] + N[0] * .35
E.shot(o, o - N[0] * .35 + U[0] * .036, 19, {"primera": (e, None)}, {"Telefono": pose_of(c, U, N)}, (), OSC, VEN + [pantalla(.05)], to_aim=o + unit(CS - UP * .8 - o), to_fov=34, shake=.5, tiene={"Telefono": ("primera", "R")}, screens=[[0, "Telefono", "mira.png"]], luna=.2)

# 3. Un paso, y no viene de adelante. Los ojos se le van hacia atrás; la cabeza parte, y no termina de darse vuelta.
AD = CI + fI * 2.2; AT = CI + lI * 1.3 + fI * .5
t = E.time(6.6, 9.2); F = len(t); g = ease(t, .35, .8); h = ease(t, 1.35, 1.75) * (1 - ease(t, 2.1, 2.5)); e = isa(t, mix(mix(C0 * np.ones((F, 3)), many(AD, F), g), many(AT, F), .38 * h), eyes=mix(mix(many(C0, F), many(CS, F), ease(t, .2, .4)), many(AT, F), ease(t, 1.12, 1.24)), start=9., max_head=.8); c, U, N = tel(e, many(C0 - UP * .03, F) + sway(t, .003, 5, .5), unit(-fI + UP * .28))
E.shot((-5.30, PY + 1.55, .40), (-6.30, PY + 1.55, .10), 34, {"cerca": (e, her_face(t, [], (.25,), fear=.25 + .7 * ease(t, 1.05, 1.4), gasp=.4 * ease(t, 1.1, 1.5)))}, {"Telefono": pose_of(c, U, N)}, (), OSC, VEN + [pantalla(.46)], to_fov=31, tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "mira.png"]], luna=.2)

# 4. Aprieta el botón: que no se vea luz por debajo de la puerta. Negro.
t = E.time(9.2, 11.0); F = len(t); a_ = ease(t, .35, .85); e = isa(t, AD, eyes=mix(many(AT, F), many(AD, F), ease(t, .1, .25)), start=12., max_head=.8); pe = CI + fI * .165 - UP * .40 + lI * .02; c, U, N = tel(e, mix(many(C0 - UP * .03, F), many(pe, F), a_), mix(many(unit(-fI + UP * .28), F), many(unit(-fI * .95 + UP * .22), F), a_))
AP = .95
E.shot((-5.30, PY + 1.50, .40), (-6.30, PY + 1.46, .10), 38, {"cerca": (e, her_face(t, [], (), fear=1., gasp=.6 * (1 - a_), firm=.3 * a_))}, {"Telefono": pose_of(c, U, N)}, (), OSC, [{**VEN[0], "curva": [[0, .55], [AP - .02, .55], [AP + .03, .16], [9, .16]]}, {**pantalla(.46), "curva": [[0, .46], [AP - .02, .46], [AP + .02, 0], [9, 0]]}], tiene={"Telefono": ("cerca", "R")}, screens=[[0, "Telefono", "mira.png"], [AP, "Telefono", "apagado.png"]], luna=.2, toca={("cerca", "R"): pe})

# 5. A oscuras. Otro paso, más cerca, y un golpe en la hoja. Por debajo de la puerta, detrás de ella, se cuela la brasa. Ella no mira: con el golpe se encoge y aprieta los ojos.
t = E.time(11.0, 15.8); F = len(t); e = isa(t, AD, eyes=mix(many(AD, F), many(AT, F), (ease(t, .55, .67) * (1 - ease(t, 2.0, 2.15)) + ease(t, 3.72, 3.8))), start=16., max_head=.7, clip="f_idle_breathe_01")
su = ease(t, 3.68, 3.80) * (1 - ease(t, 3.95, 4.7)); e = lean(e, ELLA, 3 * su); c, U, N = tel(e, pe, unit(-fI * .95 + UP * .22), side="L")   # sin la mano en la boca: de cerca los dedos se veían larguísimos
BR = [[0, 0], [.5, 0], [.62, .10], [1.3, .14], [1.42, .55], [2.2, .75], [3.0, .9], [3.65, .7], [3.75, 1.3], [4.3, .9], [9, .9]]
E.shot((-5.42, PY + 1.52, .52), (-6.32, PY + 1.52, .10), 38, {"cerca": (e, her_face(t, [], (2.6,), fear=1., shut=.9 * ease(t, 3.68, 3.76) * (1 - ease(t, 3.86, 4.05)), gasp=.8 * ease(t, 3.80, 3.95) * (1 - ease(t, 4.3, 4.75))))}, {"Telefono": pose_of(c, U, N)}, (), OSC, [{**VEN[0], "e": .14}] + [light((PTA + .42, PY + .12, .12), FUE, 0, 2.7, esp=0, curva=[[a, b * 2.1] for a, b in BR])], to_fov=34, tiene={"Telefono": ("cerca", "L")}, screens=[[0, "Telefono", "apagado.png"]], luna=.2)

# 6. Vuelve la luz. Adelante, Leo ya corre hacia la salida.
t = E.time(15.8, 18.2); F = len(t); e = isa(t, v(3., PY + 1.5, 0), start=20.); LV = [[0, 0], [.35, 0], [.42, .9], [.55, .1], [.75, .1], [.82, .85], [9, .9]]
E.shot((-7.75, PY + 1.72, -.62), (-3.0, PY + 1.25, .10), 48, {"isabella": (e, None)}, None, (), OSC, [light((-4.4, 5.1, -1.), LAM, .9, 6.5, curva=LV), light((4.4, 5.1, 1.), LAM, .9, 6.5, curva=LV)], to_fov=45, luna=.2, leo=[[-1.7, PY, -.35], -156.6, "", [2.6, 3.1, -1.2696]])

# Sonido: todo lo de él viene de atrás, del otro lado de la puerta. Son los mismos pasos con que después llega en el juego (stalker_door.gd).
EB = [PTA - 1.2, PY + .2, 0]; EP = [PTA, PY + 1.6, 0]; EI = [-6.3, PY + 1.4, .1]
E.cue(0, "hush", E.d["length"] + 2); E.cue(.45, "phone_buzz", -10); E.cue(.45, "vibrate", 200); E.cue(2.4, "phone_buzz", -14)
E.cue(7.6, "heavy_step", -9, [PTA - 4, PY + .2, 0], .74); E.cue(7.62, "vibrate", 25); E.cue(7.85, "breath_low", -8, EI); E.cue(10.15, "click", -6, EI)
E.cue(11.5, "heavy_step", -5, [PTA - 2.4, PY + .2, 0], .72); E.cue(11.52, "jolt", .10); E.cue(12.3, "heavy_step", 1, EB, .72); E.cue(12.32, "jolt", .28); E.cue(12.7, "gate_chain", -10, EP, .92); E.cue(13.2, "creature_breath", 0, EP, .60)
E.cue(14.65, "impact_metal", -7, EP, .6); E.cue(14.67, "jolt", .22); E.cue(14.67, "vibrate", 60); E.cue(16.15, "click", -14, [-4.4, 5.1, -1.]); E.cue(16.6, "click", -14, [4.4, 5.1, 1.]); E.cue(16.8, "breath_low", -7, EI)
# Música: mientras la pantalla alumbra. Al apagarla se corta: a oscuras solo se lo oye a él. Con la luz queda un resto.
E.music("tension", 4, 20., [0, -60], [2, 3], [6.5, 3], [7.5, 0], [9.2, 3], [10.15, -60])
E.music("title", 1, 40., [16.0, -60], [17.2, -2], [18.2, -2])
E.write()
