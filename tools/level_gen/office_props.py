import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
OUT = REPO + "/levels/kit/props/"
# Utilería que dice qué es cada sala (televisor, computador, teléfono, sillas, maletas, pizarra de salidas…).
# Todas miran hacia +Z. Origen: en el piso las que van paradas, en la base las que van sobre una mesa, y en el muro las colgadas.

def mesh(s, name, parent, kind, props, material, pos, rot=None):
    p = {"position": v3(pos)}
    if rot: p["rotation"] = v3(rot)
    p["mesh"] = s.subres(kind, props); p["material_override"] = material
    s.node(name, "MeshInstance3D", parent, **p)

def smat(s, c, rough=0.8, emit=None, metal=0.0):
    d = {"albedo_color": col(c), "roughness": fmt(rough), "metallic": fmt(metal)}
    if emit: d.update({"emission_enabled": "true", "emission": col(emit[0]), "emission_energy_multiplier": fmt(emit[1])})
    return s.subres("StandardMaterial3D", d)

def box(s, name, parent, size, mat, pos, rot=None):
    mesh(s, name, parent, "BoxMesh", {"size": v3(size)}, mat, pos, rot)

def cyl(s, name, parent, r, h, mat, pos, rot=None, seg=10, top=None):
    mesh(s, name, parent, "CylinderMesh", {"top_radius": fmt(r if top is None else top), "bottom_radius": fmt(r), "height": fmt(h),
                                           "radial_segments": str(seg), "rings": "1"}, mat, pos, rot)

def text(s, name, parent, pos, string, size, color, align=1):
    """Rótulo del objeto. align: 0 = desde la izquierda, 1 = centrado."""
    s.node(name, "Label3D", parent, position=v3(pos), text='"%s"' % string, font_size=str(size), pixel_size="0.002",
           modulate=col(color), outline_size="0", horizontal_alignment=str(align))

def solid(s, size, pos):
    s.node("Col", "StaticBody3D", ".", position=v3(pos))
    s.node("Shape", "CollisionShape3D", "Col", shape=s.subres("BoxShape3D", {"size": v3(size)}))

TV_TILT = 0.16   # inclinación del televisor hacia el público (la usan el mueble y la pantalla en vivo)
TV_SET = (0, 0, 0.33)

# --- Televisor de tubo colgado del muro, con brazo y antena. La imagen va aparte (tv_screen) para que parpadee en vivo.
s = Scene(); s.node("TvCrt", "Node3D")
case = smat(s, (0.075, 0.07, 0.065), 0.55); bezel = smat(s, (0.14, 0.135, 0.125), 0.45); steel = smat(s, (0.32, 0.33, 0.34), 0.45, metal=0.7)
chrome = smat(s, (0.7, 0.7, 0.68), 0.25, metal=0.9)
box(s, "WallPlate", ".", (0.24, 0.42, 0.025), steel, (0, -0.12, 0.013))
box(s, "Arm", ".", (0.07, 0.07, 0.34), steel, (0, -0.3, 0.18)); box(s, "Tray", ".", (0.6, 0.025, 0.42), steel, (0, -0.305, 0.34), rot=(TV_TILT, 0, 0))
box(s, "Cable", ".", (0.018, 0.95, 0.018), case, (0.18, 0.55, 0.012))
s.node("Set", "Node3D", ".", position=v3(TV_SET), rotation=v3((TV_TILT, 0, 0)))
box(s, "Front", "Set", (0.8, 0.6, 0.18), case, (0, 0, 0.13)); box(s, "Back", "Set", (0.6, 0.46, 0.24), case, (0, 0, -0.08))
box(s, "BezelTop", "Set", (0.8, 0.045, 0.03), bezel, (0, 0.278, 0.23)); box(s, "BezelLow", "Set", (0.8, 0.06, 0.03), bezel, (0, -0.27, 0.23))
box(s, "BezelL", "Set", (0.045, 0.5, 0.03), bezel, (-0.378, 0.01, 0.23)); box(s, "BezelR", "Set", (0.15, 0.5, 0.03), bezel, (0.325, 0.01, 0.23))
# Vidrio encendido: en el fondo prerenderizado ilumina el muro; la imagen en vivo se dibuja justo delante.
box(s, "Glass", "Set", (0.6, 0.49, 0.008), smat(s, (0.1, 0.16, 0.3), 0.2, emit=((0.22, 0.36, 0.75), 0.8)), (-0.053, 0.01, 0.222))
for i, y in enumerate((0.17, 0.08)):
    cyl(s, "Knob%d" % i, "Set", 0.026, 0.02, chrome, (0.325, y, 0.253), rot=(math.pi / 2, 0, 0), seg=10)
