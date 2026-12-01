#!/usr/bin/env python3
"""Genera la identidad de Doc Games y el ícono de Paine (todo dibujado por código, sin recursos de terceros; usa Josefin Sans, OFL).
Salidas en assets/branding/: doc_games_logo.png (con transparencia), doc_games_splash.png (1280x720), icon_512.png, icon_192.png,
icon_fg_432.png, icon_bg_432.png (ícono adaptativo de Android), feature_graphic_1024x500.png.  Uso: python3 tools/branding/make_branding.py"""
import math, os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(ROOT, "assets", "branding")
FONT = os.path.join(ROOT, "assets", "fonts", "JosefinSans.ttf")
INK, BONE, CRIMSON, AMBER = (20, 22, 26), (232, 226, 208), (176, 38, 46), (240, 170, 40)
os.makedirs(OUT, exist_ok=True)


def font(size, weight="Bold"):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_name(weight)
    except Exception:
        pass
    return f


def spaced(d, xy, text, fnt, fill, spacing):
    x, y = xy
    for ch in text:
        d.text((x, y), ch, font=fnt, fill=fill)
        x += d.textlength(ch, font=fnt) + spacing
    return x


def text_width(d, text, fnt, spacing):
    return sum(d.textlength(c, font=fnt) + spacing for c in text) - spacing


def monogram(size):
    """Insignia: círculo oscuro con aro hueso, una «D» gruesa y un ojo ámbar (guiño a Leo)."""
    s = size * 4
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, s - 1, s - 1), fill=BONE)
    d.ellipse((s * 0.035, s * 0.035, s * 0.965, s * 0.965), fill=INK)
    d.ellipse((s * 0.075, s * 0.075, s * 0.925, s * 0.925), outline=BONE, width=int(s * 0.012))
    # «D» hecha con formas: contorno (rectángulo + semicírculo) y hueco interior
    y0, y1, th = s * 0.26, s * 0.74, s * 0.105
    r = (y1 - y0) / 2
    mid = (y0 + y1) / 2
    x0 = s * 0.27
    xm = x0 + th + s * 0.03
    d.rectangle((x0, y0, xm, y1), fill=BONE)
    d.pieslice((xm - r, y0, xm + r, y1), -90, 90, fill=BONE)
    ri = r - th
    d.rectangle((x0 + th, y0 + th, xm, y1 - th), fill=INK)
    d.pieslice((xm - ri, mid - ri, xm + ri, mid + ri), -90, 90, fill=INK)
    # ojo ámbar con pupila vertical, dentro del hueco de la «D»
    cx, cy = xm + ri * 0.12, mid
    eye = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ed = ImageDraw.Draw(eye)
    ed.ellipse((cx - s * 0.07, cy - s * 0.042, cx + s * 0.07, cy + s * 0.042), fill=AMBER)
    ed.ellipse((cx - s * 0.011, cy - s * 0.042, cx + s * 0.011, cy + s * 0.042), fill=INK)
    im = Image.alpha_composite(im, eye)
    return im.resize((size, size), Image.LANCZOS)


def logo(w=1600, h=640, transparent=True, bg=None):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0) if transparent else (bg or INK) + (255,))
    d = ImageDraw.Draw(im)
    badge = monogram(int(h * 0.78))
    by = (h - badge.size[1]) // 2
    big, small = font(int(h * 0.36), "Bold"), font(int(h * 0.22), "Regular")
    sp = int(h * 0.04)
    tw = max(text_width(d, "DOC", big, sp), text_width(d, "GAMES", small, int(h * 0.075)))
    total = badge.size[0] + int(h * 0.09) + tw
    x = (w - total) // 2
    im.alpha_composite(badge, (int(x), by))
    tx = x + badge.size[0] + int(h * 0.09)
    spaced(d, (tx, h * 0.17), "DOC", big, BONE, sp)
    d.rectangle((tx, h * 0.585, tx + tw * 0.28, h * 0.60), fill=CRIMSON)
    spaced(d, (tx, h * 0.62), "GAMES", small, BONE, int(h * 0.075))
    return im


