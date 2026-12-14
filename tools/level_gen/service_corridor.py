import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
k = Kit("ServiceCorridor", "Pasillo de servicio", ambience="service_corridor")
k.env((0.01, 0.01, 0.012), (0.28, 0.3, 0.32), 0.45, (0.03, 0.03, 0.035), 0.07)
H = 2.7
k.shell(-6.0, 6.0, -1.0, 1.0, H, floor="concrete_floor", wall="concrete_wall", ceiling="concrete_wall", wainscot="tiles_wall",
        walls={"N": "old_bricks_wall"})
k.door_frame("ToOffice", -6.0, 0.0, "z", width=1.0, wall_side=1)
k.door_frame("ToBathrooms", -4.0, 1.0, "x", width=1.1, wall_side=-1)
k.door_frame("ToStore", 6.0, 0.0, "z", width=1.1, wall_side=-1, panel="metal")
k.label("StoreSign", "Details", (5.95, 2.3, 0.0), "BODEGA", 30, (0.8, 0.75, 0.6), rot=(0, -math.pi / 2, 0))
# Casilleros, banca y cañerías.
for i in range(4):
    k.block("Locker%d" % i, "Details", (-3.3 + i * 0.58, 0.95, -0.76), (0.55, 1.9, 0.44), "metal")
k.block("Bench", "Details", (-1.9, 0.22, -0.4), (1.4, 0.44, 0.3), "wood")
for i, (z, y) in enumerate(((-0.78, 2.45), (-0.6, 2.5))):
    k.block("Pipe%d" % i, "Details", (0.0, y, z), (12.0, 0.08, 0.08), "rust", solid=False)
k.mesh("FuseBox", "Details", (0.4, 0.5, 0.1), k.s.res(M("metal"), "Material"), (2.0, 1.5, 0.95))
k.block("Bucket", "Details", (4.1, 0.2, 0.72), (0.35, 0.4, 0.35), "rust")
k.block("Debris", "Details", (1.7, 0.12, -0.7), (0.8, 0.24, 0.4), "planks")
for i, (x, z, sz, seed) in enumerate([(-3.4, 0.4, 1.3, 1.1), (-2.6, 0.1, 0.8, 4.0), (1.2, 0.2, 1.2, 2.5), (4.6, -0.3, 1.0, 6.2)]):
    k.prop("Stain%d" % i, "Details", "stain", (x, 0.012, z), rot=(0, seed, 0), scale=v3((sz, 1, sz)))
# Luces: una normal y una que parpadea.
bulb = k.emissive((1.0, 0.85, 0.6), 1.2)
for i, x in enumerate((-3.0, 3.0)):
    k.mesh("Bulb%d" % i, "Lights", (0.08, 0.12, 0.08), bulb, (x, H - 0.12, 0.0))
k.light("BulbWest", "Lights", (-3.0, H - 0.3, 0.0), (1.0, 0.78, 0.5), 0.9, 4.8)
k.light("BulbEast", "Lights", (3.0, H - 0.3, 0.0), (1.0, 0.78, 0.5), 0.85, 4.8, flicker=True)
# Puertas, ítems y objetos.
k.door("DoorToTicketOffice", (-5.6, 0, 0.0), "res://levels/station/platform.tscn", "from_service_corridor", prompt="VOLVER")
k.door("DoorToStoreroom", (5.6, 0, 0.0), "res://levels/station/storeroom.tscn", "from_service_corridor",
       lock_id="station_latch_removed", requires_flag=True,
       locked_text="Alguien trancó esta puerta con una barra, desde este lado. Al otro lado, algo arrastra los pies. Despacio. Como si no tuviera apuro.")
k.door("door_pasillo_banos", (-4.0, 0, 1.0), "res://levels/station/banos.tscn", "from_service_corridor")
k.door("door_pasillo_maquinas", (0.5, 0, -0.8), "res://levels/station/sala_maquinas.tscn", "from_service_corridor",
       lock_id="station_atajo_maquinas", one_way=True, one_way_origin=False,
       one_way_locked_text="La compuerta está trabada desde el otro lado, en la sala de máquinas.")
