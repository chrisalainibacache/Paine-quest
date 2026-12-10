#!/usr/bin/env python3
"""Reduce el modelo «Soldier» (grab3d.com, CC0) a un cadáver apto para el teléfono.

Entrada: soldier-rigged.glb (171k vértices, 280k triángulos, texturas de 2048 px, 24 huesos).
Salida: assets/characters/carabinero/carabinero.glb con ~TARGET_TRIS triángulos (meshoptimizer, conserva pesos de
esqueleto y UV porque solo elige un subconjunto de los vértices originales), sin animaciones, y con el albedo ya
«muerto»: piel pálida verdosa y uniforme de paño verde oscuro (la camuflada original mezclada con un verde liso).

Uso: python3 -I tools/make_carabinero_model.py <soldier-rigged.glb> [triángulos]
Requiere: numpy, pillow, meshoptimizer.
"""
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
import meshoptimizer as mo
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets/characters/carabinero/carabinero.glb"
TARGET_TRIS = 30000
HEAD_TRIS = 15000   # triángulos para casco + rostro + cuello (por encima de HEAD_Y)
HEAD_Y = 1.5
ALBEDO_SIZE = 2048   # la cara ocupa unos 150 px del atlas: más pequeño se vería borrosa de cerca
NORMAL_SIZE = 1024
ORM_SIZE = 512


def read_glb(path):
    data = Path(path).read_bytes()
    jlen = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + jlen])
    bin_off = 20 + jlen + 8
    return doc, data[bin_off:]


def accessor(doc, blob, index):
    a = doc["accessors"][index]
    view = doc["bufferViews"][a["bufferView"]]
    comps = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    dtype = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a["componentType"]]
    start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = view.get("byteStride", comps * np.dtype(dtype).itemsize)
    raw = np.frombuffer(blob, dtype=np.uint8)[start:start + stride * a["count"]].reshape(a["count"], stride)
    return np.ascontiguousarray(raw[:, :comps * np.dtype(dtype).itemsize]).view(dtype).reshape(a["count"], comps)


def image_bytes(doc, blob, index):
    view = doc["bufferViews"][doc["images"][index]["bufferView"]]
    off = view.get("byteOffset", 0)
    return Image.open(io.BytesIO(blob[off:off + view["byteLength"]])).convert("RGB")


def corpse_albedo(img):
    """Piel pálida verdosa y paño verde oscuro, conservando el relieve del original."""
    a = np.asarray(img, dtype=np.float32) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    skin = np.clip(((r - g) - 0.06) / 0.10, 0, 1) * np.clip(((r - b) - 0.08) / 0.10, 0, 1)
    luma = (0.3 * r + 0.59 * g + 0.11 * b)[..., None]
    # Paño: mezcla con un verde liso oscuro para que el camuflaje se lea como un uniforme de patrulla.
    flat = np.array([0.13, 0.17, 0.12], dtype=np.float32)
    cloth = 0.45 * a + 0.55 * (flat * (luma / max(float(luma.mean()), 1e-3)).clip(0.4, 1.8))
    # Piel: conserva el detalle del original, sin sangre en la cara: cerosa, grisácea y algo verdosa.
    tone = np.array([0.50, 0.55, 0.45], dtype=np.float32) * luma * 1.25
    dead = 0.45 * a + 0.55 * tone
    dead = dead * np.array([0.92, 0.95, 0.88], dtype=np.float32)
    out = cloth * (1 - skin[..., None]) + dead * skin[..., None]
    return Image.fromarray((out.clip(0, 1) * 255).astype(np.uint8))


def jpg(img, size, quality):
    if img.size != (size, size):
        img = img.resize((size, size), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=quality, optimize=True)
    return buf.getvalue()


def simplify(dest, idx, pos, attrs, attr_weights, target_index_count, target_error, options=0):
    """Llama a meshopt_simplifyWithAttributes directamente (el enlace de Python no convierte el float del error)."""
    import ctypes as c
    from meshoptimizer.simplifier import lib
    f = lib.meshopt_simplifyWithAttributes
    f.restype = c.c_size_t
    ptr = lambda a, t: a.ctypes.data_as(c.POINTER(t))
    return f(ptr(dest, c.c_uint), ptr(idx, c.c_uint), c.c_size_t(len(idx)), ptr(pos, c.c_float), c.c_size_t(len(pos)),
             c.c_size_t(12), ptr(attrs, c.c_float), c.c_size_t(attrs.shape[1] * 4), ptr(attr_weights, c.c_float),
             c.c_size_t(len(attr_weights)), None, c.c_size_t(target_index_count), c.c_float(target_error), c.c_uint(options),
             None)


