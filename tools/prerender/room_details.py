#!/usr/bin/env python3
"""Detalle extra de cada sala para los fondos prerenderizados (solo se usa al
renderizar; el juego en el teléfono no carga estos modelos).
Genera render_src/scenes/<sala>_detail.tscn para cada sala de ROOMS.
Uso: python3 tools/prerender/room_details.py [sala ...]

Reglas: pegado a muros y rincones, nunca en el camino de Isabella ni encima de
ítems, notas o puertas (el detalle no existe en el juego: no choca ni tapa).
"""
import math
import os
import sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "level_gen"))
from tscn import Scene, v3, col

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
PH = "res://render_src/polyhaven/%s/%s_1k.gltf"
PI = math.pi

# sala: (lista de (modelo, posición, giro Y, escala), luces extra (pos, color, energía, alcance))
ROOMS = {
    "platform": ([
        ("metal_trash_can", (5.3, 0, 4.85), 0.3, 1.0),
        ("cardboard_box_01", (-6.3, 0, 4.4), 0.2, 1.0),
        ("cardboard_box_01", (-5.55, 0, 4.75), -0.5, 0.85),
        ("cardboard_box_01", (-6.25, 0.45, 4.45), 0.9, 0.75),
        ("wooden_crate_01", (6.2, 0, 4.55), 0.15, 1.0),
        ("wooden_crate_02", (6.3, 0, 0.55), -0.3, 1.0),
        ("vintage_suitcase", (-2.15, 0, 4.35), 1.2, 1.0),
        ("vintage_suitcase", (-4.5, 0, 4.1), -0.4, 1.0),
        ("barrel_03", (-6.5, 0, 0.45), 0.0, 1.0),
        ("cement_bag", (-5.8, 0, 1.05), 0.4, 1.0),
        ("cement_bag", (-5.85, 0.14, 1.15), -0.2, 1.0),
        ("fire_alarm", (-1.95, 1.55, 5.29), PI, 1.0),
        ("industrial_wall_lamp", (6.99, 2.7, 3.6), -PI / 2, 1.0),
        ("plastic_bottle_gallon", (2.25, 0, 4.95), 0.0, 1.0),
        ("spray_paint_bottles", (-3.7, 0, -0.55), 0.8, 1.0),
        ("wooden_bucket_01", (5.75, 0, 1.75), 0.0, 1.0),
        ("metal_jerrycan_green", (6.45, 0, 3.25), 1.1, 1.0),
        ("old_military_crate", (-6.35, 0, -0.45), 0.1, 1.0),
        ("street_lamp_01", (-6.2, -1.0, -4.9), 0.0, 1.0),
        ("street_lamp_01", (5.8, -1.0, -4.9), 0.0, 1.0),
        # Segunda pasada de detalle: cabina, cámara, vegetación junto a la vía, basura.
        ("security_camera_01", (-5.3, 3.05, 5.25), PI, 1.0),
        ("grass_medium_01", (-5.0, -1.0, -2.0), 0.3, 1.0),
        ("grass_medium_02", (1.5, -1.0, -2.2), 1.1, 1.0),
        ("weed_plant_02", (-1.2, -1.0, -4.4), 0.5, 1.0),
        ("grass_medium_01", (5.2, -1.0, -4.3), 2.0, 1.1),
        ("nettle_plant", (-3.0, -1.0, -4.6), 0.0, 1.0),
        ("old_tyre", (0.6, -1.0, -4.6), 0.4, 1.0),
        ("can_rusted", (5.0, 0, -0.7), 0.7, 1.0),
        ("street_rat", (-1.6, 0, -0.62), 1.9, 1.0),
        ("Megaphone_01", (-6.5, 0, 1.65), 0.5, 1.0),
    ], [((-6.2, 3.0, -4.6), (1.0, 0.72, 0.42), 1.6, 7.0), ((5.8, 3.0, -4.6), (1.0, 0.72, 0.42), 1.6, 7.0)]),

    # Sala de espera: 9 x 7 m (x -4.5..4.5, z -3.5..3.5).
    "waiting_room": ([
        ("plastic_monobloc_chair_01", (-4.0, 0, 0.4), PI / 2 + 0.3, 1.0),
        ("plastic_monobloc_chair_01", (-3.7, 0, 1.4), PI / 2 - 0.5, 1.0),
        ("trashbag", (-4.15, 0, 2.85), 0.4, 1.0),
        ("trashbag", (-3.7, 0, 3.1), 1.7, 0.85),
        ("potted_plant_04", (4.15, 0, 3.05), 0.0, 1.0),
        ("cardboard_box_01", (1.3, 0, 3.15), 0.3, 0.9),
        ("vintage_suitcase", (-0.7, 0, 3.05), 0.2, 1.0),
        ("metal_trash_can", (3.1, 0, 3.15), 0.0, 1.0),
        ("standing_chalkboard_01", (-4.05, 0, -1.25), PI / 2, 1.0),
        ("korean_fire_extinguisher_01", (4.3, 0, -3.15), -PI / 2, 1.0),
        ("fire_alarm", (4.48, 1.5, -2.4), -PI / 2, 1.0),
        ("spray_paint_bottles", (-2.0, 0, -3.05), 0.6, 1.0),
    ], []),

    # Boletería: 5 x 4 m (x -2.5..2.5, z -2..2). Escritorio del guardia al oeste.
    "ticket_office": ([
        ("drawer_cabinet", (2.15, 0, -1.65), -PI / 2, 1.0),
        ("binder_notebook", (-1.9, 1.05, 1.72), 0.3, 1.0),
        ("binder_notebook", (-1.55, 1.05, 1.7), 1.2, 1.0),
        ("clipboard", (-2.1, 0.77, 0.35), 0.4, 1.0),
        ("desk_lamp_arm_01", (-2.2, 0.77, -0.95), PI / 2, 1.0),
        ("vintage_telephone_wall_clock", (-2.47, 1.55, 0.95), PI / 2, 1.0),
        ("painted_wooden_chair_02", (-1.35, 0, -0.35), -PI / 2 + 0.2, 1.0),
        ("trashbag", (0.8, 0, -1.6), 0.9, 0.8),
        ("cardboard_box_01", (1.2, 0, 1.0), 0.6, 0.7),
    ], []),

    # Pasillo de servicio: 12 x 2 m (x -6..6, z -1..1). Casilleros al norte.
    "service_corridor": ([
        ("power_box_01", (2.0, 1.35, 0.95), PI, 1.0),
        ("utility_box_01", (3.0, 1.55, 0.96), PI, 1.0),
        ("utility_box_01", (-4.3, 1.6, -0.96), 0.0, 1.0),
        ("plastic_broom", (4.75, 0, -0.85), 0.2, 1.0),
        ("wooden_bucket_02", (4.25, 0, -0.75), 0.0, 1.0),
        ("bleach_bottle", (3.9, 0, -0.85), 0.5, 1.0),
        ("multi_cleaner_bottle", (3.7, 0, -0.8), 1.4, 1.0),
        ("trashbag", (-0.6, 0, 0.8), 0.3, 0.8),
        ("plastic_crate_02", (0.9, 0, -0.75), 0.1, 1.0),
    ], []),

    # Bodega: 7 x 6 m (x -3.5..3.5, z -3..3). Cajones al este, mesa al sureste.
    "storeroom": ([
        ("portable_generator", (-2.75, 0, -0.6), PI / 2, 1.0),
        ("wooden_ladder", (-1.0, 0, 2.85), 0.0, 1.0),
        ("compost_bags", (1.5, 0, 2.55), 0.2, 1.0),
        ("metal_jerrycan_green", (-2.85, 0, -1.7), 0.7, 1.0),
        ("oil_tin", (-2.5, 0, 0.35), 0.0, 1.0),
        ("old_gas_mask", (0.25, 0.76, 0.55), 0.8, 1.0),
        ("pipe_wrench", (1.0, 0, -1.25), 1.1, 1.0),
        ("plastic_crate_01", (-2.9, 0, 2.55), 0.3, 1.0),
        ("cement_bag", (1.9, 0, -2.6), 0.2, 1.0),
        ("wooden_military_crate", (-0.5, 0, -2.55), 0.0, 1.0),
    ], []),

    # Andén sur: como el norte (x -6..6, andén z -1..5, vía al norte).
    "south_platform": ([
        ("metal_trash_can", (-3.6, 0, 4.7), 0.0, 1.0),
        ("vintage_suitcase", (2.5, 0, 3.0), 0.7, 1.0),
        ("vintage_suitcase", (0.9, 0.49, 3.6), -0.3, 0.9),
        ("cardboard_box_01", (5.4, 0, 4.4), 0.4, 1.0),
        ("trashbag", (4.6, 0, 4.6), 0.0, 1.0),
        ("wooden_crate_02", (5.5, 0, 3.3), 0.2, 1.0),
        ("plastic_crate_02", (-5.5, 0, 4.4), -0.4, 1.0),
        ("portable_searchlight", (-4.4, 0, -0.6), 0.6, 1.0),
        ("spray_paint_bottles", (2.0, 0, -0.6), 0.4, 1.0),
        ("street_lamp_02", (-4.5, -1.0, -4.6), 0.0, 1.0),
        ("street_lamp_02", (4.5, -1.0, -4.6), 0.0, 1.0),
    ], [((-4.5, 3.0, -4.3), (1.0, 0.72, 0.42), 1.4, 7.0), ((4.5, 3.0, -4.3), (1.0, 0.72, 0.42), 1.4, 7.0)]),
}


