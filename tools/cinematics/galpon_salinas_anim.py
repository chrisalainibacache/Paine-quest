"""Actuación de «La lista» y «El tope» (teniente Salinas e Isabella en el galpón). Coordenadas de la sala.
Uso: python3 tools/cinematics/galpon_salinas_anim.py <carpeta de salida>; después, bake_clips.gd."""
import sys
from cast import *
import articulaciones as art

OUT = sys.argv[1]
BEAM_TOP = 0.80      # tablón del tope: x 2,12 a 2,38
HIM = (2.75, 1.25)   # de pie entre el tope y el vagón, mirando a -X
HER = (0.86, 1.36)
TRACK = 0.075         # los durmientes sobresalen del suelo: él está parado encima, con las botas a la vista
UP = np.array([0, 1.0, 0])


def arr(t, v): return np.broadcast_to(np.asarray(v, float), (len(t), 3)).copy()
def tip(p, side="R", finger="1"): i = p.b.i("Bip01 %s Finger%s2" % (side, finger)); return p.P[:, i] + qr(p.G[:, i], np.broadcast_to([0.022, 0, 0], (len(p.t), 3)))
def pinch(p, side="R"): return (tip(p, side, "0") + tip(p, side, "1")) / 2


def hand_to(p, side, goal, w, point=None):
    """lleva la mano a que `point` (la pinza de los dedos, o la muñeca) quede en `goal`."""
    a = TENIENTE.arm[side]; off = 0 if point is None else point(p, side) - p.P[:, a[2]]
    p.reach(a[0], a[1], a[2], goal - off, None, w)


def pose_hand(p, who, side, fingers, normal, w, g=14, thumb_g=None, point=None):
    """orienta la mano y la cierra `g` grados sin mover el punto que toca (`point`: la pinza; si no, la muñeca)."""
    was = None if point is None else point(p, side).copy(); palm(p, who, side, fingers, normal, w); curl(p, who, side, g, thumb_g, w)
    if was is not None:
        for _ in range(2): a = who.arm[side]; p.reach(a[0], a[1], a[2], p.P[:, a[2]] + was - point(p, side), None, 1.0)


def show_sheet(p, w):
    """ofrece la hoja entre el pulgar y el índice, con la muñeca derecha."""
    A = TENIENTE; was = pinch(p).copy(); palm(p, A, "R", (-1.0, -0.22, 0.10), (0.05, -0.45, 0.88), w)
    for f, g in (("Index", (34, 42, 18)), ("Middle", (42, 52, 26)), ("Ring", (50, 60, 32)), ("Little", (56, 64, 34))): finger(p, A, "R", f, g, SPREAD[f] * 0.3, w)
    thumb(p, A, "R", (14, -8, 26, 14, 14), w)
    for _ in range(3): hand_to(p, "R", p.P[:, A.arm["R"][2]] + was - pinch(p), 1.0)


def sheet_pose(t, swing, flip, wobble):
    """giro de la hoja que cuelga de su borde de arriba. swing: 0 acostada en la libreta, 1,57 colgando, 2,6 tendida hacia Isabella;
    flip: 0 escrita hacia él, 1 dada vuelta para que la lea ella. Ejes de la hoja: X el renglón, Y la cara escrita, Z hacia abajo."""
    away = np.stack([np.cos(swing), -np.sin(swing), 0 * t], -1); face_ = np.stack([np.sin(swing), np.cos(swing), 0 * t], -1); face_ = qr(qaxis_v(away, np.pi * flip + wobble), face_)
    return frame(np.cross(face_, away), face_), away


GRIP = [" R Finger"]


def saccades(t, amp, seed):
    """La mirada nunca se queda clavada: saltos chicos y secos, en metros, alrededor de lo que mira."""
    r = np.random.RandomState(seed); times = np.cumsum(0.45 + r.rand(80) * 0.95); spots = r.normal(0, 1, (81, 3)) * [0.2, 0.6, 1.0] * amp; k = np.searchsorted(times, t); out = spots[k]
    return np.stack([np.convolve(np.pad(out[:, i], 1, "edge"), [0.25, 0.5, 0.25], "valid") for i in range(3)], -1)


