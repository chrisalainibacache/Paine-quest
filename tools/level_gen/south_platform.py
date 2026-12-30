import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
k = Kit("SouthPlatform", "Andén sur", ambience="station_night")
k.env((0.05, 0.055, 0.07), (0.36, 0.38, 0.46), 0.55, (0.06, 0.065, 0.08), 0.045)
k.s.node("Moon", "DirectionalLight3D", ".", rotation=v3((-0.9, -0.6, 0)), light_color=col((0.55, 0.62, 0.8)), light_energy="0.25")
# Piso del andén, vía y muros altos (cerrado por los 4 lados).
k.block("PlatformSlab", "Ground", (0, -0.5, 1.7), (12.4, 1, 6.4), "paving_floor")
k.block("SafetyLine", "Ground", (0, 0.015, -1.25), (12.0, 0.03, 0.3), "safety_yellow", solid=False)
k.block("TrackBed", "Ground", (0, -1.1, -3.4), (12.4, 0.2, 3.8), "gravel")
k.s.node("Track", "Node3D", "Ground", position=v3((0, -1.0, -3.3)), script=k.s.res("res://levels/kit/rail_track.gd", "Script"),
         length="12.0", sleeper_material=k.s.res(M("wood"), "Material"), rail_material=k.s.res(M("metal"), "Material"))
k.block("BackWall", "Walls", (0, 2.0, 5.05), (12.6, 4.0, 0.3), "old_bricks_wall")
k.block("RetainingWall", "Walls", (0, 1.25, -5.45), (12.6, 4.5, 0.3), "old_bricks_wall")
# Ala de servicios que forma la L y separa el túnel de la zona de carga.
# Túneles de la vía: al este sigue hacia el norte, con un resplandor rojo al fondo.
from tunnels import carve
carve(k.block, k.prop, -1, -6.0, -3.3, -1.0, -1.0, 3.6, -5.4, 5.4, "bricks_wall", prefix="WestTunnel")
carve(k.block, k.prop, +1, 6.0, -3.3, -1.0, -1.0, 3.6, -5.4, 5.4, "concrete_wall", red=True, prefix="EastTunnel")
k.light("FireGlow", "Lights", (5.4, 0.2, -3.4), (1.0, 0.3, 0.12), 1.6, 5.5)
# Reja del borde: Isabella no puede caer a la vía.
for i in range(7):
    k.block("Post%d" % i, "EdgeFence", (-5.4 + i * 1.6, 0.55, -1.12), (0.07, 1.1, 0.07), "metal", solid=False)
k.block("RailTop", "EdgeFence", (-0.6, 1.07, -1.12), (10.0, 0.06, 0.05), "metal", solid=False)
k.s.node("EdgeBlocker", "StaticBody3D", ".", position=v3((0, 1.0, -1.15)))
k.s.node("Shape", "CollisionShape3D", "EdgeBlocker", shape=k.s.subres("BoxShape3D", {"size": v3((12.0, 2.0, 0.2))}))
# Rampa de bajada a la vía (extremo este, sin reja).
k.block("Ramp", "Ground", (5.0, -0.5, -1.6), (1.6, 0.1, 1.4), "concrete_floor", solid=False, rot=(0.6, 0, 0))
# Techo y pilares.
k.block("Roof", "Canopy", (0, 3.6, 2.2), (12.4, 0.12, 5.6), "rust")
k.block("RoofBoards", "Canopy", (0, 3.535, 2.2), (12.3, 0.02, 5.5), "planks", solid=False)
for i in range(10):
    k.block("Rafter%d" % i, "Canopy", (-5.4 + i * 1.2, 3.46, 2.2), (0.08, 0.12, 5.5), "wood", solid=False)
k.block("Fascia", "Canopy", (0, 3.5, -0.58), (12.4, 0.26, 0.05), "wood", solid=False)
for i, x in enumerate((-4.0, 0.0, 4.0)):
    k.prop("Pillar%d" % i, "Canopy", "iron_column", (x, 0, 0.15))
# Portón de vuelta al andén norte (muro oeste).
k.block("GateFrame", "Walls", (-6.0, 1.4, 2.0), (0.1, 2.8, 2.6), "rust", solid=False)
for j in range(7):
    k.block("GateBar%d" % j, "Walls", (-5.95, 1.4, 0.85 + j * 0.38), (0.04, 2.6, 0.04), "metal", solid=False)
# Utilería.
for i, x in enumerate((-3.0, 1.0)):   # entre puertas, no sobre los dinteles
    k.prop("Lantern%d" % i, "Props", "wall_lantern", (x, 2.4, 4.89), rot=(0, math.pi, 0))
# Letrero entre dos columnas (antes una columna lo atravesaba por la mitad) y colgado del alero con dos varillas.
k.prop("Sign", "Props", "station_sign", (2.0, 2.95, 0.15))
for i, dx in enumerate((-0.9, 0.9)):
    k.block("SignRod%d" % i, "Props", (2.0 + dx, 3.37, 0.15), (0.03, 0.36, 0.03), "metal", solid=False)
