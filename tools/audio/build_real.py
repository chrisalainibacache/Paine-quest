#!/usr/bin/env python3
"""Sonidos hechos solo con grabaciones reales de freesound (todas CC0; están en el conjunto FSD50K). Los autores, en CREDITS.md.

1. Para todo el juego: la ropa, la respiración cansada, las cadenas y cuatro quejidos de Isabella (los de antes sonaban a soplido, a
   silbido, a cencerro y a risita).
2. Para «El que venía detrás»: una sola pista estéreo (data/live/venia_detras/sonido.ogg), con cada pisada en el segundo en que el pie
   toca el suelo. Esos segundos salen de tools/cinematics/contactos.gd. La toca levels/kit/live/live_track.gd, pegada al reloj de la escena.

Uso: AUDIO_RAW=/ruta/raw python3 tools/audio/build_real.py [--bajar] ; luego python3 tools/audio/measure_gain.py
Las grabaciones van en $AUDIO_RAW/fsd50k/<número de freesound>.wav (--bajar trae las que falten)."""
import os
import sys
import urllib.error
import urllib.request

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shots as S

R = S.RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(os.environ.get("AUDIO_RAW", "raw"), "fsd50k")
OUT = os.environ.get("SFX", os.path.join(HERE, "..", "..", "assets", "audio", "sfx"))
WEB = "https://huggingface.co/datasets/Fhrozen/FSD50k/resolve/main/clips/%s/%d.wav"
_cache = {}


def raw(number):
    if number not in _cache:
        path = os.path.join(RAW, "%d.wav" % number)
        if not os.path.exists(path) and "--bajar" in sys.argv:
            os.makedirs(RAW, exist_ok=True)
            for part in ("dev", "eval"):
                try:
                    data = urllib.request.urlopen(WEB % (part, number), timeout=60).read()
                    open(path, "wb").write(data)
                    break
                except urllib.error.HTTPError as error:
                    if error.code != 404:
                        raise
        _cache[number] = S.load_mono(path, R).astype(float)
    return _cache[number]


def band(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / R)
    return np.fft.irfft(X / (1.0 + (lo / np.maximum(f, 1e-3)) ** 6) / (1.0 + (f / hi) ** 6), len(x))


