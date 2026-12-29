"""La pistola de Isabella para los primeros planos: la misma 9 mm negra del juego, pero con la corredera, el cargador y el cañón aparte y con los cantos
redondeados (la del juego es de cajas y de cerca se nota). Escribe levels/kit/props/meshes/pistola_*.obj y levels/kit/live/pistola/*.tscn.
Cañón hacia +Z, arriba +Y, costado izquierdo +X; el origen queda donde calza la horquilla de la mano. Medidas de una 9 mm de servicio (metros).
Uso: python3 tools/cinematics/pistola.py"""
import os
import numpy as np
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
MALLAS, ESCENAS = "levels/kit/props/meshes", "levels/kit/live/pistola"
MAT = dict(acero=((.115, .122, .135), .72, .42, .3), gastado=((.30, .31, .32), .92, .34, .3), marco=((.052, .052, .057), .0, .55, .3), goma=((.040, .038, .038), .0, .82, 1.2), hueco=((.006, .006, .007), .0, .9, 0),
           canon=((.42, .42, .41), .95, .24, .2), punto=((.78, .82, .74), .0, .5, 0), bronce=((.62, .42, .15), .95, .28, 0))
v = lambda *a: np.array(a, float)


class Malla:
    def __init__(s): s.f = []   # (material, [puntos])
    def cara(s, m, *p): s.f.append((m, [np.asarray(q, float) for q in p]))
    def tubo(s, anillos, mat, tapa="ambas", mats=None):
        """une anillos de igual cantidad de puntos. `mats`: {lado del anillo: material}."""
        n = len(anillos[0]); c = lambda i: (mats or {}).get(i, mat)
        for a, b in zip(anillos, anillos[1:]):
            for i in range(n): j = (i + 1) % n; s.cara(c(i), a[i], a[j], b[j], b[i])
        for quien, an, inv in (("ini", anillos[0], True), ("fin", anillos[-1], False)):
            if tapa in ("ambas", quien):
                m = np.mean(an, 0)
                for i in range(n): j = (i + 1) % n; s.cara(mat, *((m, an[j], an[i]) if inv else (m, an[i], an[j])))
    def caja(s, c, h, mat, b=.0006, canto=None):
        """caja con canto redondeado, a lo largo de Z."""
        x, y, z = h; r = lambda e: [v(c[0] + sx * (x - e) + 0, c[1] + sy * (y - e), 0) for sx, sy in ((1, -1), (1, 1), (-1, 1), (-1, -1))]
        def anillo(e, z_):
            out = []
            for sx, sy, orden in ((1, -1, 0), (1, 1, 1), (-1, 1, 0), (-1, -1, 1)):
                p, q = v(c[0] + sx * (x - e - b), c[1] + sy * (y - e), z_), v(c[0] + sx * (x - e), c[1] + sy * (y - e - b), z_); out += [p, q] if orden == 0 else [q, p]
            return out
        an = [anillo(b, c[2] - z), anillo(0, c[2] - z + b), anillo(0, c[2] + z - b), anillo(b, c[2] + z)]; s.tubo(an, mat, mats={0: canto or mat, 2: canto or mat, 4: canto or mat, 6: canto or mat})
    def guarda(s, nombre):
        P = []; N = []; idx = {}; caras = {}
        normales = []
        for m, p in s.f:
            q = np.array(p); n = np.zeros(3)
            for i in range(len(q)): a, b = q[i], q[(i + 1) % len(q)]; n += np.cross(a, b)
            normales.append(n / max(np.linalg.norm(n), 1e-12))
        cerca = {}
        for k, (m, p) in enumerate(s.f):
            for q in p: cerca.setdefault(tuple(np.round(q * 1e5).astype(int)), []).append(k)
        for k, (m, p) in enumerate(s.f):
            f = []
            for q in p:
                nn = sum((normales[j] for j in cerca[tuple(np.round(q * 1e5).astype(int))] if normales[j] @ normales[k] > .76), np.zeros(3)); P.append(q); N.append(nn / max(np.linalg.norm(nn), 1e-12)); f.append(len(P))
            caras.setdefault(m, []).append(f)
        ruta = "%s/%s.obj" % (MALLAS, nombre); out = ["v %.6f %.6f %.6f" % tuple(p) for p in P] + ["vn %.4f %.4f %.4f" % tuple(n) for n in N]
        for m, fs in caras.items(): out += ["usemtl " + m] + ["f " + " ".join("%d//%d" % (i, i) for i in f) for f in fs]
        open(os.path.join(REPO, ruta), "w").write("\n".join(out) + "\n"); return ruta, list(caras)
    def puntos(s, paso=.0016):
        """puntos repartidos por la superficie, para apoyar los dedos (mano_en.py)."""
        out = []
        for _, p in s.f:
            for i in range(1, len(p) - 1):
                a, b, c = p[0], p[i], p[i + 1]; n = max(1, int(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / paso))
                u, w = np.meshgrid(np.arange(n + 1) / n, np.arange(n + 1) / n); k = (u + w) <= 1.0001; out.append(a + (b - a) * u[k][:, None] + (c - a) * w[k][:, None])
        return np.concatenate(out)