k.prop("LuggageCart", "Props", "luggage_cart", (1.6, 0, 3.6))
k.prop("CartLuggage", "Props", "luggage", (1.2, 0.49, 3.68))
for i, (x, z, sz, seed) in enumerate([(3.6, 0.6, 1.7, 2.2), (-3.4, 2.6, 1.0, 5.8), (4.6, -0.6, 1.3, 0.9)]):
    k.prop("Stain%d" % i, "Props", "stain", (x, 0.012, z), rot=(0, seed, 0), scale=v3((sz, 1, sz)))
k.prop("LampWest", "Lights", "sodium_lamp", (-3.0, 3.34, 2.2))
k.prop("LampEast", "Lights", "sodium_lamp", (3.0, 3.34, 2.2))
# Interactuables.
k.door_frame("FrameGate", -5.9, 2.0, "z", width=1.2, wall_side=1, panel="metal")
k.door("GateToNorth", (-5.5, 0, 2.0), "res://levels/station/platform.tscn", "from_south_platform",
       lock_id="station_shortcut_1", prompt="VOLVER", metal_door=True, one_way=True, one_way_origin=True)
k.door_frame("FrameBodega", -4.4, 4.9, "x", width=1.1, wall_side=-1, panel="metal")
k.door("door_sur_bodega", (-4.4, 0, 4.5), "res://levels/station/storeroom.tscn", "from_south_platform",
       lock_id="station_bodega_sur", prompt="VOLVER", metal_door=True, one_way=True, one_way_origin=False,
       one_way_locked_text="La puerta de la bodega. El pestillo está por dentro.")
k.door_frame("FrameMaquinas", -1.6, 4.9, "x", width=1.1, wall_side=-1, panel="planks")
k.door("door_sur_maquinas", (-1.6, 0, 4.5), "res://levels/station/sala_maquinas.tscn", "from_south_platform", prompt="VOLVER")
k.door_frame("FrameCabina", 3.3, 4.9, "x", width=1.1, wall_side=-1, panel="planks")
k.door("door_sur_cabina", (3.3, 0, 4.5), "res://levels/station/cabina_senales.tscn", "from_south_platform", prompt="VOLVER")
# Las balas van sobre el carro de equipaje (visible desde las tres cámaras), no en el piso.
k.pickup("Ammo", (2.3, 0.49, 3.3), "ammo_9mm", 10, rot=(0, 2.6, 0))
k.interact("Typewriter", "typewriter", (5.0, 0.8, 4.55), reach="1.4", with_table="true", rotation=v3((0, math.pi, 0)))
# La salida es la reja de la rampa: un candado; la llave está en la bodega (el único cerrojo con llave del capítulo).
# «Las manos»: el teniente Salinas la encuentra después del segundo mensaje de Paz. Si llega a la reja sin haberlo visto, la escena parte ahí mismo.
k.live_cue("SceneManos", "manos", requires=("beat:paz_2",), delay=1.0, reveals=("Enemies/ShotLaborer",))   # el que bota Salinas queda tendido
k.infected("ShotLaborer", (-3.4, 0.05, 2.08), yaw=math.radians(117), state="corpse", kind="infected_laborer")
k.interact("TrackExit", "chapter_exit", (5.0, 0, -0.75), reach="1.4", chapter="1", scene='NodePath("../SceneManos")',
           key_item=k.s.res(ITEM("gate_key"), "Resource"), lock_id='"gate_south"',
           locked_text='"La reja de la rampa. Cadena nueva, candado nuevo.\\nRaúl la cerró hoy. Para que no subieran."',
           question='"Al fondo del túnel, un resplandor rojo sobre la vía.\\n¿Bajar a la vía? No hay vuelta a la estación."')
# Reja del candado en la boca de la rampa (tools/level_gen/ramp_gate.py): se dibuja en vivo y se abre sola con unlocked:gate_south.
k.prop("RampGate", "Interactables", "ramp_gate", (5.195, 0, -1.06))
# Pluma del paso: quedó arriba (girada como la dejaba flag_lift); solo el candado cierra la rampa.
k.s.node("RampBarrier", "Node3D", "Interactables", position=v3((5.85, 0.95, -0.45)), rotation=v3((0, 0, -1.25)))
k.block("RampBarrierPost", "Interactables", (5.85, 0.5, -0.45), (0.2, 1.0, 0.2), "olive", solid=False)   # el poste no gira con la pluma
for _i in range(4):
    k.block("RampBarrierArm%d" % _i, "Interactables/RampBarrier", (-0.25 - _i * 0.4, 0, 0), (0.4, 0.1, 0.1), "paint_red" if _i % 2 == 0 else "safety_yellow", solid=False)
