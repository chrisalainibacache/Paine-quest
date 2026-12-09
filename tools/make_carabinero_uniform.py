#!/usr/bin/env python3
"""Textura del uniforme del carabinero (assets/characters/infected/uniform_carabinero.png): paño verde oliva oscuro con
trama, arrugas, polvo y manchas de roce. Uso: python3 tools/make_carabinero_uniform.py"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "characters", "infected", "uniform_carabinero.png")
SIZE = 512
rng = np.random.default_rng(11)


def fbm(base, octaves=5):
    total = np.zeros((SIZE, SIZE), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        n = base * 2 ** o
        g = rng.random((n + 1, n + 1)).astype(np.float32)
        total += np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC), np.float32) / 255 * amp
        norm += amp
        amp *= 0.55
    return total / norm


ys, xs = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
weave = 0.5 + 0.25 * np.sin(xs * np.pi / 2) * np.sin(ys * np.pi / 2) + 0.1 * np.sin((xs + ys) * 0.7)
base = np.array([0.15, 0.21, 0.12], np.float32)
tone = 0.75 + 0.5 * fbm(3)
creases = np.abs(fbm(6) - 0.5)
tone *= 0.85 + 0.6 * np.clip(creases * 3.0, 0, 1) * 0.5
dust = np.clip(fbm(5) * 1.6 - 0.75, 0, 1)
img = base * (tone * (0.75 + 0.4 * weave))[..., None]
img = img * (1 - 0.5 * dust[..., None]) + np.array([0.34, 0.30, 0.22], np.float32) * (0.5 * dust)[..., None]
dark = np.clip(fbm(4) * 1.5 - 0.9, 0, 1)          # manchas de suciedad/humedad
img *= (1 - 0.6 * dark)[..., None]
Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(OUT)
print("ok", OUT)
