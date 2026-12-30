extends SceneTree
## Jugador automático: juega los capítulos 1 y 2 completos, desde NUEVA PARTIDA hasta el final del 2, con los controles del
## teléfono y sin saberse el camino (tests/bot/). Falla si se queda pegado, si pierde avance o si un texto o una pista de Leo
## contradice lo que Isabella tiene, hizo o vio (reglas en tests/bot/text_rules.gd). Lo juega de cuatro maneras:
##  - completa: lo recoge, lo lee y lo conversa todo;
##  - apurada: va directo a la salida, no habla con nadie y toma la pistola solo si no queda otra;
##  - mochila: con la mochila siempre llena, y cerrando la app en cada sala nueva;
##  - porfiada: arranca de las emboscadas y vuelve, muere una vez por capítulo y reintenta.
## Uso: godot --headless --fixed-fps 60 --path . -s res://tests/playthrough_test.gd -- [manera ...]   (sin nombre: las cuatro)
## Para mirar qué hizo: PASOS=1 (cada paso), GUION=1 (todo lo que se dijo, en orden) y SEMILLA=n (otra partida).
## CHOQUES=1: además falla si un cuerpo queda dentro de un muro, un riel o un mueble (tests/bot/clip_probe.gd; excepciones aceptadas en
## tests/bot/clip_allow.json). FOTOS=<carpeta>: una foto por cámara y cada 2,5 s de escena (necesita pantalla: xvfb-run, sin --headless).

const BODY := preload("res://tests/bot/bot_body.gd")
const BRAIN := preload("res://tests/bot/bot_brain.gd")
const PROBE := preload("res://tests/bot/clip_probe.gd")
const JUDGE := preload("res://tests/bot/bot_judge.gd")
const WAYS := {
    "completa": {"saves": true},
    "apurada": {"hurried": true, "flees": true, "back_to_title": true},
    "mochila": {"full_bag": true, "reopens": true},
    "porfiada": {"saves": true, "runs_and_returns": true, "dies": true, "back_to_title": true},
}
## Minutos de juego (no de reloj) que puede durar un capítulo jugado por la máquina.
const LIMIT := 60.0

var failures: Array[String] = []
var _body: BODY
var _brain: BRAIN
var _judge: JUDGE
var _finished := false


func _init() -> void:
    preload("res://tests/mix_wait.gd").every_frame(self)
    _run.call_deferred()


func _run() -> void:
    seed(int(OS.get_environment("SEMILLA")) if OS.has_environment("SEMILLA") else 212)   # otra semilla = otra partida
    var wanted := OS.get_cmdline_user_args()
    for way: String in WAYS:
        if wanted.is_empty() or way in wanted:
            _finished = false
            await _play(way)
            if not _finished:
                failures.append("%s: no llegó al final del capítulo 2" % way)
    for failure in failures:
        printerr("FALLA: ", failure)
    print("RESULTADO: %s (%d fallas)" % ["OK" if failures.is_empty() else "ERROR", failures.size()])
    quit(0 if failures.is_empty() else 1)


func _play(way: String) -> void:
    print("== ", way)
    var clock := Time.get_ticks_msec()
    SaveSystem.save_path = "user://jugador_%s.json" % way
    SaveSystem.delete_save()
    preload("res://systems/session_resume.gd").clear_session()
    _judge = JUDGE.new()
    _body = BODY.new(self, _judge)
    _brain = BRAIN.new(_body, _judge, WAYS[way])
    var probe: Node = null
    if OS.get_environment("CHOQUES") != "" or OS.get_environment("FOTOS") != "":
        probe = PROBE.new()
        root.add_child(probe)
    change_scene_to_file("res://ui/title/title_screen.tscn")
    await _wait_scene("title_screen.tscn")
    (current_scene.get_node("Menu/NewGame") as Button).pressed.emit()
    await _wait_scene("main.tscn")
    for chapter: int in [1, 2]:
        var start := _body.frames
        if not await _brain.play_chapter(LIMIT):
            break
        print("  capítulo %d terminado: %.1f min de juego, %d salas, %d golpes, %d rescates; Skull: %d apariciones, %d golpes" % [
            chapter, (_body.frames - start) / 3600.0, _brain.visits.size(), _judge.hits, _judge.rescues, _judge.skull_visits, _judge.skull_hits])
        if not await _end_of(chapter):
            break
    for problem in _judge.problems:
        failures.append("%s: %s" % [way, problem])
    if probe != null:
        var lines: PackedStringArray = probe.report()
        var notes: PackedStringArray = probe.report(true)
        print("  choques: %d, avisos de los que caminan: %d, fotos: %d" % [lines.size(), notes.size(), probe.photos])
        for line in notes:
            print("  AVISO ", line)
        for line in lines:
            print("  CHOQUE ", line)
            if OS.get_environment("CHOQUES") != "":
                failures.append("%s: cuerpo dentro de algo: %s" % [way, line])
        probe.queue_free()
    print("  %s: %d problemas, %d s de reloj" % [way, _judge.problems.size(), (Time.get_ticks_msec() - clock) / 1000])
    if OS.has_environment("GUION"):
        print("\n".join(_judge.said))
    SaveSystem.delete_save()


## Pantalla de fin de capítulo: el avance queda guardado y se sigue al 2, o se termina en suspenso.
func _end_of(chapter: int) -> bool:
    if not await _wait_scene("chapter_end.tscn"):
        _judge.blame("capítulo %d: no aparece la pantalla de fin" % chapter)
        return false
    await _body.seconds(1.0)
    var before := _judge.photo()
    if chapter == 2:
        _finished = true
        return true
    if _brain.style.get("back_to_title", false):
        await _brain.tricks.reboot()   # cierra la app en la pantalla de fin, sin tocar CONTINUAR
        await _wait_scene("title_screen.tscn")
        var button := current_scene.get_node("Menu/Continue") as Button
        if button.disabled:
            _judge.blame("capítulo 1: al cerrar el juego en la pantalla de fin no hay partida para continuar")
            return false
        button.pressed.emit()
    else:
        (current_scene.get_node("Buttons/Continue") as Button).pressed.emit()
    if not await _wait_scene("main.tscn") or not await _body.wait_free(120.0):
        _judge.blame("capítulo 2: no parte")
        return false
    _judge.nothing_lost(before, "entre el capítulo 1 y el 2")
    if _body.room_name() != "track_north":
        _judge.blame("capítulo 2: parte en %s" % _body.room_name())
    _brain.visits.clear()
    return true


func _wait_scene(file: String) -> bool:
    for i in 60 * 20:
        await _body.tick()
        if current_scene != null and current_scene.scene_file_path.ends_with(file):
            return true
    return false
