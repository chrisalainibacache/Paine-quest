#!/usr/bin/env python3
"""Auditoría de progresión: banderas que se piden y nadie da, llaves/fusibles sin origen, puzzles que no abren nada.
Lee levels/**/*.tscn y data/puzzles/*.tres. Uso: python3 tools/audit_progression.py"""
import re, glob, os, collections
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ext_re = re.compile(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"')
node_re = re.compile(r'^\[node name="([^"]+)"(?: type="([^"]+))?"?(?: parent="([^"]*)")?')

def parse(path):
    text = open(path).read()
    ext = {i: p for p, i in ext_re.findall(text)}
    nodes, cur = [], None
    for line in text.splitlines():
        m = re.match(r'\[node name="([^"]+)"', line)
        if m:
            cur = {"name": m.group(1), "props": {}, "room": os.path.basename(path)[:-5]}
            nodes.append(cur)
        elif cur is not None and " = " in line:
            k, v = line.split(" = ", 1)
            cur["props"][k] = v
        elif line.startswith("["):
            cur = None
    return ext, nodes

def strs(v):
    return re.findall(r'"([^"]*)"', v)

def item_of(v, ext):
    m = re.search(r'ExtResource\("([^"]+)"\)', v)
    if m and m.group(1) in ext:
        return os.path.basename(ext[m.group(1)]).replace(".tres", "")
    return None

produce = collections.defaultdict(list)   # bandera -> [sala:nodo]
consume = collections.defaultdict(list)
item_src = collections.defaultdict(list)  # ítem -> fuentes
item_need = collections.defaultdict(list)
for path in sorted(glob.glob(ROOT + "/levels/*/*.tscn")):
    if "/kit/" in path or "/test/" in path or "/cinematics/" in path:
        continue
    ext, nodes = parse(path)
    for n in nodes:
        p, where = n["props"], "%s:%s" % (n["room"], n["name"])
        if "unlock_id" in p:
            for s in strs(p["unlock_id"]):
                produce["unlocked:" + s].append(where)
        if "puzzle_id" in p:    # cistern_valve: cerrar/abrir la válvula da puzzle:<id>:valve_closed
            for s in strs(p["puzzle_id"]):
                produce["puzzle:%s:valve_closed" % s].append(where)
        if "lock_id" in p and 'key_item' in p or ("lock_id" in p and "target_room" in p):
            for s in strs(p["lock_id"]):
                if s:
                    produce["unlocked:" + s].append(where + "(puerta)")
        for key in ("required_flag", "required_flags"):
            if key in p:
                for s in strs(p[key]):
                    if s:
                        consume[s].append(where)
        if p.get("requires_flag") == "true" and "lock_id" in p:
            for s in strs(p["lock_id"]):
                consume["unlocked:" + s].append(where)
        if "item" in p and "pickup" in ext.get((re.search(r'ExtResource\("([^"]+)"', p.get("script", "")) or [None, ""])[1] if p.get("script") else "", ""):
            it = item_of(p["item"], ext)
            if it:
                item_src[it].append(where)
        if "item" in p and item_of(p["item"], ext) and "pickup" in p.get("script", "") + " ".join(ext.values()):
            pass
        if "content_item_ids" in p:
            for s in strs(p["content_item_ids"]):
                item_src[s].append(where + "(contenedor)")
        if "item_ids" in p:
            for s in strs(p["item_ids"]):
                item_src[s].append(where + "(contenedor)")
        for key in ("key_item", "fuse_item"):
            if key in p:
                it = item_of(p[key], ext)
                if it:
                    item_need[it].append(where)
# Recompensas de puzzles (.tres) y notas como fuente de ítems
for path in glob.glob(ROOT + "/data/puzzles/*.tres"):
    text = open(path).read()
    for m in re.finditer(r'(?:reward_item_ids|item_ids|reward_items|content_item_ids)\s*=\s*PackedStringArray\(([^)]*)\)', text):
        for s in strs(m.group(1)):
            item_src[s].append("puzzle:" + os.path.basename(path))
    for m in re.finditer(r'(?:unlock_id|grants_flag|flag)\s*=\s*"([^"]+)"', text):
        produce["unlocked:" + m.group(1)].append("puzzle:" + os.path.basename(path))
# Fuentes en código/datos (inicio, combinaciones, documentos)
for path in glob.glob(ROOT + "/data/**/*.tres", recursive=True) + glob.glob(ROOT + "/systems/**/*.gd", recursive=True):
    text = open(path).read()
    for m in re.finditer(r'"(unlocked:[a-z0-9_]+)"', text):
        produce[m.group(1)].append("datos:" + os.path.basename(path))

print("== BANDERAS que se piden y no las da nadie ==")
bad = 0
for flag, who in sorted(consume.items()):
    if flag not in produce:
        print("  %-42s pedida en %s" % (flag, ", ".join(sorted(set(who))[:3]))); bad += 1
print("== ÍTEMS que se necesitan y no tienen origen ==")
for it, who in sorted(item_need.items()):
    if it not in item_src:
        print("  %-30s usado en %s" % (it, ", ".join(sorted(set(who))[:3]))); bad += 1
print("== PUZZLES/CERROJOS que dan una bandera que nadie pide ==")
for flag, who in sorted(produce.items()):
    if flag not in consume and any(w for w in who if "(puerta)" not in w):
        print("  %-42s dada por %s" % (flag, ", ".join(sorted(set(who))[:2])))
print("\nPROBLEMAS: %d" % bad)
