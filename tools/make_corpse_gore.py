#!/usr/bin/env python3
"""Genera las texturas de heridas del carabinero (assets/characters/infected/gore/corpse_*.png).

Son decales de 512 px con alfa: mordida (carne desgarrada con marcas de dientes), chorreras, charco/salpicadura
y rostro de infectado (ojeras, venas, sangre en boca y nariz). Todo con ruido procedural: se puede cambiar la
semilla y regenerar. Uso: python3 tools/make_corpse_gore.py
"""
import os
import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "characters", "infected", "gore")
# Las texturas sueltas quedan fuera del proyecto (carpeta con .gdignore): el juego solo usa el atlas.
SRC = os.path.join(os.path.dirname(__file__), "corpse_gore_src")
SIZE = 512


def fbm(rng, size=SIZE, octaves=5, base=4, persistence=0.55):
    """Ruido fractal 0..1 (suma de rejillas aleatorias suavizadas)."""
    total = np.zeros((size, size), np.float32)
    amp = 1.0
    norm = 0.0
    for o in range(octaves):
        n = base * (2 ** o)
        grid = rng.random((n + 1, n + 1)).astype(np.float32)
        img = Image.fromarray((grid * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
        total += np.asarray(img, np.float32) / 255.0 * amp
        norm += amp
        amp *= persistence
    return total / norm


def blur(a, radius):
    img = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255.0


def coords(size=SIZE):
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32)
    return (xs - size / 2) / (size / 2), (ys - size / 2) / (size / 2)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def save(name, rgb, alpha):
    arr = np.dstack([np.clip(rgb, 0, 1), np.clip(alpha, 0, 1)])
    Image.fromarray((arr * 255).astype(np.uint8), "RGBA").save(os.path.join(SRC, name))
    print("ok", name)


def blood_color(depth, wet):
    """Color de sangre: rojo vivo en el borde, casi negro en lo profundo; `wet` aclara un reflejo."""
    dark = np.array([0.10, 0.005, 0.01], np.float32)
    mid = np.array([0.42, 0.02, 0.03], np.float32)
    bright = np.array([0.66, 0.06, 0.06], np.float32)
    d = depth[..., None]
    col = dark * d + mid * (1 - d)
    col = col * (1 - 0.35 * wet[..., None]) + bright * 0.35 * wet[..., None]
    return col


def bite(seed):
    """Mordida: carne desgarrada, anillo amoratado, marcas de dientes en arco y goteos hacia abajo (+V)."""
    rng = np.random.default_rng(seed)
    x, y = coords()
    warp = (fbm(rng, base=3) - 0.5) * 0.55
    warp2 = (fbm(rng, base=5) - 0.5) * 0.35
    r = np.sqrt((x * 1.15 + warp) ** 2 + (y * 0.85 + warp2) ** 2)
    wound = 1 - smoothstep(0.26, 0.34, r)
    core = 1 - smoothstep(0.08, 0.26, r)
    # bordes de piel levantada: aro más claro alrededor de la herida
    flap = smoothstep(0.30, 0.34, r) * (1 - smoothstep(0.34, 0.44, r))
    bruise = (1 - smoothstep(0.30, 0.78 + 0.1 * (fbm(rng, base=4) - 0.5), r)) * 0.8
    # dientes: puntitos en dos arcos
    teeth = np.zeros_like(r)
    for arc, rad in ((0, 0.46), (1, 0.50)):
        for k in range(11):
            ang = np.pi * (0.1 + 0.8 * k / 10) + (np.pi if arc else 0) + rng.normal(0, 0.04)
            cx, cy = rad * np.cos(ang), rad * np.sin(ang) * 0.8
            teeth += np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / 0.0007)
    teeth = np.clip(teeth, 0, 1)
    # goteos
    drips = np.zeros_like(r)
    for _ in range(5):
        cx = rng.uniform(-0.22, 0.22)
        length = rng.uniform(0.25, 0.62)
        width = rng.uniform(0.018, 0.04)
        top = 0.12
        inside = (y > top) & (y < top + length)
        shape = np.exp(-((x - cx - 0.02 * np.sin(y * 9)) ** 2) / (width ** 2)) * inside
        shape *= 1 - 0.5 * ((y - top) / length)
        tip = np.exp(-((x - cx) ** 2 + (y - top - length) ** 2) / (width * 2.2) ** 2)
        drips = np.maximum(drips, np.maximum(shape, tip))
    depth = np.clip(core + 0.35 * fbm(rng, base=8) * wound, 0, 1)
    wet = np.clip(fbm(rng, base=10) * 1.4 - 0.6, 0, 1) * wound
    rgb = blood_color(depth, wet)
    # carne: tonos rosados en el borde de la herida
    flesh = np.array([0.52, 0.16, 0.14], np.float32)
    rgb = rgb * (1 - 0.55 * flap[..., None]) + flesh * 0.55 * flap[..., None]
    bruise_col = np.array([0.30, 0.12, 0.22], np.float32)
    rgb = np.where((bruise > 0.02)[..., None] & (wound[..., None] < 0.5), bruise_col, rgb)
    rgb = rgb * (1 - 0.7 * teeth[..., None]) + np.array([0.18, 0.01, 0.02], np.float32) * 0.7 * teeth[..., None]
    rgb = np.where((drips > 0.1)[..., None], blood_color(0.35 + 0.4 * drips, wet * 0 + 0.3 * drips), rgb)
    alpha = np.maximum.reduce([wound, flap * 0.95, bruise * 0.45, teeth * 0.85, drips * 0.95])
    alpha *= smoothstep(1.0, 0.7, np.sqrt(x ** 2 + y ** 2))
    save("corpse_bite_%d.png" % seed, rgb, alpha)


