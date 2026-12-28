import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
k = Kit("Storeroom", "Bodega", ambience="storeroom")
k.env((0.02, 0.02, 0.025), (0.36, 0.36, 0.4), 0.7, (0.05, 0.05, 0.06), 0.05)
H = 3.2
k.shell(-3.5, 3.5, -3.0, 3.0, H, floor="concrete_floor", wall="bricks_wall", ceiling="concrete_wall")
k.door_frame("ToCorridor", -3.5, 1.6, "z", width=1.1, wall_side=1, panel="metal")
# Recodo interior: la bodega no es una caja vacía; el pesado protege la zona de carga.
# Ventanuco alto con luz de luna (muro norte).
k.mesh("HighWindow", "Details", (1.6, 0.4, 0.02), k.emissive((0.35, 0.42, 0.55), 0.6), (-0.5, 2.7, -2.99))
for j in range(6):
    k.block("WindowBar%d" % j, "Details", (-1.2 + j * 0.28, 2.7, -2.97), (0.03, 0.4, 0.03), "metal", solid=False)
# Estanterías metálicas (muro norte).
for r, x0 in enumerate((-2.9, 0.1)):
    for i, y in enumerate((0.4, 1.1, 1.8)):
        k.block("Rack%d_Shelf%d" % (r, i), "Racks", (x0 + 1.0, y, -2.6), (2.0, 0.05, 0.6), "metal")
    for i, dx in enumerate((0.0, 2.0)):
        k.block("Rack%d_Post%d" % (r, i), "Racks", (x0 + dx, 1.1, -2.6), (0.06, 2.2, 0.6), "metal")
    for i, (dx, y, s) in enumerate([(0.4, 1.1, 0.4), (1.3, 1.1, 0.5), (0.6, 1.8, 0.45), (1.5, 0.4, 0.35)]):
        k.block("Rack%d_Box%d" % (r, i), "Racks", (x0 + dx, y + 0.025 + s / 2, -2.6), (s, s, s), "planks", solid=False)
# Cajas apiladas y sacos sobre un pallet (obstáculos).
detail.against(k, "CrateA", "Props", "crate", "-x", -0.45)
k.prop("Sacks", "Props", "sack_pallet", (0.0, 0, 0.7))
k.prop("CoatBottle", "Props", "coat_bottle", (-1.14, 0, 0.6), rot=(0, 1.2, 0))   # el abrigo y la botella del texto
# Mesa con la llave del portón y el diario (rincón sureste).
k.block("TableTop", "Props", (3.12, 0.74, 2.3), (0.7, 0.05, 1.36), "wood")
for i, z in enumerate((1.68, 2.92)):
    k.block("TableLeg%d" % i, "Props", (3.12, 0.36, z), (0.6, 0.72, 0.06), "wood")
for i, (x, z, sz, seed) in enumerate([(1.8, -1.6, 1.6, 0.7), (-1.6, -0.4, 0.9, 3.3), (0.9, 2.2, 1.1, 5.1)]):
    k.prop("Stain%d" % i, "Props", "stain", (x, 0.012, z), rot=(0, seed, 0), scale=v3((sz, 1, sz)))
# Luces.
k.mesh("Bulb", "Lights", (0.1, 0.14, 0.1), k.emissive((1.0, 0.85, 0.6), 1.2), (0.3, H - 0.15, 0.0))
k.light("BulbLight", "Lights", (0.3, H - 0.35, 0.0), (1.0, 0.78, 0.5), 1.1, 6.5, flicker=True)
k.light("MoonLight", "Lights", (-0.5, 2.4, -2.2), (0.55, 0.65, 0.9), 0.5, 3.5)
# Interactuables.
k.door("DoorToCorridor", (-3.1, 0, 1.6), "res://levels/station/service_corridor.tscn", "from_storeroom",
       prompt="VOLVER", lock_id="station_latch_removed", requires_flag=True)
k.door_frame("ToSouth", 3.5, 0.85, "z", width=1.1, wall_side=-1, panel="metal")
# Pestillo interior: se abre desde aquí y queda abierto de los dos lados (atajo de un solo lado).
k.door("door_bodega_sur", (3.1, 0, 0.85), "res://levels/station/south_platform.tscn", "from_storeroom",
       lock_id="station_bodega_sur", metal_door=True, one_way=True, one_way_origin=True)
