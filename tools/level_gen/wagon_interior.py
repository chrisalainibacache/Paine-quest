import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
T = "res://levels/tracks/%s.tscn"
# Interior del vagón: pasillo angosto entre asientos, ventanas rotas, luces
# que parpadean. Aquí quedó la planilla del conductor y la llave del maquinista.
k = Kit("WagonInterior", "Interior del vagón", ambience="train_interior")
k.env((0.02, 0.022, 0.03), (0.34, 0.36, 0.43), 0.75, (0.05, 0.05, 0.065), 0.045)
X0, X1, Z0, Z1, H = -7.0, 7.0, -1.65, 1.65, 2.5
k.shell(X0, X1, Z0, Z1, H, floor="planks", wall="wagon_wall", ceiling="wagon_wall", wainscot="wagon_dado")
# El muro del oeste tiene el hueco de la puerta de verdad: por ahí se ve a Skull afuera mientras ella la cierra (stalker_siege.gd). El muro
# entero queda solo como choque.
for header, props in k.s.nodes:
    if any('name="%s"' % n in header for n in ("WestWall", "WainscotW")):
        props["visible"] = "false"
DOOR_W, DOOR_H = 0.9, 2.2
for tag, z in (("N", -1.05), ("S", 1.05)):
    k.block("West" + tag, "Shell", (X0 - 0.15, H / 2, z), (0.3, H, 1.2), "wagon_wall", solid=False)
    k.block("WestDado" + tag, "Shell", (X0 + 0.01, 0.6, z), (0.03, 1.2, 1.2), "wagon_dado", solid=False)
k.block("WestTop", "Shell", (X0 - 0.15, (DOOR_H + H) / 2, 0.0), (0.3, H - DOOR_H, DOOR_W), "wagon_wall", solid=False)
glass = k.emissive((0.08, 0.1, 0.16), 0.5)
for side, z in (("N", Z0 + 0.01), ("S", Z1 - 0.01)):
    for i in range(6):
        x = -5.5 + i * 2.2
        k.mesh("Win%s%d" % (side, i), "Windows", (1.3, 0.75, 0.02), glass, (x, 1.55, z))
        inner = 0.004 if side == "N" else -0.004
        k.block("WinFrame%s%d" % (side, i), "Windows", (x, 1.55, z - inner), (1.44, 0.89, 0.02), "metal", solid=False)
        k.block("WinBar%s%d" % (side, i), "Windows", (x, 1.72, z + inner * 3), (1.3, 0.035, 0.02), "metal", solid=False)
for i, x in enumerate((-5.5, -3.3, -1.1, 1.1, 3.3, 5.5)):
    for side, z in (("N", -1.15), ("S", 1.15)):
        if (x, side) in ((1.1, "S"), (-3.3, "N")):
            continue  # asientos arrancados: espacio para pelear
        k.prop("Seats%s%d" % (side, i), "Seats", "seat_pair", (x, 0, z))
# Entre respaldo y respaldo queda justo el ancho de Isabella (0,56 m): entraba y no salía más. Se cierra con una colisión invisible
# (tests/traps_test.gd).
with k.untracked():
    for i in range(5):
        for side, z in (("N", -1.15), ("S", 1.15)):
            if (side, i) not in (("S", 2), ("S", 3), ("N", 0), ("N", 1)):   # ahí falta un par: hay espacio de sobra
                k.block("Gap%s%d" % (side, i), "Seats", (-4.4 + i * 2.2, 0.625, z), (0.58, 1.25, 0.95), "metal", visible=False)
for side, z in (("N", -1.45), ("S", 1.45)):
    k.block("Rack" + side, "Details", (0, 2.0, z), (13.6, 0.04, 0.35), "metal", solid=False)
