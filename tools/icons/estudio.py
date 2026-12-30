"""Estudio de los iconos de la mochila: mismas luces, mismo ángulo y mismos materiales para todos (Blender por Python, `pip install bpy`).
1 unidad = 1 cm. Cada icono deja libre la esquina de abajo a la derecha, donde el juego escribe la cantidad."""
import math, random
import bpy
import numpy as np
from mathutils import Matrix, Vector

MARGEN = 0.03
ZONA_CANTIDAD = (0.50, 0.70)   # desde aquí hacia la derecha y hacia abajo va el número (hasta tres cifras)
ZONA_EQUIPADA = (0.80, 0.72)   # la «E» del arma equipada


def nueva_escena(muestras, tamano):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    e = bpy.context.scene
    e.render.engine = 'CYCLES'
    e.cycles.device = 'CPU'
    e.cycles.samples = muestras
    e.cycles.use_denoising = True
    e.cycles.seed = 3
    e.render.film_transparent = True
    e.render.resolution_x = e.render.resolution_y = tamano
    e.render.image_settings.file_format = 'PNG'
    e.render.image_settings.color_mode = 'RGBA'
    e.view_settings.view_transform = 'AgX'
    e.view_settings.look = 'AgX - Punchy'
    e.view_settings.exposure = 0.22
    _mundo(e)
    _luz('Principal', (-14, -20, 26), 16, 9000, (1.0, 0.91, 0.79))
    _luz('Contra', (20, 22, 16), 10, 9500, (0.62, 0.76, 1.0))
    _luz('Borde', (-24, 16, 10), 8, 3800, (1.0, 0.8, 0.6))
    _luz('Relleno', (16, -24, 6), 22, 2600, (0.86, 0.91, 1.0))
    camara = bpy.data.objects.new('Camara', bpy.data.cameras.new('Camara'))
    camara.data.type = 'ORTHO'
    e.collection.objects.link(camara)
    e.camera = camara
    return e


def _mundo(e):
    m = e.world = bpy.data.worlds.new('Estudio')
    m.use_nodes = True
    n = m.node_tree
    n.nodes.clear()
    salida = n.nodes.new('ShaderNodeOutputWorld')
    fondo = n.nodes.new('ShaderNodeBackground')
    rampa = n.nodes.new('ShaderNodeValToRGB')
    coord = n.nodes.new('ShaderNodeTexCoord')
    sep = n.nodes.new('ShaderNodeSeparateXYZ')
    rango = n.nodes.new('ShaderNodeMapRange')
    rango.inputs['From Min'].default_value = -1
    rampa.color_ramp.elements[0].color = (0.05, 0.05, 0.055, 1)
    rampa.color_ramp.elements[1].color = (0.75, 0.78, 0.85, 1)
    medio = rampa.color_ramp.elements.new(0.52)
    medio.color = (0.16, 0.16, 0.17, 1)
    n.links.new(coord.outputs['Generated'], sep.inputs[0])
    n.links.new(sep.outputs['Z'], rango.inputs['Value'])
    n.links.new(rango.outputs[0], rampa.inputs[0])
    n.links.new(rampa.outputs[0], fondo.inputs[0])
    n.links.new(fondo.outputs[0], salida.inputs[0])


