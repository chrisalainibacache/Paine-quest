import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
T = "res://levels/tracks/%s.tscn"
# Cuarto de drenaje (cap. 2, ala C): la compuerta de desagüe (una válvula) y el gabinete de señales, bajo el agua, con la clavija del cambio de vías.
k = Kit("DrainRoom", "Cuarto de drenaje", ambience="underpass")
k.env((0.02, 0.025, 0.03), (0.28, 0.32, 0.36), 0.55, (0.04, 0.06, 0.08), 0.045)
H = 3.4
k.shell(-4.0, 4.0, -3.0, 3.0, H, floor="concrete_floor", wall="concrete_wall", ceiling="concrete_wall", wainscot="tiles_wall")
k.door_frame("ToWalkway", -4.0, 0.0, "z", width=1.1, wall_side=1, panel="metal")
k.door_frame("ToUnderpass", 4.0, 0.0, "z", width=1.1, wall_side=-1, panel="metal")
k.door("ToWalkway", (-3.6, 0, 0.0), T % "pasarela_convoy", "from_drain", prompt="SUBIR", reach=1.3, marker="PASARELA")
# Escotilla al paso bajo nivel: se libera desde este lado (atajo persistente).
k.door("ToUnderpass", (3.6, 0, 0.0), T % "underpass", "from_drain", prompt="BAJAR", reach=1.3,
       lock_id="tracks_shortcut_drain", one_way=True, one_way_origin=True, metal_door=True)
k.spawn("from_walkway", (-3.2, 0.05, 0.0), (1, 0))
k.spawn("from_underpass", (3.2, 0.05, 0.0), (-1, 0))
# El agua se ve en vivo (Interactables) y baja al abrir el desagüe (flag_toggle). La compuerta de desagüe es una válvula de una sola acción.
water = k.flag_toggle("Water", "puzzle:cap2_drain:valve_closed", visible_when_set=False)
k.block("Canal", water, (0.0, 0.03, 2.0), (7.0, 0.04, 1.2), "river", solid=False)
k.block("CanalCabinet", water, (2.6, 0.03, -2.1), (1.8, 0.04, 0.9), "river", solid=False)   # el agua llega hasta el gabinete
k.block("DrainValvePipe", "Interactables", (-0.6, 0.9, -2.75), (0.5, 0.08, 0.08), "rust", solid=False)
k.block("DrainValveWheel", "Interactables", (-0.6, 1.0, -2.65), (0.4, 0.4, 0.08), "metal", solid=False)
k.interact("DrainValve", "cistern_valve", (-0.6, 0, -2.5), puzzle_id='"cap2_drain"', prompt='"ABRIR DESAGÜE"', reach="1.4",
           done_text='"Abrí la compuerta de desagüe. El agua baja con un gorgoteo y deja a la vista el gabinete."')
k.note("DrainNote", (-2.6, 0.9, -2.5), "crossing_drain_note", paper_scale=0.7, reach=1.4)
k.note("CabinetLabel", (1.4, 0.9, -2.5), "signal_cabinet_label", paper_scale=0.7, reach=1.3)
k.container("DrainCabinet", (2.6, 0, -2.5), "cap2_drain_cabinet", item_ids=("signal_pin",), counts=(1,), required_flag="puzzle:cap2_drain:valve_closed", kind="cabinet", mat="metal", reach=1.3,
            locked_text="El agua tapa el gabinete hasta la cerradura. Hay que vaciar el canal.")
k.infected("Drowned", (0.6, 0.05, 1.0), yaw=1.0, state="lying", kind="infected_pale")
k.camera("West", (-1.8, 1.5, 0.0), (4.0, 3.0, 5.8), (1.4, 3.0, 2.6), (-2.2, 0.5, -0.4), fov=64)
k.camera("East", (2.2, 1.5, 0.0), (4.0, 3.0, 5.8), (-1.4, 3.0, -2.6), (2.4, 0.5, 0.4), fov=64)
k.leo_hint("LeoDrain", (0.0, 0, -1.6), [
    "Leo: Con tanta agua, esa puerta no se abre.",
    "Leo: Abre la compuerta de desagüe y después registra el gabinete: ahí está la clavija."])
detail.dress(k, -3.7, 3.7, -2.7, 2.7, H, theme="storage", seed=604, extra=6, windows=False)
k.save(REPO + "/levels/tracks/cuarto_drenaje.tscn")
print("cuarto_drenaje ok")
