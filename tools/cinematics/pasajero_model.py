"""El pasajero de «El que venía detrás»: cuerpo «Male_Adult_08» de Microsoft Rocketbox (MIT), con la camisa y las manos ensangrentadas y pintadas por nosotros.
Uso (con bpy): python3 tools/cinematics/pasajero_model.py <carpeta de Male_Adult_08> <salida.glb>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import blender_lib as bl
from blender_lib import *
from PIL import Image, ImageFilter
import numpy as np
SRC, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]); T = SRC + "/Textures/m014_"; O = "/home/user/cine/pasajero/"; os.makedirs(O, exist_ok=True); N = 1024


def noise(n, cell, seed):
    r = np.random.RandomState(seed); a = np.zeros((n, n))
    for k, w in ((cell, .5), (cell // 2, .28), (cell // 4, .14), (max(cell // 8, 2), .08)):
        a += w * np.asarray(Image.fromarray((r.rand(n // k + 2, n // k + 2) * 255).astype("u1")).resize((n, n), Image.BICUBIC), float) / 255
    return a
def blob(cx, cy, rx, ry, seed, cell=48, rough=.9):   # mancha de borde irregular, 0 a 1
    y, x = np.mgrid[0:N, 0:N] / N; d = np.hypot((x - cx) / rx, (y - cy) / ry); return np.clip((1.0 + rough * (noise(N, cell, seed) - .5) * 1.6 - d) / .16, 0, 1)
def blood(a, m, seed, wet=(.050, .0045, .0035)):
    """la sangre tiñe la tela (se siguen viendo los pliegues) y es más oscura al centro."""
    lum = a.mean(-1, keepdims=True) / max(a.mean(), 1e-3); tone = np.array(wet) * (.62 + .55 * noise(N, 40, seed))[..., None] * np.clip(lum, .5, 1.35); m = (m * .97)[..., None]; return a * (1 - m) + tone * m
load = lambda f: (np.asarray(Image.open(T + f).convert("RGB").resize((N, N), Image.LANCZOS)) / 255.) ** 2.2
save = lambda a, f: Image.fromarray((np.clip(a, 0, 1) ** (1 / 2.2) * 255).astype("u1")).save(O + f, quality=92)

b = load("body_color.tga") * np.array([.60, .62, .66]); dirt = np.clip(noise(N, 128, 3) * 1.7 - .55, 0, 1)[..., None]; b = b * (1 - .45 * dirt) + b * np.array([.62, .50, .38]) * .45 * dirt   # camisa de un día entero, con hollín
m = np.maximum.reduce([blob(.435, .775, .085, .070, 5), blob(.455, .85, .060, .075, 6), blob(.40, .80, .06, .05, 9)])   # el tajo del costado y lo que bajó
for i, (x, l) in enumerate(((.42, .10), (.455, .13), (.48, .08))): m = np.maximum(m, blob(x, .84 + l * .4, .010, l * .6, 20 + i, 24, .5))
m = np.maximum(m, blob(.30, .62, .02, .03, 31, 24) * .8); m = np.maximum(m, blob(.60, .70, .02, .022, 32, 24) * .8); b = blood(b, m, 7)
y, x = np.mgrid[0:N, 0:N] / N; hands = np.clip((y - .76) / .10, 0, 1) * ((x < .235) | (x > .76)); b = blood(b, hands * np.clip(noise(N, 40, 12) * 2.4 - .75, 0, 1), 13)   # las dos manos: se ha estado apretando la herida
legs = np.zeros((N, N)); legs[int(.02 * N):int(.30 * N), int(.02 * N):int(.28 * N)] = 1; b = blood(b, legs * blob(.20, .10, .05, .11, 41), 14)
save(b, "pasajero_body.jpg")
h = load("head_color.tga") * np.array([.80, .74, .70]); y, x = np.mgrid[0:N, 0:N] / N; hair = np.clip((.30 - h.mean(-1)) / .12, 0, 1) * np.clip((.50 - y) / .16, 0, 1); h *= (1 - .45 * hair)[..., None]
h[int(.6 * N):, :int(.197 * N)] *= (.40, .30, .24); eye = (y > .84) & (x > .20) & (x < .34); h[eye] = np.where((h[eye].max(-1) - h[eye].min(-1))[:, None] < .10, h[eye] * np.array([.95, .82, .70]), h[eye])   # boca oscura (de noche los dientes se veían azules) y ojos cafés
c = np.maximum.reduce([blob(.565, .19, .018, .012, 51, 24), blob(.575, .235, .008, .045, 52, 24, .5), blob(.585, .30, .007, .040, 53, 24, .5), blob(.44, .33, .022, .016, 54, 24) * .55]); h = blood(h, c, 15)
sweat = np.clip(noise(N, 96, 18) * 1.5 - .5, 0, 1)[..., None] * .35; h = h * (1 - sweat) + h * np.array([.66, .56, .48]) * sweat; save(h, "pasajero_head.jpg")
for f, s in (("body", 1024), ("head", 512)): Image.open(T + f + "_normal.tga").convert("RGB").resize((s, s), Image.LANCZOS).save(O + "pasajero_%s_n.jpg" % f, quality=90)

p = Image.open(T + "opacity_color.tga").resize((512, 512), Image.LANCZOS); p.save(O + "pasajero_pelo.png")   # pestañas y mechones sueltos

bl.R = SRC + "/Export/"; reset(); a, me = avatar("Male_Adult_08", {"body": mat("pasajero_body", O + "pasajero_body.jpg", normal=O + "pasajero_body_n.jpg", rough=.85), "head": mat("pasajero_head", O + "pasajero_head.jpg", normal=O + "pasajero_head_n.jpg", rough=.6), "opacity": mat("pasajero_pelo", O + "pasajero_pelo.png", rough=.8, alpha=True)})
print([(o.name, [s.material.name for s in o.material_slots], len(o.data.polygons)) for o in me]); a.name = "Pasajero"; bpy.context.view_layer.update()
for o in list(bpy.data.objects):
    if o not in [a] + me: bpy.data.objects.remove(o, do_unlink=True)
for o in me: w = o.matrix_world.copy(); o.parent = None; o.matrix_world = w
bpy.ops.object.select_all(action="DESELECT")
for o in [a] + me: o.select_set(True)
bpy.context.view_layer.objects.active = a; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in me: o.parent = a; o.name = "PasajeroBody"
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_image_format="JPEG", export_jpeg_quality=90, export_tangents=False); print(os.path.getsize(OUT))