def brazos(p, who, puntos=None):
    """los dos brazos dentro de lo que puede una persona, sin que las manos suelten lo que tocan."""
    for side in "LR": art.natural_arm(p, who, side, punto=(puntos or {}).get(side, p.P[:, bone(who, side, "Middle", "Proximal")].copy()))


def la_lista():
    t = np.arange(0, 36, 1 / FPS); her_eyes = np.array([HER[0] + 0.05, 1.60, HER[1]]); paper = np.array([2.25, BEAM_TOP, 1.28])
    stand = ease(t, 12.9, 14.6) * (1 - ease(t, 17.0, 18.2)) * 0.62
    p = act(TENIENTE, t, [("m_documents_idle", 1.6, 0.55, None, True), ("m_gestic_talk_sad_01", 2.0 - 12.5, 1.0, stand, False),
                          ("m_documents_note", 6.0, 0.0, np.maximum(1 - ease(t, 12.6, 13.4), ease(t, 18.0, 18.6)), False, GRIP)], HIM, -90); p.root[:, 1] += TRACK; p.fk()
    # Mira la libreta; los ojos suben antes que la cabeza; después va y vuelve entre ella y el papel.
    up = np.clip(ease(t, 4.55, 5.35) - ease(t, 14.4, 15.3) * 0.75 + ease(t, 16.6, 17.4) * 0.75 - ease(t, 18.0, 18.6) + ease(t, 20.4, 21.2), 0, 1)
    eyes_up = np.clip(ease(t, 4.12, 4.30) - ease(t, 14.2, 14.5) + ease(t, 16.3, 16.5) - ease(t, 17.9, 18.1) + ease(t, 20.2, 20.4), 0, 1)
    gaze = paper * (1 - eyes_up)[:, None] + her_eyes * eyes_up[:, None]; head = paper * (1 - up)[:, None] + her_eyes * up[:, None]
    A = TENIENTE; lean = ease(t, 9.6, 11.0) * (1 - ease(t, 13.0, 14.4)) + ease(t, 20.6, 21.8) * 0.6
    p.turn(p.b.i("Bip01 Spine1"), qaxis((0, 0, 1.0), 0.10 * lean + 0.012 * noise(t, 0.25, 3)))
    p.look(A.neck, A.head, [], head, 0.55 + 0.45 * up, 0.0, max_head=1.2); p.look(A.neck, A.head, A.eyes, gaze, 0.0, 1.0)
    p.turn(A.head, qaxis((0, 0, 1.0), np.radians(1.6) * noise(t, 0.45, 5) * up)); p.turn(A.head, qaxis((0, 1.0, 0), np.radians(2.2) * noise(t, 0.35, 6)))
    # Mano izquierda firme sobre la libreta; la derecha escribe, gesticula, arranca la hoja y la ofrece.
    hand_to(p, "L", np.array([2.335, BEAM_TOP + 0.075, 1.45]) + np.stack([0 * t, 0.002 * noise(t, 0.4, 2), 0 * t], -1), 1 - 0.9 * ease(t, 13.0, 14.6) * (1 - ease(t, 16.8, 18.0)))
    row = np.mod(t * 0.42, 1.0); back = smooth((row - 0.80) / 0.20); line = np.clip(row / 0.80, 0, 1) * (1 - back); writing = 1 - ease(t, 3.9, 4.5)
    pen = np.stack([2.235 + 0.012 * (np.floor(t * 0.42) + back) + 0.004 * np.sin(t * 31) * (1 - back), BEAM_TOP + 0.022 + 0.004 * np.maximum(np.sin(t * 24), 0) + 0.025 * np.sin(np.pi * back),
                    1.326 - 0.092 * line + 0.004 * np.sin(t * 27)], -1)
    held = np.array([2.27, BEAM_TOP + 0.045, 1.20]); grab = np.array([2.19, BEAM_TOP + 0.02, 1.20]); torn = np.array([2.36, BEAM_TOP + 0.27, 1.06]); show = np.array([2.27, BEAM_TOP + 0.30, 1.14]); offer = np.array([1.93, 1.16, 1.20])
    grab = np.array([2.178, BEAM_TOP + 0.02, 1.262])   # el borde de arriba de la hoja
    goal = keys(t, [(0, held), (17.9, held), (18.5, grab), (19.0, grab), (19.55, grab + [0.05, 0.05, -0.02]), (20.05, torn), (20.75, show), (21.9, offer), (36, offer)])
    goal = goal * (1 - writing)[:, None] + pen * writing[:, None]; goal[:, 1] += 0.004 * noise(t, 0.6, 9) * ease(t, 21.5, 22)
    w_r = np.clip(1 - stand / 0.62 * ease(t, 13.0, 14.0), 0, 1)
    hand_to(p, "R", goal, w_r, pinch); show_sheet(p, ease(t, 20.0, 20.9))
    face(p, t, [(0.7, 2.6, "Doscientos once. Me falta uno."), (4.7, 2.0, "Rojas habló con usted. Se le nota."), (10.3, 3.0, "Al que viene de Paine no lo sacan. Lo cuentan."),
                (14.6, 2.6, "Yo los llevaba caminando. Creí que era lo mejor."), (21.3, 1.5, "Usted no pasó por aquí.")], blinks=(1.9, 4.05, 6.6, 9.4, 12.4, 14.15, 17.5, 20.25, 23.4, 26.0, 28.8, 31.5, 34.2),
         worry=0.9 * ease(t, 13.4, 14.6) + 0.1, brow=0.25 * ease(t, 4.2, 4.6) * (1 - ease(t, 6.5, 8)), lids=0.38 * (1 - eyes_up) - 0.16 * eyes_up, seed=4)
    brazos(p, A, {"R": pinch(p)}); p.save(OUT + "/salinas_lista.bin")
    # La hoja: parte sobre la libreta y se va con los dedos. El lápiz sigue la punta de la mano.
    fingers = pinch(p); free = ease(t, 18.9, 19.45); q, away = sheet_pose(t, keys(t, [(0, 0.0), (18.95, 0.0), (19.5, 1.0), (20.0, 1.66), (20.8, 1.62), (21.9, 2.55), (36, 2.55)]), ease(t, 19.35, 20.05), 0.10 * np.sin(t * 1.3) * free)
    edge = paper + [-0.076, 0.012, 0.0]   # la toma de arriba, donde está el espiral
    pos = edge * (1 - free)[:, None] + (fingers - away * 0.012) * free[:, None]
    pen_up = np.stack([np.full(len(t), 0.45), np.full(len(t), 0.80), np.full(len(t), -0.38)], -1); pq = frame(pen_up, np.broadcast_to([0, 0, 1.0], pen_up.shape))
    laid = ease(t, 17.4, 17.9); pen_pos = (fingers - pen_up * 0.035) * (1 - laid)[:, None] + np.array([2.20, BEAM_TOP + 0.02, 1.02]) * laid[:, None]
    flat = frame(np.broadcast_to([0.3, 0, 0.95], pen_up.shape), np.broadcast_to([0, 1.0, 0], pen_up.shape)); pq = qmix(pq, flat, laid)
    save_nodes(OUT + "/objetos_lista.bin", {"Sheet": (pos, q), "Pencil": (pen_pos, pq)})

    e = act(ELLA, t, [("f_gestic_listen_nervous_01", 2.0, 0.8, None, True)], HER, 90)
    rest = 1 - ease(t, 20.6, 21.4); on_leg(e, ELLA, "R"); on_strap(e, ELLA, "L", rest)   # cansada: el peso en una pierna y una mano en la correa
    his = np.array([2.32, 1.56, 1.25]); look = np.clip(ease(t, 7.25, 7.85) - ease(t, 9.1, 9.7) + ease(t, 18.4, 19.0) - ease(t, 20.8, 21.4), 0, 1)
    aim = his * (1 - look)[:, None] + paper * look[:, None]
    e.look(ELLA.neck, ELLA.head, [], his * (1 - 0.30 * look)[:, None] + paper * 0.30 * look[:, None], 0.95, 0.0, max_head=1.1); e.look(ELLA.neck, ELLA.head, ELLA.eyes, aim + saccades(t, 0.035, 12), 0.0, 1.0)   # baja la vista, no la cabeza
    brazos(e, ELLA); e.save(OUT + "/isabella_lista.bin", her_face_salinas(t, [(7.8, 1.6, "¿Para qué anotó mi nombre?")], (1.1, 3.4, 5.6, 7.35, 9.45, 11.0, 13.6, 16.4, 19.9, 22.7, 25.6, 29.0, 32.3), fear=0.12 + 0.30 * ease(t, 7.2, 7.8) + 0.10 * ease(t, 10.5, 13.0), cry=0.35 * ease(t, 14.5, 17.0)))