for i in range(5):
    box(s, "Grille%d" % i, "Set", (0.1, 0.01, 0.006), case, (0.325, -0.03 - i * 0.03, 0.247))
for i, a in enumerate((-0.55, 0.45)):
    cyl(s, "Antenna%d" % i, "Set", 0.006, 0.46, chrome, (-a * 0.42, 0.49, -0.02), rot=(0, 0, a), seg=5)
cyl(s, "AntennaBase", "Set", 0.055, 0.04, case, (0, 0.315, -0.02), seg=10)
s.save(OUT + "tv_crt.tscn")

# --- Imagen del televisor: aviso de evacuación con líneas e interferencia (shaders/tv_screen.gdshader). Mismo origen que tv_crt.
s = Scene(); s.node("TvScreen", "Node3D")
s.node("Set", "Node3D", ".", position=v3(TV_SET), rotation=v3((TV_TILT, 0, 0)))
s.node("Picture", "MeshInstance3D", "Set", position=v3((-0.053, 0.01, 0.232)), mesh=s.subres("QuadMesh", {"size": "Vector2(0.605, 0.49)"}),
       material_override=s.subres("ShaderMaterial", {"shader": s.res("res://shaders/tv_screen.gdshader", "Shader")}))
text(s, "Head", "Set", (-0.053, 0.165, 0.236), "AVISO", 44, (1.0, 0.95, 0.85))
text(s, "Line0", "Set", (-0.053, 0.05, 0.236), "TREN DE", 34, (0.95, 0.96, 1.0)); text(s, "Line1", "Set", (-0.053, -0.03, 0.236), "EVACUACIÓN", 40, (0.95, 0.96, 1.0))
text(s, "Line2", "Set", (-0.053, -0.155, 0.236), "ESTA NOCHE · PAINE", 24, (1.0, 0.85, 0.35))
s.save(OUT + "tv_screen.tscn")

# --- Computador de escritorio con monitor de tubo, gabinete y teclado (origen: sobre la mesa)
def crt_computer(root, filename, rows):
    """Mismo equipo, distinto texto en pantalla según la sala."""
    s = Scene(); s.node(root, "Node3D")
    beige = smat(s, (0.62, 0.58, 0.47), 0.7); shade = smat(s, (0.45, 0.42, 0.34), 0.75); dark = smat(s, (0.05, 0.05, 0.05), 0.5)
    box(s, "Case", ".", (0.44, 0.12, 0.4), beige, (0, 0.06, -0.06)); box(s, "Drive", ".", (0.14, 0.018, 0.006), dark, (0.12, 0.075, 0.143))
    box(s, "DriveB", ".", (0.14, 0.008, 0.006), shade, (0.12, 0.04, 0.143)); box(s, "PowerLed", ".", (0.014, 0.014, 0.006), smat(s, (0.2, 0.9, 0.3), 0.4, emit=((0.2, 0.9, 0.3), 1.5)), (-0.17, 0.04, 0.143))
    cyl(s, "Neck", ".", 0.1, 0.04, shade, (0, 0.14, -0.06), seg=12)
    box(s, "Monitor", ".", (0.4, 0.34, 0.16), beige, (0, 0.33, 0.04)); box(s, "Tube", ".", (0.3, 0.27, 0.2), shade, (0, 0.33, -0.13))
    box(s, "Bezel", ".", (0.33, 0.265, 0.008), shade, (0, 0.345, 0.122))
    box(s, "Screen", ".", (0.3, 0.235, 0.006), smat(s, (0.01, 0.05, 0.03), 0.2, emit=((0.02, 0.16, 0.07), 0.8)), (0, 0.345, 0.126))
    green = (0.45, 1.0, 0.55)
    for i, line in enumerate(rows):
        text(s, "Row%d" % i, ".", (0, 0.43 - i * 0.052, 0.131), line, 11, green)
    box(s, "Keyboard", ".", (0.44, 0.025, 0.16), beige, (0, 0.018, 0.27), rot=(0.06, 0, 0))
    for i in range(4):
        box(s, "Keys%d" % i, ".", (0.4, 0.014, 0.026), shade, (0, 0.036 - i * 0.002, 0.22 + i * 0.033), rot=(0.06, 0, 0))
    s.save(OUT + filename)

