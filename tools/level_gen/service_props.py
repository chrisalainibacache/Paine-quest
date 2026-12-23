import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
OUT = REPO + "/levels/kit/props/"
# Objetos de servicio con medidas reales: baño, bodega, combustible, drenaje, señales. Reemplazan los rellenos que no decían nada de la sala.
# Miran hacia +Z. Origen: en el piso las que van paradas (la espalda en z negativo), en el muro las colgadas (z = 0 es el muro).

def mesh(s, name, parent, kind, props, material, pos, rot=None):
    p = {"position": v3(pos)}
    if rot: p["rotation"] = v3(rot)
    p["mesh"] = s.subres(kind, props); p["material_override"] = material
    s.node(name, "MeshInstance3D", parent, **p)

def smat(s, c, rough=0.8, emit=None, metal=0.0):
    d = {"albedo_color": col(c), "roughness": fmt(rough), "metallic": fmt(metal)}
    if emit: d.update({"emission_enabled": "true", "emission": col(emit[0]), "emission_energy_multiplier": fmt(emit[1])})
    return s.subres("StandardMaterial3D", d)

def tex(s, name):
    return s.res("res://levels/kit/materials/%s.tres" % name, "Material")

def box(s, name, parent, size, mat, pos, rot=None):
    mesh(s, name, parent, "BoxMesh", {"size": v3(size)}, mat, pos, rot)

def cyl(s, name, parent, r, h, mat, pos, rot=None, seg=12, top=None):
    mesh(s, name, parent, "CylinderMesh", {"top_radius": fmt(r if top is None else top), "bottom_radius": fmt(r), "height": fmt(h),
                                           "radial_segments": str(seg), "rings": "1"}, mat, pos, rot)

def solid(s, size, pos, name="Col"):
    s.node(name, "StaticBody3D", ".", position=v3(pos))
    s.node("Shape", "CollisionShape3D", name, shape=s.subres("BoxShape3D", {"size": v3(size)}))

ACROSS = (0, 0, math.pi / 2)      # cilindro acostado a lo largo de X
FORWARD = (math.pi / 2, 0, 0)     # cilindro apuntando a Z

# --- Lavamanos de pedestal, 0,56 m de ancho y 0,85 m de alto, con la llave del lado del muro
s = Scene(); s.node("Washbasin", "Node3D")
china = smat(s, (0.78, 0.77, 0.72), 0.3); inner = smat(s, (0.6, 0.59, 0.54), 0.35); chrome = smat(s, (0.6, 0.6, 0.58), 0.25, metal=0.9)
cyl(s, "Pedestal", ".", 0.11, 0.66, china, (0, 0.33, -0.1), top=0.09)
box(s, "Bowl", ".", (0.56, 0.17, 0.44), china, (0, 0.74, 0.0)); box(s, "Splash", ".", (0.56, 0.08, 0.06), china, (0, 0.86, -0.19))
box(s, "Basin", ".", (0.42, 0.006, 0.28), inner, (0, 0.827, 0.03)); cyl(s, "Drain", ".", 0.02, 0.004, chrome, (0, 0.832, 0.03), seg=8)
cyl(s, "TapPost", ".", 0.014, 0.12, chrome, (0, 0.88, -0.14), seg=8); cyl(s, "Spout", ".", 0.012, 0.13, chrome, (0, 0.935, -0.08), rot=FORWARD, seg=8)
box(s, "Handle", ".", (0.09, 0.014, 0.02), chrome, (0, 0.95, -0.14))
solid(s, (0.56, 0.84, 0.44), (0, 0.42, 0))
s.save(OUT + "washbasin.tscn")

