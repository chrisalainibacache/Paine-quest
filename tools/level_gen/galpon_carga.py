import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
import vertical
T = "res://levels/tracks/%s.tscn"
# Galpón de carga (cap. 2): el teniente Salinas cuenta gente apoyado en el tope de la vía, y ahí muere («La lista» y «El tope»). La estiba alta
# guarda munición; une el costado del convoy con la pasarela. Coordenadas de la escena: tools/cinematics/galpon_salinas_anim.py (viga del tope en
# x 2,25, alto 1,06; vía en z 1,25; ellos en x 0,86 y 2,75). El vagón queda contra el tope: el piso del este se cierra y se sigue por arriba.
k = Kit("CargoShed", "Galpón de carga", ambience="barn")
k.env((0.02, 0.03, 0.05), (0.42, 0.5, 0.68), 0.55, (0.05, 0.07, 0.11), 0.03)
H = 6.2; RZ = 1.25; GATE = (-0.25, 2.75, 3.9)   # portón: z0, z1, alto
k.shell(-9.0, 9.0, -3.0, 3.0, H, floor="gravel", wall="shed_iron", ceiling="soot", wainscot="planks")
drop = ('name="EastWall"', 'name="WainscotE"')
k.s.nodes = [(h, p) for h, p in k.s.nodes if not any(d in h for d in drop)]
SHADOW = {"cast_shadow": "true"}


def blk(name, parent, pos, size, mat, solid=True, rot=None, shadow=True):
    k.block(name, parent, pos, size, mat, solid=solid, rot=rot)
    if shadow: k.s.nodes[-1][1].update(SHADOW)


def many(name, parent, size, mat, items):
    """muchas copias de una pieza en un solo dibujo (MultiMesh, solo visual)."""
    buf = []
    for x, y, z in items: buf += [1, 0, 0, x, 0, 1, 0, y, 0, 0, 1, z]
    mm = k.s.subres("MultiMesh", {"transform_format": "1", "instance_count": str(len(items)), "mesh": k.s.subres("BoxMesh", {"size": v3(size)}),
                                  "buffer": "PackedFloat32Array(%s)" % ", ".join(fmt(float(b)) for b in buf)})
    k.group(parent) if "/" not in parent else None
    k.s.node(name, "MultiMeshInstance3D", parent, multimesh=mm, material_override=k.s.res("res://levels/kit/materials/%s.tres" % mat, "Material"))


# --- Muro este con portón de verdad: el vagón entra por el hueco, nunca por el muro.
g0, g1, gh = GATE
blk("EastWallA", "Shell", (9.15, H / 2, (-3.0 + g0) / 2), (0.3, H, g0 + 3.0), "shed_iron")
blk("EastWallB", "Shell", (9.15, H / 2, (g1 + 3.0) / 2), (0.3, H, 3.0 - g1), "shed_iron")
blk("EastWallTop", "Shell", (9.15, (H + gh) / 2, (g0 + g1) / 2), (0.3, H - gh, g1 - g0), "shed_iron")
for i, z in enumerate((g0, g1)): blk("GatePost%d" % i, "Shell", (8.95, gh / 2, z), (0.2, gh, 0.16), "beam_wood", solid=False)
blk("GateLintel", "Shell", (8.95, gh + 0.09, (g0 + g1) / 2), (0.2, 0.2, g1 - g0 + 0.3), "beam_wood", solid=False)
blk("GateLeaf", "Shell", (8.8, 1.9, -1.72), (0.08, 3.7, 2.4), "planks", solid=False)   # la hoja corrediza, abierta
k.block("GateStop", "Shell", (9.6, 1.0, RZ), (0.1, 2.0, 3.0), "shed_iron"); k.s.nodes[-1][1].update({"visible": "false"})   # nadie sale por ahí
# Costillas de la plancha y pilares: que el muro no sea un paño liso.
many("RibsN", "Shell", (0.05, H, 0.05), "shed_iron", [(-8.8 + i * 0.44, H / 2, -2.98) for i in range(41)])
many("RibsS", "Shell", (0.05, H, 0.05), "shed_iron", [(-8.8 + i * 0.44, H / 2, 2.98) for i in range(41)])
many("RibsW", "Shell", (0.05, H, 0.05), "shed_iron", [(-8.98, H / 2, -2.9 + i * 0.44) for i in range(14)])
many("ColumnsS", "Shell", (0.2, H, 0.2), "beam_wood", [(x, H / 2, 2.88) for x in (-6.0, -2.0, 1.2, 4.6, 7.6)])
many("TrussesA", "Shell", (0.18, 0.26, 6.0), "beam_wood", [(x, 5.35, 0) for x in (-6.0, -2.0, 1.2, 4.6, 7.6)])
# --- Afuera: patio de noche, la vía sigue.
k.block("YardFloor", "Yard", (17.3, -0.52, 0.0), (16.0, 1.0, 16.0), "gravel")
k.block("YardNight", "Yard", (25.4, 6.0, 0.0), (0.2, 14.0, 20.0), "gravel"); k.s.nodes[-1][1].update({"visible": "false"})   # al fondo es noche: solo choque, para la revisión de huecos
k.s.node("Track", "Node3D", ".", position=v3((13.3, 0.0, RZ)), script=k.s.res("res://levels/kit/rail_track.gd", "Script"), length="22.5",
         sleeper_material=k.s.res(M("beam_wood"), "Material"), rail_material=k.s.res(M("metal"), "Material"))
