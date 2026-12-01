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


def grad(size, c1, c2, vertical=True):
    w, h = size
    g = Image.new("RGBA", size)
    px = g.load()
    n = h if vertical else w
    for i in range(n):
        f = i / max(n - 1, 1)
        col = tuple(int(c1[k] + (c2[k] - c1[k]) * f) for k in range(3)) + (255,)
        for j in range(w if vertical else h):
            px[(j, i) if vertical else (i, j)] = col
    return g


def masked(fill, mask):
    out = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    out.paste(fill, (0, 0), mask)
    return out


def noise(size, amount=10, seed=3):
    rnd = random.Random(seed)
    n = Image.new("L", (size[0] // 2, size[1] // 2))
    n.putdata([128 + rnd.randint(-amount, amount) for _ in range(n.size[0] * n.size[1])])
    return n.resize(size, Image.BICUBIC)


def ring_text(im, text, cx, cy, radius, fnt, fill, center_deg, span_deg, bottom=False):
    """Texto en arco, legible de izquierda a derecha: arriba (bottom=False) o abajo (bottom=True)."""
    n = len(text)
    step = span_deg / max(n - 1, 1)
    for i, ch in enumerate(text):
        if ch == " ":
            continue
        off = (i - (n - 1) / 2) * step
        ang = math.radians(center_deg + (-off if bottom else off))
        glyph = Image.new("RGBA", (int(fnt.size * 2), int(fnt.size * 2)), (0, 0, 0, 0))
        ImageDraw.Draw(glyph).text((glyph.size[0] / 2, glyph.size[1] / 2), ch, font=fnt, fill=fill, anchor="mm")
        rot = -(math.degrees(ang) - 90) if bottom else -(math.degrees(ang) + 90)
        glyph = glyph.rotate(rot, resample=Image.BICUBIC)
        im.alpha_composite(glyph, (int(cx + math.cos(ang) * radius - glyph.size[0] / 2), int(cy + math.sin(ang) * radius - glyph.size[1] / 2)))


def monogram(size):
    """Insignia: aro metálico con texto en relieve, disco oscuro con niebla, «D» con degradado y un ojo de gato ámbar."""
    s = size * 3
    c = s / 2
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    # sombra suave bajo la insignia
    sh = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse((s * 0.03, s * 0.05, s * 0.99, s * 0.99), fill=(0, 0, 0, 150))
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(s * 0.02)))
    # aro metálico: degradado diagonal claro->oscuro con bisel
    ring = grad((s, s), (246, 238, 214), (118, 104, 78))
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse((s * 0.02, s * 0.02, s * 0.98, s * 0.98), fill=255)
    im.alpha_composite(masked(ring, mask))
    # banda interior oscura donde va el texto
    band = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    bd.ellipse((s * 0.06, s * 0.06, s * 0.94, s * 0.94), fill=(30, 28, 26, 255))
    bd.ellipse((s * 0.20, s * 0.20, s * 0.80, s * 0.80), fill=(0, 0, 0, 0))
    im.alpha_composite(band)
    # hilos metálicos finos
    fd = ImageDraw.Draw(im)
    for r, w in ((0.062, 0.006), (0.195, 0.006)):
        fd.ellipse((s * r, s * r, s * (1 - r), s * (1 - r)), outline=(236, 226, 196, 255), width=int(s * w))
    # texto en arco (arriba y abajo)
    tf = font(int(s * 0.052), "Bold")
    ring_text(im, "ESTUDIO INDEPENDIENTE", c, c, s * 0.375, tf, (236, 226, 196, 255), 270, 118)
    ring_text(im, "DOC GAMES  ·  CHILE", c, c, s * 0.375, tf, (240, 170, 40, 255), 90, 96, bottom=True)
    # disco central: oscuro con niebla y viñeta
    disc = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    dm = Image.new("L", (s, s), 0)
    ImageDraw.Draw(dm).ellipse((s * 0.205, s * 0.205, s * 0.795, s * 0.795), fill=255)
    base = grad((s, s), (46, 52, 60), (14, 15, 18))
    disc.paste(base, (0, 0), dm)
    fogl = fog(Image.new("RGBA", (s, s), (0, 0, 0, 0)), 0.9)
    disc = Image.alpha_composite(disc, Image.composite(fogl, Image.new("RGBA", (s, s), (0, 0, 0, 0)), dm))
    im.alpha_composite(disc)
    # «D»: contorno (rectángulo + semicírculo) con degradado y hueco interior
    y0, y1, th = s * 0.32, s * 0.68, s * 0.082
    r = (y1 - y0) / 2
    mid = (y0 + y1) / 2
    x0 = s * 0.33
    xm = x0 + th + s * 0.025
    dmask = Image.new("L", (s, s), 0)
    md = ImageDraw.Draw(dmask)
    md.rectangle((x0, y0, xm, y1), fill=255)
    md.pieslice((xm - r, y0, xm + r, y1), -90, 90, fill=255)
    ri = r - th
    md.rectangle((x0 + th, y0 + th, xm, y1 - th), fill=0)
    md.pieslice((xm - ri, mid - ri, xm + ri, mid + ri), -90, 90, fill=0)
    letter = masked(grad((s, s), (250, 244, 224), (150, 136, 104)), dmask)
    shadow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 170), (int(s * 0.008), int(s * 0.012)), dmask)
    im.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(s * 0.006)))
    im.alpha_composite(letter)
    # ojo de gato: brillo ámbar, iris con degradado, pupila vertical y destello
    cx, cy = xm + ri * 0.10, mid
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((cx - s * 0.09, cy - s * 0.055, cx + s * 0.09, cy + s * 0.055), fill=(240, 150, 30, 190))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(s * 0.018)))
    em = Image.new("L", (s, s), 0)
    ImageDraw.Draw(em).ellipse((cx - s * 0.062, cy - s * 0.036, cx + s * 0.062, cy + s * 0.036), fill=255)
    im.alpha_composite(masked(grad((s, s), (255, 214, 96), (222, 120, 18)), em))
    ed = ImageDraw.Draw(im)
    ed.ellipse((cx - s * 0.010, cy - s * 0.036, cx + s * 0.010, cy + s * 0.036), fill=(8, 6, 4, 255))
    ed.ellipse((cx - s * 0.040, cy - s * 0.022, cx - s * 0.026, cy - s * 0.008), fill=(255, 240, 200, 255))
    # grano sutil sobre toda la insignia (aspecto de metal/impresión)
    g = noise((s, s), 9)
    gl = Image.merge("RGBA", (g, g, g, g.point(lambda v: 26)))
    alpha = im.getchannel("A")
    im = Image.alpha_composite(im, Image.composite(gl, Image.new("RGBA", (s, s), (0, 0, 0, 0)), alpha))
    return im.resize((size, size), Image.LANCZOS)