# La barra que atranca la puerta de la bodega se ve: dos tablones cruzados sobre la puerta que desaparecen al retirarlos.
_bar = k.flag_toggle("BarricadeToggle", "unlocked:station_latch_removed", visible_when_set=False)
k.block("BarricadeA", _bar, (5.42, 1.0, 0.0), (0.1, 0.16, 2.1), "planks", solid=False, rot=(0.5, 0, 0))
k.block("BarricadeB", _bar, (5.40, 1.0, 0.0), (0.1, 0.16, 2.1), "planks", solid=False, rot=(-0.5, 0, 0))
k.interact("FallenBar", "bar_latch", (5.0, 0, 0.0), lock_id='"station_latch_removed"', reach=fmt(1.7))
k.pickup("Handroll", (-1.7, 0.45, -0.4), "handroll", rot=(0, 0.8, 0))
# Caja de madera contra el muro norte (visible desde la cámara este) con las balas encima: nada chico en el piso.
k.block("AmmoCrate", "Details", (3.9, 0.25, -0.62), (0.8, 0.5, 0.5), "planks")
k.pickup("Ammo", (3.9, 0.5, -0.62), "ammo_9mm", 10, rot=(0, 2.0, 0))
k.examine("FuseBox", (2.0, 0, 0.55), ["Una caja de empalmes. Los cables están arrancados a tirones."], reach=1.1)
# El casillero de don Héctor (el segundo): candado de cuatro números = la hora en que volvieron los pasajeros (7:12 → 0712).
# Pistas: el papel de Rosa sobre la caja fuerte, el libro de la boletería y el reloj detenido de la sala de espera.
k.code_lock("LockerCode", (-2.4, 0, -0.3), "station_locker_code", reach=1.0,
            failed_text="El candado no cede. Son cuatro números: una hora.",
            solved_text="Clic. El candado del casillero de don Héctor se abre.")
with k.untracked():
    k.container("HectorLocker", (-2.72, 0, -0.35), "station_locker", item_ids=("ammo_rifle", "ammo_9mm"), counts=(45, 20),
                required_flag="puzzle:station_locker_code:code_solved", reach=1.1,
                locked_text="El casillero de don Héctor tiene un candado de cuatro números.")
    k.label("HectorTag", "Interactables", (-2.72, 1.62, -0.52), "H. SOTO", 14, (0.92, 0.85, 0.6))
k.leo_hint("LeoLocker", (-2.0, 0, 0.3), [
    "Leo: Ese casillero dice H. SOTO. Era de don Héctor, el guardia.",
    "Leo: Rosa le dejó un papel sobre la caja fuerte de la boletería. Ahí dice cuál es la clave.",
    "Leo: Es la hora en que volvieron los pasajeros: 7:12. Prueba 0712."], show_if="found:pistol", hide_if="puzzle:station_locker:container_searched")
# Hernán (chaqueta de trabajo), gente viva que huye: con la pistola ya encontrada, al cruzar el centro del pasillo sale de los baños
# (la puerta de la bodega sigue trancada con la barra, no puede venir de ahí) y corre hacia el andén, lejos de Isabella y del infectado
# tirado (E0 / C8, C9). Su cadáver aparece en el tren descarrilado (capítulo 2). Pasa sin bloquear a Isabella.
k.flag_zone("ZoneHernan", (-0.6, 1.0, 0.0), (1.2, 2.0, 2.0), "zone:hernan_corridor")
k.runner("Hernan", "brute", [(-4.0, 0.05, 0.6), (-5.5, 0.05, 0.1)],
         ["¿Vio a una mujer de abrigo rojo? ¡Es mi esposa! ¡Venía en el tren de las 6:30!", "¡Tengo que encontrarla!", "Isabella: ¡Espere! ¡Por ahí no!"],
         "zone:hernan_corridor", "seen:hernan_runs", requires_flag="found:pistol", entry_sfx="door", exit_sfx="door", cloth={"Tank_Grey": (0.28, 0.36, 0.25)})
