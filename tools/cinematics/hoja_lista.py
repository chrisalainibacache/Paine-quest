"""Dibuja la hoja de la lista (nombres a lápiz, el último es el de Isabella). Uso: python3 hoja_lista.py <salida.png>"""
import sys, os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
random.seed(3); W, Hh = 512, 376; im = Image.new("RGB", (W, Hh), (235, 229, 208)); d = ImageDraw.Draw(im)
f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fonts/JosefinSans.ttf"), 25)
for i in range(11): d.line([(0, 34 + i * 32), (W, 34 + i * 32)], fill=(170, 186, 200), width=1)
d.line([(74, 0), (74, Hh)], fill=(205, 140, 135), width=2)
for i, n in enumerate(("M. Fuentealba", "R. Soto e hijo", "J. Aguilera", "T. Cáceres", "Sra. Aguilera", "P. Donoso", "N. Riquelme", "L. Vergara", "H. Donoso", "Isabella")):
    y = 9 + i * 32 + random.randint(-1, 2); g = 60 + random.randint(0, 25); d.text((22, y), str(202 + i), font=f, fill=(g, g, g + 6)); d.text((92 + random.randint(-3, 5), y), n, font=f, fill=(g, g, g + 6))
im.filter(ImageFilter.GaussianBlur(0.5)).save(sys.argv[1])
