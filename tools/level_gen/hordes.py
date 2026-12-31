# Hordas y provisiones extra por sala (pedido de Chris, 2026-12-08: «que el juego avance rápido y matar muchos zombis»).
# Los huecos los calcula tools/plan_hordes.gd (horde_spots.json: celdas alcanzables, a ras de suelo, lejos de puertas,
# apariciones, interactuables y enemigos ya puestos). Aquí se decide cuántos y de qué tipo; Scene.save los agrega a
# «Enemies» (Horde<n>) y las provisiones a «Interactables» (Supply<n>). Ambos se dibujan en vivo: no tocan los fondos.
# Límite Android: máximo 6 enemigos vivos por sala (los de la sala + la horda).
import json
import math
import os
import random

SPOTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "horde_spots.json")
INF = "res://actors/enemies/infected.tscn"
MAX_ALIVE = 6

# Tipos por lugar: policías en la estación, bomberos y obreros en las vías y la maestranza, soldados en Buin y Nos.
I, PALE, FAST, WORK, BURNT, POL, FIRE, SOLD, HEAVY = ("infected", "infected_pale", "infected_fast", "infected_worker", "infected_burnt",
                                                      "infected_police", "infected_firefighter", "infected_soldier", "infected_heavy")
# sala: (enemigos nuevos [(tipo, estado)], provisiones [(ítem, cantidad)])
PLAN = {
    # Cap. 1 — Estación de Paine (pistola, escopeta, metralleta)
    "platform": ([(POL, "idle"), (I, "feeding"), (I, "idle")], [("ammo_9mm", 8)]),
    "waiting_room": ([(PALE, "lying")], [("handroll", 1), ("ammo_9mm", 10)]),
    "south_platform": ([(POL, "idle"), (POL, "idle"), (I, "lying")], [("ammo_shells", 4), ("ammo_rifle", 15)]),
    "storeroom": ([(WORK, "feeding")], []),
    "sala_maquinas": ([(WORK, "idle", "axe"), (WORK, "lying")], [("ammo_9mm", 8)]),
    "cabina_senales": ([(I, "idle")], [("ammo_shells", 4), ("ammo_9mm", 8)]),
    # Cap. 2 — Las vías (Mauser)
    "track_north": ([(FIRE, "idle"), (BURNT, "lying"), (FIRE, "idle", "axe"), (FIRE, "idle")], [("ammo_shells", 6)]),
    "derailed_train": ([(BURNT, "idle")], []),     # franja angosta entre el tren y el muro: cabe uno
    "sala_locomotora": ([(FIRE, "idle"), (WORK, "lying"), (BURNT, "feeding")], [("sushi", 1)]),
    "convoy_side": ([(WORK, "idle", "shears"), (FIRE, "idle"), (FAST, "idle"), (PALE, "idle")], [("ammo_shells", 6), ("ammo_9mm", 10)]),
    "galpon_carga": ([(WORK, "idle"), (I, "idle")], [("handroll", 1)]),
    "pasarela_convoy": ([(I, "idle"), (PALE, "idle"), (PALE, "idle")], [("ammo_9mm", 8), ("ammo_9mm", 10)]),
    "cuarto_drenaje": ([(PALE, "lying"), (I, "idle")], []),
    "underpass": ([(FAST, "idle")], []),   # sus 6 cartuchos van en la mochila del estallido (underpass.py): un bolso por sala
    # Cap. 3 — Buin (rifle de francotirador)
    "bridge": ([(SOLD, "idle"), (I, "lying")], [("ammo_rifle", 10)]),
    "checkpoint": ([(SOLD, "idle"), (SOLD, "idle"), (SOLD, "lying")], [("ammo_rifle", 15), ("handroll", 1)]),
    "station": ([(I, "idle"), (PALE, "feeding")], [("ammo_9mm", 10)]),
    "warehouse": ([(WORK, "idle"), (WORK, "lying")], [("ammo_shells", 6)]),
    "field": ([(I, "idle"), (WORK, "idle"), (FAST, "idle")], [("ammo_9mm", 10), ("sushi", 1)]),
    "canal_riego": ([(FIRE, "idle"), (PALE, "lying")], [("ammo_shells", 6)]),
    "caseta_bomba": ([(FIRE, "idle")], []),
    "patio_cosecha": ([(WORK, "idle"), (I, "feeding")], [("ammo_rifle", 10)]),
    # Cap. 4 — La Maestranza (lanzagranadas)
    "maestranza_acceso": ([(SOLD, "idle"), (WORK, "idle"), (WORK, "lying")], [("ammo_9mm", 10)]),
    "maestranza_guardia": ([(SOLD, "idle"), (SOLD, "lying")], []),
    "patio_herramientas": ([(WORK, "idle"), (FIRE, "idle"), (WORK, "feeding")], [("ammo_rifle", 15), ("ammo_shells", 6), ("handroll", 1)]),
    "maestranza_oficina": ([(I, "idle")], []),
    "maestranza_enfermeria": ([(PALE, "idle"), (PALE, "lying"), (I, "idle")], [("ammo_9mm", 10)]),
    "maestranza_vestuario": ([(WORK, "idle"), (FAST, "idle")], [("ammo_shells", 6)]),
    "maestranza_pasillo_cuarentena": ([(PALE, "idle"), (PALE, "idle"), (I, "lying")], [("ammo_grenades", 4), ("sushi", 1)]),
    "maestranza_taller": ([(FIRE, "idle"), (WORK, "idle"), (WORK, "lying")], [("ammo_rifle", 10)]),
    "maestranza_fosa": ([(FIRE, "idle"), (BURNT, "idle")], [("ammo_shells", 6), ("ammo_grenades", 4)]),
    # Cap. 5 — Centro de Nos (bazuca)
    "nos_atrio": ([(SOLD, "idle"), (PALE, "idle")], [("ammo_rifle", 10)]),
    "nos_laboratorio_humedo": ([(PALE, "idle")], []),
    "nos_sala_muestras": ([(I, "lying")], [("ammo_shells", 6)]),
    "nos_enfermeria": ([(PALE, "idle"), (I, "lying")], [("ammo_9mm", 10)]),
    "nos_quirofano": ([(PALE, "idle")], []),
    "nos_mortuorio": ([(PALE, "lying")], [("handroll", 1)]),
    "nos_celdas": ([(SOLD, "idle"), (PALE, "idle")], [("ammo_rifle", 10)]),
    "nos_control_contencion": ([(SOLD, "idle")], []),
    "nos_transferencia": ([(I, "idle")], [("ammo_shells", 6)]),
    "nos_anden_vagon": ([(SOLD, "idle")], [("ammo_9mm", 10)]),
}