# Un solo infectado común finge estar muerto; el resto es vestigio ambiental.
k.infected("Lying", (1.2, 0.05, 0.25), yaw=1.3, state="lying", kind="infected_police")
# Calcomanías.
k.decal("GraffitiNoche", "graffiti_noche", (-4.6, 2.05, -0.98), (2.4, 1.2), "+z", wear=0.4)
k.decal("GraffitiSignal", "graffiti_no_signal", (3.4, 1.85, -0.98), (2.8, 1.4), "+z", wear=0.3)
k.decal("HandSouth", "blood_handprint", (-4.4, 1.15, 0.98), 0.4, "-z", rot=0.4)
k.decal("SmearNorth", "blood_smear", (0.1, 1.0, -0.98), (1.2, 0.6), "+z", rot=0.1)
k.decal("BloodSouth", "blood_splatter_c", (-3.0, 1.05, 0.98), 1.0, "-z")
k.decal("DragCorpse", "blood_drag", (-2.5, 0.017, 0.3), (2.4, 0.9), "up", rot=3.0)
k.decal("Footprints", "blood_footprints", (4.0, 0.018, 0.2), (1.8, 0.85), "up", rot=3.14)
k.decal("Damp", "damp_stain", (-5.0, 0.015, -0.3), 1.4, "up")
# Cámaras: tres tramos del pasillo.
k.camera("West", (-4.0, 1.3, 0.0), (4.0, 2.6, 2.0), (-1.4, 2.35, 0.75), (-5.6, 0.4, -0.3), fov=62)
k.camera("Middle", (0.1, 1.3, 0.0), (4.2, 2.6, 2.0), (-1.0, 2.2, 0.75), (2.8, 0.5, -0.3), fov=62)
k.camera("East", (4.1, 1.3, 0.0), (3.8, 2.6, 2.0), (5.7, 2.35, 0.75), (1.4, 0.5, -0.3), fov=62)
k.spawn("from_ticket_office", (-5.2, 0.05, 0.0), (1, 0))
k.spawn("from_storeroom", (5.2, 0.05, 0.0), (-1, 0))
k.spawn("from_platform", (-5.2, 0.05, 0.0), (1, 0))
k.spawn("from_banos", (-4.0, 0.05, 0.5), (0, -1))
k.spawn("from_machine_room", (0.5, 0.05, -0.5), (0, 1))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoStoreroom', (4.8, 0, 0.0), ['Leo: Cuidado. No todos los que están en el suelo están muertos.', 'Leo: Yo los huelo. Si les bufo, es que se van a levantar.', 'Leo: Aparta la barra caída y avanza hacia la BODEGA; si bufo, alguno se levantará.'], hide_item='gate_key')
k.leo_hint('LeoBack', (4.8, 0, -0.3), ['Leo: Ya tienes la llave. Volvamos a la bodega.', 'Leo: El candado no está aquí. Está donde termina el andén.', 'Leo: Desde la bodega sal al andén sur y usa la llave en la reja de la rampa.'], show_item='gate_key', hide_if='unlocked:gate_south')
detail.dress(k, -5.5, 5.5, -1.0, 1.0, H, theme="corridor", seed=505,   # solo el pasillo (la antigua ala al sur ya no existe)
             avoid=[(-5.6, 0.0, 1.0), (5.6, 0.0, 1.0), (-4.0, 1.0, 0.9),
                    (0.5, -0.8, 0.9), (4.8, 0.55, 0.9),
                    (1.2, 0.25, 0.9), (2.0, 0.55, 0.8)])
own_props = [
    ("Crate", "crate", (3.4, 0.0, -0.65)),
]
for prop_name, scene_name, prop_pos in own_props:
    k.prop(prop_name, "DetailProps", scene_name, prop_pos, scale=v3((0.45, 0.45, 0.45)))
k.door_frame("FrameMachines", 0.5, -1.0, "x", width=1.1, wall_side=1, panel="metal", group="Interactables")
k.story_beat('StoryPaz1', ["El teléfono vibra. Un mensaje de Paz, 23:52.", "«¿Ya estás arriba del tren? En Alameda cortaron la luz. Hay militares en la puerta y no dejan salir a nadie.»", "Le escribo que no hay ningún tren. El mensaje no sale. Una sola raya de señal.", "Leo: Va a llegar, Isabella. Las cosas que importan siempre encuentran el camino."], requires_flag='found:pistol', once_flag='beat:paz_1')
k.story_beat('StoryPaz2', ["Otro mensaje. Paz, 00:31. Llega de a pedazos.", "«Nos van a sacar de Alameda en buses. No sé adónde. No vengas a la estación.»", "«Te quiero, hermanita.»", "Isabella: «Voy igual, Paz. Voy caminando.»"], requires_item='gate_key', once_flag='beat:paz_2')
k.save(REPO + "/levels/station/service_corridor.tscn")
print("corridor ok")
