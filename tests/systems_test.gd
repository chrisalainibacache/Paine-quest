extends "res://tests/test_case.gd"
## Prueba automática (headless) de los sistemas del Hito 3: mochila, recoger,
## notas, puertas y cambio de sala, guardado, persistencia y aviso de Leo.
## Uso: godot --headless --path . -s res://tests/systems_test.gd

const TRACK_NORTH := "res://levels/tracks/track_north.tscn"
const AMMO := preload("res://data/items/ammo_9mm.tres")
const SUSHI := preload("res://data/items/sushi.tres")
const KEY := preload("res://data/items/gate_key.tres")
const PISTOL := preload("res://data/items/pistol.tres")
const CRANK := preload("res://data/items/manivela.tres")
const RUSTED_AXLE := preload("res://data/items/eje_oxidado.tres")
const GATE_HANDLE := preload("res://data/items/manija_reja.tres")
const MAP_STATION := preload("res://data/items/map_station.tres")
const MAP_TRACKS := preload("res://data/items/map_tracks.tres")
const MAP_BUIN := preload("res://data/items/map_buin.tres")
const MAP_MAESTRANZA := preload("res://data/items/map_maestranza.tres")
const WAITING_ROOM := "res://levels/station/waiting_room.tscn"
const TICKET_OFFICE := "res://levels/station/ticket_office.tscn"
const SOUTH_PLATFORM := "res://levels/station/south_platform.tscn"


class FakeAdProvider extends AdProvider:
    var ready := true
    var pending: Callable

    func is_ready() -> bool:
        return ready

    func show(_placement: StringName, on_done: Callable) -> void:
        pending = on_done

    func complete(rewarded: bool) -> void:
        var callback := pending
        pending = Callable()
        if callback.is_valid():
            callback.call(rewarded)


## Los ítems del suelo destellan un instante cada pocos segundos; no brillan todo el rato.
func _pickup_flash_rules() -> void:
    var pickup := Pickup.new()
    pickup.item = load("res://data/items/ammo_9mm.tres") as ItemData
    root.add_child(pickup)
    pickup._time = Pickup.FLASH_LENGTH + 1.0
    pickup._process(0.0)
    _check(not pickup._glint.visible, "brillo: el ítem no brilla todo el tiempo")
    pickup._time = Pickup.FLASH_PERIOD * 3.0 + Pickup.FLASH_LENGTH * 0.5
    pickup._process(0.0)
    _check(pickup._glint.visible, "brillo: el ítem destella un instante cada pocos segundos")
    pickup.queue_free()


## Morir nunca debe saltar de capítulo: el reintento vuelve al punto de ESTA partida.
func _death_retry_rules() -> void:
    var saved_data := GameState.to_data()
    GameState.new_game()
    _check(GameState.run_checkpoint.get("room_path", "") == GameState.START_ROOM,
        "muerte: una partida nueva fija su propio punto de reintento (no usa guardados viejos)")
    GameState.room_path = "res://levels/tracks/track_north.tscn"
    GameState.health = 5
    _check(GameState.restore_checkpoint() and GameState.room_path == GameState.START_ROOM and GameState.health == 100,
        "muerte: el reintento vuelve al inicio de la partida, no al capítulo 2")
    GameState.room_path = "res://levels/buin/checkpoint.tscn"
    GameState.mark_checkpoint()
    GameState.room_path = "res://levels/buin/station.tscn"
    _check(GameState.restore_checkpoint() and GameState.room_path == "res://levels/buin/checkpoint.tscn",
        "muerte: tras guardar, el reintento vuelve a la última máquina de escribir")
    GameState.new_game()
    GameState.flags.erase("cinematic:intro_pending")
    GameState.set_flag("cinematic:res://levels/tracks/track_north.tscn")
    GameState.mark_checkpoint()
    GameState.flags["cinematic:intro_pending"] = true
    GameState.set_flag("cinematic:res://levels/station/platform.tscn")
    GameState.set_flag("intro:res://levels/station/platform.tscn")
    GameState.restore_checkpoint()
    _check(not GameState.has_flag("cinematic:intro_pending"),
        "muerte: el reintento no repite el video de apertura")
    _check(GameState.has_flag("cinematic:res://levels/station/platform.tscn")
        and GameState.has_flag("intro:res://levels/station/platform.tscn"),
        "muerte: el reintento no repite cinemáticas ni intros ya vistas")
    GameState.from_data(saved_data)


func _run() -> void:
    GameState.new_game()
    var weapons := 0
    for i in Inventory.SIZE:
        var item := GameState.inventory.get_item(i)
        if item and item.kind == ItemData.Kind.WEAPON:
            weapons += 1
    _check(weapons == 0 and GameState.equipped == null,
        "P11: una partida nueva empieza sin armas")
    for ammo_id in ["ammo_9mm", "ammo_shells", "ammo_rifle", "ammo_grenades", "ammo_rockets"]:
        _check(not GameState.inventory.has_id(ammo_id), "P11: no se regala munición inicial (%s)" % ammo_id)
    await _start_game("user://test_sistemas.json")
    await _audio_systems()
    _ads_systems()
    _ads_inventory_offers(main.player)
    await _opening_cinematic()
    var player: Player = main.player
    _inventory_rules()
    _chest_rules()
    _puzzle_state()
    _puzzle_interactables()
    _p15_station_puzzles()
    _combine_rules()
    _zone_maps()
    _leo_hint_levels()
    _coop_network()
    _coop_lines()
    await _leo_warns(player)
    _graphics_modes()
    _leo_guides(player)
    _documents_fit()
    _script_text_rules()
    for enemy in main.room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()
    await _story_beats()
    await _fleeing_survivors(player)
    await _pickup_and_note(player)
    await _backpack_menu(player)
    await _doors_and_rooms(player)
    await _locked_door(player)
    await _weapons(player)
    await _chapter_route(player)
    await _chapter_two()
    await _barred_storeroom()
    await _cinematic()
    await _no_return()
    await _footsteps()
    await _ignacia()
    _finish()


## Guion de los capítulos 1 y 2: ninguna línea de diálogo pasa de 70 caracteres ni dice «carabinero» (es la milicia),
## cada hablante sale con su nombre y color, y el fin del capítulo 1 es el mismo en el generador y en el script.
const SCRIPT_TEXT_KEYS := "intro_lines|lines|death_lines|after_lines|repeat_lines|locked_text|one_way_locked_text|question|failed_text|solved_text"
const SCRIPT_MAX_CHARS := 70


func _script_text_rules() -> void:
    var props := RegEx.new()
    props.compile("(?m)^(%s) = (.*)$" % SCRIPT_TEXT_KEYS)
    var literals := RegEx.new()
    literals.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
    var total := 0
    var too_long: Array[String] = []
    var carabinero: Array[String] = []
    for dir in ["res://levels/station/", "res://levels/tracks/"]:
        for file in DirAccess.get_files_at(dir):
            if not file.ends_with(".tscn"):
                continue
            var source := FileAccess.get_file_as_string(dir + file)
            for prop in props.search_all(source):
                for literal in literals.search_all(prop.get_string(2)):
                    var raw := literal.get_string(1).replace("\\\"", "\"")
                    for segment in raw.split("\\n"):
                        total += 1
                        if segment.length() > SCRIPT_MAX_CHARS:
                            too_long.append("%s (%d): %s" % [file, segment.length(), segment])
                        if segment.to_lower().contains("carabinero"):
                            carabinero.append("%s: %s" % [file, segment])
    _check(too_long.is_empty(), "guion: líneas de más de %d caracteres: %s" % [SCRIPT_MAX_CHARS, too_long])
    _check(carabinero.is_empty(), "guion: dice «carabinero» (es la milicia): %s" % [carabinero])
    _check(total > 150, "guion: se revisaron los textos de las salas de los caps. 1 y 2 (%d)" % total)
    # Notas: tampoco dicen «carabinero».
    var notes_with_carabinero: Array[String] = []
    for file in DirAccess.get_files_at("res://data/documents"):
        if file.ends_with(".tres"):
            var document := load("res://data/documents/" + file) as DocumentData
            for page in document.pages:
                if page.to_lower().contains("carabinero"):
                    notes_with_carabinero.append(document.title)
    _check(notes_with_carabinero.is_empty(), "guion: notas que dicen «carabinero»: %s" % [notes_with_carabinero])
    # Cada hablante del guion tiene nombre y color propios.
    for who in ["Isabella", "Leo", "Paz", "Rosa", "Raúl", "Fuentes", "Rojas", "Jorge", "Lucho", "Arturo", "Hernán", "Muchacha", "Pasajero"]:
        _check(Dialogue.SPEAKERS.has(who), "guion: %s tiene color de nombre en la caja" % who)
        _check(Dialogue.speaker_of(who + ": hola") == who, "guion: «%s: » se reconoce como hablante" % who)
    _check(Dialogue.speaker_of("Sin hablante declarado") == "", "guion: una línea sin hablante no tiene nombre")
    _check(Dialogue.SPEAKERS["Isabella"] != Dialogue.SPEAKERS["Leo"] and Dialogue.SPEAKERS["Raúl"] != Dialogue.SPEAKERS["Lucho"],
        "guion: los hablantes se distinguen por color")
    var dialogue: Dialogue = main.get_node("Dialogue")
    dialogue._show_text("Isabella: «Ya, Leo.»")
    _check(dialogue.speaker.visible and dialogue.speaker.text == "ISABELLA" and dialogue.text.text == "«Ya, Leo.»",
        "guion: la caja muestra el nombre de Isabella y quita el prefijo")
    _check(dialogue.speaker.get_theme_color("font_color") == Dialogue.SPEAKERS["Isabella"]
        and dialogue.text.get_theme_color("font_color") == Dialogue.TEXT_COLOR,
        "guion: Isabella colorea solo el nombre")
    dialogue._show_text("Leo: Escucha.")
    _check(dialogue.text.get_theme_color("font_color") == Dialogue.SPEAKERS["Leo"], "guion: Leo sigue con el texto teñido")
    dialogue._show_text("Una línea sin hablante.")
    _check(not dialogue.speaker.visible, "guion: sin hablante no hay nombre")
    # Fin del capítulo 1: el generador (.tscn) y el script dicen lo mismo.
    var chapter_end: Node = (load("res://ui/chapter_end/chapter_end.tscn") as PackedScene).instantiate()
    var texts: Dictionary = (load("res://ui/chapter_end/chapter_end.gd") as GDScript).get_script_constant_map()["TEXTS"]
    _check(chapter_end.get_node("Story").text == texts[1][2], "guion: el fin del capítulo 1 coincide en chapter_end.py y chapter_end.gd")
    _check(str(texts[2][2]).is_empty() and texts[2][0] == "FIN DEL CAPÍTULO 2",
        "guion: el capítulo 2 termina en negro; después del vagón no se cuenta nada más")
    chapter_end.free()


## StoryBeat: suena una sola vez y no se repite; con play_now suena en cuanto se cumple la bandera.
func _story_beats() -> void:
    var room: Room = main.room
    var loader: SceneLoader = main.loader
    var beat := StoryBeat.new()
    beat.name = "TestBeat"
    beat.lines = PackedStringArray(["Línea de prueba."])
    beat.requires_flag = "test:beat_gate"
    beat.once_flag = "beat:test"
    room.add_child(beat)
    SceneLoader.intros_enabled = true
    loader._play_story_beat()
    await _frames(4)
    _check(not Dialogue.is_open(), "story_beat: sin la bandera requerida no suena")
    GameState.set_flag("test:beat_gate")
    loader._play_story_beat()
    await _frames(4)
    _check(Dialogue.is_open() and GameState.has_flag("beat:test"), "story_beat: suena al cumplirse y marca su bandera antes de hablar")
    await _close_dialogues()
    loader._play_story_beat()
    await _frames(4)
    _check(not Dialogue.is_open(), "story_beat: no se repite al volver a entrar")
    # Con intros apagadas (las pruebas) no suena.
    GameState.flags.erase("beat:test")
    SceneLoader.intros_enabled = false
    loader._play_intro()
    await _frames(4)
    _check(not Dialogue.is_open() and not GameState.has_flag("beat:test"), "story_beat: respeta intros_enabled")
    beat.queue_free()
    # play_now: no espera a entrar a una sala.
    var now_beat := StoryBeat.new()
    now_beat.name = "TestBeatNow"
    now_beat.lines = PackedStringArray(["Estallido de prueba."])
    now_beat.requires_flag = "test:now_gate"
    now_beat.once_flag = "beat:test_now"
    now_beat.play_now = true
    room.add_child(now_beat)
    SceneLoader.intros_enabled = true
    await _seconds(0.6)
    _check(not Dialogue.is_open(), "story_beat play_now: espera a su bandera")
    GameState.set_flag("test:now_gate")
    await _seconds(0.6)
    _check(Dialogue.is_open() and GameState.has_flag("beat:test_now"), "story_beat play_now: suena en cuanto se cumple la bandera")
    await _close_dialogues()
    await _seconds(0.6)
    _check(not Dialogue.is_open(), "story_beat play_now: suena una sola vez")
    SceneLoader.intros_enabled = false
    now_beat.queue_free()


