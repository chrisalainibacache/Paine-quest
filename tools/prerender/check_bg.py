#!/usr/bin/env python3
"""Revisión automática de los fondos renderizados de una sala: falla si alguna imagen está casi negra, quemada o vacía.
Uso: python3 tools/prerender/check_bg.py assets/backgrounds/<sala>  (código 0 = bien)"""
import glob, sys
import numpy as np
from PIL import Image

folder = sys.argv[1]
files = sorted(glob.glob(folder + "/*.png"))
if not files:
    print("sin imágenes"); sys.exit(1)
for f in files:
    a = np.asarray(Image.open(f).convert("L").resize((420, 180)), dtype=np.float32)
    mean, std = a.mean(), a.std()
    black = (a < 6).mean()
    white = (a > 250).mean()
    if mean < 18 or mean > 205 or std < 12 or black > 0.6 or white > 0.35:
        print("MAL %s media=%.0f desv=%.0f negro=%.2f blanco=%.2f" % (f, mean, std, black, white)); sys.exit(1)
print("ok", len(files))