k.door_frame("ToConvoy", -9.0, 0.0, "z", width=1.4, wall_side=1, panel="metal")
k.door("ToConvoy", (-8.6, 0, 0.0), T % "convoy_side", "from_shed", prompt="VOLVER", reach=1.3)
k.spawn("from_convoy", (-8.0, 0.05, 0.0), (1, 0))
k.spawn("from_walkway", (7.0, 2.75, -1.9), (-1, 0))
vertical.balcony(k, "Loft", -2.0, 8.0, -2.9, -0.9, y=2.7, rail_sides="SE", gap=("E", -2.4, -1.4))
vertical.stairs(k, "LoftStairs", -6.5, -1.9, "+x", width=1.3, rise=2.7, fill=True, mat="planks")   # fill: nadie pasa por debajo del tramo alto (E0 / C5)
k.door("ToWalkway", (7.4, 2.7, -1.9), T % "pasarela_convoy", "from_shed", prompt="SUBIR", reach=1.3, marker="PASARELA")
k.container("CargoStock", (5.4, 2.7, -2.5), "cap2_cargo_stock", kind="chest", w=1.1, h=0.8, item_ids=("ammo_shells", "ammo_9mm"), counts=(6, 10), reach=1.3)
k.note("Manifest", (-3.1, 0.91, 2.2), "cargo_manifest", paper_scale=0.8, reach=1.4, kind="form")
k.pickup("ShedShells", (2.2, 2.7, -2.4), "ammo_shells", 4)
k.infected("Stowaway", (7.0, 0.05, -1.3), yaw=-math.pi / 2, appear_flag="salinas:muerto")   # lo atrajo el choque: antes, Salinas está solo
k.leo_hint("LeoCargo", (-6.0, 0, 1.2), [
    "Leo: Lo pesado se guarda alto.",
    "Leo: Lo pesado se guarda alto. Y lo que no quieres que roben."], hide_if="salinas:muerto")
k.leo_hint("LeoStairs", (-6.4, 0, -1.9), [
    "Leo: El vagón tapó la salida. Queda la de arriba.",
    "Leo: Por la escalera se sube al altillo. Al final hay una puerta.",
    "Leo: Sube la escalera y cruza el altillo. La puerta del final da a la pasarela."], show_if="salinas:muerto", hide_if="visited:pasarela_convoy")
# --- Tope de vía de acero, del alto del bastidor del vagón (0,80 a 1,06): dos marcos de riel con tirante sobre un cimiento de hormigón y la viga que recibe
# el golpe. El teniente escribe de pie, apoyado en la viga.
blk("StopSill", "Stop", (2.20, 0.10, RZ), (0.44, 0.20, 2.30), "concrete_floor")
for i, z in enumerate((RZ - 0.80, RZ + 0.80)):
    for j, w in enumerate((-0.055, 0.055)): blk("StopPost%d_%d" % (i, j), "Stop", (2.25, 0.50, z + w), (0.15, 0.62, 0.022), "track_steel", solid=False)
    blk("StopWeb%d" % i, "Stop", (2.25, 0.50, z), (0.022, 0.62, 0.11), "track_steel")
    blk("StopBrace%d" % i, "Stop", (1.86, 0.45, z), (0.11, 1.10, 0.12), "track_steel", solid=False, rot=(0, 0, -0.72))
    blk("StopFoot%d" % i, "Stop", (1.47, 0.045, z), (0.36, 0.09, 0.30), "track_steel", solid=False)