# --- Inodoro con estanque y tapa levantada
s = Scene(); s.node("Toilet", "Node3D")
china = smat(s, (0.78, 0.77, 0.72), 0.3); water = smat(s, (0.16, 0.13, 0.08), 0.15); seat = smat(s, (0.09, 0.08, 0.07), 0.5)
cyl(s, "Foot", ".", 0.13, 0.36, china, (0, 0.18, 0.0), top=0.17); cyl(s, "Bowl", ".", 0.19, 0.08, china, (0, 0.38, 0.05), top=0.2, seg=16)
cyl(s, "Seat", ".", 0.2, 0.02, seat, (0, 0.43, 0.05), seg=16); cyl(s, "Water", ".", 0.14, 0.004, water, (0, 0.443, 0.05), seg=16)
box(s, "Lid", ".", (0.36, 0.4, 0.02), seat, (0, 0.64, -0.13), rot=(-0.12, 0, 0))
box(s, "Tank", ".", (0.38, 0.36, 0.17), china, (0, 0.6, -0.25)); box(s, "TankLid", ".", (0.4, 0.03, 0.19), china, (0, 0.795, -0.25))
box(s, "Neck", ".", (0.2, 0.42, 0.18), china, (0, 0.21, -0.2))
solid(s, (0.4, 0.8, 0.6), (0, 0.4, -0.05))
s.save(OUT + "toilet.tscn")

# --- Espejo de baño (0,6 x 0,8), sano y roto. El roto trae la trizadura y el mensaje en lápiz labial.
def mirror(filename, broken):
    s = Scene(); s.node("Mirror", "Node3D")
    glass = smat(s, (0.42, 0.47, 0.49), 0.12, metal=0.35); frame = smat(s, (0.3, 0.3, 0.29), 0.4, metal=0.7)
    box(s, "Glass", ".", (0.6, 0.8, 0.012), glass, (0, 0, 0.008))
    for i, (w, h, x, y) in enumerate([(0.64, 0.02, 0, 0.41), (0.64, 0.02, 0, -0.41), (0.02, 0.8, 0.31, 0), (0.02, 0.8, -0.31, 0)]):
        box(s, "Frame%d" % i, ".", (w, h, 0.024), frame, (x, y, 0.012))
    if broken:
        crack = smat(s, (0.02, 0.02, 0.02), 0.6); lip = smat(s, (0.55, 0.02, 0.06), 0.6)
        for i, a in enumerate((0.2, 0.95, 1.7, 2.5, 3.4, 4.2, 5.0, 5.7)):
            l = 0.26 + 0.05 * (i % 3)
            box(s, "Crack%d" % i, ".", (l, 0.005, 0.002), crack, (0.1 + math.cos(a) * l / 2, 0.16 + math.sin(a) * l / 2, 0.0155), rot=(0, 0, a))
        for i, (y, w) in enumerate([(0.02, 0.4), (-0.06, 0.34), (-0.14, 0.2), (-0.28, 0.3)]):   # renglones del mensaje de Rosa
            n = int(w / 0.05)
            for j in range(n):
                box(s, "Ink%d_%d" % (i, j), ".", (0.012, 0.045 if (i + j) % 3 else 0.03, 0.002), lip, (-w / 2 + 0.05 * j, y, 0.0156), rot=(0, 0, 0.5 if j % 2 else -0.35))
    s.save(OUT + filename)
mirror("mirror.tscn", False); mirror("mirror_broken.tscn", True)

# --- Par de zapatos (los del cubículo cerrado)
s = Scene(); s.node("Shoes", "Node3D")
leather = smat(s, (0.06, 0.045, 0.035), 0.45); sole = smat(s, (0.02, 0.02, 0.02), 0.8)
for i, (x, a) in enumerate(((-0.09, 0.12), (0.09, -0.2))):
    p = "Foot%d" % i
    s.node(p, "Node3D", ".", position=v3((x, 0, 0)), rotation=v3((0, a, 0)))
    box(s, "Sole", p, (0.095, 0.022, 0.28), sole, (0, 0.011, 0)); box(s, "Toe", p, (0.09, 0.055, 0.13), leather, (0, 0.05, 0.07)); box(s, "Heel", p, (0.085, 0.085, 0.14), leather, (0, 0.064, -0.065))
s.save(OUT + "shoes.tscn")

