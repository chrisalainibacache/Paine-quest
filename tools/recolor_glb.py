#!/usr/bin/env python3
"""Crea una variante de un .glb cambiando el color de una prenda en su textura base (embebida).
Cambia el matiz de los píxeles cuyo matiz esté en [lo, hi] (grados) a `to`, y escala saturación/brillo.
Uso: python3 tools/recolor_glb.py origen.glb destino.glb --lo 190 --hi 260 --to 48 [--sat 1.0] [--val 1.0]"""
import colorsys, io, json, struct, sys
from PIL import Image

def recolor(src, dst, lo, hi, to, sat, val):
    data = open(src, "rb").read()
    jlen, _ = struct.unpack("<II", data[12:20]); js = json.loads(data[20:20 + jlen])
    off = 20 + jlen; blen, _ = struct.unpack("<II", data[off:off + 8]); blob = bytearray(data[off + 8:off + 8 + blen])
    mat = js["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    img_i = js["textures"][mat]["source"]; view = js["bufferViews"][js["images"][img_i]["bufferView"]]
    o, n = view.get("byteOffset", 0), view["byteLength"]
    im = Image.open(io.BytesIO(bytes(blob[o:o + n]))).convert("RGBA"); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if lo <= h * 360 <= hi and s > 0.18:
                h = to / 360; s = min(1.0, s * sat); v = min(1.0, v * val)
                r, g, b = (int(c * 255) for c in colorsys.hsv_to_rgb(h, s, v)); px[x, y] = (r, g, b, a)
    buf = io.BytesIO(); im.save(buf, "PNG", optimize=True); new = buf.getvalue()
    # Se reconstruye el binario con la imagen nueva (cambia de tamaño).
    out = bytearray(); views = []
    for i, v in enumerate(js["bufferViews"]):
        chunk = bytes(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]) if v is not view else new
        while len(out) % 4: out += b"\0"
        nv = dict(v); nv["byteOffset"] = len(out); nv["byteLength"] = len(chunk); views.append(nv); out += chunk
    while len(out) % 4: out += b"\0"
    js["bufferViews"] = views; js["buffers"][0]["byteLength"] = len(out)
    j = json.dumps(js, separators=(",", ":")).encode()
    while len(j) % 4: j += b" "
    open(dst, "wb").write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(out)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(out), 0x004E4942) + bytes(out))

if __name__ == "__main__":
    a = sys.argv[1:]
    opt = {k: float(a[a.index("--" + k) + 1]) for k in ("lo", "hi", "to", "sat", "val") if "--" + k in a}
    recolor(a[0], a[1], opt["lo"], opt["hi"], opt["to"], opt.get("sat", 1.0), opt.get("val", 1.0)); print("ok", a[1])
