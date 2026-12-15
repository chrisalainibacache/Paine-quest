class_name DocumentData
extends Resource
## Nota o documento legible. Se guarda en la sección NOTAS de la mochila.

@export var id: String = ""
@export var title: String = ""
## Una entrada por página. Admite BBCode simple: [s]tachón[/s], [i]cursiva[/i], [lb] y [rb] para corchetes.
@export_multiline var pages: PackedStringArray = []
## Presentación del papel (ver ui/reader/document_styles.gd): plain, spiral, agenda, school, book,
## letter, form, crumpled, ticket, ticket_back, sticky, chat, ledger.
@export var style: String = "plain"
## Estilos por página (vacío = todas con `style`). Sirve para un boleto con el reverso a lápiz.
@export var page_styles: PackedStringArray = []
## Letra del autor: "" = la del estilo; apurada, molde, temblorosa, elegante o marcador.
@export var hand: String = ""
## Membrete, encabezado de página, día de agenda, nombre del contacto o columnas del libro ("HORA|ANOTACIÓN").
@export var header: String = ""
## Pie: número de página del libro, número del boleto o sello de un formulario.
@export var footer: String = ""
## true = la fecha/hora al comienzo es parte del documento (agenda, boleto, libro de registro).
@export var dated: bool = true
