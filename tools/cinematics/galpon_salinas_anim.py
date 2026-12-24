"""Actuación de «La lista» y «El tope» (teniente Salinas e Isabella en el galpón). Coordenadas de la sala.
Uso: python3 tools/cinematics/galpon_salinas_anim.py <carpeta de salida> [lista|tope]; después, bake_clips.gd."""
import sys
from cast import *
import articulaciones as art

OUT = sys.argv[1]
BEAM_TOP = 1.06      # viga del tope: x 2,12 a 2,38; el mismo alto del bastidor del vagón
HIM = (2.75, 1.25)   # de pie entre el tope y el vagón, mirando a -X
HER = (0.86, 1.36)
TRACK = 0.075         # los durmientes sobresalen del suelo: él está parado encima, con las botas a la vista
UP = np.array([0, 1.0, 0])


def arr(t, v): return np.broadcast_to(np.asarray(v, float), (len(t), 3)).copy()
def tip(p, side="R", finger="1"): i = p.b.i("Bip01 %s Finger%s2" % (side, finger)); return p.P[:, i] + qr(p.G[:, i], np.broadcast_to([0.022, 0, 0], (len(p.t), 3)))
def pinch(p, side="R"): return (tip(p, side, "0") + tip(p, side, "1")) / 2


def hand_to(p, side, goal, w, point=None, pole=None):
    """lleva la mano a que `point` (la pinza de los dedos, o la muñeca) quede en `goal`."""
    a = TENIENTE.arm[side]; off = 0 if point is None else point(p, side) - p.P[:, a[2]]
    p.reach(a[0], a[1], a[2], goal - off, pole, w)


def nivela(p, who, w):
    """la mirada gira por el camino más corto y a veces deja la cabeza ladeada: la endereza sobre su propio eje."""
    f = p.forward(who.head); u = p.forward(who.head, (0, 1.0, 0)); z = UP - f * (f @ UP)[:, None]; z /= np.linalg.norm(z, axis=-1, keepdims=True); p.turn(who.head, qaxis_v(f, np.arctan2((np.cross(u, z) * f).sum(-1), (u * z).sum(-1)) * w))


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
    endereza(p, TENIENTE, 0.9 * (1 - stand / 0.62))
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
    held = np.array([2.27, BEAM_TOP + 0.045, 1.20]); grab = np.array([2.19, BEAM_TOP + 0.02, 1.20]); torn = np.array([2.36, BEAM_TOP + 0.27, 1.06]); show = np.array([2.27, BEAM_TOP + 0.30, 1.14]); offer = np.array([1.93, BEAM_TOP + 0.24, 1.20])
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


D = 2.25   # los segundos de aquí van corridos: 0 aquí es el 2,25 de la escena
HIT, ROLL, FALL = 7.2, 2.62, 23.0   # más D, los mismos de levels/kit/live/salinas_tope.gd
LARGO = 30.6
WAIST = (2.33, 0.88)   # dónde queda parado el torso sobre la viga
LEVER = (10.90, 0.06, -0.55, 1.02)   # eje de la palanca (x, y, z) y alto del mango; ver Brake en galpon_salinas.py


def endereza(p, who, w=1.0):
    """la captura de él viene 32 grados echada adelante y ladeada: lo deja parado derecho (w: cuánto)."""
    for b, g, l in (("Bip01 Spine", -12, 5), ("Bip01 Spine1", -10, 4)): inclina(p, who, p.b.i(b), g * np.asarray(w)); f = qr(p.yawq, np.broadcast_to([0, 0, 1.0], (len(p.t), 3))); p.turn(p.b.i(b), qaxis_v(f, np.radians(np.broadcast_to(l * np.asarray(w, float), (len(p.t),)))))


def breath(t, rate, amp): return amp * np.sin(t * 2 * np.pi * rate)
def inclina(p, who, hueso, grados):
    """dobla el tronco hacia donde mira la persona (+) o hacia atrás (−)."""
    f = qr(p.yawq, np.broadcast_to([0, 0, 1.0], (len(p.t), 3))); p.turn(hueso, qaxis_v(np.cross(np.broadcast_to(UP, f.shape), f), np.radians(np.broadcast_to(grados, (len(p.t),)))))