# --- Balde con trapero (el palo apoyado en el muro de atrás)
s = Scene(); s.node("MopBucket", "Node3D")
zinc = smat(s, (0.36, 0.38, 0.39), 0.45, metal=0.7); water = smat(s, (0.1, 0.09, 0.07), 0.2); stick = smat(s, (0.42, 0.3, 0.17), 0.85); rag = smat(s, (0.38, 0.36, 0.32), 0.95)
cyl(s, "Bucket", ".", 0.12, 0.28, zinc, (0, 0.14, 0), top=0.16, seg=14); cyl(s, "Water", ".", 0.15, 0.004, water, (0, 0.281, 0), seg=14)
cyl(s, "Rag", ".", 0.1, 0.12, rag, (0, 0.3, 0.02), top=0.03, seg=8); cyl(s, "Stick", ".", 0.013, 1.25, stick, (0, 0.93, -0.09), rot=(-0.17, 0, 0), seg=6)
s.save(OUT + "mop_bucket.tscn")

# --- Carro de equipaje de andén: plataforma de tablas a 0,49 m, ruedas de 0,4 m y manillar
s = Scene(); s.node("LuggageCart", "Node3D")
iron = tex(s, "iron_green"); tyre = smat(s, (0.05, 0.05, 0.05), 0.85); hub = smat(s, (0.35, 0.16, 0.08), 0.7, metal=0.5)
for i in range(5):
    box(s, "Plank%d" % i, ".", (2.0, 0.04, 0.19), tex(s, "planks"), (0, 0.47, -0.4 + i * 0.2))
for i, z in enumerate((-0.42, 0.42)):
    box(s, "Rail%d" % i, ".", (1.96, 0.07, 0.05), iron, (0, 0.415, z))
for i, x in enumerate((-0.7, 0.7)):
    box(s, "Axle%d" % i, ".", (0.05, 0.05, 0.98), iron, (x, 0.36, 0)); box(s, "Post%d" % i, ".", (0.07, 0.22, 0.6), iron, (x, 0.3, 0))
    for j, z in enumerate((-0.46, 0.46)):
        cyl(s, "Wheel%d%d" % (i, j), ".", 0.2, 0.07, tyre, (x, 0.2, z), rot=FORWARD, seg=16); cyl(s, "Hub%d%d" % (i, j), ".", 0.08, 0.09, hub, (x, 0.2, z), rot=FORWARD, seg=10)
for i, z in enumerate((-0.4, 0.4)):
    box(s, "HandlePost%d" % i, ".", (0.04, 0.62, 0.04), iron, (-0.98, 0.78, z))
box(s, "HandleBar", ".", (0.05, 0.05, 0.86), iron, (-0.98, 1.08, 0)); box(s, "HandleMid", ".", (0.03, 0.03, 0.8), iron, (-0.98, 0.8, 0))
solid(s, (2.0, 0.49, 1.0), (0, 0.245, 0))
s.save(OUT + "luggage_cart.tscn")

# --- Juego de escritorio: lámpara, carpeta y papeles (origen: sobre la mesa)
s = Scene(); s.node("DeskSet", "Node3D")
black = smat(s, (0.06, 0.06, 0.06), 0.45); green = smat(s, (0.1, 0.3, 0.17), 0.3, emit=((0.16, 0.42, 0.22), 0.5)); paper = smat(s, (0.82, 0.79, 0.68), 0.9); felt = smat(s, (0.16, 0.25, 0.18), 0.95)
box(s, "Blotter", ".", (0.6, 0.008, 0.42), felt, (0, 0.004, 0.05)); box(s, "SheetA", ".", (0.21, 0.004, 0.297), paper, (-0.08, 0.01, 0.06), rot=(0, 0.18, 0)); box(s, "SheetB", ".", (0.21, 0.004, 0.297), paper, (0.12, 0.014, 0.03), rot=(0, -0.1, 0))
box(s, "Folders", ".", (0.24, 0.07, 0.32), smat(s, (0.42, 0.33, 0.18), 0.9), (0.55, 0.035, 0.0), rot=(0, 0.12, 0))
cyl(s, "LampBase", ".", 0.09, 0.025, black, (-0.5, 0.0125, -0.1)); cyl(s, "LampPost", ".", 0.012, 0.34, black, (-0.5, 0.19, -0.1), seg=8)
cyl(s, "LampShade", ".", 0.075, 0.3, green, (-0.5, 0.38, -0.06), rot=ACROSS)
s.save(OUT + "desk_set.tscn")

