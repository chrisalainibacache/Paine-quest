import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
# Reja de la rampa del andén sur (salida del capítulo 1): portón de fierro de dos hojas con bisagras, cadena y candado.
# Las mallas se escriben en assets/props/gate/*.obj (una por material: pocas llamadas de dibujo) y la pieza en levels/kit/props/ramp_gate.tscn.
# Origen: en el piso, al centro del vano; el frente mira a +Z (el andén) y las hojas abren hacia -Z (la vía).
MESH_DIR = "assets/props/gate/"
SPAN = 1.47                 # entre centros de los pilares
POST = 0.09
LEAF = SPAN / 2 - POST / 2 - 0.022   # ancho de cada hoja
TOP = 1.9

class Mesh:
    """Malla simple con normales (suaves en lo redondo). m = transformación opcional punto/normal."""
    def __init__(self): self.v, self.n, self.f = [], [], []
    def quad(self, pts, nrm):
        i = len(self.v); self.v += pts; self.n += nrm; self.f += [(i, i + 1, i + 2), (i, i + 2, i + 3)]
    def box(self, c, s):
        h = [x / 2 for x in s]
        for ax in range(3):
            u, w = (ax + 1) % 3, (ax + 2) % 3
            for sg in (1, -1):
                pts = []
                for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)) if sg > 0 else ((-1, -1), (-1, 1), (1, 1), (1, -1)):
                    p = [0, 0, 0]; p[ax] = c[ax] + sg * h[ax]; p[u] = c[u] + a * h[u]; p[w] = c[w] + b * h[w]; pts.append(tuple(p))
                n = [0, 0, 0]; n[ax] = sg; self.quad(pts, [tuple(n)] * 4)
    def rod(self, x, z, y0, y1, r0, r1=None, seg=8):
        """Barra vertical (o cono si r1 = 0) con tapas."""
        r1 = r0 if r1 is None else r1
        ring = [(math.cos(2 * math.pi * i / seg), math.sin(2 * math.pi * i / seg)) for i in range(seg)]
        slope = (r0 - r1) / (y1 - y0); k = 1 / math.hypot(1, slope)
        for i in range(seg):
            a, b = ring[i], ring[(i + 1) % seg]
            P = lambda q, r, y: (x + q[0] * r, y, z + q[1] * r); N = lambda q: (q[0] * k, slope * k, q[1] * k)
            self.quad([P(b, r0, y0), P(a, r0, y0), P(a, r1, y1), P(b, r1, y1)], [N(b), N(a), N(a), N(b)])
            if r1 > 0: self.quad([P(a, r1, y1), (x, y1, z), (x, y1, z), P(b, r1, y1)], [(0, 1, 0)] * 4)
    def tube(self, path, r, seg=6, closed=True):
        """Alambre que sigue una curva (eslabones, arco del candado, argollas)."""
        sub = lambda a, b: tuple(a[i] - b[i] for i in range(3)); cross = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
        def unit(a):
            l = math.sqrt(sum(q * q for q in a)) or 1.0
            return tuple(q / l for q in a)
        m = len(path); rings = []; ref = None
        for i in range(m):
            t = unit(sub(path[(i + 1) % m] if closed or i < m - 1 else path[i], path[i - 1] if closed or i > 0 else path[i]))
            if ref is None: ref = unit(cross(t, (0.31, 0.83, 0.47)))
            u = unit(cross(cross(t, ref), t)); w = cross(t, u); ref = u
            rings.append([(tuple(path[i][k] + r * (math.cos(a) * u[k] + math.sin(a) * w[k]) for k in range(3)),
                           tuple(math.cos(a) * u[k] + math.sin(a) * w[k] for k in range(3))) for a in (2 * math.pi * j / seg for j in range(seg))])
        for i in range(m if closed else m - 1):
            A, B = rings[i], rings[(i + 1) % m]
            shift = min(range(seg), key=lambda s: sum((A[0][0][k] - path[i][k] - B[s][0][k] + path[(i + 1) % m][k]) ** 2 for k in range(3)))
            for j in range(seg):
                q = [A[j], A[(j + 1) % seg], B[(j + 1 + shift) % seg], B[(j + shift) % seg]]
                self.quad([p for p, _ in q], [n for _, n in q])
    def save(self, name):
        os.makedirs(os.path.join(REPO, MESH_DIR), exist_ok=True)
        # Vuelve a soldar los vértices iguales y descarta triángulos degenerados.
        pool, idx = {}, []
        for v, n in zip(self.v, self.n):
            key = "v %.4f %.4f %.4f" % tuple(x + 0.0 for x in v), "vn %.3f %.3f %.3f" % tuple(x + 0.0 for x in n)
            idx.append(pool.setdefault(key, len(pool) + 1))
        out = ["# generado por tools/level_gen/ramp_gate.py", "o " + name] + [k[0] for k in pool] + [k[1] for k in pool]
        where = {i: k[0] for k, i in pool.items()}
        for a, b, c in ((idx[a], idx[b], idx[c]) for a, b, c in self.f):
            if len({where[a], where[b], where[c]}) == 3: out.append("f %d//%d %d//%d %d//%d" % (a, a, b, b, c, c))
        open(os.path.join(REPO, MESH_DIR, name + ".obj"), "w").write("\n".join(out) + "\n")
        return "res://" + MESH_DIR + name + ".obj"

