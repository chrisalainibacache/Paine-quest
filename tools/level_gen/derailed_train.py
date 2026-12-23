import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tracks_common import *
from tunnels import carve
T = "res://levels/tracks/%s.tscn"
# El tren descarrilado, a ESCALA REAL (locomotora ~20 m, coche de pasajeros 24 m, vagón de carga 16,5 m).
# La sala mide 26 m: la locomotora volcada al norte, el coche de pasajeros fuera de la vía al sur (se sube por su
# costado) y, al este, un vagón de carga empujado hasta la boca del túnel que cierra el paso. Entre la locomotora y el
# coche queda el pasillo por la vía. Las cajas de aquí son SOLO choque y oclusión: el aspecto real (modelos CC0) se
# pone al renderizar el fondo (tools/prerender/derailed_train_scene.py).
k = Kit("DerailedTrain", "Tren descarrilado", ambience="fire_wreck")
night(k, 0.055)
X0, X1, Z0, Z1 = -13.0, 13.0, -5.2, 6.0
TZ = 1.0                                           # eje de la vía
track_bed(k, X0, X1, Z0, Z1, track_z=TZ, track_len=7.0, track_x=-9.5)
# La vía corre de túnel a túnel: tramo recto al oeste, un tramo torcido donde descarriló el tren y el resto hasta el vagón del este.
# Rieles arrancados: barras sueltas (sin balasto ni durmientes), tiradas contra el costado del coche, fuera del paso. Con choque.
for name, pos, yaw, ln in (("LooseRailA", (4.4, 0.075, 2.3), 0.04, 2.4), ("LooseRailB", (-3.35, 0.075, 2.3), -0.05, 1.0),
                           ("BentRailA", (7.0, 0.075, 2.3), 0.0, 1.6), ("BentRailB", (8.33, 0.075, 2.16), 0.25, 1.1)):
    k.block(name, "Props", pos, (ln, 0.15, 0.085), "metal", solid=True, rot=(0, yaw, 0))
for name, pos, yaw, ln in (("TrackBent", (-3.8, 0.0, 1.0), 0.03, 6.0), ("TrackEast", (3.9, 0.0, 1.0), -0.02, 9.6)):
    k.s.node(name, "Node3D", "Ground", position=v3(pos), rotation=v3((0, yaw, 0)),
             script=k.s.res("res://levels/kit/rail_track.gd", "Script"), length=fmt(ln),
             sleeper_material=k.s.res(M("wood"), "Material"), rail_material=k.s.res(M("metal"), "Material"))
