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
    """Corte visto de frente: ropa y piel en el borde, grasa, músculo oscuro y la columna atrás."""
    n = 256; r = np.random.default_rng(5); y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    def soft(s): return np.asarray(Image.fromarray((r.random((n, n)) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(s))).astype(float) / 255 - 0.5
    d = np.sqrt(x * x + y * y) + soft(7) * 1.2; m = np.stack([0.15 + soft(5) * 1.3 + soft(1.5) * 0.8, 0.008 + soft(4) * 0.05, 0.007 + soft(4) * 0.05], -1)
    fat = np.clip(1 - np.abs(d - 0.86) / 0.08, 0, 1)[..., None]; fat = fat * np.clip(0.35 + soft(9)[..., None] * 9, 0, 0.6); m = m * (1 - fat) + np.array([0.34, 0.15, 0.07]) * fat
    bone = np.clip(1.4 - np.sqrt(x * x + (y + 0.52) ** 2) / 0.10 + soft(3) * 3, 0, 0.85)[..., None]; m = m * (1 - bone) + np.array([0.36, 0.26, 0.17]) * bone
    hole = np.clip(1.4 - np.sqrt(x * x + (y + 0.50) ** 2) / 0.035, 0, 1)[..., None]; m = m * (1 - hole) + np.array([0.12, 0.0, 0.0]) * hole
    for _ in range(9):   # vísceras: manchas redondas más claras con borde oscuro
        cx, cy, R = r.uniform(-0.5, 0.5), r.uniform(-0.25, 0.5), r.uniform(0.10, 0.20); q = np.sqrt((x - cx) ** 2 + (y - cy) ** 2) / R
        a = np.clip((1 - q) * 4, 0, 1)[..., None]; m = m * (1 - a) + np.array([0.20, 0.022, 0.02]) * (1.15 - 0.6 * q[..., None]) * a
    Image.fromarray((np.clip(m, 0, 1) ** (1 / 1.35) * 255).astype("u1")).save(TMP, quality=92)


def meat(name, color=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.42
    if color: b.inputs["Base Color"].default_value = (*color, 1)
    else:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(TMP); m.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
    return m


def half(src, name, keep_up, cap, raw, seed):
    me = src.data.copy(); ob = src.copy(); ob.data = me; ob.name = name; bpy.context.collection.objects.link(ob); me.materials.append(cap); me.materials.append(raw)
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
    rings = []
    for k, (fr, dz) in enumerate(((0.955, -0.030), (0.90, 0.010), (0.62, 0.022), (0.30, 0.012))):
        row = []
        for i in range(N):
            a = -math.pi + 2 * math.pi * i / N; r = ring_r[i] * fr; torn = rng.uniform(-0.012, 0.012) if k == 0 else rng.uniform(-0.012, 0.012)
            p = Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), CUT + s * (dz + torn))); row.append(add(p, cutv[int(np.argmin([(q - p).length for q in P]))]))
        rings.append(row)
    mid = add(Vector((c.x, c.y, CUT + s * 0.015)), cutv[0]); fl = []
    for a_, b_ in zip(rings, rings[1:]):
        for i in range(N):
            j = (i + 1) % N; q = [a_[i], a_[j], b_[j], b_[i]]; fl += [bm.faces.new([q[0], q[1], q[2]]), bm.faces.new([q[0], q[2], q[3]])]
    for i in range(N): fl.append(bm.faces.new([rings[-1][i], rings[-1][(i + 1) % N], mid]))
    ci = len(me.materials) - 2
    for f in fl:
        f.material_index = ci; f.smooth = True; f.normal_update()
        for l in f.loops: p = mw @ l.vert.co; R = max(ring_r); l[uv].uv = (0.5 + (p.x - c.x) / R * 0.5, 0.5 + (p.y - c.y) / R * 0.5)
    bmesh.ops.recalc_face_normals(bm, faces=fl)
    if (fl[len(fl) // 2].normal.z > 0) == keep_up: bmesh.ops.reverse_faces(bm, faces=fl)
    # tiras: vísceras que cuelgan del torso y jirones sobre las piernas
    near = cutv[int(np.argmin([(q - Vector((c.x, c.y - 0.1, CUT))).length for q in P]))]
    for h in range(5 if keep_up else 3):
        p = Vector((c.x + rng.uniform(-0.09, 0.09), c.y + rng.uniform(-0.09, 0.04), CUT + s * 0.0)); R0 = rng.uniform(0.014, 0.021); prev = None; L = rng.uniform(0.12, 0.26) if keep_up else rng.uniform(0.05, 0.09); d = Vector((rng.uniform(-.4, .4), rng.uniform(-.5, .1), s)).normalized()
        for k in range(9):
            u = k / 8; q = p + d * L * u + Vector((math.sin(u * 7 + h) * 0.028, math.cos(u * 6 + h * 2) * 0.024, 0)); rr = R0 * (1 - 0.35 * u) * (1 + 0.18 * math.sin(u * 22)) * (0.05 if k == 8 else 1)
            row = [add(q + Vector((math.cos(z), math.sin(z), 0)) * rr, near) for z in np.arange(6) * math.pi / 3]
            if prev:
                for i in range(6):
                    j = (i + 1) % 6
                    for tri in ((prev[i], prev[j], row[j]), (prev[i], row[j], row[i])):
                        f = bm.faces.new(tri); f.material_index = ci + 1; f.smooth = True
                        for l in f.loops: l[uv].uv = (0.5, 0.5)
            prev = row
    bm.to_mesh(me); bm.free(); return ob


flesh(); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC)
arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]; body = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == arm]
for o in list(bpy.data.objects):
    if o != arm and o not in body: bpy.data.objects.remove(o, do_unlink=True)
print([(o.name, len(o.data.polygons)) for o in body]); assert len(body) == 1
cap, raw = meat("carne"), meat("visceras", (0.115, 0.008, 0.008))
parts = [half(body[0], "Torso", True, cap, raw, 1), half(body[0], "Piernas", False, cap, raw, 2)]
bpy.data.objects.remove(body[0], do_unlink=True); bpy.ops.object.select_all(action="DESELECT")
for o in parts + [arm]: o.select_set(True)
for m in bpy.data.materials:   # la ropa y la cara usan en el juego los materiales de salinas.glb: aquí van sin imágenes
    if m.name.startswith("salinas_"):
        for n in [n for n in m.node_tree.nodes if n.type == "TEX_IMAGE"]: m.node_tree.nodes.remove(n)
for o in parts: print(o.name, "triángulos", sum(len(p.vertices) - 2 for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_image_format="JPEG", export_jpeg_quality=90, export_tangents=False)
if len(sys.argv) > 3: bpy.ops.wm.save_as_mainfile(filepath=sys.argv[3])
