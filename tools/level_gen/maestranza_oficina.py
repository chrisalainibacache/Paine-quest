import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mz import *
import math
# Administración (8 x 6, techo 3,6, en L): ala A, sello azul. Archivador (sello de goma), control con código 0427 y validación del parte.
k = new_room("MaestranzaOficina", "Administración", 8.0, 6.0, 3.6, ambience="office", wall="plaster_wall", wainscot="wood")
me = "maestranza_oficina"
link(k, me, "W", 0.5, "patio_herramientas", prompt="VOLVER")
link(k, me, "S", -1.5, "maestranza_guardia", prompt="SEGUIR", marker="GARITA DE GUARDIA")
vertical.block_corner(k, "ArchiveRoom", 1.4, 4.0, -3.0, -0.9, h=3.6, mat="plaster_wall")     # rincón macizo: recorta la planta en L
k.prop("Desk", "Props", "office_desk", (0.8, 0.0, 1.6), rot=(0.0, 0.2, 0.0))
k.prop("Clock", "Props", "wall_clock", (-1.8, 2.0, -2.94))
k.examine("StoppedClock", (-1.8, 0.0, -2.5), ["El reloj de pared se detuvo a las 4:27. La pila no es lo que falló: alguien lo detuvo a propósito.",
          "Un papel pegado debajo: «Hora del cierre administrativo»."], reach=1.5)
k.container("OfficeCabinet", (-3.3, 0.0, -2.6), "maestranza_a2_archivador", kind="drawers", item_ids=("maestranza_sello_goma",), counts=(1,),
            key_item="maestranza_llave_oficina", lock_id="maestranza_archivador_oficina", reach=1.8)
k.label("CabinetLabel", "Details", (-3.3, 1.9, -2.94), "ARCHIVADOR", 18, (0.85, 0.78, 0.6))
k.interact("AdminControl", "code_lock", (2.7, 0.0, -0.4), puzzle=k._puzzle_resource("maestranza_a3_control"), unlock_id='"maestranza_parte_habilitado"',
           solved_text='"El control emite un pitido: el parte de cierre queda habilitado para validarse."', reach="1.4")
k.label("ControlLabel", "Details", (2.7, 1.5, -0.8), "CONTROL ADMINISTRATIVO", 16, (0.85, 0.78, 0.6))
fuse(k, "ValidateParte", (-0.6, 0.0, 0.5), "maestranza_a4_validar", unlock_id="maestranza_sello_azul", required_flag="unlocked:maestranza_parte_habilitado",
     prompt="VALIDAR PARTE", missing="El parte de cierre está sobre el escritorio. Falta el sello de goma para validarlo.",
     solved="Estampas el sello azul sobre el parte. Queda validado: sello azul registrado.",
     blocked="El parte no se puede validar todavía: el control administrativo sigue bloqueado.")
k.pickup("DeskAmmo", (-3.4, 0.0, 2.2), "ammo_9mm", 8)
k.infected("Clerk", (2.4, 0.05, 1.8), yaw=-2.0, kind="infected_worker")
k.infected("NightShift", (0.6, 0.05, -0.3), yaw=0.5, state="lying", kind="infected_pale")
hint(k, "LeoOffice", (-0.8, 0.0, -0.6),
     "Leo mira el reloj detenido y luego el archivador.",
     "La hora del reloj sirve para la cerradura.",
     "Abre el archivador con la llave de la oficina, introduce 0427 en el control y valida el parte con el sello.")
cams(k, 2, 1)
finish(k, me, "office", 804, extra=40, avoid_rects=[(1.2, 4.1, -3.1, -0.8)], fill=10)