def logo(w=1600, h=640, transparent=True, bg=None):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0) if transparent else (bg or INK) + (255,))
    d = ImageDraw.Draw(im)
    badge = monogram(int(h * 0.92))
    by = (h - badge.size[1]) // 2
    big, small = font(int(h * 0.30), "Bold"), font(int(h * 0.145), "Regular")
    sp = int(h * 0.05)
    sp2 = int(h * 0.062)
    tw = max(text_width(d, "DOC", big, sp), text_width(d, "GAMES", small, sp2)) * 1.0
    gap = int(h * 0.06)
    total = badge.size[0] + gap + tw
    x = (w - total) // 2
    im.alpha_composite(badge, (int(x), by))
    tx = int(x + badge.size[0] + gap)
    # «DOC» con degradado hueso->dorado apagado
    tmask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(tmask).text((tx, h * 0.20), "", font=big, fill=255)
    cx = tx
    for chh in "DOC":
        ImageDraw.Draw(tmask).text((cx, h * 0.20), chh, font=big, fill=255)
        cx += d.textlength(chh, font=big) + sp
    fillg = grad((w, h), (250, 244, 224), (176, 158, 118))
    im.alpha_composite(masked(fillg, tmask))
    # filetes y «GAMES»
    ry = int(h * 0.585)
    d.rectangle((tx, ry, tx + tw, ry + int(h * 0.012)), fill=CRIMSON)
    spaced(d, (tx, h * 0.625), "GAMES", small, BONE, sp2)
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
ART = Image.open(os.path.join(ROOT, "assets", "ui", "title_bg.jpg")).convert("RGB")   # arte clave del juego (imagen de Chris)


def bottom_shade(im, start=0.55, strength=0.85):
    w, h = im.size
    m = Image.new("L", (w, h), 0)
    px = m.load()
    for y in range(h):
        f = max(0.0, (y / h - start) / (1 - start))
        for x in range(w):
            px[x, y] = int(255 * strength * f * f)
    black = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    black.putalpha(m)
    return Image.alpha_composite(im.convert("RGBA"), black)