## Anuncios: proveedor falso, límites de frecuencia y compra para quitar anuncios.
func _ads_systems() -> void:
    var original_play_time := GameState.play_time
    var saved_enemy_states: Dictionary = {}
    for enemy: Node in get_nodes_in_group("enemies"):
        if enemy is Infected:
            saved_enemy_states[enemy] = enemy.state
            enemy.state = Infected.State.IDLE
    GameState.play_time = 60.0
    Ads.reset_for_tests()
    var provider := FakeAdProvider.new()
    Ads.configure_provider(provider)
    _check(Ads.available(), "anuncios: el proveedor de prueba está disponible tras 60 s de partida")

    var skipped_reward := [true]
    Ads.show_rewarded(&"test", func(was_rewarded: bool) -> void:
        skipped_reward[0] = was_rewarded
    )
    _check(provider.pending.is_valid(), "anuncios: al solicitarlo se abre el proveedor falso")
    provider.complete(false)
    _check(not skipped_reward[0], "anuncios: saltar el anuncio no entrega la recompensa")

    Ads._last_shown_unix = 0.0
    Ads._last_play_time = 0.0
    Ads._chapter_count = 0
    var rewarded := [false]
    Ads.show_rewarded(&"test", func(was_rewarded: bool) -> void:
        rewarded[0] = was_rewarded
    )
    _check(provider.pending.is_valid(), "anuncios: el proveedor permite iniciar otra prueba tras reiniciar el límite")
    provider.complete(true)
    _check(rewarded[0], "anuncios: completar la cuenta regresiva entrega la recompensa")
    _check(not Ads.available(), "anuncios: el enfriamiento impide mostrar otro anuncio")

    Ads._last_shown_unix = Time.get_unix_time_from_system() - Ads.config.cooldown_seconds - 1.0
    GameState.play_time += Ads.config.minimum_play_seconds
    Ads._last_play_time = GameState.play_time - Ads.config.minimum_play_seconds
    Ads._chapter_count = Ads.config.max_per_chapter
    _check(not Ads.available(), "anuncios: se respeta el máximo de tres por capítulo")

    Ads.removed = true
    provider.ready = false
    _check(Ads.available(), "anuncios: quitar publicidad habilita la recompensa sin proveedor")
    var removed_reward := [false]
    Ads.show_rewarded(&"test", func(was_rewarded: bool) -> void:
        removed_reward[0] = was_rewarded
    )
    _check(removed_reward[0] and not provider.pending.is_valid(),
        "anuncios: con publicidad quitada entrega la recompensa sin mostrar anuncio")
    var saved := ConfigFile.new()
    _check(saved.load(GameSettings.SETTINGS_PATH) == OK and bool(saved.get_value("ads", "removed", false)),
        "anuncios: Ads.removed queda persistido en ajustes.cfg")

    Ads.removed = false
    Ads.configure_provider(null)
    Ads.reset_for_tests()
    GameState.play_time = original_play_time
    for enemy: Node in saved_enemy_states:
        if is_instance_valid(enemy):
            enemy.state = saved_enemy_states[enemy]


## Ofertas de mochila: munición escasa, curativo en Peligro y bloqueo durante combate.
func _ads_inventory_offers(player: Player) -> void:
    var original_play_time := GameState.play_time
    var original_health := player.health
    var original_reserve := GameState.inventory.count_of(AMMO)
    var saved_enemy_states: Dictionary = {}
    for enemy: Node in get_nodes_in_group("enemies"):
        if enemy is Infected:
            saved_enemy_states[enemy] = enemy.state
            enemy.state = Infected.State.IDLE

    var combat_enemy: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    main.room.add_child(combat_enemy)
    combat_enemy.state = Infected.State.CHASE
    GameState.play_time = 60.0
    Ads.reset_for_tests()
    var provider := FakeAdProvider.new()
    Ads.configure_provider(provider)
    _check(not Ads.available(), "anuncios: se bloquean durante el combate")
    player.health = 0
    GameState.health = 0
    _check(Ads.available(), "anuncios: la pantalla de muerte permite ofrecer CONTINUAR")
    player.health = original_health
    GameState.health = original_health
    combat_enemy.free()

    GameState.inventory.take(AMMO, 999)
    var menu := (load("res://ui/inventory/inventory_menu.tscn") as PackedScene).instantiate()
    root.add_child(menu)
    menu.call("open", player)
    var reward_heal_button := menu.get_node("Root/Info/RewardHeal") as Button
    Ads.reset_for_tests()
    Ads.configure_provider(provider)
    menu.call("_refresh")
    var offers := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("VER ANUNCIO") and b.is_visible_in_tree())
    _check(offers.is_empty(), "mochila: sin balas y sana, ningún anuncio las ofrece")

    player.health = 20
    GameState.health = 20
    menu.call("_refresh")
    _check(reward_heal_button.visible, "mochila: aparece +1 CURATIVO en Peligro sin curativos")
    for button: Button in menu.get_node("Root/Info/Buttons").get_children():
        _check(not button.get_global_rect().intersects(reward_heal_button.get_global_rect()), "mochila: +1 CURATIVO no tapa %s" % button.text)
    reward_heal_button.pressed.emit()
    _check(provider.pending.is_valid(), "mochila: +1 CURATIVO abre el proveedor")
    provider.complete(true)
    _check(GameState.inventory.count_of(SUSHI) == 1, "mochila: completar el anuncio entrega un curativo")

    _check(main.get_node("HUD/DeathScreen/RewardContinue") is Button,
        "muerte: existe el botón VER ANUNCIO: SEGUIR AQUÍ")
    _check(main.has_method("continue_after_reward"), "muerte: el anuncio sigue en la misma sala con vida llena")
    _death_retry_rules()
    _pickup_flash_rules()

    menu.call("close")
    menu.queue_free()
    GameState.inventory.take(AMMO, 999)
    GameState.inventory.add(AMMO, original_reserve)
    GameState.inventory.take(SUSHI, 999)
    player.health = original_health
    GameState.health = original_health
    GameState.play_time = original_play_time
    Ads.configure_provider(null)
    Ads.reset_for_tests()
    for enemy: Node in saved_enemy_states:
        if is_instance_valid(enemy):
            enemy.state = saved_enemy_states[enemy]


## Cinemática de apertura: una partida nueva la deja pendiente; sin video no cuelga nada.
func _opening_cinematic() -> void:
    _check(GameState.has_flag("cinematic:intro_pending"), "cinemática: una partida nueva deja la apertura pendiente")
    await VideoCinematic.play(main, "res://assets/video/no_existe.ogv", "X", "Y")
    _check(true, "cinemática: un video que no existe se salta sin colgar el juego")
    if ResourceLoader.exists(SceneLoader.OPENING_VIDEO):
        _check(load(SceneLoader.OPENING_VIDEO) is VideoStream, "cinemática: el video de apertura se puede leer")
    _check(not SceneLoader.cinematics_enabled, "cinemática: las pruebas la tienen apagada")


## Audio: muestras reales, alias de armas, fallback sintetizado y director.
func _audio_systems() -> void:
    _check(AudioServer.get_bus_index("Master") == 0 and AudioServer.get_bus_index("Sfx") >= 0
        and AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("Ambience") >= 0
        and AudioServer.get_bus_index("Ui") >= 0, "audio: existen los cinco buses")
    _audio_mix()
    await _audio_pro()
    for sound in ["shot", "shotgun", "assault", "bazooka", "mauser"]:
        _check(Sfx._instance._stream_for(sound) is AudioStreamOggVorbis, "audio: carga muestra OGG para %s" % sound)
    _check(Sfx._instance._choose_stream("assault", []) == Sfx._instance._streams["rifle"],
        "audio: assault cae al sintetizador rifle si falta su OGG")
    _check(Sfx._instance._choose_stream("bazooka", []) == Sfx._instance._streams["launcher"],
        "audio: bazooka cae al sintetizador launcher si falta su OGG")
    _check(Sfx._instance._choose_stream("mauser", []) == Sfx._instance._streams["shot"],
        "audio: mauser cae al sintetizador shot si falta su OGG")
    _check(Sfx._instance._choose_stream("nombre_sin_sonido", []) == null,
        "audio: un nombre sin OGG ni receta no inventa sonido")
    var assault := load("res://data/weapons/assault_rifle.tres") as WeaponData
    var bazooka := load("res://data/weapons/bazooka.tres") as WeaponData
    var mauser := load("res://data/weapons/mauser.tres") as WeaponData
    _check(assault.sound == "assault" and bazooka.sound == "bazooka" and mauser.sound == "mauser",
        "audio: las tres armas nuevas usan sus alias de muestra propios")
    _check(main.get_node_or_null("AudioDirector") != null and AudioDirector._instance != null,
        "audio: el director está integrado en la escena principal")
    var new_fallbacks := {
        "chase": "groan_short", "death": "fall", "rise": "groan", "heavy_step": "fall",
        "groan_far": "groan", "hurt_low": "hurt", "breath_low": "hurt", "door_close": "door",
        "door_metal": "door", "gate_chain": "locked", "heal": "pickup", "radio_static": "typewriter",
    }
    for sound: String in new_fallbacks:
        _check(Sfx._instance._stream_for(sound) is AudioStreamOggVorbis, "audio: carga OGG para %s" % sound)
        _check(Sfx._instance._choose_stream(sound, []) == Sfx._instance._streams[new_fallbacks[sound]],
            "audio: %s conserva fallback sintetizado" % sound)

    AudioDirector.play_music("title")
    _check(AudioDirector.current_music_track() == "title", "audio: la música title se puede seleccionar")
    AudioDirector.play_music("leo")
    _check(AudioDirector.current_music_track() == "leo", "audio: la música leo se puede seleccionar para el epílogo")
    var safe_room := Room.new()
    var typewriter := Node.new()
    typewriter.name = "Typewriter"
    safe_room.add_child(typewriter)
    AudioDirector._instance._on_room_changed(safe_room)
    _check(AudioDirector._instance._chapter_track == "safe" and AudioDirector.current_music_track() == "safe",
        "audio: una sala con máquina de escribir usa la pista safe")
    AudioDirector._instance._on_room_changed(main.room)
    safe_room.free()

    Sfx.reset_play_counts()
    var heavy_infected := Infected.new()
    heavy_infected.data = load("res://data/enemies/infected_heavy.tres") as EnemyData
    heavy_infected._play_chase_sound()
    heavy_infected._play_rise_sound()
    heavy_infected._play_death_sound()
    heavy_infected._play_heavy_step()
    heavy_infected._play_groan(true)
    _check(Sfx.play_count("chase") == 1 and Sfx.play_count("rise") == 1 and Sfx.play_count("death") == 1,
        "audio: persecución rápida, levantarse y muerte solicitan sus sonidos")
    _check(Sfx.play_count("heavy_step") == 1 and Sfx.play_count("groan_far") == 1,
        "audio: infectado pesado y gruñido fuera de cuadro solicitan sus sonidos")
    heavy_infected.free()

    var locked_before := Sfx.play_count("locked")
    var name_only_gate := Door.new()
    name_only_gate.name = "Gate"
    name_only_gate._play_locked_sound()
    _check(Sfx.play_count("locked") == locked_before + 1,
        "audio: el nombre Gate no convierte una puerta de madera en metálica")
    name_only_gate.free()

    var gate := Door.new()
    gate.name = "GateToNorth"
    gate.metal_door = true
    gate._play_locked_sound()
    gate._play_open_sound()
    _check(Sfx.play_count("gate_chain") == 1 and Sfx.play_count("door_metal") == 1,
        "audio: el campo metal_door selecciona cadena y puerta metálica")
    gate.free()

    var heavy_data := load("res://data/enemies/infected_heavy.tres") as EnemyData
    var normal_data := load("res://data/enemies/infected.tres") as EnemyData
    _check(heavy_data != null and heavy_data.heavy, "enemigos: el tipo pesado se define con EnemyData.heavy")
    _check(normal_data != null and not normal_data.heavy, "enemigos: el tipo normal no usa pasos pesados")

    var radio_script := load("res://levels/kit/interact/chapter_exit.gd") as GDScript
    var radio: Interactable = radio_script.new()
    radio.name = "Radio"
    radio.call("_play_radio_static")
    _check(Sfx.play_count("radio_static") == 1, "audio: la radio de Paz solicita estática")
    radio.free()

    var test_player: Player = main.player
    var old_health: int = test_player.health
    var old_controls_locked: bool = test_player.controls_locked
    test_player.controls_locked = false
    test_player.health = 20
    Sfx.reset_play_counts()
    test_player._play_hurt_sound()
    test_player._danger_breath_timer = 0.0
    test_player._update_danger_breath(0.1)
    _check(Sfx.play_count("hurt_low") == 1 and Sfx.play_count("breath_low") == 1,
        "audio: Isabella en Peligro usa quejido y respiración baja")
    test_player.health = old_health
    test_player.controls_locked = old_controls_locked
    test_player._danger_breath_timer = 0.0
    var was_enabled := AudioDirector.enabled
    AudioDirector.enabled = false
    _check(not AudioDirector.enabled, "audio: el director se puede apagar para pruebas")
    AudioDirector.enabled = was_enabled


func _inventory_rules() -> void:
    _check(GameState.inventory.has_id("pistol") and GameState.equipped == PISTOL, "con la pistola, queda equipada")
    _check(GameState.inventory.count_of(AMMO) == 20, "y 20 balas de reserva en la mochila")
    var inventory := Inventory.new()
    _check(inventory.add(AMMO, 70) == 0 and inventory.get_count(0) == 70 and inventory.get_item(1) == null,
        "todas las balas del mismo tipo van en una casilla")
    _check(inventory.take(AMMO, 65) == 65 and inventory.count_of(AMMO) == 5, "sacar balas descuenta de la casilla")
    for i in Inventory.SIZE - 1:
        inventory.add(CRANK)
    _check(inventory.space_for(SUSHI) == 0 and inventory.add(SUSHI) == 1, "con las %d casillas llenas no cabe nada más" % Inventory.SIZE)
    var gate_key: ItemData = load("res://data/items/gate_key.tres") as ItemData
    _check(inventory.add(gate_key) == 0 and inventory.has_id(gate_key.id),
        "las llaves entran aunque la mochila esté llena")
    _check(inventory.key_items.size() == 1 and inventory.space_for(gate_key) > Inventory.SIZE,
        "las llaves se guardan aparte y no consumen casillas")
    _check(inventory.count_of(gate_key) == 1 and inventory.take(gate_key, 1) == 1
        and not inventory.has_id(gate_key.id), "las llaves se pueden consultar y retirar")
    var legacy: Array = []
    for i in Inventory.SIZE:
        legacy.append([])
    legacy[3] = [gate_key.resource_path, 1]
    inventory.from_data(legacy)
    _check(inventory.has_id(gate_key.id) and inventory.get_item(3) == null,
        "un guardado antiguo migra las llaves que estaban en casillas")
    var saved: Array = inventory.to_data()
    var restored := Inventory.new()
    restored.from_data(saved)
    _check(restored.has_id(gate_key.id) and restored.get_item(3) == null,
        "los guardados nuevos restauran llaves separadas y casillas vacías")
    var discard_inventory := Inventory.new()
    discard_inventory.add(AMMO, 20)
    discard_inventory.remove_at(0, 10)
    _check(discard_inventory.count_of(AMMO) == 10, "P11: descartar diez unidades reduce el apilable")
    discard_inventory.remove_at(0, 10)
    _check(discard_inventory.count_of(AMMO) == 0 and discard_inventory.get_item(0) == null,
        "P11: descartar todo libera la casilla")
    var full_inventory := Inventory.new()
    for i in Inventory.SIZE:
        full_inventory.add(PISTOL)
    _check(full_inventory.space_for(SUSHI) == 0, "P11: una mochila llena activa el flujo de elegir descarte")
    var key_only_inventory := Inventory.new()
    key_only_inventory.add(KEY)
    _check(key_only_inventory.space_for(KEY) > 0 and key_only_inventory.has_id(KEY.id),
        "P11: recoger una llave nunca depende del espacio de casillas")


