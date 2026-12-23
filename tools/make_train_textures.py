#!/usr/bin/env python3
"""Pintura gastada y fierro de los trenes, a partir del óxido, el estuco y el metal que ya trae el juego (ambientCG, CC0): planchas remachadas con la
pintura saltada, óxido que chorrea y grasa en los bogies. Todas calzan al repetirse.
Uso: python3 tools/make_train_textures.py   (deja textures/<n>.png y textures_modern/<n>_color|normal|rough.jpg)"""
import os
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets/environment")
N = 1024
src = lambda n: np.asarray(Image.open(f"{ROOT}/textures_modern/{n}.jpg").convert("RGB").resize((N, N), Image.LANCZOS)).astype(float) / 255
fy, fx = np.meshgrid(np.fft.fftfreq(N) * N, np.fft.fftfreq(N) * N, indexing="ij")


def noise(seed, k, slope=1.6, sx=1.0, sy=1.0):
    """ruido que se repite sin costura; k: ciclos por mosaico donde empieza a caer; sx, sy lo estiran."""
    f = np.hypot(fx * sx, fy * sy); s = np.fft.fft2(np.random.RandomState(seed).normal(size=(N, N))) / (1 + (f / k) ** 2) ** slope
    s[0, 0] = 0; n = np.fft.ifft2(s).real; return n / n.std()


def step(a, x, w): return np.clip((x - a) / w, 0, 1)
def lum(a): return a @ np.array([.3, .59, .11])
def blur_down(m, n=170):
    """el óxido chorrea: en el juego la textura crece hacia arriba, así que hacia el suelo es hacia la fila 0."""
    out = np.zeros_like(m); cur = m.copy()
    for i in range(n): cur = np.roll(cur, -1, 0) * .982; out = np.maximum(out, cur)
    return out


rust = src("rust_color"); rl = lum(rust); rn = (rl - rl.mean()) / rl.std(); yy, xx = np.mgrid[0:N, 0:N]
d1 = lambda x, n: np.abs((x + n / 2) % n - n / 2)   # distancia al múltiplo más cercano
SEAM = np.minimum(d1(xx, N), d1(yy, N)); R = N // 14
rx = np.minimum(np.hypot(d1(xx - 26, N), d1(yy - R // 2, R)), np.hypot(d1(xx + 26, N), d1(yy - R // 2, R))); RIVET = np.minimum(rx, np.hypot(d1(yy - 26, N), d1(xx - R // 2, R)))


def save(name, col, height, rough, nrm=2.2):
    col = np.clip(col, 0, 1); Image.fromarray((col * 255).astype("u1")).save(f"{ROOT}/textures_modern/{name}_color.jpg", quality=88, optimize=True)
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * nrm; gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * nrm; n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype("u1")).resize((512, 512), Image.LANCZOS).save(f"{ROOT}/textures_modern/{name}_normal.jpg", quality=88, optimize=True)
    Image.fromarray((np.clip(rough, 0, 1) * 255).astype("u1")).resize((256, 256), Image.LANCZOS).save(f"{ROOT}/textures_modern/{name}_rough.jpg", quality=88, optimize=True)
    Image.fromarray((col * 255).astype("u1")).resize((512, 512), Image.LANCZOS).save(f"{ROOT}/textures/{name}.png", optimize=True)


def paint(name, color, seed, worn=1.0):
    c = np.array(color); edge = np.exp(-SEAM / 26.) * .9 + np.exp(-RIVET / 9.) * .7
    f = noise(seed, 5) * .75 + noise(seed + 1, 40, 1.1) * .55 + rn * .30 + edge * 1.1; cut = np.quantile(f, 1 - .085 * worn); chip = step(cut, f, .10); rim = step(cut - .28, f, .10) * (1 - chip)
    drip = blur_down(chip * (noise(seed + 2, 60, 1.0, 1, .1) > .2)) * (1 - chip); drip = drip * np.clip(.75 + .3 * noise(seed + 3, 90, 1.0, 1, .04), 0, 1.3)
    fade = 1 + .10 * noise(seed + 4, 3) + .05 * noise(seed + 5, 120, .9) + .07 * noise(seed + 6, 70, 1.0, 1, .05); col = c[None, None] * np.clip(fade, .55, 1.5)[..., None]
    scr = (np.abs(noise(seed + 7, 160, 1.2, .06, 1)) > 3.0) | (np.abs(noise(seed + 8, 160, 1.2, .10, .9)) > 3.1); col = np.where(scr[..., None], col * 1.35 + .03, col)
    col = col * (1 - rim[..., None] * .45) + rim[..., None] * .45 * (c * .55 + .16); col = col * (1 - np.clip(drip, 0, 1)[..., None] * .72) + np.clip(drip, 0, 1)[..., None] * .72 * np.array([.30, .155, .075])
    iron = rust * 1.25 + .015; col = col * (1 - chip[..., None]) + iron * chip[..., None]
    seam = np.exp(-(SEAM / 2.6) ** 2); col *= (1 - .72 * seam)[..., None]; col *= (1 - .35 * np.exp(-((RIVET - 9) / 3.) ** 2))[..., None]; col = np.where((RIVET < 7)[..., None], col * 1.16, col)
    h = -.55 * chip + .10 * rl * chip - 1.0 * seam + 1.1 * np.sqrt(np.clip(1 - (RIVET / 8.) ** 2, 0, 1)) + .5 * noise(seed + 9, 2.2, 2.2) * .8
    save(name, col, h, .42 + .45 * np.maximum(chip, drip * .7) + .05 * noise(seed + 4, 3))


def iron(name, seed):
    """fierro de bogie: grasa negra, polvo de freno y óxido en los bordes."""
    g = lum(src("concrete_color")); g = (g - g.mean()) / g.std(); m = step(-.1, noise(seed, 6) * .8 + rn * .5, .9)[..., None]; base = np.array([.155, .150, .145]) * (1 + .13 * g + .16 * noise(seed + 1, 50, 1.0) + .12 * noise(seed + 2, 4))[..., None]
    col = base * (1 - m * .62) + (rust * .95 + .02) * m * .62; oil = step(1.1, noise(seed + 3, 5), .5)[..., None]; col = col * (1 - .62 * oil); drip = step(1.3, noise(seed + 4, 80, 1., 1, .05), .8)[..., None]; col = col * (1 - .35 * drip)
    pit = np.clip(-rn, 0, 3) * .10 + .14 * g + .12 * noise(seed + 5, 90, 1.0); save(name, col, pit, .80 - .42 * oil[..., 0], 1.5)


paint("train_paint_blue", (.150, .215, .350), 11)
paint("train_paint_red", (.420, .118, .085), 29)
iron("train_iron", 47)
