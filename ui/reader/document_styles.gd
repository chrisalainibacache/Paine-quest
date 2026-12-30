extends RefCounted
## Catálogo de presentaciones de documentos: papel, tinta, letra, márgenes y adornos.
## Las fuentes se precargan aquí UNA vez: abrir un documento solo asigna recursos que ya existen.

const FONT_CAVEAT: Font = preload("res://assets/fonts/Caveat.ttf")
const FONT_PATRICK: Font = preload("res://assets/fonts/PatrickHand.ttf")
const FONT_REENIE: Font = preload("res://assets/fonts/ReenieBeanie.ttf")
const FONT_DANCING: Font = preload("res://assets/fonts/DancingScript.ttf")
const FONT_SHADOWS: Font = preload("res://assets/fonts/ShadowsIntoLight.ttf")
const FONT_BASKERVILLE: Font = preload("res://assets/fonts/LibreBaskerville.ttf")
const FONT_COURIER: Font = preload("res://assets/fonts/CourierPrime.ttf")
const FONT_ELITE: Font = preload("res://assets/fonts/SpecialElite.ttf")

## Manos y tipografías por nombre. size = tamaño base de esa letra; la tinta la pone el estilo.
const FONTS := {
    "apurada": {"font": FONT_CAVEAT, "size": 34},        # cursiva rápida
    "molde": {"font": FONT_PATRICK, "size": 29},         # letra de molde
    "temblorosa": {"font": FONT_REENIE, "size": 38},     # trazo fino y tembloroso
    "elegante": {"font": FONT_DANCING, "size": 31},      # cursiva cuidada
    "marcador": {"font": FONT_SHADOWS, "size": 32},      # plumón
    "imprenta": {"font": FONT_BASKERVILLE, "size": 21},  # libros
    "maquina": {"font": FONT_ELITE, "size": 22},         # máquina de escribir gastada
    "boleto": {"font": FONT_COURIER, "size": 25},        # impresora de boletos
}

const SHEET := Vector2(800, 510)