def _luz(nombre, lugar, tamano, vatios, color):
    d = bpy.data.lights.new(nombre, 'AREA')
    d.size, d.energy, d.color = tamano, vatios, color
    o = bpy.data.objects.new(nombre, d)
    o.location = lugar
    o.rotation_euler = (-Vector(lugar)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.collection.objects.link(o)


def encuadrar(giro=-32, altura=38, con_cantidad=False, luz=None):
    """Cámara a tres cuartos, siempre el mismo ángulo. Agranda el objeto todo lo que cabe sin tocar la esquina del número."""
    e = bpy.context.scene
    if luz is not None:
        e.view_settings.exposure = luz
    a, h = math.radians(giro), math.radians(altura)
    d = Vector((math.sin(a) * math.cos(h), -math.cos(a) * math.cos(h), math.sin(h)))
    q = (-d).to_track_quat('-Z', 'Y')
    e.camera.rotation_euler = q.to_euler()
    bpy.context.view_layer.update()
    der, arr = np.array(q @ Vector((1, 0, 0))), np.array(q @ Vector((0, 1, 0)))
    trozos = []
    for inst in bpy.context.evaluated_depsgraph_get().object_instances:
        o = inst.object
        if o.type != 'MESH' or not len(o.data.vertices):
            continue
        v = np.empty(len(o.data.vertices) * 3, np.float32)
        o.data.vertices.foreach_get('co', v)
        m = np.array(inst.matrix_world)
        p = v.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]
        trozos.append(np.stack((p @ der, p @ arr), 1))
    p = np.concatenate(trozos)
    p = p[np.unique(np.round(p / np.ptp(p, 0).max() * 220).astype(int), axis=0, return_index=True)[1]]
    escala, centro = _mejor_encuadre(p, ZONA_CANTIDAD if con_cantidad else ZONA_EQUIPADA)
    e.camera.data.ortho_scale = escala
    e.camera.location = Vector(der) * centro[0] + Vector(arr) * centro[1] + d * 200
    e.camera.data.clip_end = 1000


def _mejor_encuadre(p, zona):
    bajo, alto = p.min(0), p.max(0)
    justo = (alto - bajo).max() / (1 - 2 * MARGEN)
    medio = (alto + bajo) / 2
    for k in range(60):
        escala = justo * (1 + 0.02 * k)
        holgura = np.maximum(0, escala * (1 - 2 * MARGEN) - (alto - bajo)) / 2
        opciones = [(abs(x) + abs(y), x, y) for x in np.linspace(-1, 1, 15) for y in np.linspace(-1, 1, 15)]
        for _, x, y in sorted(opciones):
            centro = medio + holgura * (x, y)
            u, v = (p[:, 0] - centro[0]) / escala + 0.5, 0.5 - (p[:, 1] - centro[1]) / escala
            if not np.any((u > zona[0]) & (v > zona[1])):
                return escala, centro
    return escala, centro


def guardar(ruta):
    bpy.context.scene.render.filepath = ruta
    bpy.ops.render.render(write_still=True)


# --- Materiales ----------------------------------------------------------------------------------------------------------