def wordmark(im, text, cx, y, size, spacing_ratio=0.16, underline=True):
    d = ImageDraw.Draw(im)
    f = font(size, "Bold")
    sp = int(size * spacing_ratio)
    w = text_width(d, text, f, sp)
    x = cx - w / 2
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    spaced(ImageDraw.Draw(sh), (x + size * 0.03, y + size * 0.05), text, f, (0, 0, 0, 200), sp)
    im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(size * 0.04)))
    mask = Image.new("L", im.size, 0)
    spaced(ImageDraw.Draw(mask), (x, y), text, f, 255, sp)
    im.alpha_composite(masked(grad(im.size, (252, 246, 226), (178, 160, 120)), mask))
    if underline:
        d.rectangle((x, y + size * 1.28, x + w, y + size * 1.28 + max(3, size * 0.045)), fill=CRIMSON)
    return w


logo().save(os.path.join(OUT, "doc_games_logo.png"))
sp_ = fog(Image.new("RGBA", (1280, 720), (6, 7, 9, 255)), 0.45)
sp_ = vignette(sp_, 1.3)
lg = logo(1100, 440).resize((900, 360), Image.LANCZOS)
sp_.alpha_composite(lg, ((1280 - 900) // 2, (720 - 360) // 2))
sp_.convert("RGB").save(os.path.join(OUT, "doc_games_splash.png"))

# --- ícono de Paine: arte clave (Isabella y Leo en la vía al atardecer) + título ---
def key_icon(size, text=True):
    crop = ART.crop((1130, 30, 1130 + 770, 30 + 770)).resize((size, size), Image.LANCZOS)
    im = bottom_shade(vignette(crop.convert("RGBA"), 1.5), 0.50, 0.92)
    if text:
        wordmark(im, "PAINE", size / 2, size * 0.70, int(size * 0.17), 0.14, underline=True)
    return im

key_icon(512).convert("RGB").save(os.path.join(OUT, "icon_512.png"))
key_icon(192).convert("RGB").save(os.path.join(OUT, "icon_192.png"))
# ícono adaptativo de Android: fondo = arte; primer plano = solo el título dentro de la zona segura (66 %)
crop_bg = ART.crop((1130, 30, 1130 + 770, 30 + 770)).resize((432, 432), Image.LANCZOS)
vignette(bottom_shade(crop_bg.convert("RGBA"), 0.5, 0.85), 1.5).convert("RGB").save(os.path.join(OUT, "icon_bg_432.png"))
fgi = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
wordmark(fgi, "PAINE", 216, 432 * 0.66, int(432 * 0.105), 0.14, underline=True)
fgi.save(os.path.join(OUT, "icon_fg_432.png"))

# --- gráfico de funciones de Google Play (1024x500): arte clave + título + estudio ---
wide = ART.crop((235, 0, 235 + 1681, 821)).resize((1024, 500), Image.LANCZOS).convert("RGBA")
m = Image.new("L", (1024, 500), 0)
px = m.load()
for x in range(1024):
    f = max(0.0, 1 - x / 760)
    for y in range(500):
        px[x, y] = int(255 * 0.9 * f * f)
shade = Image.new("RGBA", (1024, 500), (0, 0, 0, 255))
shade.putalpha(m)
wide = vignette(Image.alpha_composite(wide, shade), 1.4)
wordmark(wide, "PAINE", 290, 150, 120, 0.15, underline=True)
dd = ImageDraw.Draw(wide)
tag = font(26, "Regular")
t1 = "TERROR DE SUPERVIVENCIA"
spaced(dd, (290 - text_width(dd, t1, tag, 4) / 2, 345), t1, tag, BONE, 4)
bd = monogram(84)
wide.alpha_composite(bd, (28, 500 - 84 - 22))
spaced(dd, (28 + 84 + 14, 500 - 84 - 22 + 22), "DOC GAMES", font(26, "Bold"), BONE, 5)
spaced(dd, (28 + 84 + 14, 500 - 84 - 22 + 52), "presenta", font(20, "Regular"), (200, 192, 170), 3)
wide.convert("RGB").save(os.path.join(OUT, "feature_graphic_1024x500.png"))
print("listo:", sorted(os.listdir(OUT)))