def fog(im, strength=0.35):
    w, h = im.size
    rnd = random.Random(7)
    layer = Image.new("L", (w // 8, h // 8), 0)
    px = layer.load()
    for yy in range(h // 8):
        for xx in range(w // 8):
            px[xx, yy] = int(255 * strength * (0.5 + 0.5 * math.sin(xx * 0.09 + rnd.random() * 0.4) * math.cos(yy * 0.12)))
    layer = layer.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(18))
    tint = Image.new("RGBA", (w, h), (70, 80, 92, 255))
    tint.putalpha(layer.point(lambda v: int(v * 0.5)))
    return Image.alpha_composite(im.convert("RGBA"), tint)


def vignette(im, power=1.6):
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    px = mask.load()
    for yy in range(h):
        for xx in range(w):
            dx, dy = (xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2)
            px[xx, yy] = int(255 * min(1.0, (dx * dx + dy * dy) ** (power / 2) * 0.62))
    black = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    black.putalpha(mask)
    return Image.alpha_composite(im.convert("RGBA"), black)


def cat_eyes(im, cx, cy, gap, scale):
    """Dos ojos de gato ámbar con brillo, en la oscuridad (ícono del juego: Leo vigila)."""
    glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for sx in (-1, 1):
        ex = cx + sx * gap
        gd.ellipse((ex - scale * 1.5, cy - scale * 0.9, ex + scale * 1.5, cy + scale * 0.9), fill=(240, 150, 30, 140))
    glow = glow.filter(ImageFilter.GaussianBlur(scale * 0.7))
    im = Image.alpha_composite(im, glow)
    d = ImageDraw.Draw(im)
    for sx in (-1, 1):
        ex = cx + sx * gap
        # almendra: dos arcos
        pts = []
        for t in range(0, 181, 6):
            a = math.radians(t)
            pts.append((ex + math.cos(a) * scale * (-sx if False else 1), cy - math.sin(a) * scale * 0.45))
        for t in range(180, 361, 6):
            a = math.radians(t)
            pts.append((ex + math.cos(a) * scale, cy - math.sin(a) * scale * 0.45))
        d.polygon(pts, fill=AMBER)
        d.ellipse((ex - scale * 0.13, cy - scale * 0.45, ex + scale * 0.13, cy + scale * 0.45), fill=(10, 8, 6))
        d.ellipse((ex - scale * 0.55, cy - scale * 0.28, ex - scale * 0.38, cy - scale * 0.11), fill=(255, 235, 190))
    return im


def icon_art(size, safe=1.0, with_bg=True):
    s = size
    im = Image.new("RGBA", (s, s), INK + (255,) if with_bg else (0, 0, 0, 0))
    if with_bg:
        im = fog(im, 0.55)
        im = vignette(im)
    im = cat_eyes(im, s * 0.5, s * 0.42, s * 0.17 * safe, s * 0.115 * safe)
    d = ImageDraw.Draw(im)
    f = font(int(s * 0.19 * safe), "Bold")
    sp = int(s * 0.03 * safe)
    w = text_width(d, "PAINE", f, sp)
    spaced(d, ((s - w) / 2, s * (0.60 if safe == 1.0 else 0.575)), "PAINE", f, BONE, sp)
    d.rectangle(((s - w) / 2, s * (0.60 if safe == 1.0 else 0.575) + s * 0.205 * safe, (s - w) / 2 + w, s * (0.60 if safe == 1.0 else 0.575) + s * 0.215 * safe), fill=CRIMSON)
    return im


# --- logo, pantalla de arranque ---
logo().save(os.path.join(OUT, "doc_games_logo.png"))
sp = Image.new("RGBA", (1280, 720), (0, 0, 0, 255))
lg = logo(1100, 440).resize((880, 352), Image.LANCZOS)
sp.alpha_composite(lg, ((1280 - 880) // 2, (720 - 352) // 2 - 10))
sp.convert("RGB").save(os.path.join(OUT, "doc_games_splash.png"))
# --- íconos ---
icon_art(512).convert("RGB").save(os.path.join(OUT, "icon_512.png"))
icon_art(192).convert("RGB").save(os.path.join(OUT, "icon_192.png"))
icon_art(432, safe=0.66, with_bg=False).save(os.path.join(OUT, "icon_fg_432.png"))
bg = fog(Image.new("RGBA", (432, 432), INK + (255,)), 0.55)
vignette(bg).convert("RGB").save(os.path.join(OUT, "icon_bg_432.png"))
# --- gráfico de funciones de Google Play (1024x500) ---
fg = Image.new("RGBA", (1024, 500), INK + (255,))
fg = vignette(fog(fg, 0.5), 1.4)
fg = cat_eyes(fg, 512, 175, 100, 66)
d = ImageDraw.Draw(fg)
big = font(130, "Bold")
w = text_width(d, "PAINE", big, 18)
spaced(d, ((1024 - w) / 2, 250), "PAINE", big, BONE, 18)
d.rectangle(((1024 - w) / 2, 400, (1024 - w) / 2 + w, 408), fill=CRIMSON)
small = font(34, "Regular")
t = "SURVIVAL HORROR  ·  CÁMARAS FIJAS"
w2 = text_width(d, t, small, 6)
spaced(d, ((1024 - w2) / 2, 430), t, small, BONE, 6)
fg.convert("RGB").save(os.path.join(OUT, "feature_graphic_1024x500.png"))
print("listo:", sorted(os.listdir(OUT)))