walls(k, X0, X1, Z0, Z1, north="old_bricks_wall", south="concrete_wall", skip=("W", "E"))
carve(k.block, k.prop, -1, X0, TZ, 0.0, -0.3, 5.5, Z0, Z1, "concrete_wall", prefix="WestTunnel")   # de ahí vino el tren: la vía sale por un túnel
mouth_debris(k, X0, TZ, +1, "WestMouth")   # L4: algo visible explica el bloqueo
k.s.node("WestMouthBlock", "StaticBody3D", ".", position=v3((X0 + 0.25, 1.5, TZ)))
k.s.node("Shape", "CollisionShape3D", "WestMouthBlock", shape=k.s.subres("BoxShape3D", {"size": v3((0.3, 3.0, 4.2))}))
carve(k.block, k.prop, +1, X1, TZ, 0.0, -0.3, 5.5, Z0, Z1, "concrete_wall", prefix="EastTunnel")   # túnel este, tapado por el vagón
# Locomotora volcada de costado (norte): 19,9 x 4,7 de alto (de costado) x 3,4. Solo choque/oclusión.
k.block("Locomotive", "Props", (-1.0, 1.7, -2.75), (19.9, 3.4, 4.7), "train_red")
k.s.nodes[-1][1]["visible"] = "false"
# Coche de pasajeros fuera de la vía (sur): 24 x 3 x 4,2.
k.block("Wagon", "Props", (0.5, 2.1, 3.95), (24.0, 4.2, 3.0), "train_blue")
k.s.nodes[-1][1]["visible"] = "false"
# Vagón de carga empujado contra la boca del túnel este: cierra el paso.
k.block("JackknifeWagon", "Props", (15.6, 2.1, 0.4), (16.0, 4.2, 3.3), "rust", rot=(0, 0.18, 0))
k.s.nodes[-1][1]["visible"] = "false"
# Las cajas de arriba quedan invisibles (solo choque): lo que se ve son los trenes del kit (levels/kit/props, train_props.py),
# así la sala no se ve de cajas ni en vivo ni en un fondo renderizado sin los modelos CC0. Grupo aparte de «Props» para que
# Room no les agregue choque extra. La locomotora (12 m) va volcada con el techo contra el muro norte y detrás un coche
# siniestrado también volcado; el coche de pasajeros (14 m + 7,5 m) queda ladeado al sur; el vagón del túnel es otro coche roto.
k.group("Trains")
k.prop("LocoTipped", "Trains", "locomotive", (-4.9, 1.5, -0.45), rot=(math.pi / 2, math.pi, 0))
k.prop("WreckTipped", "Trains", "train_wagon_half_wrecked", (5.0, 1.45, -0.45), rot=(-math.pi / 2, 0, 0))
k.prop("CoachWest", "Trains", "train_wagon_wrecked", (-4.0, 0.0, 3.95), rot=(-0.07, math.pi, 0))
k.prop("CoachEast", "Trains", "train_wagon_half", (6.75, 0.0, 3.95), rot=(0.07, 0, 0))
k.prop("FreightJammed", "Trains", "train_wagon_wrecked", (15.0, 0.0, 0.4), rot=(0, 0.18, 0))
# El fuego de la locomotora (petróleo derramado) arde siempre; vive en Interactables (se dibuja en vivo, animado).
fire = k.live_group("Fires")
k.prop("FireCab", fire, "fire", (6.3, 0, -0.1))
k.prop("FireMid", fire, "fire", (-3.6, 0, -0.3))
for i, (x, z, r) in enumerate([(-8.5, 0.2, 0.3), (-5.2, 2.2, 1.7), (2.0, 2.0, -0.6), (-10.5, -1.5, 0.9)]):
    luggage(k, "Luggage%d" % i, (x, 0, z), r)
k.decal("Pool", "blood_pool", (2.5, 0.03, 1.2), 1.5, "up")
k.decal("Drag", "blood_drag", (-2.2, 0.03, 1.3), (2.6, 0.9), "up", rot=-0.2)
k.decal("Oil", "oil_stain", (4.8, 0.025, 0.1), 1.8, "up", rot=0.8)
# Puerta de servicio en el muro oeste: por ahí se llega desde la trinchera de «Vía norte» (la misma que se ve allá en el muro sur).
SDZ = 4.3   # puerta fuera del eje de la vía
k.door_frame("ServiceWest", X0, SDZ, "z", width=1.2, wall_side=1, panel="metal")
k.light("ServiceWestLamp", "Lights", (X0 + 0.5, 2.6, SDZ), (1.0, 0.45, 0.2), 0.8, 3.5)
# Rincón muerto al noroeste, detrás de la locomotora: pared invisible (nada que hacer ahí y ninguna cámara lo ve).
k.s.node("NorthWestBlock", "StaticBody3D", ".", position=v3((-12.0, 1.5, -3.0)))
k.s.node("Shape", "CollisionShape3D", "NorthWestBlock", shape=k.s.subres("BoxShape3D", {"size": v3((2.2, 3.0, 4.8))}))
# Interactuables.
k.door("ToTrackNorth", (-12.5, 0, SDZ), T % "track_north", "from_derailed", prompt="VOLVER", reach=1.4)
k.block("BoardingStep", "Props", (5.4, 0.2, 2.0), (1.0, 0.4, 0.6), "metal")
# La puerta del coche está trabada: se abre haciendo palanca con el fierro. Al tomarlo parte el primer encuentro con Skull (stalker_train.gd).
k.door("ToWagon", (-9.6, 0, 1.9), T % "wagon_interior", "from_derailed", prompt="ENTRAR", reach=1.3, marker="SUBIR AL VAGÓN",
       lock_id="wagon_west", requires_flag=True, locked_text="La puerta está trabada por el choque.\\nCon un fierro la abro a palanca.")