def corredera():
    m = Malla(); IZ = [(.0112, .0262), (.0127, .0274), (.0127, .0455), (.0123, .0464), (.0090, .0532), (.0083, .0539)]
    def sec(z, dx=0., port=0., enc=0.):
        d = [v(x - (dx if 1 <= i <= 3 else 0), y, z) for i, (x, y) in enumerate(IZ)]; r = [v(-(x - (dx if 1 <= i <= 3 else 0)), y, z) for i, (x, y) in enumerate(IZ)]
        if port: r[5], r[4], r[3], r[2] = v(.0010, .0541, z), v(-.0004, .0530, z), v(-.0020, .0418, z), v(-.0122, .0410, z)
        an = d + [v(0, .0543, z)] + r[::-1]
        if enc: c = v(0, .040, z); an = [c + (p - c) * v(1 - enc, 1 - enc * .9, 1) for p in an]
        return an
    Z = [sec(-.050, enc=.10), sec(-.0485)]
    for k in range(8): z = -.0445 + k * .0038; Z += [sec(z), sec(z + .0004, .0009), sec(z + .0017, .0009), sec(z + .0021)]
    Z += [sec(.0278), sec(.0279, port=1), sec(.0620, port=1), sec(.0621)]
    for k in range(6): z = .0960 + k * .0036; Z += [sec(z), sec(z + .0004, .0008), sec(z + .0016, .0008), sec(z + .0020)]
    Z += [sec(.1322), sec(.1342, enc=.12)]
    m.tubo(Z, "acero", mats={2: "gastado", 4: "gastado", 7: "gastado", 9: "gastado"})
    for sx in (1, -1): m.caja((sx * .0058, .0572, -.041), (.0032, .0034, .0042), "acero", canto="gastado"); m.caja((sx * .0058, .0580, -.0455), (.0009, .0009, .0004), "punto", b=.0002)
    m.caja((0, .0546, -.041), (.0088, .0012, .0042), "acero"); m.caja((0, .0570, .1255), (.0019, .0036, .0032), "acero", canto="gastado"); m.caja((0, .0585, .1220), (.0009, .0009, .0004), "punto", b=.0002)
    m.tubo([circ(.0082, .1339), circ(.0082, .1344)], "hueco"); m.tubo([circ(.0040, .1339, .0305), circ(.0040, .1344, .0305)], "hueco"); return m
def circ(r, z, y=.040, n=18, x=0.): return [v(x + r * np.cos(a), y + r * np.sin(a), z) for a in np.arange(n) * 2 * np.pi / n - np.pi / 2]


def redondo(cx, cy, cz, ax, az, eje_z, n=28, e=3.2):
    """sección redondeada (superelipse) atravesada al mango; se recorre hacia abajo."""
    out = []; eje_z = v(*eje_z) / np.linalg.norm(eje_z)
    for a in np.arange(n) * 2 * np.pi / n:
        c, s = np.cos(a), np.sin(a); out.append(v(cx + ax * np.sign(c) * abs(c) ** (2 / e), cy, cz) + eje_z * az * np.sign(s) * abs(s) ** (2 / e))
    return out


