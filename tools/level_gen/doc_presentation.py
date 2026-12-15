"""Presentación de cada documento (tipo de papel, letra, encabezado): se escribe en el .tres junto al texto.
Estilos en ui/reader/document_styles.gd. Encabezado/pie con «¦» = uno distinto por página; "\\n" = dos líneas."""

# id: (style, hand, header, footer, page_styles, dated)
P = {
    # ---- Capítulo 1: la estación
    "platform_note": ("crumpled", "apurada", "", "", (), False),
    "station_notice": ("form", "", "EFE · Estación Paine\nJefatura de Estación", "", ("form", "form_hand"), False),
    "ticket_log": ("ledger", "molde", "HORA|ANOTACIÓN", "", (), True),
    "station_safe_note": ("sticky", "", "", "", (), False),
    "stationmaster_diary": ("agenda", "", "Viernes", "", (), False),
    "carabinero_notebook": ("spiral", "molde", "", "", (), False),
    "signal_shift_book": ("ledger", "molde", "HORA|NOVEDAD", "", (), True),
    "signal_manual": ("book", "", "Manual de enclavamientos · Cabina de señales", "— 47 —", (), False),
    # ---- Capítulo 2: las vías
    "passenger_ticket": ("ticket", "", "EFE · Paine – Alameda", "N° 004317", ("ticket", "ticket_back"), True),
    "conductor_log": ("ledger", "molde", "HORA|NOVEDAD", "", (), True),
    "engineer_note": ("school", "temblorosa", "", "", (), False),
    "walkway_note": ("crumpled", "molde", "", "", (), False),
    "loco_driver_report": ("form_hand", "", "EFE · Parte de novedades\nLocomotora D-16008", "", (), False),
    "cargo_manifest": ("form", "", "EFE · Manifiesto de carga\nGalpón de Paine", "PENDIENTE", (), False),
    # ---- Capítulo 3: Buin (texto sin cambios)
    "buin_control_register": ("form", "", "", "", (), True),
    "buin_harvest_manifest": ("form", "", "Viña Santa Rosa\nCarga de vendimia", "", (), True),
    "buin_pump_log": ("school", "molde", "", "", (), True),
    "buin_vineyard_shift_note": ("sticky", "", "", "", (), True),
    "evacuee_list": ("form", "", "Tren sanitario · Buin", "", ("form", "crumpled"), True),
    "military_order": ("form", "", "", "", (), True),
    "worker_letter": ("letter", "apurada", "", "", (), True),
    # ---- Capítulo 4: Maestranza (texto sin cambios)
    "maestranza_closure_order": ("form", "", "Maestranza de San Bernardo", "", (), True),
    "maestranza_gate_order": ("form", "", "Maestranza de San Bernardo", "", (), True),
    "maestranza_guard_part": ("form", "", "Parte de guardia", "", (), True),
    "maestranza_jorge_diary_2": ("agenda", "", "Diario de Jorge", "", (), True),
    "maestranza_maintenance_report": ("form", "", "Maestranza de San Bernardo", "", (), True),
    "maestranza_nursing_log": ("spiral", "molde", "", "", (), True),
    "maestranza_patient_statement": ("form", "", "Declaración de paciente", "", (), True),
    "maestranza_paz_tape_1": ("chat", "", "Paz · radio", "", (), True),
    "maestranza_paz_tape_2": ("chat", "", "Paz · radio", "", (), True),
    "maestranza_paz_tape_3": ("chat", "", "Paz · radio", "", (), True),
    "maestranza_radio_transcript": ("chat", "", "Canal sanitario", "", (), True),
    "maestranza_surveillance_report": ("form", "", "Informe de vigilancia", "", (), True),
    "maestranza_tomas_file": ("form", "", "Ficha clínica", "", (), True),
    "maestranza_worker_letter": ("letter", "molde", "", "", (), True),
    "maestranza_worker_testimony": ("spiral", "molde", "", "", (), True),
    "maestranza_yard_plan": ("book", "", "Plano general · Patio de la Maestranza", "— 1 —", (), True),
    # ---- Capítulo 5: Centro de Nos (texto sin cambios)
    "nos_asiento15_registro": ("form", "", "Centro de Nos¦", "", ("form", "letter"), True),
    "nos_cinta_final_paz": ("chat", "", "Paz · cinta", "", (), True),
    "nos_ficha_fecha_1": ("form", "", "Centro de Nos", "", (), True),
    "nos_ficha_fecha_2": ("form", "", "Centro de Nos", "", (), True),
    "nos_lista_guardados": ("form", "", "Centro de Nos", "", (), True),
    "nos_notas_turno": ("ledger", "molde", "HORA|NOTA", "", (), True),
    "nos_orden_traslado_vagon": ("form", "", "Centro de Nos", "", (), True),
    "nos_plano_centro": ("book", "", "Centro de Nos · Plano de evacuación", "— 2 —", (), True),
    "nos_registro_rosa": ("form", "", "Centro de Nos", "", (), True),
}


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def tres_lines(did):
    """Líneas `style = ...` para el final de un .tres de documento ("" si no tiene presentación)."""
    if did not in P:
        return ""
    style, hand, header, footer, page_styles, dated = P[did]
    out = "style = %s\n" % q(style)
    if page_styles:
        out += "page_styles = PackedStringArray(%s)\n" % ", ".join(q(x) for x in page_styles)
    if hand:
        out += "hand = %s\n" % q(hand)
    if header:
        out += "header = %s\n" % q(header)
    if footer:
        out += "footer = %s\n" % q(footer)
    if not dated:
        out += "dated = false\n"
    return out