# La puerta del coche como pieza viva (el fondo es una imagen): el paño quemado la tapaba y no se entendía que era una puerta. Va con la
# misma inclinación del coche: hoja roja, marco crema, ventanilla con luz de adentro y manilla.
k.group("Interactables")
k.s.node("WagonDoor", "Node3D", "Interactables", position=v3((-4.0, 0.0, 3.95)), rotation=v3((-0.07, math.pi, 0)))
for name, pos, size, mat in (("Leaf", (6.25, 1.95, 1.53), (0.8, 1.9, 0.04), "train_red"), ("JambL", (5.81, 1.98, 1.54), (0.09, 2.04, 0.07), "train_cream"),
                             ("JambR", (6.69, 1.98, 1.54), (0.09, 2.04, 0.07), "train_cream"), ("Lintel", (6.25, 2.96, 1.54), (0.97, 0.09, 0.07), "train_cream"),
                             ("Pane", (6.25, 2.42, 1.555), (0.46, 0.56, 0.02), "window_glow"), ("Kick", (6.25, 1.2, 1.555), (0.66, 0.26, 0.015), "metal"),
                             ("Plate", (5.95, 1.82, 1.56), (0.07, 0.22, 0.02), "metal"), ("Handle", (6.02, 1.85, 1.6), (0.2, 0.03, 0.03), "metal")):
    k.mesh(name, "Interactables/WagonDoor", size, k.s.res(M(mat), "Material"), pos)
with k.untracked():
    k.interact("Bar", "stalker_train", (-3.4, 0.0, 1.95), lock_id='"wagon_west"', isabella_mark=v3((-3.4, 0.05, 1.35)), skull_mark=v3((4.8, 0.05, 1.0)),
               roof=v3((5.6, 3.5, -0.9)), skull_camera='"Cam6"', body=k.s.res("res://assets/characters/maquinista/maquinista.glb", "PackedScene"),
               lines='PackedStringArray("Leo: ¡Al vagón! ¡Al vagón, corre!")', visit_first='"visited:sala_locomotora"',
               visit_lines='PackedStringArray("Leo: Espera. La caseta de al lado tiene luz.", "Leo: Mírala primero. Después no sé si se pueda.")')
k.examine("Cab", (6.6, 0, 0.3), ["La cabina, aplastada contra el suelo. D-16008.", "El asiento del maquinista, vacío. Sangre en el freno.", "Alguien tiró ese freno con todas sus fuerzas."], reach=1.4)
k.examine("Jackknife", (6.9, 0, 1.3), ["Un vagón de carga quedó clavado en el túnel. No se pasa.", "Tendré que cruzar por dentro del coche. La puerta está al oeste."], reach=1.3)
k.pickup("RifleAmmo", (-6.4, 0.0, -0.3), "ammo_9mm", 10, rot=(0, 0.6, 0))
# Ala A: la locomotora (cabina de inspección). Ala B/C: se llega por el coche de pasajeros y el costado del convoy.
k.door("ToLocomotive", (-3.2, 0, -0.3), T % "sala_locomotora", "from_hub", prompt="ENTRAR", reach=1.3, marker="COMBUSTIBLE")
# Retorno desde la pasarela del convoy: solo se abre desde el otro lado (atajo).
k.door("ToWalkway", (-8.4, 0, -0.3), T % "pasarela_convoy", "from_hub", prompt="SUBIR", reach=1.3,
       lock_id="tracks_shortcut_walkway", one_way=True, one_way_origin=False, metal_door=True)