blk("StopBeam", "Stop", (2.25, 0.93, RZ), (0.26, 0.26, 2.25), "track_steel")
many("StopBolts", "Stop", (0.03, 0.05, 0.05), "track_steel", [(2.115, y, RZ + dz) for y in (0.86, 1.0) for dz in (-0.87, -0.73, 0.73, 0.87)])
# --- La escena: director, decorado que se mueve, elenco y textos.
F = "SalinasFlow"; S = lambda n: k.s.res("res://levels/kit/live/%s.gd" % n, "Script"); mat = lambda n: k.s.res(M(n), "Material")
k.s.node(F, "Node3D", ".", script=S("salinas_flow"))
std = lambda **p: k.s.subres("StandardMaterial3D", p)
iron = std(albedo_color=col((0.13, 0.125, 0.12)), metallic="0.55", roughness="0.55"); worn = std(albedo_color=col((0.22, 0.21, 0.20)), metallic="0.7", roughness="0.35")
box = lambda s: k.s.subres("BoxMesh", {"size": v3(s)}); cyl = lambda r, h, n=20: k.s.subres("CylinderMesh", {"top_radius": fmt(r), "bottom_radius": fmt(r), "height": fmt(h), "radial_segments": str(n)})


def piece(name, parent, mesh, material, pos, rot=None, shadow=True):
    p = {"position": v3(pos)}
    if rot: p["rotation"] = v3(rot)
    p.update({"mesh": mesh, "material_override": material})
    if not shadow: p["cast_shadow"] = "0"
    k.s.node(name, "MeshInstance3D", parent, **p)


W = F + "/Wagon"; L = 8.4; HOME = 6.82   # frente del bastidor, detenido; choca en 2,42
k.s.node("Wagon", "Node3D", F, position=v3((HOME, 0, RZ)))
def wb(name, pos, size, m, solid=False): blk(name, W, pos, size, m, solid=solid)
wb("Frame", (L / 2, 0.93, 0), (L, 0.26, 2.2), "shed_iron", True); wb("Body", (L / 2 + 0.08, 2.12, 0), (L - 0.12, 2.12, 2.36), "wagon_oxide", True); wb("Roof", (L / 2 + 0.05, 3.24, 0), (L + 0.1, 0.14, 2.5), "metal")
for i, z in enumerate((-1.14, -0.57, 0.0, 0.57, 1.14)): wb("EndRib%d" % i, (0.10, 2.12, z), (0.09, 2.12, 0.08), "shed_iron")
for i, y in enumerate((1.12, 1.75, 2.45, 3.1)): wb("EndBar%d" % i, (0.085, y, 0), (0.07, 0.08, 2.36), "shed_iron")
many("SideRibs", W, (0.08, 2.1, 0.06), "shed_iron", [(0.7 + i * 0.95, 2.12, s * 1.2) for i in range(8) for s in (-1, 1)])
for i, s in enumerate((-1, 1)): wb("Door%d" % i, (3.7, 2.05, s * 1.24), (1.7, 1.95, 0.06), "planks")
piece("Ladder0", W, box((0.03, 1.7, 0.03)), iron, (-0.01, 1.95, 0.72)); piece("Ladder1", W, box((0.03, 1.7, 0.03)), iron, (-0.01, 1.95, 1.05))
for i in range(5): piece("Rung%d" % i, W, box((0.03, 0.03, 0.33)), iron, (-0.01, 1.25 + i * 0.35, 0.885))
k.s.node("Number", "Label3D", W, position=v3((0.045, 2.78, -0.30)), rotation=v3((0, -math.pi / 2, 0)), text='"EFE  2117"', font_size="44", pixel_size="0.005", modulate=col((0.72, 0.69, 0.62)), outline_size="0", shaded="true")
k.s.node("Wheels", "Node3D", W)
for i, x in enumerate((1.25, 2.95, 5.6, 7.3)):
    k.s.node("Axle%d" % i, "Node3D", W + "/Wheels", position=v3((x, 0.57, 0))); A = W + "/Wheels/Axle%d" % i
    piece("Bar", A, cyl(0.06, 1.1, 10), iron, (0, 0, 0), (math.pi / 2, 0, 0))
    for j, z in enumerate((-0.5, 0.5)):
        s = -1 if j == 0 else 1
        piece("Tread%d" % j, A, cyl(0.42, 0.11, 36), worn, (0, 0, z), (math.pi / 2, 0, 0)); piece("Face%d" % j, A, cyl(0.37, 0.12, 36), iron, (0, 0, z + s * 0.004), (math.pi / 2, 0, 0)); piece("Hub%d" % j, A, cyl(0.10, 0.17, 16), worn, (0, 0, z + s * 0.01), (math.pi / 2, 0, 0))
        for q in range(4): piece("Spoke%d_%d" % (j, q), A, box((0.70, 0.055, 0.02)), worn, (0, 0, z + s * 0.066), (0, 0, q * math.pi / 4), shadow=False)
