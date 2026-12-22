"""Actuación de «La lista» y «El tope» (teniente Salinas e Isabella en el galpón). Coordenadas de la sala.
Uso: python3 tools/cinematics/galpon_salinas_anim.py <carpeta de salida>; después, bake_clips.gd."""
import sys
from cast import *

OUT = sys.argv[1]
BEAM_TOP = 0.80      # tablón del tope: x 2,12 a 2,38
HIM = (2.75, 1.25)   # de pie entre el tope y el vagón, mirando a -X
HER = (0.86, 1.36)
UP = np.array([0, 1.0, 0])


def arr(t, v): return np.broadcast_to(np.asarray(v, float), (len(t), 3)).copy()
def tip(p, side="R", finger="1"): i = p.b.i("Bip01 %s Finger%s2" % (side, finger)); return p.P[:, i] + qr(p.G[:, i], np.broadcast_to([0.022, 0, 0], (len(p.t), 3)))
def pinch(p, side="R"): return (tip(p, side, "0") + tip(p, side, "1")) / 2


def hand_to(p, side, goal, w, point=None):
    """lleva la mano a que `point` (la pinza de los dedos, o la muñeca) quede en `goal`."""
    a = TENIENTE.arm[side]; off = 0 if point is None else point(p, side) - p.P[:, a[2]]
    p.reach(a[0], a[1], a[2], goal - off, None, w)


GRIP = [" R Finger"]


def la_lista():
    t = np.arange(0, 36, 1 / FPS); her_eyes = np.array([HER[0] + 0.05, 1.60, HER[1]]); paper = np.array([2.25, BEAM_TOP, 1.28])
    stand = ease(t, 12.9, 14.6) * (1 - ease(t, 17.0, 18.2)) * 0.62
    p = act(TENIENTE, t, [("m_documents_idle", 1.6, 0.55, None, True), ("m_gestic_talk_sad_01", 2.0 - 12.5, 1.0, stand, False),
                          ("m_documents_note", 6.0, 0.0, np.maximum(1 - ease(t, 12.6, 13.4), ease(t, 18.0, 18.6)), False, GRIP)], HIM, -90)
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
                    1.345 - 0.12 * line + 0.004 * np.sin(t * 27)], -1)
    held = np.array([2.27, BEAM_TOP + 0.045, 1.20]); grab = np.array([2.19, BEAM_TOP + 0.02, 1.20]); torn = np.array([2.36, BEAM_TOP + 0.27, 1.06]); show = np.array([2.27, BEAM_TOP + 0.30, 1.14]); offer = np.array([1.93, 1.16, 1.20])
    goal = keys(t, [(0, held), (17.9, held), (18.5, grab), (19.0, grab), (19.55, grab + [0.05, 0.05, -0.02]), (20.05, torn), (20.7, show), (21.9, offer), (36, offer)])
    goal = goal * (1 - writing)[:, None] + pen * writing[:, None]; goal[:, 1] += 0.004 * noise(t, 0.6, 9) * ease(t, 21.5, 22)
    w_r = np.clip(1 - stand / 0.62 * ease(t, 13.0, 14.0), 0, 1)
    hand_to(p, "R", goal, w_r, pinch)
    face(p, t, [(0.7, 2.6, "Doscientos once. Me falta uno."), (4.7, 2.0, "Rojas habló con usted. Se le nota."), (10.3, 3.0, "Al que viene de Paine no lo sacan. Lo cuentan."),
                (14.6, 2.6, "Yo los llevaba caminando. Creí que era lo mejor."), (21.3, 1.5, "Usted no pasó por aquí.")], blinks=(1.9, 4.05, 6.6, 9.4, 12.4, 14.15, 17.5, 20.25, 23.4, 26.0, 28.8, 31.5, 34.2),
         worry=0.9 * ease(t, 13.4, 14.6) + 0.1, brow=0.25 * ease(t, 4.2, 4.6) * (1 - ease(t, 6.5, 8)), lids=0.38 * (1 - eyes_up) - 0.16 * eyes_up, seed=4)
    p.save(OUT + "/salinas_lista.bin")
    # La hoja: parte sobre la libreta y se va con los dedos. El lápiz sigue la punta de la mano.
    fingers = pinch(p); free = ease(t, 18.9, 19.5); drop = keys(t, [(0, 0.0), (18.9, 0.0), (19.5, 0.25), (20.1, 1.15), (20.9, 0.9), (21.9, 0.42), (36, 0.42)])
    away = np.stack([-np.cos(drop), -np.sin(drop), np.zeros(len(t))], -1); side = np.stack([0.10 * np.sin(t * 1.3) * free, 0.05 * free, np.ones(len(t))], -1)
    q = frame(away, np.cross(side, away)); edge = paper + [0.085, 0.012, -0.02]   # el borde que toma está a su lado
    pos = edge * (1 - free)[:, None] + (fingers - away * 0.012) * free[:, None]
    pen_up = np.stack([np.full(len(t), 0.45), np.full(len(t), 0.80), np.full(len(t), -0.38)], -1); pq = frame(pen_up, np.broadcast_to([0, 0, 1.0], pen_up.shape))
    laid = ease(t, 17.4, 17.9); pen_pos = (fingers - pen_up * 0.035) * (1 - laid)[:, None] + np.array([2.20, BEAM_TOP + 0.02, 1.02]) * laid[:, None]
    flat = frame(np.broadcast_to([0.3, 0, 0.95], pen_up.shape), np.broadcast_to([0, 1.0, 0], pen_up.shape)); pq = qmix(pq, flat, laid)
    save_nodes(OUT + "/objetos_lista.bin", {"Sheet": (pos, q), "Pencil": (pen_pos, pq)})

    e = act(ELLA, t, [("f_gestic_listen_nervous_01", 2.0, 0.8, None, True)], HER, 90)
    his = np.array([2.32, 1.56, 1.25]); look = np.clip(ease(t, 7.25, 7.85) - ease(t, 9.1, 9.7) + ease(t, 18.4, 19.0) - ease(t, 20.8, 21.4), 0, 1)
    aim = his * (1 - look)[:, None] + paper * look[:, None]
    e.look(ELLA.neck, ELLA.head, ELLA.eyes, aim, 0.95, 1.0, max_head=1.1)
    e.save(OUT + "/isabella_lista.bin")