# El mapa de la zona está en el equipaje del coche, al inicio del recorrido (REGISTRAR), no en el piso.
# La maleta se ve en vivo (Interactables) aunque el fondo esté prerenderizado.
k.prop("LostLuggageCase", "Interactables", "suitcase", (-2.0, 0.0, 2.15), rot=(0, 2.7, 0))
k.container("LostLuggage", (-2.0, 0, 2.15), "cap2_hub_locker", item_ids=("map_tracks",), counts=(1,), reach=1.4, prompt="ABRIR MALETA")
# Infectados.
k.infected("Heavy", (-0.5, 0.05, 1.5), yaw=-math.pi / 2, state="feeding", heavy=True)
k.infected("Lying", (-4.6, 0.05, 0.4), yaw=1.0, state="lying", kind="infected_pale")
k.infected("Body", (2.2, 0.05, 1.9), yaw=2.0, state="corpse", kind="infected_worker")
# Escena de Hernán junto a la puerta del coche: su cadáver (mismo overol que cuando huyó) con una foto en la mano, el celular con la pantalla
# trizada entre los dos y, a 2 m, su esposa de abrigo rojo, infectada, fingiéndose muerta: se levanta cuando Isabella se acerca a leer el celular.
with k.untracked():
    k.infected("Hernan", (-10.9, 0.05, 3.5), yaw=0.6, state="corpse", kind="infected_laborer", cloth={"Orange": (0.28, 0.36, 0.25)})
    k.examine("HernanLook", (-10.5, 0, 3.0), ["El hombre de la oficina de Raúl. Mordido en el cuello.",
                                              "En la mano, la foto: él y una mujer de abrigo rojo.",
                                              "Leo: La encontró, Isabella."], reach=1.3, known_flag="met:hernan",
              unknown_lines=["Un hombre de overol. Mordido en el cuello.", "En la mano, una foto: él y una mujer de abrigo rojo.",
                             "Leo: La andaba buscando, Isabella."])
    k.mesh("Phone", "Interactables", (0.07, 0.012, 0.14), k.emissive((0.55, 0.75, 1.0), 1.4), (-10.0, 0.02, 3.2), rot=(0, 0.4, 0))
    k.examine("PhoneLook", (-10.0, 0, 3.2), ["Un celular con la pantalla trizada. 37 llamadas perdidas: HERNÁN."], reach=1.4)   # 1,0 no alcanzaba desde el piso caminable (auditoría)
    k.infected("Esposa", (-8.1, 0.05, 3.9), yaw=-1.2, state="lying", kind="infected_woman", cloth={"Blouse": (0.75, 0.06, 0.06)})
# Cámaras (tres franjas; el plan definitivo lo calcula tools/plan_cameras.gd).
k.camera("West", (-8.6, 1.5, 0.4), (8.8, 3.0, 11.2), (-12.0, 4.8, 3.6), (-6.0, 0.4, 0.8), fov=58)
k.camera("Mid", (0.0, 1.5, 0.4), (8.8, 3.0, 11.2), (-4.0, 4.8, 3.6), (3.0, 0.4, 0.8), fov=58)
k.camera("East", (8.6, 1.5, 0.4), (8.8, 3.0, 11.2), (3.5, 4.8, 3.6), (9.5, 0.4, 0.6), fov=58)
k.spawn("from_track_north", (-12.2, 0.05, 3.3), (0, -1))
k.spawn("from_wagon", (-9.6, 0.05, 1.4), (0, -1))
k.spawn("from_locomotive", (-3.2, 0.05, 0.3), (0, 1))
k.spawn("from_walkway", (-7.6, 0.05, 0.6), (1, 0))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoWagon', (-8.4, 0, 1.3), ['Leo: Por fuera no se pasa: el vagón de carga cerró el túnel del este.', 'Leo: Se cruza por dentro del coche. La puerta está aquí.'], show_if="unlocked:wagon_west")
k.leo_hint('LeoBar', (-4.2, 0, 1.5), ['Leo: Por fuera no se pasa. Hay que cruzar por dentro del coche.', 'Leo: La puerta del coche está trabada. Ese fierro del suelo sirve.'], hide_if="unlocked:wagon_west")
# La locomotora está volcada: en su costado (el vientre) no cabe una puerta de casa. Se entra por una escotilla de mantención
# y se sube por una escalera fija al convoy (antes eran marcos de puerta sueltos delante del casco).
HZ = -0.46
k.block("HatchPlate", "Interactables", (-3.2, 1.1, HZ), (1.0, 1.0, 0.06), "rust", solid=False)
for i, (dx, dy, sx, sy) in enumerate(((-0.55, 0.0, 0.1, 1.2), (0.55, 0.0, 0.1, 1.2), (0.0, 0.6, 1.2, 0.1), (0.0, -0.6, 1.2, 0.1))):
    k.block("HatchRim%d" % i, "Interactables", (-3.2 + dx, 1.1 + dy, HZ - 0.02), (sx, sy, 0.08), "metal", solid=False)
k.block("HatchWheel", "Interactables", (-3.2, 1.1, HZ - 0.07), (0.28, 0.28, 0.05), "metal", solid=False)
k.prop("WalkwayLadder", "Interactables", "ladder", (-8.4, 0.0, -0.22))
k.save(REPO + "/levels/tracks/derailed_train.tscn")
print("derailed ok")