crt_computer("CrtComputer", "crt_computer.tscn", ("PAINE  VENTA DE BOLETOS", "LINEA SUR", "SERVICIO SUSPENDIDO", "> _"))
crt_computer("CrtComputerSignals", "crt_computer_signals.tscn", ("PAINE  CONTROL DE VIA", "VIA 1  OCUPADA", "BUIN  SIN RESPUESTA", "> _"))

# --- Teléfono fijo de mesa con auricular, teclas y cordón (origen: sobre la mesa)
s = Scene(); s.node("DeskPhone", "Node3D")
body = smat(s, (0.46, 0.06, 0.05), 0.4); key = smat(s, (0.82, 0.8, 0.72), 0.6); black = smat(s, (0.05, 0.05, 0.05), 0.5)
box(s, "Base", ".", (0.24, 0.05, 0.22), body, (0, 0.025, 0)); box(s, "Slope", ".", (0.23, 0.05, 0.19), body, (0, 0.06, -0.005), rot=(0.28, 0, 0))
for i in range(4):
    for j in range(3):
        box(s, "Key%d_%d" % (i, j), ".", (0.024, 0.012, 0.02), key, (-0.032 + j * 0.032, 0.088 - i * 0.0085, -0.015 + i * 0.029), rot=(0.28, 0, 0))
for i, x in enumerate((-0.085, 0.085)):
    box(s, "Cradle%d" % i, ".", (0.05, 0.05, 0.05), body, (x, 0.105, -0.07))
box(s, "Handle", ".", (0.24, 0.028, 0.045), body, (0, 0.155, -0.07))
for i, x in enumerate((-0.105, 0.105)):
    cyl(s, "Ear%d" % i, ".", 0.032, 0.035, black, (x, 0.135, -0.07), seg=10)
for i in range(7):   # cordón en espiral, caído al costado
    cyl(s, "Cord%d" % i, ".", 0.011, 0.03, black, (-0.14 - 0.012 * math.sin(i * 1.1), 0.014, -0.07 + i * 0.03), rot=(math.pi / 2, 0.35 * (-1) ** i, 0), seg=6)
s.save(OUT + "desk_phone.tscn")

# --- Silla de oficina giratoria (cinco patas con ruedas)
s = Scene(); s.node("OfficeChair", "Node3D")
fabric = smat(s, (0.13, 0.17, 0.15), 0.95); frame = smat(s, (0.06, 0.06, 0.06), 0.45, metal=0.4)
for i in range(5):
    a = i * 2 * math.pi / 5
    box(s, "Leg%d" % i, ".", (0.045, 0.035, 0.27), frame, (math.sin(a) * 0.14, 0.085, math.cos(a) * 0.14), rot=(0.08, a, 0))
    cyl(s, "Wheel%d" % i, ".", 0.032, 0.03, frame, (math.sin(a) * 0.265, 0.034, math.cos(a) * 0.265), rot=(0, a, math.pi / 2), seg=8)
cyl(s, "Column", ".", 0.028, 0.32, frame, (0, 0.25, 0), seg=8)
box(s, "SeatPan", ".", (0.4, 0.03, 0.4), frame, (0, 0.415, 0)); box(s, "Seat", ".", (0.47, 0.08, 0.46), fabric, (0, 0.465, 0.01))
box(s, "Spine", ".", (0.06, 0.42, 0.025), frame, (0, 0.62, -0.25), rot=(-0.1, 0, 0)); box(s, "BackRest", ".", (0.42, 0.44, 0.07), fabric, (0, 0.82, -0.245), rot=(-0.1, 0, 0))
for i, x in enumerate((-0.26, 0.26)):
    box(s, "ArmPost%d" % i, ".", (0.03, 0.2, 0.04), frame, (x, 0.55, -0.02)); box(s, "ArmRest%d" % i, ".", (0.05, 0.03, 0.26), frame, (x, 0.66, 0.0))