k.reserve((5.85, 0, -0.45))   # aquí estaba el elevador de la pluma
k.examine("RampBarrierLook", (5.85, 0, 0.15), ["La pluma del paso quedó arriba. Lo que cierra es la reja.", "Abajo, en la vía, siluetas quietas. Todas miran la estación.", "Isabella: «Los otros saltaron. Si me tuerzo un pie, no corro.»", "Isabella: «¿Me esperan a mí… o esperan el tren?»"], reach=1.0)
k.examine("Cart", (1.6, 0, 2.9), ["Un carro de equipaje a medio cargar.", "Las maletas siguen ahí. Nadie volvió por ellas."], reach=1.0)
# Infectados.
# Sala segura: sin infectados vivos (Scene.save los borraba). Solo el cuerpo de decorado.
k.infected("Body", (4.3, 0.05, 1.7), yaw=1.9, state="corpse", kind="infected_worker")
# Calcomanías.
k.decal("MuralTracks", "mural_station_b", (0, 1.4, -5.29), (12.2, 3.05), "+z")
k.decal("GraffitiRuta", "graffiti_ruta5", (-3.8, 2.0, 4.89), (3.2, 1.6), "-z", wear=0.35)
k.decal("GraffitiSur", "graffiti_sur", (5.99, 2.1, 2.2), (2.8, 1.4), "-x", wear=0.5)
k.decal("BloodBack", "blood_splatter_b", (2.5, 1.25, 4.89), 1.2, "-z")
k.decal("PoolBody", "blood_pool", (4.1, 0.017, 1.5), 1.6, "up", rot=0.5)
k.decal("DragRamp", "blood_drag", (4.4, 0.018, 0.25), (2.0, 0.9), "up", rot=-1.2)
k.decal("Footprints", "blood_footprints", (-3.0, 0.018, 2.0), (2.0, 1.0), "up", rot=0.1)
k.decal("Oil", "oil_stain", (1.0, 0.014, -0.4), 1.2, "up", rot=1.3)
# Cámaras.
k.camera("West", (-3.0, 1.5, 1.6), (6.0, 3.0, 6.0), (2.6, 3.2, 4.3), (-4.2, 0.3, 0.9), fov=58)
k.camera("East", (3.0, 1.5, 1.6), (6.0, 3.0, 6.0), (-2.6, 3.2, 4.3), (4.4, 0.0, -0.6), fov=58)
k.spawn("from_north_platform", (-5.0, 0.05, 2.0), (1, 0))
k.spawn("from_storeroom", (-4.4, 0.05, 3.7), (0, -1))
k.spawn("from_machine_room", (-1.6, 0.05, 3.7), (0, -1))
k.spawn("from_signal_cabin", (3.3, 0.05, 3.7), (0, -1))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoExitRamp', (4.3, 0, -0.6), ['Leo: La reja de la rampa tiene un candado nuevo.', 'Leo: Esa cadena es nueva. La llave también tiene que estar cerca.', 'Leo: La llave del candado está en el cajón de la mesa de la bodega.'], hide_if='unlocked:gate_south', hide_item='gate_key')
k.leo_hint('LeoGateReady', (4.3, 0, -0.6), ['Leo: Ya tienes la llave. Es esa reja.', 'Leo: Ya tienes la llave. Es esa reja.', 'Leo: Usa la llave en la reja de la rampa.'], show_item='gate_key', hide_if='unlocked:gate_south')
k.leo_hint('LeoTracks', (4.3, 0, -0.75), ['Leo: La vía va hacia el norte. Hacia Santiago. Hacia Paz.', 'Leo: No va a venir ningún tren. Vamos nosotras.', 'Leo: Ve al túnel del resplandor rojo y toca SEGUIR.'], show_if='unlocked:gate_south')
# Nada de relleno automático: el extintor a la salida de la bodega y el afiche entre dos puertas, a tamaño real y pegados al muro.
detail.dress(k, -6.0, 6.0, -5.3, 4.9, 3.8, theme="corridor", seed=508, windows=False, furniture=False, extinguisher=False, dado=False)
detail.against(k, "Extinguisher", "Props", "extinguisher", "-z", -5.45, plane=4.9)
detail.against(k, "TravelPoster", "Props", "travel_poster", "-z", 0.0, y=1.6, plane=4.9)
# Luz del borde de la vía: solo para la foto del fondo (render_backgrounds.gd la enciende), no gasta luces en el teléfono.
for i, x in enumerate((-4.5, 4.5)):
    k.light("TrackSpill%d" % i, "RenderLights", (x, 3.0, -4.3), (1.0, 0.72, 0.42), 1.4, 7.0)
k.story_beat('StoryPaz2', ["Otro mensaje. Paz, 00:31. Llega a pedazos.", "Paz: «Nos sacan de Alameda en buses. No dicen adónde.»", "Paz: «NO vengas a Alameda. Prométemelo.»", "Paz: «te quiero hermanita»", "Le escribo: «Ya voy caminando, tonta.» No sale.", "Isabella: «No sé adónde te llevan. Igual voy.»"], requires_flag='beat:paz_1', requires_item='gate_key', once_flag='beat:paz_2', phone=True)
k.save(REPO + "/levels/station/south_platform.tscn")
print("south platform ok")
