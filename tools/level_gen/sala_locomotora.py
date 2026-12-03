import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
import vertical
T = "res://levels/tracks/%s.tscn"
# Caseta de combustible del desvío (cap. 2, ala A): las válvulas del estanque cuyo petróleo alimenta el fuego del hub y del túnel
# (sello «incendio apagado»), y una pasarela de inspección con un compartimento de herramientas que solo se abre al cortar el combustible.
k = Kit("LocomotiveRoom", "Caseta de combustible", ambience="fire_wreck")
k.env((0.05, 0.03, 0.025), (0.36, 0.3, 0.28), 0.65, (0.12, 0.06, 0.04), 0.03)
H = 3.4
k.shell(-4.5, 4.5, -3.5, 3.5, H, floor="concrete_floor", wall="old_bricks_wall", ceiling="concrete_wall", wainscot="rust")
k.door_frame("ToHub", -4.5, 0.0, "z", width=1.1, wall_side=1, panel="metal")
k.door("ToHub", (-4.1, 0, 0.0), T % "derailed_train", "from_locomotive", prompt="VOLVER", reach=1.3)
k.spawn("from_hub", (-3.6, 0.05, 0.0), (1, 0))
# Pasarela de inspección sobre el muro norte (2,1 m) con escalera desde el oeste.
vertical.balcony(k, "Catwalk", 0.6, 4.3, -3.4, -1.8, y=2.1, rail_sides="SE")
vertical.stairs(k, "CatwalkStairs", -3.1, -2.6, "+x", width=1.3, rise=2.1)
# Válvulas de combustible en el muro este (a la vista): se cierran en el orden de la placa (2 alimentación, 3 retorno, 1 purga).
k.lever_sequence("FuelSequence", (3.0, 0, 0.0), "cap2_fire_valves", reach=1.6)
for lever_id, z in (("1", -0.9), ("2", 0.0), ("3", 0.9)):
    k.lever("Valve" + lever_id, (3.6, 0, z), "cap2_fire_valves", lever_id, unlock_id="tracks_fire_out", reach=1.6,
            solved_text="La última válvula cierra. Afuera, el rugido del fuego baja hasta un crepitar.")
    # Las palancas no tienen malla propia: se dibuja la rueda roja y su número en vivo.
    k.block("ValveWheel" + lever_id, "Interactables", (3.85, 1.1, z), (0.08, 0.45, 0.45), "paint_red", solid=False)
    k.label("ValveNum" + lever_id, "Interactables", (3.8, 1.55, z), lever_id, 26, (0.95, 0.9, 0.75), rot=(0, -math.pi / 2, 0))
k.block("FuelPipe", "Interactables", (3.9, 1.1, 0.0), (0.06, 0.12, 2.4), "rust", solid=False)
k.note("ServicePlate", (3.75, 1.35, -1.5), "loco_fuel_plate", paper_scale=0.7, reach=1.7)
k.examine("MaintenanceNote", (2.9, 2.1, -2.6), ["Parte del maquinista, 6:52: la cañería del estanque se cortó con el choque y el petróleo prende la locomotora.", "“Primero aislar, después cortar, al final confirmar.” — J. Muñoz"], reach=1.4)
k.container("ToolCompartment", (2.6, 2.1, -2.7), "cap2_loco_cache", kind="locker", w=0.8, h=1.0, mat="metal", item_ids=("ammo_9mm", "handroll"), counts=(10, 1),
            required_flag="unlocked:tracks_fire_out", reach=1.3,
            locked_text="El compartimento está pegado a la cañería. Con el combustible ardiendo, no lo toco.")
k.infected("Stoker", (2.4, 0.05, 1.0), yaw=-2.0, kind="infected_worker")
k.camera("West", (-1.8, 1.5, 0.0), (4.6, 3.0, 6.8), (1.6, 3.0, 3.2), (-2.6, 0.5, -0.4), fov=64)
k.camera("East", (2.2, 1.5, 0.0), (4.6, 3.0, 6.8), (-1.8, 3.0, -3.0), (2.6, 0.5, 0.6), fov=64)
k.leo_hint("LeoValves", (2.6, 0, 0.0), [
    "Leo: Huele a petróleo quemado. Esas tres ruedas rojas cortan el combustible.",
    "Leo: La placa de al lado dice el orden. No es uno-dos-tres.",
    "Leo: Dos, tres, uno. Gira la del medio, la de la derecha y la de la izquierda."], hide_if="unlocked:tracks_fire_out")
detail.dress(k, -4.2, 4.2, -3.2, 3.2, H, theme="storage", seed=601, avoid_rects=[(-3.8, 4.7, -3.6, -1.6), (2.6, 4.4, -1.7, 1.7)], extra=8)
k.save(REPO + "/levels/tracks/sala_locomotora.tscn")
print("sala_locomotora ok")