HIT, ROLL, BACK, FALL = 7.2, 3.4, 22.7, 23.0   # los mismos segundos de levels/kit/live/salinas_tope.gd


def breath(t, rate, amp): return amp * np.sin(t * 2 * np.pi * rate)


def el_tope():
    t = np.arange(0, 27.0, 1 / FPS); A = TENIENTE; after = ease(t, HIT, HIT + 0.10); fall = ease(t, FALL, FALL + 0.95) ** 1.5; jerk = np.exp(-np.maximum(t - HIT, 0) * 5) * (t >= HIT)
    her_eyes = np.array([HER[0] + 0.15, 1.58, HER[1]]); up = np.array([0.6, 3.1, -1.2]); wagon = np.array([3.0, 1.55, -0.9]); hands = np.array([2.15, BEAM_TOP, 1.2]); floor = np.array([1.6, 0.1, 1.3])
    p = act(A, t, [("m_documents_idle", 19.6, 0.5, None, False), ("m_documents_note", 6.0, 0.0, np.where(t < FALL, 1.0, 1 - ease(t, FALL, FALL + 0.4)), False, GRIP)], HIM, -90)
    # El golpe lo lleva contra el tablón y lo parte: el torso queda parado sobre la madera, 16 cm más abajo. Al soltarlo el vagón, cae hacia ella.
    p.root = p.root + np.stack([-0.27 * after - 0.02 * fall, -0.165 * after + 0.11 * fall + TRACK * (1 - after), 0 * t], -1); p.fk()
    p.turn(0, qaxis((0, 0, 1.0), 1.42 * fall)); p.turn(0, qaxis((1.0, 0, 0), 0.10 * fall))
    over = ease(t, 4.3, 5.0) * (1 - ease(t, HIT - 0.05, HIT + 0.15)); s1 = p.b.i("Bip01 Spine1")
    p.turn(s1, qaxis((0, 1.0, 0), -0.75 * over)); p.turn(s1, qaxis((0, 0, 1.0), (0.10 * after + 0.75 * jerk + after * breath(t, 0.45, 0.025)) * (1 - fall) + 0.12 * fall)); p.turn(s1, qaxis((1.0, 0, 0), 0.10 * after * (1 - fall)))
    target = keys(t, [(0, her_eyes), (0.5, her_eyes), (1.0, up), (1.7, up), (2.3, her_eyes), (4.1, her_eyes), (4.7, wagon), (HIT, wagon), (HIT + 0.2, hands), (10.6, hands), (11.5, her_eyes), (14.0, her_eyes), (14.6, hands), (19.0, her_eyes), (27, her_eyes)])
    p.look(A.neck, A.head, [], target, 0.92 * (1 - fall), 0.0, max_head=1.2); p.look(A.neck, A.head, A.eyes, np.where((t > FALL)[:, None], floor, target), 0.0, 1 - 0.7 * fall)
    p.turn(A.head, qaxis((0, 0, 1.0), 0.55 * jerk + 0.30 * fall + np.radians(1.5) * noise(t, 0.5, 5) * (1 - fall))); p.turn(A.head, qaxis((1.0, 0, 0), 0.12 * after))
    beamL = np.array([2.20, BEAM_TOP + 0.05, 1.56]); beamR = np.array([2.17, BEAM_TOP + 0.05, 0.96]); offer = np.array([1.93, 1.16, 1.20]); ask = np.array([1.74, 1.08, 1.30]); air = np.array([2.05, 1.32, 1.62])
    drop = ease(t, FALL + 0.15, FALL + 1.0); shake = np.stack([0 * t, 0.005 * noise(t, 2.2, 3) * after, 0.004 * noise(t, 2.6, 4) * after], -1)
    gl = keys(t, [(0, np.array([2.27, BEAM_TOP + 0.075, 1.50])), (4.4, np.array([2.27, BEAM_TOP + 0.075, 1.50])), (5.4, air), (HIT, air), (HIT + 0.18, beamL), (27, beamL)]); hand_to(p, "L", gl + shake, 1 - drop)
    gr = keys(t, [(0, offer), (4.6, offer), (HIT, offer + [0.05, 0.08, -0.1]), (HIT + 0.18, beamR), (19.2, beamR), (20.2, ask), (27, ask)]); hand_to(p, "R", gr + shake, 1 - drop)
    for side, z in (("L", 1.50), ("R", 1.02)): hand_to(p, side, np.array([1.86, 0.40, z]) + np.stack([0.03 * np.sin((t - FALL) * 5) * np.exp(-np.maximum(t - FALL - 0.6, 0) * 2.0), 0 * t, 0 * t], -1), drop)
    show_sheet(p, 1 - ease(t, HIT - 0.15, HIT + 0.1)); asks = ease(t, 19.2, 20.0)   # la hoja; las palmas en el tablón; la mano abierta que pide; las manos que cuelgan
    pose_hand(p, A, "R", (-0.86, -0.05, -0.50), (0, -1.0, 0), ease(t, HIT - 0.05, HIT + 0.18) * (1 - asks), 12, 8, pinch); pose_hand(p, A, "R", (-1.0, -0.05, 0.25), (0.1, 0.35, 0.90), asks * (1 - drop), 20, 8, pinch); curl(p, A, "R", 22, 10, drop)
    pain = after * (1 - fall)
    face(p, t, [(0.35, 2.3, "Váyase por arriba. Y no baje en"), (11.7, 1.9, "No me pasó nada, ¿cierto?"), (19.6, 1.9, "Entonces ayúdeme a salir.")],
         blinks=(0.9, 2.1, 10.9, 11.4, 13.6, 19.2, 21.8), worry=0.25 + 0.75 * np.maximum(after, over), brow=0.5 * over,
         jaw=np.maximum(np.maximum(0.9 * jerk + 0.75 * ease(t, HIT, HIT + 0.05) * (1 - ease(t, 8.6, 9.6)), 0.6 * over), 0.16 * pain * (0.6 + 0.4 * np.sin(t * 2 * np.pi * 0.45)) + 0.45 * fall), lids=-0.25 * ease(t, HIT, HIT + 0.05) * (1 - ease(t, 10, 11)) + 0.12 * pain * ease(t, 11, 12) + 0.45 * fall, seed=7)
    p.save(OUT + "/salinas_tope.bin"); np.save(OUT + "/mano_salinas.npy", pinch(p))

    # Las piernas: se quedan de pie un momento, sin nada encima, y después se doblan y caen a lo largo de la vía.
    g = act(A, t, [("m_documents_idle", 19.6, 0.5, None, False)], HIM, -90); g.root[:, 1] += TRACK; g.fk(); lie = ease(t, 15.0, 16.0) ** 1.4; sag = ease(t, 14.4, 15.3)
    soles = {s: (g.P[:, A.leg[s][2]].copy(), g.G[:, A.leg[s][2]].copy()) for s in "LR"}   # las botas no se mueven del suelo mientras siga de pie
    g.root = g.root + np.stack([-0.10 * after - 0.02 * lie, -0.10 * after - 0.20 * sag * (1 - lie) - 0.64 * lie, 0.02 * lie], -1); g.fk()
    for s, k, sp in (("L", 0.9, 0.10), ("R", 0.6, -0.16)):   # se vencen las rodillas
        th, ca, ft = A.leg[s]; g.turn(th, qaxis((0, 0, 1.0), -0.55 * k * sag * (1 - lie))); g.turn(ca, qaxis((0, 0, 1.0), (1.3 * k * sag) * (1 - lie))); g.turn(th, qaxis((1.0, 0, 0), sp * lie)); g.turn(ca, qaxis((0, 1.0, 0), 0.30 * k * lie))
    for s, out in (("L", 0.25), ("R", -0.25)):
        th, ca, ft = A.leg[s]; stand = 1 - ease(t, 15.05, 15.5); g.reach(th, ca, ft, soles[s][0], np.array([-1.0, 0.1, out]), stand); g.orient(ft, soles[s][1], stand)
    g.turn(0, qaxis((0, 0, 1.0), 1.46 * lie)); g.turn(A.leg["L"][0], qaxis((0, 0, 1.0), 0.10 * lie)); g.turn(A.leg["L"][1], qaxis((0, 0, 1.0), -0.12 * lie)); 
    for s in "LR":   # al caer, las botas resbalan sobre el suelo, no a través
        th, ca, ft = A.leg[s]; goal = g.P[:, ft].copy(); low = np.clip((soles[s][0][:, 1] - goal[:, 1]) / 0.02, 0, 1); goal[:, 1] = np.maximum(goal[:, 1], soles[s][0][:, 1]); g.reach(th, ca, ft, goal, np.array([-1.0, 0.6, 0.0]), low)
    g.save(OUT + "/piernas_tope.bin")

    fingers = pinch(p); go = np.clip((t - 6.4) / 1.3, 0, 1); one = np.ones(len(t)); start = fingers[np.searchsorted(t, 6.4)]
    ang = 2.55 + 0.9 * np.sin(go * 9) * (1 - go) * (go > 0); ang = np.where(go >= 1, np.pi - 0.02, ang); q_sheet, away = sheet_pose(t, ang, one, np.where((go > 0) & (go < 1), 0.45 * np.sin(go * 11), 0.06))
    pos = np.where((go > 0)[:, None], start + (np.array([1.62, 0.035, 0.80]) - start) * np.stack([go, go ** 1.2, go], -1) + np.stack([0 * one, 0 * one, 0.18 * np.sin(go * 7) * (1 - go)], -1), fingers - away * 0.012)
    save_nodes(OUT + "/objetos_tope.bin", {"Sheet": (pos, q_sheet), "Pencil": (np.broadcast_to([2.20, BEAM_TOP + 0.02, 1.02], away.shape), frame(np.broadcast_to([0.3, 0, 0.95], away.shape), np.broadcast_to([0, 1.0, 0], away.shape)))})

    # Isabella: ve el vagón antes que él, le grita y estira la mano; el golpe la echa atrás; se tapa la boca; no puede mirar; le miente; al final no aguanta.
    back = ease(t, HIT + 0.05, HIT + 0.55) * 0.42 - ease(t, 18.1, 19.4) * 0.92
    e = act(ELLA, t, [("f_gestic_listen_nervous_01", 14.0, 0.8, None, True), ("f_gestic_talk_femalestressed_01", 3.0 - 4.6, 1.0, 0.7 * ease(t, 4.4, 5.0) * (1 - ease(t, 6.8, 7.4)), False)], HER, 90)
    walk = np.clip((t - 18.1) / 1.3, 0, 1); bell = np.sin(np.pi * walk)   # vuelve en dos pasos: el cuerpo sube, baja y se mece (los pies no salen en el plano)
    e.root = e.root + np.stack([-back, 0.022 * np.cos(4 * np.pi * walk) * bell - 0.012 * bell, 0.022 * np.sin(2 * np.pi * walk) * bell], -1); e.fk(); B = ELLA; sp = B.spine; e.turn(sp, qaxis((1.0, 0, 0), 0.035 * np.sin(2 * np.pi * walk) * bell)); scared = ease(t, 4.2, 4.6); hold = ease(t, 18.2, 19.7) * (1 - ease(t, FALL, FALL + 0.4))
    flinch = ease(t, HIT + 0.02, HIT + 0.2); fast = scared * breath(t, 1.15, 0.022) * (1 - 0.4 * hold)
    e.turn(sp, qaxis((0, 0, 1.0), -(0.14 * scared * (1 - flinch) + 0.05 - 0.22 * flinch * (1 - ease(t, 8.6, 11)) + 0.26 * hold - 0.18 * ease(t, FALL, FALL + 0.5) + fast)))
    away_w = np.clip(ease(t, 9.9, 10.5) * (1 - ease(t, 10.9, 11.4)) + ease(t, 16.7, 17.2) * (1 - ease(t, 18.0, 18.8)) + ease(t, FALL + 0.9, FALL + 1.6), 0, 1)
    his = np.array([2.32, 1.42, 1.25]); wag = np.array([4.4, 1.6, 0.9]); low = np.array([2.45, 0.55, 1.25]); aside = np.array([1.05, 1.15, 3.2])
    aim = keys(t, [(0, his), (2.6, his), (3.4, np.array([5.4, 0.4, 0.75])), (4.0, np.array([5.4, 0.4, 0.75])), (4.35, wag), (5.6, wag), (5.9, his), (6.6, wag), (HIT, his), (8.6, his), (9.2, low), (9.9, low), (11.4, his), (14.2, his), (15.0, low), (16.7, low), (18.2, his), (FALL, his), (FALL + 0.6, np.array([2.0, 0.8, 1.25])), (27, np.array([2.0, 0.8, 1.25]))])
    aim = aim * (1 - away_w)[:, None] + aside * away_w[:, None]; e.look(B.neck, B.head, [], aim, 0.95, 0.0, max_head=1.15); e.look(B.neck, B.head, B.eyes, aim + saccades(t, 0.045, 31), 0.0, 1.0); e.turn(B.head, qaxis((0, 0, 1.0), -0.16 * away_w))
    reach = ease(t, 4.7, 5.2) * (1 - ease(t, HIT, HIT + 0.25)); up_, lo_, ha_ = B.arm["R"]; e.reach(up_, lo_, ha_, np.array([1.44, 1.34, 1.40]) + 0.0 * e.P[:, ha_], np.array([0.0, -1.0, 0.4]), reach)
    up_, lo_, ha_ = B.arm["L"]; e.reach(up_, lo_, ha_, pinch(p) + np.array([0.025, 0.125, -0.02]), np.array([0.0, -1.0, -0.3]), hold)
    e.orient(ha_, np.broadcast_to(qm(qaxis((0, 0, 1.0), -0.22), B.b.R[ha_]), (len(t), 4)), hold)   # la palma sobre los dedos de él
    curl(e, ELLA, "L", 34, 24, hold); curl(e, ELLA, "R", 10, 4, reach)   # se la toma de verdad; la otra, abierta al gritarle
    cover = np.clip(ease(t, 8.55, 9.15) * (1 - ease(t, 15.4, 16.2)) + ease(t, FALL + 0.15, FALL + 0.75), 0, 1); cover_mouth(e, cover, "R"); cover_mouth(e, ease(t, FALL + 0.35, FALL + 1.0), "L", 0.022)
    shut = np.clip(ease(t, HIT, HIT + 0.08) * (1 - ease(t, 7.75, 8.1)) + ease(t, 10.0, 10.3) * (1 - ease(t, 11.1, 11.4)) + ease(t, 16.75, 17.1) * (1 - ease(t, 18.0, 18.4)) * 0.95 + ease(t, FALL + 0.7, FALL + 1.1), 0, 1)
    fear = np.clip(scared * (1 - 0.35 * ease(t, 15.5, 16.5)), 0, 1); shout = ease(t, 4.75, 4.95) * (1 - ease(t, 5.7, 6.0)); gasp = np.clip(1.25 * shout * (0.75 + 0.25 * np.sin((t - 4.75) * 9.0)) + 0.75 * ease(t, 7.7, 8.0) + 0.5 * scared * (1 - shout) * (t < HIT), 0, 1) * (1 - ease(t, 15.6, 16.2))
    lines = [(16.9, 0.55, "No."), (17.65, 0.75, "Nada.")]
    e.save(OUT + "/isabella_tope.bin", her_face_salinas(t, lines, (1.4, 3.0, 4.28, 8.95, 12.6, 14.4, 16.6, 19.4, 21.2), fear=fear, shut=shut, cry=ease(t, 9.0, 10.5), gasp=gasp))


la_lista(); el_tope()