# Cajón de la mesa de Raúl: la llave del portón de la rampa (la única llave que hay que encontrar en el capítulo).
# El cajón está a medio abrir y la llave se ve adentro, con destello. Cerrado y con la agenda encima no se notaba (dev-49).
DX = 2.64
k.container("TableDrawer", (DX - 0.06, 0, 2.05), "station_gate_locker", item_ids=("gate_key",), counts=(1,), reach=1.2, prompt="TOMAR LLAVE",
            shows=((0.02, 0.690, 0.06), (0.0, math.pi / 2, 0.45), 2.6))
# Cabo Fuentes (milicia), moribundo: sentado contra la pared oeste, bajo el grafiti «KM 42», mordido en el cuello. Al HABLAR entrega la
# escopeta (flag found:shotgun, igual que antes) y muere; se levanta 25 s después o con el estallido del cajón (solo si ya habló).
# Los cartuchos que le quedaban están sobre la mesa de Raúl.
_BURST = "puzzle:station_gate_locker:container_searched"
with k.untracked():
    k.dying("Fuentes", (-3.23, 0.0, -0.9), math.pi / 2, "person_fuentes", "sit_wall", "fuentes",
            ["(Un miliciano joven, sentado contra la pared. Sangre en el cuello.)",
             "Fuentes: No me toque, señorita. Me mordieron en el andén.",
             "Fuentes: Ya ni me miran, ¿cachó? Saben que soy de ellos.",
             "Fuentes: Mi sargento, Rojas, quedó en el tren volcado.",
             "Fuentes: Si lo ve, dígale que llegué a Paine. Que cumplí.",
             "Isabella: «Se lo digo, cabo.»",
             "Fuentes: Tome la escopeta. Le quedan cinco. A la cabeza, si me paro."],
            ["Isabella: «¿Cabo? ¿Me oye?»", "No contesta. El pecho ya no sube.", "Leo: Aléjate de él. Ahora."],
            gives_item="shotgun", gives_amount=1, gives_flag="found:shotgun", gives_clip=5, rise_after_s=25, rise_flag=_BURST, civil=True, scene="../../../Interactables/SceneCumpli")
    k.live_cue("SceneCumpli", "cumpli", by_hand=True)   # «Cumplí»: parte al HABLAR; las líneas de arriba son el respaldo
    k.pickup("TableShells", (3.2, 0.78, 2.42), "ammo_shells", 8, rot=(0, 0.9, 0))
    k.leo_hint("LeoFuentes", (-2.6, 0, -0.9), ["Leo: Huele a sangre fresca. Ese hombre todavía respira.", "Leo: Háblale. Y cuando se calle, aléjate."],
               hide_if="talked:fuentes")
k.block("TableDrawerFront", "Interactables", (DX - 0.09, 0.61, 2.05), (0.03, 0.12, 0.5), "planks", solid=False)
k.block("TableDrawerPull", "Interactables", (DX - 0.115, 0.61, 2.05), (0.03, 0.04, 0.18), "rust", solid=False)
k.block("TableDrawerFloor", "Interactables", (DX + 0.06, 0.575, 2.05), (0.27, 0.02, 0.46), "wood", solid=False)
for i, z in enumerate((1.815, 2.285)):
    k.block("TableDrawerSide%d" % i, "Interactables", (DX + 0.06, 0.625, z), (0.27, 0.12, 0.02), "wood", solid=False)
k.note("Diary", (3.1, 0.77, 2.78), "stationmaster_diary", paper_rot=(0, 1.4, 0), kind="agenda", paper_scale=1.2)
k.pickup("Ammo", (-1.9, 0.43, -2.5), "ammo_9mm", 15, rot=(0, 0.3, 0))
k.pickup("Sushi", (0.9, 1.13, -2.5), "sushi", rot=(0, 0.2, 0))
k.examine("Sacks", (0.0, 0, 1.45), ["Sacos de ripio. Detrás, un abrigo y una botella de pisco vacía.", "Isabella: «Alguien se escondió aquí. No le sirvió.»"], reach=1.0)
# El guardia (infectado pesado), de cara a la pared.
k.infected("Guard", (2.4, 0.05, -2.2), yaw=math.pi, heavy=True)
# Estallido: al sacar la llave del cajón, la puerta del pasillo (la barra ya la quitó Isabella) se abre de un empujón y entran cuatro infectados.
# El golpe se oye y se siente (no se narra) y los gritos no pausan el juego: Isabella puede moverse desde el primer cuadro.
k.story_beat("StoryEstallido", ["Leo: ¡Por la puerta, Isabella! ¡Muchos!", "Isabella: «¡Chucha! ¡Atrás!»"],
             requires_flag=_BURST, once_flag="beat:estallido_bodega", play_now=True, shout_only=True,
             sounds=dict(cues=[(0.0, "creature_door_smash", 4.0, 1.0, (-3.4, 1.2, 1.6)), (0.35, "impact_wood", 2.0, 0.7, (-3.2, 0.4, 1.4)),
                               (0.7, "creature_scream_far", 0.0, 1.1, (-3.0, 1.5, 0.6))], tail=0.8, vibrate_ms=180))
