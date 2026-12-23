import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tracks_common import *
T = "res://levels/tracks/%s.tscn"
# Costado del convoy, a ESCALA REAL: un coche de pasajeros (24 m) entra por el túnel oeste y un vagón de carga
# (16,5 m) sale por el túnel este, enganchados en la vía del norte. Isabella camina por el costado sur y sube al
# coche por un estribo. Las cajas son solo choque/oclusión; el aspecto real se pone al renderizar el fondo
# (tools/prerender/convoy_side_scene.py). Al este, la reja del paso bajo nivel (solo abre desde abajo).
k = Kit("ConvoySide", "Costado del convoy", ambience="tracks_night")
night(k)
X0, X1, Z0, Z1 = -13.0, 13.0, -4.0, 3.5
TZ = -2.0                                          # eje de la vía del convoy
track_bed(k, X0, X1, Z0, Z1, track_z=TZ, track_len=26.0)
walls(k, X0, X1, Z0, Z1, north="old_bricks_wall", south="concrete_wall", skip=("W", "E"))
from tunnels import carve
carve(k.block, k.prop, -1, X0, TZ, 0.0, -0.3, 5.5, Z0, Z1, "concrete_wall", prefix="WestTunnel")   # el coche entra por aquí
carve(k.block, k.prop, +1, X1, TZ, 0.0, -0.3, 5.5, Z0, Z1, "concrete_wall", prefix="EastTunnel")   # y el vagón de carga sale por aquí
fence_top(k, X0, X1, 3.42, 0.0)
# Coche de pasajeros (24 x 4,2 x 3,0) y vagón de carga (16,5 x 4,2 x 3,3): solo choque y oclusión.
k.block("Coach", "Props", (-4.0, 2.2, TZ), (24.0, 4.2, 3.2), "train_blue")
k.block("Freight", "Props", (16.7, 2.2, TZ), (16.5, 4.2, 3.2), "rust")
k.block("Coupler", "Props", (8.2, 0.8, TZ), (0.6, 0.35, 0.4), "rust")
k.block("BoardingStep", "Props", (-6.0, 0.2, -0.15), (1.0, 0.4, 0.6), "metal")
k.prop("Fire", "Props", "fire", (3.8, 0, 1.0))
# Reja del paso bajo nivel (este, al sur de la vía) con letrero.
GX = X1 - 0.02
k.block("GateFrame", "Walls", (GX, 1.3, 1.6), (0.1, 2.6, 2.2), "rust", solid=False)
for j in range(6):
    k.block("GateBar%d" % j, "Walls", (GX - 0.05, 1.3, 0.65 + j * 0.38), (0.04, 2.5, 0.04), "metal", solid=False)
k.label("UnderpassSign", "Walls", (GX - 0.03, 2.85, 1.6), "PASO BAJO NIVEL", 40, (0.85, 0.82, 0.7), rot=(0, -math.pi / 2, 0))
for i, (x, z, r) in enumerate([(-9.5, 2.4, 0.3), (6.0, 2.7, 1.1), (-1.0, 1.0, 0.7)]):
    luggage(k, "Luggage%d" % i, (x, 0, z), r)
k.decal("GraffitiRuta", "graffiti_ruta5", (-8.0, 2.0, 3.49), (3.0, 1.5), "-z", wear=0.35)
k.decal("GraffitiKm", "graffiti_km42", (3.0, 1.9, 3.49), (2.6, 1.3), "-z", wear=0.45)
k.decal("BloodWall", "blood_splatter_c", (-2.0, 1.2, 3.49), 1.2, "-z")
k.decal("Pool", "blood_pool", (9.0, 0.03, 0.6), 1.5, "up")
k.decal("Drag", "blood_drag", (-3.0, 0.03, 1.0), (3.0, 1.0), "up", rot=0.2)
k.decal("Footprints", "blood_footprints", (1.0, 0.03, 0.9), (2.0, 1.0), "up", rot=3.0)
# Interactuables.
k.door("ToWagon", (-6.0, 0, 0.45), T % "wagon_interior", "from_convoy", prompt="ENTRAR", reach=1.3, marker="SUBIR AL COCHE")
# La reja del paso solo se abre desde abajo (y queda abierta); el candado con llave está en el galpón: así el camino pasa por
# galpón, pasarela y drenaje, y nadie cruza una reja que del otro lado sigue con candado.
k.door("ToUnderpass", (X1 - 0.6, 0, 1.6), T % "underpass", "from_convoy", lock_id="underpass_gate", one_way=True, one_way_origin=False,
       one_way_locked_text="La reja del paso bajo nivel. Se trancó al cerrarse.\\nSolo se abre desde abajo.", reach=1.4, metal_door=True)
k.door("ToShed", (3.0, 0, 3.1), T % "galpon_carga", "from_convoy", key="engineer_key", lock_id="shed_gate",
       locked_text="La puerta del galpón. Tiene un candado de EFE.", prompt="ENTRAR", reach=1.3, marker="GALPÓN DE CARGA")
