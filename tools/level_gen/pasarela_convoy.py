import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
import vertical
T = "res://levels/tracks/%s.tscn"
# Pasarela elevada sobre el convoy (cap. 2): une el galpón de carga con el cuarto de drenaje y abre un retorno al patio.
INTRO = ['Desde la pasarela se ve todo el patio del desvío.']
k = Kit("ConvoyWalkway", "Pasarela del convoy", intro=INTRO, ambience="tracks_night")
k.env((0.04, 0.045, 0.06), (0.38, 0.42, 0.5), 1.0, (0.07, 0.08, 0.1), 0.02)
H = 5.6
k.shell(-10.0, 10.0, -2.0, 2.0, H, floor="gravel", wall="old_bricks_wall", ceiling="concrete_wall", wainscot="rust")
vertical.balcony(k, "Walkway", -9.6, 9.6, -1.6, 1.6, y=2.6, rail_sides="NS", columns=True)
k.door("ToShed", (-9.2, 2.6, 0.0), T % "galpon_carga", "from_walkway", prompt="VOLVER", reach=1.3, marker="GALPÓN DE CARGA")
k.door("ToDrain", (9.2, 2.6, 0.0), T % "cuarto_drenaje", "from_walkway", prompt="SEGUIR", reach=1.3, marker="CUARTO DE DRENAJE")
# Retorno rápido al patio: se abre desde este lado (atajo persistente).
k.door("ToHub", (0.0, 2.6, 1.3), T % "derailed_train", "from_walkway", prompt="VOLVER AL TREN", reach=1.3,
       lock_id="tracks_shortcut_walkway", one_way=True, one_way_origin=True, metal_door=True,
       bolted=("cuarto_drenaje", "El cerrojo está pegado. Por ahí se vuelve al tren.\\nLeo: ¡No hay tiempo! ¡Sigue hasta el fondo!"))
k.spawn("from_shed", (-8.6, 2.65, 0.0), (1, 0))
k.spawn("from_drain", (8.6, 2.65, 0.0), (-1, 0))
k.spawn("from_hub", (0.0, 2.65, 0.0), (0, -1))
k.note("WalkwayNote", (-3.0, 2.61, -1.2), "walkway_note", paper_scale=0.9, kind="crumpled")
k.pickup("WalkwayAmmo", (4.0, 2.6, -1.1), "ammo_9mm", 10)
k.camera("West", (-5.0, 2.8, 0.0), (10.0, 5.6, 3.8), (-1.5, 4.9, 1.7), (-5.5, 2.4, -0.3), fov=62)
k.camera("East", (5.0, 2.8, 0.0), (10.0, 5.6, 3.8), (1.5, 4.9, -1.7), (5.5, 2.4, 0.3), fov=62)
k.leo_hint("LeoWalkway", (-6.0, 2.6, 0.0), [
    "Leo: Desde aquí arriba se ve el patio entero.",
    "Leo: La puerta del medio devuelve al tren. La que sirve es la del fondo.",
    "Leo: Sigue hasta el fondo de la pasarela. Esa puerta baja al drenaje."], hide_if="visited:cuarto_drenaje")
detail.dress(k, -10.0, 10.0, -2.0, 2.0, H, theme="corridor", seed=603, base_y=2.6, windows=False, furniture=False, extinguisher=False, dado=False)
# Ventanales hacia el patio, a la altura de los ojos: el texto dice que desde aquí se ve todo el desvío. (Las ventanas viejas quedaban bajo los pies.)
for i, x in enumerate((-7.0, -2.4, 2.4, 7.0)):
    detail.wall_window(k, "YardPane%d" % i, x, -2.0, "+z", width=2.6, y=4.2, height=1.5)
k.door_frame("FrameShed", -9.55, 0.0, "z", width=1.2, wall_side=1, panel="metal", group="Interactables", base_y=2.6)
k.door_frame("FrameDrain", 9.55, 0.0, "z", width=1.2, wall_side=-1, panel="metal", group="Interactables", base_y=2.6)
k.door_frame("FrameHub", 0.0, 1.62, "x", width=1.2, wall_side=-1, panel="metal", group="Interactables", base_y=2.6)
# «No mires»: recién muerto Salinas, le escriben y algo se da vuelta al fondo. Los infectados de la sala no salen en la escena.
k.live_cue("SceneNoMires", "no_mires", requires=("salinas:muerto",), area=(-9.6, -1.7, -4.8, 1.7), delay=0.2, needs_calm=False)
k.story_beat("StoryNoMires", ["Leo: No lo mires, Isabella. Está esperando que lo mires.", "Isabella: «No miro. No miro.»", "Leo: Sigue hasta el fondo. Esa puerta baja al drenaje."],
             requires_flag="cinematic:no_mires", once_flag="beat:no_mires", play_now=True)   # apenas vuelve la luz
k.way_out([(-8.4, 2.6, 0.0), (8.7, 2.6, 0.0)], "cuarto_drenaje", ["¡Al fondo, Isabella! ¡La puerta del final!", "¡La del medio no! ¡Al fondo!", "¡Por acá, sígueme!"], after_flag="beat:no_mires")
k.stalker_room(keep="Horde0", hold_intro=True)
# Tubos del techo entre los dos focos: con la cámara arriba, el piso de los extremos y del medio quedaba negro y Skull se perdía.
tube = k.emissive((1.0, 0.88, 0.66), 1.4)
for name, x in (("TubeWest", -9.4), ("TubeMid", 0.0), ("TubeEast", 9.4)):
    k.mesh(name, "Lights", (0.7, 0.05, 0.1), tube, (x, 5.56, 0.0))
    k.light(name + "Glow", "Lights", (x, 4.9, 0.0), (1.0, 0.85, 0.62), 0.9, 5.5)
k.save(REPO + "/levels/tracks/pasarela_convoy.tscn")
print("pasarela_convoy ok")
