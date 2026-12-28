import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail

k = Kit("OfficeChief", "Oficina del jefe", ambience="office")
k.env((0.018, 0.016, 0.014), (0.32, 0.30, 0.27), 0.52, (0.045, 0.035, 0.025), 0.055)
H = 3.0
# Oficina en L: sala de archivo amplia y brazo de acceso hacia la cabina.
k.shell(-5.0, 5.0, -4.0, 4.0, H, floor="planks", wall="plaster_wall",
        ceiling="concrete_wall", wainscot="wood", walls={"N": "old_bricks_wall"})
# Mostrador, escritorio, archivadores y armario de personal.
k.block("ChiefDeskTop", "Furniture", (-1.5, 0.78, 0.8), (2.8, 0.08, 1.1), "wood")
for i, x in enumerate((-2.65, -0.35)):
    for j, z in enumerate((0.35, 1.25)):
        k.block("DeskLeg%d_%d" % (i, j), "Furniture", (x, 0.38, z), (0.08, 0.76, 0.08), "wood")
k.block("DeskDrawer", "Furniture", (-1.5, 0.59, 0.61), (1.1, 0.3, 0.66), "planks")
# Armario de personal: cuerpo, dos hojas con manijas, cornisa y patas.
WX, WZ = -4.68, -1.4
k.block("Wardrobe", "Furniture", (WX, 1.0, WZ), (0.6, 2.0, 1.2), "wood")
k.block("WardrobeCrown", "Furniture", (WX + 0.02, 2.06, WZ), (0.68, 0.12, 1.3), "planks", solid=False)
for side, dz in (("L", -0.29), ("R", 0.29)):
    k.block("WardrobeDoor" + side, "Furniture", (WX + 0.32, 1.0, WZ + dz), (0.04, 1.8, 0.55), "planks", solid=False)
    k.block("WardrobeHandle" + side, "Furniture", (WX + 0.36, 1.0, WZ + dz * 0.3), (0.05, 0.22, 0.04), "metal", solid=False)
k.block("WardrobeGap", "Furniture", (WX + 0.325, 1.0, WZ), (0.04, 1.8, 0.02), "soot", solid=False)
for row, y in enumerate((0.45, 1.15, 1.85)):
    k.block("ArchiveShelf%d" % row, "Furniture", (3.0, y, -3.7), (2.0, 0.06, 0.5), "wood")
    for col_idx in range(4):
        k.block("ArchiveBox%d_%d" % (row, col_idx), "Furniture",
                (2.25 + col_idx * 0.48, y + 0.19, -3.7), (0.34, 0.32, 0.4), "planks", solid=False)
for i, x in enumerate((1.97, 4.03)):   # costados del estante: antes las tablas flotaban
    k.block("ArchiveSide%d" % i, "Furniture", (x, 1.15, -3.7), (0.06, 2.3, 0.5), "wood")
# Vigas de lado a lado, apoyadas en el cielo.
for i, x in enumerate((-4.4, -2.2, 0.0, 2.2, 4.4)):
    k.block("CeilingBeam%d" % i, "Architecture", (x, 2.93, 0.0), (0.14, 0.14, 8.0), "wood", solid=False)
