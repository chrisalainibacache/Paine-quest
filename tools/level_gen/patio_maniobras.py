import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
import math
# Patio de maniobras (22 x 16): arena del jefe del patio. Vagones como cobertura (la embestida contra un vagón lo aturde y recibe doble daño).
# Tras vencerlo, la mujer de la chaqueta verde aplaude (applause_scene.gd), el portón de vuelta se reabre y se puede seguir por la vía.
k = new_room("MaestranzaYard", "Patio de maniobras", 22.0, 16.0, 6.5, ambience="tracks_night", floor="gravel", wall="old_bricks_wall", wainscot="rust")
me = "patio_maniobras"
link(k, me, "W", 0.0, "patio_herramientas", prompt="VOLVER", lock_id="maestranza_jefe", requires_flag=True,
     locked_text="El portón se cerró detrás de ti. No hay vuelta atrás mientras el del patio siga en pie.")
k.prop("WagonA", "Props", "train_wagon_half", (-3.0, 0.0, -3.8), rot=(0, 0.0, 0))
k.prop("WagonB", "Props", "train_wagon_half", (1.5, 0.0, 4.2), rot=(0, 0.0, 0))
k.prop("WagonC", "Props", "train_wagon_half_wrecked", (6.5, 0.0, -2.8), rot=(0, math.pi / 2, 0))
for i, (x, z) in enumerate(((-6.5, 5.6), (-6.2, 6.0), (3.5, -6.4), (8.0, 5.8), (9.0, 5.4))):
    k.prop("Barrel%d" % i, "Props", "oil_barrel", (x, 0.0, z), rot=(0, 0.7 * i, 0))
k.prop("Sandbags", "Props", "sandbags", (-8.0, 0.0, -5.6), rot=(0, 0.3, 0))
for i, (x, z) in enumerate(((-6.0, -4.0), (-6.0, 4.0), (3.0, 0.0), (9.0, 0.0))):
    k.prop("ArenaLamp%d" % i, "Lights", "sodium_lamp", (x, k.H - 0.3, z))
k.pickup("ArenaAmmo", (-9.5, 0.0, -6.5), "ammo_9mm", 15)
k.pickup("ArenaShells", (-9.5, 0.0, 6.5), "ammo_shells", 6)
k.pickup("ArenaHeal", (-8.5, 0.0, 2.5), "sushi")
k.infected("Gatekeeper1", (-1.5, 0.05, 6.0), yaw=1.0, state="lying", kind="infected_firefighter")
k.infected("Gatekeeper2", (4.5, 0.05, -6.0), yaw=2.4, state="lying", kind="infected_worker")
# El jefe aparece al fondo cuando Isabella se acerca (barra de vida sin nombre); después, el aplauso.
k.s.node("BossEncounter", "Node3D", ".", position=v3((0.0, 0.0, 0.0)), script=k.s.res("res://levels/kit/boss_encounter.gd", "Script"),
         boss_data=k.s.res("res://data/enemies/skull.tres", "Resource"), spawn_position=v3((8.5, 0.05, 0.5)), trigger_radius="7.0")
k.s.node("Applause", "Node3D", ".", position=v3((0.0, 0.0, 0.0)), script=k.s.res("res://levels/kit/applause_scene.gd", "Script"))
# Portón a la vía (E): se abre solo después del jefe y de haber visto a Paz.
k.block("TrackGate", "Props", (10.8, 1.4, 0.0), (0.3, 2.8, 4.0), "metal", solid=False)
k.label("TrackSign", "Details", (10.6, 3.0, 0.0), "SALIDA A LA VÍA", 26, (0.9, 0.86, 0.7), rot=(0, -math.pi / 2, 0))
k.interact("TrackExit", "chapter_exit", (10.2, 0.0, 0.0), reach="1.5", chapter="4",
    required_flags='PackedStringArray("unlocked:maestranza_jefe", "talked:paz")',
    blocked_text='"El portón a la vía sigue trancado. Hay que terminar con el del patio y ver a Paz en el puesto sanitario antes de partir."',
    question='"¿Seguir por la vía hacia el norte, con Paz y la credencial? No podrás volver a La Maestranza."', accept_text='"SEGUIR"',
    before_lines='PackedStringArray("Paz: Vamos juntas, Isabella. La credencial debería abrir el acceso exterior.", "Leo: Ya están juntas. Sigamos por la vía.")')
hint(k, "LeoYard", (-8.0, 0.0, 0.0),
     "Leo se eriza y mira entre los vagones.",
     "Los vagones sirven de cobertura; no te quedes quieta.",
     "Hiere al jefe con balas y con el entorno: la embestida contra un vagón lo aturde y recibe doble daño.")
cams(k, 2, 1, cam_h=5.8)
finish(k, me, "storage", 813, extra=8, avoid_rects=[(-5.5, -0.5, -5.8, -1.8), (-1.5, 4.0, 2.2, 6.2), (4.5, 8.7, -4.6, -0.6)])
