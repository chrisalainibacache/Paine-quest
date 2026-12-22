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
k.block("DeskDrawer", "Furniture", (-1.5, 0.55, 0.55), (1.1, 0.3, 0.72), "planks")
# Armario de personal: cuerpo, dos hojas con manijas, cornisa y patas.
WX, WZ = -4.25, -1.4
k.block("Wardrobe", "Furniture", (WX, 1.0, WZ), (1.1, 2.0, 0.65), "wood")
k.block("WardrobeCrown", "Furniture", (WX + 0.04, 2.06, WZ), (1.24, 0.12, 0.76), "planks", solid=False)
for side, dz in (("L", -0.27), ("R", 0.27)):
    k.block("WardrobeDoor" + side, "Furniture", (WX + 0.57, 1.0, WZ + dz), (0.04, 1.8, 0.5), "planks", solid=False)
    k.block("WardrobeHandle" + side, "Furniture", (WX + 0.61, 1.0, WZ + dz * 0.3), (0.05, 0.22, 0.04), "metal", solid=False)
k.block("WardrobeGap", "Furniture", (WX + 0.575, 1.0, WZ), (0.04, 1.8, 0.02), "soot", solid=False)
for fz in (-0.28, 0.28):
    k.block("WardrobeFoot%d" % (fz > 0), "Furniture", (WX + 0.45, 0.04, WZ + fz), (0.1, 0.08, 0.1), "wood", solid=False)
for row, y in enumerate((0.45, 1.15, 1.85)):
    k.block("ArchiveShelf%d" % row, "Furniture", (3.0, y, -3.55), (2.0, 0.06, 0.5), "wood")
    for col_idx in range(4):
        k.block("ArchiveBox%d_%d" % (row, col_idx), "Furniture",
                (2.25 + col_idx * 0.48, y + 0.18, -3.55), (0.34, 0.32, 0.4), "planks", solid=False)
# Cableado, tubos, vigas y lámparas: arquitectura con capas, no una caja vacía.
for i, x in enumerate((-4.4, -2.2, 0.0, 2.2, 4.4)):
    k.block("CeilingBeam%d" % i, "Architecture", (x, 2.82, 0.0), (0.12, 0.12, 7.4), "rust", solid=False)
for i, z in enumerate((-3.3, -2.7, 2.7, 3.3)):
    k.block("Cable%d" % i, "Architecture", (0.0, 2.65, z), (9.2, 0.045, 0.045), "metal", solid=False)
for i, x in enumerate((-3.8, -1.0, 1.8, 4.0)):
    k.block("Pipe%d" % i, "Architecture", (x, 2.45, 3.45), (0.08, 0.08, 0.9), "rust", solid=False)
# Props de estación: más de 40 instancias y al menos 14 familias distintas.
# Pasada oficial de detalle de oficina; los objetos narrativos quedan protegidos por avoid.
detail.dress(k, -4.7, 4.7, -3.7, 3.7, H, theme="office", seed=504,
             avoid=[(-1.5, 0.8, 1.3), (-4.25, -1.4, 1.2), (3.0, -3.55, 1.2),
                    (-2.0, 3.6, 0.9), (4.6, 0.0, 0.9), (0.0, -3.6, 0.9),
                    (-4.2, -1.4, 1.0), (3.0, -3.25, 1.0)])
own_props = [
    ("ArchiveCrate", "crate", (-3.8, 0.0, -3.0)),
    ("Plant", "plant_pot", (-3.6, 0.0, 2.2)),
    ("Poster", "travel_poster", (-4.3, 1.5, 3.82)),
]
for prop_name, scene_name, prop_pos in own_props:
    k.prop(prop_name, "Props", scene_name, prop_pos)
