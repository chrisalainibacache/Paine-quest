"""Lo que lanzan los infectados (botella, piedra, fierro, ladrillo): modelos livianos, a tamaño real y centrados donde se agarran.
Uso (Python con bpy 5): python3 tools/make_thrown_props.py <glasses.blend> <carpeta de desert_rock01> <crowbar.blend>
Fuentes y licencias (todo CC0): assets/props/thrown/LICENSE.txt. Lo largo queda hacia +Y."""
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/props/thrown")
TEXTURE = 256


def box(o):
    points = [v.co for v in o.data.vertices]
    return (Vector([min(p[i] for p in points) for i in range(3)]), Vector([max(p[i] for p in points) for i in range(3)]))


def only(o):
    o.data = o.data.copy()
    o.data.transform(o.matrix_world)
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
    for x in list(bpy.data.objects):
        if x != o:
            bpy.data.objects.remove(x)


def fit(o, length, hold):
    """El eje más largo queda vertical y mide `length`; el origen, a la fracción `hold` de su alto."""
    lo, hi = box(o)
    size = hi - lo
    axis = max(range(3), key=lambda i: size[i])
    if axis != 2:
        o.data.transform(Matrix.Rotation(1.5707963, 4, "Y" if axis == 0 else "X"))
        lo, hi = box(o)
    o.data.transform(Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z + (hi.z - lo.z) * hold))))
    o.data.transform(Matrix.Scale(length / (hi.z - lo.z), 4))


def plain(name, color, rough, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    s = m.node_tree.nodes["Principled BSDF"]
    s.inputs["Base Color"].default_value = (*color, 1.0)
    s.inputs["Roughness"].default_value = rough
    s.inputs["Metallic"].default_value = metal
    return m


def textured(name, img, rough, metal=0.0):
    m = plain(name, (1, 1, 1), rough, metal)
    if img.size[0] > TEXTURE:
        img.scale(TEXTURE, TEXTURE)
    img.name = name
    node = m.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    m.node_tree.links.new(node.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    return m


def save(o, name, smooth=True):
    o.name = o.data.name = name
    for p in o.data.polygons:
        p.use_smooth = smooth
    lo, hi = box(o)
    print(name, "tamaño", [round(v, 3) for v in hi - lo], "triángulos", sum(len(p.vertices) - 2 for p in o.data.polygons))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85, export_yup=True)


def bottle(blend):
    bpy.ops.wm.open_mainfile(filepath=blend, load_ui=False)
    o = bpy.data.objects["BotellaVino"]
    only(o)
    # Los avisos antiguos de las etiquetas no se usan: vidrio oscuro y etiqueta de papel sucia.
    looks = [plain("vidrio", (0.018, 0.045, 0.022), 0.12), plain("tapa", (0.10, 0.02, 0.02), 0.5), plain("etiqueta", (0.36, 0.31, 0.22), 0.9)]
    for i, m in enumerate(looks):
        o.data.materials[i] = m
    fit(o, 0.29, 0.72)   # se agarra del cuello
    save(o, "bottle")


def rock(folder):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=os.path.join(folder, "rock01.obj"))
    o = [x for x in bpy.data.objects if x.type == "MESH"][0]
    only(o)
    bpy.context.view_layer.objects.active = o
    thin = o.modifiers.new("liviana", "DECIMATE")
    thin.ratio = min(1.0, 180.0 / sum(len(p.vertices) - 2 for p in o.data.polygons))
    bpy.ops.object.modifier_apply(modifier=thin.name)
    o.data.materials.clear()
    o.data.materials.append(textured("piedra", bpy.data.images.load(os.path.join(folder, "rock_diffuse.png")), 0.95))
    fit(o, 0.14, 0.5)
    save(o, "stone")


def bar(blend):
    bpy.ops.wm.open_mainfile(filepath=blend, load_ui=False)
    o = bpy.data.objects["Cube"]
    only(o)
    o.data.materials.clear()
    o.data.materials.append(textured("fierro", bpy.data.images["crowbar.png"], 0.6, 0.55))
    for p in o.data.polygons:
        p.material_index = 0
    fit(o, 0.52, 0.3)
    save(o, "bar")


def brick():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((0.105, 0.065, 0.215, 1.0)))
    cut = o.modifiers.new("cantos", "BEVEL")
    cut.width = 0.006
    cut.segments = 1
    bpy.ops.object.modifier_apply(modifier=cut.name)
    random.seed(7)
    for v in o.data.vertices:   # cantos comidos
        v.co *= 1.0 - random.random() * 0.05
    o.data.materials.append(plain("ladrillo", (0.30, 0.095, 0.055), 0.95))
    save(o, "brick", False)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    glasses, stones, crow = sys.argv[-3:]
    bottle(glasses)
    rock(stones)
    bar(crow)
    brick()
