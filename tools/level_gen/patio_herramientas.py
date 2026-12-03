import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import maestranza_luz  # luz de red: se enciende con el sello verde
import math
# Patio de herramientas (24 x 18, techo 7,2): HUB del capítulo 4. Galpón cubierto con tres portones (A guardia/oficina, B enfermería, C taller),
# el mapa en un archivador y un balcón de mantenimiento a 3,0 m. Puesto sanitario (2 sellos) y portón de maniobras (3 sellos).
k = new_room("HerramientasHub", "Patio de herramientas", 24.0, 18.0, 7.2, wall="old_bricks_wall", wainscot="rust")
me = "patio_herramientas"
link(k, me, "W", -3.0, "maestranza_guardia", prompt="ENTRAR", marker="A · GUARDIA")
link(k, me, "W", 3.0, "maestranza_oficina", prompt="ENTRAR", marker="A · ADMINISTRACIÓN", key="maestranza_llave_oficina", lock_id="maestranza_puerta_oficina",
     locked_text="Administración está cerrada con llave. La de la oficina debe colgar del tablero de llaves de la garita.")
link(k, me, "S", -4.0, "maestranza_enfermeria", prompt="ENTRAR", marker="B · ENFERMERÍA")
link(k, me, "S", -8.0, "maestranza_cuarentena_tomas", prompt="ABRIR", marker="OBSERVACIÓN", lock_id="maestranza_atajo_tomas", one_way=True, origin=False)
link(k, me, "E", 3.0, "maestranza_taller", prompt="ENTRAR", marker="C · TALLER")
link(k, me, "E", -2.5, "maestranza_fosa", prompt="ABRIR", marker="FOSA", lock_id="maestranza_atajo_fosa", one_way=True, origin=False)
link(k, me, "S", 6.0, "maestranza_puesto_sanitario", prompt="ENTRAR", marker="PUESTO SANITARIO", lock_id="maestranza_dos_sellos", requires_flag=True,
     locked_text="Paz (por el citófono): No puedo abrirte desde adentro, Isabella. La esclusa obedece al tablero de sellos: con dos validados se destraba sola.")
link(k, me, "E", -6.5, "patio_maniobras", prompt="SEGUIR", marker="PATIO DE MANIOBRAS", lock_id="maestranza_tres_sellos", requires_flag=True,
     locked_text="El portón del patio de maniobras está bloqueado. Faltan sellos por validar.")
k.label("SignA", "Details", (-11.9, 3.6, 0.0), "A · ADMINISTRACIÓN Y GUARDIA", 30, (0.5, 0.65, 0.9), rot=(0, math.pi / 2, 0))
k.label("SignB", "Details", (-4.0, 3.6, 8.9), "B · ENFERMERÍA Y CUARENTENA", 30, (0.9, 0.4, 0.38), rot=(0, math.pi, 0))
k.label("SignC", "Details", (11.9, 3.6, 3.0), "C · TALLERES", 30, (0.5, 0.8, 0.5), rot=(0, -math.pi / 2, 0))
# Balcón de mantenimiento (3,0 m) al norte, con escalera desde el oeste.
vertical.balcony(k, "Gallery", -4.0, 9.0, -8.8, -7.0, y=3.0, rail_sides="SE", gap=None)
vertical.stairs(k, "GalleryStairs", -9.1, -7.9, "+x", width=1.4, rise=3.0)
k.pickup("GalleryAmmo", (6.0, 3.0, -8.0), "ammo_rifle", 10)
k.container("MapCabinet", (-10.6, 0.0, 7.2), "maestranza_h0_archivador", kind="cabinet", item_ids=("map_maestranza",), counts=(1,), reach=1.4)
k.label("MapCabinetLabel", "Details", (-10.6, 1.9, 8.8), "ARCHIVO", 20, (0.85, 0.8, 0.6), rot=(0, math.pi, 0))
k.block("PlanTable", "Props", (0.0, 0.55, -1.2), (3.2, 1.1, 1.0), "wood")
k.note("YardPlan", (-0.8, 1.14, -1.2), "maestranza_yard_plan", paper_scale=0.7, reach=1.5)
k.note("GateOrder", (0.8, 1.14, -1.2), "maestranza_gate_order", paper_scale=0.7, reach=1.5)
sp = fix(k, "N", 6.0, "SealBoard", "SELLOS · AZUL · ROJO · VERDE", w=2.0, h=1.4, mat="metal")
k.examine("SealPanel", sp, ["Un tablero con tres casillas: AZUL, ROJO y VERDE. Cada sello se valida en su propia ala.",
          "Una placa: «Con dos sellos, acceso al puesto sanitario. Con los tres, portón del patio de maniobras.»"], reach=1.6)
k.infected("Loiterer1", (2.0, 0.05, 1.5), yaw=1.0)
k.infected("Loiterer2", (-5.0, 0.05, 5.5), yaw=-0.7)
k.infected("Mechanic", (4.0, 0.05, 4.5), yaw=2.4, kind="infected_worker")
k.pickup("HubHeal", (-10.6, 0.0, -6.0), "handroll")
hint(k, "LeoHub", (0.0, 0.0, 2.0),
     "Leo mira el archivador y luego los tres portones.",
     "Antes de elegir un portón, registra el archivador.",
     "Registra el archivador para el mapa. Los portones A, B y C llevan a un sello cada uno; el orden da igual.")
cams(k, 3, 2, top=3.0, cam_h=5.6)
finish(k, me, "workshop", 803, base=1.6, extra=26, avoid_rects=[(-9.6, 9.3, -9.0, -6.8), (-1.8, 1.8, -2.0, -0.4)])
