import sys, math, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *
import detail
T = "res://levels/tracks/%s.tscn"
# Casa de cambios: sala segura con máquina de escribir, la nota del
# maquinista y la salida a la vía hacia Santiago (fin del capítulo 2).
k = Kit("SwitchHouse", "Casa de cambios", ambience="switch_house")
k.env((0.03, 0.03, 0.035), (0.4, 0.38, 0.35), 0.8, (0.06, 0.055, 0.05), 0.04)
X0, X1, Z0, Z1, H = -3.0, 3.0, -2.5, 2.5, 2.8
k.shell(X0, X1, Z0, Z1, H, floor="planks", wall="bricks_wall", ceiling="concrete_wall", wainscot="wood")
k.door_frame("ToUnderpass", X0, 0.0, "z", width=1.0, wall_side=1, panel="planks")
k.door_frame("ToTracks", X1, 0.6, "z", width=1.1, wall_side=-1, panel="metal")
k.label("ExitSign", "Details", (2.96, 2.4, 0.6), "VÍA NORTE · SANTIAGO", 30, (0.85, 0.82, 0.7), rot=(0, -math.pi / 2, 0))
# Bastidor de palancas de cambios (muro norte).
# Ocho palancas de fierro sobre su bastidor. Antes era una caja verde de 3,6 m que se leía como sillón.
detail.against(k, "LeverFrame", "Details", "lever_frame", "+z", -0.4, wainscot=0.04)
detail.against(k, "TrackDiagram", "Details", "track_diagram", "+z", -0.4, y=2.05)
k.prop("Desk", "Props", "typewriter_desk", (2.5, 0, -1.4), rot=(0, -math.pi / 2, 0))
# Cama de campaña de tamaño real, con almohada (la nombra el texto), contra el muro sur.
k.prop("Cot", "Props", "cot", (-1.85, 0, 2.04), rot=(0, math.pi / 2, 0))
k.light("Lamp", "Lights", (0.0, 2.4, 0.0), (1.0, 0.8, 0.55), 1.0, 6.0, flicker=True)
k.mesh("Bulb", "Lights", (0.1, 0.14, 0.1), k.emissive((1.0, 0.85, 0.6), 1.2), (0.0, H - 0.15, 0.0))
k.decal("HandCot", "blood_handprint", (-2.98, 1.35, 1.7), 0.38, "+x", rot=0.2)
k.decal("PoolCot", "blood_pool", (-1.6, 0.012, 1.4), 1.0, "up")
# Interactuables.
k.door("ToUnderpass", (-2.6, 0, 0.0), T % "underpass", "from_switch", reach=1.3)
k.interact("Typewriter", "typewriter", (2.15, 0.8, -1.4), reach="1.4")
k.note("EngineerNote", (-1.45, 0.6, 1.9), "engineer_note", paper_rot=(0, 0.4, 0), paper_scale=0.7, reach=1.4, kind="crumpled")
k.pickup("Shells", (1.4, 0.0, 2.1), "ammo_shells", 6, rot=(0, 0.5, 0))
k.pickup("Handroll", (2.5, 0.77, -1.0), "handroll", rot=(0, 0.3, 0))
k.examine("CotLook", (-2.0, 0, 0.95), ["Una cama de campaña. En la almohada, la forma de una cabeza.", "Todavía tibia."], reach=1.0)   # F10
k.examine("Switchframe", (0.0, 0, -1.6), ["El bastidor de cambios, trabado en «vía libre al norte».", "Alguien dejó abierto el camino. Para quien viniera."], reach=1.4)
k.interact("TrackExit", "chapter_exit", (2.6, 0, 0.6), reach="1.3", chapter="2",
           question='"Afuera aclara. La vía sigue al norte.\\n¿Seguir caminando con Leo?"')
# Jorge, el maquinista, está encerrado en el cuarto de relés y golpea (ya no hay cadáver a la vista). Marco en vivo: no toca el fondo.
JORGE_LINES = ['(Tres golpes desde adentro. Lentos. Después, uñas contra la lata.)', 'En la puerta, con tiza: «JORGE MUÑOZ. NO ABRIR.»', 'Leo: Es el maquinista. El que no dejó llegar al tren.', 'Isabella: «Gracias, Jorge.»', 'Leo: Déjalo descansar.']
JORGE_REPEAT = ['(Silencio. Después, un solo golpe. Como si contestara.)']
with k.untracked():
    k.door_frame("RelayDoor", 0.6, 2.5, "x", width=1.0, wall_side=-1, panel="metal", group="Interactables")
    k.label("RelaySign", "Interactables", (0.6, 2.05, 2.44), "CUARTO DE RELÉS", 14, (0.86, 0.78, 0.55), rot=(0, math.pi, 0))
    k.interact("JorgeDoor", "voice_door", (0.6, 0, 2.1), reach="1.4", prompt='"ESCUCHAR"', sets_flag='"heard:jorge"',
        lines="PackedStringArray(" + ", ".join('"' + l + '"' for l in JORGE_LINES) + ")",
        repeat_lines="PackedStringArray(" + ", ".join('"' + l + '"' for l in JORGE_REPEAT) + ")")
    # Su radio portátil sobre la cama, junto a la nota (objeto de historia, no abre nada).
    k.pickup("JorgeRadio", (-2.0, 0.6, 2.05), "radio_jorge", rot=(0, 0.6, 0), sets_flag="found:radio_jorge")
    k.s.nodes[-1][1]["scale"] = v3((0.6, 0.6, 0.6))   # tamaño real de una radio portátil (la misma de la cabina de señales)