# --- Reparto automático por los bordes de la sala (tools/prerender/edge_slots.gd) ---
# tema -> lista de (modelo, escala mínima, escala máxima)
THEMES = {
    "vias": [("rock_07", 0.7, 1.2), ("rock_09", 0.6, 1.1), ("stone_01", 0.8, 1.3), ("grass_medium_01", 0.9, 1.3),
             ("grass_medium_02", 0.9, 1.3), ("weed_plant_02", 0.9, 1.2), ("nettle_plant", 0.9, 1.2), ("old_tyre", 1.0, 1.0),
             ("wooden_crate_02", 0.9, 1.1), ("metal_jerrycan_green", 1.0, 1.0), ("can_rusted", 1.0, 1.0),
             ("dry_branches_medium_01", 0.8, 1.2), ("rusted_wheel_rim_01", 1.0, 1.0), ("barrel_03", 1.0, 1.0),
             ("trashbag", 0.8, 1.0), ("cardboard_box_01", 0.8, 1.0), ("sledgehammer_01", 1.0, 1.0)],
    "casilla": [("wooden_crate_01", 0.9, 1.1), ("metal_toolbox", 1.0, 1.0), ("metal_tool_chest", 1.0, 1.0),
                ("cardboard_box_01", 0.8, 1.0), ("wooden_bucket_01", 1.0, 1.0), ("plastic_crate_01", 1.0, 1.0),
                ("trashbag", 0.8, 1.0), ("wooden_broom", 1.0, 1.0), ("wooden_ladder_02", 1.0, 1.0), ("tire_pump", 1.0, 1.0),
                ("steel_frame_shelves_01", 1.0, 1.0)],
    "tunel": [("trashbag", 0.8, 1.0), ("cardboard_box_01", 0.8, 1.0), ("barrel_03", 1.0, 1.0), ("wooden_crate_01", 0.9, 1.1),
              ("plastic_crate_02", 1.0, 1.0), ("old_military_crate", 1.0, 1.0), ("can_rusted", 1.0, 1.0),
              ("stone_01", 0.8, 1.3), ("rock_07", 0.6, 1.0), ("metal_jerrycan_green", 1.0, 1.0)],
    "oficina": [("metal_office_desk", 1.0, 1.0), ("drawer_cabinet", 1.0, 1.0), ("vintage_cabinet_01", 1.0, 1.0), ("wooden_bookshelf_worn", 1.0, 1.0),
                ("metal_stool_01", 1.0, 1.0), ("metal_trash_can", 1.0, 1.0), ("potted_plant_04", 1.0, 1.0), ("standing_chalkboard_01", 1.0, 1.0),
                ("cardboard_box_01", 0.8, 1.0), ("wooden_crate_01", 0.9, 1.1), ("painted_wooden_chair_02", 1.0, 1.0), ("vintage_suitcase", 0.9, 1.0)],
    "industrial": [("tool_cart", 1.0, 1.0), ("power_box_01", 1.0, 1.0), ("portable_generator", 1.0, 1.0), ("worn_metal_rack", 1.0, 1.0),
                   ("steel_frame_shelves_01", 1.0, 1.0), ("hand_truck", 1.0, 1.0), ("oil_tin", 1.0, 1.0), ("utility_box_01", 1.0, 1.0),
                   ("metal_tool_chest", 1.0, 1.0), ("plastic_crate_01", 1.0, 1.0), ("barrel_03", 1.0, 1.0), ("propane_tank", 1.0, 1.0),
                   ("trashbag", 0.8, 1.0), ("cardboard_box_01", 0.8, 1.0)],
    "medico": [("wheelchair_01", 1.0, 1.0), ("old_bed_frame", 1.0, 1.0), ("vintage_crutches_01", 1.0, 1.0),
               ("metal_stool_01", 1.0, 1.0), ("metal_trash_can", 1.0, 1.0), ("plastic_container", 1.0, 1.0), ("drawer_cabinet", 1.0, 1.0),
               ("vintage_cabinet_01", 1.0, 1.0), ("bleach_bottle", 1.0, 1.0), ("cardboard_box_01", 0.8, 1.0), ("trashbag", 0.8, 1.0)],
    "vagon": [("vintage_suitcase", 0.9, 1.0), ("trashbag", 0.8, 1.0), ("wicker_basket_01", 1.0, 1.0)],
    "campo": [("shrub_02", 0.9, 1.4), ("shrub_03", 0.9, 1.4), ("shrub_04", 0.9, 1.4), ("grass_medium_01", 1.0, 1.5),
              ("grass_medium_02", 1.0, 1.5), ("weed_plant_02", 1.0, 1.3), ("rock_07", 0.8, 1.4), ("stone_01", 0.8, 1.4),
              ("tree_stump_01", 0.8, 1.2), ("dead_tree_trunk_02", 0.5, 0.8), ("dry_branches_medium_01", 0.8, 1.2),
              ("wooden_crate_02", 0.9, 1.1), ("old_tyre", 1.0, 1.0)],
    "viña": [("shrub_02", 0.9, 1.3), ("shrub_03", 0.9, 1.3), ("grass_medium_01", 1.0, 1.5), ("grass_medium_02", 1.0, 1.5),
             ("wine_barrel_01", 1.0, 1.0), ("wooden_barrels_01", 1.0, 1.0), ("wooden_crate_02", 0.9, 1.1),
             ("wicker_basket_01", 1.0, 1.0), ("watering_can_metal_01", 1.0, 1.0), ("planter_box_01", 1.0, 1.0),
             ("hand_truck", 1.0, 1.0), ("rock_07", 0.7, 1.2)],
    "militar": [("old_military_crate", 1.0, 1.0), ("wooden_military_crate", 1.0, 1.0), 
                ("propane_tank", 1.0, 1.0), ("plastic_jerrycan", 1.0, 1.0), ("metal_jerrycan_green", 1.0, 1.0),
                ("trashbag", 0.8, 1.0), ("cardboard_box_01", 0.8, 1.0),
                ("grass_medium_02", 0.9, 1.2), ("rock_09", 0.7, 1.0)],
    "galpon": [("wooden_crate_01", 0.9, 1.1), ("wine_barrel_01", 1.0, 1.0), ("wooden_barrels_01", 1.0, 1.0),
               ("metal_tool_chest", 1.0, 1.0), ("hand_truck", 1.0, 1.0), ("wooden_ladder_02", 1.0, 1.0),
               ("plastic_jerrycan", 1.0, 1.0), ("propane_tank", 1.0, 1.0), ("tire_pump", 1.0, 1.0),
               ("rusted_spade_01", 1.0, 1.0), ("cement_bag", 1.0, 1.0)],
}
# sala -> (tema, cada cuántos metros como mínimo, máximo de objetos)
SCATTER = {
    "convoy_side": ("vias", 1.6, 22), "derailed_train": ("vias", 1.5, 22),     "switch_house": ("casilla", 1.3, 12), "underpass": ("tunel", 1.8, 18), "wagon_interior": ("vagon", 1.5, 4),
    "bridge": ("militar", 1.8, 18), "checkpoint": ("militar", 1.6, 22), "field": ("campo", 2.0, 28),
    "vineyard": ("viña", 1.7, 28), "shed": ("galpon", 1.4, 14), "warehouse": ("galpon", 1.4, 14),
    "station": ("oficina", 1.5, 14),
    "maestranza_acceso": ("industrial", 1.6, 12),
    "maestranza_cuarentena_tomas": ("medico", 1.6, 12),
    "maestranza_cuarto_herramientas": ("industrial", 1.6, 12),
    "maestranza_enfermeria": ("medico", 1.6, 12),
    "maestranza_fosa": ("industrial", 1.6, 12),
    "maestranza_guardia": ("oficina", 1.6, 12),
    "maestranza_oficina": ("oficina", 1.6, 12),
    "maestranza_pasillo_cuarentena": ("medico", 1.6, 12),
    "maestranza_puesto_sanitario": ("medico", 1.6, 12),
    "maestranza_taller": ("industrial", 1.6, 12),
    "maestranza_vestuario": ("casilla", 1.6, 12),
    "nos_anden_vagon": ("industrial", 1.6, 12),
    "nos_archivo": ("oficina", 1.6, 12),
    "nos_atrio": ("oficina", 1.6, 12),
    "nos_camara_fria": ("medico", 1.6, 12),
    "nos_celdas": ("industrial", 1.6, 12),
    "nos_control_contencion": ("industrial", 1.6, 12),
    "nos_enfermeria": ("medico", 1.6, 12),
    "nos_laboratorio_humedo": ("medico", 1.6, 12),
    "nos_mortuorio": ("medico", 1.6, 12),
    "nos_pasillo_tecnico": ("industrial", 1.6, 12),
    "nos_preaislamiento": ("industrial", 1.6, 12),
    "nos_sala_aislamiento": ("industrial", 1.6, 10),
    "nos_quirofano": ("medico", 1.6, 12),
    "nos_sala_muestras": ("medico", 1.6, 12),
    "nos_transferencia": ("industrial", 1.6, 12),
    "banos": ("casilla", 1.6, 8), "cabina_senales": ("industrial", 1.5, 10), "oficina_jefe": ("oficina", 1.5, 10), "sala_maquinas": ("industrial", 1.4, 14),
    "service_corridor": ("casilla", 1.8, 8), "storeroom": ("casilla", 1.3, 14), "ticket_office": ("oficina", 1.5, 10), "waiting_room": ("oficina", 1.6, 12),
    "south_platform": ("casilla", 1.8, 14), "cuarto_drenaje": ("tunel", 1.6, 10), "galpon_carga": ("galpon", 1.5, 18), "pasarela_convoy": ("vias", 1.8, 10),
    "sala_locomotora": ("industrial", 1.5, 16), "canal_riego": ("galpon", 1.6, 12), "caseta_bomba": ("industrial", 1.5, 8),
    "pasarela_vina": ("viña", 1.8, 12), "patio_cosecha": ("viña", 1.6, 20),
    "patio_herramientas": ("industrial", 1.8, 24), "patio_maniobras": ("industrial", 1.8, 24),
}
# sala -> modelos que el reparto automático no puede poner ahí (no tienen sentido en ese lugar)
SCATTER_BANNED = {
    "south_platform": ("metal_tool_chest", "vintage_cabinet_01", "steel_frame_shelves_01", "wine_barrel_01", "tree_stump_01"),
}
KEEP_OUT = 1.2  # metros libres alrededor de puertas, ítems, apariciones y pistas