for i, x in enumerate((2.1, 6.45)):
    for j, z in enumerate((-0.66, 0.66)): piece("Bogie%d_%d" % (i, j), W, box((2.3, 0.16, 0.08)), iron, (x, 0.72, z)); 
# Franjas gastadas de la viga, por el lado del vagón y por el de Isabella.
paint = [std(albedo_color=col(c), roughness="0.8", metallic="0.1") for c in ((0.20, 0.022, 0.018), (0.33, 0.31, 0.27))]
for q in range(9):
    for x in (2.1185, 2.3815): piece("Stripe%d%s" % (q, "W" if x < 2.25 else "E"), "Stop", box((0.003, 0.20, 0.235)), paint[q % 2], (x, 0.93, RZ - 0.98 + q * 0.245), shadow=False)
# Freno de vía: la traba de acero sujeta la rueda delantera sobre el riel; una palanca de patio, afuera del portón, la saca con un eje a ras de suelo.
B = F + "/Brake"; LX, LZ = 10.90, -0.55; TX = HOME + 1.25 - 0.36 - 0.13
k.s.node("Brake", "Node3D", F)
k.s.node("Block", "Node3D", B, position=v3((TX, 0.13, RZ - 0.72)))   # gira hacia afuera sobre su bisagra
grip = std(albedo_color=col((0.42, 0.39, 0.35)), metallic="0.6", roughness="0.38"); red = std(albedo_color=col((0.33, 0.045, 0.03)), roughness="0.7", metallic="0.3")
piece("Wedge", B + "/Block", k.s.subres("PrismMesh", {"left_to_right": "0.0", "size": "Vector3(0.30, 0.26, 0.12)"}), red, (0, 0.15, 0.22), (0, math.pi, 0))
piece("Arm", B + "/Block", box((0.09, 0.035, 0.30)), iron, (0.02, 0.03, 0.10)); piece("Hinge", B + "/Block", cyl(0.035, 0.22, 14), worn, (0, 0, 0), (0, 0, math.pi / 2))
piece("Bed", B, box((0.34, 0.05, 0.26)), iron, (TX, 0.08, RZ - 0.72)); piece("Shaft", B, cyl(0.022, LX - TX, 10), iron, ((LX + TX) / 2, 0.13, RZ - 0.72 - 0.10), (0, 0, math.pi / 2), shadow=False)
piece("Base", B, box((0.42, 0.05, 0.66)), iron, (LX, 0.025, LZ)); piece("Link", B, box((0.05, 0.03, RZ - 0.82 - LZ)), iron, (LX + 0.09, 0.10, (RZ - 0.82 + LZ) / 2), shadow=False)
for i, x in enumerate((-0.045, 0.045)): piece("Quadrant%d" % i, B, cyl(0.34, 0.018, 40), iron, (LX + x, 0.06, LZ), (0, 0, math.pi / 2))
for i in range(13): n_ = math.radians(-42 + i * 7); piece("Tooth%d" % i, B, box((0.10, 0.030, 0.022)), worn, (LX, 0.06 + math.cos(n_) * 0.342, LZ + math.sin(n_) * 0.342), (n_, 0, 0), shadow=False)
k.s.node("Lever", "Node3D", B, position=v3((LX, 0.06, LZ))); V = B + "/Lever"
piece("Bar", V, box((0.024, 0.86, 0.055)), iron, (0, 0.43, 0)); piece("Neck", V, cyl(0.0115, 0.10, 14), worn, (0, 0.90, 0)); piece("Grip", V, cyl(0.0135, 0.19, 20), grip, (0, 1.02, 0)); piece("Knob", V, k.s.subres("SphereMesh", {"radius": "0.020", "height": "0.040"}), grip, (0, 1.125, 0))
k.s.node("Latch", "Node3D", V, position=v3((0, 0.86, 0.030))); piece("Trigger", V + "/Latch", box((0.014, 0.15, 0.008)), worn, (0, 0.095, 0.022), (0.10, 0, 0)); piece("Pin", V + "/Latch", box((0.02, 0.05, 0.03)), iron, (0, 0.0, 0.004))
piece("LatchRod", V, cyl(0.0045, 0.50, 8), worn, (0, 0.60, 0.036), shadow=False); piece("Pawl", V, box((0.05, 0.05, 0.03)), worn, (0, 0.37, 0.030), shadow=False)
# Lámpara colgante: cuelga de la viga y se mece desde arriba.
k.s.node("Lamp", "Node3D", F, position=v3((2.05, 5.3, 1.05)))
shade = std(albedo_color=col((0.10, 0.13, 0.11)), metallic="0.4", roughness="0.5", cull_mode="2"); bulb = std(albedo_color=col((1, 0.86, 0.62)), emission_enabled="true", emission=col((1, 0.8, 0.52)), emission_energy_multiplier="5.0")
piece("Cord", F + "/Lamp", cyl(0.012, 2.1, 6), iron, (0, -1.05, 0), shadow=False)
piece("Shade", F + "/Lamp", k.s.subres("CylinderMesh", {"top_radius": "0.05", "bottom_radius": "0.27", "height": "0.2", "radial_segments": "24", "cap_bottom": "false"}), shade, (0, -2.16, 0), shadow=False)
piece("Bulb", F + "/Lamp", k.s.subres("SphereMesh", {"radius": "0.055", "height": "0.11"}), bulb, (0, -2.22, 0), shadow=False)
k.s.node("Cone", "SpotLight3D", F + "/Lamp", position=v3((0, -2.2, 0)), rotation=v3((-math.pi / 2, 0, 0)), light_color=col((1.0, 0.86, 0.68)), light_energy="3.4", spot_range="6.5", spot_angle="61.0", spot_angle_attenuation="0.7", spot_attenuation="1.1", shadow_enabled="true", shadow_bias="0.12", shadow_normal_bias="3.0", shadow_blur="2.0")
k.s.node("Bounce", "OmniLight3D", F, position=v3((1.6, 0.9, 0.2)), light_color=col((1.0, 0.78, 0.55)), light_energy="0.28", omni_range="4.0", light_specular="0.0")
# Luna por el portón.
def spot(name, pos, target, color, energy, rng, angle, shadow=True):
    k.s.node(name, "SpotLight3D", "Lights", position=v3(pos), rotation=v3(look_rotation(pos, target)), light_color=col(color), light_energy=fmt(energy), spot_range=fmt(rng), spot_angle=fmt(angle), spot_attenuation="0.6", shadow_enabled="true" if shadow else "false")