# La muchacha (hija de Arturo): escena de encuentro E3 (docs/PLAN_ENCUENTROS.md, GUION_MEJORADO §E3). Isabella llega del paso bajo nivel; la muchacha entra por la
# puerta de la vía (x=3, detrás de las cámaras Cam1/Cam3: solo se oye), se detiene a 1,8 m, habla y vuelve por donde vino. Disparo, marca de Isabella y parada caen en la
# franja donde se solapan Cam1 y Cam3 (|z| < 0,5, x < 0,5): no hay corte de cámara. Una sola vez (met:muchacha). Sin infectados en la sala (sala segura).
_ASKS = ["Muchacha: ¡Ay! ¿Estái mordida? ¿Estái viva?", "Muchacha: Vengo de Buin. No bajes allá. Los cuentan.",
         "Muchacha: ¿Viste a un caballero de terno gris? Con maletín."]
_FATHER_WAITS = "Muchacha: Es mi papá. Me debe estar esperando en Paine."
# Isabella sabía que estaba muerto y no se lo dijo: lo piensa cuando la muchacha ya salió hacia allá.
k.story_beat("StoryMuchachaGone", ["Isabella: «Va a pasar al lado de él. No supe decírselo.»"], requires_flag="met:muchacha", also_requires="seen:arturo_dead",
             once_flag="beat:muchacha_gone", play_now=True)
k.flag_zone("ZoneMuchacha", (-1.9, 1.0, 0.0), (2.0, 2.0, 0.9), "zone:muchacha_house")
k.encounter(
    "Muchacha", "muchacha", "woman",
    entry_path=[(2.62, 0.05, 0.6), (1.5, 0.05, 0.5), (0.3, 0.05, 0.2)],
    isabella_mark=(-1.5, 0.05, 0.05),
    door_pos=(3.0, 1.0, 0.6),
    lines=_ASKS[:2] + ["Muchacha: ¿Viste a un caballero de terno gris? Con maletín.", "Isabella: «No he visto a nadie así.»", _FATHER_WAITS],
    # Isabella contesta según lo que sabe de don Arturo: lo vio muerto en la vía norte (calla), habló con él en el andén, o no lo conoció.
    line_variants={"seen:arturo_dead": _ASKS + ["Isabella: «…»", _FATHER_WAITS],
                   "met:arturo": _ASKS + ["Isabella: «Se fue por la vía. Te anda buscando.»", "Muchacha: Es mi papá. Si anda por la vía, me lo topo."]},
    seconds=[1.3, 1.7, 1.7, 1.3, 1.6],
    actor_cues=["step_back;hands_front;look=player", "count@1:3;look=player", "hands_front;look=player", "look=player", "adjust_strap@1;head_tilt;look=player"],
    isabella_cues=["look=actor", "look=actor", "look_down", "look_down", "self_hold;look=actor"],
    arrive_cue="look_back@1", leave_cue="nod",
    walk_speed=0.95, door_sfx="door_metal", close_sfx="door_metal", backpack=True,
    cloth={"Blouse": (0.88, 0.88, 0.9), "Skirt": (0.1, 0.12, 0.3)},
    trigger_flag="zone:muchacha_house", once_flag="met:muchacha", delay=1.0,
    # Versión FMV (video de Nano Banana, 10 s, 960x540): REEMPLAZA a la escena viva de arriba, que queda de respaldo (si el .ogv falta o no arranca).
    # Para volver a la viva: video_enabled = false en encounter_director.gd, o quitar este bloque y regenerar. Cortes del video: 1,67 2,96 4,46 5,67 7,42 8,96 s.
    # Subtítulos = las mismas 5 líneas; tiempos del video (la 4 es la respuesta de Isabella, plano 5). Audio del video en silencio: suenan el ambiente y estos sonidos.
    video_path="res://assets/video/muchacha_descubrimiento.ogv", video_seconds=10.0, video_flag_at=8.96,
    video_starts=[1.2, 3.0, 4.75, 6.15, 7.6], video_ends=[2.9, 4.7, 6.1, 7.55, 9.4],
    video_cues=["0.35:door_metal:-8", "0.95:step_wood:-15", "1.4:step_wood:-15", "2.2:step_wood:-17", "9.05:door_metal:-6", "9.85:door_close:-8"])
# Cámaras.
k.camera("West", (-1.5, 1.4, 0.0), (3.0, 2.8, 5.0), (2.6, 2.5, 2.1), (-2.4, 0.4, -0.6), fov=64)
k.camera("East", (1.5, 1.4, 0.0), (3.0, 2.8, 5.0), (-2.6, 2.5, -2.1), (2.4, 0.4, 0.8), fov=64)
k.spawn("from_underpass", (-2.1, 0.05, 0.0), (1, 0))
# Pistas de Leo: adonde guía a Isabella cuando se queda quieta y qué le explica.
k.leo_hint('LeoDawn', (2.0, 0, 0.6), ['Leo: Ya casi amanece, Isabella.', 'Leo: Después de esa reja no hay vuelta atrás.', 'Leo: Guarda en la máquina de escribir antes de salir.'])
detail.dress(k, -3.0, 3.0, -2.5, 2.5, H, theme="storage", seed=620, windows=False, furniture=False, extinguisher=False, dado=False)
detail.against(k, "Extinguisher", "Props", "extinguisher", "+x", 1.05, y=0.1, wainscot=0.04)
k.save(REPO + "/levels/tracks/switch_house.tscn")
print("switch house ok")
