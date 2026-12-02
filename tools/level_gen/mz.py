"""Piezas comunes del capítulo 4 (La Maestranza), en metros reales: sala con muros, puertas con su spawn, cámaras en mosaico y puzzles."""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path: sys.path.insert(0, HERE)
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
from roomkit import *
import detail
import vertical

M = "res://levels/maestranza/%s.tscn"


def new_room(root, name, w, d, h, ambience="military", floor="concrete_floor", wall="concrete_wall", wainscot="rust", dark=False):
    k = Kit(root, name, dark=dark, ambience=ambience)
    k.env((0.055, 0.06, 0.07), (0.42, 0.44, 0.47), 0.9, (0.12, 0.14, 0.17), 0.018)
    k.XR, k.ZR, k.H = w / 2, d / 2, h
    k.shell(-k.XR, k.XR, -k.ZR, k.ZR, h, floor=floor, wall=wall, ceiling="concrete_wall", wainscot=wainscot)
    k._links = []
    k._doors = []
    k._used = []
    k._rects = []
    k._top = 0.0
    return k


def link(k, me, wall, along, other, prompt="ENTRAR", marker=None, key=None, lock_id="", locked_text=None, one_way=False, origin=True,
         requires_flag=False, base_y=0.0, width=1.3, metal=True, panel="metal"):
    """Puerta dibujada en el muro `wall` (N,S,E,W) a la posición `along` + su Door interactuable + el spawn «from_<other>»."""
    xr, zr = k.XR, k.ZR
    if wall == "N":   x, z, axis, side, dx, dz, sp = along, -zr, "x", 1, 0, 0.4, (0, 1)
    elif wall == "S": x, z, axis, side, dx, dz, sp = along, zr, "x", -1, 0, -0.4, (0, -1)
    elif wall == "W": x, z, axis, side, dx, dz, sp = -xr, along, "z", 1, 0.4, 0, (1, 0)
    else:             x, z, axis, side, dx, dz, sp = xr, along, "z", -1, -0.4, 0, (-1, 0)
    k.door_frame("Frame" + other, x, z, axis, width=width, wall_side=side, panel=panel, group="Interactables" if base_y else "Doors", base_y=base_y,
                 sign=(marker or door_label(other)))
    kw = {}
    if key: kw["key"] = key
    if lock_id: kw["lock_id"] = lock_id
    if locked_text: kw["locked_text"] = locked_text
    if one_way: kw.update(one_way=True, one_way_origin=origin)
    if requires_flag: kw["requires_flag"] = True
    k.door("Door" + other, (x + dx, base_y, z + dz), M % other, "from_" + me, prompt=prompt, reach=1.3, marker=marker, metal_door=metal, **kw)
    sx, sz = x + dx * 4.0, z + dz * 4.0       # la llegada queda a 1,6 m del muro: Isabella entra en cuadro con la cámara
    k.spawn("from_" + other, (sx, base_y + 0.05, sz), sp)
    k._links.append((sx, sz, 2.3)); k._links.append((x + dx, z + dz, 1.6))
    k._doors.append((wall, along))
    k._spawns = getattr(k, '_spawns', []) + [(sx, sz)]


def door_label(room_id):
    """Nombre de la sala de destino (el que usa Door.LABELS) para el cartel sobre la puerta."""
    import re
    text = open(REPO + "/levels/kit/interact/door.gd").read()
    m = re.search(r'"%s": "([^"]+)"' % re.escape(room_id), text)
    return m.group(1) if m else None


def lever(k, name, pos, puzzle, lever_id, unlock_id="", required_flag="", blocked="La palanca no se mueve. Falta algo antes.", solved=""):
    p = {"puzzle": k._puzzle_resource(puzzle), "lever_id": '"%s"' % lever_id, "reach": "1.2", "blocked_text": '"%s"' % blocked}
    if solved: p["solved_text"] = '"%s"' % solved
    if unlock_id: p["unlock_id"] = '"%s"' % unlock_id
    if required_flag: p["required_flag"] = '"%s"' % required_flag
    k.interact(name, "lever", pos, **p)