k.group("Lights"); spot("Moon", (17.5, 6.2, -4.4), (5.5, 0.6, 0.2), (0.5, 0.66, 1.0), 9.0, 24.0, 19.0)
k.light("YardGlow", "Lights", (14.5, 4.5, 2.0), (0.35, 0.5, 0.95), 2.2, 11.0); k.light("LoftGlow", "Lights", (-4.5, 3.4, 1.2), (0.45, 0.58, 0.95), 0.7, 7.0)
# Libreta sobre el tablón, hoja y lápiz (se mueven con la actuación).
cloth = std(albedo_color=col((0.07, 0.06, 0.055)), roughness="0.8"); paper = std(albedo_color=col((0.60, 0.58, 0.52)), albedo_texture=k.s.res("res://data/live/galpon_salinas/hoja_limpia.png", "Texture2D"), roughness="0.95", cull_mode="2")   # la misma libreta de «Las manos»
piece("Notebook", F, box((0.166, 0.010, 0.118)), cloth, (2.25, 1.065, 1.28)); piece("Pages", F, k.s.subres("PlaneMesh", {"size": "Vector2(0.110, 0.152)"}), paper, (2.25, 1.0712, 1.28), (0, math.pi / 2, 0), shadow=False)
C = F + "/Cast"
CLIPS = ["salinas_lista", "salinas_tope", "piernas_tope", "isabella_lista", "isabella_tope", "vieja_tope", "objetos_lista", "objetos_tope"]
k.s.node("Cast", "Node3D", F, script=S("live_cast"), clips="Dictionary[StringName, Animation]({%s})" % ", ".join('&"%s": %s' % (c, k.s.res("res://data/live/galpon_salinas/%s.res" % c, "Animation")) for c in CLIPS))
k.s.node("Sheet", "Node3D", C)
page = std(albedo_color=col((0.60, 0.58, 0.52)), albedo_texture=k.s.res("res://data/live/galpon_salinas/hoja_lista.png", "Texture2D"), roughness="0.95", cull_mode="2")
piece("Paper", C + "/Sheet", k.s.subres("PlaneMesh", {"size": "Vector2(0.110, 0.152)"}), page, (0, 0.002, 0.076), shadow=False)
k.s.node("Pencil", "Node3D", C); piece("Wood", C + "/Pencil", cyl(0.0036, 0.12, 8), std(albedo_color=col((0.40, 0.27, 0.06)), roughness="0.5"), (0.06, 0, 0), (0, 0, math.pi / 2), shadow=False)
k.s.node("Lista", "Node3D", F, script=S("salinas_lista")); k.s.node("Tope", "Node3D", F, script=S("salinas_tope"))
k.s.node("TakeSheet", "Node3D", F, position=v3((1.75, 0.0, 1.25)), script=S("take_sheet"), prompt='"TOMAR LA HOJA"', reach="1.6")
# Sangre: charco sobre el tablón, chorreras por su cara y charco en la grava.
k.s.node("Blood", "Node3D", F); sh = k.s.res("res://shaders/blood_spread.gdshader", "Shader")
def blood(name, size, pos, rot, origin, run, reach, speed, prio):
    m = k.s.subres("ShaderMaterial", {"render_priority": str(prio), "shader": sh, "shader_parameter/progress": "0.0", "shader_parameter/origin": "Vector2(%s, %s)" % origin, "shader_parameter/size_m": "Vector2(%s, %s)" % size, "shader_parameter/run": fmt(run), "shader_parameter/reach_m": fmt(reach)})
    k.s.node(name, "MeshInstance3D", F + "/Blood", position=v3(pos), rotation=v3(rot), mesh=k.s.subres("QuadMesh", {"size": "Vector2(%s, %s)" % size}), material_override=m, cast_shadow="0", **{"metadata/speed": fmt(speed)})