def el_tope():
    t = np.arange(0, 24.5, 1 / FPS); her_eyes = np.array([HER[0] + 0.05, 1.60, HER[1]]); hit = 6.9; A = TENIENTE
    after = (t >= hit).astype(float); slump = ease(t, 20.0, 22.4)
    x = np.where(t < hit, HIM[0], 2.62); at = np.stack([x, np.full(len(t), HIM[1])], -1)
    p = act(A, t, [("m_documents_idle", 19.6, 0.5, None, False), ("m_documents_note", 6.0, 0.0, np.where(t < 22.0, 1.0, 1 - ease(t, 22.0, 22.4)), False, GRIP)], at[:1] * 0 + HIM, -90)
    shift = np.stack([x - HIM[0], np.zeros(len(t)), np.zeros(len(t))], -1); p.root = p.root + shift; p.fk()
    # Antes: indica hacia arriba con los ojos y se vuelve al sentir el golpe. Después: se afirma en el tablón y la busca a ella.
    loft = np.array([0.6, 3.1, -1.2]); hands = np.array([2.2, BEAM_TOP, 1.2]); floor = np.array([2.05, 0.45, 1.2])
    k = lambda pts: keys(t, pts)
    target = k([(0, her_eyes), (0.5, her_eyes), (1.0, loft), (1.7, loft), (2.2, her_eyes), (6.8, her_eyes), (6.9, hands), (9.4, hands), (10.2, her_eyes), (12.4, her_eyes), (13.0, hands), (13.8, hands), (14.2, her_eyes), (24.5, her_eyes)])
    p.turn(p.b.i("Bip01 Spine1"), qaxis((0, 0, 1.0), 0.15 * after + 0.42 * slump + after * (1 - slump) * 0.022 * np.sin(t * 2 * np.pi * 0.42)))
    p.turn(p.b.i("Bip01 Spine1"), qaxis((1.0, 0, 0), 0.10 * after + 0.10 * slump))
    p.look(A.neck, A.head, [], target, 0.92 * (1 - slump), 0.0, max_head=1.15); p.look(A.neck, A.head, A.eyes, np.where((t > 20.4)[:, None], floor, target), 0.0, 1 - 0.5 * slump)
    p.turn(A.neck, qaxis((0, 0, 1.0), 0.30 * slump)); p.turn(A.head, qaxis((0, 0, 1.0), 0.42 * ease(t, 20.3, 22.6) + np.radians(1.5) * noise(t, 0.5, 5) * (1 - slump)))
    p.turn(A.head, qaxis((1.0, 0, 0), 0.10 * after + 0.16 * slump))
    offer = np.array([1.93, 1.16, 1.20]); pinned = np.array([2.17, BEAM_TOP + 0.035, 1.03]); left = np.array([2.27, BEAM_TOP + 0.075, 1.50])
    hand_to(p, "L", left + np.stack([0 * t, 0.002 * noise(t, 0.4, 2), 0 * t], -1), 1.0)
    goal = np.where((t < hit)[:, None], offer, pinned + np.stack([0.0 * t, 0.004 * np.maximum(noise(t, 1.6, 8), 0) * (1 - slump), 0 * t], -1))
    limp = ease(t, 22.0, 22.9)   # la mano se afloja y queda colgando por el borde del tablón
    p.turn(A.arm["R"][2], qaxis((0, 0, 1.0), 0.95 * limp)); goal = goal * (1 - limp)[:, None] + np.array([2.07, BEAM_TOP - 0.03, 1.02]) * limp[:, None]
    hand_to(p, "R", goal, 1.0, pinch)
    face(p, t, [(0.35, 2.3, "Váyase por arriba. Y no baje en"), (10.4, 1.7, "No me pasó nada, ¿cierto?"), (17.6, 1.8, "Entonces ayúdeme a salir.")],
         blinks=(0.9, 2.1, 9.7, 10.15, 13.1, 14.0, 16.6, 19.6), worry=0.25 + 0.75 * after, brow=0.5 * ease(t, 3.3, 3.6) * (1 - after),
         jaw=np.maximum(0.13 * after * (1 - slump) * (0.6 + 0.4 * np.sin(t * 2 * np.pi * 0.42)), 0.42 * ease(t, 19.7, 21.0)), lids=0.12 * after + 0.42 * ease(t, 20.0, 22.0), seed=7)
    p.save(OUT + "/salinas_tope.bin")
    fingers = pinch(p); drop = np.where(t < hit, 0.42, 1.25); fall = np.clip((t - 22.15) / 0.95, 0, 1); one = np.ones(len(t))
    ang = drop + 0.05 * np.sin(t * 1.7) + fall * 0.6 * np.sin(fall * 7); ang = np.where(fall >= 1, 0.02, ang)
    away = np.stack([-np.cos(ang), -np.sin(ang), 0 * one], -1); side = np.stack([0.08 * one, 0.35 * np.sin(fall * 6) * (fall < 1), one], -1)
    pos = fingers - away * 0.012; stop = np.array([1.80, 0.035, 1.02]); start = pos[np.searchsorted(t, 22.15)]
    pos = np.where((fall > 0)[:, None], start + (stop - start) * np.stack([fall, fall ** 1.25, fall], -1) + np.stack([0 * one, 0 * one, 0.10 * np.sin(fall * np.pi * 2)], -1), pos)
    lay = frame(np.array([[2.2, 0.3, 0.9]]) * one[:, None], np.broadcast_to([0, 1.0, 0], away.shape)); laid = ease(t, 6.7, 6.72)[:, None] * 0 + np.array([2.20, BEAM_TOP + 0.02, 1.02])
    save_nodes(OUT + "/objetos_tope.bin", {"Sheet": (pos, frame(away, np.cross(side, away))), "Pencil": (laid, frame(np.broadcast_to([0.3, 0, 0.95], away.shape), np.broadcast_to([0, 1.0, 0], away.shape)))})

    e = act(ELLA, t, [("f_gestic_listen_nervous_01", 14.0, 0.8, None, True), ("f_gestic_talk_femalestressed_01", 3.0 - 5.0, 1.0, 0.7 * ease(t, 5.0, 5.7) * (1 - ease(t, 8.0, 9.5)), False)], HER, 90)
    his = np.array([2.30, 1.52, 1.25]); wag = np.array([4.4, 1.6, 0.9]); low = np.array([2.40, 0.72, 1.25]); lofty = np.array([0.6 + 2.5, 2.9, -1.2])
    aim = keys(t, [(0, his), (1.2, his), (1.8, lofty), (2.5, his), (3.3, his), (3.8, wag), (6.6, wag), (7.0, low), (9, his), (14.15, his), (14.6, low), (15.75, low), (16.25, his), (24.5, his)])
    e.turn(ELLA.spine, qaxis((0, 0, 1.0), 0.16 * ease(t, 5.0, 5.5) * (1 - ease(t, 7.5, 9.0)) + 0.05))
    e.look(ELLA.neck, ELLA.head, ELLA.eyes, aim, 0.95, 1.0, max_head=1.1)
    e.save(OUT + "/isabella_tope.bin")


la_lista(); el_tope()
