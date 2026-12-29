#!/usr/bin/env python3
"""Sonidos del final de «El vagón», armados con las grabaciones que el juego ya trae (mismas licencias, ver CREDITS.md):
slide_rack_1: la corredera de la pistola, atrás y adelante, con los tiempos de la animación (atrás a los 0,17 s, se suelta a los 0,235).
blood_splat_1..3: el chorro que golpea la madera y chorrea (muchas gotas reales juntas y el golpe húmedo de la mordida, sin brillo)."""
import os, subprocess
import numpy as np
SR = 44100; D = os.path.join(os.path.dirname(__file__), "../../assets/audio/sfx/")
def abre(n): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", D + n + ".ogg", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
def bordes(x, a=.002, b=.02): x = x.copy(); i, j = int(a * SR), int(b * SR); x[:i] *= np.linspace(0, 1, i); x[-j:] *= np.linspace(1, 0, j); return x
def corta(n, desde, hasta, cola=.02): return bordes(abre(n)[int(desde * SR):int(hasta * SR)], b=cola)
def pone(y, x, t, g=1.): i = int(t * SR); m = min(len(x), len(y) - i); y[i:i + m] += g * x[:m]
def tono(x, r): return np.interp(np.arange(0, len(x) - 1, r), np.arange(len(x)), x)
def graves(x, fc): X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / np.sqrt(1 + (f / fc) ** 4), len(x))
def guarda(n, x, pico):
    x = x / np.abs(x).max() * 10 ** (pico / 20)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", D + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
def ataque(x, nivel=.35):
    """segundo del golpe: donde pasa por primera vez de `nivel` del máximo."""
    return np.argmax(np.abs(x) > nivel * np.abs(x).max()) / SR
y = np.zeros(int(.75 * SR))
roce = corta("reload_3", .02, .14); atras = corta("reload_2", .46, .66, .06); suelta = corta("reload_2", .90, 1.30, .12)
pone(y, roce, .03, .5); pone(y, atras, max(0., .155 - ataque(atras)), 1.5); pone(y, suelta, .235 + .03 - ataque(suelta), 1.6)
guarda("slide_rack_1", y, -3.)
for k in range(3):
    r = np.random.RandomState(20 + k); y = np.zeros(int(1.3 * SR)); g = [abre("drip_%d" % i) for i in (1, 2, 3)]; gs = [x[max(0, int((ataque(x, .3) - .004) * SR)):][:int(.16 * SR)] for x in g]
    pone(y, graves(tono(corta("bite_%d" % (k + 1), .0, .45, .15), .72), 1500.), 0., .9)
    for q in range(110):
        t = min(r.exponential(.10), .95); pone(y, bordes(tono(gs[r.randint(3)], .55 + .75 * r.rand()), b=.05), .012 + t, (.75 * np.exp(-t * 3.2) + .05) * (.3 + .7 * r.rand()))
    guarda("blood_splat_%d" % (k + 1), graves(y, 5200.), -2.)