def scatter_items(room: str) -> list:
    import json
    import random
    theme, spacing, limit = SCATTER[room]
    banned = SCATTER_BANNED.get(room, ())
    pool = [t for t in THEMES[theme] if t[0] not in banned]
    path = ROOT + "/render_src/slots/%s.json" % room
    if not os.path.exists(path):
        print("sin bordes para", room, "(corre edge_slots.gd)")
        return []
    data = json.load(open(path))
    rng = random.Random(room)
    slots = data["slots"][:]
    rng.shuffle(slots)
    chosen = []
    for sl in slots:
        if len(chosen) >= limit:
            break
        if any(math.hypot(sl["x"] - k[0], sl["z"] - k[1]) < KEEP_OUT for k in data["keep_out"]):
            continue
        if any(math.hypot(sl["x"] - c[0], sl["z"] - c[2]) < spacing * 0.7 for c in chosen):
            continue
        model, lo, hi = rng.choice(pool)
        chosen.append((sl["x"], sl["y"], sl["z"], model, sl["yaw"] + rng.uniform(-0.5, 0.5), rng.uniform(lo, hi)))
    return [(m, (x, y, z), yaw, sc) for (x, y, z, m, yaw, sc) in chosen]


# --- Paquetes nuevos de Chris (basura, metro PSX, autos, bosque): piezas sueltas en render_src/packs/ (ver split_packs.gd) ---
PK = "res://render_src/packs/"