def clean(x, force=1.6, floor=0.06):
    """Saca el soplido parejo de la grabación: mide el fondo en los trozos más callados y baja lo que no lo supera."""
    n, h = 1024, 256
    y = np.pad(x, (n, n))
    w = np.hanning(n)
    k = (len(y) - n) // h + 1
    F = np.fft.rfft(np.stack([y[i * h:i * h + n] for i in range(k)]) * w)
    M = np.abs(F)
    quiet = np.argsort(M.sum(1))[max(1, k // 50): max(3, k // 6)]
    gain = np.clip(1.0 - force * np.median(M[quiet], 0) / np.maximum(M, 1e-9), floor, 1.0)
    gain = np.stack([np.convolve(g, np.ones(5) / 5, mode="same") for g in gain])
    out = np.zeros(len(y))
    G = np.fft.irfft(F * gain, n) * w
    for i in range(k):
        out[i * h:i * h + n] += G[i]
    return out[n:n + len(x)] / 1.5


def speed(x, k):
    """Más lento y más grave si `k` < 1. Entre 0,9 y 1,1 una voz sigue siendo de persona."""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def loud(x):
    """Los 50 ms más fuertes (RMS)."""
    n = int(0.05 * R)
    e = np.convolve(x ** 2, np.ones(n) / n, mode="same")
    return float(np.sqrt(e.max())) or 1.0


def cut(number, a, b, k=1.0, lo=70.0, hi=12000.0, force=1.6, fades=(0.012, 0.06)):
    """El trozo de `a` a `b` segundos, limpio, a la velocidad `k`, con los 50 ms más fuertes en -20 dBFS y los chasquidos domados."""
    key = (number, lo, hi, force)
    if key not in _cache:
        _cache[key] = band(clean(raw(number), force) if force else raw(number), lo, hi)
    x = speed(_cache[key][int(a * R):int(b * R)], k).copy()
    i, o = (min(len(x) // 2, int(R * f)) for f in fades)
    x[:i] *= np.linspace(0, 1, i) ** 2
    x[len(x) - o:] *= np.linspace(1, 0, o) ** 2
    x = x * 0.1 / loud(x)
    over = np.abs(x) > 0.24
    x[over] = np.sign(x[over]) * (0.24 + 0.14 * np.tanh((np.abs(x[over]) - 0.24) / 0.14))
    return x


def tunnel(x, amount, seconds=1.1, seed=5):
    """Eco de un tubo de ladrillo: rebotes que se apagan y pierden brillo. [n] -> [n + cola, 2]: distinto en cada oído."""
    n = int(R * seconds)
    size = len(x) + n
    out = np.zeros((size, 2))
    X = np.fft.rfft(x, size)
    for ear in (0, 1):
        tail = np.random.default_rng(seed + ear).standard_normal(n) * np.exp(-np.arange(n) / R * 5.4 / seconds)
        tail[: int(0.011 * R)] = 0.0
        tail = band(tail, 150.0, 2800.0)
        tail /= np.sqrt((tail ** 2).sum())
        out[:, ear] = np.fft.irfft(X * np.fft.rfft(tail, size), size) * amount
    out[: len(x)] += (x * (1.0 - 0.35 * amount))[:, None]
    return out


# ---------------------------------------------------------------- piezas
def steps(number, at, k=1.0, lo=70.0, hi=10000.0, before=0.08, after=0.42, force=0.7):
    """Pisadas sueltas de una grabación de alguien caminando; `at`: el segundo del pico de cada una. El pico queda a `before` s del inicio."""
    out = []
    for t in at:
        x = cut(number, max(0.0, t - before), t + after, k, lo, hi, force, (0.02, 0.12))
        out.append((x, before / k))
    return out


def peaks(number, gap=0.28, rel=0.30, lo=200.0, hi=9000.0):
    """Los golpes de una grabación de pasos: [segundo…]."""
    x = band(raw(number), lo, hi)
    n = int(0.02 * R)
    e = np.convolve(np.abs(x), np.ones(n) / n, mode="same")[:: R // 200]
    out = []
    for i in np.argsort(-e):
        if e[i] < rel * e.max():
            break
        if all(abs(i / 200.0 - t) > gap for t in out):
            out.append(float(i / 200.0))
    return sorted(out)


def save(name, x, peak_db):
    size = S.save_ogg(x * (10 ** (peak_db / 20) / np.abs(x).max()), os.path.join(OUT, name + ".ogg"), quality=4.0)
    print("%-14s %5.2f s %6.1f KB" % (name, len(x) / R, size / 1024))


def join(*parts):
    """[(sonido, segundo, dB)…] -> una pista."""
    out = np.zeros(max(int(t * R) + len(x) for x, t, _ in parts))
    for x, t, db in parts:
        i = int(t * R)
        out[i:i + len(x)] += x * 10 ** (db / 20)
    return out


# ---------------------------------------------------------------- 1. el juego entero
CHAIN = 263619      # cadenas de metal contra concreto
LINKS = 189223      # una reja de malla de fierro que se sacude: suena a cadena gruesa, sin tintineo
WINCH = 245462      # un mecanismo de cadenas grandes
SMALL = 431156      # una cadena chica que se agita: a media velocidad y sin agudos, son los eslabones que chocan
WALK = 419931       # pasos rápidos en ripio
HEAVY = 398778      # pasos en ripio, con el micrófono en los pies
RUN = 174936        # alguien corriendo en ripio
SCRAPE = 432686     # botas que se arrastran en el ripio
CLOTH = 13849       # ropa que se desliza


def rattle(a, b, k=0.70):
    """Un tirón de cadena gruesa."""
    return cut(LINKS, a, b, k, 90.0, 4200.0, 1.2, (0.004, 0.12))


def yank(k):
    """Un tirón a la cadena del gancho: la malla, los eslabones y el mecanismo. Hay tres."""
    a, b, c = (((2.3, 3.2), (3.28, 3.86), (2.0, 2.9)), ((2.3, 2.9), (4.55, 4.85), (4.0, 4.6)), ((2.3, 3.1), (0.90, 1.20), (4.2, 5.0)))[k % 3]
    return join((rattle(*a), 0.0, -3), (cut(SMALL, *b, 0.5, 120, 1700, 1.2, (0.004, 0.1)), 0.02, 0), (cut(WINCH, *c, 0.8, 90, 4200, 1.2, (0.004, 0.1)), 0.0, -2))


def links(since, long, k=0.80):
    """La cadena que se arrastra: el roce de los eslabones y, debajo, el golpeteo. Sin los agudos, que tintinean como vidrio."""
    x = cut(CHAIN, since, since + long * k, k, 90, 2100, 1.2, (min(0.15, long / 4), min(0.4, long / 2)))
    a = 1.2 + since * 0.35
    y = cut(WINCH, a, min(8.0, a + long * k), k, 90, 4200, 1.2, (min(0.15, long / 4), min(0.4, long / 2)))
    return join((x, 0.0, 0), (y, 0.0, -4))


def game():
    save("cloth_move_1", cut(CLOTH, 0.0, 0.85, 1.0, 120, 5000, 0, (0.03, 0.2)), -8)
    save("cloth_move_2", cut(CLOTH, 2.10, 2.80, 1.0, 120, 5000, 0, (0.03, 0.2)), -8)
    save("cloth_move_3", cut(CLOTH, 1.36, 2.05, 1.0, 120, 5000, 0, (0.03, 0.2)), -8)
    save("breath_low_1", cut(234335, 5.10, 7.10, 1.0, 180, 7000, 1.8, (0.05, 0.20)), -8)
    save("breath_low_2", cut(234335, 2.28, 4.20, 1.0, 180, 7000, 1.8, (0.05, 0.20)), -8)
    save("gate_chain_1", join((cut(386213, 0.0, 0.7, 0.72, 90, 4200, 0), 0.0, 0), (rattle(1.60, 2.55), 0.04, -2)), -6)
    save("gate_chain_2", join((cut(340534, 0.11, 0.45, 0.72, 90, 4200, 0), 0.0, 0), (rattle(5.0, 5.95), 0.05, -2)), -6)
    save("chain_drag_1", tunnel(join((links(1.6, 5.4, 0.85), 0.0, 0), (cut(SCRAPE, 2.0, 6.6, 0.8, 160, 3000), 0.0, -12)), 0.35).mean(1), -4)
    save("chain_drag_2", tunnel(join((links(6.6, 5.4, 0.85), 0.0, 0), (cut(SCRAPE, 11.0, 15.6, 0.8, 160, 3000), 0.0, -12)), 0.35).mean(1), -4)
    save("hurt_3", cut(242623, 0.0, 0.42, 1.0, 120, 8000, 0), -4)
    save("hurt_4", cut(242622, 0.02, 0.42, 1.0, 120, 8000, 0), -4)
    save("hurt_low_1", cut(235586, 0.30, 0.72, 1.0, 120, 8000), -6)
    # los hombres respiran, tosen y se quejan con voz de hombre: antes era la de Isabella, más lenta o más rápida
    save("breath_man_1", cut(163383, 0.14, 1.95, 1.0, 120, 7000, 1.6, (0.05, 0.2)), -8)
    save("breath_man_2", cut(163383, 2.04, 3.62, 1.0, 120, 7000, 1.6, (0.05, 0.2)), -8)
    save("cough_man_1", cut(383782, 1.56, 2.72, 1.0, 100, 8000, 1.2), -5)
    save("cough_man_2", cut(410493, 4.97, 6.10, 1.0, 100, 8000, 1.2), -5)
    save("pain_man_1", cut(396799, 0.0, 1.02, 1.0, 90, 8000), -5)
    save("pain_man_2", cut(427972, 6.80, 7.24, 1.0, 90, 8000), -5)
    save("pain_man_3", cut(427972, 5.61, 5.94, 1.0, 90, 8000), -5)
    save("hurt_low_2", cut(425782, 3.12, 3.62, 1.0, 120, 8000), -6)


# ---------------------------------------------------------------- 2. «El que venía detrás»
TRACK = np.zeros((int(37.2 * R), 2))


def put(at, x, db=0.0, pan=0.0, echo=0.35, far=None, peak=0.0):
    """Pone un sonido en el segundo `at` de la escena. `peak`: a cuántos segundos de su inicio está el golpe (cae justo en `at`).
    `echo`: cuánto rebota en el túnel; `far`: hasta qué frecuencia se oye, si está lejos."""
    x = x * 10 ** (db / 20)
    if far:
        x = band(x, 40.0, far)
    echo *= 0.6 if far else 0.2   # de cerca se oye el paso y no el rebote
    y = tunnel(x, echo) if echo else np.repeat(x[:, None], 2, axis=1)
    y = y * [np.cos((pan + 1) * np.pi / 4) * 1.2, np.sin((pan + 1) * np.pi / 4) * 1.2]
    i = max(0, int(round((at - peak) * R)))
    y = y[: len(TRACK) - i]
    TRACK[i:i + len(y)] += y


def scene():
    walk = steps(WALK, peaks(WALK), 1.0) + steps(364702, peaks(364702), 1.0)
    limp = steps(HEAVY, peaks(HEAVY), 0.94)
    run = steps(RUN, [t for t in peaks(RUN) if t > 5.9], 1.0, after=0.30)
    giant = steps(HEAVY, peaks(HEAVY), 0.82, 90.0, 7000.0, after=0.50)
    count = {}

    def foot(kind, at, db, **more):
        k = count[id(kind)] = count.get(id(kind), -1) + 1
        x, peak = kind[k * 3 % len(kind)]
        put(at, x, db, peak=peak, **more)

    def drag(at, long, db, since=2.0, k=0.92, lo=150.0, hi=5000.0, **more):
        put(at, cut(SCRAPE, since, since + long * k, k, lo, hi, 1.6, (min(0.12, long / 3), min(0.25, long / 2))), db, **more)

    def weight(at, db, **more):
        """El peso de Skull: el pie en el ripio y el golpe que se siente en el piso."""
        foot(giant, at, db, **more)
        if (more.get("far") or 9999) > 2500:   # de lejos el golpe solo sonaría a tambor
            put(at, cut(346692, 0.42, 0.90, 0.80, 28, 420, 0, (0.005, 0.15)), db - 3, **{**more, "echo": 0.2, "peak": 0.09})

    def chain(at, long, db, since=4.1, k=0.90, **more):
        put(at, links(since, long, k), db, **more)

    def shake(at, db, k, **more):
        put(at, yank(k), db, **more)

    # 1. Va saliendo. Sus pasos, y lejos, atrás, la cadena. Frena.
    for at, db in ((.30, -7), (.93, -6), (1.57, -5), (2.17, -4), (2.42, -9)):
        foot(walk, at, db, echo=.40)
    chain(.95, 1.9, -11, 1.75, .85, echo=.95, far=2200, pan=-.25)
    put(2.52, cut(234335, .92, 1.36, 1., 180, 7000), -13, echo=.3)
    foot(limp, 3.17, -15, echo=.8, far=1800, pan=-.2)
    drag(3.72, .42, -17, 2.4, echo=.8, far=1800, pan=-.2)
    # 2. Él viene cojeando: un pie pisa y el otro se arrastra.
    for at, db in ((4.43, -9), (5.33, -6), (6.33, -4)):
        foot(limp, at, db, echo=.45, pan=.1)
    for k, (at, db) in enumerate(((4.07, -15), (4.97, -12), (5.83, -9), (6.83, -8))):
        drag(at - .40, .50, db, 1.9 + 1.1 * k, echo=.45, pan=.1)
        foot(limp, at, db + 2, echo=.45, pan=.1)
    put(5.42, cut(427972, 4.36, 4.64, 1., 110, 7000), -12, echo=.45, pan=.1)
    chain(4.95, 2.1, -8, 4.1, .88, echo=.9, far=3000, pan=-.35)
    put(6.30, cut(427972, 10.30, 10.75, 1., 110, 7000), -10, echo=.4, pan=.1)
    # 3. La mano. Dos pasos más, la ropa cuando se le apoya, y él suelta el aire. La cadena ya no está.
    foot(limp, 7.27, -5, echo=.35)
    foot(limp, 7.57, -6, echo=.35)
    put(8.02, cut(CLOTH, 0., .40, .95, 120, 6500), -10, echo=.25)
    put(8.30, cut(427972, 9.17, 9.60, 1., 100, 7000), -12, echo=.3)
    # 4. Nada: de aquí a que vuelve la luz, silencio total.
    # 5. Vuelve la luz y está detrás de él, respirándole encima.
    put(12.86, cut(185069, 4.0, 5.55, .92, 35, 7000, 0), 1, echo=.35)
    put(12.92, rattle(5.02, 5.30), -13, echo=.4)
    # 6. El gancho: la cadena que se estira, la carne, él que se queda sin aire y ella que lo ve.
    shake(13.64, -7, 1, echo=.3)
    put(13.80, cut(360942, 0., .32, 1., 90, 11000, 0, (.002, .1)), 4, echo=.2, peak=.02)
    put(13.80, cut(166535, .05, 1.2, 1., 160, 9000, 0, (.002, .3)), -3, echo=.2)
    put(13.80, cut(346693, .68, 1.05, .85, 30, 600, 0, (.004, .1)), -4, echo=.1, peak=.08)
    put(13.88, cut(396799, 0., 1.02, .98, 90, 8000), 0, echo=.35)
    put(14.05, cut(235586, .30, .72, 1., 150, 8000), -4, echo=.3, pan=.25)
    drag(14.42, .35, -14, 5.0)
    put(14.66, cut(328816, 1.2, 1.8, .9, 80, 7000), -10, echo=.3)
    # 7. Lo levanta: la cadena tirante y su esfuerzo. Ella cae de espaldas; el celular salta y se queda en el ripio.
    shake(15.08, -4, 0, echo=.4)
    put(15.12, cut(326743, 2.95, 4.45, .92, 35, 7000, 0), -5, echo=.4)
    put(15.34, cut(425782, .92, 1.22, 1., 150, 9000), -5, echo=.3, pan=.2)
    put(15.62, cut(346694, .42, .95, .95, 35, 5000, 0, (.004, .15)), 2, echo=.3, peak=.10)
    foot(giant, 15.62, 0, echo=.3)
    drag(15.64, .55, -9, 7.2)
    put(15.93, cut(197472, .17, .62, 1., 200, 9000, 0, (.003, .1)), -8, echo=.3, pan=.3, peak=.03)
    drag(16.05, .55, -14, 3.4)
    put(16.24, cut(427972, 1.90, 2.32, .96, 90, 8000), -7, echo=.5, pan=-.1)
    put(16.42, cut(234335, 2.28, 5.75, 1., 180, 8000, 1.8, (.08, .3)), -7, echo=.2, pan=.35)   # ella, en el suelo, al lado de la cámara
    # 8. En la pared: lo sacude tres veces, lo suelta y cae.
    for at, k, db in ((17.25, 0, -2), (17.72, 1, -1), (18.12, 2, -1)):
        shake(at, db, k, echo=.5, pan=-.15)
        put(at + .03, cut(CLOTH, 2.2, 2.62, .8, 100, 5000), -8, echo=.4, pan=-.15)
    put(17.34, cut(427972, 6.80, 7.22, .97, 90, 8000), -5, echo=.55, pan=-.15)
    put(17.98, cut(396799, 0., .98, .92, 90, 6000), -8, echo=.6, pan=-.15)
    put(18.55, cut(148972, .14, .5, .85, 60, 9000, 0, (.004, .1)), -4, echo=.4, pan=-.15)
    put(19.01, cut(187136, .30, .86, .85, 35, 5000, 0, (.004, .15)), 4, echo=.45, pan=-.1, peak=.06)
    foot(giant, 19.01, 2, echo=.45, pan=-.1)
    drag(19.03, .5, -7, 8.0, echo=.4, pan=-.1)
    put(19.20, cut(185069, .30, 2.2, .92, 35, 6000, 0), -5, echo=.45, pan=-.15)
    # 9. Gatea: cada mano y cada rodilla en el ripio, su respiración encima, y los pasos de él atrás.
    put(19.72, cut(235586, 1.70, 6.55, 1., 180, 9000, 1.6, (.05, .3)), -3, echo=.2)
    for k, (at, db) in enumerate(((19.83, -9), (20.07, -7), (20.20, -10), (20.53, -7), (20.60, -11), (21.13, -8), (21.33, -8), (21.55, -7))):
        foot(walk, at, db, echo=.2)
        drag(at + .06, .22, db - 4, 2.0 + .9 * k, 1.05, 300., 7000., echo=.2)
    put(21.10, cut(197472, .17, .45, 1.05, 400, 9000, 0, (.003, .1)), -19, echo=.2)
    for at, db in ((19.90, -3), (20.67, -1), (21.53, 1)):
        weight(at, db, echo=.6, pan=-.1)
    chain(19.95, 1.7, -8, 4.3, .88, echo=.6, pan=-.1)
    # 10. Ruge; ella se para y corre.
    put(21.95, cut(326743, 5.85, 7.85, .88, 32, 8000, 0, (.01, .3)), 5, echo=.6)
    put(21.95, cut(410343, 1.0, 3.2, .92, 32, 5000, 0, (.05, .5)), -2, echo=.6)
    for at, db in ((21.93, -6), (22.50, -3), (22.93, -3), (23.37, -4)):
        foot(run, at, db, echo=.3)
    # 11. Ella ya va lejos. Él se queda: respira y baja la cabeza.
    for at, db in ((23.75, -12), (24.13, -15), (24.52, -18), (24.90, -21)):
        foot(run, at, db, echo=.8, far=2200, pan=.3)
    put(23.62, cut(157890, 3.95, 5.05, .85, 35, 5000, 0), -4, echo=.45)
    put(24.72, rattle(5.40, 5.75), -13, echo=.5)
    # 12. Lo engancha y se lo lleva: el cuerpo por el ripio, la cadena y sus pasos, cada vez más lejos.
    put(25.22, cut(166535, .05, .75, .9, 60, 8000, 0, (.003, .2)), -5, echo=.4)
    for k, at in enumerate((25.37, 26.10, 26.87, 27.57)):
        far = (5000, 3400, 2300, 1500)[k]
        weight(at, -2 - 2.2 * k, echo=.45 + .12 * k, far=far)
        if k < 3:
            drag(at + .05, .78, -4 - 2.2 * k, (2.0, 4.6, 11.2)[k], .82, 110., 4500., echo=.45 + .12 * k, far=far)
    chain(25.30, 2.2, -7, 4.15, .86, echo=.6, far=3200)
    put(26.35, cut(185069, .30, 1.9, .90, 35, 3000, 0), -12, echo=.75)
    # 13 y 14. Afuera, sin eco: corre, frena, se da vuelta y no le entra el aire.
    for at, db in ((27.92, -4), (28.27, -3), (28.67, -3), (29.03, -4)):
        foot(run, at, db, echo=0)
    for at, db in ((29.43, -5), (29.93, -9), (30.20, -10), (31.17, -12)):
        foot(walk, at, db, echo=0)
    put(27.95, cut(240357, .12, 6.15, 1., 200, 8000, 1.8, (.05, .5)), -5, echo=0)
    # 15. Se mira la mano. Adentro, otra vez la cadena: deja de respirar.
    put(32.05, cut(234335, 5.70, 7.10, 1., 200, 8000, 1.8, (.1, .2)), -11, echo=0)
    chain(33.72, 1.3, -9, 1.75, .85, echo=1., far=2000, pan=-.3)
    put(33.98, cut(234335, .92, 1.38, 1., 180, 8000), -10, echo=0)
    # 16. Al fondo, él: se lo lleva, para, la mira y sigue.
    for at, db in ((34.67, -10), (35.33, -9), (36.95, -13)):
        weight(at, db + 2, echo=.95, far=2400, pan=-.1)
    drag(34.70, .75, -10, 4.6, .82, 110., 3000., echo=.9, far=1500, pan=-.1)
    put(35.72, cut(185069, .30, 1.9, .92, 35, 2200, 0), -5, echo=.85, pan=-.1)
    drag(36.45, .75, -13, 11.2, .82, 110., 3000., echo=.9, far=1200, pan=-.1)
    chain(36.40, .85, -14, 1.75, .85, echo=1., far=1600, pan=-.1)

    x = TRACK * 10 ** (4.0 / 20)
    x[int(9.42 * R):int(12.80 * R)] = 0.0   # silencio de verdad, sin la cola del eco
    x[int(9.0 * R):int(9.42 * R)] *= np.linspace(1, 0, int(9.42 * R) - int(9.0 * R))[:, None]
    over = np.abs(x) > 0.6
    x[over] = np.sign(x[over]) * (0.6 + 0.3 * np.tanh((np.abs(x[over]) - 0.6) / 0.3))
    size = S.save_ogg_stereo(x, os.environ.get("SONIDO", os.path.join(HERE, "..", "..", "data", "live", "venia_detras", "sonido.ogg")), quality=4.0)
    print("venia_detras   %5.2f s %6.1f KB" % (len(x) / R, size / 1024))


if __name__ == "__main__":
    game()
    scene()
