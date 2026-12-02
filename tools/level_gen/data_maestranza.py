"""Datos del capítulo 4 (La Maestranza): ítems, documentos y puzzles (.tres). Se regeneran con este script (regenerar_todo.sh)."""
import os
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def w(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(os.path.join(REPO, path), "w").write(text)


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


# ---------------- Ítems nuevos ----------------
ITEMS = [  # id, nombre, descripción, kind (3 llave, 4 componente), modelo de llave, lock_ids (cerraduras que abre la llave)
    ("maestranza_llave_oficina", "Llave de la oficina", "Llave administrativa con etiqueta de cartón: «ARCHIVADOR — OFICINA / GABINETES GARITA».", 3, True,
     ("maestranza_archivador_oficina", "maestranza_gabinete_garita")),
    ("maestranza_sello_goma", "Sello de goma del parte", "Sello manual de goma azul. Sirve para validar el parte administrativo de cierre.", 4, False, ()),
    ("maestranza_bateria_radio", "Batería de la radio de guardia", "Batería de 12 V del gabinete de la garita. Alimenta la radio desde la que transmite Paz.", 4, False, ()),
    ("maestranza_llave_cuarentena", "Llave del control de cuarentena", "Llave pequeña con una cinta amarilla. Abre el control del cierre de cuarentena.", 3, True, ()),
    ("maestranza_suero", "Suero", "Una bolsa de suero para una persona con fiebre. Quedó una sola en el armario.", 4, False, ()),
    ("maestranza_llave_rejilla", "Llave de la rejilla", "Llave delgada de latón. Abre la rejilla de servicio del pasillo de cuarentena.", 3, True, ()),
    ("maestranza_fusible_a", "Fusible de circuito A", "Fusible cerámico destinado al circuito A del tablero eléctrico del taller.", 4, False, ()),
    ("maestranza_fusible_b", "Fusible de circuito B", "Fusible cerámico destinado al circuito B del tablero eléctrico del taller.", 4, False, ()),
]
for iid, name, desc, kind, key, locks in ITEMS:
    head = '[gd_resource type="Resource" script_class="ItemData" load_steps=%d format=3]\n\n[ext_resource type="Script" path="res://data/items/item_data.gd" id="1_data"]\n' % (3 if key else 2)
    if key:
        head += '[ext_resource type="PackedScene" path="res://levels/kit/items/key.tscn" id="2_model"]\n'
    body = '\n[resource]\nscript = ExtResource("1_data")\nid = "%s"\ndisplay_name = %s\ndescription = %s\nkind = %d\nmax_stack = 1\nheal_amount = 0\n' % (iid, q(name), q(desc), kind)
    if key:
        body += 'model = ExtResource("2_model")\n'
    if locks:
        body += "lock_ids = PackedStringArray(%s)\n" % ", ".join('"%s"' % l for l in locks)
    w("data/items/%s.tres" % iid, head + body)

# ---------------- Documentos nuevos ----------------
DOCS = [  # id, título, páginas
    ("maestranza_jorge_diary_2", "Diario de Jorge — Parte II", [
        "Jueves, 13:35. El desvío del patio no quedó como lo dejamos. La palanca principal estaba dura. Procedimiento, para que el próximo no improvise: primero se pasa el DESVÍO y recién después se pone el BLOQUEO. Si se bloquea antes, la aguja queda a medio camino y hay que desarmar todo.",
        "El patio tiene más de una salida, aunque desde la caseta no se distinguen todas. La vía lateral permite rodear la zona de maniobras y volver hacia los talleres. No sé quién estuvo trabajando después de mi turno. Me preocupa que hayan dejado el desvío en una posición distinta. Si regreso, quiero revisar todo antes de poner un tren en movimiento."]),
    ("maestranza_worker_testimony", "Testimonio de un operario", [
        "Testimonio de un operario (anotado por Paz, sábado 15:40). «La vi al fondo, detrás del vidrio. Pelo gris recogido, chaqueta verde oliva. No parecía perdida: miraba como si esperara a alguien. Cuando el infectado salió, se apartó para dejarla pasar. Me escondí antes de verle la cara.»"]),
    ("maestranza_tomas_file", "Ficha médica — Tomás Muñoz", [
        "FICHA CLÍNICA — Sábado, 14:05.\n\nPaciente: Tomás Muñoz. Edad: 7 años. Procedencia: Buin.\nIngreso: traslado desde el tren sanitario. Presenta mordedura.\nEvolución: sin transformación observada. Fiebre estable durante la observación.\nNota de enfermería: en el vestuario hay un casillero identificado con la etiqueta «REJILLA»."]),
    ("maestranza_paz_tape_1", "Grabación de Paz (1)", [
        "Sábado, 14:30. Grabación de radio.\n\nEstoy dejando este mensaje por si alguien consigue escuchar la frecuencia. Llevo horas intentando mantener contacto con los sectores cercanos. Si están heridos, busquen un lugar protegido antes de responder. No gasten fuerzas caminando sin saber si hay alguien esperando al otro lado. Voy a seguir aquí mientras la radio aguante."]),
    ("maestranza_paz_tape_2", "Grabación de Paz (2)", [
        "Sábado, 15:05. Grabación de radio.\n\nLa enfermería sigue en pie, aunque ya no queda mucho material. He tenido que atender a personas que llegaron sin poder explicar qué les pasó. Hay un niño bajo observación. Su estado se mantiene estable por ahora. No voy a dejarlo solo mientras pueda hacer algo por él. Si alguien escucha esto, mantenga la calma y no se acerque a las vías sin mirar."]),
    ("maestranza_paz_tape_3", "Grabación de Paz (3)", [
        "Sábado, 16:10. Grabación de radio.\n\nNo sé cuánto tiempo más va a durar esta batería. La gente dejó de responder y el ruido de fondo no me permite distinguir las señales. He preparado el puesto sanitario para recibir a quien consiga llegar. Si encuentran la entrada, no tengan miedo de llamar. Voy a estar esperando."]),
    ("maestranza_yard_plan", "Plano del patio de la Maestranza", [
        "PLANO GENERAL — PATIO DE LA MAESTRANZA\n\n• Acceso norte: entrada desde la vía principal y caseta de guardia.\n• Sector administrativo: oficina y dependencias de registro.\n• Sector sanitario: enfermería, vestuario y pasillo de cuarentena.\n• Sector de mantenimiento: taller, cuarto de herramientas y fosa.\n• Sector ferroviario: patio de maniobras, vías de servicio y zona de vagones.\n• Puesto sanitario: dependencia habilitada para atención y descanso."]),
    ("maestranza_gate_order", "Orden de bloqueo — Portón de maniobras", [
        "ORDEN DE BLOQUEO — PORTÓN DEL PATIO DE MANIOBRAS\nSábado, 16:35.\n\nPor razones de seguridad, el acceso al patio de maniobras permanecerá bloqueado hasta completar la validación de los tres sellos de la Maestranza:\n\n• Sello azul: validación administrativa.\n• Sello rojo: validación del sector sanitario y de cuarentena.\n• Sello verde: validación del sector de mantenimiento.\n\nLa apertura requiere los tres sellos registrados. No se aceptan validaciones parciales.",
        "Firmado:\n— Encargado de administración (sello azul).\n— Responsable de enfermería (sello rojo).\n— Encargado de mantenimiento (sello verde)."]),
]
for did, title, pages in DOCS:
    w("data/documents/%s.tres" % did,
      '[gd_resource type="Resource" script_class="DocumentData" format=3]\n\n[ext_resource type="Script" path="res://data/documents/document_data.gd" id="1_data"]\n\n[resource]\nscript = ExtResource("1_data")\nid = "%s"\ntitle = %s\npages = PackedStringArray(%s)\n' % (did, q(title), ", ".join(q(p) for p in pages)))

# ---------------- Puzzles ----------------
def puzzle(pid, ptype, **kw):
    lines = ['[gd_resource type="Resource" script_class="PuzzleData" load_steps=2 format=3]', "",
             '[ext_resource type="Script" path="res://data/puzzles/puzzle_data.gd" id="1_data"]', "", "[resource]",
             'script = ExtResource("1_data")', 'id = "%s"' % pid, "puzzle_type = %d" % ptype]
    if "code" in kw: lines.append('code = "%s"' % kw["code"])
    if "sequence" in kw: lines.append("sequence = PackedStringArray(%s)" % ", ".join('"%s"' % s for s in kw["sequence"]))
    if "items" in kw: lines.append("required_items = PackedStringArray(%s)" % ", ".join('"%s"' % s for s in kw["items"]))
    w("data/puzzles/%s.tres" % pid, "\n".join(lines) + "\n")

CONTAINERS = ["a1_llaves", "a2_archivador", "a5_gabinete", "a6_armario", "b1_casillero", "b2_armario", "b3_rejilla", "b7_gabinete",
              "b8_tomas_premio", "v1_casillero_luz", "c1_incidencias", "c2_componentes", "c3_herramientas", "c4_registro", "c5_caja_b",
              "c8_altillo", "h0_archivador", "p1_ficha"]
for c in CONTAINERS:
    puzzle("maestranza_" + c, 3)
puzzle("maestranza_a3_control", 0, code="0427")
puzzle("maestranza_a4_validar", 1, items=["maestranza_sello_goma"])
puzzle("maestranza_a5_radio", 1, items=["maestranza_bateria_radio"])
puzzle("maestranza_b4_control", 1, items=["maestranza_llave_cuarentena"])
puzzle("maestranza_b5_cierre", 2, sequence=["ventilacion", "rejas", "cierre"])
puzzle("maestranza_b6_tomas", 1, items=["maestranza_suero"])
puzzle("maestranza_c5_reja", 1, items=["manija_reja"])
puzzle("maestranza_c6_tablero", 1, items=["maestranza_fusible_a", "maestranza_fusible_b"])
puzzle("maestranza_c7_desvio", 2, sequence=["desvio", "bloqueo"])
print("datos maestranza ok")
