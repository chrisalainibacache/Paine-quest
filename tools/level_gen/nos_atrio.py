import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mz
from mz import *
import math
mz.M = "res://levels/centro_nos/%s.tscn"
D = "centro_nos"
# Atrio de recepción (18 x 14, techo 7,0): HUB. Paz espera aquí. Mapa, panel de las tres llaves y puerta al preaislamiento.
k = new_room("NosAtrio", "Atrio de recepción", 18.0, 14.0, 7.0, ambience="office", floor="tiles_wall", wall="plaster_wall", wainscot="wood")
me = "nos_atrio"
k.spawn("start", (0.0, 0.05, 5.0), (0, -1))
link(k, me, "W", -3.0, "nos_laboratorio_humedo", prompt="ENTRAR", marker="A · INVESTIGACIÓN")
link(k, me, "S", -4.0, "nos_enfermeria", prompt="ENTRAR", marker="B · ATENCIÓN")
link(k, me, "E", 3.0, "nos_celdas", prompt="ENTRAR", marker="C · CONTENCIÓN")
link(k, me, "E", -4.0, "nos_pasillo_tecnico", prompt="ENTRAR", marker="PASILLO TÉCNICO")
link(k, me, "S", 5.0, "nos_mortuorio", prompt="ABRIR", lock_id="nos_atajo_mortuorio", one_way=True, origin=False)
link(k, me, "N", 0.0, "nos_preaislamiento", prompt="SEGUIR", marker="PREAISLAMIENTO", lock_id="nos_tres_llaves", requires_flag=True,
     locked_text="La puerta del preaislamiento no responde. El panel pide las tres autorizaciones.")
k.block("Counter", "Props", (3.5, 0.55, -1.2), (5.0, 1.1, 1.0), "wood")
k.note("PlanoCentro", (2.2, 1.14, -1.2), "nos_plano_centro", paper_scale=0.7)
k.note("CintaFinalPaz", (4.8, 1.14, -1.2), "nos_cinta_final_paz", paper_scale=0.65, required_flag="unlocked:nos_tres_llaves",
       locked_text="Paz tiene una grabadora en la mano. La guarda cuando me ve.")
k.container("MapCabinet", (6.6, 0.0, -2.4), "nos_h0_mapa", item_ids=("map_nos",), counts=(1,), reach=1.4)
k.block("MapCabinetBody", "Props", (7.3, 0.95, -2.9), (1.2, 1.9, 0.6), "iron_green")
k.label("DirectorySign", "Details", (-4.5, 3.0, -6.9), "DIRECTORIO · A INVESTIGACIÓN · B ATENCIÓN · C CONTENCIÓN", 22, (0.9, 0.86, 0.7))
p = fix(k, "N", 4.0, "KeysPanel", "AUTORIZACIÓN · A · B · C", w=2.2, h=2.2, mat="metal")
fuse(k, "KeysPanel", p, "nos_h1_panel_tres_llaves", unlock_id="nos_tres_llaves", prompt="INSTALAR LLAVES", reach=1.5,
     missing="Tres alojamientos: INVESTIGACIÓN, ATENCIÓN y CONTENCIÓN. Faltan llaves de paso.",
     solved="Los tres circuitos están autorizados. Preaislamiento queda habilitado.")
# Paz espera en el atrio, tras el vidrio de la cabina de recepción (cristal + mesón).
k.mesh("ReceptionGlass", "Props", (2.4, 1.4, 0.04), k.s.res("res://levels/kit/materials/window_glow.tres", "Material"), (-3.5, 1.6, 1.0))
k.block("ReceptionDesk", "Props", (-3.5, 0.55, 1.35), (2.6, 1.1, 0.6), "wood")
k.label("ReceptionSign", "Details", (-3.5, 2.55, 1.0), "RECEPCIÓN", 24, (0.9, 0.86, 0.7))
FLAGS = 'PackedStringArray("puzzle:nos_a2_cajon_custodia:container_searched", "puzzle:nos_b3_armario_termico:container_searched", "puzzle:nos_c2_armario_modulos:container_searched")'
k.interact("Paz", "state_talk", (-3.5, 0.0, 2.2), reach="1.8", prompt='"HABLAR CON PAZ"', count_flags=FLAGS,
    lines_0='PackedStringArray("Paz: No pensé que ibas a encontrar este lugar. Yo tampoco sabía lo que había detrás de esas puertas.", "Paz: Isabella, el panel pide tres llaves de paso: A, B y C. Cada jefe de ala guardaba la suya en su propio mueble: el archivo, la cámara fría y el control de contención. Tráelas y yo te hablo desde la cinta.")',
    lines_1='PackedStringArray("Paz: Una llave de paso ya es tuya. Faltan dos. No te apures; revisa bien cada ala.")',
    lines_2='PackedStringArray("Paz: Ya casi está. Ojalá pudiera decirte que al otro lado termina todo.")',
    lines_3='PackedStringArray("Paz: Las tres. Llévalas al panel del muro norte, Isabella… y ten cuidado.")',
    hint_flags=FLAGS,
    hints='PackedStringArray("Paz: Investigación: el archivo clínico se abre con la llave del tablero del laboratorio. La llave de paso A está en el cajón de custodia.", "Paz: Atención: todo lo importante lo guardaban en frío. La llave de paso B está en el armario térmico de la cámara frigorífica.", "Paz: Contención: el armario de módulos del control tiene la llave de paso C. La llave de celda la dejaron en la galería.")')
loft(k, 3.2, side="W", depth=1.7, slab=2.2, name="Gallery")
k.pickup("GalleryAmmo", (-8.0, 3.2, -6.1), "ammo_9mm", 12)
foe(k, "Resident1", "infected_pale", "lying", 1); foe(k, "Resident2", None, "feeding", 2)
hint(k, "LeoAtrium", (0.0, 0.0, 2.0), "Leo se sienta junto al archivador del mostrador y mira el plano.", "Este lugar tiene más de una salida.",
     "Registra el archivador para obtener el plano. Las tres llaves de paso van al panel del muro norte.")
cams(k, 3, 2, top=3.2, cam_h=5.6)
finish(k, me, "office", 901, extra=22, dir=D, base=1.4)