def fuse(k, name, pos, puzzle, unlock_id="", required_flag="", prompt="", missing="", solved="", blocked="", reach=1.3):
    p = {"puzzle": k._puzzle_resource(puzzle), "reach": str(reach)}
    if unlock_id: p["unlock_id"] = '"%s"' % unlock_id
    if required_flag: p["required_flag"] = '"%s"' % required_flag
    if prompt: p["prompt"] = '"%s"' % prompt
    if missing: p["missing_text"] = '"%s"' % missing
    if solved: p["solved_text"] = '"%s"' % solved
    if blocked: p["blocked_text"] = '"%s"' % blocked
    k.interact(name, "fuse_box", pos, **p)


def hint(k, name, pos, n1, n2, n3):
    k.leo_hint(name, pos, [n1, "Leo: " + n2, "Leo: " + n3])


def cams(k, nx=2, nz=1, top=0.0, fov=62, cam_h=None):
    """Cámaras en mosaico: cada zona cubre una porción de la planta (altura suficiente para pisos elevados) y mira desde el muro sur."""
    zh = max(3.2, top + 2.1)
    cam_h = cam_h or min(k.H - 0.5, 4.3 if top < 2.0 else 4.8)
    tw, td = 2 * k.XR / nx, 2 * k.ZR / nz
    for i in range(nx):
        for j in range(nz):
            cx = -k.XR + tw * (i + 0.5)
            cz = -k.ZR + td * (j + 0.5)
            px = cx + (0.0 if nx == 1 else (-1.0 if i % 2 == 0 else 1.0) * 0.1 * tw)
            pz = min(k.ZR - 0.4, cz + td * 0.5 + 0.8)
            k.camera("Cam%d_%d" % (i, j), (cx, zh / 2, cz), (tw, zh, td), (px, cam_h, pz), (cx, 0.5, cz - 0.1 * td), fov=fov)


FILL = ["crate", "shelf_unit", "extinguisher", "cable_drum", "oil_barrel"]


def fill_walls(k, avoid_rects, count, seed):
    """Mobiliario extra pegado a los muros este y oeste (detail.dress llena el norte y el sur): salas chicas con el mismo detalle que las grandes."""
    import random
    rnd = random.Random(seed)
    occupied = list(getattr(k, "_occupied", []))
    placed = 0
    for side in (-1, 1):
        z = -k.ZR + 1.0
        while z < k.ZR - 0.9 and placed < count:
            x = side * (k.XR - 0.55)
            near = any(abs(x - ox) < 1.0 and abs(z - oz) < 1.0 for ox, oz in occupied) or any(abs(x - lx) < 1.8 and abs(z - lz) < 1.8 for lx, lz, _ in k._links)
            in_rect = any(r0 - 0.4 < x < r1 + 0.4 and q0 - 0.4 < z < q1 + 0.4 for r0, r1, q0, q1 in avoid_rects)
            if not near and not in_rect:
                scene = FILL[(placed * 7 + seed) % len(FILL)]
                k.prop("Fill%d" % placed, "Props", scene, (x, 0.0, z), rot=(0, (math.pi / 2) * (1 if side < 0 else -1) + rnd.uniform(-0.2, 0.2), 0))
                placed += 1
            z += 1.15
    return placed


def lamps(k, base=0.9, power=1.3):
    """Una luz de emergencia siempre encendida (tenue) y una luz «de red» que se enciende al restablecer la energía (tablero del taller)."""
    rng = max(k.XR, k.ZR) * 1.5 + 2.0
    k.group("Lights")
    k.light("EmergencyLamp", "Lights", (0.0, k.H - 0.6, 0.0), (1.0, 0.82, 0.6), base, rng)
    k.s.node("PowerLamp", "OmniLight3D", "Lights", position=v3((0.0, k.H - 0.8, 0.0)), light_color=col((1.0, 0.95, 0.85)), light_energy="0.0",
             omni_range=fmt(rng), script=k.s.res("res://levels/kit/flag_light.gd", "Script"), on_energy=fmt(power))