INC = .34   # cuánto se echa atrás el mango por cada metro que baja
def mango_z(y): return -.0235 + (y - .008) * INC
def armazon():
    m = Malla(); E = lambda y: v(0, -INC * np.clip((.012 - y) / .05, 0, 1), 1.)   # arriba plano, abajo a escuadra con el mango
    # guardapolvo, delante del gatillo
    IZ = [(.0092, .0110), (.0112, .0126), (.0118, .0150), (.0118, .0252), (.0108, .0260)]
    def sec(z, dx=0., b=0., alto=1.): d = [v(x - (dx if i in (1, 2) else 0), max(y, .0110 + b), z) for i, (x, y) in enumerate(IZ)]; return d + [v(-p[0], p[1], z) for p in d[::-1]]
    m.tubo([sec(-.046), sec(.030), sec(.0860), sec(.0861, .0016), sec(.0900, .0016), sec(.0901), sec(.1010), sec(.1011, .0016), sec(.1050, .0016), sec(.1051), sec(.1185), sec(.1215, .0010, .003)], "marco")
    # mango: sube recto por delante, panza atrás; la horquilla sobresale hacia atrás
    Y = np.array([.0235, .016, .009, .002, -.006, -.016, -.028, -.040, -.052, -.064, -.074, -.0800, -.0815]); AX = np.array([.0116, .0126, .0136, .0142, .0146, .0149, .0150, .0150, .0149, .0148, .0148, .0146, .0138]); AZ = np.array([.0265, .0262, .0245, .0235, .0232, .0236, .0240, .0243, .0243, .0240, .0238, .0236, .0228]); DZ = np.array([-.0015, -.0010, -.0002, .0002, 0, -.0008, -.0014, -.0016, -.0012, -.0004, .0002, .0004, .0004])
    an = [redondo(0, y, mango_z(y) + d, x, z, E(y)) for y, x, z, d in zip(Y, AX, AZ, DZ)]; m.tubo(an[:4], "marco", "ini"); m.tubo(an[3:12], "goma", "no"); m.tubo(an[11:], "marco", "fin")
    cola = [[v(x * k, y, z) for x, y, z in [(.0105, .0245, z0), (.0112, .0215, z0), (.0095, .0170, z0), (-.0095, .0170, z0), (-.0112, .0215, z0), (-.0105, .0245, z0)]] for z0, k in ((-.042, 1.05), (-.052, 1.), (-.0585, .80), (-.0605, .55))]
    for k, a in enumerate(cola): cola[k] = [p + v(0, [0, 0, .0012, .0020][k] * (1 if p[1] < .02 else -.6), 0) for p in a]
    m.tubo(cola, "marco")
    # arco del gatillo
    C = [(.0640, .0120), (.0650, .0060), (.0648, -.0010), (.0625, -.0085), (.0570, -.0140), (.0480, -.0168), (.0360, -.0178), (.0230, -.0174), (.0110, -.0156), (.0020, -.0130), (-.0060, -.0100), (-.0140, -.0070)]; C = np.array(C); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); an = []
    for (z, y), (tz, ty) in zip(C, T):
        w, g, b = .0046, .0017, .0007; nz, ny = -ty, tz; an.append([v(x, y + ny * k, z + nz * k) for x, k in ((w - b, -g), (w, -g + b), (w, g - b), (w - b, g), (-w + b, g), (-w, g - b), (-w, -g + b), (-w + b, -g))])
    m.tubo(an, "marco")
    C = np.array([(.0330, .0125), (.0345, .0060), (.0338, .0000), (.0312, -.0060), (.0290, -.0100)]); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); an = []
    for k, ((z, y), (tz, ty)) in enumerate(zip(C, T)): w, g = .0033, [.0030, .0027, .0023, .0019, .0012][k]; nz, ny = -ty, tz; an.append([v(w * np.cos(a), y + ny * g * np.sin(a), z + nz * g * np.sin(a)) for a in np.arange(12) * np.pi / 6])
    m.tubo(an, "gastado")
    # mandos
    m.caja((.0128, .0232, .010), (.0010, .0020, .0135), "acero", canto="gastado"); m.caja((.0133, .0240, -.001), (.0016, .0026, .0030), "acero", canto="gastado"); m.caja((0, .0205, .0470), (.0132, .0020, .0034), "acero", canto="gastado")
    m.tubo([[v(x, -.0050 - .0040 * np.sin(a), -.0125 + .0040 * np.cos(a)) for a in np.arange(16) * np.pi / 8] for x in (.0120, .0152, .0157)], "acero")
    # recámara, se asoma por la ventana de la corredera
    m.caja((-.0006, .0432, .0450), (.0092, .0086, .0168), "canon", b=.0016)
    m.tubo([circ(.0071, .0600), circ(.0071, .1352), circ(.0066, .1359), circ(.0050, .1359)], "canon", "no"); m.tubo([circ(.0050, .1358), circ(.0048, .1290)], "hueco", "fin"); m.tubo([circ(.0033, .1000, .0305), circ(.0033, .1350, .0305)], "canon"); return m


