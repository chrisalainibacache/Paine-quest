import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
import vertical
T = "res://levels/tracks/%s.tscn"
# Galpón de carga junto a la vía (cap. 2): sala de recursos; la estiba alta guarda munición. Une el costado del convoy con la pasarela.
k = Kit("CargoShed", "Galpón de carga", ambience="barn")
k.env((0.05, 0.05, 0.065), (0.52, 0.54, 0.62), 1.75, (0.09, 0.095, 0.11), 0.02)
H = 6.2
k.shell(-9.0, 9.0, -3.0, 3.0, H, floor="gravel", wall="rust", ceiling="concrete_wall", wainscot="planks")
k.door_frame("ToConvoy", -9.0, 0.0, "z", width=1.4, wall_side=1, panel="metal")
k.door("ToConvoy", (-8.6, 0, 0.0), T % "convoy_side", "from_shed", prompt="VOLVER", reach=1.3)
k.spawn("from_convoy", (-8.0, 0.05, 0.0), (1, 0))
k.spawn("from_walkway", (7.0, 2.75, -1.9), (-1, 0))
# Entrepiso de estiba (2,7 m) con escalera desde el oeste; arriba, la estiba con munición y la subida a la pasarela.
vertical.balcony(k, "Loft", -2.0, 8.0, -2.9, -0.9, y=2.7, rail_sides="SE", gap=("E", -2.4, -1.4))
vertical.stairs(k, "LoftStairs", -6.5, -1.9, "+x", width=1.3, rise=2.7, fill=True)   # fill: nadie pasa por debajo del tramo alto (E0 / C5)
k.door("ToWalkway", (7.4, 2.7, -1.9), T % "pasarela_convoy", "from_shed", prompt="SUBIR", reach=1.3, marker="PASARELA")
k.container("CargoStock", (5.4, 2.7, -2.5), "cap2_cargo_stock", kind="chest", w=1.1, h=0.8, item_ids=("ammo_shells", "ammo_9mm"), counts=(6, 10), reach=1.3)
k.note("Manifest", (-3.6, 0.91, 2.55), "cargo_manifest", paper_scale=0.8, reach=1.4, kind="form")
k.infected("Stowaway", (3.0, 0.05, 1.5), yaw=2.6)
k.pickup("ShedShells", (6.5, 0.0, 2.2), "ammo_shells", 4)
k.camera("West", (-4.5, 3.0, 0.0), (9.0, 6.0, 5.8), (-1.0, 5.2, 2.7), (-5.0, 0.5, -0.4), fov=62)
k.camera("East", (4.5, 3.0, 0.0), (9.0, 6.0, 5.8), (1.0, 5.2, 2.7), (5.0, 0.8, -0.6), fov=62)
k.leo_hint("LeoCargo", (-6.0, 0, 1.2), [
    "Leo: Lo pesado se guarda alto.",
    "Leo: Lo pesado se guarda alto. Y lo que no quieres que roben."])
# Focos de faena en el muro sur: sin ellos Skull entraba a oscuras y no se distinguía ni a Isabella.
work = k.emissive((1.0, 0.86, 0.62), 1.6)
for name, x, y, z in (("WorkWest", -6.4, 3.3, 2.94), ("WorkMid", 0.2, 3.3, 2.94), ("WorkEast", 6.2, 3.3, 2.94)):
    k.mesh(name + "Lens", "Lights", (0.34, 0.16, 0.05), work, (x, y, z))
    k.mesh(name + "Hood", "Lights", (0.42, 0.05, 0.2), k.s.res(M("metal"), "Material"), (x, y + 0.11, z - 0.06))
    k.light(name, "Lights", (x, y - 0.1, z - 0.75), (1.0, 0.82, 0.58), 1.7, 6.5)
# Carga contra el muro sur. La planilla va sobre un cajón (antes flotaba a 0,9 m del piso).
detail.dress(k, -9.0, 9.0, -3.0, 3.0, H, theme="storage", seed=602, windows=False, furniture=False, extinguisher=False, dado=False)
detail.against(k, "ManifestCrate", "Props", "crate", "-z", -3.6, wainscot=0.04)
detail.against(k, "CrateA", "Props", "crate", "-z", -7.2, wainscot=0.04)
detail.against(k, "CrateB", "Props", "crate", "-z", -6.25, wainscot=0.04)
detail.against(k, "SackPallet", "Props", "sack_pallet", "-z", -4.9, wainscot=0.04)
detail.against(k, "ShelfA", "Props", "shelf_unit", "-z", 0.2, wainscot=0.04)
detail.against(k, "ShelfB", "Props", "shelf_unit", "-z", 1.45, wainscot=0.04)
detail.against(k, "Extinguisher", "Props", "extinguisher", "+x", 1.3, y=0.1, wainscot=0.04)
k.stalker_room(keep="Stowaway", charge=True)
k.save(REPO + "/levels/tracks/galpon_carga.tscn")
print("galpon_carga ok")