# Puerta del oeste: hoja de fierro con ventanilla. Las piezas que empiezan con «ToTrain» y no son marco giran con la bisagra (stalker_door.gd).
DX = X0 + 0.04
k.block("ToTrainPanel", "Doors", (DX, DOOR_H / 2, 0.0), (0.05, DOOR_H, DOOR_W), "wagon_door", solid=False, visible=False)   # medida de la hoja
for name, y, z, sy, sz, sx, mat, dx in (
        ("Low", 0.61, 0.0, 1.22, DOOR_W, 0.05, "wagon_door", 0.0), ("Top", 2.06, 0.0, 0.28, DOOR_W, 0.05, "wagon_door", 0.0),
        ("SideN", 1.57, -0.355, 0.7, 0.19, 0.05, "wagon_door", 0.0), ("SideS", 1.57, 0.355, 0.7, 0.19, 0.05, "wagon_door", 0.0),
        ("Glass", 1.57, 0.0, 0.7, 0.52, 0.012, "door_glass", 0.0),
        ("RimTop", 1.925, 0.0, 0.035, 0.59, 0.012, "metal", 0.03), ("RimLow", 1.215, 0.0, 0.035, 0.59, 0.012, "metal", 0.03),
        ("RimN", 1.57, -0.277, 0.745, 0.035, 0.012, "metal", 0.03), ("RimS", 1.57, 0.277, 0.745, 0.035, 0.012, "metal", 0.03),
        ("Kick", 0.24, 0.0, 0.34, 0.76, 0.008, "metal", 0.028), ("Rib", 0.74, 0.0, 0.05, 0.82, 0.02, "wagon_door", 0.034),
        ("Plate", 0.9, -0.37, 0.24, 0.075, 0.01, "metal", 0.03), ("Handle", 0.93, -0.345, 0.03, 0.15, 0.03, "metal", 0.07)):
    k.block("ToTrain" + name, "Doors", (DX + dx, y, z), (sx, sy, sz), mat, solid=False)
for tag, z in (("L", -0.5), ("R", 0.5)):
    k.block("ToTrainFrame" + tag, "Doors", (X0 + 0.03, 1.14, z), (0.09, 2.28, 0.1), "metal", solid=False)
k.block("ToTrainFrameTop", "Doors", (X0 + 0.03, 2.25, 0.0), (0.09, 0.1, 1.1), "metal", solid=False)
k.block("ToTrainFrameSill", "Doors", (X0 + 0.1, 0.02, 0.0), (0.24, 0.04, 1.1), "metal", solid=False)
# Detrás de la hoja: noche. Mientras dura el asedio se cambia por el andén de verdad (grupo «Outside», escondido el resto del tiempo).
k.mesh("NightBehind", "Doors", (0.02, DOOR_H, DOOR_W), k.emissive((0.03, 0.045, 0.08), 0.5), (X0 - 0.06, DOOR_H / 2, 0.0))
k.group("Outside")
k.s.nodes[-1][1]["visible"] = "false"
k.block("OutGround", "Outside", (-11.2, -0.5, 0.0), (8.0, 0.1, 9.0), "gravel", solid=False)
k.block("OutStep", "Outside", (-7.6, -0.28, 0.0), (0.5, 0.08, 1.1), "metal", solid=False)
k.block("OutLoco", "Outside", (-11.6, 1.1, -3.4), (6.0, 3.4, 1.6), "train_red", solid=False, rot=(0, 0.12, 0))
k.block("OutWall", "Outside", (-12.0, 1.3, 4.1), (7.0, 3.6, 0.4), "concrete_wall", solid=False)
k.mesh("OutNight", "Outside", (0.05, 9.0, 14.0), k.emissive((0.075, 0.095, 0.18), 0.8), (-15.0, 3.2, 0.0))
k.light("OutMoon", "Outside", (-10.4, 2.5, -0.8), (0.42, 0.52, 1.0), 2.6, 4.4)
k.light("OutFire", "Outside", (-10.8, 0.6, 2.0), (1.0, 0.45, 0.16), 1.6, 3.8, flicker=True)
k.door_frame("ToConvoy", 7.0, 0.0, "z", width=0.9, wall_side=-1, panel="rust")
lamp = k.emissive((1.0, 0.92, 0.75), 1.0)
# Lado de la puerta del oeste, el que más se mira: foco encima, rayas de luz que entran por la ventana y el aviso del coche.
k.mesh("DoorLamp", "Lights", (0.06, 0.07, 0.34), lamp, (X0 + 0.04, 2.39, 0.0))
k.light("DoorLampLight", "Lights", (X0 + 0.55, 2.2, 0.0), (1.0, 0.84, 0.6), 0.9, 3.4)
ray = k.s.subres("StandardMaterial3D", {"transparency": "1", "blend_mode": "1", "shading_mode": "0", "albedo_color": "Color(0.42, 0.34, 0.2, 0.2)"})
for i, (z, y, ln) in enumerate(((-1.02, 1.72, 1.0), (-1.2, 1.34, 0.9), (1.05, 1.62, 0.95))):
    k.mesh("Ray%d" % i, "Lights", (0.002, 0.13, ln), ray, (X0 + 0.004, y, z), rot=(0.55, 0, 0))