# QuadMesh acostado: su «arriba» (UV y=0) queda hacia el vagón, de donde sale la sangre.
blood("BeamTop", (1.3, 0.25), (2.25, 1.0635, 0.88), (-math.pi / 2, math.pi / 2, 0), (0.5, 0.0), 0.0, 0.52, 1.0, 1)
blood("BeamFace", (1.2, 0.26), (2.1155, 0.93, 0.88), (0, -math.pi / 2, 0), (0.5, 0.0), 1.0, 0.42, 1.0, 1)
blood("Ground", (1.6, 1.1), (1.80, 0.022, 0.88), (-math.pi / 2, math.pi / 2, 0), (0.5, 0.35), 0.0, 0.62, 1.0, 1)
blood("WagonFace", (1.2, 0.26), (-0.006, 0.93, -0.37), (0, -math.pi / 2, 0), (0.5, 0.0), 1.0, 0.45, 1.6, 1)
k.s.nodes[-1] = (k.s.nodes[-1][0].replace('parent="%s/Blood"' % F, 'parent="%s"' % W), k.s.nodes[-1][1])
blood("Rails", (1.5, 1.0), (2.85, 0.085, 0.92), (-math.pi / 2, math.pi / 2, 0), (0.5, 0.5), 0.0, 0.60, 1.3, 1)
drop = k.s.subres("SphereMesh", {"radius": "0.5", "height": "1.0", "radial_segments": "8", "rings": "4"})
k.s.node("Spray", "MultiMeshInstance3D", F, position=v3((2.36, 1.04, 0.86)), script=S("blood_spray"), drop=drop)
# Focos de faena en el muro sur: los prende el golpe del vagón (salinas_flow.gd). Durante la escena manda la lámpara; después, Skull se tiene que ver.
k.s.node("Work", "Node3D", "Lights"); k.s.nodes[-1][1]["visible"] = "false"
work = k.emissive((1.0, 0.86, 0.62), 1.6)
for name, x, y, z in (("WorkWest", -6.4, 3.6, 2.9), ("WorkMid", 0.2, 3.6, 2.9), ("WorkEast", 6.2, 5.2, 2.9)):
    k.mesh(name + "Lens", "Lights/Work", (0.34, 0.16, 0.05), work, (x, y, z))
    k.mesh(name + "Hood", "Lights/Work", (0.42, 0.05, 0.2), k.s.res(M("metal"), "Material"), (x, y + 0.11, z - 0.06))
    k.light(name, "Lights/Work", (x, y - 0.1, z - 0.75), (1.0, 0.82, 0.58), 1.7, 6.5)