# Carteles: solo los que tienen sentido (sobre el archivo y sobre cada puerta), girados hacia el interior.
k.wall_label("ArchiveSign", "Signs", (3.0, 2.55, -3.82), "ARCHIVO", 30, (0.86, 0.78, 0.55), "+z")
k.wall_label("StationSign", "Signs", (-0.2, 2.65, 3.82), "ESTACIÓN DE PAINE", 30, (0.86, 0.78, 0.55), "-z")
# Iluminación cálida de escritorio y luz fría de emergencia.
k.light("DeskLight", "Lights", (-1.5, 1.9, 0.8), (1.0, 0.72, 0.42), 1.25, 4.8)
k.light("ArchiveLight", "Lights", (3.2, 2.5, -3.1), (0.6, 0.72, 1.0), 0.75, 4.0, flicker=True)
k.light("HallLight", "Lights", (3.8, 2.5, 1.5), (1.0, 0.55, 0.28), 0.9, 4.2)
k.light("EmergencyLight", "Lights", (-4.2, 2.4, -1.4), (0.65, 0.08, 0.05), 0.6, 3.5, flicker=True)
# Puertas del hub: tres alas; todas con rutas de regreso.
k.door_frame("ToTicketOffice", -2.0, 3.85, "x", width=1.1, wall_side=-1, sign="BOLETERÍA")
k.door_frame("ToSignalCabin", 4.85, 0.0, "z", width=1.1, wall_side=-1, sign="CABINA")
k.door_frame("ToMachineRoom", 0.0, -3.85, "x", width=1.1, wall_side=1, sign="MÁQUINAS")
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
# Decals: 16 manchas y señales de desgaste con causas visibles.
for i, (x, z, size, seed) in enumerate([
    (-4.2, 2.2, 1.1, 0.2), (-3.2, 1.5, 0.8, 1.1), (-2.0, 0.1, 1.3, 2.0),
    (-1.0, -0.8, 0.9, 3.0), (0.4, -1.5, 1.2, 4.1), (1.4, -2.4, 0.8, 5.0),
    (2.5, 1.1, 1.0, 0.5), (3.5, 0.4, 1.4, 1.5), (4.2, -1.8, 0.9, 2.5),
    (-4.4, -2.5, 1.3, 3.5), (-3.1, -3.2, 0.8, 4.5), (-1.6, 2.4, 1.1, 5.5),
    (0.2, 2.6, 0.9, 0.8), (1.8, 2.1, 1.2, 1.8), (3.0, -2.9, 1.0, 2.8),
    (4.4, 2.6, 0.8, 3.8), (-2.6, -1.8, 1.4, 4.8)
]):
    k.decal("Stain%d" % i, "blood_splatter_a" if i % 3 == 0 else "damp_stain",
            (x, 0.014, z), size, "up", rot=seed, opacity=0.65 if i % 2 else 0.9)
# Cuatro cámaras prerenderizadas; zonas solapadas para los spawns y el recorrido.
k.camera("Desk", (-2.5, 1.5, 0.8), (6.0, 3.0, 5.5), (0.5, 3.0, 4.8), (-2.2, 0.5, 0.2), fov=62)
k.camera("Archive", (1.8, 1.5, -2.4), (6.0, 3.0, 5.5), (-1.0, 3.0, 1.5), (3.2, 0.5, -3.1), fov=62)
k.camera("Wing", (3.6, 1.5, 1.5), (5.0, 3.0, 5.5), (1.0, 3.0, 3.8), (4.2, 0.5, -0.2), fov=62)
k.camera("Entry", (-4.0, 1.5, 1.0), (5.5, 3.0, 5.5), (0.8, 3.0, 4.0), (-4.0, 0.5, 0.5), fov=62)
RAUL_LINES = ['(Una respiración al otro lado. Una frente se apoya en la puerta.)', 'Raúl: No abra, mijita. Me mordieron en el andén. Ya tengo el frío.', 'Raúl: No viene ningún tren. Cerraron la línea en Buin.', 'Raúl: La llave de la reja está en el cajón de mi mesa. En la bodega.', 'Raúl: Con don Héctor adentro. No le mire la cara. Dispárele no más.', 'Raúl: A las cuatro pasa un tren militar por los mordidos. Lo espero.', 'Raúl: Usted váyase por la vía. Y no se dé vuelta.', 'Isabella: «Gracias, don Raúl.»']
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
k.story_beat('StoryPaz1', ["El teléfono vibra. Paz, 23:52.", "Paz: «¿Ya estás arriba del tren? En Alameda se cortó la luz.»", "Paz: «Hay militares en la puerta. No dejan salir a nadie.»", "Le escribo: «No hay ningún tren.» Una raya de señal. No sale.", "Leo: Va a llegar. Lo que importa siempre encuentra el camino."], requires_flag='found:pistol', once_flag='beat:paz_1')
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
           "Hernán: En Buin juntan a la gente en el andén. Ella no estaba.", "Hernán: Así que está en la vía.", "Hernán: Viva."],
    seconds=[1.1, 1.9, 2.0, 1.0, 0.6],
    actor_cues=["hands_up;look=player", "show_object@1;look=player", "head_shake;fist@0;look_down", "hand_chest@1;look=player",
                "look_back@1"],
    isabella_cues=["shrink;look=actor", "look=actor", "look=actor", "", "step_forward"],
    arrive_cue="hand_chest@1;look_down",
    walk_speed=1.4, exit_clip="Jog_Fwd", exit_speed=2.4,
    cloth={"Orange": (0.28, 0.36, 0.25)}, photo=True,
    after_sfx="hurt", after_pos=(-5.0, 1.2, 2.3), after_delay=1.2, after_pitch=1.55, after_db=-9.0,
    requires_flag="found:pistol", trigger_flag="zone:hernan_office", skip_if_flag="seen:hernan_runs", once_flag="met:hernan", delay=1.0)
k.save(REPO + "/levels/station/oficina_jefe.tscn")
print("oficina_jefe ok")