# --- Estanque de petróleo acostado sobre dos cunas, con sus tres válvulas al frente
s = Scene(); s.node("FuelTank", "Node3D")
paint = smat(s, (0.24, 0.27, 0.25), 0.55, metal=0.45); band = smat(s, (0.12, 0.12, 0.11), 0.6, metal=0.6); red = smat(s, (0.5, 0.06, 0.04), 0.5); pipe = smat(s, (0.28, 0.27, 0.25), 0.5, metal=0.6)
cyl(s, "Tank", ".", 0.6, 2.5, paint, (0, 1.05, -0.05), rot=ACROSS, seg=20)
for i, x in enumerate((-1.29, 1.29)):
    cyl(s, "End%d" % i, ".", 0.5, 0.1, paint, (x, 1.05, -0.05), rot=ACROSS, seg=20)
for i, x in enumerate((-0.85, 0.85)):
    cyl(s, "Band%d" % i, ".", 0.615, 0.08, band, (x, 1.05, -0.05), rot=ACROSS, seg=20); box(s, "Cradle%d" % i, ".", (0.22, 0.62, 1.0), tex(s, "concrete_wall"), (x, 0.31, -0.05))
cyl(s, "Manifold", ".", 0.05, 1.5, pipe, (0, 0.5, 0.62), rot=ACROSS)
for i, x in enumerate((-0.5, 0.0, 0.5)):
    cyl(s, "Drop%d" % i, ".", 0.04, 0.5, pipe, (x, 0.72, 0.62), seg=8); cyl(s, "Stub%d" % i, ".", 0.04, 0.2, pipe, (x, 0.95, 0.56), rot=FORWARD, seg=8)
    cyl(s, "Wheel%d" % i, ".", 0.1, 0.022, red, (x, 0.74, 0.72), rot=FORWARD, seg=14); cyl(s, "Stem%d" % i, ".", 0.016, 0.1, band, (x, 0.74, 0.68), rot=FORWARD, seg=6)
for i, x in enumerate((-0.72, 0.72)):
    cyl(s, "Leg%d" % i, ".", 0.035, 0.5, pipe, (x, 0.25, 0.62), seg=8)
solid(s, (2.6, 1.66, 1.2), (0, 0.83, -0.05)); solid(s, (1.5, 0.8, 0.14), (0, 0.4, 0.64), name="ColValves")
s.save(OUT + "fuel_tank.tscn")

# --- Bomba de achique sobre zócalo, con el tubo que sube por el muro
s = Scene(); s.node("DrainPump", "Node3D")
motor = smat(s, (0.13, 0.24, 0.3), 0.5, metal=0.4); iron = smat(s, (0.22, 0.2, 0.18), 0.6, metal=0.6); red = smat(s, (0.5, 0.06, 0.04), 0.5)
box(s, "Plinth", ".", (1.1, 0.16, 0.6), tex(s, "concrete_wall"), (0, 0.08, 0))
cyl(s, "Motor", ".", 0.17, 0.46, motor, (-0.24, 0.35, 0), rot=ACROSS, seg=16)
for i in range(4):
    cyl(s, "Fin%d" % i, ".", 0.18, 0.02, motor, (-0.4 + i * 0.1, 0.35, 0), rot=ACROSS, seg=16)
