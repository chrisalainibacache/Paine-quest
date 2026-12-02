import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
T = "res://levels/tracks/%s.tscn"
# Casa de cambios: sala segura con máquina de escribir, la nota del
# maquinista y la salida a la vía hacia Santiago (fin del capítulo 2).
k = Kit("SwitchHouse", "Casa de cambios", ambience="switch_house")
k.env((0.03, 0.03, 0.035), (0.4, 0.38, 0.35), 0.8, (0.06, 0.055, 0.05), 0.04)
X0, X1, Z0, Z1, H = -3.0, 3.0, -2.5, 2.5, 2.8
k.shell(X0, X1, Z0, Z1, H, floor="planks", wall="bricks_wall", ceiling="concrete_wall", wainscot="wood")
k.door_frame("ToUnderpass", X0, 0.0, "z", width=1.0, wall_side=1, panel="planks")
k.door_frame("ToTracks", X1, 0.6, "z", width=1.1, wall_side=-1, panel="metal")
k.label("ExitSign", "Details", (2.96, 2.4, 0.6), "VÍA NORTE · SANTIAGO", 30, (0.85, 0.82, 0.7), rot=(0, -math.pi / 2, 0))
# Bastidor de palancas de cambios (muro norte).
k.block("LeverFrame", "Details", (0.0, 0.45, -2.2), (3.6, 0.9, 0.4), "metal")
for i in range(8):
    color = "train_red" if i % 2 == 0 else "train_cream"
    k.block("Lever%d" % i, "Details", (-1.5 + i * 0.43, 1.25, -2.15), (0.07, 0.8, 0.07), color, solid=False, rot=(0.25 if i % 3 else -0.25, 0, 0))
k.block("TrackDiagram", "Details", (0.0, 1.95, -2.48), (2.4, 0.6, 0.03), "wood", solid=False)
k.prop("Desk", "Props", "typewriter_desk", (2.5, 0, -1.4), rot=(0, -math.pi / 2, 0))
k.block("Cot", "Props", (-2.2, 0.3, 1.6), (1.4, 0.3, 0.7), "seat_fabric")
k.block("CotLegs", "Props", (-2.2, 0.08, 1.6), (1.3, 0.16, 0.6), "metal", solid=False)
k.light("Lamp", "Lights", (0.0, 2.4, 0.0), (1.0, 0.8, 0.55), 1.0, 6.0, flicker=True)
k.mesh("Bulb", "Lights", (0.1, 0.14, 0.1), k.emissive((1.0, 0.85, 0.6), 1.2), (0.0, H - 0.15, 0.0))
k.decal("HandCot", "blood_handprint", (-2.98, 1.0, 1.4), 0.38, "+x", rot=0.2)
k.decal("PoolCot", "blood_pool", (-1.6, 0.012, 1.4), 1.0, "up")
k.decal("Debris", "debris", (1.0, 0.013, 1.5), 1.2, "up")
# Interactuables.
k.door("ToUnderpass", (-2.6, 0, 0.0), T % "underpass", "from_switch", reach=1.3)
k.interact("Typewriter", "typewriter", (2.15, 0.8, -1.4), reach="1.4")
k.storage_chest("StorageChest", (0.0, 0.45, 1.8))
k.note("EngineerNote", (-1.6, 0.47, 1.6), "engineer_note", paper_rot=(0, 0.4, 0), paper_scale=0.7, reach=1.4)
k.pickup("Shells", (1.4, 0.0, 2.1), "ammo_shells", 6, rot=(0, 0.5, 0))
k.pickup("Handroll", (2.5, 0.77, -1.0), "handroll", rot=(0, 0.3, 0))
# Cambio de vías: la clavija del drenaje encaja en el bastidor (necesita la energía del galpón) y recién entonces las tres palancas
# (desvío, freno, norte, en el orden del plano) mueven las agujas y destraban la reja de la vía.
k.lever_sequence("SwitchSequence", (0.0, 0, -1.7), "cap2_signal_levers", reach=1.6)
for lever_id, x in (("desvio", -1.2), ("freno", 0.0), ("norte", 1.2)):
    k.lever("Switch" + lever_id.capitalize(), (x, 0, -1.9), "cap2_signal_levers", lever_id, unlock_id="tracks_line", reach=1.2,
            required_flag="unlocked:tracks_pin", blocked_text="Sin la clavija, el bastidor gira en falso.",
            solved_text="Las agujas se mueven afuera con un golpe seco. La reja de la vía se destraba.")