# Salas con el piso transitable elevado (pasarela): los huecos de plan_hordes.gd son celdas (x, z) y quedan en el suelo,
# bajo la losa; aquí se suben a la altura del piso real. Los infectados de ahí no podrían subir (LEVEL_TOLERANCE).
ELEVATION = {"pasarela_convoy": 2.6}

# O9: en los capítulos 1 y 2 las provisiones son un bolso (estación) o una mochila (vías) que se registra, no una caja en el piso.
BAGS = {"platform": "bolso", "waiting_room": "bolso", "south_platform": "bolso", "sala_maquinas": "bolso", "cabina_senales": "bolso",
        "track_north": "mochila", "sala_locomotora": "mochila", "convoy_side": "mochila", "galpon_carga": "mochila",
        "pasarela_convoy": "mochila", "underpass": "mochila"}

# Salas que empiezan tranquilas: la horda llega con la misma bandera que los infectados de la sala.
GATE = {"platform": "found:pistol", "galpon_carga": "salinas:muerto"}   # en el galpón los atrae el choque: antes, el teniente está solo


def _alive(scene):
    n = 0
    for header, props in scene.nodes:
        if 'parent="Enemies"' in header and props.get("start_state") != '"corpse"':
            n += 1
    return n


ONE_BAG = {"south_platform"}


def apply(scene, path):
    from tscn import v3
    room = os.path.splitext(os.path.basename(path))[0]
    if room not in PLAN or not os.path.exists(SPOTS):
        return
    with open(SPOTS) as f:
        spots = json.load(f).get(room, [])
    foes, supplies = PLAN[room]
    room_cap = max(0, MAX_ALIVE - _alive(scene))
    foes = [] if getattr(scene, "safe_room", False) else foes[:min(room_cap, len(spots))]
    rnd = random.Random(room)
    base_y = ELEVATION.get(room, 0.0)
    if foes and not any(h.startswith('[node name="Enemies"') for h, _ in scene.nodes):
        scene.node("Enemies", "Node3D", ".")
    for i, (kind, state, *tool) in enumerate(foes):   # tool: herramienta con que pega (data/enemies/tools/), en pocos
        x, z = spots[i]
        props = {"position": v3((x, base_y + 0.05, z)), "rotation": v3((0, round(rnd.uniform(-math.pi, math.pi), 2), 0)),
                 "data": scene.res("res://data/enemies/%s.tres" % kind, "Resource")}
        if state != "idle":
            props["start_state"] = '"%s"' % state
        if tool:
            props["tool"] = scene.res("res://data/enemies/tools/%s.tres" % tool[0], "Resource")
        if room in GATE:
            props["requires_flag"] = '"%s"' % GATE[room]
        scene.node("Horde%d" % i, None, "Enemies", instance=scene.res(INF, "PackedScene"), **props)
    # Provisiones: en los huecos que siguen (también lejos de puertas y de lo demás).
    rest = spots[len(foes):]
    if supplies and rest and not any(h.startswith('[node name="Interactables"') for h, _ in scene.nodes):
        scene.node("Interactables", "Node3D", ".")
    # Un solo bolso con todo en las salas donde había varios iguales seguidos (Chris, 27-12: «tantos bolsos botados no tienen sentido»).
    if room in ONE_BAG and room in BAGS and supplies and rest:
        import bags
        x, z = rest[0]
        bags.add_bag(scene, "Supply0", (x, base_y, z), "supply_%s_0" % room, [s[0] for s in supplies], [s[1] for s in supplies], BAGS[room],
                     yaw=round(rnd.uniform(0, math.pi), 2))
        supplies = []
    for i, (item, count) in enumerate(supplies[:len(rest)]):
        x, z = rest[i]
        if room in BAGS:
            import bags
            bags.add_bag(scene, "Supply%d" % i, (x, base_y, z), "supply_%s_%d" % (room, i), [item], [count], BAGS[room],
                         yaw=round(rnd.uniform(0, math.pi), 2))
            continue
        scene.node("Supply%d" % i, "Node3D", "Interactables", position=v3((x, base_y, z)),
                   script=scene.res("res://levels/kit/interact/pickup.gd", "Script"),
                   item=scene.res("res://data/items/%s.tres" % item, "Resource"), count=str(count),
                   model_rotation=v3((0, round(rnd.uniform(0, math.pi), 2), 0)))