solid(s, (0.46, 0.9, 0.46), (0, 0.45, 0))
s.save(OUT + "office_chair.tscn")

# --- Fila de tres asientos plásticos de sala de espera sobre un riel
s = Scene(); s.node("SeatRow", "Node3D")
shell = smat(s, (0.62, 0.27, 0.07), 0.5); rail = smat(s, (0.14, 0.14, 0.15), 0.45, metal=0.6)
box(s, "Rail", ".", (1.5, 0.06, 0.06), rail, (0, 0.36, 0))
for i, x in enumerate((-0.6, 0.6)):
    box(s, "Post%d" % i, ".", (0.06, 0.34, 0.06), rail, (x, 0.19, 0)); box(s, "Foot%d" % i, ".", (0.07, 0.035, 0.46), rail, (x, 0.018, 0))
for i in range(3):
    x = (i - 1) * 0.52
    box(s, "Seat%d" % i, ".", (0.46, 0.035, 0.42), shell, (x, 0.42, 0.02), rot=(-0.06, 0, 0)); box(s, "Lip%d" % i, ".", (0.46, 0.05, 0.03), shell, (x, 0.415, 0.23), rot=(0.4, 0, 0))
    box(s, "Back%d" % i, ".", (0.46, 0.42, 0.03), shell, (x, 0.66, -0.2), rot=(-0.14, 0, 0)); box(s, "Strut%d" % i, ".", (0.05, 0.24, 0.03), rail, (x, 0.48, -0.2))
solid(s, (1.56, 0.86, 0.48), (0, 0.43, 0))
s.save(OUT + "seat_row.tscn")

# --- Equipaje abandonado: una maleta parada, otra acostada y a medio cerrar, y un bolso
s = Scene(); s.node("Luggage", "Node3D")
brown = smat(s, (0.3, 0.15, 0.07), 0.6); blue = smat(s, (0.09, 0.16, 0.26), 0.7); canvas = smat(s, (0.27, 0.28, 0.17), 0.95)
brass = smat(s, (0.65, 0.5, 0.2), 0.35, metal=0.8); strap = smat(s, (0.1, 0.06, 0.04), 0.8); cloth = smat(s, (0.66, 0.62, 0.54), 0.95)
s.node("Standing", "Node3D", ".", position=v3((-0.32, 0, -0.04)), rotation=v3((0, 0.18, 0)))
box(s, "Body", "Standing", (0.5, 0.62, 0.22), blue, (0, 0.34, 0)); box(s, "Rim", "Standing", (0.515, 0.635, 0.025), strap, (0, 0.34, 0))
box(s, "Grip", "Standing", (0.16, 0.025, 0.03), strap, (0, 0.7, 0))
for i, x in enumerate((-0.07, 0.07)):
    box(s, "GripPost%d" % i, "Standing", (0.02, 0.05, 0.03), strap, (x, 0.675, 0))
for i, x in enumerate((-0.17, 0.17)):
    box(s, "Lock%d" % i, "Standing", (0.045, 0.03, 0.035), brass, (x, 0.6, 0.1))
s.node("Lying", "Node3D", ".", position=v3((0.32, 0, 0.06)), rotation=v3((0, -0.32, 0)))
box(s, "Tray", "Lying", (0.62, 0.13, 0.42), brown, (0, 0.065, 0)); box(s, "Clothes", "Lying", (0.56, 0.05, 0.36), cloth, (0, 0.145, 0.01), rot=(0, 0.05, 0))
box(s, "Lid", "Lying", (0.62, 0.07, 0.42), brown, (0, 0.235, -0.035), rot=(-0.28, 0, 0)); box(s, "Sleeve", "Lying", (0.1, 0.02, 0.24), cloth, (0.16, 0.1, 0.27), rot=(0.75, 0.2, 0))
for i, x in enumerate((-0.2, 0.2)):
    box(s, "Belt%d" % i, "Lying", (0.04, 0.074, 0.425), strap, (x, 0.237, -0.035), rot=(-0.28, 0, 0))
