import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
T = "res://levels/tracks/%s.tscn"
# Interior del vagón: pasillo angosto entre asientos, ventanas rotas, luces
# que parpadean. Aquí quedó la planilla del conductor y la llave del maquinista.
k = Kit("WagonInterior", "Interior del vagón", ambience="train_interior")
k.env((0.02, 0.022, 0.03), (0.34, 0.36, 0.43), 0.75, (0.05, 0.05, 0.065), 0.045)
X0, X1, Z0, Z1, H = -7.0, 7.0, -1.65, 1.65, 2.5
k.shell(X0, X1, Z0, Z1, H, floor="planks", wall="train_cream", ceiling="train_cream", wainscot="train_blue")
glass = k.emissive((0.08, 0.1, 0.16), 0.5)
for side, z in (("N", Z0 + 0.01), ("S", Z1 - 0.01)):
    for i in range(6):
        x = -5.5 + i * 2.2
        k.mesh("Win%s%d" % (side, i), "Windows", (1.3, 0.75, 0.02), glass, (x, 1.55, z))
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
k.door_frame("ToTrain", -7.0, 0.0, "z", width=0.9, wall_side=1, panel="rust")
k.door_frame("ToConvoy", 7.0, 0.0, "z", width=0.9, wall_side=-1, panel="rust")
lamp = k.emissive((1.0, 0.92, 0.75), 1.0)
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
# Asedio de Skull a la puerta del oeste (stalker_siege.gd): se traba con el fierro del tren y, cuando se calla, se destraba desde adentro.
with k.untracked():
    k.interact("Siege", "stalker_siege", (-6.6, 0, 0.0), reach="1.3", door_path='NodePath("../ToDerailed")', spawn='"from_derailed"',
               key_flag='"puzzle:cap2_tool_case:container_searched"', talk_flag='"talked:rojas"',
               body=k.s.res("res://assets/characters/maquinista/maquinista.glb", "PackedScene"),
               quiet_lines='PackedStringArray("Leo: Se calló. Eso es peor.")')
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
for _i, (_x, _z, _kind) in enumerate([(6.4, -0.7, "infected"), (6.4, 0.7, "infected_worker"), (4.6, 0.0, "infected_pale")]):
    k.infected("Ambush%d" % _i, (_x, 0.05, _z), yaw=math.pi / 2, kind=_kind, appear_flag=_BURST)
# Sargento Rojas (milicia), moribundo, sentado en su asiento (el este del par SeatsS0, de espaldas al respaldo, mirando al oeste).
# No entrega nada: el Mauser sigue en el portaequipaje. Se levanta junto con los de las ventanas (estallido 1) o 40 s después de hablar.
with k.untracked():
    k.dying("Rojas", (-4.95, 0.05, 1.15), -math.pi / 2, "corpse_carabinero", "sit_seat", "rojas",
            ["(Un sargento de la milicia, sentado. Ya no mueve una mano.)",
             "Rojas: ¿Viene de Paine? ¿Llegó el cabro Fuentes?",
             "Isabella: «Llegó, sargento. Me pidió decirle que cumplió.»",
             "Rojas: Cumplió… Buen cabro ese.",
             "Rojas: Mi Mauser está arriba. Lléveselo.",
             "Rojas: Lo alto anda por el patio. No le dispare. Corra."],
            ["Rojas cierra los ojos. Parece que duerme. No duerme.", "Isabella: «Descanse, sargento.»", "Leo: Toma el arma. Rápido."],
            rise_after_s=40, rise_flag=_BURST, known_flag="talked:fuentes",
            unknown_lines=["(Un sargento de la milicia, sentado. Ya no mueve una mano.)",
                           "Rojas: ¿Viene de Paine? ¿Llegó el cabro Fuentes?",
                           "Isabella: «Había un miliciano en la bodega, sargento.»",
                           "Rojas: Ese es. Entonces llegó. Buen cabro.",
                           "Rojas: Mi Mauser está arriba. Lléveselo.",
                           "Rojas: Lo alto anda por el patio. No le dispare. Corra."])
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