class Mat:
    """Material con ruido de color, de brillo y de relieve; `caja` escala el ruido (cm)."""

    def __init__(self, nombre, color, brusco=0.5, metal=0.0, **k):
        self.m = bpy.data.materials.new(nombre)
        self.m.use_nodes = True
        self.n = self.m.node_tree
        self.b = self.n.nodes['Principled BSDF']
        self.b.inputs['Base Color'].default_value = (*color, 1)
        self.b.inputs['Roughness'].default_value = brusco
        self.b.inputs['Metallic'].default_value = metal
        self.color = color
        coord = self.n.nodes.new('ShaderNodeTexCoord')
        self.pos = coord.outputs['Object']
        if k.get('sss'):
            self.b.inputs['Subsurface Weight'].default_value = k['sss']
            self.b.inputs['Subsurface Radius'].default_value = k.get('radio', (0.5, 0.25, 0.12))
            self.b.inputs['Subsurface Scale'].default_value = k.get('sss_escala', 0.4)
        if k.get('barniz'):
            self.b.inputs['Coat Weight'].default_value = k['barniz']
            self.b.inputs['Coat Roughness'].default_value = k.get('barniz_brusco', 0.12)
        if k.get('color2'):
            self.variar(k['color2'], k.get('escala', 3.0), k.get('contraste', 0.5))
        if k.get('relieve'):
            self.relieve(k['relieve'], k.get('relieve_escala', 8.0), k.get('bisel', 0.0))
        elif k.get('bisel'):
            self.relieve(0.0, 1.0, k['bisel'])
        if k.get('desgaste'):
            self.desgaste(*k['desgaste'])

    def ruido(self, escala, detalle=6.0):
        r = self.n.nodes.new('ShaderNodeTexNoise')
        r.inputs['Scale'].default_value = escala
        r.inputs['Detail'].default_value = detalle
        self.n.links.new(self.pos, r.inputs['Vector'])
        return r.outputs[0]

    def rampa(self, entrada, a, b, ca=(0, 0, 0, 1), cb=(1, 1, 1, 1)):
        r = self.n.nodes.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = a, b
        r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = ca, cb
        self.n.links.new(entrada, r.inputs[0])
        return r.outputs[0]

    def variar(self, color2, escala, contraste):
        c = self.rampa(self.ruido(escala), 0.5 - contraste / 2, 0.5 + contraste / 2, (*self.color, 1), (*color2, 1))
        self.n.links.new(c, self.b.inputs['Base Color'])

    def relieve(self, fuerza, escala, bisel=0.0):
        g = self.n.nodes.new('ShaderNodeBump')
        g.inputs['Strength'].default_value = fuerza
        g.inputs['Distance'].default_value = 0.1
        if fuerza:
            self.n.links.new(self.ruido(escala), g.inputs['Height'])
        if bisel:
            v = self.n.nodes.new('ShaderNodeBevel')
            v.inputs['Radius'].default_value = bisel
            v.samples = 6
            self.n.links.new(v.outputs[0], g.inputs['Normal'])
        self.n.links.new(g.outputs[0], self.b.inputs['Normal'])

    def desgaste(self, color, radio, cantidad=0.5):
        """Cantos gastados: se comparan la normal con bisel y la normal real."""
        v = self.n.nodes.new('ShaderNodeBevel')
        v.inputs['Radius'].default_value = radio
        v.samples = 8
        geo = self.n.nodes.new('ShaderNodeNewGeometry')
        p = self.n.nodes.new('ShaderNodeVectorMath')
        p.operation = 'DOT_PRODUCT'
        self.n.links.new(v.outputs[0], p.inputs[0])
        self.n.links.new(geo.outputs['Normal'], p.inputs[1])
        canto = self.rampa(p.outputs['Value'], 0.80, 0.97, (1, 1, 1, 1), (0, 0, 0, 1))
        mult = self.n.nodes.new('ShaderNodeMath')
        mult.operation = 'MULTIPLY'
        self.n.links.new(canto, mult.inputs[0])
        self.n.links.new(self.rampa(self.ruido(2.2), 0.62 - cantidad * 0.4, 0.72 - cantidad * 0.2), mult.inputs[1])
        mezcla = self.n.nodes.new('ShaderNodeMix')
        mezcla.data_type = 'RGBA'
        previo = self.b.inputs['Base Color'].links
        if previo:
            self.n.links.new(previo[0].from_socket, mezcla.inputs[6])
        else:
            mezcla.inputs[6].default_value = (*self.color, 1)
        mezcla.inputs[7].default_value = (*color, 1)
        self.n.links.new(mult.outputs[0], mezcla.inputs[0])
        self.n.links.new(mezcla.outputs[2], self.b.inputs['Base Color'])
        if self.b.inputs['Metallic'].default_value < 0.9:
            self.n.links.new(mult.outputs[0], self.b.inputs['Metallic'])


# --- Mallas --------------------------------------------------------------------------------------------------------------

def objeto(nombre, puntos, caras, mat, suave=False, lugar=(0, 0, 0), giro=(0, 0, 0), padre=None):
    m = bpy.data.meshes.new(nombre)
    m.from_pydata([tuple(p) for p in puntos], [], caras)
    m.update()
    o = bpy.data.objects.new(nombre, m)
    bpy.context.collection.objects.link(o)
    o.location = lugar
    o.rotation_euler = [math.radians(g) for g in giro]
    m.materials.append(mat.m)
    if suave:
        for c in m.polygons:
            c.use_smooth = True
    if padre:
        o.parent = padre
    return o