_lock = k.flag_toggle("ShedPadlock", "unlocked:shed_gate", visible_when_set=False)   # el candado se ve y desaparece al abrirlo
k.block("ShedChain", _lock, (3.0, 1.12, 3.27), (0.62, 0.05, 0.04), "rust", solid=False)
k.block("ShedLock", _lock, (3.0, 1.0, 3.25), (0.14, 0.18, 0.07), "metal", solid=False)
k.pickup("Grenades", (0.5, 0.0, 3.0), "ammo_shells", 4, rot=(0, 0.3, 0))
k.pickup("Sushi", (11.2, 0.0, 2.9), "sushi", rot=(0, 2.0, 0))
# Un ferroviario anónimo en overol naranja (gente viva que huye; antes «la muchacha»: ella ahora tiene su escena en la casa de cambios, con otro modelo): a la mitad
# de la sala sale corriendo desde el este hacia Paine, en sentido contrario a Isabella, y se mete al coche por la puerta del estribo (suena la puerta).
# Avisa del rápido: 2 s después de salir pasa por el mismo camino un infectado rápido (appear_flag) que va por Isabella. Banderas y ruta sin cambios.
k.flag_zone("ZoneFerroviario", (0.0, 1.0, 1.4), (2.0, 2.0, 3.2), "zone:muchacha_convoy")
k.runner("Ferroviario", "prisoner", [(12.2, 0.05, 2.0), (9.0, 0.05, 2.0), (6.5, 0.05, 0.5), (-5.5, 0.05, 0.5), (-5.9, 0.05, 0.5)],
         ["¡Corra, señorita! ¡Ese no camina, ese corre!"],
         "zone:muchacha_convoy", "seen:muchacha_runs", after_lines=["Leo: Detrás viene uno rápido. Prepárate."],
         chaser_flag="chase:muchacha", entry_sfx="door_metal", exit_sfx="door", cloth={"Orange": (0.9, 0.38, 0.08)})
k.infected("Chaser", (12.2, 0.05, 1.8), yaw=-math.pi / 2, kind="infected_fast", appear_flag="chase:muchacha")
# Infectados.
k.infected("Runner", (4.5, 0.05, 1.6), yaw=-math.pi / 2, kind="infected_fast")
k.infected("Feeding", (9.6, 0.05, 0.4), yaw=-2.0, state="feeding", kind="infected_worker")
k.infected("Lying", (-2.6, 0.05, 1.9), yaw=0.4, state="lying")
# Cámaras (tres franjas; el plan definitivo lo calcula tools/plan_cameras.gd).
k.camera("West", (-8.6, 1.5, -0.25), (8.8, 3.0, 7.5), (-11.5, 4.0, 3.3), (-6.0, 0.4, 0.4), fov=58)
k.camera("Mid", (0.0, 1.5, -0.25), (8.8, 3.0, 7.5), (-3.0, 4.0, 3.3), (3.0, 0.4, 0.4), fov=58)
k.camera("East", (8.6, 1.5, -0.25), (8.8, 3.0, 7.5), (4.0, 4.0, 3.3), (10.0, 0.4, 0.8), fov=58)
k.spawn("from_wagon", (-6.0, 0.05, 1.2), (0, 1))
k.spawn("from_underpass", (X1 - 1.4, 0.05, 1.6), (-1, 0))
k.spawn("from_shed", (3.0, 0.05, 2.3), (0, -1))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoShedKey', (3.0, 0, 2.6), ['Leo: El galpón. Esa llave es de EFE, y ese candado también.', 'Leo: Tu llave es de EFE. Y ese candado del galpón, también.', 'Leo: Usa la llave del maquinista en el galpón de carga.'], show_item='engineer_key', hide_if='unlocked:shed_gate')
k.leo_hint('LeoNoKey', (-5.6, 0, 1.0), ['Leo: El galpón tiene candado. La llave quedó en el vagón.', 'Leo: Ese candado pide llave. El conductor guardó una en el vagón.', 'Leo: Vuelve al vagón. El estuche está junto al asiento del conductor.'], hide_item='engineer_key', hide_if='unlocked:shed_gate')
k.leo_hint('LeoGate', (3.0, 0, 2.4), ['Leo: La reja del fondo no se abre desde aquí.', 'Leo: Abajo está oscuro. No importa: yo veo en la oscuridad.', 'Leo: Cruza el galpón y la pasarela. Por el drenaje se baja al paso.'], show_if='unlocked:shed_gate', hide_if='one_way_open:underpass_gate')
k.door_frame("FrameShed", 3.0, 3.38, "x", width=1.4, wall_side=-1, panel="metal", group="Interactables")
k.stalker_room(keep="Lying", charge=True, drops={"from_wagon": ((-9.6, 4.35, -0.8), (-10.6, 0.05, 1.5))})
k.save(REPO + "/levels/tracks/convoy_side.tscn")
print("convoy ok")
