"""Hacha y tijera de podar de los infectados: junta las piezas, las deja a tamaño real, livianas y con el puño en el origen.
Uso (Python con bpy 5): python3 tools/make_infected_tools.py <FireAxe.fbx> <carpeta de sus texturas> <shears.glb>
Fuentes y licencias: assets/props/infected_tools/LICENSE.txt. Queda: a lo largo hacia +Y (punta o cabeza arriba), filo hacia +Z."""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/props/infected_tools")
TEXTURE = 512


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def meshes():
    return [o for o in bpy.data.objects if o.type == "MESH"]


def flatten(objects):
    """Deja la transformación puesta en los vértices."""
    bpy.context.view_layer.update()
    for o in objects:
        o.data = o.data.copy()
        o.data.transform(o.matrix_world)
    for o in objects:
        o.parent = None
        o.matrix_world = Matrix.Identity(4)


def join(objects):
    for o in bpy.data.objects:
        o.select_set(o in objects)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    return bpy.context.view_layer.objects.active


def box(o):
    points = [v.co for v in o.data.vertices]
    return (Vector([min(p[i] for p in points) for i in range(3)]), Vector([max(p[i] for p in points) for i in range(3)]))


def material(name, albedo, normal, rough, metal):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metal
    color = nodes.new("ShaderNodeTexImage")
    color.image = albedo
    links.new(color.outputs["Color"], shader.inputs["Base Color"])
    bump = nodes.new("ShaderNodeTexImage")
    bump.image = normal
    bump.image.colorspace_settings.name = "Non-Color"
    space = nodes.new("ShaderNodeNormalMap")
    links.new(bump.outputs["Color"], space.inputs["Color"])
    links.new(space.outputs["Normal"], shader.inputs["Normal"])
    return m


def image(source, name):
    img = source if isinstance(source, bpy.types.Image) else bpy.data.images.load(source)
    if img.size[0] > TEXTURE:
        img.scale(TEXTURE, TEXTURE)
    img.name = name
    return img


def save(o, name, mat):
    o.name = o.data.name = name
    o.data.materials.clear()
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.material_index = 0
        p.use_smooth = True
    for x in list(bpy.data.objects):
        if x != o:
            bpy.data.objects.remove(x)
    lo, hi = box(o)
    print(name, "tamaño", [round(v, 3) for v in hi - lo], "desde", [round(v, 3) for v in lo], "triángulos", sum(len(p.vertices) - 2 for p in o.data.polygons))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88, export_yup=True)


def axe(fbx, textures):
    reset()
    bpy.ops.import_scene.fbx(filepath=fbx)
    o = join(meshes()) if len(meshes()) > 1 else meshes()[0]
    flatten([o])
    # Viene atravesada: el mango marca el largo. Primero el grosor (la dirección más delgada), después el largo dentro del plano.
    import numpy as np
    points = np.array([v.co[:] for v in o.data.vertices])
    thin = Vector(np.linalg.svd(points - points.mean(0), full_matrices=False)[2][2])
    best = None
    u = thin.orthogonal().normalized()
    v = thin.cross(u)
    for k in range(720):
        a = math.pi * k / 720
        d = u * math.cos(a) + v * math.sin(a)
        across = thin.cross(d)
        # El mango es la mitad angosta: se busca la dirección en que el tercio de abajo queda más delgado.
        along = points @ np.array(d)
        wide = points @ np.array(across)
        for sign in (1, -1):
            t = along * sign
            low = t < t.min() + (t.max() - t.min()) * 0.6
            w = wide[low].max() - wide[low].min()
            if best is None or w < best[0]:
                best = (w, d * sign, across * sign)
    long, wide = best[1], best[2]
    turn = Matrix([long.cross(wide) * -1, wide, long])
    if turn.determinant() < 0:
        turn = Matrix([-turn[0], turn[1], turn[2]])
    o.data.transform(turn.to_4x4())
    lo, hi = box(o)
    o.data.transform(Matrix.Scale(AXE_LENGTH / (hi.z - lo.z), 4))
    lo, hi = box(o)
    grip = lo.z + AXE_GRIP
    ring = [v.co for v in o.data.vertices if abs(v.co.z - grip) < 0.09]
    center = Vector(((min(p.x for p in ring) + max(p.x for p in ring)) / 2, (min(p.y for p in ring) + max(p.y for p in ring)) / 2, 0))
    o.data.transform(Matrix.Translation(Vector((-center.x, -center.y, -grip))))
    # El filo hacia -Y (en Godot, +Z): el lado en que la cabeza es más alta; el otro termina en punta.
    head = [v.co for v in o.data.vertices if v.co.z > (AXE_LENGTH - AXE_GRIP) - 0.30]
    low, top = min(p.y for p in head), max(p.y for p in head)
    height = lambda ps: max(ps) - min(ps)
    if height([p.z for p in head if p.y > top - 0.03]) > height([p.z for p in head if p.y < low + 0.03]):
        o.data.transform(Matrix.Rotation(math.pi, 4, "Z"))
    find = lambda part: os.path.join(textures, next(f for f in os.listdir(textures) if part in f))
    save(o, "axe", material("axe", image(find("COLOR"), "axe_color"), image(find("NRM"), "axe_normal"), 0.6, 0.15))


