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
    k.door_frame("Frame" + other, x, z, axis, width=width, wall_side=side, panel=panel, group="Interactables" if base_y else "Doors", base_y=base_y)
    kw = {}
    if key: kw["key"] = key
    if lock_id: kw["lock_id"] = lock_id
    if locked_text: kw["locked_text"] = locked_text
    if one_way: kw.update(one_way=True, one_way_origin=origin)
    if requires_flag: kw["requires_flag"] = True
    k.door("Door" + other, (x + dx, base_y, z + dz), M % other, "from_" + me, prompt=prompt, reach=1.3, marker=marker, metal_door=metal, **kw)
    sx, sz = x + dx * 2.3, z + dz * 2.3
    k.spawn("from_" + other, (sx, base_y + 0.05, sz), sp)
    k._links.append((sx, sz, 2.3)); k._links.append((x + dx, z + dz, 1.6))


def lever(k, name, pos, puzzle, lever_id, unlock_id="", required_flag="", blocked="La palanca no se mueve. Falta algo antes."):
    p = {"puzzle": k._puzzle_resource(puzzle), "lever_id": '"%s"' % lever_id, "reach": "1.2", "blocked_text": '"%s"' % blocked}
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


FILL = ["crate", "oil_barrel", "plant_pot", "extinguisher", "shelf_unit", "tire", "cable_drum", "filing_cabinet", "sandbags", "ladder", "notice_board", "park_bench"]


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


def finish(k, rid, theme, seed, extra=0, avoid_rects=(), avoid=(), dir="maestranza", fill=0, base=0.9):
    lamps(k, base=base)
    avoid = list(avoid) + list(k._links)
    detail.dress(k, -k.XR + 0.3, k.XR - 0.3, -k.ZR + 0.3, k.ZR - 0.3, k.H, theme=theme, seed=seed, extra=extra,
                 avoid_rects=list(avoid_rects), avoid=avoid)
    if fill:
        fill_walls(k, list(avoid_rects), fill, seed)
        for side in (-1, 1):                                    # ductos y soportes en los muros este y oeste
            for j, y in enumerate((k.H - 0.45, k.H - 0.8)):
                k.block("Conduit%d_%d" % (side > 0, j), "Details", (side * (k.XR - 0.12), y, 0.0), (0.1, 0.1, 2 * k.ZR - 0.8), "metal", solid=False)
            for q in range(5):
                z = -k.ZR + 0.8 + q * (2 * k.ZR - 1.6) / 4
                k.block("Bracket%d_%d" % (side > 0, q), "Details", (side * (k.XR - 0.12), k.H - 0.62, z), (0.12, 0.5, 0.1), "metal", solid=False)
    k.save(REPO + "/levels/%s/%s.tscn" % (dir, rid))
    print(rid + " ok")