func _leo_warns(player: Player) -> void:
    var leo: Node3D = main.leo
    var lying: Node3D = main.room.get_node("Enemies/Lying")
    # La horda del andén se prueba aparte: aquí solo el que se hace el muerto.
    for enemy in main.room.get_node("Enemies").get_children():
        if str(enemy.name).begins_with("Horde"):
            enemy.free()
    player.global_position = Vector3(-1.6, 0.05, 2.6)
    leo.global_position = Vector3(-0.6, 0.05, 2.0)
    await _seconds(0.8)
    _check(leo.is_alert() and leo.threat == lying, "Leo nota al infectado que se hace el muerto y le bufa")
    player.global_position = Vector3(-5.0, 0.05, 3.0)
    leo.global_position = Vector3(-5.5, 0.05, 3.4)
    await _seconds(0.8)
    _check(not leo.is_alert(), "lejos de los infectados, Leo se calma")


## Leo guía: con Isabella quieta, elige la pista activa de la sala; al encontrar la
## pistola, la pista del andén cambia (de la sala de espera al portón sur).
func _leo_guides(player: Player) -> void:
    var leo: Node3D = main.leo
    var had_pistol_flag := GameState.has_flag("found:pistol")
    GameState.flags.erase("found:pistol")
    var hint: Node3D = leo.active_hint()
    _check(hint != null and hint.name == "LeoWaitingRoom" and leo.has_news(), "Leo: en el andén guía a la sala de espera")
    _check(String(hint.lines[0]).begins_with("Leo: "), "Leo: sus líneas van con su nombre")
    GameState.set_flag("found:pistol")
    hint = leo.active_hint()
    _check(hint != null and hint.name == "LeoGateKey", "Leo: con la pistola, guía al portón sur y a la bodega")
    if not had_pistol_flag:
        GameState.flags.erase("found:pistol")
    var dialogue := main.get_node("Dialogue")
    dialogue._show_text("Leo: Hola, Isabella.")
    _check(dialogue.speaker.visible and dialogue.text.text == "Hola, Isabella.", "Leo: el cuadro de diálogo muestra su nombre")
    dialogue._show_text("Una línea normal.")
    _check(not dialogue.speaker.visible, "diálogo normal sin nombre")


## Todas las notas caben en el papel del lector (se parten solas si son largas).
func _documents_fit() -> void:
    var dialogue := main.get_node("Dialogue")
    for file in DirAccess.get_files_at("res://data/documents"):
        if not file.ends_with(".tres"):
            continue
        var document := load("res://data/documents/" + file) as DocumentData
        var ok := true
        var fitted: PackedStringArray = dialogue.fit_pages(document.pages, document)
        for i in fitted.size():
            dialogue.reader_view.apply_style(document, dialogue._reader_page_styles[i], dialogue._reader_page_sources[i])
            ok = ok and dialogue._fits_on_paper(fitted[i])
        _check(ok, "nota legible sin cortes: %s" % document.title)


## Pantalla DIAG: junta los eventos del juego y los muestra sin errores.
func _diagnostics() -> void:
    Diag.log("prueba de diagnóstico")
    Diag.pace.clear()
    for i in 240:   # cuatro segundos a 60; después cuatro a 20 en otra sala, y vuelve
        Diag.frame("rápida", 1.0 / 60.0)
    for i in 80:
        Diag.frame("lenta", 0.05)
    Diag.frame("rápida", 1.0 / 60.0)
    var report := Diag.pace_report()
    _check(report.size() == 2 and "lenta" in report[0] and " 20 por segundo" in report[0] and " 60 por segundo" in report[1] and "lento  60" in report[1],
        "diagnóstico: dice a cuántos cuadros por segundo anda cada sala, la más lenta primero (%s)" % " | ".join(report))
    _check(Diag.lines.size() > 0 and "prueba de diagnóstico" in Diag.lines[-1], "diagnóstico: guarda los eventos")
    _check("Paine" in Diag.device_info() and "Ventana" in Diag.device_info(), "diagnóstico: informa del aparato")
    var panel := (load("res://ui/diag_panel.gd") as GDScript).new() as CanvasLayer
    main.add_child(panel)
    var label_found := false
    for node in panel.find_children("*", "Label", true, false):
        label_found = label_found or "prueba de diagnóstico" in (node as Label).text
    _check(label_found, "diagnóstico: la pantalla DIAG muestra los eventos")
    panel.free()


## La malla biselada: caras hacia afuera, normales unitarias y cilindros más redondos.
func _bevel_geometry() -> void:
    var mesh := KitBlock.BEVEL.build(Vector3(2.0, 1.0, 0.5)) as ArrayMesh
    var arrays := mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var outward := true
    for i in range(0, indices.size(), 3):
        var a := vertices[indices[i]]
        var b := vertices[indices[i + 1]]
        var c := vertices[indices[i + 2]]
        var facing := (b - a).cross(c - a)
        var normal := normals[indices[i]] + normals[indices[i + 1]] + normals[indices[i + 2]]
        # Godot: sentido horario = cara frontal, así que la normal geométrica mira hacia adentro.
        if facing.dot(normal) >= 0.0:
            outward = false
    _check(outward, "bisel: todas las caras miran hacia afuera")
    var unit := true
    for n in normals:
        unit = unit and is_equal_approx(n.length(), 1.0)
    _check(unit and mesh.get_aabb().size.is_equal_approx(Vector3(2.0, 1.0, 0.5)), "bisel: normales unitarias y mismo tamaño que la caja")
    _check(KitBlock.BEVEL.build(Vector3(2.0, 0.03, 0.5)) is BoxMesh, "bisel: lo muy delgado queda como caja")
    var wheel := CylinderMesh.new()
    wheel.top_radius = 0.42
    wheel.bottom_radius = 0.42
    wheel.radial_segments = 10
    GraphicsSettings._smooth_cylinder(wheel, true)
    var smooth := wheel.radial_segments
    GraphicsSettings._smooth_cylinder(wheel, false)
    _check(smooth >= 24 and wheel.radial_segments == 10, "cilindros: más lados en Moderno y los originales en Retro")


## Interruptor Retro / Moderno: cambia materiales, ambiente y filtro, y vuelve.
func _graphics_modes() -> void:
    var block := main.room.find_children("*", "KitBlock", true, false)[0] as KitBlock
    var mesh := block.get_child(0, true) as MeshInstance3D
    var filter := main.get_node("PS1Filter") as CanvasLayer
    GraphicsSettings.set_modern(true)
    GraphicsSettings.apply(main)
    var mat := mesh.material_override as ShaderMaterial
    # El andén norte tiene fondos prerenderizados: sus muros muestran la imagen.
    var prerendered: Node = main.room.get_node_or_null("PrerenderedBackground")
    # Solo si la sala ya tiene imágenes renderizadas para sus cámaras actuales (si se
    # cambian las cámaras hay que volver a renderizar: ver "update grafica.txt").
    if GraphicsSettings.PRERENDERED.has_backgrounds(main.room):
        _check(prerendered != null and mat.shader == preload("res://shaders/prerendered_projection.gdshader")
            and mat.get_shader_parameter("background") != null, "gráficos modernos: el andén usa su fondo prerenderizado")
    else:
        _check(prerendered == null and mat.shader == GraphicsSettings.MODERN_SHADER,
            "gráficos modernos: sin fondos para estas cámaras, la sala se dibuja en vivo")
    # Las salas sin fondo usan el shader HD con relieve.
    var hd := GraphicsSettings._material(load("res://levels/kit/materials/concrete_wall.tres"), true) as ShaderMaterial
    _check(hd.shader == GraphicsSettings.MODERN_SHADER and hd.get_shader_parameter("normal_tex") != null,
        "gráficos modernos: muros con shader HD y relieve")
    _check(not filter.visible, "gráficos modernos: sin filtro PS1")
    _check(mesh.mesh is ArrayMesh, "gráficos modernos: las cajas tienen las aristas biseladas")
    _one_pass()
    _bevel_geometry()
    _diagnostics()
    var zombie := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    main.room.add_child(zombie)
    _check(_wears_variant(zombie) and zombie._anim.has_animation("z/Zombie_Walk_Fwd"),
        "gráficos modernos: infectado con modelo realista y sus animaciones")
    zombie.free()
    var worker := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    worker.data = load("res://data/enemies/infected_worker.tres")
    main.room.add_child(worker)
    _check(_wears_variant(worker) and worker._anim.has_animation("z/Zombie_Walk_Fwd"),
        "gráficos modernos: obrero con modelo realista y animaciones")
    worker.free()
    GraphicsSettings.set_modern(false)
    GraphicsSettings.apply(main)
    mat = mesh.material_override as ShaderMaterial
    _check(mat.shader == GraphicsSettings.RETRO_SHADER and filter.visible and main.room.get_node_or_null("PrerenderedBackground") == null,
        "gráficos retro: vuelve el look PS1 (sin fondo prerenderizado)")
    _check(mesh.mesh is BoxMesh, "gráficos retro: las cajas vuelven a ser cajas (look PS1)")
    var env := (main.room.get_node("Environment") as WorldEnvironment).environment
    var before := env.adjustment_brightness
    GraphicsSettings.cycle_brightness(main.get_tree())
    _check(env.adjustment_enabled and env.adjustment_brightness != before, "brillo: el botón cambia la luz de la sala")
    for i in GraphicsSettings.BRIGHTNESS_LEVELS.size() - 1:
        GraphicsSettings.cycle_brightness(main.get_tree())
    _check(is_equal_approx(env.adjustment_brightness, before), "brillo: después del último nivel vuelve al primero")


## Con el fondo pintado la pantalla completa se dibuja una sola vez: el lienzo de atrás, el brillo y el resplandor aparte la copiaban tres veces
## más por cuadro, y el teléfono las paga aunque la sala esté vacía (dev-55: «anda lento todo»).
func _one_pass() -> void:
    var world := main.room.get_node("Environment") as WorldEnvironment
    var photo: Node = main.room.get_node("PrerenderedBackground")
    photo.call("_check_camera")
    var air := world.environment
    _check(bool(photo.get("_projecting")), "fondo pintado: la sala muestra su imagen")
    _check(not air.adjustment_enabled and not air.glow_enabled and air.background_mode == Environment.BG_COLOR,
        "fondo pintado: la pantalla se dibuja de una pasada")
    var before := air.tonemap_exposure
    GraphicsSettings.cycle_brightness(self)
    main.room.get_node("PrerenderedBackground").call("_check_camera")
    _check(world.environment.tonemap_exposure > before, "fondo pintado: el botón de brillo aclara la imagen")
    for i in GraphicsSettings.BRIGHTNESS_LEVELS.size() - 1:
        GraphicsSettings.cycle_brightness(self)


func _pickup_and_note(player: Player) -> void:
    var room: Room = main.room
    var ammo := room.get_node("Interactables/Ammo") as Pickup
    player.global_position = ammo.global_position + Vector3(0.7, 0.05, 0.0)
    player.face_direction(Vector3.LEFT, 1.0)
    await _frames(3)
    _check(player.interaction.focus == ammo, "Isabella tiene a mano la caja de balas")
    var action_button: Control = main.get_node("HUD/ActionButton")
    _check(action_button.visible and action_button.label == "RECOGER", "aparece el botón ACCIÓN con «RECOGER»")
    await _tap(&"interact")
    await _frames(3)
    _check(Dialogue.is_open() and paused, "al recoger aparece un mensaje y el juego se pausa")
    await _close_dialogues()
    _check(not paused and not player.controls_locked, "al cerrar el mensaje el juego sigue")
    _check(GameState.inventory.count_of(AMMO) == 30, "las 10 balas quedan en la mochila (hay %d)" % GameState.inventory.count_of(AMMO))
    _check(not is_instance_valid(ammo), "la caja desaparece del suelo")

    var note: Node3D = room.get_node("Interactables/Note")
    player.global_position = Vector3(note.global_position.x, 0.05, 3.9)
    player.face_direction(Vector3.BACK, 1.0)
    await _frames(3)
    _check(player.interaction.focus == note, "Isabella tiene a mano la nota de la banca")
    player.interaction.use(note)
    await _frames(3)
    _check(main.get_node("Dialogue/Reader").visible, "la nota se abre en el lector")
    var dialogue := main.get_node("Dialogue") as Dialogue
    var platform_document := load("res://data/documents/platform_note.tres") as DocumentData
    _check(dialogue.reader_body.text == platform_document.pages[0], "el lector muestra la primera página")
    dialogue.reader_next.pressed.emit()
    await _frames(1)
    _check(dialogue.reader_body.text == platform_document.pages[1], "SIGUIENTE muestra la segunda página")
    dialogue.reader_previous.pressed.emit()
    await _frames(1)
    _check(dialogue.reader_body.text == platform_document.pages[0], "ANTERIOR permite volver a la primera página")
    dialogue.reader_next.pressed.emit()
    await _frames(1)
    dialogue.reader_close.pressed.emit()
    await _frames(2)
    _check(not dialogue.reader.visible, "CERRAR sale del lector de la nota")
    await _close_dialogues()
    _check(GameState.documents.has("res://data/documents/platform_note.tres"), "la nota queda guardada en NOTAS")


