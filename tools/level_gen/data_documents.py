"""Documentos de los capítulos 1 a 3 (data/documents/*.tres) con su presentación (doc_presentation.py).
Parte del capítulo 4 y todo el 5 los escriben data_maestranza.py y data_nos.py. Se regeneran con este script:
conserva título y páginas del .tres que ya existe salvo los que se reescriben aquí (TEXTOS)."""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from doc_presentation import P, q, tres_lines
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DOCS = os.path.join(REPO, "data", "documents")

# Reescritos en la voz de quien escribe: sin fecha obligatoria, tachones [s], abreviaturas, letra que se apura, postdata.
# [lb] y [rb] son los corchetes del garabato descrito; [font_size=N] la letra que se achica al apurarse.
TEXTOS = {
    "platform_note": ("Nota arrugada", [
        "El de las 6:30 nunca llegó a Alameda. Mi hermano lo espera allá y [s]no contesta[/s] nadie le contesta. Dicen que hubo un accidente antes de Linderos. [font_size=30]El jefe dice que esperemos adentro.[/font_size]",
        "Hay un hombre tirado en el andén. Dicen que está [s]dormido[/s] curado. No se mueve, pero cuando pasé me siguió con los ojos. [i]No se le acerquen.[/i]"]),
    "station_notice": ("Aviso de la estación", [
        "AVISO A LOS PASAJEROS\n\nPor emergencia sanitaria se suspenden los servicios a Santiago. Se ruega no abandonar la estación. Esta noche pasará un tren de evacuación.\n\n— Jefatura de Estación Paine",
        "Son las once, [s]el tren va atrasado[/s] y no viene ningún tren: cerraron la línea en Buin, lo dijo la radio. La pistola del guardia quedó en la boletería y la llave de la reja de la rampa, en la bodega, al fondo del pasillo de servicio. Cuídense.\n\n— Rosa"]),
    "ticket_log": ("Libro de la boletería", [
        "6:55 — Se cortó la luz 2 min. Volvió sola.\n\n7:05 — Llamaron de Buin: el 6:30 no ha pasado.\n\n7:12 — Volvieron pasajeros del 6:30 por la vía. Uno mordió a otro en el andén. Don Héctor le disparó seis veces y seguía caminando.",
        "7:20 — Don Héctor con el brazo [s]roto[/s] herido. Lo llevamos a la bodega. Dice que tiene frío; le hice un té.\n\n7:40 — Ya no contesta por la puerta. Atranqué esa puerta con tablas y con su arma larga, atravesada. Su pistola y unas balas las dejé aquí, en el escritorio; las otras, en su casillero, con candado. Yo no sé disparar.\n\n— Rosa, boletería"]),
    "station_safe_note": ("Papelito de Rosa", [
        "Raúl: la pistola de don Héctor quedó en el escritorio. [s]Las balas[/s] El arma larga está atrancando la puerta de la bodega, al fondo del pasillo; las demás balas, en su casillero, el H. SOTO. El candado tiene la hora que usted dijo, la de los pasajeros del 6:30: está en el libro, y el reloj de la sala se paró ahí mismo. No se le olvide, que lo conozco.\n\n— Rosa"]),
    "stationmaster_diary": ("Diario del jefe de estación", [
        "El 6:30 quedó volcado en el desvío, antes de Linderos. Jorge, el maquinista, lo metió ahí a propósito: había mordidos en el coche 3. Los que alcanzaron a bajar volvieron caminando por la vía. Llegaron [s]heridos[/s] mordidos y al rato ya no eran ellos.",
        "En la noche llegó un miliciano por la vía, mordido en el cuello. Se sentó en la bodega abrazado a su escopeta y no dejó que lo [s]revisáramos[/s] tocáramos. Le puse candado a la reja de la rampa, para que no suban más desde la vía. La llave queda en el cajón de esta mesa.",
        "Don Héctor se mueve debajo de la frazada. Le hablo y no contesta; se le oyen los dientes. El miliciano tiene una escopeta: pídasela mientras pueda hablar. [font_size=26]Se está levantando, me voy a la of[/font_size]\n\n[i][lb]La letra se tuerce y se corta. Una raya de lápiz cruza la hoja.[rb][/i]"]),
    "carabinero_notebook": ("Libreta del cabo Fuentes", [
        "Llamado a las 6:50 por el tren de las 6:30: incidente en el coche 3. Salimos de Buin a pie por la vía, mi sargento Rojas y yo. Tren volcado en el desvío, antes de Linderos. Nos quedamos con los heridos y no llegó nadie.",
        "A las 22:30 mi sargento me manda a Paine a pedir ayuda. Algo me sigue [s]por el andén[/s] por la vía: alto, mucho más alto que un hombre. Arrastra un fierro. Cada vez que me doy vuelta está un poco más cerca.",
        "En la vía vi un gato durmiendo al lado de uno de ellos, y no lo tocaba. Me mordieron subiendo al andén. [font_size=26]Llegué a la bodega: hay un guardia tapado con una frazada. Me quedan cinco cartuchos.[/font_size]\n\n— Cabo Fuentes, Milicia de Buin. [i]Cumplí.[/i]"]),
    "passenger_ticket": ("Boleto con un mensaje", [
        "Boleto Paine – Alameda, 6:30. Coche 3, asiento 14.",
        "Atrás, escrito con lápiz:\n\n«El caballero del asiento 15 subió en Paine con la mano vendada. Al rato empezó a toser sangre. Le avisé al conductor y se rió.\n\nAhora ya nadie se ríe.»"]),
    "conductor_log": ("Planilla del conductor", [
        "Servicio 6:30 Paine – Alameda. Tren D-16008, maquinista Jorge Muñoz. Pasajeros a bordo: 212.\n\n6:41 — Incidente en el coche 3: un pasajero muerde a otro. Pido apoyo de la milicia en Buin.\n\n6:44 — Ya son 4. Cierro el coche 3 con llave.",
        "6:45 — Guardo la llave del maquinista en el estuche, bajo mi [s]escritorio[/s] asiento. Abre los candados de EFE de la vía.\n\n6:46 — Golpean la puerta del coche 3. Ya no golpean con las manos.\n\n6:47 — Jorge me dice por radio que va a meter el tren al desvío. Que nos afirmemos.\n\n6:48 — [lb]La letra se corta aquí.[rb]"]),
    "engineer_note": ("Nota del maquinista", [
        "No vuelvan al [s]vagón[/s] tren: lo metí al desvío a propósito. Con el coche 3 así, en Alameda no lo paraba nadie. Por la vía al norte se llega a Santiago: caminen de día. Hay algo en la vía, más alto que un hombre, con la cara pelada como calavera y un gancho en vez de mano: camina lento, pero no se cansa, y cuando abre los brazos y grita es que se les va a tirar encima.",
        "Eran 212 y yo elegí por todos. Me mordieron en la mano y ya tengo el frío. Me encierro en el cuarto de relés. Si golpeo, no abran.\n\n— Jorge Muñoz, maquinista del D-16008"]),
    "walkway_note": ("Nota en la pasarela", [
        "Desde aquí arriba se ve el patio entero. Jorge pasó corriendo y me gritó que dejara la vía norte libre, y así la dejé. Hace un rato algo [s]grande[/s] muy alto se quedó parado en el patio, mirando para acá. [font_size=30]Me voy a esconder al drenaje.[/font_size]\n\n— L."]),
    "loco_driver_report": ("Parte del maquinista", [
        "La cañería del estanque se cortó con el choque, 6:52, y el petróleo prendió la locomotora. Cerré las válvulas antes de bajar. Llamé por radio tres veces. Nadie respondió.\n\n— J. M."]),
    "cargo_manifest": ("Manifiesto de carga", [
        "D-16008 / CARGA DE SERVICIO. Munición de servicio para el destacamento de Buin y cartuchos de caza decomisados.",
        "Revisión pendiente: la carga va en la estiba alta del galpón, junto a la pasarela. Retirar antes del [s]último[/s] próximo servicio."]),
    "signal_shift_book": ("Libro de turnos", [
        "6:05 — Carguero a Santiago. Sin novedad.\n\n6:18 — Se cortó el teléfono un rato. Sin novedad.\n\n6:32 — Pasó el 6:30. Sin novedad."]),
    "signal_manual": ("Manual de enclavamientos", [
        "4.2 Maniobras en el desvío. Antes de accionar la palanca 2 (DESVÍO), el cabinero confirma por teléfono que la vía está libre. La palanca 3 (BLOQUEO) no se suelta hasta que el tren haya pasado completo. Toda maniobra se anota en el libro de turnos, con la hora y el nombre de quien la hace.\n\n[i]En el margen, a lápiz: «Ya no se usa. Ahora lo manejan desde Santiago.»[/i]"]),
}

HEAD = '[gd_resource type="Resource" script_class="DocumentData" format=3]\n\n[ext_resource type="Script" path="res://data/documents/document_data.gd" id="1_data"]\n\n[resource]\nscript = ExtResource("1_data")\n'
# Estos los escriben data_maestranza.py y data_nos.py (con la misma presentación).
OTROS = ("maestranza_gate_order", "maestranza_jorge_diary_2", "maestranza_paz_tape_", "maestranza_tomas_file",
         "maestranza_worker_testimony", "maestranza_yard_plan", "nos_")

for did in sorted(P):
    if did.startswith(OTROS):
        continue
    path = os.path.join(DOCS, did + ".tres")
    if did in TEXTOS:
        title, pages = TEXTOS[did]
        title_line = "title = %s\n" % q(title)
        pages_line = "pages = PackedStringArray(%s)\n" % ", ".join(q(p) for p in pages)
    else:
        text = open(path).read()
        title_line = re.search(r"^title = .*\n", text, re.M).group(0)
        pages_line = re.search(r"^pages = .*\n", text, re.M).group(0)
    open(path, "w").write(HEAD + 'id = "%s"\n' % did + title_line + pages_line + tres_lines(did))
print("documentos ok")
