import sys, math, os, random; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
T = "res://levels/tracks/%s.tscn"
# El vagón reventado: final del capítulo 2. Un vagón de carga cerrado, detenido en la vía frente a la casa de cambios. La puerta de fierro está abierta a
# golpes desde adentro. Tomar la lista de la camilla parte la escena «El vagón» y con ella termina el capítulo.
# Coordenadas que usa la escena (tools/cinematics/escenas/vagon.py): camilla en (-2.6, -0.55), puerta x 2,0 a 3,8 en el muro sur, mano hundida en (1.42, 1.42, 1.35).
k = Kit("BurstWagon", "Vagón cerrado", ambience="switch_house", intro=["Adentro está más helado que afuera.", "Leo: No toques nada, Isabella."])
k.env((0.02, 0.024, 0.035), (0.36, 0.42, 0.55), 0.62, (0.05, 0.06, 0.09), 0.03)
X0, X1, Z0, Z1, H = -4.6, 4.6, -1.4, 1.4, 2.55; P0, P1, PH = 2.0, 3.8, 2.25
W = "wagon_oxide"


def torn_sheet(name, side, high=2.12):
    """Plancha desgarrada: sale recta del borde y se dobla hacia afuera (+z); el canto libre queda en dientes. Con espesor, para verse por los dos lados."""
    r = random.Random(7 if side > 0 else 19); NV, NU, TH = 46, 12, 0.012
    teeth = [r.uniform(0.0, 1.0) for _ in range(12)]
    def reach(v):   # largo hasta el canto: tres lenguas grandes con dientes chicos encima
        q = v * 11; i = min(int(q), 10); w = q - i
        big = 0.30 + 0.13 * math.sin(v * 9.4 + (0.6 if side > 0 else 2.1))
        return big + 0.11 * (teeth[i] * (1 - w) + teeth[i + 1] * w) - 0.09 * (abs(((v * 17) % 1.0) - 0.5) * 2) ** 2
    def at(u, v, off):
        ln = reach(v) * u; bend = 1.15 + 0.55 * math.sin(v * 6.0 + side); k_ = bend / 0.42   # curvatura: cada altura se dobló distinto
        a = k_ * ln + 0.10; x = (math.sin(a) - math.sin(0.10)) / k_; z = (math.cos(0.10) - math.cos(a)) / k_
        return (side * (x - math.sin(a) * off), v * high + 0.05 * u * math.sin(v * 13), z + math.cos(a) * off)
    V, T, F = [], [], []
    def grid(off, flip):
        base = len(V) + 1
        for j in range(NV + 1):
            for i in range(NU + 1): V.append(at(i / NU, j / NV, off)); T.append((reach(j / NV) * i / NU / 1.5, j / NV * high / 1.5))
        for j in range(NV):
            for i in range(NU):
                a, b, c, d = base + j * (NU + 1) + i, base + j * (NU + 1) + i + 1, base + (j + 1) * (NU + 1) + i + 1, base + (j + 1) * (NU + 1) + i
                F.append((a, b, c, d) if flip else (d, c, b, a))
        return base
    f0, f1 = grid(TH / 2, side > 0), grid(-TH / 2, side < 0)
    for j in range(NV):   # el canto
        p, q = j * (NU + 1) + NU, (j + 1) * (NU + 1) + NU; F.append((f0 + p, f1 + p, f1 + q, f0 + q) if side > 0 else (f0 + q, f1 + q, f1 + p, f0 + p))
    N = []
    for a, b, c, d in F:
        p, q, s_ = (V[x - 1] for x in (a, b, c)); u = [q[i] - p[i] for i in range(3)]; w = [s_[i] - p[i] for i in range(3)]
        n = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]); m = math.sqrt(sum(x * x for x in n)) or 1.0; N.append(tuple(x / m for x in n))
    path = "levels/kit/props/meshes/%s.obj" % ("vagon_" + name.lower()); os.makedirs(os.path.dirname(os.path.join(REPO, path)), exist_ok=True)
    out = ["v %.4f %.4f %.4f" % p for p in V] + ["vt %.4f %.4f" % p for p in T] + ["vn %.4f %.4f %.4f" % n for n in N]
    out += ["f " + " ".join("%d/%d/%d" % (x, x, i + 1) for x in f_) for i, f_ in enumerate(F)]
    open(os.path.join(REPO, path), "w").write("\n".join(out) + "\n"); return "res://" + path