def leaf(side):
    """Hoja desde su bisagra (origen) hacia el centro. side: +1 izquierda, -1 derecha."""
    m = Mesh(); X = lambda x: x * side
    for x in (0.02, LEAF - 0.02):
        m.box((X(x), TOP / 2 + 0.05, 0), (0.042, TOP - 0.06, 0.042)); m.rod(X(x), 0, TOP + 0.02, TOP + 0.05, 0.03, 0.012)
    for y, h in ((0.13, 0.045), (0.96, 0.04), (1.12, 0.04), (1.62, 0.035), (TOP - 0.03, 0.045)):
        m.box((X(LEAF / 2), y, 0), (LEAF - 0.06, h, 0.03))
    n = 5; step = (LEAF - 0.04) / (n + 1)
    for i in range(1, n + 1):
        x = X(0.02 + i * step)
        m.rod(x, 0, 0.06, TOP + 0.03, 0.0115); m.rod(x, 0, TOP + 0.03, TOP + 0.055, 0.012, 0.024); m.rod(x, 0, TOP + 0.055, TOP + 0.16, 0.024, 0.0)
    for i in range(n + 1):   # argollas de fierro forjado entre los dos travesaños altos
        c = X(0.02 + (i + 0.5) * step); R = step / 2 - 0.013
        m.tube([(c + R * math.cos(a), 1.735 + R * 1.45 * math.sin(a), 0) for a in (2 * math.pi * j / 14 for j in range(14))], 0.0075, 5)
    m.box((X(LEAF - 0.075), 1.04, 0), (0.09, 0.2, 0.05))   # caja de la chapa
    return m

def link_path(c, t, n, length=0.074, width=0.046, k=10):
    """Eslabón: óvalo alargado en la dirección t, ancho en la dirección n."""
    out = []
    for j in range(k):
        a = 2 * math.pi * j / k; along = math.cos(a) * width / 2 + (length - width) / 2 * (1 if math.cos(a) > 0.01 else -1 if math.cos(a) < -0.01 else 0)
        out.append(tuple(c[i] + t[i] * along + n[i] * math.sin(a) * width / 2 for i in range(3)))
    return out