# Una oficina: el escritorio del jefe con sus cosas y su silla, el archivador, una planta y el afiche. Nada más.
detail.dress(k, -5.0, 5.0, -4.0, 4.0, H, theme="office", seed=504, windows=False, furniture=False, extinguisher=False, dado=False)
k.prop("DeskSet", "Props", "desk_set", (-1.5, 0.82, 0.75), rot=(0, math.pi, 0))
k.prop("DeskPhone", "Props", "desk_phone", (-0.55, 0.82, 0.8), rot=(0, math.pi + 0.3, 0))
k.prop("ChiefChair", "Props", "office_chair", (-2.35, 0, -0.35), rot=(0, 0.5, 0))
detail.against(k, "FilingCabinet0", "Props", "filing_cabinet", "-z", 0.6, wainscot=0.04)
detail.against(k, "FilingCabinet1", "Props", "filing_cabinet", "-z", 1.1, wainscot=0.04)
detail.against(k, "Poster", "Props", "travel_poster", "-z", 3.0, y=1.95)
k.prop("Plant", "Props", "plant_pot", (4.5, 0, 3.5))
# Carteles: solo los que tienen sentido (sobre el archivo y sobre cada puerta), girados hacia el interior.
k.wall_label("ArchiveSign", "Signs", (3.0, 2.55, -3.98), "ARCHIVO", 30, (0.86, 0.78, 0.55), "+z")
k.wall_label("StationSign", "Signs", (-0.2, 2.65, 3.98), "ESTACIÓN DE PAINE", 30, (0.86, 0.78, 0.55), "-z")
# Iluminación cálida de escritorio y luz fría de emergencia.
k.light("DeskLight", "Lights", (-1.5, 1.9, 0.8), (1.0, 0.72, 0.42), 1.25, 4.8)
k.light("ArchiveLight", "Lights", (3.2, 2.5, -3.1), (0.6, 0.72, 1.0), 0.75, 4.0, flicker=True)
k.light("HallLight", "Lights", (3.8, 2.5, 1.5), (1.0, 0.55, 0.28), 0.9, 4.2)
k.light("EmergencyLight", "Lights", (-4.2, 2.4, -1.4), (0.65, 0.08, 0.05), 0.6, 3.5, flicker=True)
# Puertas del hub: tres alas; todas con rutas de regreso.
k.door_frame("ToTicketOffice", -2.0, 4.0, "x", width=1.1, wall_side=-1, sign="BOLETERÍA")
k.door_frame("ToSignalCabin", 5.0, 0.0, "z", width=1.1, wall_side=-1, sign="CABINA")
k.door_frame("ToMachineRoom", 0.0, -4.0, "x", width=1.1, wall_side=1, sign="MÁQUINAS")
k.door("door_boleteria_oficina", (-2.0, 0, 3.6), "res://levels/station/ticket_office.tscn", "from_office")
k.door("door_oficina_cabina", (4.6, 0, 0.0), "res://levels/station/cabina_senales.tscn", "from_office")
k.door("door_oficina_maquinas", (0.0, 0, -3.6), "res://levels/station/sala_maquinas.tscn", "from_office")
# Marcadores de aparición; las cámaras cubren las entradas.
k.spawn("from_ticket_office", (-2.0, 0.05, 3.0), (0, -1))
k.spawn("from_signal_cabin", (4.0, 0.05, 0.0), (-1, 0))
k.spawn("from_machine_room", (0.0, 0.05, -3.0), (0, 1))
k.spawn("start", (-4.0, 0.05, 1.0), (1, 0))
# Ropero del personal: un vendaje en el abrigo del jefe.
k.container("StaffWardrobe", (-4.0, 0, -1.4), "station_office_coat",
            item_ids=("handroll",), counts=(1,), reach=1.3)
# El mapa va en el estante; el cajón del escritorio del jefe guarda munición (sin llave).
k.container("Archive", (3.0, 0, -3.25), "station_office_shelf",
            item_ids=("map_station",), counts=(1,), reach=1.3)
k.container("ChiefDeskDrawer", (-1.5, 0, 0.1), "station_office_archive",
            item_ids=("ammo_9mm", "ammo_shells"), counts=(12, 4), reach=1.2)
k.reserve((-0.5, 0.95, 0.7))   # aquí estaba el inventario de fusibles
# La sangre cuenta una sola cosa: Raúl entró mordido por la boletería y se encerró en el baño personal.
k.decal("RaulDrag", "blood_footprints", (-3.2, 0.014, 2.7), (1.9, 0.85), "up", rot=math.pi - 0.25)
k.decal("RaulPool", "blood_pool", (-4.45, 0.015, 2.3), 0.7, "up", rot=0.5)
k.decal("RaulHand", "blood_handprint", (-2.95, 1.2, 3.955), 0.3, "-z", rot=0.4)
k.decal("DampDoor", "damp_stain", (3.6, 0.014, 0.4), 1.2, "up", rot=1.5, opacity=0.65)
# Cuatro cámaras prerenderizadas; zonas solapadas para los spawns y el recorrido.
k.camera("Desk", (-2.5, 1.5, 0.8), (6.0, 3.0, 5.5), (0.5, 3.0, 4.8), (-2.2, 0.5, 0.2), fov=62)
k.camera("Archive", (1.8, 1.5, -2.4), (6.0, 3.0, 5.5), (-1.0, 3.0, 1.5), (3.2, 0.5, -3.1), fov=62)
k.camera("Wing", (3.6, 1.5, 1.5), (5.0, 3.0, 5.5), (1.0, 3.0, 3.8), (4.2, 0.5, -0.2), fov=62)
k.camera("Entry", (-4.0, 1.5, 1.0), (5.5, 3.0, 5.5), (0.8, 3.0, 4.0), (-4.0, 0.5, 0.5), fov=62)
RAUL_LINES = ['(Una respiración al otro lado. Una frente se apoya en la puerta.)', 'Raúl: No abra, mijita. Me mordieron en el andén. Ya tengo el frío.', 'Raúl: No viene ningún tren. Cerraron la línea en Buin.', 'Raúl: La llave de la reja está en el cajón de mi mesa. En la bodega.', 'Raúl: Con don Héctor adentro. No le mire la cara. Dispárele no más.', 'Raúl: A las cuatro pasan los militares por los mordidos. Los espero.', 'Raúl: Usted váyase por la vía. Y no se dé vuelta.', 'Isabella: «Gracias, don Raúl.»']
# Si llega con la llave ya en el bolso (Héctor quedó atrás), no la manda a buscarla.
RAUL_WITH_KEY = RAUL_LINES[:3] + ['Raúl: ¿Encontró la llave de la reja? Entonces ya vio a don Héctor.', 'Raúl: Cuarenta años cuidando esa bodega. Perdónelo.'] + RAUL_LINES[5:]
RAUL_REPEAT = ['(Nadie contesta. La respiración ya no lleva el ritmo.)']
# Raúl, mordido, habla a través de la puerta del baño personal (marco dibujado en vivo: no cambia el fondo).
with k.untracked():
    k.door_frame("BanoPersonal", -5.0, 2.3, "z", width=1.0, wall_side=1, panel="planks", group="Interactables")
    k.label("BanoPersonalSign", "Interactables", (-4.94, 2.05, 2.3), "BAÑO PERSONAL", 14, (0.86, 0.78, 0.55), rot=(0, math.pi / 2, 0))
    k.interact("RaulDoor", "voice_door", (-4.55, 0, 2.3), reach="1.4", prompt='"LLAMAR"', sets_flag='"talked:raul"',
        lines="PackedStringArray(" + ", ".join('"' + l + '"' for l in RAUL_LINES) + ")",
        repeat_lines="PackedStringArray(" + ", ".join('"' + l + '"' for l in RAUL_REPEAT) + ")",
        known_item='"gate_key"', known_lines="PackedStringArray(" + ", ".join('"' + l + '"' for l in RAUL_WITH_KEY) + ")")
