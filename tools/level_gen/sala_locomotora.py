import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
import vertical
T = "res://levels/tracks/%s.tscn"
# Caseta de combustible del desvío (cap. 2, ala A): sala de recursos con una pasarela de inspección y un compartimento de herramientas.
k = Kit("LocomotiveRoom", "Caseta de combustible", ambience="fire_wreck")
k.env((0.05, 0.03, 0.025), (0.36, 0.3, 0.28), 0.65, (0.12, 0.06, 0.04), 0.03)
H = 4.8   # la pasarela está a 2,1 m: con menos techo Isabella (1,7 m) no cabía arriba
k.shell(-4.5, 4.5, -3.5, 3.5, H, floor="concrete_floor", wall="old_bricks_wall", ceiling="concrete_wall", wainscot="rust")
k.door_frame("ToHub", -4.5, 0.0, "z", width=1.1, wall_side=1, panel="metal")
k.door("ToHub", (-4.1, 0, 0.0), T % "derailed_train", "from_locomotive", prompt="VOLVER", reach=1.3)
k.spawn("from_hub", (-3.6, 0.05, 0.0), (1, 0))
# Pasarela de inspección sobre el muro norte (2,1 m) con escalera desde el oeste.
vertical.balcony(k, "Catwalk", 0.6, 4.3, -3.4, -1.8, y=2.1, rail_sides="SE")
vertical.stairs(k, "CatwalkStairs", -3.1, -2.6, "+x", width=1.3, rise=2.1)
# Sin puzle: la cañería quedó cortada con el choque y el petróleo derramado sigue ardiendo afuera. Sala de recursos.
# El estanque y sus válvulas, que el texto nombraba y no estaban, contra el muro este.
detail.against(k, "FuelTank", "Furniture", "fuel_tank", "-x", 0.4, wainscot=0.04)
k.examine("FuelValves", (2.9, 0, 0.4), ["Las válvulas del estanque, cerradas. Alguien alcanzó a hacerlo.", "Lo que se derramó va a arder hasta acabarse."], reach=1.6)
k.interact("Typewriter", "typewriter", (-1.6, 0.8, 3.15), reach="1.4", with_table="true", rotation=v3((0, math.pi, 0)))   # antes quedaba metida en la escalera
k.note("MaintenanceNote", (2.9, 2.1, -2.6), "loco_driver_report", paper_rot=(0, 0.3, 0), reach=1.4, kind="form", paper_scale=0.8)   # papel visible sobre la pasarela
k.container("ToolCompartment", (2.6, 2.1, -2.7), "cap2_loco_cache", kind="locker", w=0.8, h=1.0, mat="metal", item_ids=("ammo_9mm", "handroll"), counts=(15, 1),
            reach=1.3)
# «Café»: el teniente Salinas descansa aquí con el termo del maquinista. Es la única pausa del capítulo: la sala no trae infectados.
# (En `Interactables`: la foto de la sala es de antes de esta escena y no los trae; ahí se dibujan encima. Sin esto quedaba sentado en el aire.)
k.block("BenchTop", "Interactables", (0.9, 0.455, 3.02), (1.3, 0.045, 0.34), "wood", solid=False)
for _i, _x in enumerate((0.38, 1.42)):
    k.block("BenchLeg%d" % _i, "Interactables", (_x, 0.215, 3.02), (0.06, 0.43, 0.30), "wood", solid=False)
k.block("BenchCol", "Interactables", (0.9, 0.24, 3.02), (1.3, 0.48, 0.34), "wood", visible=False)
k.block("CoffeeBox", "Interactables", (-0.02, 0.21, 3.05), (0.42, 0.42, 0.36), "planks")
k.prop("Termo", "Interactables", "thermos", (-0.10, 0.42, 3.10))
k.prop("Taza", "Interactables", "tin_cup", (0.06, 0.42, 2.98), rot=(0, 0.8, 0))
k.live_cue("SceneCafe", "cafe", area=(-3.2, -1.2, 2.6, 2.6), delay=0.3, reveals=("Interactables/SalinasSentado",))
k.live_person("SalinasSentado", "cafe", "salinas_quieto", "res://assets/characters/salinas/salinas.glb", (0.86, 0.0, 2.95), [
    ["Salinas: La mía tiene siete. Duerme con la luz prendida.", "Isabella: «Paz igual, cuando chica.»"],
    ["Salinas: La llave del galpón quedó en el vagón, con Rojas.", "Salinas: Yo doy la vuelta por afuera. Nos vemos allá."]])
k.camera("West", (-1.8, 1.5, 0.0), (4.6, 3.0, 6.8), (1.6, 3.0, 3.2), (-2.6, 0.5, -0.4), fov=64)
k.camera("East", (2.2, 1.5, 0.0), (4.6, 3.0, 6.8), (-1.8, 3.0, -3.0), (2.6, 0.5, 0.6), fov=64)
k.leo_hint("LeoCatwalk", (-2.6, 0, -1.2), [
    "Leo: Arriba, en la pasarela, hay un compartimento de herramientas.",
    "Leo: Arriba hay un compartimento. Huele a grasa y a pólvora."], hide_if="puzzle:cap2_loco_cache:container_searched")
detail.dress(k, -4.5, 4.5, -3.5, 3.5, H, theme="storage", seed=601, windows=False, furniture=False, extinguisher=False, dado=False)
for i, (x, z) in enumerate(((-3.9, 3.0), (-3.2, 3.05), (-4.05, 2.3))):   # barriles de aceite y petróleo en el rincón
    k.prop("OilBarrel%d" % i, "Props", "oil_barrel", (x, 0, z), rot=(0, i * 1.1, 0))
detail.against(k, "Extinguisher", "Props", "extinguisher", "+x", 1.1, y=0.1, wainscot=0.04)
detail.wall_window(k, "FireWindow", 1.2, 3.5, "-z", width=1.6, y=2.4, height=1.0, glass="window_glow")   # afuera arde el derrame
k.light("FireWindowGlow", "Lights", (1.2, 2.4, 2.9), (1.0, 0.45, 0.15), 1.0, 4.5)
k.save(REPO + "/levels/tracks/sala_locomotora.tscn")
print("sala_locomotora ok")