def streak(seed):
    """Chorreras largas de sangre (vertical, +V = hacia abajo)."""
    rng = np.random.default_rng(seed)
    x, y = coords()
    alpha = np.zeros_like(x)
    depth = np.zeros_like(x)
    for _ in range(rng.integers(6, 10)):
        cx = rng.uniform(-0.7, 0.7)
        top = rng.uniform(-0.95, -0.4)
        length = rng.uniform(0.5, 1.5)
        width = rng.uniform(0.022, 0.07)
        wobble = rng.uniform(0.01, 0.04)
        inside = ((y > top) & (y < top + length)).astype(np.float32)
        body = np.exp(-((x - cx - wobble * np.sin(y * 7 + cx * 20)) ** 2) / (width ** 2)) * inside
        body *= 1 - 0.55 * np.clip((y - top) / length, 0, 1)
        drop = np.exp(-((x - cx) ** 2 + ((y - top - length) * 0.8) ** 2) / (width * 1.8) ** 2)
        s = np.maximum(body, drop)
        alpha = np.maximum(alpha, s * rng.uniform(0.7, 1.0))
        depth = np.maximum(depth, s * rng.uniform(0.3, 0.8))
    wet = np.clip(fbm(rng, base=12) * 1.5 - 0.7, 0, 1)
    rgb = blood_color(depth, wet * (alpha > 0.1))
    save("corpse_streak_%d.png" % seed, rgb, alpha)


def splat(seed):
    """Salpicadura grande orgánica con gotas (para pecho, pared y suelo)."""
    rng = np.random.default_rng(seed)
    x, y = coords()
    n1 = fbm(rng, base=3)
    n2 = fbm(rng, base=7)
    r = np.sqrt(x ** 2 + y ** 2)
    ang = np.arctan2(y, x)
    spikes = 0.5 + 0.5 * np.sin(ang * rng.integers(7, 12) + n1 * 6)
    blob = 1 - smoothstep(0.30 + 0.12 * spikes * n2, 0.42 + 0.22 * spikes * n2, r + 0.2 * (n1 - 0.5))
    drops = np.zeros_like(r)
    for _ in range(140):
        a = rng.uniform(0, 2 * np.pi)
        d = rng.uniform(0.4, 0.95) ** 1.2
        rad = rng.uniform(0.006, 0.03) * (1.2 - d)
        cx, cy = d * np.cos(a), d * np.sin(a)
        drops = np.maximum(drops, np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / rad ** 2))
    alpha = np.maximum(blob, drops * 0.9)
    depth = np.clip(blob * 0.6 + 0.3 * n2, 0, 1)
    wet = np.clip(fbm(rng, base=9) * 1.4 - 0.55, 0, 1) * blob
    rgb = blood_color(depth, wet)
    alpha *= smoothstep(1.0, 0.75, r)
    save("corpse_splat_%d.png" % seed, rgb, alpha)


