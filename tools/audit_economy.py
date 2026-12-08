#!/usr/bin/env python3
"""Cuenta munición, curas y enemigos por capítulo leyendo las escenas generadas. Uso: python3 tools/audit_economy.py"""
import os, re, collections
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
CH = [("1 Estación", "station"), ("2 Las vías", "tracks"), ("3 Buin", "buin"), ("4 Maestranza", "maestranza"), ("5 Centro de Nos", "centro_nos")]
HEAL = {"sushi": 1, "handroll": 1}


def parse(path):
    txt = open(path).read()
    ext = dict((m.group(2), m.group(1)) for m in re.finditer(r'\[ext_resource type="[^"]+" path="([^"]+)" id="([^"]+)"\]', txt))
    items, foes = [], []
    for block in re.split(r"\n(?=\[node )", txt):
        m = re.search(r'item = ExtResource\("([^"]+)"\)', block)
        if m and "count = " in block:
            c = int(re.search(r"count = (\d+)", block).group(1))
            items.append((os.path.splitext(os.path.basename(ext[m.group(1)]))[0], c))
        m = re.search(r'content_item_ids = PackedStringArray\(([^)]*)\)', block)
        if m:
            ids = re.findall(r'"([^"]+)"', m.group(1))
            cm = re.search(r"\ncounts = PackedInt32Array\(([^)]*)\)", block)
            counts = [int(x) for x in cm.group(1).split(",")] if cm and cm.group(1).strip() else [1] * len(ids)
            items += list(zip(ids, counts + [1] * (len(ids) - len(counts))))
        if 'parent="Enemies"' in block:
            m = re.search(r'data = ExtResource\("([^"]+)"\)', block)
            kind = os.path.splitext(os.path.basename(ext[m.group(1)]))[0] if m else "infected"
            if 'start_state = "corpse"' not in block:     # los cadáveres de utilería no cuentan
                foes.append(kind)
    return items, foes


for title, d in CH:
    ammo, heal, weapons, foes = collections.Counter(), 0, [], collections.Counter()
    base = os.path.join(ROOT, "levels", d)
    rooms = sorted(f for f in os.listdir(base) if f.endswith(".tscn"))
    for f in rooms:
        items, fs = parse(os.path.join(base, f))
        for name, c in items:
            if name.startswith("ammo_"): ammo[name[5:]] += c
            elif name in HEAL: heal += c
            elif name in ("mauser", "bazooka", "grenade_launcher", "shotgun", "assault_rifle", "sniper_rifle", "rifle"): weapons.append(name)
        foes.update(fs)
    n = sum(foes.values())
    print("== Cap %s: %d salas, %d enemigos %s" % (title, len(rooms), n, dict(foes)))
    print("   munición %s | curas %d | armas %s" % (dict(ammo), heal, weapons))