s.node("Duffel", "Node3D", ".", position=v3((0.02, 0, -0.26)), rotation=v3((0, 0.1, 0)))
cyl(s, "Roll", "Duffel", 0.14, 0.5, canvas, (0, 0.14, 0), rot=(0, 0, math.pi / 2), seg=12)
for i, x in enumerate((-0.12, 0.12)):
    cyl(s, "Band%d" % i, "Duffel", 0.145, 0.035, strap, (x, 0.142, 0), rot=(0, 0, math.pi / 2), seg=12)
solid(s, (1.2, 0.7, 0.55), (0.02, 0.35, -0.05))
s.save(OUT + "luggage.tscn")

# --- Pizarra de salidas (origen: en el muro, centro de la pizarra)
s = Scene(); s.node("DepartureBoard", "Node3D")
frame = smat(s, (0.2, 0.12, 0.06), 0.6); board = smat(s, (0.02, 0.025, 0.025), 0.6); slat = smat(s, (0.055, 0.06, 0.06), 0.5)
box(s, "Frame", ".", (1.9, 1.02, 0.05), frame, (0, 0, 0.025)); box(s, "Board", ".", (1.8, 0.92, 0.02), board, (0, 0, 0.05))
cream = (0.92, 0.88, 0.72); red = (0.95, 0.28, 0.2); amber = (1.0, 0.75, 0.25)
text(s, "Title", ".", (0, 0.36, 0.066), "SALIDAS", 60, cream)
rows = [("HORA", "DESTINO", "ESTADO", (0.6, 0.6, 0.52), 28)] + [(h, d, "SUSPENDIDO", red, 38) for h, d in (("21:10", "ALAMEDA"), ("21:50", "RANCAGUA"), ("22:30", "ALAMEDA"))] \
     + [("--:--", "TREN ESPECIAL", "ATRASADO", amber, 38)]
for i, (hour, dest, state, tint, size) in enumerate(rows):
    y = 0.225 - i * 0.145
    if i: box(s, "Slat%d" % i, ".", (1.74, 0.125, 0.008), slat, (0, y, 0.06))
    for tag, x, string, color in (("Hour", -0.72, hour, cream), ("Dest", -0.14, dest, cream), ("State", 0.58, state, tint)):
        text(s, "%s%d" % (tag, i), ".", (x, y, 0.068), string, size, color if i else tint)
s.save(OUT + "departure_board.tscn")

# --- Calendario de pared con un tren (origen: en el muro)
s = Scene(); s.node("WallCalendar", "Node3D")
paper = smat(s, (0.86, 0.83, 0.74), 0.9); sky = smat(s, (0.35, 0.5, 0.6), 0.8); hill = smat(s, (0.3, 0.38, 0.2), 0.9); train = smat(s, (0.65, 0.12, 0.08), 0.6)
box(s, "Sheet", ".", (0.42, 0.62, 0.012), paper, (0, 0, 0.008)); box(s, "Sky", ".", (0.38, 0.26, 0.004), sky, (0, 0.155, 0.016)); box(s, "Hill", ".", (0.38, 0.09, 0.004), hill, (0, 0.07, 0.018))
box(s, "Train", ".", (0.24, 0.05, 0.004), train, (0.03, 0.125, 0.02)); box(s, "Clip", ".", (0.42, 0.02, 0.018), smat(s, (0.3, 0.3, 0.3), 0.4, metal=0.7), (0, 0.31, 0.012))
ink = smat(s, (0.25, 0.24, 0.22), 0.9)
for i in range(5):
    for j in range(7):
        box(s, "Day%d_%d" % (i, j), ".", (0.026, 0.02, 0.003), train if j == 6 else ink, (-0.156 + j * 0.052, -0.06 - i * 0.05, 0.015))
s.save(OUT + "wall_calendar.tscn")

