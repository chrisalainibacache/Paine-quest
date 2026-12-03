import sys, os
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
# Mapa de zona de La Maestranza (cap. 4): 13 salas, hub = patio de herramientas. Se genera aquí para no editar el .tres a mano.
NAMES = {"maestranza_acceso": "Acceso ferroviario", "maestranza_guardia": "Garita de guardia", "patio_herramientas": "Patio de herramientas",
         "maestranza_oficina": "Administración", "maestranza_enfermeria": "Enfermería", "maestranza_vestuario": "Vestuario",
         "maestranza_pasillo_cuarentena": "Pasillo de cuarentena", "maestranza_cuarentena_tomas": "Cuarentena de Tomás",
         "maestranza_taller": "Taller principal", "maestranza_cuarto_herramientas": "Cuarto de herramientas", "maestranza_fosa": "Fosa de mantenimiento",
         "maestranza_puesto_sanitario": "Puesto sanitario", "patio_maniobras": "Patio de maniobras"}
GRID = {"maestranza_acceso": (0, 1), "maestranza_guardia": (1, 1), "maestranza_oficina": (1, 0), "patio_herramientas": (2, 1),
        "maestranza_puesto_sanitario": (2, 0), "patio_maniobras": (3, 0), "maestranza_taller": (3, 1), "maestranza_cuarto_herramientas": (4, 1),
        "maestranza_fosa": (4, 2), "maestranza_enfermeria": (2, 2), "maestranza_vestuario": (1, 2), "maestranza_pasillo_cuarentena": (1, 3),
        "maestranza_cuarentena_tomas": (2, 3)}
A, G, H, O, E, V, P, T, K, C, F, S, Y = ("maestranza_acceso", "maestranza_guardia", "patio_herramientas", "maestranza_oficina", "maestranza_enfermeria",
    "maestranza_vestuario", "maestranza_pasillo_cuarentena", "maestranza_cuarentena_tomas", "maestranza_taller", "maestranza_cuarto_herramientas",
    "maestranza_fosa", "maestranza_puesto_sanitario", "patio_maniobras")
# (origen, destino, llave, lock_id, un_solo_lado)
DOORS = [(A, G, "", "", False), (G, A, "", "", False), (G, H, "", "", False), (G, O, "maestranza_llave_oficina", "maestranza_puerta_oficina", False), (H, G, "", "", False), (H, O, "maestranza_llave_oficina", "maestranza_puerta_oficina", False),
         (O, H, "", "", False), (O, G, "", "", False), (H, E, "", "", False), (E, H, "", "", False), (E, V, "", "", False), (E, P, "", "", False),
         (V, E, "", "", False), (V, P, "", "", False), (P, V, "", "", False), (P, E, "", "", False),
         (P, T, "maestranza_llave_rejilla", "maestranza_rejilla", False), (T, P, "", "", False), (T, H, "", "maestranza_atajo_tomas", True),
         (H, K, "", "", False), (K, H, "", "", False), (K, C, "", "", False), (C, K, "", "", False), (C, F, "", "", False), (F, C, "", "", False),
         (F, K, "", "", False), (K, F, "", "", False), (F, H, "", "maestranza_atajo_fosa", True),
         (H, S, "", "maestranza_dos_sellos", False), (S, H, "", "", False), (H, Y, "", "maestranza_tres_sellos", False), (Y, H, "", "maestranza_jefe", False)]
out = ['[gd_resource type="Resource" script_class="ZoneMapData" load_steps=2 format=3]', "",
       '[ext_resource type="Script" path="res://data/zones/zone_map_data.gd" id="1_map"]', "", "[resource]",
       'script = ExtResource("1_map")', 'id = "maestranza"', 'display_name = "MAESTRANZA"', 'map_item_id = "map_maestranza"', "grid_size = Vector2i(5, 4)",
       "rooms = Array[Dictionary](["]
blocks = []
for rid, (gx, gy) in GRID.items():
    ds = [d for d in DOORS if d[0] == rid]
    conns = ", ".join('"%s"' % d[1] for d in ds)
    doors = ", ".join('{"label": "%s", "target": "%s", "key_item_id": "%s", "lock_id": "%s", "one_way": %s}' % (NAMES[d[1]], d[1], d[2], d[3], str(d[4]).lower()) for d in ds)
    blocks.append('{\n"id": "%s",\n"name": "%s",\n"scene_path": "res://levels/maestranza/%s.tscn",\n"grid_position": Vector2i(%d, %d),\n"connections": PackedStringArray(%s),\n"doors": Array[Dictionary]([%s])\n}' % (rid, NAMES[rid], rid, gx, gy, conns, doors))
out.append(",\n".join(blocks)); out.append("])")
open(REPO + "/data/zones/maestranza.tres", "w").write("\n".join(out) + "\n")
print("zona maestranza ok")