def finish(k, rid, theme, seed, extra=0, avoid_rects=(), avoid=(), dir="maestranza", fill=0, base=0.9, windows=True, outdoor=False):
    lamps(k, base=base)
    avoid = list(avoid) + list(k._links) + [(x, z, 1.15) for (x, z) in getattr(k, '_occupied', [])]   # deja libre el paso hasta cada interactuable
    detail.dress(k, -k.XR + 0.3, k.XR - 0.3, -k.ZR + 0.3, k.ZR - 0.3, k.H, theme=theme, seed=seed, extra=extra,
                 avoid_rects=list(avoid_rects) + list(k._rects), avoid=avoid, windows=windows, outdoor=outdoor)
    if fill:
        fill_walls(k, list(avoid_rects), fill, seed)
        for side in (-1, 1):                                    # ductos y soportes en los muros este y oeste
            for j, y in enumerate((k.H - 0.45, k.H - 0.8)):
                k.block("Conduit%d_%d" % (side > 0, j), "Details", (side * (k.XR - 0.12), y, 0.0), (0.1, 0.1, 2 * k.ZR - 0.8), "metal", solid=False)
            for q in range(5):
                z = -k.ZR + 0.8 + q * (2 * k.ZR - 1.6) / 4
                k.block("Bracket%d_%d" % (side > 0, q), "Details", (side * (k.XR - 0.12), k.H - 0.62, z), (0.12, 0.5, 0.1), "metal", solid=False)
    os.makedirs(REPO + "/levels/%s" % dir, exist_ok=True)
    k.save(REPO + "/levels/%s/%s.tscn" % (dir, rid))
    print(rid + " ok")


# ---------------- Mobiliario de pared con ranuras (capítulo 5) ----------------
def loft(k, rise, side="E", depth=1.7, slab=3.0, name="Loft"):
    """Entrepiso pegado al muro norte (esquina `side`) con su escalera por el mismo muro. Devuelve el rango X que ocupa (el muro norte queda sin ranuras ahí)."""
    run = round(rise / 0.18) * 0.3
    z0 = -k.ZR + 0.1
    z1 = z0 + depth
    zc = (z0 + z1) / 2
    if side == "E":
        x1 = k.XR - 0.1
        x0 = x1 - slab
        vertical.balcony(k, name, x0, x1, z0, z1, y=rise, rail_sides="SW", gap=("W", zc - 0.55, zc + 0.55))
        vertical.stairs(k, name + "Stairs", x0 - run, zc, "+x", width=1.1, rise=rise)
        lo, hi = x0 - run - 0.8, x1
    else:
        x0 = -k.XR + 0.1
        x1 = x0 + slab
        vertical.balcony(k, name, x0, x1, z0, z1, y=rise, rail_sides="SE", gap=("E", zc - 0.55, zc + 0.55))
        vertical.stairs(k, name + "Stairs", x1 + run, zc, "-x", width=1.1, rise=rise)
        lo, hi = x0, x1 + run + 0.8
    k._top = max(k._top, rise)
    k._rects.append((lo, hi, z0 - 0.2, z1 + 0.6))
    k._loft = (lo, hi, (x0 + x1) / 2, rise, zc)
    return (lo, hi)


class Slots:
    """Ranuras a lo largo de los muros (sur, norte sin entrepiso, oeste y este) que no chocan con puertas."""
    def __init__(self, k, skip_n=None, step=1.9):
        self.k = k
        self.list = []
        for wall in "SNWE":
            along_len = k.XR if wall in "NS" else k.ZR
            doors = [a for (w, a) in k._doors if w == wall]
            pos = -along_len + 1.3
            while pos <= along_len - 1.3:
                ok = all(abs(pos - d) > 1.7 for d in doors)
                if wall == "N" and skip_n and skip_n[0] <= pos <= skip_n[1]:
                    ok = False
                if ok:
                    self.list.append((wall, pos))
                pos += step
        self.i = 0

    def next(self):
        item = self.list[self.i % len(self.list)]
        self.i += 1
        return item