## sheet: tamaño del papel. margin: izquierda, arriba (cabecera), derecha, abajo (pie).
## lines: reglas que corren con el texto (ruled / grid / none). tilt: grados de ángulo máximo.
const STYLES := {
    "plain": {
        "label": "Hoja lisa", "sheet": Vector2(800, 510), "tilt": 0.0, "bg": "plain",
        "paper": Color(0.82, 0.78, 0.66), "edge": Color(0.35, 0.3, 0.22), "ink": Color(0.16, 0.13, 0.1),
        "hand": "", "size": 25, "lead": 0, "margin": Vector4(44, 26, 44, 22), "lines": "none",
    },
    "spiral": {
        "label": "Libreta de espiral", "sheet": Vector2(780, 510), "tilt": 0.0, "bg": "spiral",
        "paper": Color(0.93, 0.91, 0.82), "edge": Color(0.45, 0.42, 0.36), "ink": Color(0.1, 0.14, 0.3),
        "rule": Color(0.45, 0.58, 0.76, 0.6), "accent": Color(0.8, 0.3, 0.3, 0.65),
        "hand": "molde", "size": 29, "lead": 42, "margin": Vector4(104, 0, 36, 0), "pad": 30, "lines": "ruled",
    },
    "agenda": {
        "label": "Agenda", "sheet": Vector2(720, 510), "tilt": 0.0, "bg": "agenda",
        "paper": Color(0.92, 0.88, 0.76), "edge": Color(0.3, 0.2, 0.12), "ink": Color(0.14, 0.12, 0.22),
        "rule": Color(0.5, 0.42, 0.3, 0.45), "accent": Color(0.62, 0.12, 0.12),
        "hand": "elegante", "size": 30, "lead": 40, "margin": Vector4(64, 84, 150, 18), "lines": "ruled",
    },
    "school": {
        "label": "Cuaderno cuadriculado", "sheet": Vector2(760, 510), "tilt": 0.0, "bg": "school",
        "paper": Color(0.95, 0.95, 0.91), "edge": Color(0.55, 0.55, 0.5), "ink": Color(0.12, 0.12, 0.25),
        "rule": Color(0.55, 0.68, 0.85, 0.5), "accent": Color(0.85, 0.3, 0.3, 0.6),
        "hand": "apurada", "size": 33, "lead": 48, "margin": Vector4(88, 0, 30, 0), "pad": 24, "lines": "grid",
    },
    "book": {
        "label": "Libro o manual", "sheet": Vector2(720, 510), "tilt": 0.0, "bg": "book",
        "paper": Color(0.88, 0.83, 0.68), "edge": Color(0.38, 0.32, 0.22), "ink": Color(0.14, 0.12, 0.1),
        "rule": Color(0.4, 0.34, 0.24, 0.5), "accent": Color(0.4, 0.34, 0.24),
        "hand": "imprenta", "size": 20, "lead": 29, "margin": Vector4(76, 48, 52, 44), "lines": "none",
    },
    "letter": {
        "label": "Carta con membrete", "sheet": Vector2(740, 510), "tilt": 0.4, "bg": "letter",
        "paper": Color(0.94, 0.92, 0.85), "edge": Color(0.6, 0.56, 0.46), "ink": Color(0.1, 0.12, 0.28),
        "rule": Color(0.3, 0.3, 0.4, 0.6), "accent": Color(0.2, 0.25, 0.45),
        "hand": "elegante", "size": 30, "lead": 38, "margin": Vector4(54, 92, 50, 20), "margin_plain": Vector4(60, 34, 56, 24), "lines": "none",
    },
    "form": {
        "label": "Formulario a máquina", "sheet": Vector2(760, 510), "tilt": 0.0, "bg": "form",
        "paper": Color(0.9, 0.88, 0.8), "edge": Color(0.5, 0.46, 0.38), "ink": Color(0.12, 0.12, 0.13),
        "rule": Color(0.25, 0.25, 0.28, 0.7), "accent": Color(0.62, 0.14, 0.1, 0.6),
        "hand": "maquina", "size": 22, "lead": 32, "margin": Vector4(46, 78, 46, 20), "margin_plain": Vector4(46, 30, 46, 20), "lines": "none",
    },
    "form_hand": {
        "label": "Formulario escrito a mano", "sheet": Vector2(760, 510), "tilt": 0.0, "bg": "form",
        "paper": Color(0.9, 0.88, 0.8), "edge": Color(0.5, 0.46, 0.38), "ink": Color(0.1, 0.13, 0.36),
        "rule": Color(0.25, 0.25, 0.28, 0.7), "accent": Color(0.62, 0.14, 0.1, 0.6),
        "hand": "molde", "size": 29, "lead": 0, "margin": Vector4(46, 78, 46, 20), "margin_plain": Vector4(46, 30, 46, 20), "lines": "none",
    },
    "crumpled": {
        "label": "Papel arrugado", "sheet": Vector2(700, 480), "tilt": 1.1, "bg": "crumpled",
        "paper": Color(0.79, 0.73, 0.57), "edge": Color(0.38, 0.32, 0.22), "ink": Color(0.14, 0.12, 0.1),
        "rule": Color(0.3, 0.24, 0.14, 0.3), "accent": Color(0.42, 0.28, 0.14, 0.22),
        "hand": "apurada", "size": 34, "lead": 0, "margin": Vector4(54, 40, 50, 36), "lines": "none",
    },
    "ticket": {
        "label": "Boleto de tren", "sheet": Vector2(640, 360), "tilt": 1.2, "bg": "ticket",
        "paper": Color(0.92, 0.85, 0.67), "edge": Color(0.45, 0.36, 0.22), "ink": Color(0.13, 0.11, 0.1),
        "rule": Color(0.4, 0.3, 0.2, 0.6), "accent": Color(0.6, 0.2, 0.15),
        "hand": "boleto", "size": 24, "lead": 0, "margin": Vector4(146, 76, 30, 22), "lines": "none",
    },
    "ticket_back": {
        "label": "Reverso del boleto", "sheet": Vector2(640, 360), "tilt": 1.2, "bg": "ticket_back",
        "paper": Color(0.86, 0.79, 0.61), "edge": Color(0.45, 0.36, 0.22), "ink": Color(0.3, 0.3, 0.34),
        "rule": Color(0.4, 0.3, 0.2, 0.3), "accent": Color(0.5, 0.4, 0.3, 0.35),
        "hand": "molde", "size": 27, "lead": 0, "margin": Vector4(48, 30, 40, 24), "lines": "none",
    },
    "sticky": {
        "label": "Nota adhesiva", "sheet": Vector2(560, 490), "tilt": -2.2, "bg": "sticky",
        "paper": Color(0.97, 0.88, 0.38), "edge": Color(0.7, 0.58, 0.15), "ink": Color(0.18, 0.14, 0.1),
        "rule": Color(0.8, 0.66, 0.18, 0.6), "accent": Color(0.85, 0.72, 0.2),
        "hand": "marcador", "size": 27, "lead": 0, "margin": Vector4(40, 42, 34, 16), "lines": "none",
    },
    "chat": {
        "label": "Mensaje de celular", "sheet": Vector2(460, 510), "tilt": 0.0, "bg": "chat",
        "paper": Color(0.07, 0.08, 0.1), "edge": Color(0.3, 0.32, 0.36), "ink": Color(0.93, 0.94, 0.96),
        "rule": Color(0.18, 0.24, 0.36), "accent": Color(0.2, 0.34, 0.52),
        "hand": "", "size": 23, "lead": 0, "margin": Vector4(18, 84, 18, 66), "lines": "none",
    },
    "ledger": {
        "label": "Libro de registro", "sheet": Vector2(780, 510), "tilt": 0.0, "bg": "ledger",
        "paper": Color(0.87, 0.88, 0.78), "edge": Color(0.2, 0.28, 0.22), "ink": Color(0.12, 0.12, 0.2),
        "rule": Color(0.25, 0.4, 0.35, 0.8), "accent": Color(0.7, 0.2, 0.2, 0.7),
        "hand": "molde", "size": 26, "lead": 0, "margin": Vector4(54, 22, 30, 22), "lines": "none",
    },
}

const DEFAULT_STYLE := "plain"


static func has_style(style_id: String) -> bool:
    return STYLES.has(style_id)


static func get_style(style_id: String) -> Dictionary:
    return STYLES.get(style_id, STYLES[DEFAULT_STYLE])


## Letra efectiva: la del autor si el documento la declara, si no la del estilo. "" = fuente del tema.
static func hand_for(style: Dictionary, hand_override: String) -> String:
    if not hand_override.is_empty() and FONTS.has(hand_override):
        return hand_override
    return String(style.get("hand", ""))


static func font_of(hand_id: String) -> Font:
    return FONTS[hand_id]["font"] if FONTS.has(hand_id) else null


## Estilo que corresponde a la página `index` del documento.
static func style_id_for_page(document: DocumentData, index: int) -> String:
    if index >= 0 and index < document.page_styles.size() and not document.page_styles[index].is_empty():
        return document.page_styles[index]
    return document.style if has_style(document.style) else DEFAULT_STYLE
