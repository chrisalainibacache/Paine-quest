import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
T = "res://levels/tracks/%s.tscn"
# Cuarto de drenaje (cap. 2): pasillo del atajo entre la pasarela y el paso bajo nivel (escotilla de una vía), sin puzle. El agua es un charco del fondo.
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
k.infected("Drowned", (0.6, 0.05, 1.0), yaw=1.0, state="lying", kind="infected_pale")
# Don Lucho, guardavías (chaleco naranjo), moribundo junto a la escotilla: entrega balas 9 mm y se levanta a los 8 s (pelea antes de bajar).
# La sala no es segura (sin máquina de escribir): puede haber infectados.
with k.untracked():
    k.dying("Lucho", (2.7, 0.05, -1.1), -2.2, "infected_guardavia", "lying", "lucho",
            ["(Un guardavías de chaleco naranjo, tendido. Se aprieta una pierna.)",
             "Lucho: No baje todavía, niña. Escúcheme.",
             "Lucho: Cuarenta años en la vía. Y me tocó a mí, oiga.",
             "Lucho: Abajo se cortó la luz. Arriba camina algo grande.",
             "Lucho: Usted corra derecho y no mire pa' arriba.",
             "Lucho: En el bolso hay balas. Lléveselas, yo ya no cazo."],
            ["Don Lucho suelta la pierna. Se queda mirando el techo.", "Isabella: «Perdón, don Lucho.»", "Leo: Isabella… se está moviendo."],
            gives_item="ammo_9mm", gives_amount=15, rise_after_s=8, wound_bones=("LeftUpperLeg",))
k.camera("West", (-1.8, 1.5, 0.0), (4.0, 3.0, 5.8), (1.4, 3.0, 2.6), (-2.2, 0.5, -0.4), fov=64)
k.camera("East", (2.2, 1.5, 0.0), (4.0, 3.0, 5.8), (-1.4, 3.0, -2.6), (2.4, 0.5, 0.4), fov=64)
k.leo_hint("LeoDrain", (0.0, 0, -1.2), [
    "Leo: Huele a agua estancada… y a alguien que no alcanzó a salir.",
    "Leo: La escotilla baja al paso. De aquí se abre; de abajo, no."], hide_if="one_way_open:tracks_shortcut_drain")
detail.dress(k, -3.7, 3.7, -2.7, 2.7, H, theme="storage", seed=604, extra=6, windows=False)
k.save(REPO + "/levels/tracks/cuarto_drenaje.tscn")
print("cuarto_drenaje ok")
