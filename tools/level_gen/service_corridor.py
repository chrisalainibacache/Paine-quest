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
k.wall_sign("StoreSign", (6.0, 2.3, 0.0), "BODEGA", 0.12, "-x", least=(1.04, 0.2), depth=0.085)
# Casilleros, banca y cañerías.
for i in range(4):
    k.block("Locker%d" % i, "Details", (-3.3 + i * 0.58, 0.95, -0.76), (0.55, 1.9, 0.44), "metal")
k.block("Bench", "Details", (-1.9, 0.41, -0.38), (1.4, 0.06, 0.3), "wood")   # banca de vestuario: tabla y patas, no un bloque
for i, x in enumerate((-2.45, -1.35)):
    k.block("BenchLeg%d" % i, "Details", (x, 0.19, -0.38), (0.06, 0.38, 0.26), "metal")
for i, (z, y) in enumerate(((-0.78, 2.45), (-0.6, 2.5))):
    k.block("Pipe%d" % i, "Details", (0.0, y, z), (12.0, 0.08, 0.08), "rust", solid=False)
k.prop("FuseBox", "Details", "junction_box", (2.0, 1.55, 0.998), rot=(0, math.pi, 0))
k.prop("MopBucket", "Details", "mop_bucket", (4.1, 0, 0.74), rot=(0, math.pi, 0))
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
       locked_text="Trancada con un fusil atravesado y dos tablas. Desde este lado.\nAl otro lado, algo arrastra los pies. Sin apuro.")
k.door("door_pasillo_banos", (-4.0, 0, 1.0), "res://levels/station/banos.tscn", "from_service_corridor")
k.door("door_pasillo_maquinas", (0.5, 0, -0.8), "res://levels/station/sala_maquinas.tscn", "from_service_corridor",
       lock_id="station_atajo_maquinas", one_way=True, one_way_origin=False,
       one_way_locked_text="Trabada desde la sala de máquinas.")
# La barra que atranca la puerta de la bodega se ve: dos tablones cruzados sobre la puerta que desaparecen al retirarlos.
_bar = k.flag_toggle("BarricadeToggle", "unlocked:station_latch_removed", visible_when_set=False)
k.block("BarricadeA", _bar, (5.42, 1.0, 0.0), (0.1, 0.16, 2.1), "planks", solid=False, rot=(0.5, 0, 0))
k.block("BarricadeB", _bar, (5.40, 1.0, 0.0), (0.1, 0.16, 2.1), "planks", solid=False, rot=(-0.5, 0, 0))
# El fusil de don Héctor es lo que atranca la bodega: Rosa lo atravesó en la puerta. Sacar la barra es obligatorio y entrega el fusil.
# Antes estaba en un casillero con clave (dev-46) y sobre la banca (dev-47): en los dos sitios se podía pasar de largo, y pasó.
k.pickup("LongGun", (5.3, 1.02, 0.0), "assault_rifle", rot=(0, 0, 0), sets_flag="seen:long_gun",
         held_by="station_latch_removed", loose_position=(3.62, 0.5, -0.62))
# Sin la pistola la barra no se mueve: al otro lado está la bodega, y sin pasar por la boletería el capítulo se terminaba con las manos vacías.
k.interact("FallenBar", "bar_latch", (5.36, 0, 0.0), blocks="Vector3(0.4, 2.0, 2.0)", prompt='"SACAR FUSIL"', lock_id='"station_latch_removed"', reach=fmt(1.7), requires_flag='"found:pistol"',
           blocked_lines='PackedStringArray("El arma larga de don Héctor y dos tablas trancan la puerta. Al otro lado, algo arrastra los pies.", "Isabella: «No sé si está cargada. Y si la saco, eso sale.»", "Leo: Rosa dejó un arma en la boletería.")',
           holds='NodePath("../LongGun")', view_from="Vector3(3.5, 1.45, -0.35)",
           held_line='"El arma larga de don Héctor. Rosa la atravesó en la puerta."',
           took_line='"Aparté las tablas. El fusil está cargado: lo equipo en la MOCHILA."', clear_line='"Aparté las tablas. La bodega queda abierta."')
k.pickup("Handroll", (-2.48, 0.45, -0.4), "handroll", rot=(0, 0.8, 0))
k.story_beat("LongGunBeat", ["Leo: ¡El arma larga de don Héctor! Está en la puerta de la bodega."], requires_flag="found:pistol", once_flag="seen:long_gun", play_now=True, shout_only=True)
# Caja de madera contra el muro norte (visible desde la cámara este) con las balas encima: nada chico en el piso.
k.block("AmmoCrate", "Details", (3.9, 0.25, -0.62), (0.8, 0.5, 0.5), "planks")
k.pickup("Ammo", (3.9, 0.5, -0.62), "ammo_9mm", 10, rot=(0, 2.0, 0))
k.pickup("LongGunAmmo", (4.16, 0.5, -0.6), "ammo_rifle", 30, rot=(0, 0.4, 0))
k.examine("FuseBox", (2.0, 0, 0.55), ["Una caja de empalmes. Los cables, arrancados a tirones.", "Hay pelos enredados en el cobre."], reach=1.1)
# El casillero de don Héctor (el segundo) guarda las demás balas de su fusil: es el premio por leer. Candado de cuatro números = la hora en que volvieron los pasajeros (7:12 → 0712).
# Pistas: el papel de Rosa sobre la caja fuerte, el libro de la boletería y el reloj detenido de la sala de espera.
k.code_lock("LockerCode", (-2.4, 0, -0.3), "station_locker_code", reach=1.0,
            failed_text="El candado no cede. Son cuatro números: una hora.",
            solved_text="Clic. El casillero de don Héctor se abre.")