# A 1,5 m o más del punto de llegada desde el pasillo (-2.7; 1.6): si Isabella vuelve con ellos vivos (empiezan en CHASE) no aparece encima de ninguno.
for _i, (_x, _z, _kind) in enumerate([(-3.0, 0.1, "infected"), (-2.3, 0.1, "infected_worker"),
                                      (-1.6, 0.1, "infected_police"), (-2.5, -0.5, "infected_pale")]):
    k.infected("Ambush%d" % _i, (_x, 0.05, _z), yaw=-math.pi / 2, kind=_kind, appear_flag=_BURST)
# O9: bolso junto al estallido, con balas para lo que se gastó (un bolso de pasajero que quedó en la bodega).
k.bag("BurstBag", (2.6, 0.0, -1.1), "supply_storeroom_burst", ["ammo_9mm", "ammo_shells"], [12, 4], "bolso", yaw=0.4)
# Libreta del cabo Fuentes, en el suelo junto a él.
with k.untracked():
    k.note("CarabineroNotebook", (-2.7, 0.02, -0.05), "carabinero_notebook", paper_rot=(0, 0.5, 0), paper_scale=0.8, reach=1.0, kind="notebook")
# Calcomanías.
k.decal("GraffitiKm", "graffiti_km42", (-3.48, 1.9, -1.2), (2.8, 1.4), "+x", wear=0.45)
k.decal("BloodGuard", "blood_splatter_a", (2.7, 1.35, -2.98), 1.4, "+z", rot=0.3)
k.decal("HandTable", "blood_handprint", (3.48, 1.3, 0.35), 0.4, "-x", rot=0.5)
k.decal("Oil", "oil_stain", (-1.5, 0.016, 0.7), 1.4, "up", rot=0.4)
k.decal("PoolGuard", "blood_pool", (2.0, 0.017, -1.55), 1.5, "up", rot=2.1)
k.decal("Drag", "blood_drag", (0.1, 0.018, -0.7), (3.0, 1.0), "up", rot=-0.5)
# Cámaras.
k.camera("West", (-1.6, 1.5, 0.0), (3.8, 3.0, 6.0), (3.2, 2.9, 2.7), (-2.5, 0.5, -0.9), fov=62)
k.camera("East", (1.9, 1.5, 0.0), (3.2, 3.0, 6.0), (-0.5, 2.9, 2.75), (2.8, 0.3, -0.2), fov=62)
k.spawn("from_corridor", (-2.7, 0.05, 1.6), (1, 0))
k.spawn("from_service_corridor", (-2.7, 0.05, 1.6), (1, 0))
k.spawn("from_south_platform", (2.2, 0.05, 0.6), (-1, 0))   # a ~1 m del pestillo (antes 1,8 m); libre del cajón, la mesa y el cajón de cajas
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoKey', (2.3, 0, 1.95), ['Leo: Don Héctor cuidaba esta bodega. Ya no es él, Isabella.', 'Leo: La llave está en la mesa de Raúl. Huele a su tabaco.', 'Leo: El cajón de la mesa está abierto. Ahí está la llave de la reja.'], hide_item='gate_key', hide_if='unlocked:gate_south')
# Bodega: estantes, barril, carrete y escalera, cada uno contra su muro.
detail.dress(k, -3.5, 3.5, -3.0, 3.0, H, theme="storage", seed=506, windows=False, furniture=False, extinguisher=False, dado=False)
detail.against(k, "ShelfA", "DetailProps", "shelf_unit", "-z", -2.0)
detail.against(k, "ShelfB", "DetailProps", "shelf_unit", "-z", -0.75)
detail.against(k, "CableDrum", "DetailProps", "cable_drum", "-z", 0.5)
k.prop("OilBarrel", "DetailProps", "oil_barrel", (-3.1, 0.0, -1.85))
detail.against(k, "Ladder", "DetailProps", "ladder", "-x", -1.5)
detail.against(k, "Extinguisher", "DetailProps", "extinguisher", "+x", 0.6, y=0.1)
k.save(REPO + "/levels/station/storeroom.tscn")
print("storeroom ok")
