#!/usr/bin/env python3
"""Texturas de la escopeta de caza (tools/shotgun_src/shotgun_wood.png y shotgun_steel.png): nogal con veta y acero grabado.
Uso: python3 tools/make_shotgun_textures.py && godot ... -s res://tools/build_shotgun_model.gd"""
import os
import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "shotgun_src")  # fuera del proyecto (.gdignore): el .glb lleva sus propias texturas
rng = np.random.default_rng(7)


def noise(w, h, bx, by, octaves=4):
    total = np.zeros((h, w), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        g = rng.random((by * 2 ** o + 1, bx * 2 ** o + 1)).astype(np.float32)
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        total += np.asarray(img, np.float32) / 255 * amp
        norm += amp
        amp *= 0.55
    return total / norm


def wood():
    w, h = 512, 256
    # veta: ruido muy estirado a lo largo (eje x = largo del arma) + anillos suaves
    grain = noise(w, h, 3, 24, 5)
    rings = 0.5 + 0.5 * np.sin((np.linspace(0, 1, h)[:, None] * 26 + grain * 5) * np.pi)
    tone = 0.55 * grain + 0.45 * rings
    dark = np.array([0.16, 0.07, 0.03], np.float32)
    light = np.array([0.46, 0.23, 0.10], np.float32)
    img = dark + (light - dark) * tone[..., None]
    # poros finos
    pores = noise(w, h, 90, 8, 1)
    img *= (0.88 + 0.2 * pores)[..., None]
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "shotgun_wood.png"))


def steel():
    w, h = 512, 256
    base = np.array([0.62, 0.64, 0.68], np.float32)
    img = np.tile(base, (h, w, 1)) * (0.9 + 0.15 * noise(w, h, 40, 20, 2))[..., None]
    # grabado: espirales y roleos oscuros a ambos lados + marco
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    engr = np.zeros((h, w), np.float32)
    for cx, cy in ((130, 128), (310, 128), (430, 100)):
        dx, dy = xx - cx, yy - cy
        r = np.sqrt(dx ** 2 + dy ** 2) + 1e-3
        a = np.arctan2(dy, dx)
        spiral = np.abs(np.sin(r * 0.28 - a * 2.0))
        engr = np.maximum(engr, (1 - np.clip(spiral * 3.2, 0, 1)) * (r < 95))
    frame = ((np.abs(yy - 14) < 2) | (np.abs(yy - h + 14) < 2) | (np.abs(xx - 14) < 2) | (np.abs(xx - w + 14) < 2)).astype(np.float32)
    engr = np.clip(engr + frame, 0, 1)
    img *= (1 - 0.55 * engr)[..., None]
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)).save(os.path.join(OUT, "shotgun_steel.png"))


wood()
steel()
print("ok")