k.mesh("Notice", "Details", (0.004, 0.36, 0.28), k.s.res(M("train_cream"), "Material"), (X0 + 0.004, 1.62, 0.98))
for i, x in enumerate((-4.5, 0.0, 4.5)):
    k.mesh("Lamp%d" % i, "Lights", (1.2, 0.04, 0.12), lamp, (x, H - 0.03, 0.0))
k.light("LampWest", "Lights", (-4.5, H - 0.3, 0.0), (1.0, 0.9, 0.72), 0.8, 4.5)
k.light("LampMid", "Lights", (0.0, H - 0.3, 0.0), (1.0, 0.9, 0.72), 0.7, 4.5, flicker=True)
k.light("LampEast", "Lights", (4.5, H - 0.3, 0.0), (1.0, 0.9, 0.72), 0.6, 4.5, flicker=True)
k.decal("BloodWin", "blood_splatter_a", (-1.1, 1.4, -1.64), 1.0, "+z")
k.decal("HandWin", "blood_handprint", (3.3, 1.5, 1.64), 0.35, "-z", rot=0.4)
k.decal("Smear", "blood_smear", (-5.0, 0.9, 1.64), (1.0, 0.5), "-z")
k.decal("Drag", "blood_drag", (0.5, 0.012, 0.0), (3.0, 0.7), "up", rot=3.1)
k.decal("Pool", "blood_pool", (1.2, 0.013, 0.55), 1.1, "up")
k.decal("Footprints", "blood_footprints", (-3.6, 0.014, 0.0), (1.6, 0.7), "up")
# Interactuables.
k.door("ToDerailed", (-6.6, 0, 0.0), T % "derailed_train", "from_wagon", prompt="SALIR", reach=1.2)
k.door("ToConvoy", (6.6, 0, 0.0), T % "convoy_side", "from_wagon", prompt="SALIR", reach=1.2)
# Asedio de Skull a la puerta del oeste (stalker_siege.gd): ella entra corriendo, la cierra y la traba con el fierro que está apoyado al lado.
# Los dos soportes van en el muro, a cada lado del marco. Cuando él se calla, el fierro se saca desde adentro.
with k.untracked():
    k.interact("Siege", "stalker_siege", (-6.6, 0, 0.0), reach="1.3", door_path='NodePath("../ToDerailed")', spawn='"from_derailed"',
               key_flag='"puzzle:cap2_tool_case:container_searched"', talk_flag='"talked:rojas"',
               body=k.s.res("res://assets/characters/maquinista/maquinista.glb", "PackedScene"),
               quiet_lines='PackedStringArray("Leo: Se calló. Eso es peor.")')
    for tag, z in (("N", -0.62), ("S", 0.62)):
        iron = k.s.res(M("metal"), "Material")
        k.mesh("BracketPlate" + tag, "Interactables", (0.012, 0.2, 0.09), iron, (X0 + 0.01, 1.1, z))
        k.mesh("BracketArm" + tag, "Interactables", (0.13, 0.022, 0.055), iron, (X0 + 0.075, 1.07, z))
        k.mesh("BracketLip" + tag, "Interactables", (0.016, 0.085, 0.055), iron, (X0 + 0.137, 1.105, z))