# Y uno en el muro de la escalera: es por donde se arranca.
k.mesh("WorkStairsLens", "Lights/Work", (0.34, 0.16, 0.05), work, (-4.4, 4.5, -2.9))
k.mesh("WorkStairsHood", "Lights/Work", (0.42, 0.05, 0.2), k.s.res(M("metal"), "Material"), (-4.4, 4.61, -2.84))
k.light("WorkStairs", "Lights/Work", (-4.4, 4.2, -2.1), (1.0, 0.82, 0.58), 1.5, 4.5)
k.camera("West", (-5.0, 3.0, 0.0), (8.0, 6.0, 5.8), (-0.8, 3.6, 2.4), (-5.2, 0.5, -0.2), fov=60)
k.camera("East", (3.5, 1.4, 0.0), (9.6, 2.8, 5.8), (-1.9, 3.3, 2.3), (2.4, 0.7, 0.4), fov=58)
k.camera("Loft", (3.0, 4.3, -1.6), (10.5, 2.6, 2.6), (-1.6, 5.4, 2.2), (3.6, 2.8, -1.8), fov=60, priority=1)
detail.dress(k, -9.0, 9.0, -3.0, 3.0, H, theme="storage", seed=602, extinguisher=False, dado=False, avoid_rects=[(-6.9, 8.3, -3.2, -0.5), (0.0, 9.0, -0.5, 3.0), (-6.4, 2.0, -0.4, 1.7), (-2.6, 3.0, 1.5, 3.2)], extra=8, windows=False)
for i, (x, z, r) in enumerate(((6.4, -2.3, 0.1), (5.1, -2.45, -0.2), (3.0, -2.4, 0.3), (-3.1, 2.2, 0.15), (-4.4, 2.3, -0.1), (-8.3, -2.5, 0.06))): k.prop("SetCrate%d" % i, "Props", "crate", (x, 0, z), rot=(0, r, 0))
k.s.nodes = [(h, p) for h, p in k.s.nodes if not ('parent="Detail"' in h and any('name="%s' % n in h for n in ("Dado", "Base")))]   # el zócalo del kit no va en un galpón de plancha
for h, p in k.s.nodes:   # los estantes, pegados al muro
    if 'name="ShelfUnit' in h: x, y, z = map(float, p["position"][8:-1].split(",")); p["position"] = v3((x + (.4 if z < 0 else 0), y, math.copysign(2.66, z)))   # el del norte, hasta la escalera: la rendija entre ambos era una ratonera
k.way_out([(-6.7, 0.0, -1.9), (-2.0, 2.7, -1.9), (6.9, 2.7, -1.9)], "pasarela_convoy",
          ["¡Arriba, Isabella! ¡Por la escalera!", "¡La escalera! ¡Sube!", "¡Por acá arriba, sígueme!"], after_flag="salinas:muerto")
k.stalker_room(keep="Stowaway", charge=True)
k.save(REPO + "/levels/tracks/galpon_carga.tscn")
print("galpon_carga ok")