k.bounds = (X0, X1, Z0, Z1)
k.block("Floor", "Shell", (0, -0.5, 0), (X1 - X0 + 0.6, 1, Z1 - Z0 + 0.6), "planks")
k.block("Ceiling", "Shell", (0, H + 0.05, 0), (X1 - X0 + 0.6, 0.1, Z1 - Z0 + 0.6), W)
k.block("NorthWall", "Shell", (0, H / 2, Z0 - 0.05), (X1 - X0 + 0.2, H, 0.1), W)
k.block("SouthWall", "Shell", ((X0 + P0) / 2, H / 2, Z1 + 0.05), (P0 - X0, H, 0.1), W)
k.block("SouthEnd", "Shell", ((P1 + X1) / 2, H / 2, Z1 + 0.05), (X1 - P1, H, 0.1), W)
k.block("SouthTop", "Shell", ((P0 + P1) / 2, (PH + H) / 2, Z1 + 0.05), (P1 - P0, H - PH, 0.1), W)
k.block("WestWall", "Shell", (X0 - 0.05, H / 2, 0), (0.1, H, Z1 - Z0), W)
k.block("EastWall", "Shell", (X1 + 0.05, H / 2, 0), (0.1, H, Z1 - Z0), W)
k.block("DoorStop", "Shell", ((P0 + P1) / 2, H / 2, Z1 + 0.30), (P1 - P0, H, 0.1), W, visible=False)   # se sale con SALIR, no caminando
# Costillas de fierro del vagón.
for i, x in enumerate((-3.6, -2.4, -1.2, 0.0, 1.2, 4.2)):
    k.block("RibN%d" % i, "Details", (x, H / 2, Z0 + 0.03), (0.07, H, 0.06), "metal", solid=False)
    if x != 1.2: k.block("RibS%d" % i, "Details", (x, H / 2, Z1 - 0.03), (0.07, H, 0.06), "metal", solid=False)
    k.block("RibT%d" % i, "Details", (x, H - 0.03, 0), (0.07, 0.06, Z1 - Z0), "metal", solid=False)
# La puerta corredera: media hoja quedó en su riel, por dentro; la otra media salió doblada hacia afuera.
k.block("LeafIn", "Details", (1.50, 1.12, 1.365), (0.98, 2.20, 0.03), "metal", solid=False)
torn = k.s.subres("StandardMaterial3D", {"albedo_texture": k.s.res("res://assets/environment/textures/metal.png", "Texture2D"), "albedo_color": col((0.52, 0.55, 0.58)), "metallic": "0.45", "roughness": "0.55"})
for name, x, z, side in (("TornIn", 1.985, 1.365, 1), ("TornOut", P1 - 0.01, 1.42, -1)):
    k.s.node(name, "MeshInstance3D", "Details", position=v3((x, 0.02, z)), mesh=k.s.res(torn_sheet(name, side), "ArrayMesh"), material_override=torn, cast_shadow="1")
k.block("DoorRail", "Details", (1.9, PH + 0.06, 1.36), (4.2, 0.07, 0.05), "rust", solid=False)
# Afuera: el ripio, la vía de al lado y la noche.
k.block("OutGround", "Details", (2.9, -0.95, 5.0), (14.0, 0.2, 7.0), "gravel", solid=False)
k.block("OutRail0", "Details", (2.9, -0.80, 3.6), (14.0, 0.12, 0.07), "track_steel", solid=False)
k.block("OutRail1", "Details", (2.9, -0.80, 5.04), (14.0, 0.12, 0.07), "track_steel", solid=False)
k.block("OutWall", "Details", (2.9, 0.6, 8.2), (14.0, 3.2, 0.2), "old_bricks_wall", solid=False)
k.light("Night", "Lights", (2.9, 2.3, 2.7), (0.48, 0.62, 1.0), 2.6, 5.5)
k.light("NightIn", "Lights", (2.7, 1.5, 0.7), (0.48, 0.62, 1.0), 0.7, 3.6)
k.light("Lantern", "Lights", (-3.2, 1.55, 0.95), (1.0, 0.78, 0.48), 0.9, 4.6)
k.mesh("LanternGlass", "Details", (0.09, 0.14, 0.09), k.emissive((1.0, 0.78, 0.48), 1.8), (-3.6, 1.62, 1.27))
k.block("LanternHook", "Details", (-3.6, 1.76, 1.30), (0.02, 0.14, 0.14), "metal", solid=False)
# Camilla metálica con las cuatro correas reventadas.
CX, CZ = -2.6, -0.55
k.block("GurneyTop", "Furniture", (CX, 0.70, CZ), (1.96, 0.05, 0.64), "metal", solid=False)
k.block("GurneyPad", "Furniture", (CX, 0.765, CZ), (1.90, 0.08, 0.58), "canvas", solid=False)
k.block("GurneyPillow", "Furniture", (CX - 0.74, 0.83, CZ), (0.34, 0.07, 0.42), "canvas", solid=False)
for i, (x, z) in enumerate(((-0.92, -0.28), (-0.92, 0.28), (0.92, -0.28), (0.92, 0.28))): k.block("GurneyLeg%d" % i, "Furniture", (CX + x, 0.34, CZ + z), (0.035, 0.68, 0.035), "metal", solid=False)
for i, z in enumerate((-0.28, 0.28)): k.block("GurneyBar%d" % i, "Furniture", (CX, 0.16, CZ + z), (1.84, 0.025, 0.025), "metal", solid=False)
k.block("GurneyCol", "Furniture", (CX, 0.5, CZ), (2.0, 1.0, 0.66), "metal", visible=False)
strap = k.s.subres("StandardMaterial3D", {"albedo_color": col((0.14, 0.09, 0.05)), "roughness": "0.85"})
for i, x in enumerate((-0.62, -0.18, 0.28, 0.70)):
    k.mesh("Strap%d" % i, "Furniture", (0.06, 0.30, 0.008), strap, (CX + x, 0.66, CZ + 0.332), rot=(0.06 * (i % 2), 0, 0.12 * (-1) ** i))
    k.mesh("StrapTop%d" % i, "Furniture", (0.06, 0.008, 0.22), strap, (CX + x, 0.812, CZ + 0.20), rot=(0, 0.10 * (-1) ** i, 0))
