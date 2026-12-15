extends SceneTree
## Captura el lector con cada estilo de papel (y los documentos reales de los capítulos 1 y 2).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tools/capture_document_styles.gd -- <carpeta> [solo_estilos]

const SAMPLE_PAGES := [
    "Bajé a la bodega a buscar la llave y no estaba. Alguien se la llevó antes que yo, [s]seguro fue el cabo[/s] no sé quién. Dejé la luz prendida por si vuelven.\\n\\nP.D.: no abran la reja grande.",
]
var _out := ""


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    _out = args[0]
    DirAccess.make_dir_recursive_absolute(_out)
    var only_styles := args.size() > 1 and args[1] == "estilos"
    SaveSystem.save_path = "user://captura.json"
    GameState.new_game()
    var bg := ColorRect.new()
    bg.color = Color(0.07, 0.07, 0.09)
    bg.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.add_child(bg)
    var dialogue := (load("res://ui/dialogue/dialogue.tscn") as PackedScene).instantiate() as Dialogue
    root.add_child(dialogue)
    await process_frame
    var Styles: GDScript = load("res://ui/reader/document_styles.gd")
    for style_id: String in Styles.STYLES:
        var doc := DocumentData.new()
        doc.id = "muestra_" + style_id
        doc.title = "Muestra: " + String(Styles.STYLES[style_id]["label"])
        doc.style = style_id
        doc.header = "VIERNES|HORA|ANOTACIÓN" if false else ""
        doc.pages = PackedStringArray([SAMPLE_PAGES[0].replace("\\n", "\n")])
        await _shot(dialogue, doc, "estilo_" + style_id)
    if not only_styles:
        for file in DirAccess.get_files_at("res://data/documents"):
            if not file.ends_with(".tres"):
                continue
            var document := load("res://data/documents/" + file) as DocumentData
            await _shot(dialogue, document, "doc_" + document.id)
    quit()


func _shot(dialogue: Dialogue, document: DocumentData, prefix: String) -> void:
    Dialogue.read(document)
    await create_timer(0.25).timeout
    for page in dialogue._reader_pages.size():
        await process_frame
        await process_frame
        root.get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%d.png" % [prefix, page + 1]))
        if page < dialogue._reader_pages.size() - 1:
            dialogue._next_reader_page()
            await create_timer(0.15).timeout
    dialogue._close_reader()
    await create_timer(0.15).timeout
    print("captura: ", prefix)