def model_res(s, model: str):
    """Ruta del modelo: «pk:trash/Nombre» y «pk:forest/Nombre» son piezas partidas (.scn); «pk:cars/Car_01» es el .glb original."""
    if model.startswith("pk:"):
        kind, name = model[3:].split("/")
        if kind == "cars":
            return s.res(PK + "raw/cars/%s.glb" % name, "PackedScene")
        return s.res(PK + "pieces/%s/%s.scn" % (kind, name), "PackedScene")
    return s.res(PH % (model, model), "PackedScene")


TRASH_PUBLICA = ["TrashBag_1", "TrashBag_2", "CardboardBox_1", "CardboardBox_2", "CardboardBox_3", "Can_1", "Can_3", "Can_5", "Can_2_Crushed", "Can_6_Crushed",
                 "GlassBottle_1_Broken", "GlassBottle_2", "GlassBottle_3_Broken", "WaterBottle", "Coffee_Cup_Crushed", "Soda_Cup_Crushed", "Chip_Bag_1",
                 "Chip_Bag_3", "Paper_Bag_1", "Paper_Bag_3", "Fry_Container", "Tin_2", "Pills_1", "Wooden_Plank_2", "ShampooBottle", "SoapBottle",
                 "News_Stack", "Soda_Cup", "Coffee_Cup", "Tin_1", "Tin_4", "Can_4", "Can_7", "Can_8", "GlassBottle_1", "GlassBottle_4_Broken", "Chip_Bag_4", "Cardboard_Cutout_1"]
