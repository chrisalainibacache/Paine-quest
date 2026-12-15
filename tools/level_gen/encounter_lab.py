import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from roomkit import *

# Sala de prueba de las escenas de encuentro (docs/PLAN_ENCUENTROS.md, EN2): una persona entra por una puerta fuera de cuadro,
# conversa con Isabella y se va. Segura (sin infectados). La cámara «Stage» solo ve la zona de conversación: la puerta del este
# y el arranque del recorrido quedan fuera de cuadro, como en las salas reales.
ROOM = "res://levels/test/encounter_lab.tscn"
k = Kit("EncounterLab", "Laboratorio de encuentros", ambience="storeroom")
k.env((0.035, 0.03, 0.025), (0.62, 0.57, 0.48), 0.95, (0.08, 0.07, 0.06), 0.015)
k.shell(-8.0, 8.0, -5.0, 5.0, 3.2, floor="concrete_floor", wall="plaster_wall", ceiling="concrete_wall")

k.block("LowCrate", "Furniture", (3.6, 0.25, 0.0), (0.7, 0.5, 0.7), "planks")
k.block("BenchWest", "Furniture", (-3.6, 0.34, -1.2), (1.4, 0.68, 0.6), "wood")
k.door_frame("EastDoor", 7.85, 2.4, "z", wall_side=-1)
k.label("RoomTitle", "Details", (0.0, 2.55, -4.7), "SALA SEGURA · ENCUENTROS EN2", 24, (0.92, 0.82, 0.62))
k.light("CeilingLight", "Lights", (0.0, 2.85, 0.5), (1.0, 0.82, 0.62), 1.8, 9.0)
k.light("FillLight", "Lights", (-1.5, 2.2, 2.5), (0.7, 0.75, 0.9), 0.6, 6.0)

# Cámara de la conversación (prioridad 1) y cámara general del resto de la sala.
k.camera("Stage", (0.0, 1.4, 0.6), (9.0, 2.8, 6.0), (0.0, 2.5, 5.0), (0.0, 0.9, 0.3), fov=50)
k.camera("Wide", (0.0, 1.4, 0.0), (16.0, 2.8, 10.0), (0.0, 2.9, 4.8), (0.0, 0.8, -1.0), fov=70)
k.spawn("start", (-2.6, 0.05, 1.8), (1, 0))

# Arturo (la escena E1 del guion, §E de GUION_MEJORADO.md): entra por la puerta del este y se detiene frente a Isabella.
k.encounter(
    "Arturo", "arturo_lab", "office_worker",
    entry_path=[(6.4, 0.05, 2.4), (3.8, 0.05, 1.6), (0.9, 0.05, 0.2)],
    isabella_mark=(-1.0, 0.05, 0.7),
    door_pos=(7.8, 1.0, 2.4),
    lines=["Arturo: ¿Hija?", "Arturo: No… Perdone. Con esta luz, se parecen.", "Arturo: Estudia en Buin. Ningún tren la trajo de vuelta.",
           "Arturo: Voy a pie. Usted también busca a alguien, ¿no?", "Isabella: «…A mi hermana.»"],
    seconds=[0.8, 1.6, 1.8, 1.8, 0.9],
    actor_cues=["step_forward;raise_hand_open@0;look=player", "head_shake;look_down", "height_mark@0;look=player", "point=-6,1.2,-3@1;look=player", "nod;adjust_tie"],
    isabella_cues=["step_back", "", "", "look=actor", "look_down"],
    arrive_cue="look_down",
    briefcase=True, once_flag="met:arturo_lab", delay=1.0)

out = os.path.join(REPO, "levels", "test", "encounter_lab.tscn")
os.makedirs(os.path.dirname(out), exist_ok=True)
k.save(out)
print("encounter lab ok")
