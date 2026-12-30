#!/usr/bin/env python3
"""Genera la hoja de soluciones de PRUEBA que se ve dentro del juego (Opciones → SOLUCIÓN (PRUEBA)).
Lee las salas (levels/**/*.tscn), los puzles y los ítems, y escribe ui/options/solucion_texto.gd.
Para quitarla del juego: borrar ui/options/solucion_texto.gd y solucion_panel.gd, y el botón en options_menu.gd.
Uso: python3 tools/make_solucion.py"""
import glob
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = ROOT + "/ui/options/solucion_texto.gd"
# Solo los capítulos que trae el juego publicado.
CHAPTERS = [("station", "CAPÍTULO 1 · ESTACIÓN PAINE"), ("tracks", "CAPÍTULO 2 · LAS VÍAS")]
EXT = re.compile(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"')


def tres(path):
    d = {}
    for line in open(path).read().splitlines():
        if " = " in line and not line.startswith("["):
            k, v = line.split(" = ", 1)
            d[k] = v.strip()
    return d


def unq(v):
    return re.sub(r'^"|"$', "", v.strip())


def arr(v):
    return re.findall(r'"([^"]*)"', v or "")


items = {}
for p in glob.glob(ROOT + "/data/items/*.tres"):
    d = tres(p)
    items[os.path.basename(p)[:-5]] = unq(d.get("display_name", os.path.basename(p)[:-5]))
puzzles = {os.path.basename(p)[:-5]: tres(p) for p in glob.glob(ROOT + "/data/puzzles/*.tres")}
labels = {}
m = re.search(r"const LABELS := \{(.*?)\n\}", open(ROOT + "/levels/kit/interact/door.gd").read(), re.S)
for k, v in re.findall(r'"(\w+)": "([^"]+)"', m.group(1)):
    labels[k] = v


docs = {}
for p in glob.glob(ROOT + "/data/documents/*.tres"):
    mt = re.search(r'title = "([^"]*)"', open(p).read())
    docs[os.path.basename(p)[:-5]] = mt.group(1) if mt else ""


def item_name(i):
    return items.get(i, i)


def flag_text(flag):
    """Traduce una bandera de puzle a algo legible."""
    m = re.match(r"puzzle:(\w+):(\w+)", flag)
    if m:
        return {"valve_closed": "haber cerrado la llave de paso", "code_solved": "haber puesto el código",
                "lever_solved": "haber resuelto las palancas"}.get(m.group(2), "%s (%s)" % (m.group(2), m.group(1)))
    return flag.replace("unlocked:", "haber activado: ")


rooms = {}   # nombre -> (capítulo, líneas, puertas salientes)
for zone, _ in CHAPTERS:
    for path in sorted(glob.glob(ROOT + "/levels/%s/*.tscn" % zone)):
        text = open(path).read()
        ext = {i: p for p, i in EXT.findall(text)}
        room = os.path.basename(path)[:-5]
        lines, exits = [], []
        for block in re.split(r"\n(?=\[node )", text):
            # Moribundos que entregan un ítem al hablar (dying_survivor.gd, hijo «Survivor» de un infectado).
            dm = re.match(r'\[node name="Survivor"[^\]]*parent="Enemies/([^"]+)"\]', block)
            if dm:
                dprops = dict(l.split(" = ", 1) for l in block.splitlines()[1:] if " = " in l)
                if dprops.get("gives_item"):
                    lines.append("• [b]%s[/b]: HABLAR con el moribundo → %s (después muere y se levanta)" % (dm.group(1), item_name(unq(dprops["gives_item"]))))
                continue
            nm = re.match(r'\[node name="([^"]+)"[^\]]*parent="Interactables"\]', block)
            if not nm:
                continue
            props = dict(l.split(" = ", 1) for l in block.splitlines()[1:] if " = " in l)
            sm = re.search(r'ExtResource\("([^"]+)"\)', props.get("script", ""))
            kind = os.path.basename(ext.get(sm.group(1), "")).replace(".gd", "") if sm else ""
            name = nm.group(1)

            def ref(key):
                r = re.search(r'ExtResource\("([^"]+)"\)', props.get(key, ""))
                return os.path.basename(ext[r.group(1)])[:-5] if r and r.group(1) in ext else ""
            pz = puzzles.get(ref("puzzle"), {})
            req = ""
            if props.get("required_flag"):
                req = " (antes: %s)" % flag_text(unq(props["required_flag"]))
            key = ref("key_item")
            if kind == "pickup":
                it = ref("item")
                n = props.get("count", "1")
                held = " (atranca una puerta: SACAR FUSIL, con la pistola en la mochila)" if "held_by" in props else ""
                lines.append("• [b]%s[/b]: recoge %s%s%s" % (name, item_name(it), " x" + n if n != "1" else "", held))
            elif kind == "container":
                got = ", ".join(item_name(i) for i in arr(props.get("content_item_ids", "")))
                extra = " · necesita la llave «%s»" % item_name(key) if key else ""
                lines.append("• [b]%s[/b]: registrar → %s%s%s" % (name, got or "(nada)", extra, req))
            elif kind == "code_lock":
                lines.append("• [b]%s[/b]: CÓDIGO [color=#ffd060]%s[/color]%s" % (name, unq(pz.get("code", "?")), req))
            elif kind == "fuse_box":
                need = ", ".join(item_name(i) for i in arr(pz.get("required_items", "")))
                lines.append("• [b]%s[/b]: poner los fusibles → %s%s" % (name, need, req))
            elif kind in ("lever", "lever_sequence"):
                seq = " → ".join(arr(pz.get("sequence", "")))
                lines.append("• [b]%s[/b]: palancas en orden: %s%s" % (name, seq, req))
            elif kind == "cistern_valve":
                lines.append("• [b]%s[/b]: cerrar la llave de paso" % name)
            elif kind == "note":
                lines.append("• [b]%s[/b]: leer «%s»%s" % (name, docs.get(ref("document"), ref("document")), req))
            elif kind in ("door", "chapter_exit"):
                tgt = props.get("target_room", "")
                tgt = os.path.basename(unq(tgt))[:-5] if tgt else ""
                if tgt:
                    exits.append(tgt)
                if key:
                    lines.append("• %s%s: abre con «%s»" % ("puerta a " + labels.get(tgt, tgt) if tgt else "portón ", "" if tgt else "(" + name + ")", item_name(key)))
        rooms[room] = (zone, lines, exits)

# Orden de lectura: recorrido desde el primer andén siguiendo las puertas; lo que no se alcance va al final.
order, seen, queue = [], set(), ["platform"]
while queue:
    r = queue.pop(0)
    if r in seen or r not in rooms:
        continue
    seen.add(r)
    order.append(r)
    queue += rooms[r][2]
order += [r for r in sorted(rooms) if r not in seen]

out = ["SOLUCIÓN DE PRUEBA (generada de los datos del juego; se quitará)", "",
       "Cada sala lista lo que se puede recoger o resolver. «antes:» = condición previa.", ""]
current = None
for zone, title in CHAPTERS:
    block = [r for r in order if rooms[r][0] == zone and rooms[r][1]]
    if not block:
        continue
    out += ["", "[b][color=#e8b040]%s[/color][/b]" % title]
    for r in block:
        out += ["", "[b]%s[/b]" % labels.get(r, r)] + rooms[r][1]
text = "\n".join(out)
body = text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")
open(OUT, "w").write("# Generado por tools/make_solucion.py. No editar a mano.\nextends RefCounted\n\nconst TEXTO := \"%s\"\n" % body)
print("ok:", len(text.splitlines()), "líneas", len(text), "caracteres")