def bisel(o, ancho, pasos=3, angulo=30):
    b = o.modifiers.new('Bisel', 'BEVEL')
    b.width, b.segments, b.limit_method, b.angle_limit = ancho, pasos, 'ANGLE', math.radians(angulo)
    b.harden_normals = False
    for c in o.data.polygons:
        c.use_smooth = True
    n = o.modifiers.new('Normales', 'WEIGHTED_NORMAL')
    n.keep_sharp = False
    return o


def caja(medida, mat, lugar=(0, 0, 0), giro=(0, 0, 0), canto=0.08, padre=None, nombre='Caja'):
    x, y, z = (v / 2 for v in medida)
    p = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    c = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    o = objeto(nombre, p, c, mat, False, lugar, giro, padre)
    return bisel(o, canto) if canto else o


def torno(perfil, mat, lugar=(0, 0, 0), giro=(0, 0, 0), lados=40, padre=None, suave=True, nombre='Torno'):
    """Sólido de revolución: perfil = [(radio, z), ...] de abajo hacia arriba."""
    p, c = [], []
    for r, z in perfil:
        for i in range(lados):
            a = 2 * math.pi * i / lados
            p.append((r * math.cos(a), r * math.sin(a), z))
    for k in range(len(perfil) - 1):
        for i in range(lados):
            j = (i + 1) % lados
            c.append((k * lados + i, k * lados + j, (k + 1) * lados + j, (k + 1) * lados + i))
    c.append(tuple(reversed(range(lados))))
    c.append(tuple(range((len(perfil) - 1) * lados, len(perfil) * lados)))
    o = objeto(nombre, p, c, mat, False, lugar, giro, padre)
    if suave:
        for f in o.data.polygons:
            f.use_smooth = len(f.vertices) == 4
        o.data.set_sharp_from_angle(angle=math.radians(35))
    return o


def perfil(puntos, grosor, mat, lugar=(0, 0, 0), giro=(0, 0, 0), canto=0.06, padre=None, nombre='Perfil', pasos=3):
    """Silueta (x, z) con espesor en y."""
    n, g = len(puntos), grosor / 2
    area = sum(puntos[i][0] * puntos[(i + 1) % n][1] - puntos[(i + 1) % n][0] * puntos[i][1] for i in range(n))
    if area < 0:
        puntos = list(reversed(puntos))
    p = [(x, -g, z) for x, z in puntos] + [(x, g, z) for x, z in puntos]
    c = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))]
    c += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    o = objeto(nombre, p, c, mat, False, lugar, giro, padre)
    return bisel(o, canto, pasos) if canto else o


def texto(frase, tamano, mat, lugar, giro=(90, 0, 0), fuente=None, relieve=0.01, padre=None, grueso=0.03):
    t = bpy.data.curves.new('Texto', 'FONT')
    t.body, t.size, t.extrude, t.align_x, t.align_y = frase, tamano, relieve, 'CENTER', 'CENTER'
    t.offset = grueso * tamano
    if fuente:
        t.font = bpy.data.fonts.load(fuente)
    o = bpy.data.objects.new('Texto', t)
    bpy.context.collection.objects.link(o)
    m = bpy.data.meshes.new_from_object(o)
    bpy.data.objects.remove(o)
    r = bpy.data.objects.new('Texto', m)
    bpy.context.collection.objects.link(r)
    m.materials.clear(); m.materials.append(mat.m)
    r.location, r.rotation_euler = lugar, [math.radians(g) for g in giro]
    if padre:
        r.parent = padre
    return r


def grupo(lugar=(0, 0, 0), giro=(0, 0, 0), escala=1.0, padre=None):
    o = bpy.data.objects.new('Grupo', None)
    bpy.context.collection.objects.link(o)
    o.location, o.rotation_euler, o.scale = lugar, [math.radians(g) for g in giro], (escala,) * 3
    if padre:
        o.parent = padre
    return o


def copias(base, matrices, padre=None):
    """Muchas copias de una malla (granos de arroz, migas)."""
    for m in matrices:
        o = bpy.data.objects.new(base.name, base.data)
        bpy.context.collection.objects.link(o)
        if padre:
            o.parent = padre
        o.matrix_local = m
    bpy.data.objects.remove(base)