def el_tope():
    t = np.arange(0, LARGO, 1 / FPS) - D; A = TENIENTE; one = np.ones(len(t)); V = lambda *x: np.array(x, float)
    after = np.clip((t - HIT + 0.17) / 0.17, 0, 1); jerk = np.exp(-np.maximum(t - HIT, 0) * 5) * (t >= HIT); fall = ease(t, FALL, FALL + 0.8)
    turn_, lunge = ease(t, 4.9, 5.7), ease(t, 6.05, 6.9)
    # Sus pies: se da vuelta a mirar, ve el vagón y sale de lado hacia ella. Le falta un paso.
    PASOS = [(HIM[0], HIM[1], -90), (4.95, 5.80, 2.74, 1.22, -158, 3, "R"), (6.02, 7.20, 2.66, WAIST[1], -116, 3, "R")]
    base = [("m_documents_idle", 19.6, 0.5, None, False)]
    p, c = andar(A, t, base + [("m_documents_note", 6.0, 0.0, np.where(t < 4.9, 1.0, 1 - ease(t, 4.9, 5.3)), False, GRIP)], PASOS); p.root[:, 1] += TRACK; p.fk(); endereza(p, A)
    her_eyes = keys(t, [(-D, V(1.0, 1.58, 1.36)), (7.3, V(1.0, 1.58, 1.36)), (8.4, V(0.55, 1.58, 1.46)), (18.1, V(0.55, 1.58, 1.46)), (19.5, V(1.45, 1.58, 1.20))]); s1 = p.b.i("Bip01 Spine1")
    # El golpe lo empuja contra la viga y lo parte a esa altura: el torso queda de pie encima. Al soltarse para dar la mano, cae hacia ella.
    y0 = p.root[:, 1].copy(); k = np.clip(t - FALL, 0, 1.3); fx = np.interp(k, [0, .30, .55, .78, .95, 1.3], [0, -.07, -.30, -.50, -.56, -.57]); fy = np.interp(k, [0, .30, .55, .74, .86, .98, 1.3], [0, .07, -.24, -.80, -.76, -.79, -.79]); th = np.interp(k, [0, .30, .55, .74, .95, 1.3], [0, .55, 1.32, 1.62, 1.49, 1.49]); fx, fy, th = (gauss(a, 1.6) for a in (fx, fy, th))
    p.root = p.root * (1 - after)[:, None] + np.stack([WAIST[0] + fx, y0 + fy, WAIST[1] + 0.10 * fall], -1) * after[:, None]; p.fk(); p.turn(0, qaxis((0, 1.0, 0), np.radians(-74 - c[:, 2]) * after))
    p.turn(0, qaxis((0, 0, 1.0), th))
    p.turn(s1, qaxis((0, 1.0, 0), -0.30 * turn_ * (1 - lunge))); inclina(p, A, s1, 6 * lunge * (1 - after))
    p.turn(s1, qaxis((0, 0, 1.0), (0.16 * after + 0.75 * jerk + after * breath(t, 0.45, 0.025)) * (1 - fall) - 0.42 * ease(t, FALL + .35, FALL + .8)))
    up = V(0.6, 3.1, -1.2); hands = V(2.12, BEAM_TOP, 0.90); floor = V(0.8, 0.1, 0.3)
    target = keys(t, [(-D, V(1.0, 1.58, 1.36)), (-1.75, V(1.0, 1.58, 1.36)), (-1.25, up), (-0.55, up), (0.05, V(1.0, 1.58, 1.36)), (4.6, V(1.0, 1.58, 1.36))])
    rum = np.radians(keys(t, [(-D, -86.), (4.75, -86.), (5.45, -222.), (6.05, -222.), (6.45, -80.), (HIT, -80.)])); giro = p.P[:, A.head] + 2.0 * np.stack([np.sin(rum), -0.02 * one, np.cos(rum)], -1); q = ease(t, 4.4, 4.75); target = target * (1 - q)[:, None] + giro * q[:, None]   # gira por delante suyo, no a través del cuerpo
    late = keys(t, [(-D, hands), (10.6, hands), (11.5, V(0.6, 1.58, 1.46)), (14.0, V(0.6, 1.58, 1.46)), (14.6, hands), (18.4, hands), (19.2, V(1.45, 1.58, 1.20)), (28, V(1.45, 1.58, 1.20))]); q = ease(t, HIT, HIT + 0.2); target = target * (1 - q)[:, None] + late * q[:, None]
    p.look(A.neck, A.head, [], target, 0.92 * (1 - fall), 0.0, max_head=1.25); nivela(p, A, 0.85 * ease(t, 4.7, 5.0) * (1 - ease(t, HIT - 0.1, HIT + 0.3))); p.look(A.neck, A.head, A.eyes, np.where((t > FALL)[:, None], floor, target), 0.0, 1 - 0.7 * fall)
    p.turn(A.head, qaxis((0, 0, 1.0), 0.55 * jerk + np.radians(1.5) * noise(t, 0.5, 5) * (1 - fall))); p.turn(A.neck, qaxis((0, 0, 1.0), -0.30 * ease(t, FALL + .40, FALL + .85))); p.turn(A.head, qaxis((1.0, 0, 0), 1.05 * ease(t, FALL + .45, FALL + .95)))
    # Manos: la izquierda no suelta la viga; la derecha suelta la hoja, busca la de ella, sostiene el cuerpo y al final la pide.
    offer = V(1.93, BEAM_TOP + 0.24, 1.20); beamL, beamR = V(2.16, BEAM_TOP + 0.05, 1.27), V(2.16, BEAM_TOP + 0.05, 0.54); ask = V(1.84, BEAM_TOP + 0.18, 1.02); shake = np.stack([0 * t, 0.005 * noise(t, 2.2, 3) * after, 0.004 * noise(t, 2.6, 4) * after], -1); drop = ease(t, FALL + 0.10, FALL + 0.75)
    gl = keys(t, [(-D, V(2.30, BEAM_TOP + 0.075, 1.50)), (4.9, V(2.30, BEAM_TOP + 0.075, 1.50)), (5.6, V(2.28, BEAM_TOP + 0.06, 1.30)), (6.1, V(2.28, BEAM_TOP + 0.06, 1.30)), (7.0, V(2.24, BEAM_TOP + 0.06, 1.24)), (HIT + 0.15, beamL), (29, beamL)]); hand_to(p, "L", gl + shake, 1 - drop, None, np.where((t > HIT)[:, None], V(0.9, -0.1, 0.7), V(0.5, -1.0, 0.4)))
    gr = keys(t, [(-D, offer), (4.9, offer), (5.5, V(2.52, 1.30, 0.86)), (6.0, V(2.50, 1.32, 0.80)), (6.45, V(2.00, 1.44, 0.92)), (HIT, V(1.98, 1.42, 0.94)), (HIT + 0.22, beamR), (19.2, beamR), (20.2, ask), (29, ask)]); hand_to(p, "R", gr + shake, 1 - drop, None, np.where((t > HIT)[:, None], V(0.9, -0.1, -0.7), V(0.5, -1.0, -0.2)))
    for side, g in (("L", V(0.83, 0.06, 1.38)), ("R", V(0.74, 0.06, 0.58))): hand_to(p, side, g + np.zeros((len(t), 3)), drop, None, V(0.2, 1.0, 0.2 if side == "L" else -0.2))
    libre = ease(t, 4.85, 5.15); show_sheet(p, 1 - libre); asks = ease(t, 19.2, 20.0)
    for s, d in (("R", (-0.95, 0.12, 0.10)),): pose_hand(p, A, s, d, (-0.5, -0.80, 0.2), ease(t, 6.05, 6.4) * (1 - after), 9, 6)   # la mano abierta que busca la de ella
    pose_hand(p, A, "R", (-0.92, -0.05, -0.36), (0, -1.0, 0), after * (1 - asks), 12, 8, pinch); pose_hand(p, A, "L", (-0.92, -0.05, 0.36), (0, -1.0, 0), np.maximum(ease(t, 5.3, 5.7), after) * (1 - drop), 14, 8)
    pose_hand(p, A, "R", (-1.0, -0.05, 0.25), (0.1, 0.35, 0.90), asks * (1 - drop), 20, 8, pinch)
    for s, z in (("L", 0.15), ("R", -0.15)): pose_hand(p, A, s, (-1.0, -0.05, z), (0, -1.0, 0), drop, 16, 8)
    pain = after * (1 - fall); alarma = np.maximum(ease(t, 5.15, 5.4) * (t < HIT), 0)
    face(p, t, [(0.35 - D, 2.3, "Váyase por arriba. Y no baje en"), (11.7, 1.9, "No me pasó nada, ¿cierto?"), (19.6, 1.9, "Entonces ayúdeme a salir.")],
         blinks=(-1.3, -0.1, 3.1, 10.9, 11.4, 13.6, 19.2, 21.8), worry=0.25 + 0.75 * np.maximum(after, alarma), brow=0.6 * alarma,
         jaw=np.maximum(np.maximum(0.9 * jerk + 0.75 * ease(t, HIT, HIT + 0.05) * (1 - ease(t, 8.6, 9.6)), 0.65 * alarma), 0.16 * pain * (0.6 + 0.4 * np.sin(t * 2 * np.pi * 0.45)) + 0.45 * fall), lids=-0.28 * alarma - 0.25 * ease(t, HIT, HIT + 0.05) * (1 - ease(t, 10, 11)) + 0.12 * pain * ease(t, 11, 12) + 0.45 * fall, seed=7)
    ellas = pinch(p).copy(); pz = np.maximum(1 - ease(t, 4.95, 5.4), ease(t, 19.2, 20.0))[:, None]; brazos(p, A, {"R": ellas * pz + p.P[:, bone(A, "R", "Middle", "Proximal")] * (1 - pz)}); p.save(OUT + "/salinas_tope.bin")

    # Las piernas: la misma pisada hasta el golpe; quedan de pie contra la viga, sin nada encima, y después se doblan y caen a lo largo de la vía.
    g, _ = andar(A, t, base, PASOS); g.root[:, 1] += TRACK; g.fk(); lie = ease(t, 15.0, 16.0) ** 1.4; sag = ease(t, 14.4, 15.3); soles = {s: (g.P[:, A.leg[s][2]].copy(), g.G[:, A.leg[s][2]].copy()) for s in "LR"}; y0 = g.root[:, 1].copy()
    hip = np.stack([2.42 + 0.05 * ease(t, HIT, HIT + 0.6) + 0.20 * lie, y0 - 0.012 - 0.20 * sag * (1 - lie) - 0.62 * lie, WAIST[1] + 0.03 * lie], -1); g.root = g.root * (1 - after)[:, None] + hip * after[:, None]; g.fk(); g.turn(0, qaxis((0, 1.0, 0), np.radians(-92 - c[:, 2]) * after))
    for s, k, sp in (("L", 0.9, 0.10), ("R", 0.6, -0.16)):   # se vencen las rodillas
        th_, ca, ft = A.leg[s]; g.turn(th_, qaxis((0, 0, 1.0), -0.55 * k * sag * (1 - lie))); g.turn(ca, qaxis((0, 0, 1.0), (1.3 * k * sag) * (1 - lie))); g.turn(th_, qaxis((1.0, 0, 0), sp * lie)); g.turn(ca, qaxis((0, 1.0, 0), 0.30 * k * lie))
    for s, out in (("L", 0.25), ("R", -0.25)):
        th_, ca, ft = A.leg[s]; stand = 1 - ease(t, 15.05, 15.5); g.reach(th_, ca, ft, soles[s][0], np.array([-1.0, 0.1, out]), stand * (after > 0)); g.orient(ft, soles[s][1], stand)
    g.turn(0, qaxis((0, 0, 1.0), 1.46 * lie)); g.turn(A.leg["L"][0], qaxis((0, 0, 1.0), 0.10 * lie)); g.turn(A.leg["L"][1], qaxis((0, 0, 1.0), -0.12 * lie)); suelo = A.b.P0[A.leg["L"][2]][1] + TRACK
    for s in "LR":   # al caer, las botas resbalan sobre el suelo, no a través
        th_, ca, ft = A.leg[s]; goal = g.P[:, ft].copy(); low = np.clip((suelo - goal[:, 1]) / 0.02, 0, 1); goal[:, 1] = np.maximum(goal[:, 1], suelo); g.reach(th_, ca, ft, goal, np.array([-1.0, 0.6, 0.0]), low)
    g.save(OUT + "/piernas_tope.bin")

    go = np.clip((t - 4.95) / 1.3, 0, 1); j = np.searchsorted(t, 4.95); start = ellas[j]
    ang = 2.55 + 0.9 * np.sin(go * 9) * (1 - go) * (go > 0); ang = np.where(go >= 1, np.pi - 0.02, ang); q_sheet, away = sheet_pose(t, ang, one, np.where((go > 0) & (go < 1), 0.45 * np.sin(go * 11), 0.06))
    pos = np.where((go > 0)[:, None], start + (np.array([1.52, 0.035, 1.72]) - start) * np.stack([go, go ** 1.2, go], -1) + np.stack([0 * one, 0 * one, 0.18 * np.sin(go * 7) * (1 - go)], -1), ellas - away * 0.012)
    save_nodes(OUT + "/objetos_tope.bin", {"Sheet": (pos, q_sheet), "Pencil": (np.broadcast_to([2.20, BEAM_TOP + 0.02, 1.02], away.shape), frame(np.broadcast_to([0.3, 0, 0.95], away.shape), np.broadcast_to([0, 1.0, 0], away.shape)))})

    # Isabella: oye el vagón antes que él, le grita y le estira la mano; el golpe la echa atrás y se da vuelta con los pies; se tapa la boca; le miente;
    # vuelve a tomarle la mano y cuando él cae retrocede.
    B = ELLA; sp = B.spine
    e, ce = andar(B, t, [("f_gestic_listen_nervous_01", 14.0, 0.8, None, True), ("f_gestic_talk_femalestressed_01", 3.0 - 4.6, 1.0, 0.7 * ease(t, 3.7, 4.2) * (1 - ease(t, 6.8, 7.4)), False)],
                  [(HER[0], HER[1], 90), (5.7, 6.5, 1.00, 1.28, 96, 2, "R"), (7.28, 8.45, 0.50, 1.46, 34, 4, "L"), (18.1, 19.5, 1.36, 1.20, 96, 4, "R"), (FALL + 0.12, FALL + 1.25, 0.42, 1.44, 84, 4, "L")])
    scared = ease(t, 3.5, 3.9); hold_ = ease(t, 18.6, 19.9) * (1 - ease(t, FALL, FALL + 0.95)); flinch = ease(t, HIT + 0.02, HIT + 0.2); fast = scared * breath(t, 1.15, 0.022) * (1 - 0.4 * hold_)
    inclina(e, B, sp, np.degrees(0.40 * scared * (1 - flinch) * ease(t, 5.6, 6.4) + 0.04 - 0.20 * flinch * (1 - ease(t, 8.6, 11)) + 0.14 * hold_ - 0.12 * ease(t, FALL, FALL + 0.5) + fast))
    away_w = np.clip(ease(t, 8.2, 8.9) * (1 - ease(t, 10.9, 11.4)) + ease(t, 16.7, 17.2) * (1 - ease(t, 18.0, 18.8)) + ease(t, FALL + 1.2, FALL + 1.9), 0, 1)
    his = V(2.28, 1.56, 0.92); antes = V(2.70, 1.58, 1.25); wag = V(5.2, 1.3, 1.0); low = V(2.45, 0.55, 0.92); tendido = V(1.4, 0.85, 1.0)
    aim = keys(t, [(-D, antes), (3.2, antes), (3.65, wag), (4.5, wag), (4.8, antes), (5.7, antes), (6.0, V(2.7, 1.5, 0.9)), (6.7, V(2.7, 1.5, 0.9)), (HIT, his), (8.6, his), (9.2, low), (9.9, low), (11.4, his), (14.2, his), (15.0, low), (16.7, low), (18.2, his), (FALL, his), (FALL + 0.6, tendido), (28.5, tendido)])
    lado = e.P[:, B.head] + np.stack([np.sin(np.radians(ce[:, 2] + 2)), -0.12 * one, np.cos(np.radians(ce[:, 2] + 2))], -1); aim = aim * (1 - away_w)[:, None] + lado * away_w[:, None]
    e.look(B.neck, B.head, [], aim, 0.95, 0.0, max_head=1.05); e.look(B.neck, B.head, B.eyes, aim + saccades(t + D, 0.045, 31), 0.0, 1.0)
    tiembla = np.stack([0.008 * noise(t, 2.6, 41), 0.010 * noise(t, 2.2, 42), 0.006 * noise(t, 2.4, 43)], -1)
    reach = ease(t, 3.8, 4.6) * (1 - ease(t, HIT, HIT + 0.50)); up_, lo_, ha_ = B.arm["R"]; e.reach(up_, lo_, ha_, keys(t, [(-D, V(1.36, 1.36, 1.44)), (5.6, V(1.30, 1.34, 1.44)), (6.5, V(1.54, 1.27, 1.12)), (6.75, V(1.47, 1.30, 1.12)), (7.05, V(1.56, 1.25, 1.10)), (28.5, V(1.56, 1.25, 1.10))]) + tiembla, np.array([0.0, -1.0, 0.75]), reach)
    ul, ll, hl = B.arm["L"]; e.reach(ul, ll, hl, e.P[:, ul] + V(.16, -.40, .10), np.array([-0.7, -0.6, 0.4]), 0.85 * ease(t, 5.7, 6.4) * (1 - ease(t, HIT, HIT + 0.45)))   # la otra, abierta, para no irse de punta
    palm(e, B, "R", (0.92, 0.12, -0.30), (0.1, -0.75, -0.62), ease(t, 3.2, 5.0) * (1 - ease(t, HIT, HIT + 0.6)))
    up_, lo_, ha_ = B.arm["L"]; e.reach(up_, lo_, ha_, ellas[np.minimum(np.arange(len(t)), np.searchsorted(t, FALL + 0.05))] + np.array([-0.055, 0.050, 0.0]), np.array([0.0, -1.0, -0.3]), hold_); palm(e, B, "L", (0.90, -0.22, 0.28), (0.05, -0.95, -0.2), hold_)
    curl(e, B, "L", 34, 24, hold_); curl(e, B, "R", 14 + 26 * np.clip(np.sin((t - 5.9) * 9.0), 0, 1) * ease(t, 5.7, 6.0), 6, reach)   # «venga»: cierra y abre los dedos
    on_strap(e, B, "R", ease(t, 17.0, 18.2) * (1 - ease(t, FALL + 0.30, FALL + 1.0)))   # la otra mano, a la correa
    cover = np.clip(ease(t, 8.45, 9.05) * (1 - ease(t, 15.4, 16.2)) + ease(t, FALL + 0.40, FALL + 1.30), 0, 1); cover_mouth(e, cover, "R")
    shut = np.clip(ease(t, HIT, HIT + 0.08) * (1 - ease(t, 7.75, 8.1)) + ease(t, 9.3, 9.6) * (1 - ease(t, 11.1, 11.4)) + ease(t, 16.75, 17.1) * (1 - ease(t, 18.0, 18.4)) * 0.95 + ease(t, FALL + 1.0, FALL + 1.4), 0, 1)
    fear = np.clip(scared * (1 - 0.35 * ease(t, 15.5, 16.5)), 0, 1); shout = ease(t, 3.95, 4.15) * (1 - ease(t, 4.95, 5.25)); gasp = np.clip(1.25 * shout * (0.75 + 0.25 * np.sin((t - 3.95) * 9.0)) + 0.75 * ease(t, 7.7, 8.0) + 0.5 * scared * (1 - shout) * (t < HIT), 0, 1) * (1 - ease(t, 15.6, 16.2))
    lines = [(16.9, 0.55, "No."), (17.65, 0.75, "Nada.")]
    brazos(e, ELLA); e.save(OUT + "/isabella_tope.bin", her_face_salinas(t, lines, (-0.9, 1.2, 3.58, 8.95, 12.6, 14.4, 16.6, 19.4, 21.2), fear=fear, shut=shut, cry=ease(t, 9.0, 10.5), gasp=gasp))

    # La mano de la vieja en la palanca. Nunca se ve más que la mano y la manga; nadie explica quién es.
    from reel import hold
    lx, ly, lz, r = LEVER; pull = ease(t, 1.34, 1.98); a = np.radians(8 + (-10 - 8) * pull); grip_ = np.stack([lx * one, ly + r * np.cos(a), lz + r * np.sin(a)], -1); bar = np.stack([0 * one, np.cos(a), np.sin(a)], -1)
    o = act(ELLA, t, [("f_gestic_listen_nervous_01", 6.0, 0.35, None, True)], (lx + 0.17, -0.90), 0); inclina(o, ELLA, ELLA.spine, 16 - 15 * pull)
    take = ease(t, 0.42, 1.08) * (1 - ease(t, 26.75, 27.6)); shut_ = ease(t, 0.92, 1.26) * (1 - ease(t, 26.35, 26.85)); lejos = grip_ + V(-0.05, -0.05, -0.30); cerca = grip_ - V(0.035, 0, 0) * (1 - shut_)[:, None]
    at = lejos * (1 - take)[:, None] + cerca * take[:, None] + np.stack([0 * t, 0.0016 * noise(t, 2.4, 8) * (1 - pull), 0.0016 * noise(t, 2.9, 9)], -1)
    hold(o, ELLA, "R", at, np.cross(np.broadcast_to([1.0, 0, 0], bar.shape), bar) * V(1, 1, 1) + V(0, -0.10, 0), V(0.97, 0.05, -0.22), V(-0.5, -1.0, -0.2), 1.0, 20 + 40 * shut_, 0.0135); art.natural_arm(o, ELLA, "R", punto=at); o.save(OUT + "/vieja_tope.bin")


if __name__ == "__main__":
    if "tope" not in sys.argv[2:]: la_lista()
    if "lista" not in sys.argv[2:]: el_tope()