AXE_LENGTH = 0.82
AXE_GRIP = 0.27      # del pomo al puño
SHEARS_LENGTH = 0.60
SHEARS_GRIP = 0.20   # del perno al puño: toma un solo mango, el otro queda por fuera de los nudillos
SHUT = 40.0           # grados que se cierra
SHEARS_TRIANGLES = 1100


def shears(glb):
    reset()
    bpy.ops.import_scene.gltf(filepath=glb)
    parts = meshes()
    flatten(parts)
    hinge = [o for o in parts if o.name.startswith("Hinge_")][0]
    lo, hi = box(hinge)
    pivot = (lo + hi) / 2
    images = [n.image for n in parts[0].data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE"]
    links = {l.to_socket.name: l.from_node for l in parts[0].data.materials[0].node_tree.links if l.from_node.type == "TEX_IMAGE"}
    color = links.get("Base Color").image
    normal = [l.from_node.image for l in parts[0].data.materials[0].node_tree.links if l.from_node.type == "TEX_IMAGE" and l.to_node.type == "NORMAL_MAP"][0]
    whole = join(parts)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    parts = meshes()
    # Plano de la tijera: por los centros de las hojas y los mangos.
    import numpy as np
    points = np.array([v.co[:] for o in parts for v in o.data.vertices]) - np.array(pivot)
    axes = np.linalg.svd(points - points.mean(0), full_matrices=False)[2]
    x, y, z = (Vector(a) for a in axes)   # x a lo largo, y ancho, z grosor
    if z.dot(x.cross(y)) < 0:
        z = -z
    turn = Matrix([x, y, z]).to_4x4()
    for o in parts:
        o.data.transform(turn @ Matrix.Translation(-pivot))
    # Cada mitad: la hoja de un lado va con el mango del otro. Se cierran girando sobre el perno, y los mangos quedan casi juntos para el puño.
    for o in parts:
        lo, hi = box(o)
        c = sum((v.co for v in o.data.vertices), Vector()) / len(o.data.vertices)
        if hi.x - lo.x > 1.5:      # hoja con su cola
            half = 1 if hi.y - max(v.co.y for v in o.data.vertices if v.co.x < 0) > 0.1 else -1
        elif abs(c.x) < 0.1:       # perno
            continue
        else:
            half = 1 if c.y > 0 else -1
        o.data.transform(Matrix.Rotation(math.radians(-SHUT * 0.5 * half), 4, "Z"))
    o = join(parts)
    lo, hi = box(o)
    # La punta (hojas, -X) hacia arriba; el grosor a X.
    o.data.transform(Matrix([(0, 0, 1, 0), (0, 1, 0, 0), (-1, 0, 0, 0), (0, 0, 0, 1)]))
    lo, hi = box(o)
    k = SHEARS_LENGTH / (hi.z - lo.z)
    o.data.transform(Matrix.Translation(Vector((0, 0, SHEARS_GRIP))) @ Matrix.Scale(k, 4))
    ring = [v.co for v in o.data.vertices if abs(v.co.z) < 0.05 and v.co.y > 0]
    o.data.transform(Matrix.Translation(Vector((-(min(p.x for p in ring) + max(p.x for p in ring)) / 2, -(min(p.y for p in ring) + max(p.y for p in ring)) / 2, 0))))
    thin = o.modifiers.new("liviana", "DECIMATE")
    thin.ratio = SHEARS_TRIANGLES / sum(len(p.vertices) - 2 for p in o.data.polygons)
    bpy.ops.object.modifier_apply(modifier="liviana")
    save(o, "shears", material("shears", image(color, "shears_color"), image(normal, "shears_normal"), 0.7, 0.2))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1] != "-":
        axe(sys.argv[1], sys.argv[2])
    shears(sys.argv[3])