k.leo_hint("LeoRaul", (-4.2, 0, 2.0), ["Leo: Ahí adentro hay alguien. Vivo. Todavía.", "Leo: Ahí adentro hay alguien vivo. Toca despacio."], hide_if="talked:raul")
k.story_beat('StoryPaz1', ["El teléfono vibra. Paz, 23:52.", "Paz: «¿Ya estás arriba del tren? En Alameda se cortó la luz.»", "Paz: «Hay militares en la puerta. No dejan salir a nadie.»", "Le escribo: «No hay ningún tren.» Una raya de señal. No sale.", "Leo: Va a llegar. Lo que importa siempre encuentra el camino."], requires_flag='found:pistol', once_flag='beat:paz_1', phone=True)
# Hernán (overol de trabajo gris-verde, foto en la mano): escena de encuentro E2 (docs/PLAN_ENCUENTROS.md). Con la pistola ya encontrada, al
# pisar la franja sur de la mitad oeste (frente al escritorio) entra por la puerta de la cabina: queda DETRÁS de la cámara Cam1 (cameras.json), así que solo se oye. Pide
# «¡No dispare!», cuenta lo de su señora y sale al trote por donde vino; luego Raúl tose tras la puerta del baño (en cuadro, a la izquierda).
# Zona de disparo y marca de Isabella caen solo en Cam1 (no hay corte de cámara). Si StoryPaz1 suena al entrar, la escena espera a que termine.
# Una sola vez (met:hernan). Su cadáver aparece en derailed_train (T72). La sala no tiene infectados.
k.flag_zone("ZoneHernan", (-2.35, 1.0, 2.5), (2.3, 2.0, 1.8), "zone:hernan_office", requires_flag="found:pistol")   # sin pistola no se marca: si no, al volver él entraba encima de Isabella
k.encounter(
    "Hernan", "hernan", "prisoner",
    entry_path=[(4.5, 0.05, -0.4), (3.2, 0.05, 0.8), (0.6, 0.05, 2.1), (-1.4, 0.05, 1.95)],
    isabella_mark=(-2.9, 0.05, 3.0),
    door_pos=(4.85, 1.0, 0.0),
    lines=["Hernán: ¡No dispare! Estoy vivo.", "Hernán: Busco a mi señora. Abrigo rojo. Venía en el 6:30.",
           "Hernán: En Buin juntan a la gente en el andén. Ella no estaba.", "Isabella: «Yo no la he visto.»",
           "Hernán: Yo vine por el camino. Así que está en la vía.", "Hernán: Viva.", "Hernán: Le anoté mi número ahí, en la mesa. Si la ve, me llama."],   # por la vía habría pasado al lado de ella
    seconds=[1.1, 1.9, 2.0, 1.1, 1.8, 0.6, 1.9],
    actor_cues=["hands_up;look=player", "show_object@1;look=player", "head_shake;fist@0;look_down", "look=player", "hand_chest@1;look=player",
                "look_back@1", "look=player"],
    isabella_cues=["shrink;look=actor", "look=actor", "look=actor", "head_shake;look=actor", "", "step_forward", "look=actor"],
    arrive_cue="hand_chest@1;look_down",
    walk_speed=1.4, exit_clip="Jog_Fwd", exit_speed=2.4,
    cloth={"Orange": (0.28, 0.36, 0.25)}, photo=True,
    after_sfx="hurt", after_pos=(-5.0, 1.2, 2.3), after_delay=1.2, after_pitch=1.55, after_db=-9.0,
    requires_flag="found:pistol", trigger_flag="zone:hernan_office", skip_if_flag="seen:hernan_runs", once_flag="met:hernan", delay=1.0,
    reel="hernan")   # la escena de verdad: tools/cinematics/escenas/hernan.py
k.save(REPO + "/levels/station/oficina_jefe.tscn")
print("oficina_jefe ok")