TRASH_DECALS = ["Litter_1", "Litter_2", "News_1", "News_2", "News_3", "Paper_1", "Paper_2", "Glass_Shards_1", "Glass_Shards_2", "Flat_Can_1", "Flat_Can_3"]
TRASH_ESCOMBROS = ["Concrete_Debris_1", "Concrete_Debris_2", "Cinder_Block_1", "Cinder_Block_2", "Brick_1", "Brick_2", "Sheet_Metal_1", "Sheet_Metal_2", "Rebar",
                   "Wooden_Plank_1", "Wooden_Plank_3", "Wheel_1", "Wheel_2", "Barriar", "GasCan", "CardboardBox_2", "TrashBag_2"]
# sala -> (mezcla, cantidad): lugares donde se nota que los infectados arrasaron todo (basura, cajas y vidrios tirados, escombros)
TRASH_ROOMS = {
    "waiting_room": ("publica", 14), "ticket_office": ("publica", 10), "station": ("publica", 14), "service_corridor": ("publica", 8), "storeroom": ("publica", 7),
    "south_platform": ("publica", 12), "bridge": ("publica", 10), "checkpoint": ("publica", 12), "patio_cosecha": ("publica", 12), "canal_riego": ("publica", 6),
    "caseta_bomba": ("publica", 6), "pasarela_convoy": ("publica", 6), "pasarela_vina": ("publica", 6), "shed": ("publica", 10), "warehouse": ("publica", 10),
    "maestranza_acceso": ("publica", 12), "maestranza_guardia": ("publica", 8), "maestranza_oficina": ("publica", 8), "maestranza_enfermeria": ("publica", 8),
    "maestranza_vestuario": ("publica", 8), "maestranza_cuarentena_tomas": ("publica", 6), "maestranza_pasillo_cuarentena": ("publica", 8),
    "maestranza_puesto_sanitario": ("publica", 8), "nos_atrio": ("publica", 14), "nos_archivo": ("publica", 8), "nos_enfermeria": ("publica", 8),
    "nos_laboratorio_humedo": ("publica", 8), "nos_mortuorio": ("publica", 6), "nos_quirofano": ("publica", 6), "nos_sala_muestras": ("publica", 6),
    "nos_camara_fria": ("publica", 5), "maestranza_taller": ("escombros", 8), "maestranza_cuarto_herramientas": ("escombros", 6), "maestranza_fosa": ("escombros", 10),
    "nos_celdas": ("escombros", 8), "nos_control_contencion": ("escombros", 8), "nos_transferencia": ("escombros", 8), "nos_pasillo_tecnico": ("escombros", 8),
    "nos_preaislamiento": ("escombros", 6), "nos_sala_aislamiento": ("escombros", 6), "nos_anden_vagon": ("escombros", 8), "sala_locomotora": ("escombros", 8), "cuarto_drenaje": ("escombros", 8),
    "wagon_interior": ("publica", 6), "galpon_carga": ("escombros", 10), "underpass": ("publica", 6),
    "patio_herramientas": ("escombros", 14), "patio_maniobras": ("escombros", 14),
}
# piezas del metro (estación): sala -> [(pieza, cuántas, altura sobre el piso)]
METRO_ROOMS = {
    "ticket_office": [("automatic_ticket_gate", 2, 0.0), ("ticket_machine", 1, 0.0), ("Vending_machine", 1, 0.0), ("trash_can", 1, 0.0)],
    # Sin "Chair": el pack la trae a menos de la mitad del tamaño real (4 asientos en 1 m) y quedaba junto a la máquina de escribir.
    "waiting_room": [("Vending_machine", 1, 0.0), ("trash_can", 1, 0.0)],
    "station": [("Vending_machine", 1, 0.0), ("ticket_machine", 1, 0.0)],
    "service_corridor": [("trash_can", 1, 0.0)],
}


