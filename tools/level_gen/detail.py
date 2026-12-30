"""Pasada de detalle para cualquier sala hecha con roomkit.Kit: estructura (zócalo, pilastras, vigas), instalaciones
(tuberías, lámparas, extintores), suciedad (calcomanías) y mobiliario por tema. Sirve para cumplir el estándar de
docs/ESTANDAR_DETALLE.md (el andén norte es la referencia) con una sola llamada:

    import detail
    detail.dress(k, -6, 6, -4, 4, 4.4, theme="workshop", seed=3)       # medidas REALES del interior (m)
    detail.dress(k, ..., sq=(0.75, 0.8))                                  # salas de La Maestranza (se comprimen solas)

Temas: workshop, infirmary, locker, guard, corridor, office, storage, bathroom. El centro de la sala (|z| < 1.4) queda libre
para caminar y para las puertas de los muros este y oeste. `avoid` = lista de (x, z, radio) donde no poner nada."""
import math
import random

THEMES = {
    "workshop":  {"dado": "rust", "wall": "old_bricks_wall", "items": ["workbench", "shelf_unit", "oil_barrel", "crate"]},
    "infirmary": {"dado": "tiles_wall", "wall": "plaster_wall", "items": ["cot", "cot", "shelf_unit", "filing_cabinet"]},
    "locker":    {"dado": "olive", "wall": "concrete_wall", "items": ["locker_row", "locker_row", "locker_row", "park_bench"]},
    "guard":     {"dado": "olive", "wall": "concrete_wall", "items": ["office_desk", "filing_cabinet", "shelf_unit"]},
    "corridor":  {"dado": "paint_red", "wall": "concrete_wall", "items": ["shelf_unit", "crate"]},
    "office":    {"dado": "wood", "wall": "plaster_wall", "items": ["office_desk", "filing_cabinet", "shelf_unit"]},
    "bathroom":  {"dado": "tiles_wall", "wall": "plaster_wall", "items": ["shelf_unit"]},
    "storage":   {"dado": "rust", "wall": "bricks_wall", "items": ["shelf_unit", "shelf_unit", "crate", "oil_barrel"]},
}
# Limpieza: sin calcomanías de relleno (agujeros, grietas, escombros); la sangre y las marcas con historia las pone cada sala a mano.
WALL_DECALS = []
FLOOR_DECALS = []
CLEAR = 1.4     # franja central libre (|z| < CLEAR)


def wall_window(k, name, x, z, wall, width=1.3, y=2.2, height=1.0, glass="window_night"):
    """Ventana de noche con reja pegada al muro. (x, z) = punto del plano del muro; wall = hacia dónde mira ('+z', '-z', '+x', '-x')."""
    along_x = wall[1] == "z"
    s = 1.0 if wall[0] == "+" else -1.0
    at = lambda l, yy, d: (x + l, yy, z + d * s) if along_x else (x + d * s, yy, z + l)
    size = lambda l, h, d: (l, h, d) if along_x else (d, h, l)
    k.mesh(name, "Detail", size(width, height, 0.03), k.s.res("res://levels/kit/materials/%s.tres" % glass, "Material"), at(0, y, 0.02))
    k.block(name + "Sill", "Detail", at(0, y - height / 2 - 0.04, 0.08), size(width + 0.2, 0.08, 0.16), "wood", solid=False)
    k.block(name + "Lintel", "Detail", at(0, y + height / 2 + 0.05, 0.05), size(width + 0.2, 0.1, 0.1), "wood", solid=False)
    for tag, l in (("L", -width / 2 - 0.04), ("R", width / 2 + 0.04)):
        k.block(name + "Jamb" + tag, "Detail", at(l, y, 0.05), size(0.08, height, 0.1), "wood", solid=False)
    n = max(3, int(width / 0.3))
    for j in range(n):
        k.block("%sBar%d" % (name, j), "Detail", at(-width / 2 + width * (j + 0.5) / n, y, 0.06), size(0.03, height, 0.03), "metal", solid=False)