box(s, "Feet", ".", (0.4, 0.06, 0.3), iron, (-0.24, 0.19, 0)); cyl(s, "Shaft", ".", 0.03, 0.14, iron, (0.06, 0.35, 0), rot=ACROSS, seg=8)
cyl(s, "Volute", ".", 0.2, 0.16, iron, (0.22, 0.36, 0), rot=ACROSS, seg=18); cyl(s, "Riser", ".", 0.06, 2.5, iron, (0.22, 1.7, -0.2), seg=12); cyl(s, "RiserElbow", ".", 0.06, 0.26, iron, (0.22, 0.5, -0.1), rot=FORWARD, seg=12)
cyl(s, "Suction", ".", 0.06, 0.24, iron, (0.42, 0.36, 0), rot=ACROSS, seg=12); cyl(s, "SuctionDrop", ".", 0.06, 0.4, iron, (0.5, 0.2, 0), seg=12)
cyl(s, "Valve", ".", 0.1, 0.022, red, (0.22, 1.25, -0.06), rot=FORWARD, seg=14); cyl(s, "ValveStem", ".", 0.016, 0.1, iron, (0.22, 1.25, -0.11), rot=FORWARD, seg=6)
for i, y in enumerate((0.95, 1.9, 2.75)):
    box(s, "Clamp%d" % i, ".", (0.18, 0.05, 0.13), iron, (0.22, y, -0.235))
solid(s, (1.1, 0.6, 0.6), (0, 0.3, 0))
s.save(OUT + "drain_pump.tscn")

# --- Rejilla de canaleta de 1 m (tramos que se ponen en fila) a ras de piso
s = Scene(); s.node("DrainGrate", "Node3D")
hole = smat(s, (0.012, 0.014, 0.016), 0.25); iron = smat(s, (0.2, 0.19, 0.17), 0.6, metal=0.6)
box(s, "Channel", ".", (1.0, 0.006, 0.34), hole, (0, 0.005, 0))
for i, z in enumerate((-0.18, 0.18)):
    box(s, "Edge%d" % i, ".", (1.0, 0.02, 0.03), iron, (0, 0.01, z))
for i in range(12):
    box(s, "Bar%d" % i, ".", (0.03, 0.016, 0.34), iron, (-0.46 + i * 0.0836, 0.011, 0))
s.save(OUT + "drain_grate.tscn")

# --- Tramo de cañería de muro, 3 m, con abrazaderas y uniones (z = 0 es el muro)
s = Scene(); s.node("WallPipe", "Node3D")
iron = smat(s, (0.24, 0.21, 0.18), 0.65, metal=0.55); clamp = smat(s, (0.12, 0.12, 0.12), 0.6, metal=0.5)
cyl(s, "Pipe", ".", 0.07, 3.0, iron, (0, 0, 0.09), rot=ACROSS, seg=14)
for i, x in enumerate((-1.45, 1.45)):
    cyl(s, "Flange%d" % i, ".", 0.105, 0.05, iron, (x, 0, 0.105), rot=ACROSS, seg=14)
for i, x in enumerate((-0.8, 0.8)):
    box(s, "Clamp%d" % i, ".", (0.05, 0.2, 0.18), clamp, (x, 0, 0.09))
s.save(OUT + "wall_pipe.tscn")

# --- Bastidor de palancas de cambio, 8 palancas de 1,2 m sobre una base de fierro (que no parezca un sillón)
s = Scene(); s.node("LeverFrame", "Node3D")
iron = tex(s, "gate_iron"); steel = smat(s, (0.5, 0.5, 0.48), 0.3, metal=0.85); brass = smat(s, (0.5, 0.38, 0.16), 0.35, metal=0.8)
cols = [smat(s, c, 0.45) for c in ((0.5, 0.05, 0.04), (0.1, 0.18, 0.36), (0.55, 0.45, 0.1), (0.06, 0.06, 0.06))]
box(s, "Bed", ".", (3.4, 0.12, 0.6), iron, (0, 0.06, 0)); box(s, "Top", ".", (3.4, 0.06, 0.5), iron, (0, 0.42, 0))
for i, x in enumerate((-1.65, -0.55, 0.55, 1.65)):
    box(s, "Web%d" % i, ".", (0.07, 0.3, 0.48), iron, (x, 0.27, 0))
