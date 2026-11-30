import os
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
# Mapa de zona del Centro de Nos (cap. 5): 14 salas + arena, hub = atrio. Se genera aquí para no editar el .tres a mano.
NAMES = {"nos_atrio": "Atrio de recepción", "nos_laboratorio_humedo": "Laboratorio húmedo", "nos_archivo": "Archivo clínico", "nos_sala_muestras": "Sala de muestras",
         "nos_enfermeria": "Enfermería", "nos_quirofano": "Quirófano", "nos_mortuorio": "Mortuorio", "nos_camara_fria": "Cámara frigorífica",
         "nos_celdas": "Galería de celdas", "nos_control_contencion": "Control de contención", "nos_transferencia": "Pasillo de transferencia",
         "nos_anden_vagon": "Andén del vagón", "nos_pasillo_tecnico": "Pasillo técnico", "nos_preaislamiento": "Preaislamiento", "nos_sala_aislamiento": "Sala de aislamiento"}
GRID = {"nos_laboratorio_humedo": (0, 1), "nos_archivo": (0, 0), "nos_sala_muestras": (1, 0), "nos_atrio": (2, 1), "nos_preaislamiento": (2, 0), "nos_sala_aislamiento": (3, 0),
        "nos_enfermeria": (1, 2), "nos_quirofano": (1, 3), "nos_mortuorio": (2, 3), "nos_camara_fria": (0, 3), "nos_celdas": (3, 1), "nos_control_contencion": (4, 1),
        "nos_transferencia": (4, 2), "nos_anden_vagon": (3, 2), "nos_pasillo_tecnico": (3, 3)}
L, AR, M_, SM, E, Q, MO, CF, CE, CO, TR, AN, PT, PR, SA, A = ("nos_laboratorio_humedo", "nos_archivo", None, "nos_sala_muestras", "nos_enfermeria", "nos_quirofano", "nos_mortuorio",
    "nos_camara_fria", "nos_celdas", "nos_control_contencion", "nos_transferencia", "nos_anden_vagon", "nos_pasillo_tecnico", "nos_preaislamiento", "nos_sala_aislamiento", "nos_atrio")
# (origen, destino, llave, lock_id, un_solo_lado)
DOORS = [(A, L, "", "", False), (L, A, "", "", False), (L, AR, "", "", False), (AR, L, "", "", False), (L, SM, "nos_llave_archivo", "nos_archivo", False),
         (AR, SM, "nos_llave_archivo", "nos_archivo", False), (SM, L, "", "", False), (SM, AR, "", "", False),
         (A, E, "", "", False), (E, A, "", "", False), (E, Q, "", "", False), (Q, E, "", "", False), (Q, MO, "", "", False), (MO, Q, "", "", False),
         (E, CF, "nos_llave_frio", "nos_frio", False), (Q, CF, "nos_llave_frio", "nos_frio", False), (MO, CF, "nos_llave_frio", "nos_frio", False),
         (CF, E, "", "", False), (CF, Q, "", "", False), (CF, MO, "", "", False), (MO, A, "", "nos_atajo_mortuorio", True),
         (A, CE, "", "", False), (CE, A, "", "", False), (CE, CO, "", "", False), (CO, CE, "", "", False), (CO, TR, "", "", False), (TR, CO, "", "", False),
         (TR, AN, "", "", False), (AN, TR, "", "", False), (CE, AN, "", "", False), (AN, CE, "", "", False), (CO, AN, "", "", False), (AN, CO, "", "", False),
         (CO, PT, "", "nos_atajo_control", True), (PT, A, "", "", False), (A, PT, "", "", False),
         (A, PR, "", "nos_tres_llaves", False), (PR, A, "", "", False), (PR, SA, "", "", False), (SA, PR, "", "nos_jefe", False)]
out = ['[gd_resource type="Resource" script_class="ZoneMapData" load_steps=2 format=3]', "", '[ext_resource type="Script" path="res://data/zones/zone_map_data.gd" id="1_map"]', "",
       "[resource]", 'script = ExtResource("1_map")', 'id = "centro_nos"', 'display_name = "CENTRO DE NOS"', 'map_item_id = "map_nos"', "grid_size = Vector2i(5, 4)", "rooms = Array[Dictionary](["]
blocks = []
for rid, (gx, gy) in GRID.items():
    ds = [d for d in DOORS if d[0] == rid]
    conns = ", ".join('"%s"' % d[1] for d in ds)
    doors = ", ".join('{"label": "%s", "target": "%s", "key_item_id": "%s", "lock_id": "%s", "one_way": %s}' % (NAMES[d[1]], d[1], d[2], d[3], str(d[4]).lower()) for d in ds)
    blocks.append('{\n"id": "%s",\n"name": "%s",\n"scene_path": "res://levels/centro_nos/%s.tscn",\n"grid_position": Vector2i(%d, %d),\n"connections": PackedStringArray(%s),\n"doors": Array[Dictionary]([%s])\n}' % (rid, NAMES[rid], rid, gx, gy, conns, doors))
out.append(",\n".join(blocks)); out.append("])")
open(REPO + "/data/zones/centro_nos.tres", "w").write("\n".join(out) + "\n")
print("zona centro_nos ok")
