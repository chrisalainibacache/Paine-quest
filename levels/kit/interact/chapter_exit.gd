extends Interactable
## Salida que cierra un capítulo (p. ej. bajar a la vía). Pregunta antes,
## porque no se puede volver.

@export var chapter: int = 1
@export var required_flags: PackedStringArray = []
@export_multiline var blocked_text: String = "Todavía faltan pasos para abrir la salida."
## Candado de la salida: con `key_item` en la mochila se abre una vez (bandera `unlocked:<lock_id>`); sin ella dice `locked_text`.
@export var key_item: ItemData
@export var lock_id: String = ""
@export_multiline var locked_text: String = ""
## Vacía: no pregunta (la escena de `scene` cierra el capítulo).
@export_multiline var question: String = "¿Seguir? No podré volver."
## Lo que se oye/lee al aceptar, antes de cerrar el capítulo (p. ej. la radio).
@export var before_lines: PackedStringArray = []
## Escena que hay que haber visto antes de salir (LiveCue): si falta, parte al usar la salida.
@export var scene: NodePath
@export var accept_text: String = "SEGUIR"


func _init() -> void:
    prompt = "SEGUIR"


func _play_radio_static() -> void:
    if name.to_lower().contains("radio"):
        Sfx.play("radio_static", global_position, -8.0)


func requirements_met() -> bool:
    for required_flag: String in required_flags:
        if not GameState.has_flag(required_flag):
            return false
    return true


func interact(_player: Player) -> void:
    var cue := get_node_or_null(scene) as LiveCue
    if cue != null and cue.enabled and not cue.was_seen() and not cue.is_running():
        var completed := await cue.play()   # hasta el final: la interacción tiene tomados los controles y es ella la que los devuelve
        if completed and question.is_empty():   # la escena es el final: no se vuelve a jugar
            SceneLoader.end_chapter(chapter)
        return
    if key_item != null and not lock_id.is_empty() and not GameState.has_flag("unlocked:" + lock_id):
        if not GameState.inventory.has_id(key_item.id):
            await Dialogue.say([locked_text if not locked_text.is_empty() else "Está cerrado con llave."])
            return
        GameState.set_flag("unlocked:" + lock_id)
        GameState.inventory.take(key_item, 1)
        Sfx.play("unlock", global_position, -4.0)
        await Dialogue.say(["Usé: %s." % key_item.display_name])
    if not requirements_met():
        await Dialogue.say([blocked_text])
        return
    if question.is_empty() or await Dialogue.ask(question, [accept_text, "TODAVÍA NO"]) == 0:
        if not before_lines.is_empty():
            _play_radio_static()
            await Dialogue.say(Array(before_lines))
        SceneLoader.end_chapter(chapter)