for i in range(8):
    x = -1.4 + i * 0.4
    a = 0.3 if i in (2, 5) else -0.22        # dos quedaron tiradas: vía libre al norte
    y, z = 0.45, 0.0
    L = 0.95
    box(s, "Slot%d" % i, ".", (0.05, 0.012, 0.4), smat(s, (0.02, 0.02, 0.02), 0.8), (x, 0.455, 0))
    box(s, "Rod%d" % i, ".", (0.035, L, 0.05), cols[(i * 3 + 1) % 4], (x, y + math.cos(a) * L / 2, z + math.sin(a) * L / 2), rot=(a, 0, 0))
    cyl(s, "Grip%d" % i, ".", 0.022, 0.24, steel, (x, y + math.cos(a) * (L + 0.1), z + math.sin(a) * (L + 0.1)), rot=(a, 0, 0), seg=8)
    box(s, "Plate%d" % i, ".", (0.12, 0.07, 0.012), brass, (x, 0.35, 0.256))
solid(s, (3.4, 1.3, 0.6), (0, 0.65, 0))
s.save(OUT + "lever_frame.tscn")

# --- Asiento abatible del conductor, fijado al muro (el estuche queda debajo)
s = Scene(); s.node("ConductorSeat", "Node3D")
cloth = tex(s, "seat_fabric"); steel = smat(s, (0.3, 0.31, 0.32), 0.4, metal=0.7)
box(s, "Seat", ".", (0.5, 0.07, 0.42), cloth, (0, 0.5, 0.23)); box(s, "Back", ".", (0.5, 0.5, 0.06), cloth, (0, 0.86, 0.03)); box(s, "Hinge", ".", (0.5, 0.04, 0.05), steel, (0, 0.455, 0.03))
for i, x in enumerate((-0.2, 0.2)):
    box(s, "Strut%d" % i, ".", (0.025, 0.36, 0.025), steel, (x, 0.32, 0.17), rot=(0.75, 0, 0))
s.save(OUT + "conductor_seat.tscn")

# --- Caja de empalmes abierta, con la tapa colgando y los cables arrancados (z = 0 es el muro; origen en el centro de la caja)
s = Scene(); s.node("JunctionBox", "Node3D")
steel = smat(s, (0.3, 0.32, 0.31), 0.5, metal=0.5); inside = smat(s, (0.03, 0.03, 0.03), 0.9); copper = smat(s, (0.5, 0.24, 0.1), 0.35, metal=0.8)
wires = [smat(s, c, 0.6) for c in ((0.45, 0.04, 0.04), (0.05, 0.05, 0.05), (0.06, 0.12, 0.4), (0.5, 0.42, 0.06))]
box(s, "Back", ".", (0.4, 0.5, 0.012), inside, (0, 0, 0.008))
for i, (w, h, x, y) in enumerate([(0.4, 0.02, 0, 0.24), (0.4, 0.02, 0, -0.24), (0.02, 0.5, 0.19, 0), (0.02, 0.5, -0.19, 0)]):
    box(s, "Side%d" % i, ".", (w, h, 0.12), steel, (x, y, 0.06))
box(s, "Lid", ".", (0.39, 0.49, 0.012), steel, (-0.325, 0, 0.255), rot=(0, -1.95, 0))
cyl(s, "Conduit", ".", 0.02, 0.9, steel, (0.08, 0.7, 0.05), seg=8)
for i, x in enumerate((-0.12, -0.05, 0.03, 0.1)):
    L = 0.3 + 0.08 * (i % 3)
    cyl(s, "Wire%d" % i, ".", 0.007, L, wires[i], (x, 0.08 - L / 2, 0.07 + 0.02 * (i % 2)), rot=(0.18, 0, 0.12 * (i - 1.5)), seg=5)
    cyl(s, "Tip%d" % i, ".", 0.005, 0.035, copper, (x + 0.12 * (i - 1.5) * (L / 2 + 0.01), 0.08 - L - 0.01, 0.07 + 0.02 * (i % 2) - 0.18 * L / 2), seg=5)
s.save(OUT + "junction_box.tscn")
print("service props ok")
