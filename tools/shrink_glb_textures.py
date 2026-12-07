#!/usr/bin/env python3
"""Reduce las texturas PNG incrustadas de un .glb a un tamaño máximo (por defecto 512 px de lado mayor... por eje).
Uso: python3 tools/shrink_glb_textures.py archivo.glb [...] [--max 512]
Sirve para meter modelos con texturas de 1024x2048 en el APK sin perder aspecto en pantalla de teléfono."""
import io, json, struct, sys
from PIL import Image

def shrink(path, max_side):
    data = open(path, "rb").read()
    magic, ver, _ = struct.unpack("<4sII", data[:12])
    assert magic == b"glTF" and ver == 2
    jlen, _jt = struct.unpack("<II", data[12:20]); js = json.loads(data[20:20 + jlen])
    off = 20 + jlen; blen, _bt = struct.unpack("<II", data[off:off + 8]); blob = data[off + 8:off + 8 + blen]
    views = js["bufferViews"]; image_views = {im["bufferView"]: im for im in js.get("images", []) if "bufferView" in im}
    new_blob = bytearray(); new_views = []
    for i, v in enumerate(views):
        chunk = blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        if i in image_views:
            img = Image.open(io.BytesIO(chunk))
            if max(img.size) > max_side:
                s = max_side / max(img.size); img = img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)
            buf = io.BytesIO(); img.save(buf, "PNG", optimize=True); chunk = buf.getvalue()
        while len(new_blob) % 4: new_blob += b"\0"
        nv = dict(v); nv["byteOffset"] = len(new_blob); nv["byteLength"] = len(chunk); new_views.append(nv); new_blob += chunk
    while len(new_blob) % 4: new_blob += b"\0"
    js["bufferViews"] = new_views; js["buffers"][0]["byteLength"] = len(new_blob)
    j = json.dumps(js, separators=(",", ":")).encode()
    while len(j) % 4: j += b" "
    out = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(j) + 8 + len(new_blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(new_blob), 0x004E4942) + bytes(new_blob)
    open(path, "wb").write(out)

if __name__ == "__main__":
    args = sys.argv[1:]; mx = 512
    if "--max" in args:
        i = args.index("--max"); mx = int(args[i + 1]); del args[i:i + 2]
    for p in args:
        before = len(open(p, "rb").read()); shrink(p, mx); print(p, before // 1024, "->", len(open(p, "rb").read()) // 1024, "KB")