# --- Máquina de imprimir boletos con el rollo salido, timbre y taco de boletos (origen: sobre el mesón)
s = Scene(); s.node("TicketPrinter", "Node3D")
grey = smat(s, (0.3, 0.33, 0.33), 0.5, metal=0.3); dark = smat(s, (0.05, 0.05, 0.05), 0.5); paper = smat(s, (0.88, 0.84, 0.7), 0.9); red = smat(s, (0.5, 0.08, 0.06), 0.5)
box(s, "Body", ".", (0.3, 0.16, 0.3), grey, (0, 0.08, 0)); box(s, "Slope", ".", (0.28, 0.05, 0.16), dark, (0, 0.17, 0.05), rot=(0.35, 0, 0))
cyl(s, "Roll", ".", 0.055, 0.12, paper, (0, 0.2, -0.08), rot=(0, 0, math.pi / 2), seg=12); box(s, "Slot", ".", (0.12, 0.012, 0.01), dark, (0, 0.1, 0.152))
for i in range(4):   # tira de boletos que quedó colgando
    box(s, "Strip%d" % i, ".", (0.08, 0.003, 0.075), paper, (0, 0.092 - i * 0.022, 0.185 + i * 0.066), rot=(0.32 - i * 0.05, 0, 0))
box(s, "Stubs", ".", (0.1, 0.05, 0.16), paper, (0.26, 0.025, 0.04), rot=(0, 0.2, 0)); box(s, "StubsBand", ".", (0.105, 0.052, 0.02), red, (0.26, 0.026, 0.04), rot=(0, 0.2, 0))
cyl(s, "Stamp", ".", 0.022, 0.09, red, (-0.24, 0.045, 0.08), seg=8); box(s, "StampBase", ".", (0.07, 0.02, 0.04), dark, (-0.24, 0.01, 0.08))
s.save(OUT + "ticket_printer.tscn")

# --- Diagrama de la vía: tablero con las líneas, los desvíos y las lámparas de vía ocupada (origen: en el muro, centro)
s = Scene(); s.node("TrackDiagram", "Node3D")
frame = smat(s, (0.24, 0.25, 0.24), 0.5, metal=0.5); face = smat(s, (0.045, 0.065, 0.06), 0.6); line = smat(s, (0.78, 0.76, 0.62), 0.7)
off = smat(s, (0.12, 0.1, 0.08), 0.4); on = smat(s, (1.0, 0.15, 0.08), 0.4, emit=((1.0, 0.12, 0.05), 2.2)); go = smat(s, (0.2, 0.9, 0.4), 0.4, emit=((0.15, 0.8, 0.3), 1.4))
box(s, "Frame", ".", (3.0, 0.72, 0.04), frame, (0, 0, 0.02)); box(s, "Face", ".", (2.92, 0.64, 0.02), face, (0, 0, 0.036))
for i, (y, x0, x1) in enumerate(((0.06, -1.38, 1.38), (-0.09, -1.38, 1.38), (-0.22, -0.55, 0.65))):
    box(s, "Track%d" % i, ".", (x1 - x0, 0.022, 0.008), line, ((x0 + x1) / 2, y, 0.05))
for i, (x0, y0, x1, y1) in enumerate(((-0.35, 0.06, -0.1, -0.09), (0.3, -0.09, 0.55, 0.06), (-0.75, -0.09, -0.55, -0.22), (0.65, -0.22, 0.85, -0.09))):
    box(s, "Switch%d" % i, ".", (math.hypot(x1 - x0, y1 - y0), 0.022, 0.008), line, ((x0 + x1) / 2, (y0 + y1) / 2, 0.05), rot=(0, 0, math.atan2(y1 - y0, x1 - x0)))
for i, (x, y, m) in enumerate(((-1.15, 0.06, off), (-0.65, 0.06, off), (0.0, 0.06, off), (0.8, 0.06, on), (1.2, 0.06, on), (-1.15, -0.09, off), (0.1, -0.09, go), (1.1, -0.09, on), (0.05, -0.22, off))):
    cyl(s, "Lamp%d" % i, ".", 0.028, 0.02, m, (x, y, 0.056), rot=(math.pi / 2, 0, 0), seg=10)
for i, (x, name) in enumerate(((-1.12, "HOSPITAL"), (0.05, "PAINE"), (0.72, "LINDEROS"), (1.2, "BUIN"))):
    text(s, "Station%d" % i, ".", (x, 0.2, 0.052), name, 40 if name == "PAINE" else 32, (0.92, 0.88, 0.7))
s.save(OUT + "track_diagram.tscn")
print("office props ok")