def cargador():
    m = Malla(); E = v(0, -INC, 1.); m.tubo([redondo(0, y, mango_z(y) + .0012, .0100, .0165, E, 20, 4.5) for y in (.0150, .0140, -.0800)], "acero", "ini")
    an = [redondo(0, y, mango_z(y) + d, x, z, E, 28, 4.) for y, x, z, d in ((-.0818, .0132, .0225, .0015), (-.0826, .0146, .0250, .002), (-.0900, .0148, .0256, .003), (-.0915, .0136, .0240, .003))]; m.tubo(an, "marco")
    d = v(0, .10, 1.); d /= np.linalg.norm(d); u = np.cross(d, v(1, 0, 0)); c = v(0, .0185, mango_z(.0185) - .012); an = []
    for s_, r in ((0, .0044), (.0008, .0048), (.0175, .0047), (.0190, .0045), (.0235, .0040), (.0268, .0026), (.0280, .0008)): an.append([c + d * s_ + (v(1, 0, 0) * np.cos(a) + u * np.sin(a)) * r for a in np.arange(14) * 2 * np.pi / 14])
    m.tubo(an, "bronce"); return m


def escena(nombre, ruta, mats):
    col = lambda c: "Color(%g, %g, %g, 1)" % c; L = ["[gd_scene format=3]", "", '[ext_resource type="ArrayMesh" path="res://%s" id="1"]' % ruta, "", '[sub_resource type="FastNoiseLite" id="Grano"]', "frequency = 0.045", "fractal_octaves = 4", "", '[sub_resource type="Gradient" id="Parejo"]', "colors = PackedColorArray(0.78, 0.78, 0.78, 1, 1, 1, 1, 1)", ""]
    L += ['[sub_resource type="NoiseTexture2D" id="Uso"]', "width = 256", "height = 256", "seamless = true", 'color_ramp = SubResource("Parejo")', 'noise = SubResource("Grano")', "", '[sub_resource type="NoiseTexture2D" id="Poro"]', "width = 256", "height = 256", "seamless = true", "as_normal_map = true", "bump_strength = 6.0", 'noise = SubResource("Grano")', ""]
    for m in mats:
        c, met, rug, poro = MAT[m]; L += ['[sub_resource type="StandardMaterial3D" id="%s"]' % m, "albedo_color = " + col(c), "metallic = %g" % met, "roughness = %g" % rug]
        if poro: L += ['roughness_texture = SubResource("Uso")', "normal_enabled = true", "normal_scale = %g" % (poro * .35), 'normal_texture = SubResource("Poro")', "uv1_triplanar = true", "uv1_scale = Vector3(%s)" % ", ".join(["30" if m == "goma" else "14"] * 3)]
        if m == "punto": L += ["emission_enabled = true", "emission = " + col(c), "emission_energy_multiplier = 0.12"]
        L.append("")
    L += ['[node name="%s" type="Node3D"]' % nombre, "", '[node name="Malla" type="MeshInstance3D" parent="."]', 'mesh = ExtResource("1")'] + ['surface_material_override/%d = SubResource("%s")' % (i, m) for i, m in enumerate(mats)]
    os.makedirs(os.path.join(REPO, ESCENAS), exist_ok=True); open(os.path.join(REPO, ESCENAS, nombre.lower() + ".tscn"), "w").write("\n".join(L) + "\n")


PARTES = dict(Armazon=armazon, Corredera=corredera, Cargador=cargador)
if __name__ == "__main__":
    for n, f in PARTES.items(): m = f(); ruta, mats = m.guarda("pistola_" + n.lower()); escena(n, ruta, mats); print(n, len(m.f), "caras", mats)
