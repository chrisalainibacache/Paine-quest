#!/usr/bin/env python3
"""Música de «El que venía detrás» (35 s), montada sobre sus planos con «Unseen Horrors» de Kevin MacLeod (CC BY 4.0), la misma que ya suena
en la persecución: tensión, silencio total, el golpe cuando aparece Skull, y se va apagando. Uso: python3 tools/audio/build_scene_music.py
Lee assets/audio/music/tension.ogg y escribe assets/audio/music/venia_detras.ogg (estéreo, 32 kHz)."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shots as S

DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "music")
R = S.RATE
LENGTH = 36.6
src = S.load_stereo(os.path.join(DIR, "tension.ogg"))   # un lazo: después del final sigue el principio
out = np.zeros((int(LENGTH * R), 2))


def curve(points, n, at):
    """[[segundo de la escena, valor]…] -> un valor por muestra."""
    t = at + np.arange(n) / R
    return np.interp(t, [p[0] for p in points], [p[1] for p in points])


def low(x, hz):
    """Deja solo lo grave; `hz` puede cambiar en el tiempo ([[segundo, hz]…] ya convertido a uno por muestra)."""
    a = 1.0 - np.exp(-2 * np.pi * np.broadcast_to(np.asarray(hz, float), (len(x),)) / R)
    y = x.copy()
    for _ in range(2):
        s = np.zeros(2)
        z = np.empty_like(y)
        for i in range(len(y)):
            s = s + a[i] * (y[i] - s)
            z[i] = s
        y = z
    return y


def lay(at, since, seconds, db, hz=None):
    """Pone desde el segundo `since` del tema en el segundo `at` de la escena. `db` y `hz`: curvas en segundos de la escena."""
    n = int(seconds * R)
    x = src[(int(since * R) + np.arange(n)) % len(src)]
    if hz is not None:
        x = low(x, curve(hz, n, at))
    k = int(at * R)
    out[k:k + n] += (x * (10 ** (curve(db, n, at) / 20))[:, None])[:len(out) - k]


HIT = 58.50   # el golpe grande del tema
# 1. Camina y encuentra al hombre: tensión baja que sube con la cadena.
lay(0.0, 24.0, 9.4, [[0, -60], [0.8, 0], [5.0, 3], [7.0, 5], [8.6, 3], [9.3, -60]], [[0, 2600], [5, 4500], [9.4, 6000]])
# 2. Silencio total hasta que vuelve la luz: Skull.
DULL = 1100   # la cola del golpe trae una nota aguda sostenida que se confunde con un silbido: se le saca
lay(12.84, HIT, 7.0, [[12.84, 2], [16.5, 0], [19.8, -60]], [[12.84, 12000], [14.9, 12000], [15.4, DULL], [19.8, 800]])
lay(13.62, 67.50, 15.2, [[13.62, 4], [16.0, 1], [17.0, -1], [19.6, 1], [22.0, 5], [25.2, 5], [27.8, 0], [28.8, -60]], [[13.62, 9000], [25.2, 9000], [27.9, 2600], [28.8, 1800]])
# 3. Ruge y ella arranca.
lay(21.90, HIT, 5.6, [[21.90, -2], [25.2, -4], [27.5, -60]], [[21.90, 12000], [23.9, 12000], [24.4, DULL], [27.5, 800]])
# 4. Afuera: vuelve la calma y sube otra vez; el segundo golpe, más bajo, cae cuando ella oye la cadena y levanta la vista, y con él termina.
LOOK = 33.95
lay(28.2, HIT - (LOOK - 28.2), 8.2, [[28.0, -60], [29.6, 3], [32.2, 0], [33.6, 1], [LOOK, -5], [34.6, -6], [35.3, -14], [36.3, -60]], [[28.2, 2200], [33.6, 3500], [35.0, 2500], [35.4, DULL], [36.4, 800]])

out *= 10 ** (3.0 / 20)
over = np.abs(out) > 0.6
out[over] = np.sign(out[over]) * (0.6 + 0.3 * np.tanh((np.abs(out[over]) - 0.6) / 0.3))
size = S.save_ogg_stereo(out, sys.argv[1] if len(sys.argv) > 1 else os.path.join(DIR, "venia_detras.ogg"), quality=3.0)
db = [round(20 * np.log10(np.sqrt((out[int(t * R):int((t + 1) * R)] ** 2).mean()) + 1e-6)) for t in range(int(LENGTH))]
print("venia_detras %.0f KB" % (size / 1024), db)
