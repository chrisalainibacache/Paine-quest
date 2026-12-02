import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Sala de aislamiento (22 x 14, techo 7,5): ARENA DEL JEFE FINAL. Rosa en tres fases (final_boss.gd). Tres palancas de compuerta hieren a la criatura (una vez cada una).
k = new_room("NosAislamiento", "Sala de aislamiento", 22.0, 14.0, 7.5, ambience="military", floor="tiles_wall", wall="tiles_wall", wainscot="metal")
me = "nos_sala_aislamiento"
link(k, me, "S", 0.0, "nos_preaislamiento", prompt="VOLVER", lock_id="nos_jefe", requires_flag=True,
     locked_text="La compuerta se cerró a tus espaldas. No se abre mientras la pelea siga en pie.")
# Celdas a lo largo del muro norte (barrotes no sólidos para no cortar la pelea) y cobertura industrial a los lados.
for i in range(5):
    k.block("Cell%d" % i, "Props", (-8.0 + i * 4.0, 1.4, -6.2), (3.0, 2.8, 0.1), "metal", solid=False)
    k.block("CellBack%d" % i, "Props", (-8.0 + i * 4.0, 1.4, -6.9), (3.2, 2.8, 0.2), "iron_green")
for i, (x, z) in enumerate(((-6.0, 1.5), (6.0, 1.5), (-6.0, -2.0), (6.0, -2.0))):
    k.block("Pillar%d" % i, "Props", (x, 1.4, z), (1.2, 2.8, 1.2), "concrete_wall")
for i, (x, z) in enumerate(((-9.0, 3.5), (9.0, 3.5), (-9.0, -1.0))):
    k.prop("Crate%d" % i, "Props", "crate", (x, 0.0, z), rot=(0, 0.4 * i, 0))
k.label("CellSign", "Details", (0.0, 4.0, -6.8), "AISLAMIENTO", 40, (0.9, 0.5, 0.45))
# Sala de control integrada: tres palancas de compuerta en el muro este.
for i, z in enumerate((-3.5, 0.0, 3.5)):
    p = fix(k, "E", z, "Gate%d" % i, "COMPUERTA %d" % (i + 1), w=1.4, h=1.8, mat="metal")
    k.interact("GateLever%d" % i, "boss_hazard", p, damage="18", reach="1.4")
k.s.node("Lights", "Node3D", ".")
k.s.node("PhaseLight", "OmniLight3D", "Lights", position=v3((0.0, 5.0, 0.0)), light_color=col((1.0, 0.1, 0.08)), light_energy="0.0", omni_range="22.0")
k.s.node("BossEncounter", "Node3D", ".", position=v3((0.0, 0.0, 0.0)), script=k.s.res("res://levels/kit/boss_encounter.gd", "Script"),
         boss_data=k.s.res("res://data/enemies/rosa_skull.tres", "Resource"), spawn_position=v3((0.0, 0.05, -3.0)), trigger_radius="0.01", done_flag='"unlocked:nos_jefe_derrotado"')
k.s.node("FinalBoss", "Node3D", ".", position=v3((0.0, 0.0, 0.0)), script=k.s.res("res://levels/kit/final_boss.gd", "Script"), trigger_radius="4.5")
k.interact("Exit", "chapter_exit", (0.0, 0.0, -5.0), reach="1.6", chapter="5", accept_text='"SALIR"',
    required_flags='PackedStringArray("unlocked:nos_jefe_derrotado")',
    blocked_text='"La compuerta de salida está bloqueada mientras la sala no esté en calma."',
    question='"Terminó. ¿Salir del Centro?"',
    before_lines='PackedStringArray("Paz (radio): Isabella… ¿me oyes? Sal de ahí. Estoy en el atrio. Vamos a salir juntas.")')
hint(k, "LeoFinal", (0.0, 0.0, 4.5), "Leo se mantiene junto a Isabella; eriza el lomo cuando oye el tarareo.", "Todavía queda algo de ella ahí.",
     "Mantén distancia en la primera fase. Si leíste la lista, puedes cortar el gas. Usa las compuertas del muro este para herirla.")
cams(k, 2, 1, cam_h=6.4)
finish(k, me, "storage", 927, extra=10, fill=0, windows=False, dir=D)