def face(seed):
    """Rostro de infectado, de frente: piel necrótica con manchas verdosas, ojeras negras, ojos lechosos inyectados,
    lágrimas de sangre, red de venas, herida en la mejilla, labios rotos, dientes y sangre en nariz, boca y mentón."""
    rng = np.random.default_rng(seed)
    x, y = coords()
    alpha = np.zeros_like(x)
    rgb = np.zeros((SIZE, SIZE, 3), np.float32)

    def paint(mask, color, strength):
        nonlocal alpha, rgb
        m = np.clip(mask * strength, 0, 1)
        rgb = rgb * (1 - m[..., None]) + np.array(color, np.float32) * m[..., None]
        alpha = np.maximum(alpha, m)

    oval = 1 - smoothstep(0.55, 0.95, np.sqrt(x ** 2 + (y * 0.8) ** 2))
    # necrosis: manchones verdes, amarillentos y morados sobre la piel
    patches = np.clip(fbm(rng, base=4) * 1.6 - 0.55, 0, 1) * oval
    paint(patches, (0.24, 0.30, 0.17), 0.85)
    paint(np.clip(fbm(rng, base=6) * 1.5 - 0.8, 0, 1) * oval, (0.34, 0.20, 0.30), 0.5)
    # mejillas hundidas y sienes oscuras
    for sx in (-1, 1):
        paint(np.exp(-(((x - sx * 0.44) ** 2) / 0.02 + ((y - 0.28) ** 2) / 0.05)), (0.09, 0.06, 0.08), 0.5)
        paint(np.exp(-(((x - sx * 0.55) ** 2) / 0.015 + ((y + 0.1) ** 2) / 0.08)), (0.12, 0.08, 0.1), 0.4)
    # cuencas y ojos
    for sx in (-1, 1):
        ex, ey = sx * 0.30, -0.12
        paint(np.exp(-(((x - ex) ** 2) / 0.034 + ((y - ey) ** 2) / 0.019)), (0.04, 0.01, 0.03), 0.95)
        paint(np.exp(-(((x - ex) ** 2) / 0.06 + ((y - ey - 0.03) ** 2) / 0.04)), (0.26, 0.09, 0.19), 0.5)
        paint(np.exp(-(((x - ex) ** 2) / 0.0075 + ((y - ey) ** 2) / 0.0035)), (0.80, 0.78, 0.60), 0.95)   # esclera lechosa
        paint(np.exp(-(((x - ex) ** 2) / 0.0016 + ((y - ey) ** 2) / 0.0016)), (0.20, 0.17, 0.12), 0.9)   # iris velado
        paint(np.exp(-(((x - ex) ** 2) / 0.0004 + ((y - ey) ** 2) / 0.0004)), (0.03, 0.03, 0.03), 0.95)  # pupila
        for _ in range(9):
            a = rng.uniform(0, 2 * np.pi)
            for t in np.linspace(0.05, 0.18, 22):
                px, py = ex + t * np.cos(a) * 1.5, ey + t * np.sin(a)
                paint(np.exp(-(((x - px) ** 2 + (y - py) ** 2) / 0.00005)), (0.55, 0.05, 0.06), 0.7)
        # lágrima de sangre que baja por la mejilla
        px = ex + sx * 0.02
        for t in np.linspace(0, 0.55, 60):
            px += rng.normal(0, 0.003)
            width = 0.011 * (1 - 0.5 * t / 0.55)
            paint(np.exp(-(((x - px) ** 2) / width ** 2 + ((y - ey - 0.05 - t) ** 2) / 0.0006)), (0.30, 0.01, 0.02), 0.85)
    # red de venas
    for _ in range(40):
        px, py = rng.uniform(-0.65, 0.65), rng.uniform(-0.75, 0.55)
        a = rng.uniform(0, 2 * np.pi)
        for t in range(34):
            a += rng.normal(0, 0.28)
            px += 0.012 * np.cos(a)
            py += 0.012 * np.sin(a)
            paint(np.exp(-(((x - px) ** 2 + (y - py) ** 2) / 0.00004)), (0.20, 0.14, 0.32), 0.6)
    # herida abierta en la mejilla izquierda del rostro (derecha de la imagen)
    r = np.sqrt(((x - 0.40) * 1.3) ** 2 + ((y - 0.28) * 0.9) ** 2) + (fbm(rng, base=7) - 0.5) * 0.09
    gash = 1 - smoothstep(0.08, 0.12, r)
    paint(gash, (0.36, 0.03, 0.04), 1.0)
    paint(1 - smoothstep(0.0, 0.07, r), (0.08, 0.0, 0.01), 1.0)
    paint((1 - smoothstep(0.12, 0.2, r)) * (r > 0.1), (0.30, 0.10, 0.12), 0.55)
    # nariz, boca desgarrada, dientes, mentón
    for sx in (-0.05, 0.05):
        paint(np.exp(-(((x - sx) ** 2) / 0.0008 + ((y - 0.12) ** 2) / 0.003)), (0.05, 0.0, 0.01), 0.7)
    paint(np.exp(-(((x - 0.04) ** 2) / 0.0006)) * ((y > 0.12) & (y < 0.62)), (0.30, 0.01, 0.02), 0.9)
    mouth = np.exp(-(((x) ** 2) / 0.05 + ((y - 0.40) ** 2) / 0.004))
    paint(mouth, (0.06, 0.0, 0.01), 0.97)
    paint(np.exp(-(((x) ** 2) / 0.06 + ((y - 0.36) ** 2) / 0.0007)), (0.45, 0.10, 0.12), 0.8)     # labio agrietado
    for k in range(11):
        tx = -0.2 + k * 0.04
        paint(np.exp(-(((x - tx) ** 2) / 0.00022 + ((y - 0.383) ** 2) / 0.0007)), (0.72, 0.66, 0.46), 0.85)
        paint(np.exp(-(((x - tx) ** 2) / 0.00022 + ((y - 0.43) ** 2) / 0.0005)), (0.62, 0.55, 0.40), 0.7)
    paint(np.exp(-(((x - 0.02) ** 2) / 0.025 + ((y - 0.64) ** 2) / 0.025)), (0.32, 0.01, 0.02), 0.85)
    alpha *= 1 - smoothstep(0.78, 1.0, np.sqrt(x ** 2 + y ** 2))
    save("corpse_face.png", rgb, alpha)


ATLAS_CELLS = ["corpse_bite_1", "corpse_bite_2", "corpse_bite_3", "corpse_face",
               "corpse_streak_1", "corpse_streak_2", "corpse_splat_1", "corpse_splat_2"]


def atlas():
    """Junta todas las texturas en una (4x2 celdas): el shader de sangre las lee de ahí (corpse_blood.gdshader)."""
    sheet = Image.new("RGBA", (SIZE * 4, SIZE * 2), (0, 0, 0, 0))
    for i, name in enumerate(ATLAS_CELLS):
        cell = Image.open(os.path.join(SRC, name + ".png")).convert("RGBA")
        sheet.paste(cell, ((i % 4) * SIZE, (i // 4) * SIZE))
    sheet.save(os.path.join(OUT, "corpse_atlas.png"))
    print("ok corpse_atlas.png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(SRC, exist_ok=True)
    open(os.path.join(SRC, ".gdignore"), "w").close()
    for s in (1, 2, 3):
        bite(s)
    for s in (1, 2):
        streak(s)
    for s in (1, 2):
        splat(s)
    face(1)
    atlas()