# tiroteos: sala -> grupos de casquillos regados (cada grupo ~7-14 casquillos de latón y algún cartucho de escopeta rojo)
SHOOTOUT = {"waiting_room": 3, "ticket_office": 2, "station": 3, "service_corridor": 2, "storeroom": 1, "bridge": 3, "checkpoint": 5, "patio_cosecha": 3,
            "canal_riego": 1, "caseta_bomba": 1, "shed": 2, "warehouse": 2, "pasarela_convoy": 2, "pasarela_vina": 1, "cuarto_drenaje": 1, "sala_locomotora": 2,
            "wagon_interior": 2, "maestranza_acceso": 4, "maestranza_guardia": 3, "maestranza_oficina": 1, "maestranza_enfermeria": 2, "maestranza_taller": 2,
            "maestranza_fosa": 3, "maestranza_vestuario": 1, "maestranza_cuarto_herramientas": 1, "maestranza_pasillo_cuarentena": 3,
            "maestranza_puesto_sanitario": 2, "maestranza_cuarentena_tomas": 1, "patio_herramientas": 5, "patio_maniobras": 5, "nos_atrio": 4,
            "nos_control_contencion": 3, "nos_celdas": 3, "nos_anden_vagon": 2, "nos_pasillo_tecnico": 2, "nos_preaislamiento": 3, "nos_transferencia": 2,
            "nos_enfermeria": 1, "nos_laboratorio_humedo": 1, "nos_quirofano": 1, "nos_mortuorio": 1, "nos_sala_muestras": 1, "nos_archivo": 1, "nos_camara_fria": 1,
            "field": 2, "vineyard": 2, "convoy_side": 3, "derailed_train": 3}