def chain(m, pts, wire=0.0085):
    """Cadena a lo largo de una curva dada por puntos (un eslabón por tramo, alternando el giro)."""
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]; d = tuple(b[k] - a[k] for k in range(3)); l = math.sqrt(sum(x * x for x in d)); t = tuple(x / l for x in d)
        up = (0, 1, 0) if abs(t[1]) < 0.8 else (0, 0, 1)
        s = (t[1] * up[2] - t[2] * up[1], t[2] * up[0] - t[0] * up[2], t[0] * up[1] - t[1] * up[0]); q = math.sqrt(sum(x * x for x in s)); s = tuple(x / q for x in s)
        w = (s[1] * t[2] - s[2] * t[1], s[2] * t[0] - s[0] * t[2], s[0] * t[1] - s[1] * t[0])
        r = math.pi / 4 if i % 2 else -math.pi / 4
        n = tuple(math.cos(r) * s[k] + math.sin(r) * w[k] for k in range(3))
        m.tube(link_path(tuple((a[k] + b[k]) / 2 for k in range(3)), t, n, l + 0.022), wire, 5)

def padlock(brass, steel, x, y, z, is_open):
    """Candado grande colgando: (x, y, z) = donde el arco toma la cadena."""
    top = y - 0.075
    brass.box((x, top - 0.05, z), (0.112, 0.1, 0.05)); brass.box((x, top - 0.05, z), (0.098, 0.112, 0.046))
    lift = 0.035 if is_open else 0.0
    arc = [(x - 0.034, top - 0.01, z), (x - 0.034, top + 0.035 + lift, z)] + [(x - 0.034 * math.cos(a), top + 0.045 + lift + 0.034 * math.sin(a), z) for a in (math.pi * j / 6 for j in range(7))] \
        + [(x + 0.034, top + (0.03 if is_open else -0.01), z)]
    steel.tube(arc, 0.0095, 6, closed=False)

s = Scene()
s.node("RampGate", "Node3D", script=s.res("res://levels/kit/ramp_gate.gd", "Script"))
KIT = lambda n: s.res("res://levels/kit/materials/%s.tres" % n, "Material")
def smat(c, rough, metal=0.0, emit=0.0):
    d = {"albedo_color": col(c), "roughness": fmt(rough), "metallic": fmt(metal)}
    if emit: d.update({"emission_enabled": "true", "emission": col(c), "emission_energy_multiplier": fmt(emit)})
    return s.subres("StandardMaterial3D", d)
IRON = KIT("gate_iron"); RUST = KIT("rust"); STEEL = smat((0.72, 0.74, 0.76), 0.32, 0.55); BRASS = smat((0.86, 0.62, 0.2), 0.35, 0.45); DARK = smat((0.03, 0.03, 0.03), 0.9)
def part(name, parent, mesh, material, pos=None):
    p = {"mesh": s.res(mesh, "ArrayMesh"), "material_override": material}
    if pos: p["position"] = v3(pos)
    s.node(name, "MeshInstance3D", parent, **p)

# Marco fijo: dos pilares con remate y placa apernada al piso.
frame = Mesh(); worn = Mesh()
for sx in (-1, 1):
    x = sx * SPAN / 2
    frame.box((x, 1.09, 0), (POST, 2.18, POST)); frame.box((x, 2.195, 0), (POST + 0.04, 0.035, POST + 0.04))
    frame.rod(x, 0, 2.21, 2.25, 0.02, 0.045); frame.rod(x, 0, 2.25, 2.3, 0.045, 0.015)
    worn.box((x, 0.022, 0), (0.2, 0.044, 0.2))
    for bx in (-0.075, 0.075):
        for bz in (-0.075, 0.075): worn.rod(x + bx, bz, 0.044, 0.062, 0.013, seg=6)
    for y in (0.34, 1.52):   # bisagras: pletina en el pilar y pasador
        worn.box((x - sx * 0.02, y, 0.028), (0.13, 0.055, 0.045)); worn.rod(x - sx * (POST / 2 + 0.008), 0.03, y - 0.075, y + 0.075, 0.019)