def main():
    src = sys.argv[1]
    tris = int(sys.argv[2]) if len(sys.argv) > 2 else TARGET_TRIS
    doc, blob = read_glb(src)
    prim = doc["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos = accessor(doc, blob, at["POSITION"]).astype(np.float32)
    nrm = accessor(doc, blob, at["NORMAL"]).astype(np.float32)
    uv = accessor(doc, blob, at["TEXCOORD_0"]).astype(np.float32)
    joints = accessor(doc, blob, at["JOINTS_0"])
    weights = accessor(doc, blob, at["WEIGHTS_0"]).astype(np.float32)
    idx = accessor(doc, blob, prim["indices"]).reshape(-1).astype(np.uint32)
    print("original:", len(pos), "vértices,", len(idx) // 3, "triángulos")

    attrs = np.concatenate([nrm, uv], axis=1).astype(np.float32)
    weights_attr = np.array([0.6, 0.6, 0.6, 400.0, 400.0], dtype=np.float32)
    # Cabeza (casco, rostro, cuello) y cuerpo se reducen por separado para que la cara conserve detalle. El borde del
    # corte se bloquea (SIMPLIFY_LOCK_BORDER) en ambos lados, así no se abre una grieta en el cuello.
    head_mask = pos[:, 1] > HEAD_Y
    tri_head = head_mask[idx.reshape(-1, 3)].all(axis=1)
    parts = []
    for name, sel, target in (("cabeza", tri_head, HEAD_TRIS), ("cuerpo", ~tri_head, tris - HEAD_TRIS)):
        sub = np.ascontiguousarray(idx.reshape(-1, 3)[sel].reshape(-1))
        dest = np.zeros_like(sub)
        n = simplify(dest, sub, pos, attrs, weights_attr, target * 3, 0.5, options=1)
        print(" ", name, len(sub) // 3, "->", n // 3)
        parts.append(dest[:n])
    new_idx = np.concatenate(parts)
    n = len(new_idx)
    used, inverse = np.unique(new_idx, return_inverse=True)
    print("reducido:", len(used), "vértices,", n // 3, "triángulos")

    pos_o = pos[used]
    nrm_o = nrm[used]
    uv_o = uv[used]
    jnt_o = joints[used].astype(np.uint8)
    wgt_o = weights[used]
    wgt_o /= np.maximum(wgt_o.sum(axis=1, keepdims=True), 1e-6)
    idx_o = inverse.astype(np.uint32)

    # Texturas: el mapa base se convierte en «cadáver»; las demás solo se reducen.
    albedo = jpg(corpse_albedo(image_bytes(doc, blob, 1)), ALBEDO_SIZE, 88)
    normal = jpg(image_bytes(doc, blob, 0), NORMAL_SIZE, 88)
    orm = jpg(image_bytes(doc, blob, 2), ORM_SIZE, 85)
    ibm = accessor(doc, blob, doc["skins"][0]["inverseBindMatrices"]).astype(np.float32)

    chunks, views, accs = [], [], []

    def add(data, target=None, **acc):
        data = bytes(data)
        offset = sum(len(c) for c in chunks)
        chunks.append(data + b"\x00" * ((4 - len(data) % 4) % 4))
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(data)}
        if target:
            view["target"] = target
        views.append(view)
        if acc:
            accs.append({"bufferView": len(views) - 1, **acc})
            return len(accs) - 1
        return len(views) - 1

    def vec(arr, ctype, typ, with_bounds=False, target=34962):
        extra = {"min": arr.min(axis=0).tolist(), "max": arr.max(axis=0).tolist()} if with_bounds else {}
        return add(arr.tobytes(), target, componentType=ctype, count=len(arr), type=typ, **extra)

    a_pos = vec(pos_o, 5126, "VEC3", True)
    a_nrm = vec(nrm_o, 5126, "VEC3")
    a_uv = vec(uv_o, 5126, "VEC2")
    a_jnt = vec(jnt_o, 5121, "VEC4")
    a_wgt = vec(wgt_o, 5126, "VEC4")
    a_idx = add(idx_o.tobytes(), 34963, componentType=5125, count=len(idx_o), type="SCALAR")
    a_ibm = add(ibm.tobytes(), None, componentType=5126, count=len(ibm), type="MAT4")
    iv_normal = add(normal)
    iv_albedo = add(albedo)
    iv_orm = add(orm)

    out = {k: doc[k] for k in ("asset", "scene", "scenes", "nodes", "samplers") if k in doc}
    out["nodes"] = json.loads(json.dumps(doc["nodes"]))
    out["skins"] = [{**doc["skins"][0], "inverseBindMatrices": a_ibm}]
    out["meshes"] = [{"name": doc["meshes"][0].get("name", "char1"), "primitives": [{
        "attributes": {"POSITION": a_pos, "NORMAL": a_nrm, "TEXCOORD_0": a_uv, "JOINTS_0": a_jnt, "WEIGHTS_0": a_wgt},
        "indices": a_idx, "material": 0}]}]
    out["materials"] = [{"name": "Carabinero", "doubleSided": False,
                         "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 2},
                                                  "metallicFactor": 1.0, "roughnessFactor": 1.0},
                         "normalTexture": {"index": 1}}]
    out["textures"] = [{"source": 1, "sampler": 0}, {"source": 0, "sampler": 0}, {"source": 2, "sampler": 0}]
    out["images"] = [{"name": "carabinero_normal", "mimeType": "image/jpeg", "bufferView": iv_normal},
                     {"name": "carabinero_albedo", "mimeType": "image/jpeg", "bufferView": iv_albedo},
                     {"name": "carabinero_orm", "mimeType": "image/jpeg", "bufferView": iv_orm}]
    out["samplers"] = doc.get("samplers", [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}])
    out["accessors"] = accs
    out["bufferViews"] = views
    binary = b"".join(chunks)
    out["buffers"] = [{"byteLength": len(binary)}]
    js = json.dumps(out, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(binary)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(b"glTF" + struct.pack("<II", 2, total) + struct.pack("<I", len(js)) + b"JSON" + js +
                    struct.pack("<I", len(binary)) + b"BIN\x00" + binary)
    print("escrito", OUT, round(total / 1e6, 2), "MB")


if __name__ == "__main__":
    main()