# Fondo de cada mueble desde su origen hasta la espalda (m): con esto queda pegado al muro, ni metido ni a medio camino.
BACK = {"shelf_unit": 0.23, "workbench": 0.375, "filing_cabinet": 0.3, "office_desk": 0.375, "locker_row": 0.25, "crate": 0.45, "oil_barrel": 0.31,
        "notice_board": 0.025, "travel_poster": 0.02, "extinguisher": 0.045, "wall_clock": 0.025, "washbasin": 0.22, "toilet": 0.34, "mirror": 0.0,
        "mirror_broken": 0.0, "wall_pipe": 0.0, "drain_pump": 0.3, "fuel_tank": 0.65, "lever_frame": 0.3, "conductor_seat": 0.0, "mop_bucket": 0.21,
        "sack_pallet": 0.5, "cable_drum": 0.33, "track_diagram": 0.03, "plant_pot": 0.27, "cot": 0.43, "park_bench": 0.27, "vending_machine": 0.35, "ladder": 0.03}
FACE = {"+z": 0.0, "-z": math.pi, "+x": math.pi / 2, "-x": -math.pi / 2}


def against(k, name, group, scene, wall, along, y=0.0, plane=None, wainscot=0.0):
    """Pone un mueble de espaldas a un muro, a tamaño real y mirando a la sala. wall = hacia dónde mira ('+z' = muro norte, '-z' = sur,
    '+x' = oeste, '-x' = este); along = coordenada a lo largo del muro; plane = plano del muro si la sala no usa shell()."""
    if plane is None:
        x0, x1, z0, z1 = k.bounds
        plane = {"+z": z0, "-z": z1, "+x": x0, "-x": x1}[wall]
    at = plane + (1 if wall[0] == "+" else -1) * (BACK[scene] + wainscot + 0.002)
    k.prop(name, group, scene, (along, y, at) if wall[1] == "z" else (at, y, along), rot=(0, FACE[wall] + (math.pi if scene == "ladder" else 0.0), 0))   # la escalera apoya la punta en el muro