k.decal("PadBlood", "blood_splatter_a", (CX - 0.2, 0.809, CZ), 0.5, "up")
# La mano hundida en el fierro (data/live/vagon/mano.png la dibuja la escena con la mano de Isabella: por eso calza).
mark = k.s.subres("StandardMaterial3D", {"albedo_texture": k.s.res("res://data/live/vagon/mano.png", "Texture2D"), "transparency": "1", "roughness": "0.5", "metallic": "0.3", "normal_enabled": "true",
                                          "normal_texture": k.s.res("res://data/live/vagon/mano_n.png", "Texture2D"), "normal_scale": "1.6"})
k.s.node("HandMark", "MeshInstance3D", "Details", position=v3((1.42, 1.42, 1.3485)), rotation=v3((0, math.pi, 0)), mesh=k.s.subres("QuadMesh", {"size": "Vector2(0.36, 0.36)"}), material_override=mark, cast_shadow="0")
# Los milicianos. Ninguno tiene mordidas: están rotos.
k.infected("Muerto1", (1.75, 0.05, -0.92), yaw=-1.45, state="corpse", kind="person_soldado", pose="prone")
k.infected("Muerto2", (-4.1, 0.05, 0.95), yaw=1.9, state="corpse", kind="person_soldado", pose="sit_wall")
k.decal("Pool1", "blood_pool", (1.3, 0.012, -0.8), 1.1, "up")
k.decal("Pool2", "blood_pool", (-3.8, 0.012, 0.8), 0.9, "up")
k.decal("DragOut", "blood_drag", (1.0, 0.014, 0.55), (2.8, 0.7), "up", rot=0.2)
k.decal("SmearN", "blood_smear", (2.6, 1.1, Z0 + 0.012), (1.2, 0.6), "+z")
k.decal("HandN", "blood_handprint", (-0.6, 1.0, Z0 + 0.012), 0.32, "+z", rot=0.5)
# Interactuables.
k.door("ToHouse", (3.0, 0, 1.15), T % "switch_house", "from_wagon", prompt="SALIR", reach=1.2)
k.examine("GurneyLook", (-3.2, 0, 0.1), ["Una camilla con cuatro correas. Las cuatro, reventadas.", "Alguien se soltó solo."], reach=1.1)
k.examine("DoorLook", (1.45, 0, 1.0), ["La puerta es de fierro, del grueso de un dedo.", "La abrieron a golpes. Desde adentro."], reach=1.0)
k.live_cue("SceneVagon", "vagon", by_hand=True, needs_calm=False)
k.interact("TrackExit", "chapter_exit", (-1.95, 0, -0.30), reach="1.3", chapter="2", prompt='"TOMAR LA LISTA"', question='""', scene='NodePath("../SceneVagon")')
k.block("ListBoard", "Interactables", (-1.95, 0.812, -0.45), (0.22, 0.012, 0.31), "wood", solid=False, rot=(0, 0.25, 0))
k.mesh("ListSheet", "Interactables", (0.20, 0.002, 0.28), k.s.subres("StandardMaterial3D", {"albedo_color": col((0.78, 0.75, 0.66)), "roughness": "0.95"}), (-1.95, 0.820, -0.45), rot=(0, 0.25, 0))
# Cámaras.
k.camera("West", (-2.3, 1.25, 0.0), (4.6, 2.5, 2.8), (0.6, 2.25, 1.05), (-3.4, 0.5, -0.3), fov=64)
k.camera("East", (2.3, 1.25, 0.0), (4.6, 2.5, 2.8), (-0.9, 2.25, -1.05), (3.0, 0.7, 0.6), fov=64)
k.spawn("from_house", (2.9, 0.05, 0.55), (-0.9, -0.4))
k.leo_hint("LeoLista", (-1.6, 0, 0.3), ["Leo: Sobre la camilla hay un papel con nombres.", "Leo: Léelo si quieres. Pero léelo rápido."])
k.save(REPO + "/levels/tracks/vagon_reventado.tscn")
print("vagon_reventado ok")