# autos abandonados contra los muros de los patios (cubierta de disparo): sala -> autos
CARS_ROOMS = {"patio_maniobras": ["Car_04", "Car_01"], "patio_herramientas": ["Car_03"]}  # el acceso (interior de ladrillo) ya no lleva auto: salía cortado por la esquina


def _slots(room: str):
    """(bordes pegados a muros, zonas a dejar libres, piso caminable). Si la sala no tiene bordes, se usa el piso cercano a los muros."""
    import json
    import random
    path = ROOT + "/render_src/slots/%s.json" % room
    if not os.path.exists(path):
        return [], [], []
    d = json.load(open(path))
    floor = d.get("floor", [])
    slots = d["slots"][:]
    if len(slots) < 6:
        rnd = random.Random("slots-" + room)
        slots += [{"x": c["x"], "y": c["y"], "z": c["z"], "yaw": rnd.uniform(0, 6.28)} for c in floor if c["d"] <= 1]
    return slots, d["keep_out"], floor


def extras_items(room: str, taken: list = ()) -> list:
    """Basura, escombros y piezas del metro de una sala (no tocan puertas, ítems ni apariciones). Devuelve [(modelo, pos, giro, escala)]."""
    import random
    rng = random.Random("extras-" + room)
    slots, keep, floor = _slots(room)
    rng.shuffle(slots)
    rng.shuffle(floor)
    used = [(c[0], c[2]) for c in taken]
    out = []

    def free(sl, r):
        return (not any(math.hypot(sl["x"] - k[0], sl["z"] - k[1]) < KEEP_OUT for k in keep)
                and not any(math.hypot(sl["x"] - ux, sl["z"] - uz) < r for ux, uz in used))

    def put(model, sl, r, scale=1.0, dy=0.0, jitter=0.35):
        x, z = sl["x"] + rng.uniform(-jitter, jitter), sl["z"] + rng.uniform(-jitter, jitter)
        out.append((model, (x, sl["y"] + dy, z), sl["yaw"] + rng.uniform(-0.6, 0.6), scale))
        used.append((x, z))

    for car in CARS_ROOMS.get(room, []):
        for sl in slots:
            if free(sl, 4.0):
                put("pk:cars/" + car, sl, 4.0, 1.0, 0.0, 0.0)
                break
    for piece, count, dy in METRO_ROOMS.get(room, []):
        if piece == "trash_can":
            continue
        n = 0
        for sl in slots:
            if n >= count:
                break
            if free(sl, 1.4):
                put("pk:metro/" + piece, sl, 1.4, 1.0, dy, 0.1)
                n += 1
    if False and room in TRASH_ROOMS:     # sin basura (ver CONSERVAR)
        mix, count = TRASH_ROOMS[room]
        pool = TRASH_ESCOMBROS if mix == "escombros" else TRASH_PUBLICA
        n = 0
        # un tercio de la basura va al centro de la sala (papeles, vidrios y latas regados por el piso)
        for fl in floor:
            if n >= count // 3:
                break
            sl = {"x": fl["x"], "y": fl["y"], "z": fl["z"], "yaw": rng.uniform(0, 6.28)}
            if fl["d"] >= 2 and free(sl, 1.3):
                put("pk:trash/" + rng.choice(TRASH_DECALS + ["Can_2_Crushed", "Coffee_Cup_Crushed", "Chip_Bag_2", "Paper_Bag_2"]), sl, 1.3,
                    rng.uniform(0.9, 1.4), 0.012, 0.2)
                n += 1
        for sl in slots:
            if n >= count:
                break
            if not free(sl, 0.9):
                continue
            if rng.random() < 0.38:
                put("pk:trash/" + rng.choice(TRASH_DECALS), sl, 0.9, rng.uniform(0.9, 1.5), 0.012, 0.6)
            else:
                put("pk:trash/" + rng.choice(pool), sl, 0.9, rng.uniform(0.85, 1.25), 0.0, 0.5)
            n += 1
    # Casquillos: restos del tiroteo (como en RE3), en grupos sobre el piso lejos de puertas, ítems y apariciones.
    for g in range(0):     # sin casquillos regados (SHOOTOUT queda como dato)
        centers = [f for f in floor if f["d"] >= 1 and not any(math.hypot(f["x"] - k[0], f["z"] - k[1]) < 0.9 for k in keep)]
        if not centers:
            break
        c = rng.choice(centers)
        for _ in range(rng.randint(7, 14)):
            a, r = rng.uniform(0, 6.28), rng.uniform(0.05, 0.6)
            x, z = c["x"] + math.cos(a) * r, c["z"] + math.sin(a) * r
            if any(math.hypot(x - k[0], z - k[1]) < 0.6 for k in keep):
                continue
            model = "pk:trash/ShotgunShell" if rng.random() < 0.15 else "pk:trash/Casing"
            out.append((model, (x, c["y"] + 0.005, z), rng.uniform(0, 6.28), rng.uniform(2.0, 2.8)))
    return out


