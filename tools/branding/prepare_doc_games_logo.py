#!/usr/bin/env python3
"""Prepara el logo oficial de Doc Games (imagen elegida por Chris: assets/branding/doc_games_logo_original.jpg) para el juego:
  doc_games_logo.png    emblema recortado con transparencia (fondo oscuro fuera del escudo -> transparente, brillo suave conservado)
  doc_games_splash.png  pantalla de arranque 2400x1080 (20:9, la imagen completa centrada) con la imagen completa
Uso: python3 tools/branding/prepare_doc_games_logo.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "branding")
src = Image.open(os.path.join(OUT, "doc_games_logo_original.jpg")).convert("RGB")
W, H = src.size
# --- pantalla de arranque: imagen completa a 1280 de ancho sobre negro ---
splash = Image.new("RGB", (2400, 1080), (1, 4, 10))    # 20:9 (teléfonos): el fondo se funde con el color del borde de la imagen
s = src.resize((1920, int(1920 * H / W)), Image.LANCZOS)
fade = Image.new("L", s.size, 255)
fp = fade.load()
for x in range(120):
    v = int(255 * x / 120)
    for y in range(s.size[1]):
        fp[x, y] = v
        fp[s.size[0] - 1 - x, y] = v
splash.paste(s, ((2400 - 1920) // 2, (1080 - s.size[1]) // 2), fade)
splash.save(os.path.join(OUT, "doc_games_splash.png"))
# --- emblema recortado con transparencia ---
box = (int(W * 0.275), int(H * 0.05), int(W * 0.74), int(H * 0.95))
em = src.crop(box)
arr = np.asarray(em).astype(np.float32) / 255.0
m = arr.max(axis=2)
# fondo = zona oscura conectada con el borde del recorte (el escudo cerrado frena el relleno)
dark = Image.fromarray(((m < 0.50) * 255).astype(np.uint8))
small = dark.resize((dark.size[0] // 3, dark.size[1] // 3), Image.NEAREST)
sd = ImageDraw.Draw(small)
for pt in [(0, 0), (small.size[0] - 1, 0), (0, small.size[1] - 1), (small.size[0] - 1, small.size[1] - 1), (small.size[0] // 2, 0), (small.size[0] // 2, small.size[1] - 1)]:
    if small.getpixel(pt) == 255:
        ImageDraw.floodfill(small, pt, 128)
outside = np.asarray(small.resize(dark.size, Image.NEAREST)) == 128
outside = np.asarray(Image.fromarray((outside * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255.0
lum_alpha = np.clip((m - 0.26) / 0.40, 0, 1)                 # fuera: alfa por brillo (el resplandor se funde con el fondo)
alpha = outside * lum_alpha + (1 - outside) * 1.0             # dentro del escudo: opaco
rgb = np.where(alpha[..., None] > 0.02, np.clip(arr / np.maximum(alpha[..., None], 0.05), 0, 1), arr)
rgb = np.where((outside > 0.5)[..., None], np.clip(arr / np.maximum(lum_alpha[..., None], 0.08), 0, 1), arr)
out = np.dstack([rgb, alpha])
img = Image.fromarray((out * 255).astype(np.uint8), "RGBA")
img.thumbnail((1100, 1200), Image.LANCZOS)
img.save(os.path.join(OUT, "doc_games_logo.png"))
print("logo", img.size)