part("Frame", ".", frame.save("gate_frame"), IRON); part("Hinges", ".", worn.save("gate_hinges"), RUST)
for tag, side in (("L", 1), ("R", -1)):
    s.node("Leaf" + tag, "Node3D", ".", position=v3((-side * (SPAN / 2 - POST / 2 - 0.012), 0, 0)))
    part("Bars", "Leaf" + tag, leaf(side).save("gate_leaf_" + tag.lower()), IRON)
    strap = Mesh()
    for y in (0.34, 1.52): strap.box((side * 0.1, y, 0.026), (0.22, 0.04, 0.012)); strap.rod(side * 0.07, 0.034, y - 0.008, y + 0.008, 0.011, seg=6); strap.rod(side * 0.17, 0.034, y - 0.008, y + 0.008, 0.011, seg=6)
    part("Straps", "Leaf" + tag, strap.save("gate_straps_" + tag.lower()), RUST)
# Chapa esmaltada en la hoja derecha.
s.node("Plate", "Node3D", "LeafR", position=v3((-LEAF / 2, 1.37, 0.03)))
for name, size, c, z in (("Back", (0.5, 0.27, 0.008), (0.62, 0.07, 0.05), 0), ("Face", (0.47, 0.24, 0.008), (0.86, 0.84, 0.76), 0.003)):
    s.node(name, "MeshInstance3D", "LeafR/Plate", mesh=s.subres("BoxMesh", {"size": v3(size)}), material_override=smat(c, 0.5), position=v3((0, 0, z)))
for name, y, txt, size, c in (("Line0", 0.055, "PROHIBIDO", 40, (0.62, 0.05, 0.04)), ("Line1", -0.045, "BAJAR A LA VÍA", 28, (0.1, 0.1, 0.1))):
    s.node(name, "Label3D", "LeafR/Plate", position=v3((0, y, 0.0085)), text='"%s"' % txt, font_size=str(size), pixel_size="0.002", modulate=col(c), outline_size="0", shaded="true")

# Cadena nueva alrededor de los dos largueros, con el candado al frente. Se ve solo mientras está cerrada.
s.node("Closed", "Node3D", ".")
steel, brass = Mesh(), Mesh()
for y, tilt in ((1.045, 0.03), (0.985, -0.025)):
    n = 9; loop = [(0.105 * math.cos(a), y + tilt * math.sin(a * 2) - 0.02 * max(0, math.sin(a)), 0.012 + 0.08 * math.sin(a)) for a in (2 * math.pi * j / n for j in range(n + 1))]
    chain(steel, loop)
chain(steel, [(-0.1, 1.0 - 0.056 * i, 0.075 + 0.004 * (i % 2)) for i in range(6)])
padlock(brass, steel, 0.02, 0.98, 0.105, False)
part("Chain", "Closed", steel.save("gate_chain_closed"), STEEL); part("Padlock", "Closed", brass.save("gate_padlock_closed"), BRASS)
key = Mesh(); key.box((0.02, 0.862, 0.131), (0.012, 0.03, 0.003)); key.box((0.02, 0.872, 0.131), (0.022, 0.018, 0.003))
part("Keyhole", "Closed", key.save("gate_keyhole"), DARK)
# Abierta: la cadena queda colgando de la hoja izquierda con el candado suelto en la punta.
s.node("Hanging", "Node3D", "LeafL", visible="false")
steel, brass = Mesh(), Mesh(); x0 = LEAF - 0.02
chain(steel, [(x0 + 0.05 * math.cos(a), 1.04 + 0.012 * math.sin(a), 0.05 * math.sin(a)) for a in (2 * math.pi * j / 6 for j in range(7))])
chain(steel, [(x0 + 0.004 * (i % 2), 1.03 - 0.056 * i, 0.055) for i in range(9)])
padlock(brass, steel, x0, 0.6, 0.06, True)
part("Chain", "LeafL/Hanging", steel.save("gate_chain_open"), STEEL); part("Padlock", "LeafL/Hanging", brass.save("gate_padlock_open"), BRASS)
s.save(REPO + "/levels/kit/props/ramp_gate.tscn")
print("ramp gate ok")