def dress(k, x0, x1, z0, z1, h, theme="workshop", seed=1, sq=(1.0, 1.0), avoid=(), doors_z=(0.0,), avoid_rects=(), extra=0, base_y=0.0, windows=True, outdoor=False, furniture=True, extinguisher=True, dado=True):
    rnd = random.Random(seed)
    avoid = list(avoid) + [(x, z, 0.9) for x, z in getattr(k, "_occupied", [])]   # spawns, puertas y objetos interactivos ya colocados
    sx, sz = sq
    T = THEMES[theme]
    W, D = x1 - x0, z1 - z0
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    P = lambda x, y, z: (x / sx, y, z / sz)           # real -> espacio de diseño (los envoltorios de Maestranza lo comprimen)
    inrect = lambda x, z, m: any(rx0 - m < x < rx1 + m and rz0 - m < z < rz1 + m for rx0, rx1, rz0, rz1 in avoid_rects)
    ok = lambda x, z, r=0.9: not inrect(x, z, 0.5) and all(math.hypot(x - ax, z - az) > r + ar for ax, az, ar in avoid) and all(abs(z - dz) > 1.3 or (x0 + 1.2 < x < x1 - 1.2) for dz in doors_z)

    # --- Estructura de muros: zócalo, moldura, pilastras y rodapié (N y S) ---
    for tag, zw, face in (("N", z0 + 0.03, 1.0), ("S", z1 - 0.03, -1.0)) if dado else ():
        k.block("DadoMid" + tag, "Detail", P(cx, 0.55, zw), (W - 0.1, 1.1, 0.05), T["dado"], solid=False)
        k.block("DadoCap" + tag, "Detail", P(cx, 1.12, zw + 0.02 * face), (W - 0.1, 0.06, 0.09), "wood", solid=False)
        k.block("Base" + tag, "Detail", P(cx, 0.07, zw + 0.02 * face), (W - 0.1, 0.14, 0.09), "concrete_wall", solid=False)
    for i, x in enumerate((x0 + W * 0.2, x0 + W * 0.55, x0 + W * 0.85) if windows else ()):
        if (abs(x - x0 - W * 0.5) > 0.6 or i != 1) and not inrect(x, z0 + 0.4, 0.8) and not outdoor:   # no sobre escaleras/balcones ni a la intemperie
            k.mesh("Window%d" % i, "Detail", (1.3, 1.0, 0.03), k.s.res("res://levels/kit/materials/window_night.tres", "Material"), P(x, 2.2, z0 + 0.1))
            k.block("Sill%d" % i, "Detail", P(x, 1.65, z0 + 0.12), (1.5, 0.08, 0.16), "wood", solid=False)
            k.block("Lintel%d" % i, "Detail", P(x, 2.78, z0 + 0.12), (1.5, 0.1, 0.16), "wood", solid=False)
            for j in range(4):
                k.block("Bar%d_%d" % (i, j), "Detail", P(x - 0.45 + j * 0.3, 2.2, z0 + 0.09), (0.035, 1.0, 0.035), "metal", solid=False)
    # --- Instalaciones: tubería, lámparas colgantes, extintor, aviso ---
    for i, x in enumerate((x0 + W * 0.28, x0 + W * 0.72)):
        k.light("CeilLight%d" % i, "Lights", P(x, h - 0.5, cz + (1.0 if i else -1.0)), (1.0, 0.84, 0.6), 0.9, 6.5)   # foco de techo sin malla: no tapa la cámara
    if extinguisher:
        k.prop("Extinguisher", "Detail", "extinguisher", P(x0 + 0.5, 0.35, z1 - 0.2), rot=(0, math.pi, 0))
    # (sin reloj de pared automático: los relojes se ponen a mano donde cuentan la historia)

    # --- Mobiliario por tema, en dos hileras contra los muros N y S ---
    slots = []
    for zrow, face, tag in ((z0 + 0.55, 0.0, "N"), (z1 - 0.55, math.pi, "S")):
        n = int((W - 2.4) // 1.6)
        for i in range(n):
            slots.append((x0 + 1.6 + i * 1.6 + rnd.uniform(-0.1, 0.1), zrow, face))
    rnd.shuffle(slots)
    placed = 0
    for scene in (T["items"] if furniture else ()):   # furniture=False: la sala pone sus muebles a mano
        while slots:
            x, z, face = slots.pop()
            if abs(z) >= CLEAR and ok(x, z):
                k.prop("%s%d" % (scene.title().replace("_", ""), placed), "Props", scene, P(x, base_y, z), rot=(0, face + rnd.uniform(-0.15, 0.15), 0))
                placed += 1
                break

    # Desorden extra (salas que piden más densidad): piezas distintas pegadas a los muros, lejos de la franja central.
    pool = list(dict.fromkeys(T["items"]))      # solo piezas del tema de la sala (nada de camas en un taller ni bancas de plaza en un baño)
    extra = 0     # sin desorden de relleno
    for i in range(extra):
        for _try in range(30):
            x = rnd.uniform(x0 + 0.7, x1 - 0.7)
            z = rnd.choice((z0 + rnd.uniform(0.4, 0.9), z1 - rnd.uniform(0.4, 0.9)))
            scene = pool[(i * 5 + seed) % len(pool)]
            big = scene in ("office_desk", "cot", "workbench", "locker_row", "shelf_unit", "park_bench", "filing_cabinet", "ladder")
            if abs(z) >= CLEAR * 0.6 and ok(x, z, 0.45 if big else -0.35):
                k.prop("Extra%d" % i, "Props", scene, P(x, base_y, z), rot=(0, rnd.uniform(0, 6.28), 0))
                avoid.append((x, z, 0.5))
                break
    # --- Suciedad: calcomanías en muros y piso ---
    walls = [("+z", z0 + 0.012, "N"), ("-z", z1 - 0.012, "S")]
    for i, tex in enumerate(WALL_DECALS):
        normal, zw, tag = walls[i % 2]
        x = x0 + 1.0 + rnd.random() * (W - 2.0)
        y = 0.9 + rnd.random() * 2.0
        k.decal("WallDirt%d" % i, tex, P(x, y, zw), rnd.uniform(0.9, 1.5), normal, rot=rnd.uniform(-0.3, 0.3), wear=0.3)
    for i, tex in enumerate(FLOOR_DECALS):
        x = x0 + 1.0 + rnd.random() * (W - 2.0)
        z = z0 + 0.8 + rnd.random() * (D - 1.6)
        k.decal("FloorDirt%d" % i, tex, P(x, base_y + 0.016, z), (rnd.uniform(1.0, 2.0), rnd.uniform(0.8, 1.4)), "up", rot=rnd.uniform(0, 3.1))
    # Rótulos en los muros (texto del mundo).
