"""El teniente partido por la cintura («El tope»): salinas.glb -> salinas_cortado.glb con dos mallas, Torso y Piernas, sobre el mismo
esqueleto. El juego muestra una copia con cada mitad. Uso: python3 tools/cinematics/salinas_cortado.py <salinas.glb> <salida.glb>"""
import sys, math
import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
from PIL import Image, ImageFilter

SRC, OUT = sys.argv[1:3]
CUT = 0.985   # altura del corte, justo sobre el cinturón
TMP = OUT.rsplit("/", 1)[0] + "/carne.jpg"


def flesh():
    """Corte visto de frente: borde de piel y grasa, músculo en hebras oscuras, coágulos y la columna atrás. Escribe color y relieve."""
    n = 512; r = np.random.default_rng(5); y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    def soft(s): v = np.asarray(Image.fromarray((r.random((n, n)) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(s))).astype(float); return (v - v.mean()) / (v.std() + 1e-6)
    big, mid, fine = soft(26), soft(9), soft(2.2); d = np.sqrt(x * x + y * y) + big * 0.05 + mid * 0.03; ang = np.arctan2(y, x)
    hebra = np.sin(ang * 26 + mid * 1.6 + d * 5) * 0.5 + 0.5; alto = 0.45 * big + 0.35 * mid + 0.25 * fine + 0.5 * hebra
    m = np.array([0.062, 0.0055, 0.0045]) * np.clip(0.75 + 0.35 * alto, 0.12, 1.9)[..., None]
    coag = np.clip(mid * 0.9 + big * 0.6 - 0.45, 0, 1)[..., None]; m = m * (1 - coag * 0.85) + np.array([0.018, 0.002, 0.002]) * coag * 0.85
    fat = np.clip(1 - np.abs(d - 0.90) / 0.055, 0, 1) * np.clip(0.55 + 0.6 * mid, 0, 1); m = m * (1 - fat[..., None] * 0.75) + np.array([0.17, 0.060, 0.028]) * fat[..., None] * 0.75
    q = np.sqrt((x / 1.15) ** 2 + (y + 0.52) ** 2) + mid * 0.034 + fine * 0.008; bone = np.clip((0.135 - q) / 0.02, 0, 1); hole = np.clip((0.045 - q) / 0.015, 0, 1)
    m = m * (1 - bone[..., None] * 0.9) + np.array([0.165, 0.085, 0.045]) * np.clip(0.75 + 0.45 * mid[..., None] + 0.2 * fine[..., None], 0.1, 1.5) * bone[..., None] * 0.9; m = m * (1 - hole[..., None]) + np.array([0.03, 0.0, 0.0]) * hole[..., None]
    h = alto * 0.5 + fat * 0.5 + bone * 1.0 - hole * 1.6 - coag[..., 0] * 0.7
    Image.fromarray((np.clip(m, 0, 1) ** (1 / 2.2) * 255).astype("u1")).save(TMP, quality=92)
    gx = np.gradient(h, axis=1) * 9; gy = np.gradient(h, axis=0) * 9; nz = 1 / np.sqrt(gx * gx + gy * gy + 1); nrm = np.stack([-gx * nz, -gy * nz, nz], -1)
    Image.fromarray(((nrm * 0.5 + 0.5) * 255).astype("u1")).save(TMP.replace("carne", "carne_n"), quality=94)


def meat(name, color=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.74
    if color: b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = 0.85; m.use_backface_culling = False; return m
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(TMP); m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(TMP.replace("carne", "carne_n")); t.image.colorspace_settings.name = "Non-Color"
    k = m.node_tree.nodes.new("ShaderNodeNormalMap"); m.node_tree.links.new(t.outputs[0], k.inputs["Color"]); m.node_tree.links.new(k.outputs[0], b.inputs["Normal"])
    return m


def half(src, name, keep_up, cap, raw, wet, seed):
    me = src.data.copy(); ob = src.copy(); ob.data = me; ob.name = name; bpy.context.collection.objects.link(ob); me.materials.append(cap); me.materials.append(raw); me.materials.append(wet)
    mw = ob.matrix_world; mi = mw.inverted(); bm = bmesh.new(); bm.from_mesh(me)
    body = [f for f in bm.faces]
    # las manos en reposo quedan más abajo del corte: solo se corta el tronco
    dl = bm.verts.layers.deform.active; arms = {g.index for g in ob.vertex_groups if any(k in g.name for k in ("Arm", "Forearm", "Hand", "Finger", "Clavicle"))}
    def arm(v): return sum(w for g, w in v[dl].items() if g in arms) > 0.5
    trunk = [f for f in body if not all(arm(v) for v in f.verts)]; limbs = [f for f in body if all(arm(v) for v in f.verts)]
    geom = list({v for f in trunk for v in f.verts}) + list({e for f in trunk for e in f.edges}) + trunk
    res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=mi @ Vector((0, 0, CUT)), plane_no=(mi.to_3x3() @ Vector((0, 0, 1))).normalized(), dist=1e-5)
    cutv = {v for v in res["geom_cut"] if isinstance(v, bmesh.types.BMVert)}; limbset = set(limbs)
    kill = []
    for f in bm.faces:
        z = (mw @ f.calc_center_median()).z; is_arm = f in limbset
        if keep_up and not is_arm and z < CUT: kill.append(f)
        if not keep_up and (is_arm or z > CUT): kill.append(f)
    bmesh.ops.delete(bm, geom=kill, context="FACES"); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    cutv = [v for v in cutv if v.is_valid]; P = [mw @ v.co for v in cutv]; c = sum(P, Vector()) / len(P); uv = bm.loops.layers.uv.active; rng = np.random.default_rng(seed)
    print(name, "borde", len(cutv), "centro", [round(x, 3) for x in c])
    # tapa: abanico de anillos sobre el contorno, hundida y con relieve
    N = 28; ang = np.array([math.atan2(p.y - c.y, p.x - c.x) for p in P]); rad = np.array([math.hypot(p.x - c.x, p.y - c.y) for p in P]); s = -1 if keep_up else 1
    ring_r = []
    for i in range(N):
        a = -math.pi + 2 * math.pi * i / N; near = np.abs((ang - a + math.pi) % (2 * math.pi) - math.pi) < 0.22; ring_r.append(rad[near].max() if near.any() else np.median(rad))
    # pesos de la tapa: los del punto del borde más cercano
    def add(p, wsrc):
        v = bm.verts.new(mi @ p)
        for g, w in wsrc[dl].items(): v[dl][g] = w
        return v
    # la carne queda metida hacia adentro y despareja: nada de tapa lisa
    rings = []; ondas = [rng.uniform(0, 6.28, 3) for _ in range(9)]
    for k, (fr, dz) in enumerate(((0.985, -0.045), (0.93, -0.012), (0.80, -0.020), (0.64, -0.042), (0.47, -0.034), (0.30, -0.050), (0.14, -0.040))):
        row = []
        for i in range(N):
            a = -math.pi + 2 * math.pi * i / N; r = ring_r[i] * fr * (1 + (0 if k == 0 else rng.uniform(-0.03, 0.03))); o = ondas[k]
            bulto = 0.0 if k == 0 else 0.017 * math.sin(3 * a + o[0]) + 0.012 * math.sin(5 * a + o[1]) + rng.uniform(-0.008, 0.008)
            p = Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), CUT + s * (dz + bulto))); row.append(add(p, cutv[int(np.argmin([(q - p).length for q in P]))]))
        rings.append(row)
    mid = add(Vector((c.x, c.y, CUT - s * 0.045)), cutv[0]); fl = []
    for a_, b_ in zip(rings, rings[1:]):
        for i in range(N):
            j = (i + 1) % N; q = [a_[i], a_[j], b_[j], b_[i]]; fl += [bm.faces.new([q[0], q[1], q[2]]), bm.faces.new([q[0], q[2], q[3]])]
    for i in range(N): fl.append(bm.faces.new([rings[-1][i], rings[-1][(i + 1) % N], mid]))
    ci = len(me.materials) - 3
    for f in fl:
        f.material_index = ci; f.smooth = True; f.normal_update()
        for l in f.loops: p = mw @ l.vert.co; R = max(ring_r); l[uv].uv = (0.5 + (p.x - c.x) / R * 0.5, 0.5 + (p.y - c.y) / R * 0.5)
    bmesh.ops.recalc_face_normals(bm, faces=fl)
    if (fl[len(fl) // 2].normal.z > 0) == keep_up: bmesh.ops.reverse_faces(bm, faces=fl)
    # tela rota: el borde de la ropa sigue en puntas desparejas, empapadas y por los dos lados
    orden = [cutv[i] for i in np.argsort(ang)]; uvs = {v: v.link_loops[0][uv].uv.copy() for v in orden if v.link_loops}; K = 46; prev = None; largo = 0.02
    for i in range(K + 1):
        a = -math.pi + 2 * math.pi * (i % K) / K; j = int(np.argmin(np.abs((ang - a + math.pi) % (2 * math.pi) - math.pi))); q = P[j]
        if i % K == 0 and i: largo = primero
        else: largo = 0.75 * rng.choice([0.004, 0.012, 0.022, 0.034, 0.062], p=[.2, .25, .25, .2, .1]) + 0.25 * largo
        if i == 0: primero = largo
        out = Vector((q.x - c.x, q.y - c.y, 0)).normalized(); base = add(q + out * 0.004 - Vector((0, 0, s * 0.028)), cutv[j]); tip = add(q + out * (0.004 + rng.uniform(-0.6, 0.35) * largo) + Vector((0, 0, s * largo)), cutv[j]); med = add(q + out * 0.007, cutv[j])
        if prev:
            for tri in ((prev[0], base, med), (prev[0], med, prev[2]), (prev[2], med, tip), (prev[2], tip, prev[1])):
                f = bm.faces.new(tri); f.material_index = ci + 2; f.smooth = False
                for l in f.loops: l[uv].uv = (0.5, 0.5)
        prev = (base, tip, med)
    # hebras: cuelgan pocas, cortas y desparejas
    near = cutv[int(np.argmin([(q - Vector((c.x, c.y - 0.1, CUT))).length for q in P]))]
    for h in range(6 if keep_up else 5):
        a = rng.uniform(-math.pi, math.pi); p = Vector((c.x + 0.10 * math.cos(a), c.y + 0.07 * math.sin(a), CUT - s * 0.03)); R0 = rng.uniform(0.004, 0.009); prev = None; L = rng.uniform(0.07, 0.17) if keep_up else rng.uniform(0.03, 0.07); d = Vector((rng.uniform(-.5, .5), rng.uniform(-.5, .3), s)).normalized(); fase = rng.uniform(0, 6)
        for k in range(8):
            u = k / 7; q = p + d * L * u + Vector((math.sin(u * 5 + fase) * 0.018, math.cos(u * 4 + fase) * 0.015, 0)); rr = R0 * (1 - 0.6 * u) * rng.uniform(0.7, 1.35) * (0.05 if k == 7 else 1)
            row = [add(q + Vector((math.cos(z), math.sin(z), 0)) * rr, near) for z in np.arange(5) * math.pi * 0.4]
            if prev:
                for i in range(5):
                    j = (i + 1) % 5
                    for tri in ((prev[i], prev[j], row[j]), (prev[i], row[j], row[i])):
                        f = bm.faces.new(tri if s > 0 else tri[::-1]); f.material_index = ci + 1; f.smooth = True
                        for l in f.loops: l[uv].uv = (0.5, 0.5)
            prev = row
    bm.to_mesh(me); bm.free(); return ob


flesh(); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]; body = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == arm]
for o in list(bpy.data.objects):
    if o != arm and o not in body: bpy.data.objects.remove(o, do_unlink=True)
print([(o.name, len(o.data.polygons)) for o in body]); assert len(body) == 1
cap, raw, wet = meat("carne"), meat("visceras", (0.034, 0.003, 0.0025)), meat("tela_mojada", (0.030, 0.0013, 0.0012))
parts = [half(body[0], "Torso", True, cap, raw, wet, 1), half(body[0], "Piernas", False, cap, raw, wet, 2)]
bpy.data.objects.remove(body[0], do_unlink=True); bpy.ops.object.select_all(action="DESELECT")
for o in parts + [arm]: o.select_set(True)
for m in bpy.data.materials:   # la ropa y la cara usan en el juego los materiales de salinas.glb: aquí van sin imágenes
    if m.name.startswith("salinas_"):
        for n in [n for n in m.node_tree.nodes if n.type == "TEX_IMAGE"]: m.node_tree.nodes.remove(n)
for o in parts: print(o.name, "triángulos", sum(len(p.vertices) - 2 for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_image_format="JPEG", export_jpeg_quality=90, export_tangents=False)
if len(sys.argv) > 3: bpy.ops.wm.save_as_mainfile(filepath=sys.argv[3])