# La llave del maquinista (la única llave del capítulo: abre el galpón de carga) va en el estuche del conductor, sin candado.
# Asiento abatible del conductor en el hueco de los asientos arrancados; el estuche va en el piso, delante, a la vista de la cámara (antes flotaba a medio metro).
k.prop("ConductorSeat", "Seats", "conductor_seat", (-3.3, 0, Z0 + 0.01))
k.examine("ToolCaseLook", (-3.3, 0, -0.5), ["Un estuche metálico, corrido de debajo del asiento. Candado roto.", "En la tapa, con plumón: «llave galpón de carga»."], reach=1.2)
k.container("ToolCase", (-3.3, 0.0, -0.62), "cap2_tool_case", kind="toolbox", face="+z", h=0.26, item_ids=("engineer_key", "ammo_shells", "handroll"), counts=(1, 12, 1), reach=1.3)
# Arma nueva del capítulo: el Mauser del sargento Rojas (milicia), sobre el portaequipaje encima de su asiento (él sigue sentado, moribundo).
k.pickup("CarabinerosMauser", (-4.5, 2.05, 1.45), "mauser", rot=(0, 0.7, 0), sets_flag="found:mauser")
with k.untracked():
    k.pickup("MauserAmmo", (-4.2, 0.0, 0.55), "ammo_9mm", 20, rot=(0, 0.3, 0))
k.note("ConductorLog", (-3.3, 0.545, -1.36), "conductor_log", paper_rot=(0, 1.2, 0), paper_scale=0.7, reach=1.3, kind="form")
k.examine("Seat15", (3.3, 0, -0.55), ["Asiento 15. En el suelo, una venda tiesa de sangre seca."], reach=1.0)   # F2
k.examine("Window", (1.1, 0, 0.5), ["Por la ventana rota se ve la locomotora volcada.", "Afuera, algo se mueve entre los vagones. Se agacha cuando miro."], reach=1.0)
# Infectados.
k.infected("Lying", (0.2, 0.05, 0.0), yaw=1.57, state="lying", kind="infected_burnt")
k.infected("Standing", (5.7, 0.05, 0.0), yaw=math.pi / 2, kind="infected_pale")
# Estallido 1: al sacar la llave del estuche suben tres infectados por el extremo este (el coche es angosto: no más).
_BURST = "puzzle:cap2_tool_case:container_searched"
# Manotazos que recorren las ventanas de oeste a este y un vidrio que revienta por donde suben. Sin pausa.
k.story_beat("StoryEstallido", ["Isabella: «No, no, no… ¡mierda!»", "Leo: ¡Por el fondo! ¡Están subiendo!"], requires_flag=_BURST, once_flag="beat:estallido_coche",
             play_now=True, shout_only=True,
             sounds=dict(cues=[(0.0, "impact_metal", 3.0, 0.6, (-4.5, 1.5, -1.7)), (0.22, "impact_metal", 3.0, 0.55, (-2.0, 1.5, 1.7)), (0.4, "impact_metal", 3.0, 0.62, (0.5, 1.5, -1.7)),
                               (0.55, "impact_metal", 4.0, 0.58, (2.5, 1.5, 1.7)), (0.8, "glass_break", 5.0, 0.85, (5.5, 1.5, -1.6))], tail=0.8, vibrate_ms=70))
for _i, (_x, _z, _kind) in enumerate([(6.0, -0.25, "infected"), (5.4, 0.3, "infected_worker"), (4.4, 0.0, "infected_pale")]):   # en el pasillo y lejos del muro: desde los asientos sacaban la mano por el respaldo
    k.infected("Ambush%d" % _i, (_x, 0.05, _z), yaw=math.pi / 2, kind=_kind, appear_flag=_BURST)