with k.untracked():
    k.container("HectorLocker", (-2.72, 0, -0.35), "station_locker", item_ids=("ammo_rifle", "ammo_9mm"), counts=(60, 20),
                required_flag="puzzle:station_locker_code:code_solved", reach=1.1,
                locked_text="Casillero «H. SOTO». Candado de cuatro números.")
    k.wall_sign("HectorTag", (-2.72, 1.62, -0.54), "H. SOTO", 0.05, "+z", least=(0.3, 0.1), depth=0.012, kind=2)
k.leo_hint("LeoLocker", (-2.0, 0, 0.3), [
    "Leo: Casillero H. SOTO. Rosa guardó ahí las balas del arma larga.",
    "Leo: Rosa dejó la clave en un papel, en la boletería.",
    "Leo: Es la hora en que volvieron los pasajeros: 7:12. Prueba 0712."], show_if="found:pistol", hide_if="puzzle:station_locker:container_searched")
# Hernán ya no cruza este pasillo: su escena de encuentro está en la oficina del jefe (oficina_jefe.py, E2).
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
k.leo_hint('LeoUnarmed', (-4.6, 0, 0.0), ['Leo: Sin arma no, Isabella.', 'Leo: Con las manos vacías, no. Rosa dejó algo en la boletería.', 'Leo: La pistola está en la boletería. Se entra por la sala de espera.'], hide_if='found:pistol')
k.leo_hint('LeoStoreroom', (4.8, 0, 0.0), ['Leo: Cuidado. No todos los que están en el suelo están muertos.', 'Leo: No todos los del suelo están muertos. Yo los huelo.', 'Leo: Saca el fusil de la puerta y entra a la BODEGA. Si bufo, dispara.'], show_if='found:pistol', hide_if='unlocked:station_latch_removed')
k.leo_hint('LeoStoreroomOpen', (4.8, 0, 0.1), ['Leo: La BODEGA. Despacio.', 'Leo: Quédate cerca. Ahí adentro huele a sangre fresca.', 'Leo: La puerta quedó libre. Entra a la BODEGA. Si bufo, dispara.'], show_if='unlocked:station_latch_removed', hide_item='gate_key')
k.leo_hint('LeoBack', (4.8, 0, -0.3), ['Leo: Ya tienes la llave. Volvamos a la bodega.', 'Leo: El candado no está aquí. Está donde termina el andén.', 'Leo: Sal por el andén sur y usa la llave en la reja de la rampa.'], show_item='gate_key', hide_if='unlocked:gate_south')
# Zócalo rojo de muro a muro (antes se cortaba medio metro antes de las puertas) y un extintor junto a la bodega.
detail.dress(k, -6.0, 6.0, -1.0, 1.0, H, theme="corridor", seed=505, windows=False, furniture=False, extinguisher=False)
detail.against(k, "Extinguisher", "DetailProps", "extinguisher", "-z", 5.2, y=0.35, wainscot=0.05)
k.door_frame("FrameMachines", 0.5, -1.0, "x", width=1.1, wall_side=1, panel="metal", group="Interactables")
k.story_beat('StoryPaz1', ["El teléfono vibra. Paz, 23:52.", "Paz: «¿Ya estás arriba del tren? En Alameda se cortó la luz.»", "Paz: «Hay militares en la puerta. No dejan salir a nadie.»", "Le escribo: «No hay ningún tren.» Una raya de señal. No sale.", "Leo: Va a llegar. Lo que importa siempre encuentra el camino."], requires_flag='found:pistol', once_flag='beat:paz_1', phone=True)
k.story_beat('StoryPaz2', ["Otro mensaje. Paz, 00:31. Llega a pedazos.", "Paz: «Nos sacan de Alameda en buses. No dicen adónde.»", "Paz: «NO vengas a Alameda. Prométemelo.»", "Paz: «te quiero hermanita»", "Le escribo: «Ya voy caminando, tonta.» No sale.", "Isabella: «No sé adónde te llevan. Igual voy.»"], requires_flag='beat:paz_1', requires_item='gate_key', once_flag='beat:paz_2', phone=True)
k.save(REPO + "/levels/station/service_corridor.tscn")
print("corridor ok")
