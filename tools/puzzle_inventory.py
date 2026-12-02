#!/usr/bin/env python3
"""Genera docs/REVISION_PUZLES_INVENTARIO.md: todos los puzzles del juego por capítulo (sala, tipo, solución, pistas, recompensa).
Uso: python3 tools/puzzle_inventory.py"""
import re, glob, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ZONES = [("station", "Capítulo 1 — Estación Paine"), ("tracks", "Capítulo 2 — Las vías"), ("buin", "Capítulo 3 — Buin"),
         ("maestranza", "Capítulo 4 — Maestranza"), ("centro_nos", "Capítulo 5 — Centro de Nos")]
TYPES = {"0": "CERRADURA DE CÓDIGO", "1": "CAJA DE FUSIBLES", "2": "SECUENCIA DE PALANCAS", "3": "CONTENEDOR/REGISTRO"}
ext_re = re.compile(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"')

def tres(path):
    d = {}
    for line in open(path).read().splitlines():
        if " = " in line and not line.startswith("["):
            k, v = line.split(" = ", 1); d[k] = v
    return d

puzzles = {os.path.basename(p)[:-5]: tres(p) for p in glob.glob(ROOT + "/data/puzzles/*.tres")}
docs = {}
for p in glob.glob(ROOT + "/data/documents/*.tres"):
    t = open(p).read()
    m = re.search(r'title = "([^"]*)"', t)
    docs[os.path.basename(p)[:-5]] = (m.group(1) if m else "", t)
out = ["# Inventario de puzzles (generado con tools/puzzle_inventory.py)", "",
       "Cada fila: sala · nodo · tipo · solución · qué desbloquea · textos que ve el jugador. Úsalo para revisar si cada puzzle tiene sentido, "
       "si la pista llega ANTES de necesitarla y si la recompensa es coherente con el lugar.", ""]
for zone, title in ZONES:
    out += ["## " + title, ""]
    for path in sorted(glob.glob(ROOT + "/levels/%s/*.tscn" % zone)):
        text = open(path).read()
        ext = {i: p for p, i in ext_re.findall(text)}
        room = os.path.basename(path)[:-5]
        blocks = re.split(r'\n(?=\[node )', text)
        rows = []
        for b in blocks:
            m = re.match(r'\[node name="([^"]+)"', b)
            if not m:
                continue
            props = dict(l.split(" = ", 1) for l in b.splitlines()[1:] if " = " in l)
            pz = re.search(r'ExtResource\("([^"]+)"\)', props.get("puzzle", ""))
            kind = None
            if pz and pz.group(1) in ext and "/puzzles/" in ext[pz.group(1)]:
                kind = os.path.basename(ext[pz.group(1)])[:-5]
            elif "required_flag" in props or "unlock_id" in props or "key_item" in props or "content_item_ids" in props:
                kind = "(sin puzzle)"
            if not kind:
                continue
            rows.append((m.group(1), kind, props, ext))
        if not rows:
            continue
        out += ["### " + room, ""]
        for name, kind, props, ext in rows:
            pd = puzzles.get(kind, {})
            ptype = TYPES.get(pd.get("puzzle_type", ""), "—")
            line = "- **%s** — %s" % (name, ptype if kind != "(sin puzzle)" else "cerrojo/ítem")
            if pd.get("code"): line += " · código %s" % pd["code"]
            if pd.get("sequence"): line += " · orden %s" % pd["sequence"].replace("PackedStringArray", "")
            if pd.get("required_items"): line += " · pide %s" % pd["required_items"].replace("PackedStringArray", "")
            if kind != "(sin puzzle)": line += " · puzzle `%s`" % kind
            for key, label in (("required_flag", "requiere"), ("required_flags", "requiere"), ("unlock_id", "da"), ("content_item_ids", "contiene")):
                if key in props: line += " · %s %s" % (label, re.sub(r'PackedStringArray', '', props[key]))
            ki = re.search(r'ExtResource\("([^"]+)"\)', props.get("key_item", ""))
            if ki and ki.group(1) in ext: line += " · llave %s" % os.path.basename(ext[ki.group(1)])[:-5]
            for key in ("prompt", "solved_text", "missing_text", "locked_text", "blocked_text"):
                if key in props: line += "\n    - %s: %s" % (key, props[key])
            out.append(line)
        out.append("")
out += ["## Documentos y notas que dan pistas (título → inicio del texto)", ""]
for k, (title, t) in sorted(docs.items()):
    m = re.search(r'pages = PackedStringArray\("((?:[^"\\]|\\.)*)', t)
    out.append("- `%s` — %s: %s" % (k, title, (m.group(1)[:220].replace("\\n", " ") if m else "")))
open(ROOT + "/docs/REVISION_PUZLES_INVENTARIO.md", "w").write("\n".join(out) + "\n")
print("ok", len(out), "líneas")