k.interact("SignalSocket", "fuse_box", (1.9, 0, -1.3), puzzle=k._puzzle_resource("cap2_signal_socket"), reach="1.4", unlock_id='"tracks_pin"',
           fuse_item=k.s.res(ITEM("signal_pin"), "Resource"), required_flag='"unlocked:tracks_power"',
           blocked_text='"El bastidor no tiene energía. El motor de las agujas está muerto."',
           missing_text='"A la palanca NORTE le falta su clavija."',
           solved_text='"La clavija entra hasta el fondo. La palanca NORTE ya tiene de dónde agarrar."')
# La energía del galpón se ve aquí: un foco sobre el bastidor que se enciende con la bandera.
power = k.flag_toggle("PowerLamp", "unlocked:tracks_power", visible_when_set=True)
k.mesh("PowerBulb", power, (0.5, 0.08, 0.14), k.emissive((1.0, 0.85, 0.55), 1.6), (0.0, 2.5, -2.0))
k.s.node("PowerLight", "OmniLight3D", power, position=v3((0.0, 2.3, -1.6)), script=k.s.res("res://levels/kit/flag_light.gd", "Script"),
         light_color=col((1.0, 0.85, 0.55)), light_energy="0.0", omni_range="4.5", required_flag='"unlocked:tracks_power"', on_energy="1.1")
k.note("SwitchPlan", (-2.2, 0.9, -1.3), "switch_plan", paper_scale=0.7, reach=1.4)
k.interact("TrackExit", "chapter_exit", (2.6, 0, 0.6), reach="1.3", chapter="2",
           required_flags='PackedStringArray("unlocked:tracks_fire_out", "unlocked:tracks_power", "unlocked:tracks_pin", "unlocked:tracks_line")',
           blocked_text='"La reja de la vía no se mueve: está enclavada al cambio. Y allá al fondo, el túnel sigue ardiendo."',
           question='"Afuera, la vía sigue hacia el norte, hacia Santiago. Empieza a aclarar.\\n¿Seguir caminando con Leo?"')
k.infected("Engineer", (-2.0, 0.36, 1.6), yaw=1.57, state="corpse", kind="infected_worker")
# Cámaras.
k.camera("West", (-1.5, 1.4, 0.0), (3.0, 2.8, 5.0), (2.6, 2.5, 2.1), (-2.4, 0.4, -0.6), fov=64)
k.camera("East", (1.5, 1.4, 0.0), (3.0, 2.8, 5.0), (-2.6, 2.5, -2.1), (2.4, 0.4, 0.8), fov=64)
k.spawn("from_underpass", (-2.1, 0.05, 0.0), (1, 0))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoDawn', (2.0, 0, 0.6), ['Leo: Ya casi amanece, Isabella.', 'Leo: Después de esa reja no hay vuelta atrás.', 'Leo: Guarda en la máquina de escribir antes de salir.'])
k.leo_hint('LeoSwitch', (0.0, 0, -1.2), ['Leo: La palanca del norte está coja. Y el motor, dormido.', 'Leo: Hace falta energía del galpón y la clavija del drenaje. Después: desvío, freno, norte.'], hide_if='unlocked:tracks_line')
detail.dress(k, -2.7, 2.7, -2.2, 2.2, H, theme="storage", seed=620, extra=0, avoid=[(0.0, 1.8, 1.3), (-0.6, 2.1, 1.3), (-1.2, -1.9, 1.3)])
k.save(REPO + "/levels/tracks/switch_house.tscn")
print("switch house ok")