func _backpack_menu(player: Player) -> void:
    var menu: CanvasLayer = main.get_node("InventoryMenu")
    await _tap(&"inventory")
    await _frames(2)
    _check(menu.visible and paused, "MOCHILA abre el menú y pausa el juego")
    await _tap(&"inventory")
    await _frames(2)
    _check(not menu.visible and not paused, "MOCHILA otra vez lo cierra")

    player.health = 50
    GameState.inventory.add(SUSHI)
    menu.open(player)
    await _frames(2)
    var sushi_slot := -1
    for i in Inventory.SIZE:
        if GameState.inventory.get_item(i) == SUSHI:
            sushi_slot = i
    menu.select(sushi_slot)
    _check(menu.use_button.text == "COMER" and not menu.use_button.disabled, "el sushi se puede comer")
    Sfx.reset_play_counts()
    menu._use_selected()
    _check(Sfx.play_count("heal") == 1, "audio: comer solicita el sonido heal")
    _check(player.health == 50 + SUSHI.heal_amount and GameState.inventory.count_of(SUSHI) == 0,
        "comer sushi cura (vida: %d) y lo gasta" % player.health)
    # Leer una nota desde NOTAS: mientras está abierta, los toques no llegan
    # a la mochila de abajo (antes la nota se volvía a abrir sola).
    menu._show_tab(true)
    await _frames(2)
    var note_button := menu.notes_list.get_child(0) as Button
    note_button.pressed.emit()
    await _frames(2)
    var blocker: Control = main.get_node("Dialogue/Blocker")
    _check(main.get_node("Dialogue/Reader").visible and blocker.visible and blocker.mouse_filter == Control.MOUSE_FILTER_STOP,
        "la nota se lee desde NOTAS y bloquea los toques a la mochila")
    var dialogue := main.get_node("Dialogue") as Dialogue
    var platform_document := load("res://data/documents/platform_note.tres") as DocumentData
    dialogue.reader_next.pressed.emit()
    await _frames(1)
    _check(dialogue.reader_body.text == platform_document.pages[1], "desde la mochila también se puede cambiar de página")
    dialogue.reader_close.pressed.emit()
    await _frames(2)
    _check(not dialogue.reader.visible, "el botón CERRAR funciona al leer desde la mochila")
    await _close_dialogues()
    _check(not Dialogue.is_open() and paused and menu.visible, "al cerrar la nota se vuelve a la mochila")
    menu._show_tab(false)
    menu.select(0)
    menu._examine_selected()
    _check(menu.examine.visible, "EXAMINAR muestra el ítem en grande")
    menu.close()
    await _frames(2)
    _check(not paused, "cerrar la mochila quita la pausa")


func _doors_and_rooms(player: Player) -> void:
    var platform: Room = main.room
    var door: Door = platform.get_node("Interactables/DoorToWaitingRoom")
    player.global_position = Vector3(3.0, 0.05, 4.3)
    player.face_direction(Vector3.BACK, 1.0)
    await _frames(3)
    _check(player.interaction.focus == door, "Isabella tiene a mano la puerta de la sala de espera")
    Sfx.reset_play_counts()
    player.interaction.use(door)
    await _seconds(1.4)
    _check(Sfx.play_count("door") > 0 and Sfx.play_count("door_close") > 0,
        "audio: abrir y cerrar una puerta solicita sus dos sonidos")
    var room: Room = main.room
    _check(room.scene_file_path == WAITING_ROOM, "la puerta lleva a la sala de espera")
    _check(not is_instance_valid(platform) or not platform.is_inside_tree(), "el andén se descarga")
    _check(player.global_position.distance_to(room.get_spawn("from_platform").origin) < 0.3, "Isabella aparece en la entrada")
    _check(room.get_active_camera() == root.get_viewport().get_camera_3d(), "se activa una cámara de la sala nueva")
    _check(not player.controls_locked, "los controles vuelven tras el fundido")
    _check(player.global_position.distance_to(main.leo.global_position) < 1.5, "Leo entra con Isabella")
    for zone: CameraZone in room.find_children("*", "CameraZone", true, false):
        var misses := await _count_void_rays(zone.get_camera())
        _check(misses == 0, "la cámara %s de la sala de espera no ve huecos (rayos perdidos: %d)" % [zone.name, misses])


    # Máquina de escribir: guardar.
    var typewriter: Interactable = room.get_node("Interactables/Typewriter")
    player.global_position = Vector3(3.0, 0.05, 1.4)
    player.face_direction(Vector3.RIGHT, 1.0)
    await _frames(3)
    _check(player.interaction.focus == typewriter, "Isabella tiene a mano la máquina de escribir")
    player.interaction.use(typewriter)
    await _frames(4)
    _check(Dialogue._instance._asking, "la máquina de escribir pregunta si guardar")
    Dialogue.choose(0)
    await _close_dialogues()
    _check(SaveSystem.has_save(), "la partida queda guardada")

    # Volver al andén: la caja de balas ya no está.
    var back: Door = room.get_node("Interactables/DoorToPlatform")
    GameState.set_flag("found:pistol")   # con la pistola en mano aparecen los infectados del andén
    player.interaction.use(back)
    await _seconds(1.4)
    _check(main.room.scene_file_path == GameState.START_ROOM, "la puerta de vuelta lleva al andén")
    _check(player.global_position.distance_to(main.room.get_spawn("from_waiting_room").origin) < 0.3, "Isabella sale por la puerta de la sala")
    _check(main.room.get_node_or_null("Interactables/Ammo") == null, "lo recogido no vuelve a aparecer")

    # El infectado del andén muere, eso queda anotado, y sigue muerto al volver (la sala de espera es segura: sin infectados).
    var standing: Infected = main.room.get_node("Enemies/Feeding")
    standing.take_hit(100, player.global_position, standing.get_aim_point(), 0.0)
    _check(GameState.has_flag("dead:" + GameState.node_key(standing)), "la muerte del infectado queda anotada")
    var corpse_key := GameState.node_key(standing)
    player.interaction.use(main.room.get_node("Interactables/DoorToWaitingRoom"))
    await _seconds(1.4)
    _check(main.room.get_node_or_null("Enemies") == null or main.room.get_node("Enemies").get_child_count() == 0, "la sala de espera (con máquina de escribir) no tiene infectados")
    player.interaction.use(main.room.get_node("Interactables/DoorToPlatform"))
    await _seconds(1.4)
    var corpse: Infected = main.room.get_node("Enemies/Feeding")
    _check(corpse.state == Infected.State.DEAD and not corpse.is_in_group("enemies"), "el infectado muerto sigue muerto al volver")
    player.interaction.use(main.room.get_node("Interactables/DoorToWaitingRoom"))
    await _seconds(1.4)
    SaveSystem.save_game()   # guarda de nuevo con el infectado ya muerto

    # Cargar la partida restaura la mochila y la sala de la máquina de escribir.
    GameState.inventory.clear()
    GameState.flags.clear()
    _check(SaveSystem.load_game(), "la partida guardada se puede cargar")
    _check(GameState.inventory.count_of(AMMO) == 30 and GameState.equipped == PISTOL, "al cargar vuelve la mochila")
    _check(GameState.room_path == WAITING_ROOM and GameState.spawn_id == "from_platform", "al cargar se vuelve a la sala donde se guardó, por la puerta en que se entró")
    _check(GameState.has_flag("dead:" + corpse_key), "al cargar se recuerdan los infectados muertos")
    GameState.use_spawn_transform = false


func _locked_door(player: Player) -> void:
    var door := Door.new()
    door.key_item = KEY
    door.lock_id = "prueba"
    main.room.add_child(door)
    door.global_position = player.global_position + player.get_forward() * 0.6
    player.interaction.use(door)
    await _close_dialogues()
    _check(door.is_locked(), "sin la llave la puerta sigue cerrada")
    GameState.inventory.add(KEY)
    player.interaction.use(door)
    await _close_dialogues()
    _check(not door.is_locked() and GameState.has_flag("unlocked:prueba"), "con la llave la puerta se abre y queda abierta")
    door.free()
    var test_key: ItemData = KEY.duplicate(true) as ItemData
    test_key.lock_ids = PackedStringArray(["consume_one", "consume_two"])
    GameState.inventory.clear()
    GameState.inventory.add(test_key)
    var first_lock := Door.new()
    first_lock.key_item = test_key
    first_lock.lock_id = "consume_one"
    main.room.add_child(first_lock)
    first_lock.interact(player)
    await _close_dialogues()
    _check(GameState.inventory.has_id(test_key.id), "P11: la llave se conserva mientras queda otra cerradura pendiente")
    var second_lock := Door.new()
    second_lock.key_item = test_key
    second_lock.lock_id = "consume_two"
    main.room.add_child(second_lock)
    second_lock.interact(player)
    await _close_dialogues()
    _check(not GameState.inventory.has_id(test_key.id), "P11: la llave desaparece al abrir todas sus cerraduras")
    _check(GameState.has_flag("unlocked:consume_one") and GameState.has_flag("unlocked:consume_two"),
        "P11: quedan persistidas todas las cerraduras abiertas")
    first_lock.free()
    second_lock.free()


## Recorrido del capítulo: munición del guardia en la boletería, abrir el
## portón con la llave y bajar a la vía.
func _chapter_route(player: Player) -> void:
    GameState.inventory.clear()
    GameState.equipped = null
    GameState.clip = 0
    GameState.flags.clear()
    player.combat.sync_from_state()
    await _frames(2)
    _check(not main.get_node("HUD/AimButton").visible, "sin arma no aparece APUNTAR")

    SceneLoader.go_to(TICKET_OFFICE, "from_waiting_room")
    await _seconds(1.4)
    _check(main.room.scene_file_path == TICKET_OFFICE, "se puede entrar a la boletería")
    var guard_pistol: Pickup = main.room.get_node("Interactables/GuardPistol")
    player.global_position = Vector3(guard_pistol.global_position.x + 0.65, 0.05, guard_pistol.global_position.z)
    player.face_direction(Vector3.LEFT, 1.0)
    await _frames(3)
    _check(player.interaction.focus == guard_pistol, "Isabella tiene a mano la pistola del guardia")
    player.interaction.use(guard_pistol)
    await _close_dialogues()
    _check(GameState.equipped == PISTOL and player.combat.clip == 10,
        "la pistola de boletería queda equipada y cargada")
    _check(GameState.has_flag("found:pistol") and main.get_node("HUD/AimButton").visible,
        "recoger la pistola queda anotado y habilita APUNTAR")
    var guard_ammo: Pickup = main.room.get_node("Interactables/GuardAmmo")
    var ammo_before := GameState.inventory.count_of(AMMO)
    player.global_position = Vector3(guard_ammo.global_position.x + 0.65, 0.05, guard_ammo.global_position.z)
    player.face_direction(Vector3.LEFT, 1.0)
    await _frames(3)
    _check(player.interaction.focus == guard_ammo, "Isabella tiene a mano la munición del guardia")
    player.interaction.use(guard_ammo)
    await _close_dialogues()
    _check(GameState.inventory.count_of(AMMO) > ammo_before, "la munición del guardia queda en la mochila")

    # Con la pistola, el andén ya tiene infectados.
    SceneLoader.go_to(GameState.START_ROOM, "from_south_platform")
    await _seconds(1.4)
    _check(main.room.get_tree().get_nodes_in_group("enemies").size() == 5, "al volver armada, llegaron infectados al andén (2 + la horda)")
    for enemy in main.room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()
    # P15: el portón del andén norte es un atajo de un solo lado; al andén sur se llega por el pasillo y la bodega.
    var gate: Door = main.room.get_node("Interactables/Gate")
    _check(gate.is_locked() and gate.one_way and not gate.one_way_origin, "el portón del andén norte solo se abre desde el andén sur")
    SceneLoader.go_to(SOUTH_PLATFORM, "from_storeroom")
    await _seconds(1.4)
    _check(main.room.scene_file_path == SOUTH_PLATFORM, "por el pasillo y la bodega se llega al andén sur")
    # La bajada a la vía exige solo el candado de la reja (gate_south): cerrada con cadena; al abrir el candado las hojas giran.
    var ramp_gate: Node3D = main.room.get_node("Interactables/RampGate")
    _check(not ramp_gate.is_open() and ramp_gate.get_node("Closed").visible, "la reja de la rampa está cerrada con cadena y candado")
    GameState.set_flag("unlocked:gate_south")
    await _seconds(2.4)
    _check(ramp_gate.is_open() and not ramp_gate.get_node("Closed").visible and ramp_gate.get_node("LeafL").rotation.y > 1.0,
        "al abrir el candado cae la cadena y la reja se abre hacia la vía")

    for enemy in main.room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()
    var exit: Interactable = main.room.get_node("Interactables/TrackExit")
    player.global_position = Vector3(exit.global_position.x, 0.05, exit.global_position.z + 0.7)
    player.face_direction(Vector3.FORWARD, 1.0)
    await _frames(3)
    _check(player.interaction.focus == exit, "Isabella tiene a mano la bajada a la vía")
    player.interaction.use(exit)
    await _frames(4)
    _check(Dialogue._instance._asking, "bajar a la vía pide confirmación")
    Dialogue.choose(0)
    await _seconds(1.2)
    _check(current_scene != null and current_scene.scene_file_path == "res://ui/chapter_end/chapter_end.tscn",
        "bajar a la vía cierra el capítulo 1")
    _check(GameState.has_flag("chapter_done:1"), "el capítulo 1 queda anotado como terminado")


