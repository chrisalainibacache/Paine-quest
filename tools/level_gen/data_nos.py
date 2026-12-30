"""Datos del capítulo 5 (Centro de Nos): ítems, receta, documentos y puzzles (.tres). Se regeneran con este script."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from doc_presentation import tres_lines
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


def w(path, text):
    os.makedirs(os.path.dirname(os.path.join(REPO, path)), exist_ok=True)
    open(os.path.join(REPO, path), "w").write(text)


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


# id, nombre, descripción, kind (3 llave, 4 componente, 5 mapa), con modelo de llave, lock_ids
ITEMS = [
    ("map_nos", "Plano del Centro de Nos", "Plano doblado de las tres alas y las rutas de servicio, con el Preaislamiento marcado como acceso restringido.", 5, False, ()),
    ("nos_llave_preaislamiento", "Llave del preaislamiento", "Llave de seguridad con una etiqueta roja: «PREAISLAMIENTO — SOLO PERSONAL DE CONTENCIÓN».", 3, True, ("nos_preaislamiento",)),
    ("nos_muestra_vagon", "Muestra en contenedor roto", "Contenedor quebrado con restos de una única muestra y el precinto desprendido.", 4, False, ()),
]
for iid, name, desc, kind, key, locks in ITEMS:
    head = '[gd_resource type="Resource" script_class="ItemData" load_steps=%d format=3]\n\n[ext_resource type="Script" path="res://data/items/item_data.gd" id="1_data"]\n' % (3 if key else 2)
    if key:
        head += '[ext_resource type="PackedScene" path="res://levels/kit/items/key.tscn" id="2_model"]\n'
    body = '\n[resource]\nscript = ExtResource("1_data")\nid = "%s"\ndisplay_name = %s\ndescription = %s\nkind = %d\nmax_stack = 1\nheal_amount = 0\n' % (iid, q(name), q(desc), kind)
    if locks:
        body += "lock_ids = PackedStringArray(%s)\n" % ", ".join('"%s"' % l for l in locks)
    if key:
        body += 'model = ExtResource("2_model")\n'
    w("data/items/%s.tres" % iid, head + body)

DOCS = [
    ("nos_asiento15_registro", "Registro del asiento 15", [
        "REGISTRO DE INCIDENTE — PERSONAL\nJueves, 22:40.\n\nTécnico responsable: Dr. Elías Nos-Vidal.\nIncidente en laboratorio: mordedura en la mano derecha durante manipulación de una muestra. La lesión fue lavada y cubierta. Rechacé el traslado a observación. Me voy a casa, a Paine.\nLa muestra quedó sellada. No abrir fuera de una cabina autorizada.\nEl Centro estudiaba algo que ya estaba ahí. Eso es todo lo que puedo dejar escrito.",
        "Hija:\n\nNo sé si voy a alcanzar a llegar. Tomé el tren de las seis y media. Voy en el coche tres, asiento quince. Llevo la muestra sellada conmigo.\nNo quiero que me recuerdes por lo que pasó en el laboratorio. Quería verte una vez más, aunque fuera desde la puerta.\nPerdóname por no haberte contado antes que tenía miedo.\n\nPapá."]),
    ("nos_lista_guardados", "Lista de los guardados", [
        "REGISTRO DE OBSERVACIÓN — ESTADO: GUARDADO\nSábado, 18:42.\n\nR-04 | guardado | Sin respuesta a estímulos verbales.\nR-07 | guardado | Permanece estable mientras continúa el ciclo anterior.\nR-11 | guardado | No trasladar sin autorización de supervisión.\nR-15 | mujer, 55–60 años, chaqueta verde oliva | guardada | Activación al cese del anterior.\n\nNota: no interpretar «guardado» como alta clínica. Mantener las unidades separadas."]),
    ("nos_orden_traslado_vagon", "Orden de traslado", [
        "ORDEN DE TRASLADO — COCHE DE SERVICIO\nViernes, 05:58.\n\nEl contenedor de muestra viaja bajo sello independiente. No abrir el vagón en andén ni durante el trayecto.\nEl receptor autorizado debe abandonar el coche antes de la inspección final.\nSi el precinto aparece roto, registrar el contenedor y avisar a Control.\nNo intentar recuperar material derramado sin protección.\nMaterial de escolta a bordo: no retirar sin orden."]),
    ("nos_notas_turno", "Notas de turno", [
        "Pizarra de turno — sábado.\n\n17:55 — La cámara volvió a marcar presión aunque nadie abrió la compuerta.\n18:26 — La instrucción sigue siendo la misma: estudiar algo que ya estaba aquí. No buscar una explicación fuera del recinto.\n19:10 — Se solicita otro recipiente sellado. El contenedor viaja en el vagón de traslado, con la escolta."]),
    ("nos_cinta_final_paz", "Cinta final de Paz", [
        "Sábado, 19:32. Grabación.\n\nIsabella, si llegaste hasta aquí, ya viste lo que yo no quise mirar. Sabía que existía el tren. Sabía que había un vagón cerrado. No sabía qué llevaba.\nTe dije que subieras con Leo porque creí el aviso. Pensé que era una salida.\nNo te voy a pedir que me perdones ahora. Primero salgamos de aquí. Después vemos qué hacemos con la verdad."]),
    ("nos_registro_rosa", "Registro de personal (audio)", [
        "Registro de personal: Rosa C. — Boletería de Paine. Último turno confirmado: viernes, 23:00. El archivo la clasifica como «sujeto con vínculo directo». La infección no avanzó. Esperó."]),
    ("nos_plano_centro", "Plano del Centro de Nos", [
        "CENTRO DE NOS — PLANO DE EVACUACIÓN\n\nA — Investigación: Laboratorio húmedo / Archivo clínico / Sala de muestras.\nB — Atención: Enfermería / Quirófano / Mortuorio / Cámara frigorífica.\nC — Contención: Celdas / Control / Transferencia / Andén.\nServicios: Pasillo técnico.\nAcceso restringido: Preaislamiento.\nLas rutas de servicio pueden permanecer cerradas por presión diferencial."]),
    ("nos_ficha_fecha_1", "Ficha de ingreso 17/08", [
        "FICHA DE INGRESO\n\nFecha de ingreso: 17/08.\nRecepción: unidad de observación.\nDerivación: laboratorio húmedo.\nObservación: el sujeto no responde a estímulos, pero sigue con la mirada a quien entra."]),
    ("nos_ficha_fecha_2", "Ficha de traslado 04/11", [
        "FICHA DE TRASLADO\n\nFecha de traslado: 04/11.\nDestino: observación interna.\nMotivo: «guardado». Mantener separado de los demás."]),
]
for did, title, pages in DOCS:
    w("data/documents/%s.tres" % did,
      '[gd_resource type="Resource" script_class="DocumentData" format=3]\n\n[ext_resource type="Script" path="res://data/documents/document_data.gd" id="1_data"]\n\n[resource]\nscript = ExtResource("1_data")\nid = "%s"\ntitle = %s\npages = PackedStringArray(%s)\n%s' % (did, q(title), ", ".join(q(p) for p in pages), tres_lines(did)))


def puzzle(pid, ptype, **kw):
    lines = ['[gd_resource type="Resource" script_class="PuzzleData" load_steps=2 format=3]', "",
             '[ext_resource type="Script" path="res://data/puzzles/puzzle_data.gd" id="1_data"]', "", "[resource]",
             'script = ExtResource("1_data")', 'id = "%s"' % pid, "puzzle_type = %d" % ptype]
    if "code" in kw: lines.append('code = "%s"' % kw["code"])
    if "sequence" in kw: lines.append("sequence = PackedStringArray(%s)" % ", ".join('"%s"' % s for s in kw["sequence"]))
    if "items" in kw: lines.append("required_items = PackedStringArray(%s)" % ", ".join('"%s"' % s for s in kw["items"]))
    w("data/puzzles/%s.tres" % pid, "\n".join(lines) + "\n")


# Contenedores (todos libres). La llave del preaislamiento está en c2 (armario de módulos del control de contención).
for c in ["h0_mapa", "a1_tablero_llaves", "a2_cajon_custodia", "a_reactivos", "a_sushi", "b1_casillero", "b2_instrumental", "b3_armario_termico",
          "b_retroceso", "c1_celda", "c2_armario_modulos", "c4_vagon", "c_retroceso", "p_carro"]:
    puzzle("nos_" + c, 3)
print("datos nos ok")
