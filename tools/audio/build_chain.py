#!/usr/bin/env python3
"""La cadena de Skull arrastrándose sobre los rieles («El que venía detrás» y el túnel de la vía norte), con grabaciones CC0 de OpenGameArt:
«Chain/winch sounds» y «31 pings and metal filing sounds». Uso: AUDIO_RAW=/ruta/a/raw python3 tools/audio/build_chain.py
Escribe assets/audio/sfx/chain_drag_N.ogg. Fuentes en CREDITS.md."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shots as S

R = S.RATE
RAW = os.environ.get("AUDIO_RAW", "raw")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")


def load(name: str, speed: float) -> np.ndarray:
    """Una grabación, más lenta (y más grave) si `speed` < 1."""
    x = S.load_mono(os.path.join(RAW, name))
    x = x / max(1e-6, float(np.sqrt((x ** 2).mean())))
    return np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)


def band(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / R)
    return np.fft.irfft(X / (1.0 + (lo / np.maximum(f, 1e-3)) ** 4) / (1.0 + (f / hi) ** 4), len(x))


def pull(n: int, pulls: list) -> np.ndarray:
    """Tirones: [segundo en que parte, cuánto dura, fuerza]. Entra de golpe y se va de a poco, como quien arrastra algo a cada paso."""
    t = np.arange(n) / R
    e = np.zeros(n)
    for at, dur, force in pulls:
        u = np.clip((t - at) / dur, 0.0, 1.0)
        e = np.maximum(e, force * np.minimum(1.0, u * 7.0) * (1.0 - u) ** 0.8 * (u < 1.0))
    return e


def lay(n: int, x: np.ndarray, at: float) -> np.ndarray:
    out = np.zeros(n)
    i = int(at * R)
    out[i:i + len(x)] = x[: max(0, n - i)]
    return out


def tunnel(x: np.ndarray, seconds: float, amount: float, seed: int) -> np.ndarray:
    """Eco de un tubo de ladrillo: rebotes cortos que se van apagando y perdiendo brillo."""
    rng = np.random.default_rng(seed)
    n = int(R * seconds)
    tail = rng.standard_normal(n) * np.exp(-np.arange(n) / R * 5.2 / seconds)
    tail = band(tail, 140.0, 2600.0)
    tail /= np.sqrt((tail ** 2).sum())
    size = len(x) + n
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)
    dry = np.zeros(size)
    dry[: len(x)] = x
    return dry * (1.0 - amount * 0.4) + wet * amount


W = "winch/winch - Marker %s.wav"
P = "scrapes/pings and scrapes/pings and scrapes - Marker #%d.wav"
for index, (links, more, scrape, squeal, pulls) in enumerate([
        ((W % "#9", 0.80), (W % "#6", 0.72), (P % 22, 0.62), (P % 20, 0.70), [(0.05, 1.25, 0.8), (1.35, 1.35, 1.0), (2.75, 1.1, 0.7)]),
        ((W % "#8", 0.74), (W % "#7", 0.80), (P % 30, 0.52), (P % 17, 0.58), [(0.05, 1.6, 1.0), (1.75, 1.7, 0.85)])], 1):
    n = int(R * 3.9)
    e = pull(n, pulls)
    x = band(lay(n, load(*links), 0.0) * 0.55 + lay(n, load(*more), pulls[1][0]) * 0.35, 90.0, 5200.0) * (0.25 + 0.75 * e)
    x += band(lay(n, load(*scrape), 0.0) * 0.30 + lay(n, load(*squeal), pulls[1][0]) * 0.22, 260.0, 3800.0) * e
    out = tunnel(x, 1.0, 0.42, 40 + index)
    size = S.save_ogg(S.finish(out, -4.0, 0.35), os.path.join(OUT, "chain_drag_%d.ogg" % index))
    print("chain_drag_%d  %.2f s  %d bytes" % (index, len(out) / R, size))