## Armas del arsenal: daño de la escopeta según distancia, ráfaga del fusil,
## cargador propio por arma y explosión que alcanza a varios infectados.
func _weapons(player: Player) -> void:
    for weapon_id: String in ["pistol", "shotgun", "assault_rifle", "mauser",
            "grenade_launcher", "bazooka", "sniper_rifle"]:
        var weapon_data := load("res://data/weapons/%s.tres" % weapon_id) as WeaponData
        _check(weapon_data != null and weapon_data.ammo_item != null
            and weapon_data.clip_size > 0 and weapon_data.burst > 0
            and weapon_data.fire_interval > 0.0 and weapon_data.reload_time > 0.0,
            "arsenal: %s tiene cargador, reserva y tiempos válidos" % weapon_id)
    var shotgun := load("res://data/weapons/shotgun.tres") as WeaponData
    _check(shotgun.damage_at(1.5) == 5 and shotgun.damage_at(9.0) == 1, "la escopeta pega fuerte de cerca y casi nada de lejos")
    for enemy in main.room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()
    var combat := player.combat
    var room: Room = main.room
    player.global_position = Vector3(-4.0, 0.05, 2.5)
    player.model.rotation.y = PI / 2.0

    # Fusil de asalto: un toque = ráfaga de 3.
    var rifle_item := load("res://data/items/assault_rifle.tres") as ItemData
    GameState.inventory.add(rifle_item)
    GameState.inventory.add(load("res://data/items/ammo_rifle.tres"), 30)
    var pistol_clip := combat.clip
    GameState.equip(rifle_item)
    combat.sync_from_state()
    _check(combat.clip == 30 and combat.held != null, "el fusil se equipa con su cargador y su modelo en la mano")
    var dummy: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    room.add_child(dummy)
    dummy.global_position = player.global_position + Vector3(5.0, 0, 0)
    dummy.data = dummy.data.duplicate()
    dummy.health = 100
    Input.action_press(&"aim")
    await _seconds(0.5)
    await _tap(&"fire")
    await _seconds(0.5)
    _check(combat.clip == 27, "una ráfaga del fusil gasta 3 balas (quedan %d)" % combat.clip)
    _check(dummy.health == 97, "cada bala de la ráfaga aplica daño una sola vez (vida %d)" % dummy.health)
    var clip_before_empty := combat.clip
    combat.clip = 0
    GameState.clip = 0
    _check(not combat._fire_one(rifle_item.weapon) and combat.clip == 0,
        "un disparo sin balas no deja el cargador en negativo")
    combat.clip = clip_before_empty
    GameState.clip = clip_before_empty
    Input.action_release(&"aim")
    dummy.free()
    GameState.equip(PISTOL)
    combat.sync_from_state()
    _check(combat.clip == pistol_clip, "al volver a la pistola conserva su cargador (%d)" % combat.clip)

    # Recarga completa y cambio de arma: cada cargador conserva su propio saldo.
    GameState.inventory.add(AMMO, 10)
    combat.clip = 4
    GameState.clip = 4
    var pistol_reserve_before := GameState.inventory.count_of(AMMO)
    combat._start_reload()
    _check(combat.reloading, "la pistola inicia la recarga cuando tiene reserva")
    await _seconds(PISTOL.weapon.reload_time + 0.15)
    _check(not combat.reloading and combat.clip == PISTOL.weapon.clip_size
        and GameState.inventory.count_of(AMMO) == pistol_reserve_before - 6,
        "la recarga completa carga solo las balas disponibles y descuenta seis")

    GameState.equip(rifle_item)
    combat.sync_from_state()
    _check(combat.clip == 27, "cambiar al fusil recupera su cargador independiente")
    GameState.equip(PISTOL)
    combat.sync_from_state()
    _check(combat.clip == 10, "volver a la pistola conserva el cargador recargado")

    # Cambiar de arma durante la recarga la cancela sin consumir reserva.
    combat.clip = 4
    GameState.clip = 4
    var reserve_before_switch := GameState.inventory.count_of(AMMO)
    combat._start_reload()
    GameState.equip(rifle_item)
    combat.sync_from_state()
    _check(not combat.reloading and GameState.inventory.count_of(AMMO) == reserve_before_switch,
        "cambiar de arma interrumpe la recarga sin gastar munición")
    GameState.equip(PISTOL)
    combat.sync_from_state()
    _check(combat.clip == 4, "la pistola conserva el cargador parcial tras interrumpir la recarga")

    # Recibir daño NO interrumpe la recarga (acorralada, Isabella debe poder recargar) y no gasta balas hasta terminar.
    var reserve_before_hit := GameState.inventory.count_of(AMMO)
    combat._start_reload()
    player._invulnerable_time = 0.0
    player.take_damage(1, player.global_position + Vector3.RIGHT)
    _check(combat.reloading and GameState.inventory.count_of(AMMO) == reserve_before_hit,
        "recibir daño no cancela la recarga")
    combat._cancel_reload()
    player.health = Player.MAX_HEALTH
    GameState.health = Player.MAX_HEALTH
    player._hurt_time = 0.0
    player._invulnerable_time = 0.0
    player._action_anim = ""
    player._action_time = 0.0
    player._play("Idle")

    # Una ráfaga se detiene en cuanto Isabella muere durante la pausa entre tiros.
    GameState.equip(rifle_item)
    combat.sync_from_state()
    combat.clip = 3
    GameState.clip = 3
    combat.aiming = true
    player.health = 1
    GameState.health = 1
    player._invulnerable_time = 0.0
    root.get_tree().create_timer(0.03).timeout.connect(func() -> void:
        player.take_damage(1, player.global_position + Vector3.RIGHT)
    )
    await combat._fire()
    _check(not player.is_alive() and combat.clip == 2,
        "morir durante una ráfaga detiene los disparos restantes")
    var clip_after_death := combat.clip
    _check(not combat._fire_one(rifle_item.weapon) and combat.clip == clip_after_death,
        "no se puede disparar durante la animación de muerte")
    player.health = Player.MAX_HEALTH
    GameState.health = Player.MAX_HEALTH
    player._hurt_time = 0.0
    player._invulnerable_time = 0.0
    player._action_anim = ""
    player._action_time = 0.0
    player._play("Idle")
    combat.cancel_actions()

    # Lanzagranadas: una explosión mata a dos infectados juntos.
    var launcher := load("res://data/items/grenade_launcher.tres") as ItemData
    GameState.inventory.add(launcher)
    GameState.equip(launcher)
    combat.sync_from_state()
    var group: Array[Infected] = []
    for i in 2:
        var infected: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
        room.add_child(infected)
        infected.global_position = player.global_position + Vector3(6.0, 0, -0.5 + i * 1.0)
        infected.set_physics_process(false)
        group.append(infected)
    Input.action_press(&"aim")
    await _seconds(0.5)
    await _tap(&"fire")
    await _seconds(1.0)
    Input.action_release(&"aim")
    _check(not group[0].is_alive() and not group[1].is_alive(), "una granada mata a los dos infectados juntos")
    for infected in group:
        infected.free()
    GameState.equip(PISTOL)
    combat.sync_from_state()

    # Infectado rápido: alterna carreras y pausas.
    var runner: Infected = (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate()
    runner.data = load("res://data/enemies/infected_fast.tres")
    room.add_child(runner)
    runner.set_physics_process(false)
    var fastest := 0.0
    var slowest := INF
    for i in 300:
        var speed := runner._chase_speed(0.02)
        fastest = maxf(fastest, speed)
        slowest = minf(slowest, speed)
    _check(fastest >= 1.7 and fastest <= Player.JOG_SPEED * 0.6 and slowest < 1.0, "el infectado rápido se apura a ráfagas, sin correr como atleta (%.1f / %.1f m/s)" % [fastest, slowest])
    runner.free()


## Capítulo 2: continuar desde el fin del capítulo 1 (punto de control), la
## linterna en el apagón, el galpón con la llave del maquinista y el final.
func _chapter_two() -> void:
    var end_screen := current_scene
    _check(end_screen != null and end_screen.has_method("continue_to_next_chapter"), "el fin del capítulo 1 ofrece seguir al capítulo 2")
    main.queue_free()
    await _frames(2)
    end_screen.continue_to_next_chapter()
    await _seconds(2.0)
    main = current_scene
    _check(main != null and main.has_method("retry") and main.room != null, "el capítulo 2 carga")
    if main == null or main.room == null:
        return
    var player: Player = main.player
    _check(main.room.scene_file_path == "res://levels/tracks/track_north.tscn", "el capítulo 2 empieza en la vía norte")
    _check(SaveSystem.has_save() and GameState.has_flag("chapter_started:2"), "al empezar el capítulo 2 se guarda un punto de control")
    var flashlight := player.model.get_node_or_null("Flashlight") as SpotLight3D
    _check(flashlight == null or not flashlight.visible, "en la vía (con luna) la linterna va apagada")

    SceneLoader.go_to("res://levels/tracks/underpass.tscn", "from_convoy")
    await _seconds(1.4)
    flashlight = player.model.get_node_or_null("Flashlight") as SpotLight3D
    _check(main.room.dark and flashlight != null and flashlight.visible, "en el paso bajo nivel (apagón) Isabella enciende la linterna")

    SceneLoader.go_to("res://levels/tracks/convoy_side.tscn", "from_underpass")
    await _seconds(1.4)
    for enemy in main.room.get_tree().get_nodes_in_group("enemies"):
        enemy.free()
    var gate: Door = main.room.get_node("Interactables/ToUnderpass")
    _check(gate.is_locked() and gate.one_way and not gate.one_way_origin, "la reja del paso bajo nivel solo se abre desde abajo")
    var shed: Door = main.room.get_node("Interactables/ToShed")
    _check(shed.is_locked(), "el galpón de carga tiene candado")
    GameState.inventory.add(load("res://data/items/engineer_key.tres"))
    player.interaction.use(shed)
    await _close_dialogues()
    await _seconds(1.4)
    _check(main.room.scene_file_path == "res://levels/tracks/galpon_carga.tscn", "con la llave del maquinista se entra al galpón")

    SceneLoader.go_to("res://levels/tracks/switch_house.tscn", "from_underpass")
    await _seconds(1.4)
    var to_wagon: Door = main.room.get_node("Interactables/ToWagon")
    _check(not to_wagon.is_locked(), "capítulo 2: la salida no exige puzles (la única llave fue la del galpón)")
    player.interaction.use(to_wagon)
    await _close_dialogues()
    await _seconds(1.4)
    _check(main.room.scene_file_path == "res://levels/tracks/vagon_reventado.tscn", "de la casa de cambios se sale al vagón cerrado")
    # La lista del vagón: sin pregunta. La escena entera la mide reel_scene_test; aquí solo el paso al final.
    var exit: Interactable = main.room.get_node("Interactables/TrackExit")
    player.interaction.use(exit)
    await _seconds(1.2)
    _check(current_scene != null and current_scene.scene_file_path == "res://ui/chapter_end/chapter_end.tscn"
        and GameState.has_flag("chapter_done:2"), "tomar la lista del vagón termina el capítulo 2")
    if current_scene and current_scene.has_node("Title"):
        _check(current_scene.get_node("Title").text == "FIN DEL CAPÍTULO 2" and current_scene.get_node("Buttons/Continue").text == "CRÉDITOS"
            and current_scene.get_node("Next").text == "CONTINUARÁ…",
            "fin del capítulo 2 (versión publicada): CONTINUARÁ y créditos, sin seguir al capítulo 3")
        # Con el límite de publicación levantado, el capítulo 3 sigue accesible.
        current_scene.release_last_chapter = 5
        current_scene.continue_to_next_chapter()
        await _seconds(1.5)
        _check(current_scene != null and current_scene.has_node("SceneLoader") and current_scene.room.scene_file_path == "res://levels/buin/bridge.tscn",
            "CONTINUAR lleva al puente del Maipo (capítulo 3)")


## T9: al llegar a la vía norte corre «El que venía detrás», una sola vez, y después se sigue jugando.
func _cinematic() -> void:
    var loader := current_scene.get_node("SceneLoader") as SceneLoader
    GameState.flags.erase("intro:" + TRACK_NORTH)
    loader._place_room(TRACK_NORTH, "start", false)
    var cue := loader.room.get_node("Interactables/SceneVeniaDetras") as LiveCue
    _check(cue.on_arrival and not cue.was_seen(), "T9: la vía norte tiene su escena de llegada")
    # Un infectado pegado a Isabella al empezar la escena no debe quitarle vida.
    var zombie := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    loader.room.add_child(zombie)
    await _frames(3)
    zombie.global_position = loader.player.global_position + Vector3(0.0, 0.0, 0.5)
    zombie.state = Infected.State.CHASE
    var health_before := loader.player.health
    var live_was := LiveCue.enabled
    LiveCue.enabled = true
    SceneLoader.cinematics_enabled = true
    loader.call_deferred("_play_cinematic")
    await _frames(2)
    var zombie_pos := zombie.global_position
    _check(cue.is_running(), "T9: SceneLoader la corre")
    await get_root().get_tree().create_timer(3.0).timeout
    _check(loader.player.health == health_before, "cinemática: el infectado pegado no le quita vida en 3 s (%d -> %d)" % [health_before, loader.player.health])
    _check(zombie.global_position.is_equal_approx(zombie_pos), "cinemática: los infectados quedan congelados")
    _check(cue.is_running(), "T9: la llegada a la sala no la corta")
    cue.scene.call("stop", true)
    await _scene_over(loader, cue)
    _check(zombie.process_mode != Node.PROCESS_MODE_DISABLED and not loader.player.cinematic_immune,
        "cinemática: al terminar vuelven los infectados y el daño")
    zombie.queue_free()
    _check(cue.was_seen(), "T9: al terminar queda vista")
    _check(not loader.player.controls_locked and loader.player.model.visible and loader.leo.visible,
        "T9: al terminar vuelven los controles y los personajes (bloqueado=%s, modelo=%s, leo=%s)"
        % [loader.player.controls_locked, loader.player.model.visible, loader.leo.visible])
    await loader._play_cinematic()
    _check(not cue.is_running(), "T9: no se reproduce una segunda vez")
    # Al llegar, la sala no se puede ver antes que su escena: mostraba el túnel ya tapado (dev-49).
    GameState.flags.erase(cue.once_flag)
    SceneLoader.go_to(TRACK_NORTH, "start")
    var peeked := false
    var began := false
    await _frames(40)
    for i in 600:
        await _frames(1)
        cue = loader.room.get_node_or_null("Interactables/SceneVeniaDetras") as LiveCue if loader.room != null else null
        if cue == null:
            continue
        if cue.is_running() and loader.fade.color.a < 0.01:
            began = true
            await _frames(5)
            cue.scene.call("stop", true)
            break
        peeked = peeked or loader.fade.color.a < 0.99
    _check(began and not peeked, "T9: al llegar a la vía norte no se ve la sala antes de la escena (partió=%s, se vio=%s)" % [began, peeked])
    await _scene_over(loader, cue)
    for i in 240:
        await _frames(1)
        if not loader.busy and loader.fade.color.a < 0.01:
            break
    await _until_free(loader)
    _check(not loader.player.controls_locked and loader.fade.color.a < 0.01, "T9: después de la escena se ve la sala y vuelven los controles")
    # Una partida del dev-49 que ya pasó por aquí no la ve al volver.
    GameState.flags.erase(cue.once_flag)
    GameState.set_flag("intro:" + TRACK_NORTH)
    _check(not cue.is_due(), "T9: una partida que ya conocía la vía norte no la ve al volver")
    SceneLoader.cinematics_enabled = false
    LiveCue.enabled = live_was


## El túnel queda abierto: si Isabella intenta volver, se queda parada en la boca, dice por qué no y mira hacia afuera. Cada vez que lo intenta.
func _no_return() -> void:
    var loader := current_scene.get_node("SceneLoader") as SceneLoader
    var player := loader.player
    var turn_back := loader.room.get_node_or_null("Interactables/TunnelNoReturn")
    _check(turn_back != null, "túnel: la boca tiene su «no debo volver»")
    if turn_back == null:
        return
    await _until_free(loader)
    for attempt in 2:
        var exposed := false   # sin controles y a merced de los infectados
        var breaths := Sfx.play_count("creature_breath")
        player.global_position = Vector3(-6.6, 0.05, 0.0)
        await _frames(6)
        _check(not Dialogue.is_open() and not player.controls_locked, "túnel: fuera de la boca no dice nada (intento %d)" % (attempt + 1))
        for i in 180:
            var to_mouth := Vector2(Vector3.LEFT.dot(player._reference.x), Vector3.LEFT.dot(player._reference.z))
            Input.action_press(&"move_right" if to_mouth.x > 0.0 else &"move_left", absf(to_mouth.x))
            Input.action_press(&"move_back" if to_mouth.y > 0.0 else &"move_forward", absf(to_mouth.y))
            await _frames(1)
            exposed = exposed or (player.controls_locked and player.can_be_hit())
            if Dialogue.is_open():
                break
        for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
            Input.action_release(action)
        _check(Dialogue.is_open() and player.get_speed() < 0.1, "túnel: al intentar volver se queda parada y habla (abierto=%s, v=%.2f)" % [Dialogue.is_open(), player.get_speed()])
        _check(player.global_position.x > -8.45, "túnel: se para sola antes de la boca (x=%.2f)" % player.global_position.x)
        _check(Sfx.play_count("creature_breath") > breaths, "túnel: se oye a la criatura respirar adentro")
        await _close_dialogues()
        for i in 90:
            await _frames(1)
            if not player.controls_locked:
                break
            exposed = exposed or player.can_be_hit()
        _check(not exposed, "túnel: mientras no la deja moverse no le pueden pegar")
        _check(not player.cinematic_immune, "túnel: al devolverle los controles vuelve a ser vulnerable")
        _check(not player.controls_locked and player.get_forward().x > 0.5, "túnel: vuelven los controles y queda mirando hacia afuera (%.2f)" % player.get_forward().x)


## Espera a que la escena termine de verdad (no un número fijo de cuadros: con la máquina cargada varía).
func _scene_over(loader: SceneLoader, cue: LiveCue) -> void:
    for i in 600:
        if not cue.is_running() and not loader.player.controls_locked:
            return
        await _frames(1)


func _until_free(loader: SceneLoader) -> void:
    for i in 240:
        if not loader.busy and not loader.player.controls_locked:
            return
        await _frames(1)


## La puerta de la bodega, trancada con el fusil y dos tablas: antes ella atravesaba las tablas, la barra le quedaba a la espalda y el botón
## ya no ofrecía el fusil (dev-49).
func _barred_storeroom() -> void:
    var loader := current_scene.get("loader") as SceneLoader
    GameState.flags.erase("unlocked:station_latch_removed")
    SceneLoader.go_to("res://levels/station/service_corridor.tscn", "from_platform")
    await _frames(60)
    await _until_free(loader)
    for enemy in get_root().get_tree().get_nodes_in_group("enemies"):
        enemy.queue_free()
    var player := loader.player
    for z: float in [-0.55, 0.0, 0.55]:
        player.global_position = Vector3(4.6, 0.05, z)
        for i in 90:
            player.move_and_collide(Vector3(0.04, 0.0, 0.0))
        _check(player.global_position.x < 5.1, "bodega trancada: las tablas la detienen (x=%.2f, z=%.2f)" % [player.global_position.x, z])
        for yaw: float in [50.0, 90.0, 130.0]:
            player.model.rotation.y = deg_to_rad(yaw)
            await _frames(3)
            var focus: Interactable = player.interaction.focus
            _check(focus != null and focus.name == "FallenBar", "bodega trancada: desde z=%.2f mirando a %d° el botón saca el fusil (%s)" % [z, yaw, focus.name if focus else "nada"])
    GameState.set_flag("found:pistol")
    GameState.inventory.clear()
    player.interaction.use(player.interaction.focus)
    await _close_dialogues()
    _check(GameState.inventory.has_id("assault_rifle") and GameState.has_flag("unlocked:station_latch_removed"), "bodega: al sacar la barra se lleva el fusil")
    await _frames(40)
    player.global_position = Vector3(4.0, 0.05, 0.0)
    for i in 40:
        player.move_and_collide(Vector3(0.04, 0.0, 0.0))
    _check(player.global_position.x > 5.1, "bodega: sin las tablas se llega a la puerta (x=%.2f)" % player.global_position.x)


## Pasos por piso: el metadato `surface` manda y, sin él, es concreto; el paso suena con el nombre del piso.
func _footsteps() -> void:
    var fs := load("res://actors/player/footsteps.gd")
    var floor_body := StaticBody3D.new()
    floor_body.set_meta("surface", "wood")
    _check(fs.surface_of(floor_body) == "wood", "pasos: el metadato surface define el piso")
    floor_body.set_meta("surface", "lava")
    _check(fs.surface_of(floor_body) == "concrete", "pasos: un piso desconocido cae en concreto")
    _check(fs.surface_of(StaticBody3D.new()) == "concrete", "pasos: sin metadato es concreto")
    floor_body.free()
    var player := (current_scene.get_node("SceneLoader") as SceneLoader).player
    var steps := player.get_node_or_null("Footsteps")
    _check(steps != null, "pasos: Isabella tiene su componente Footsteps")
    if steps:
        Sfx.reset_play_counts()
        steps.step()
        var played := 0
        for surface: String in fs.SURFACES:
            played += Sfx.play_count("step_" + surface)
        _check(played == 1, "pasos: un paso suena una vez con el nombre del piso")
    for surface: String in fs.SURFACES:
        for i in range(1, 5):
            _check(ResourceLoader.exists("res://assets/audio/sfx/step_%s_%d.ogg" % [surface, i]), "pasos: existe step_%s_%d.ogg" % [surface, i])


## Ignacia (jugadora 2): el modelo con esqueleto carga, comparte las animaciones de Isabella y puede llevar arma.
func _ignacia() -> void:
    var previous := GameSettings.get_character()
    GameSettings.set_character("ignacia")
    var player := (load("res://actors/player/player.tscn") as PackedScene).instantiate() as Player
    current_scene.add_child(player)
    await _frames(2)
    _check(player.model.scene_file_path == "res://assets/characters/ignacia/ignacia.glb", "Ignacia: el jugador usa su modelo")
    var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    _check(skeleton != null and skeleton.find_bone("RightHand") >= 0, "Ignacia: tiene esqueleto humanoide con mano derecha")
    var idle := player.anim.get_animation("cony/Idle")
    var resolved := 0
    for t in idle.get_track_count():
        if player.model.get_node_or_null(String(idle.track_get_path(t)).get_slice(":", 0)) != null:
            resolved += 1
    _check(idle.get_track_count() > 0 and resolved == idle.get_track_count(), "Ignacia: las animaciones de Isabella encajan en su esqueleto (%d/%d)" % [resolved, idle.get_track_count()])
    player.queue_free()
    GameSettings.set_character(previous)
    await _frames(1)


## P11-d: baúl compartido y guardado persistente.
func _chest_rules() -> void:
    _check(GameState.chest.capacity == 24, "P11: el baúl tiene 24 casillas")
    var full_chest := Inventory.new(24)
    for i in 24:
        full_chest.add(PISTOL)
    _check(full_chest.count_of(PISTOL) == 24 and full_chest.space_for(SUSHI) == 0,
        "P11: las 24 casillas del baúl admiten objetos independientes")
    var previous: Dictionary = GameState.to_data()
    GameState.chest.clear()
    GameState.chest.add(AMMO, 25)
    var saved: Dictionary = GameState.to_data()
    GameState.chest.clear()
    GameState.from_data(saved)
    _check(GameState.chest.count_of(AMMO) == 25, "P11: el baúl compartido se guarda y restaura")
    var legacy: Dictionary = previous.duplicate(true)
    legacy.erase("chest")
    GameState.from_data(legacy)
    _check(GameState.chest.count_of(AMMO) == 0, "P11: un guardado antiguo carga con el baúl vacío")
    GameState.from_data(previous)


## P9-d: codec puro, validación de transporte y carga del menú cooperativo.
func _coop_network() -> void:
    var encoded: Dictionary = NetMessages.encode("ping", {"nonce": 7, "sent_msec": 12})
    _check(bool(encoded.get("ok", false)), "P9: el codec codifica un ping válido")
    var decoded: Dictionary = NetMessages.decode(encoded.get("message", {}))
    _check(bool(decoded.get("ok", false)) and decoded.get("kind", "") == "ping",
        "P9: el codec decodifica el ping")
    _check(decoded.get("fields", {}).get("nonce", -1) == 7, "P9: el codec conserva los campos")

    var unknown: Dictionary = NetMessages.encode("unknown", {})
    _check(not bool(unknown.get("ok", false)), "P9: el codec rechaza tipos desconocidos")
    var extra: Dictionary = {"protocol_version": NetMessages.PROTOCOL_VERSION,
        "kind": "ping", "fields": {"nonce": 1, "sent_msec": 2, "admin": true}}
    _check(not bool(NetMessages.decode(extra).get("ok", false)),
        "P9: el codec rechaza campos no permitidos")
    var wrong_type: Dictionary = {"protocol_version": NetMessages.PROTOCOL_VERSION,
        "kind": "ping", "fields": {"nonce": "7", "sent_msec": 2}}
    _check(not bool(NetMessages.decode(wrong_type).get("ok", false)),
        "P9: el codec rechaza tipos de campo incorrectos")
    var wrong_version: Dictionary = {"protocol_version": 999, "kind": "ping",
        "fields": {"nonce": 1, "sent_msec": 2}}
    _check(not bool(NetMessages.decode(wrong_version).get("ok", false)),
        "P9: el codec rechaza versiones incompatibles")
    var oversized: Dictionary = NetMessages.encode("event",
        {"event_id": 1, "kind": "large", "payload": {"text": "x".repeat(70000)}})
    _check(not bool(oversized.get("ok", false)), "P9: el codec limita el tamaño de los mensajes")

    _check(NetMessages.is_valid_ipv4("192.168.1.20") and not NetMessages.is_valid_ipv4("256.168.1.20"),
        "P9: valida direcciones IPv4 y rechaza octetos fuera de rango")
    var session_script: Script = load("res://systems/net/net_session.gd") as Script
    var session: Node = session_script.new()
    _check(session.call("join", "esto-no-es-una-ip", 7777) == ERR_INVALID_PARAMETER,
        "P9: la sesión rechaza una IP inválida")
    _check(session.call("host", 0) == ERR_INVALID_PARAMETER,
        "P9: la sesión rechaza un puerto fuera de rango")
    session.free()

    var menu: PackedScene = load("res://ui/coop/coop_menu.tscn") as PackedScene
    _check(menu != null, "P9: el menú cooperativo carga como PackedScene")
    if menu != null:
        var instance: Control = menu.instantiate() as Control
        _check(instance != null and instance.has_node("Panel/Layout/TestPanel/Ping"),
            "P9: el menú contiene el panel de ping")
        if instance != null:
            instance.free()


## P9-e: las líneas de Ignacia solo aparecen cuando la partida es cooperativa.
func _coop_lines() -> void:
    var lines: CoopLines = load("res://data/coop/ignacia_lines.tres") as CoopLines
    _check(lines != null and lines.entries.size() >= 35, "P9: el recurso de líneas de Ignacia contiene el guion cooperativo")
    GameState.cooperative = false
    _check(lines.lines_for("station/platform", "coop_intro").is_empty(),
        "P9: una partida individual no muestra líneas de Ignacia")
    GameState.cooperative = true
    var intro: PackedStringArray = lines.lines_for("station/platform", "coop_intro")
    _check(intro.size() == 9, "P9: el encuentro de Ignacia devuelve las nueve líneas aprobadas")
    _check(lines.lines_for("station/ticket_office", "pistol").size() == 1,
        "P9: las líneas se filtran por sala y disparador")
    var forbidden: int = 0
    for entry: Dictionary in lines.entries:
        var line: String = String(entry.get("text", ""))
        if line.contains("Skull") or line.contains("skull") or line.contains("net_session") or line.contains("GameState"):
            forbidden += 1
    _check(forbidden == 0, "P9: los textos no revelan nombres internos ni el nombre de diseño de la criatura")
    GameState.cooperative = false


## P12-a: progreso de puzzles persistente y aislado por instancia.
func _puzzle_state() -> void:
    var definition := PuzzleData.new()
    definition.id = "test_code_lock"
    definition.puzzle_type = PuzzleData.PuzzleType.CODE_LOCK
    definition.code = "0712"
    _check(definition.is_valid(), "P12: PuzzleData valida una cerradura numérica de cuatro dígitos")
    definition.puzzle_type = PuzzleData.PuzzleType.LEVER_SEQUENCE
    definition.sequence = PackedStringArray(["north", "west", "east"])
    _check(definition.is_valid(), "P12: PuzzleData valida una secuencia de palancas")
    definition.puzzle_type = PuzzleData.PuzzleType.FUSE_BOX
    definition.required_items = PackedStringArray(["fuse_a", "fuse_b"])
    _check(definition.is_valid(), "P12: PuzzleData valida los objetos requeridos")

    PuzzleState.reset_puzzle("p12_test")
    PuzzleState.set_code_solved("p12_test")
    PuzzleState.set_fuse_installed("p12_test", "fuse_a")
    PuzzleState.set_fuse_installed("p12_test", "fuse_b")
    PuzzleState.set_lever_sequence_progress("p12_test", 2)
    var first_search: bool = PuzzleState.mark_container_searched("p12_test")
    var second_search: bool = PuzzleState.mark_container_searched("p12_test")
    _check(PuzzleState.is_code_solved("p12_test"), "P12: la cerradura registra su código resuelto")
    _check(PuzzleState.installed_fuse_count("p12_test") == 2,
        "P12: los fusibles instalados se cuentan por instancia")
    _check(PuzzleState.get_lever_sequence_progress("p12_test") == 2,
        "P12: la secuencia conserva el avance de palancas")
    _check(first_search and not second_search and PuzzleState.is_container_searched("p12_test"),
        "P12: REGISTRAR solo se marca como primera búsqueda una vez")

    _check(SaveSystem.save_game(), "P12: el estado de puzzles se puede guardar")
    PuzzleState.reset_puzzle("p12_test")
    _check(SaveSystem.load_game(), "P12: el estado de puzzles se puede cargar")
    _check(PuzzleState.is_code_solved("p12_test")
        and PuzzleState.installed_fuse_count("p12_test") == 2
        and PuzzleState.get_lever_sequence_progress("p12_test") == 2
        and PuzzleState.is_container_searched("p12_test"),
        "P12: códigos, fusibles, palancas y contenedores sobreviven al guardado")
    _check(not PuzzleState.is_code_solved("p12_other"),
        "P12: el progreso queda aislado por identificador de puzzle")
    PuzzleState.reset_puzzle("p12_test")


## P12-b: los interactuables nuevos validan sus recursos y su progreso.
func _puzzle_interactables() -> void:
    var code_data := PuzzleData.new()
    code_data.id = "p12_code_interactable"
    code_data.puzzle_type = PuzzleData.PuzzleType.CODE_LOCK
    code_data.code = "0712"
    var code_lock := CodeLock.new()
    code_lock.puzzle = code_data
    _check(code_lock.can_interact(), "P12: la cerradura acepta un PuzzleData válido")

    var fuse_data := PuzzleData.new()
    fuse_data.id = "p12_fuse_interactable"
    fuse_data.puzzle_type = PuzzleData.PuzzleType.FUSE_BOX
    fuse_data.required_items = PackedStringArray(["fuse_a", "fuse_b"])
    var fuse_box := FuseBox.new()
    fuse_box.puzzle = fuse_data
    _check(fuse_box.can_interact(), "P12: el tablero acepta una lista de fusibles")

    var sequence_data := PuzzleData.new()
    sequence_data.id = "p12_lever_interactable"
    sequence_data.puzzle_type = PuzzleData.PuzzleType.LEVER_SEQUENCE
    sequence_data.sequence = PackedStringArray(["north", "west", "east"])
    var lever := Lever.new()
    lever.puzzle = sequence_data
    lever.lever_id = "north"
    _check(lever.can_interact(), "P12: una palanca se vincula con la secuencia configurada")
    PuzzleState.reset_puzzle(sequence_data.id)
    _check(LeverSequence.register_lever(sequence_data, "north", "p12_test_gate")
        == LeverSequence.Result.RESULT_PROGRESS, "P12: la primera palanca correcta avanza la secuencia")
    _check(LeverSequence.register_lever(sequence_data, "east") == LeverSequence.Result.WRONG
        and PuzzleState.get_lever_sequence_progress(sequence_data.id) == 0,
        "P12: una palanca fuera de orden reinicia el progreso")
    LeverSequence.register_lever(sequence_data, "north", "p12_test_gate")
    LeverSequence.register_lever(sequence_data, "west", "p12_test_gate")
    var final_result: int = LeverSequence.register_lever(sequence_data, "east", "p12_test_gate")
    _check(final_result == LeverSequence.Result.RESULT_SOLVED
        and GameState.has_flag("unlocked:p12_test_gate"),
        "P12: completar el orden abre la bandera de la puerta")

    var container_data := PuzzleData.new()
    container_data.id = "p12_container_interactable"
    container_data.puzzle_type = PuzzleData.PuzzleType.CONTAINER
    var container := SearchContainer.new()
    container.puzzle = container_data
    _check(container.can_interact() and container.prompt == "REGISTRAR",
        "P12: el contenedor presenta la acción REGISTRAR")

    var reverse_door := Door.new()
    reverse_door.one_way = true
    reverse_door.one_way_origin = false
    reverse_door.lock_id = "p12_one_way_test"
    _check(reverse_door.is_locked(), "P12: la puerta de un solo lado bloquea el acceso inverso antes de abrirse")
    GameState.set_flag("one_way_open:p12_one_way_test")
    _check(not reverse_door.is_locked(), "P12: el lado opuesto queda habilitado después de abrir el atajo")
    GameState.flags.erase("one_way_open:p12_one_way_test")
    GameState.flags.erase("unlocked:p12_test_gate")

    var flag_door: Door = Door.new()
    flag_door.requires_flag = true
    flag_door.lock_id = "p15_flag_lock_test"
    _check(flag_door.is_locked(), "P15: puerta por bandera comienza bloqueada")
    GameState.set_flag("unlocked:p15_flag_lock_test")
    _check(not flag_door.is_locked(), "P15: puerta por bandera se abre al completar el puzzle")
    GameState.flags.erase("unlocked:p15_flag_lock_test")

    code_lock.free()
    fuse_box.free()
    lever.free()
    container.free()
    reverse_door.free()
    flag_door.free()


## P15-c: el capítulo 1 tiene un solo cerrojo con llave (la reja), un casillero con clave (la metralleta) y la escopeta suelta.
func _p15_station_puzzles() -> void:
    var safe_data: PuzzleData = load("res://data/puzzles/station_safe.tres") as PuzzleData
    var locker_code: PuzzleData = load("res://data/puzzles/station_locker_code.tres") as PuzzleData
    var locker_data: PuzzleData = load("res://data/puzzles/station_gate_locker.tres") as PuzzleData
    _check(safe_data != null and safe_data.is_valid() and safe_data.puzzle_type == PuzzleData.PuzzleType.CONTAINER,
        "P15: la caja fuerte de la boletería ya no tiene clave (es un contenedor)")
    _check(locker_code != null and locker_code.is_valid() and locker_code.code == "0712",
        "P15: el casillero de don Héctor se abre con 0712")
    _check(locker_data != null and locker_data.is_valid(),
        "P15: el cajón de la mesa de Raúl tiene recurso válido")
    _check(not FileAccess.file_exists("res://data/puzzles/station_fuses.tres")
        and not FileAccess.file_exists("res://data/items/fuse_station_a.tres")
        and not FileAccess.file_exists("res://data/puzzles/station_cistern.tres"),
        "P15: el tablero de fusibles y la cisterna ya no son puzles")

    GameState.flags.erase(VendingNoise.NOISE_FLAG)
    _check(VendingNoise.attenuate_footstep_radius(4.0) == 4.0,
        "P15: sin máquina encendida, los pasos conservan su radio normal")
    GameState.set_flag(VendingNoise.NOISE_FLAG)
    _check(VendingNoise.attenuate_footstep_radius(4.0) == 1.0,
        "P15: el zumbido de máquina atenúa el radio de los pasos al 25 por ciento")
    GameState.flags.erase(VendingNoise.NOISE_FLAG)

    # La salida del capítulo 1 es la reja de la rampa: solo el candado (gate_key).
    var south_room := (load(SOUTH_PLATFORM) as PackedScene).instantiate()
    var track_exit: Node = south_room.get_node("Interactables/TrackExit")
    _check(track_exit.key_item == KEY and track_exit.lock_id == "gate_south" and track_exit.required_flags.is_empty(),
        "P15: TrackExit del andén sur pide solo el candado (gate_key)")
    _check(south_room.get_node_or_null("Interactables/RampBarrierLift") == null, "P15: la pluma de la rampa ya no depende de la energía")
    south_room.free()
    var storeroom := (load("res://levels/station/storeroom.tscn") as PackedScene).instantiate()
    var drawer: Node = storeroom.get_node("Interactables/TableDrawer")
    _check(drawer.content_item_ids == PackedStringArray(["gate_key"]), "P15: el cajón de la bodega guarda la llave del portón")
    _check(drawer.shows_at != Vector3.ZERO and drawer.position.distance_to(storeroom.get_node("Interactables/Diary").position * Vector3(1, 0, 1)) > 0.8,
        "P15: la llave se ve en el cajón abierto y la agenda no la tapa (dev-49)")
    var fuentes: Node3D = storeroom.get_node("Enemies/Fuentes")
    var fuentes_talk: Node = fuentes.get_node("Survivor")
    _check(fuentes.start_state == "dying" and fuentes.corpse_pose == "sit_wall" and fuentes_talk.gives_item == "shotgun"
        and fuentes_talk.gives_flag == "found:shotgun" and fuentes_talk.rise_flag == "puzzle:station_gate_locker:container_searched"
        and fuentes_talk.rise_after_s == 25.0 and fuentes_talk.survivor_id == "fuentes",
        "el cabo Fuentes (milicia) está moribundo contra la pared y entrega la escopeta con found:shotgun al hablar")
    _check(storeroom.get_node_or_null("Interactables/CorpseShotgun") == null and storeroom.get_node_or_null("Interactables/CarabineroLook") == null,
        "la escopeta ya no se registra en un cadáver: la entrega Fuentes")
    _check(storeroom.get_node_or_null("Interactables/TableShotgun") == null, "la escopeta ya no está sobre la mesa")
    storeroom.free()
    var corridor := (load("res://levels/station/service_corridor.tscn") as PackedScene).instantiate()
    var locker: Node = corridor.get_node("Interactables/HectorLocker")
    _check("ammo_rifle" in locker.content_item_ids and locker.required_flag == "puzzle:station_locker_code:code_solved",
        "P15: el casillero de Héctor guarda más balas del fusil y 9 mm, tras la clave")
    var long_gun: Node = corridor.get_node("Interactables/LongGun")
    var bar: Node = corridor.get_node("Interactables/FallenBar")
    _check(long_gun.item.id == "assault_rifle" and long_gun.held_by == bar.lock_id and bar.get_node(bar.holds) == long_gun
        and corridor.get_node("Interactables/LongGunAmmo").item.id == "ammo_rifle",
        "el fusil atranca la puerta de la bodega: sacar la barra, que es obligatorio, lo entrega (dev-47: seguía sin encontrarlo)")
    _check(corridor.get_node("Interactables/LockerCode").puzzle == locker_code, "P15: el candado del casillero usa la clave 0712")
    corridor.free()
    var ticket := (load("res://levels/station/ticket_office.tscn") as PackedScene).instantiate()
    var safe_box: Node = ticket.get_node("Interactables/SafeContents")
    _check(safe_box.required_flag.is_empty() and ticket.get_node_or_null("Interactables/SafeCode") == null,
        "P15: la caja fuerte está abierta; el papel de Rosa encima es la pista del casillero")
    _check(ticket.get_node_or_null("Interactables/GuardRifle") == null and ticket.get_node_or_null("Interactables/GuardPistol") != null,
        "P15: en el escritorio de la boletería queda solo la pistola")
    _check(ticket.get_node("Interactables/SignalDiagram").document.id == "station_safe_note", "P15: la pista de Rosa sigue en la boletería")
    ticket.free()


## P12-c: combinar consume ambos componentes y entrega el resultado una sola vez.
func _combine_rules() -> void:
    var recipe := RecipeData.find_recipe(CRANK, RUSTED_AXLE)
    _check(recipe != null and recipe.result_item == GATE_HANDLE and recipe.matches(RUSTED_AXLE, CRANK),
        "P12: la receta reconoce ingredientes en ambos órdenes")
    var inventory := Inventory.new()
    inventory.add(CRANK)
    inventory.add(RUSTED_AXLE)
    var partners: Array[ItemData] = inventory.combination_partners(CRANK)
    _check(partners.size() == 1 and partners[0] == RUSTED_AXLE,
        "P12: la mochila ofrece el componente compatible")
    var revision_before_combine := GameState.progress_revision
    var result: ItemData = inventory.combine(CRANK, RUSTED_AXLE)
    _check(result == GATE_HANDLE and inventory.count_of(CRANK) == 0
        and inventory.count_of(RUSTED_AXLE) == 0 and inventory.count_of(GATE_HANDLE) == 1,
        "P12: COMBINAR consume manivela y eje y entrega una manija")
    _check(GameState.progress_revision == revision_before_combine + 1,
        "P12: combinar objetos reinicia el contador de progreso de Leo")
    _check(inventory.combine(CRANK, RUSTED_AXLE) == null and inventory.count_of(GATE_HANDLE) == 1,
        "P12: una receta no puede duplicar el resultado sin ingredientes")
    var incomplete := Inventory.new()
    incomplete.add(CRANK)
    _check(incomplete.combine(CRANK, RUSTED_AXLE) == null and incomplete.count_of(CRANK) == 1,
        "P12: una combinación fallida conserva el ingrediente disponible")
    _check(main.get_node_or_null("InventoryMenu/Root/Info/Buttons/Combine") is Button,
        "P12: el detalle de mochila contiene el botón COMBINAR")


## P12-e: mapas por zona, estados y llaves de puerta.
func _zone_maps() -> void:
    var station := load("res://data/zones/station.tres") as ZoneMapData
    var tracks := load("res://data/zones/tracks.tres") as ZoneMapData
    var buin := load("res://data/zones/buin.tres") as ZoneMapData
    var maestranza := load("res://data/zones/maestranza.tres") as ZoneMapData
    _check(GameState.has_flag("visited:" + GameState.room_path.get_file().get_basename()),
        "P12: SceneLoader registra la sala al entrar")
    _check(station != null and station.is_valid() and station.rooms.size() == 10 and station.grid_size == Vector2i(4, 3),
        "P15: mapa de estación contiene diez salas y una cuadrícula 4×3 válida")
    _check(tracks != null and tracks.is_valid() and tracks.rooms.size() == 11,
        "P12: mapa de vías contiene once salas y un grafo válido")
    _check(buin != null and buin.is_valid() and buin.rooms.size() == 11,
        "P12: mapa de Buin contiene once salas y un grafo válido")
    _check(maestranza != null and maestranza.is_valid() and maestranza.rooms.size() == 13,
        "P12: mapa de Maestranza contiene trece salas y un grafo válido")

    GameState.flags.erase("visited:platform")
    _check(station.room_state("platform") == ZoneMapData.RoomState.NOT_VISITED,
        "P12: sala no visitada usa el estado inicial del mapa")
    GameState.set_flag("visited:platform")
    _check(station.is_room_visited("platform"), "P12: SceneLoader puede registrar una visita por ID de sala")
    GameState.flags.erase("one_way_open:station_shortcut_1")
    _check(station.has_locked_door("platform") and station.locked_key_item_id("platform").is_empty(),
        "P15: el mapa marca el atajo de ida como cerrado sin inventar una llave")
    GameState.set_flag("one_way_open:station_shortcut_1")
    _check(not station.has_locked_door("platform"),
        "P15: el mapa abre el atajo al registrar la bandera de un solo sentido")
    GameState.flags.erase("one_way_open:station_shortcut_1")

    GameState.flags.erase("one_way_open:station_atajo_maquinas")
    GameState.flags.erase("unlocked:station_latch_removed")
    _check(station.has_locked_door("service_corridor"),
        "P15: el mapa marca las puertas de pasillo bloqueadas por el atajo y el pestillo")
    GameState.set_flag("one_way_open:station_atajo_maquinas")
    GameState.set_flag("unlocked:station_latch_removed")
    _check(not station.has_locked_door("service_corridor"),
        "P15: el mapa abre el pasillo tras abrir el atajo y retirar la barra")
    GameState.flags.erase("one_way_open:station_atajo_maquinas")
    GameState.flags.erase("unlocked:station_latch_removed")
    GameState.flags.erase("visited:platform")

    var map_inventory := Inventory.new()
    map_inventory.add(MAP_STATION)
    _check(map_inventory.has_id("map_station") and map_inventory.key_items.size() == 1,
        "P12: encontrar el mapa de zona lo guarda como objeto clave sin ocupar casillas")
    var saved := map_inventory.to_data()
    var restored := Inventory.new()
    restored.from_data(saved)
    _check(restored.has_id("map_station"),
        "P12: el mapa de zona sobrevive al guardado y carga de inventario")
    var map_view := ZoneMapView.new()
    map_view.render(station)
    _check(map_view.room_count() == station.rooms.size(),
        "P12: la vista arma un polígono por sala de la zona")
    map_view.render(tracks)
    _check(map_view.room_count() == tracks.rooms.size(), "S6: render() arma el plano de las vías sin fallar")
    map_view.render(null)
    map_view.free()
    # Plano generado (tools/build_zone_maps.gd): cada sala trae su contorno y ninguna se encima con otra.
    for zone: ZoneMapData in [station, tracks]:
        var placed: Array = []
        var all_outlined := true
        var all_doors := true
        for room: Dictionary in zone.rooms:
            var outline: Array = room.get("outline", [])
            var shape_ok := not outline.is_empty()
            for poly in outline:
                shape_ok = shape_ok and poly is PackedVector2Array and poly.size() >= 3
            all_outlined = all_outlined and shape_ok
            all_doors = all_doors and not (room.get("map_doors", []) as Array).is_empty()
            placed.append(ZoneMapData.map_polygons(room))
        _check(all_outlined, "S6: toda sala de %s tiene contorno en el plano" % zone.id)
        _check(all_doors, "S6: toda sala de %s trae sus puertas ubicadas" % zone.id)
        var overlaps := 0
        for i in placed.size():
            for j in range(i + 1, placed.size()):
                if ZoneMapData.polygons_overlap(placed[i], placed[j], 0.3):
                    overlaps += 1
                    print("  encimadas en %s: %s y %s" % [zone.id, zone.rooms[i]["id"], zone.rooms[j]["id"]])
        _check(overlaps == 0, "S6: ninguna sala de %s se encima con otra más de 0,3 m" % zone.id)
    map_inventory.clear()
    restored.clear()
    _check(MAP_TRACKS != null and MAP_BUIN != null and MAP_MAESTRANZA != null,
        "P12: existen los cuatro ítems de mapa de zona")
    _check(main.get_node_or_null("InventoryMenu/Root/Header/MapTab") is Button
        and main.get_node_or_null("InventoryMenu/Root/Map/Content/MapView") is ZoneMapView,
        "P12: la mochila contiene la pestaña MAPA y su vista de zona")


## P12-f: los niveles de Leo separan señal, pista vaga y ayuda explícita.
func _leo_hint_levels() -> void:
    var hud: Node = root.get_tree().get_first_node_in_group("hud")
    _check(hud != null and hud.get_node_or_null("HelpButton") is Control,
        "P12: HUD crea botón AYUDA dinámico sin editar su escena")
    var hint_script := load("res://levels/kit/leo_hint.gd") as Script
    var hint := hint_script.new() as Marker3D
    hint.set("lines", PackedStringArray([
        "Leo: señal inicial que ya no se muestra",
        "Leo: frase vaga",
        "Leo: instrucción explícita"
    ]))
    _check(hint.call("vague_line_text") == "frase vaga",
        "P12: N2 usa la segunda línea vaga")
    _check(hint.call("explicit_line_text") == "instrucción explícita"
        and bool(hint.call("has_explicit_help")),
        "P12: N3 usa solo la tercera línea explícita")
    hint.set("lines", PackedStringArray(["Leo: señal", "Leo: frase vaga"]))
    _check(not bool(hint.call("has_explicit_help")),
        "P12: una pista de dos líneas no habilita ayuda explícita")
    hint.free()

    GameState.flags.erase("read:p12_progress_test")
    var revision := GameState.progress_revision
    GameState.set_flag("leo:n1:test:hint")
    GameState.set_flag("leo:n2:test:hint")
    _check(GameState.progress_revision == revision,
        "P12: las señales de Leo no reinician el contador de progreso")
    GameState.set_flag("read:p12_progress_test")
    _check(GameState.progress_revision == revision + 1,
        "P12: leer un documento reinicia el contador de progreso")
    GameState.flags.erase("read:p12_progress_test")


## Gente que huye (S5): espera la bandera, corre, desaparece, marca once_flag, no vuelve al recargar y no bloquea el control.
func _fleeing_survivors(player: Player) -> void:
    for flag in ["test:run_go", "test:run_done", "test:run_chaser"]:
        GameState.flags.erase(flag)
    var make := func() -> Node3D:
        var runner := Node3D.new()
        runner.set_script(load("res://levels/kit/fleeing_survivor.gd"))
        runner.set("kind", "office_worker")
        runner.set("points", PackedVector3Array([Vector3(6, 0.05, 1), Vector3(2, 0.05, 1), Vector3(-2, 0.05, 1)]))
        runner.set("lines", PackedStringArray(["¡Sal de aquí, niña!"]))
        runner.set("trigger_flag", "test:run_go")
        runner.set("once_flag", "test:run_done")
        runner.set("chaser_flag", "test:run_chaser")
        runner.set("after_lines", PackedStringArray(["Leo: No lo sigas, Isabella."]))
        runner.set("briefcase", true)
        runner.set("cloth_names", PackedStringArray(["Suit"]))
        runner.set("cloth_colors", PackedColorArray([Color(0.4, 0.4, 0.43)]))
        main.room.add_child(runner)
        return runner
    var runner: Node3D = make.call()
    await _frames(5)
    _check(not runner.visible and not runner.running, "huye: sin la bandera no aparece")
    _check(runner.find_children("*", "CollisionObject3D", true, false).is_empty(), "huye: sin colisión (no estorba a Isabella)")
    var locked_before := player.controls_locked
    GameState.set_flag("test:run_go")
    # Si el punto de entrada se ve en cámara espera (hasta 3 s) a que salga; luego corre.
    var waited := 0.0
    while not runner.running and waited < 4.0:
        await _seconds(0.25)
        waited += 0.25
    _check(runner.visible and runner.running and waited <= 3.6, "huye: con la bandera aparece y corre (esperó %.2f s)" % waited)
    var x_first: float = runner.position.x
    await _seconds(0.3)
    _check(runner.position.x < x_first - 0.8, "huye: avanza por el recorrido (%.2f -> %.2f)" % [x_first, runner.position.x])
    var run_speed: float = runner._run_speed()
    _check(run_speed >= 2.5 and run_speed <= 4.5 and absf(runner._anim.speed_scale - 1.0) <= 0.101,
        "huye: velocidad %.2f m/s con el clip a %.2f× (pies sin patinar)" % [run_speed, runner._anim.speed_scale])
    await _seconds(1.2)   # a mitad del recorrido ya dijo sus gritos (en pantalla o, si no se ve, a la mitad)
    _check(not Dialogue.is_open() and not paused and player.controls_locked == locked_before,
        "huye: gritar no pausa el juego ni bloquea el control")
    _check(Dialogue._instance._shout_label != null and Dialogue._instance._shout_label.text.begins_with("¡Sal"), "huye: el grito sale como subtítulo")
    await _seconds(2.0)
    _check(runner.finished and not runner.visible, "huye: al llegar al último punto desaparece")
    _check(GameState.has_flag("test:run_done"), "huye: marca once_flag")
    await _seconds(1.5)
    _check(GameState.has_flag("test:run_chaser"), "huye: 2 s después de salir marca chaser_flag")
    runner.queue_free()
    var again: Node3D = make.call()
    await _seconds(1.0)
    _check(again.finished and not again.visible and not again.running, "huye: no vuelve a correr al recargar la sala")
    again.queue_free()
    # Si el punto de entrada se ve en la cámara activa, no aparece de golpe: espera hasta 3 s.
    var camera := root.get_viewport().get_camera_3d()
    if camera != null:
        var seen: Vector3 = main.room.to_local(camera.global_position - camera.global_basis.z * 6.0)
        var shy: Node3D = make.call()
        shy.set("points", PackedVector3Array([seen, seen + Vector3(4, 0, 0)]))
        GameState.flags.erase("test:run_done")
        GameState.set_flag("test:run_go")
        await _seconds(1.2)
        _check(not shy.running and not shy.visible, "huye: con el punto de entrada a la vista espera (no aparece de golpe)")
        await _seconds(2.4)
        _check(shy.running or shy.finished, "huye: tras 3 s empieza igual")
        shy.queue_free()
    for flag in ["test:run_go", "test:run_done", "test:run_chaser"]:
        GameState.flags.erase(flag)


## Mezcla: eco por sala, compresor y limitador fijos en el layout, y volumen parejo por archivo.
func _audio_mix() -> void:
    var master_fx := AudioServer.get_bus_effect(0, 0) if AudioServer.get_bus_effect_count(0) > 0 else null
    _check(master_fx is AudioEffectHardLimiter, "mezcla: Master termina en un limitador")
    var sfx := AudioServer.get_bus_index("Sfx")
    _check(AudioServer.get_bus_effect_count(sfx) > 0 and AudioServer.get_bus_effect(sfx, 0) is AudioEffectCompressor,
        "mezcla: Sfx pasa por un compresor")
    var acoustics := preload("res://systems/room_acoustics.gd")
    for bus: String in [acoustics.SMALL, acoustics.MEDIUM, acoustics.TUNNEL, acoustics.HALL, acoustics.OUTSIDE]:
        var index := AudioServer.get_bus_index(bus)
        _check(index > sfx and AudioServer.get_bus_send(index) == &"Sfx"
            and AudioServer.get_bus_effect(index, 0) is AudioEffectReverb, "mezcla: %s tiene eco y va a Sfx" % bus)
    for path: String in DirAccess.get_files_at("res://levels/station") + DirAccess.get_files_at("res://levels/tracks"):
        if not path.ends_with(".tscn"):
            continue
        var room := (load(("res://levels/station/" if FileAccess.file_exists("res://levels/station/" + path) else "res://levels/tracks/") + path) as PackedScene)
        var state := room.get_state()
        var ambience := ""
        for p in state.get_node_property_count(0):
            if state.get_node_property_name(0, p) == &"ambience":
                ambience = String(state.get_node_property_value(0, p))
        _check(acoustics.bus_for(path, ambience) != "Sfx", "mezcla: la sala %s tiene eco asignado" % path)
    Sfx.set_room_bus("NoExiste")
    _check(Sfx.room_bus() == "Sfx", "mezcla: un bus que no existe vuelve a Sfx")
    var gain := preload("res://systems/sound_gain.gd")
    var missing := 0
    for file: String in DirAccess.get_files_at("res://assets/audio/sfx"):
        if file.ends_with(".ogg") and not gain.SFX.has(file.get_basename()):
            missing += 1
    _check(missing == 0, "mezcla: cada efecto tiene su corrección de volumen (correr tools/audio/measure_gain.py)")
    Sfx._instance._stream_for("step_concrete")
    Sfx._instance._choose_stream("step_concrete", Sfx._instance._real_streams["step_concrete"])
    _check(Sfx._instance._picked_gain > 0.0, "mezcla: las pisadas, que estaban muy bajas, suben de volumen")


## Sonido profesional (versión corta): latido grabado y tema propio de Skull.
func _audio_pro() -> void:
    _check(Sfx._instance._stream_for("heartbeat_slow") is AudioStreamOggVorbis
        and Sfx._instance._stream_for("heartbeat_fast") is AudioStreamOggVorbis, "sonido: el latido es una grabación, no una receta")
    var before := Sfx.heartbeat_pulses
    Sfx.heartbeat(-8.0, false)
    await main.get_tree().create_timer(0.4).timeout
    _check(Sfx.heartbeat_pulses - before == 2, "sonido: cada latido vibra dos veces, con cada golpe")
    before = Sfx.heartbeat_pulses
    Sfx.play("creature_door_smash", Vector3.ZERO)
    _check(Sfx.heartbeat_pulses - before == 1, "sonido: la puerta que revienta Skull hace vibrar el teléfono")
    Sfx.vibrate(200)
    _check(Sfx._vibrates_until - Time.get_ticks_msec() > 350, "sonido: una vibración corta no corta la larga de la puerta")
    Sfx.vibrate(90, true)
    _check(Sfx._vibrates_until - Time.get_ticks_msec() <= 90, "sonido: un golpe suelto en la puerta vibra corto")
    before = Sfx.phone_pulses
    Sfx.play("phone_buzz")
    _check(Sfx.phone_pulses - before == 1 and Sfx._vibrates_until - Time.get_ticks_msec() > 500, "sonido: cuando zumba el celular de Isabella vibra el teléfono")
    for path: String in ["cabina_senales", "oficina_jefe", "service_corridor", "south_platform", "waiting_room"]:
        var room := (load("res://levels/station/%s.tscn" % path) as PackedScene).instantiate()
        for beat: StoryBeat in room.find_children("StoryPaz*", "StoryBeat", false, false):
            _check(beat.phone, "sonido: el mensaje de Paz en %s llega con zumbido (%s)" % [path, beat.name])
        room.free()
    _check(ResourceLoader.exists("res://assets/audio/music/skull.ogg"), "sonido: existe el tema de persecución de Skull")


## Lleva uno de los cuerpos realistas de su tipo.
func _wears_variant(zombie: Infected) -> bool:
    return zombie.data.modern_variants.any(func(scene: PackedScene) -> bool: return scene.resource_path == zombie.model.scene_file_path)