# Limpieza (decisión de Chris): el fondo no lleva adornos que el juego no tenga ni que se entiendan (basura, cajas, casquillos, relojes,
# extintores, tableros...). Solo se conservan farolas, linternas, vegetación, autos y piezas propias de estación (máquinas, rejas, sillas).
CONSERVAR = ("street_lamp", "grass_", "weed_plant", "nettle_plant", "industrial_wall_lamp", "portable_searchlight")


def build(room: str) -> None:
    items, lights = ROOMS.get(room, ([], []))
    items = [it for it in items if it[0].startswith(CONSERVAR)]
    items += extras_items(room, [(pos[0], pos[1], pos[2]) for _, pos, _, _ in items])
    s = Scene()
    s.node("%sDetail" % "".join(w.capitalize() for w in room.split("_")), "Node3D")
    for i, (model, pos, yaw, scale) in enumerate(items):
        p = {"position": v3(pos), "rotation": v3((0, yaw, 0))}
        if abs(scale - 1.0) > 1e-3:
            p["scale"] = v3((scale,) * 3)
        s.node("%s_%d" % (model.replace("pk:", "").replace("/", "_"), i), None, ".", instance=model_res(s, model), **p)
    for i, (pos, color, energy, rng) in enumerate(lights):
        s.node("ExtraLight%d" % i, "OmniLight3D", ".", position=v3(pos), light_color=col(color),
               light_energy=str(energy), omni_range=str(rng), shadow_enabled="true")
    os.makedirs(ROOT + "/render_src/scenes", exist_ok=True)
    s.save(ROOT + "/render_src/scenes/%s_detail.tscn" % room)
    print("detalle:", room, len(items), "objetos")


if __name__ == "__main__":
    for room in (sys.argv[1:] or list(ROOMS.keys()) + list(SCATTER.keys())):
        build(room)