# Sargento Rojas (milicia), moribundo, sentado en su asiento (el este del par SeatsS0, de espaldas al respaldo, mirando al oeste).
# No entrega nada: el Mauser sigue en el portaequipaje. Se levanta junto con los de las ventanas (estallido 1) o 40 s después de hablar.
with k.untracked():
    k.dying("Rojas", (-4.95, 0.05, 1.15), -math.pi / 2, "person_rojas", "sit_seat", "rojas",
            ["(Un sargento de la milicia, sentado. Ya no mueve una mano.)",
             "Rojas: ¿Viene de Paine? ¿Llegó el cabro Fuentes?",
             "Isabella: «Llegó, sargento. Me pidió decirle que cumplió.»",
             "Rojas: Cumplió… Buen cabro ese.",
             "Rojas: Mi Mauser está arriba. Lléveselo.",
             "Rojas: ¿Salinas la anotó? Bórrese de esa lista. Bórre…"],
            ["Rojas cierra los ojos. Parece que duerme. No duerme.", "Isabella: «Descanse, sargento.»", "Leo: Toma el arma. Rápido."],
            rise_after_s=40, rise_flag=_BURST, known_flag="talked:fuentes",
            unknown_lines=["(Un sargento de la milicia, sentado. Ya no mueve una mano.)",
                           "Rojas: ¿Viene de Paine? ¿Llegó el cabro Fuentes?",
                           "Isabella: «Había un miliciano en la bodega, sargento.»",
                           "Rojas: Ese es. Entonces llegó. Buen cabro.",
                           "Rojas: Mi Mauser está arriba. Lléveselo.",
                           "Rojas: ¿Salinas la anotó? Bórrese de esa lista. Bórre…"],
            civil=True, scene="../../../Interactables/SceneBorrese", scene_rises=True)
k.live_cue("SceneBorrese", "borrese", by_hand=True)   # «Bórrese»: parte al HABLAR; las líneas de arriba son el respaldo
# O9: bolso junto al estallido (en el hueco de los asientos arrancados), con balas para lo que se gastó.
k.bag("BurstBag", (1.1, 0.0, 1.2), "supply_wagon_burst", ["ammo_9mm"], [15], "bolso", yaw=0.6)
# Cámaras: tres tramos del pasillo.
k.camera("West", (-4.7, 1.25, 0.0), (4.6, 2.5, 2.7), (-2.0, 2.2, 1.05), (-6.5, 0.5, -0.3), fov=64)
k.camera("Middle", (0.0, 1.25, 0.0), (4.8, 2.5, 2.7), (-2.6, 2.2, -1.05), (2.6, 0.5, 0.3), fov=64)
k.camera("East", (4.7, 1.25, 0.0), (4.6, 2.5, 2.7), (6.6, 2.2, 1.05), (1.8, 0.5, -0.3), fov=64)
k.spawn("from_derailed", (-6.2, 0.05, 0.0), (1, 0))
k.spawn("from_convoy", (6.2, 0.05, 0.0), (-1, 0))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoKey', (-3.3, 0, -0.3), ['Leo: El estuche del conductor, junto a su asiento.', 'Leo: Ahí está la llave del galpón de carga.'], hide_if=_BURST, hide_item='engineer_key')
k.leo_hint('LeoMauser', (-4.2, 0, 0.6), ['Leo: El sargento dejó su arma arriba, en el portaequipaje.', 'Leo: El sargento dejó su arma arriba. Pega fuerte.'], hide_if='found:mauser')
k.leo_hint('LeoExit', (6.0, 0, 0.0), ['Leo: Ya la tienes. Salgamos por el otro lado.', 'Leo: Ya la tienes. Salgamos por el otro extremo.'], show_item='engineer_key', hide_if='unlocked:shed_gate')
k.save(REPO + "/levels/tracks/wagon_interior.tscn")
print("wagon interior ok")