def fix(k, wall, pos, name, label, w=1.2, h=1.9, mat="iron_green", rot_lbl=True, kind=None, y0=0.0):
    """Mueble contra el muro con rótulo; devuelve la posición (suelo) frente a él, donde va el interactuable.
    Con `kind` (cabinet, locker, drawers, chest, toolbox) se dibuja el mueble reconocible en vez del bloque liso."""
    zr, xr = k.ZR, k.XR
    if wall == "N":   b, l, o, r = (pos, h / 2, -zr + 0.3), (pos, h * 0.8, -zr + 0.58), (pos, 0.0, -zr + 1.0), 0.0
    elif wall == "S": b, l, o, r = (pos, h / 2, zr - 0.3), (pos, h * 0.8, zr - 0.58), (pos, 0.0, zr - 1.0), math.pi
    elif wall == "W": b, l, o, r = (-xr + 0.3, h / 2, pos), (-xr + 0.58, h * 0.8, pos), (-xr + 1.0, 0.0, pos), math.pi / 2
    else:             b, l, o, r = (xr - 0.3, h / 2, pos), (xr - 0.58, h * 0.8, pos), (xr - 1.0, 0.0, pos), -math.pi / 2
    size = (w, h, 0.5) if wall in "NS" else (0.5, h, w)
    b = (b[0], b[1] + y0, b[2]); l = (l[0], l[1] + y0, l[2])        # y0 = altura del borde inferior (tableros de pared)
    if kind:                                                        # con mueble reconocible, el rótulo va por delante de las hojas
        sg = {"N": (0, 1), "S": (0, -1), "W": (1, 0), "E": (-1, 0)}[wall]
        l = (l[0] + sg[0] * 0.13, l[1], l[2] + sg[1] * 0.13)
    if kind:
        face = {"N": "+z", "S": "-z", "W": "+x", "E": "-x"}[wall]
        k.furniture(kind, name, (b[0], 0.0, b[2]), face=face, w=min(w, 1.2) if kind != "toolbox" else None, h=h if kind in ("cabinet", "locker", "drawers") else None, mat=mat if mat != "iron_green" else None)
    else:
        k.block(name + "Body", "Props", b, size, mat)
    if label:
        k.label(name + "Label", "Details", l, label, 16, (0.88, 0.84, 0.66), rot=(0, r, 0))
    k._used.append((o[0], o[2]))
    return o


def foe(k, name, kind=None, state="idle", i=0, yaw=None):
    """Enemigo en el interior de la sala, a más de 3 m de cualquier entrada y lejos de lo ya colocado."""
    import random
    cands = []
    gx = -k.XR + 2.0
    while gx <= k.XR - 2.0:
        gz = -k.ZR + 2.0
        while gz <= k.ZR - 2.0:
            far = all(math.hypot(gx - sx, gz - sz) > 3.2 for sx, sz in getattr(k, "_spawns", []))
            clear = all(not (r0 - 0.5 < gx < r1 + 0.5 and q0 - 0.5 < gz < q1 + 0.5) for r0, r1, q0, q1 in k._rects)
            free = all(math.hypot(gx - ux, gz - uz) > 1.8 for ux, uz in k._used) and all(math.hypot(gx - ex, gz - ez) > 2.4 for ex, ez in getattr(k, "_foes", []))
            if far and clear and free:
                cands.append((gx, gz))
            gz += 1.5
        gx += 1.5
    if not cands:
        return
    rnd = random.Random(i * 31 + len(name))
    x, z = cands[rnd.randrange(len(cands))]
    k._foes = getattr(k, "_foes", []) + [(x, z)]
    k.infected(name, (x, 0.05, z), yaw=yaw if yaw is not None else rnd.uniform(-3, 3), state=state, kind=kind)


FACE = {"N": "+z", "S": "-z", "W": "+x", "E": "-x"}      # hacia dónde mira el frente de un mueble pegado al muro `wall`


def wall_pt(wall, o, d=0.5, lat=0.0):
    """Punto a `d` m del muro `wall`, partiendo de `o` (el punto frente al mueble que devuelve fix(), a 1,0 m del muro); `lat` desplaza a lo largo del muro."""
    x, y, z = o
    g = 1.0 - d
    if wall == "N": return (x + lat, y, z - g)
    if wall == "S": return (x + lat, y, z + g)
    if wall == "W": return (x - g, y, z + lat)
    return (x + g, y, z + lat)


def tray_table(k, wall, pos, name, label, w=1.4, h=0.85, mat="metal"):
    """Bandeja (caja de herramientas) sobre una mesa pegada al muro. Devuelve el punto de interacción frente a la mesa."""
    o = fix(k, wall, pos, name, label, w=w, h=h, mat=mat)
    c = wall_pt(wall, o, 0.3)
    k.furniture("toolbox", name + "Box", (c[0], h, c[2]), face=FACE[wall])
    return o
