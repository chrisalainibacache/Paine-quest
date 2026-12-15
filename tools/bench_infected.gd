extends SceneTree
## Microbenchmark de infectados (tirones): tiempo de crear cada tipo de infectado (la primera vez de cada modelo y las
## siguientes), tiempo por cuadro con N infectados persiguiendo a Isabella y tiempo de abrir un documento.
## Mide CPU de scripts y física en headless (no la GPU). Compara dos commits corriendo lo mismo en cada uno.
## Uso: godot --headless --path . -s res://tools/bench_infected.gd [-- N]

const INFECTED := preload("res://actors/enemies/infected.tscn")
const TYPES := ["infected", "infected_worker", "infected_police", "infected_pale", "infected_fast", "infected_heavy",
    "infected_woman", "infected_office", "infected_laborer"]


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var count := 6
    var args := OS.get_cmdline_user_args()
    if not args.is_empty() and args[0].is_valid_int():
        count = int(args[0])
    SceneLoader.intros_enabled = false
    SceneLoader.cinematics_enabled = false
    load("res://actors/companion/leo.gd").guide_enabled = false
    if "--precarga" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://actors/enemies/infected_library.gd"):
        load("res://actors/enemies/infected_library.gd").precache_async()
    SaveSystem.save_path = "user://bench.json"
    GameState.new_game()
    GameState.give_pistol()
    var main := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(main)
    for i in 10:
        await physics_frame
    SceneLoader.go_to("res://levels/station/service_corridor.tscn", "from_platform")
    await create_timer(1.5).timeout
    var room: Node3D = main.room
    var player: Node3D = main.player
    player.global_position = Vector3(-5.0, 0.05, 0.0)
    # 1) Crear infectados: primera vez de cada tipo (frío) y segunda (tibio).
    var cold := 0.0
    var warm := 0.0
    var worst := ""
    var worst_ms := 0.0
    for kind: String in TYPES:
        for pass_i in 2:
            var t0 := Time.get_ticks_usec()
            var inf := INFECTED.instantiate()
            inf.data = load("res://data/enemies/%s.tres" % kind)
            inf.position = Vector3(30.0, -20.0, 0.0)
            room.add_child(inf)
            var ms := (Time.get_ticks_usec() - t0) / 1000.0
            if pass_i == 0:
                print("BENCH   frío %s: %.1f ms" % [kind, ms])
                cold += ms
                if ms > worst_ms:
                    worst_ms = ms
                    worst = kind
            else:
                warm += ms
            inf.queue_free()
            await physics_frame
    print("BENCH crear infectado: frío %.1f ms promedio (peor %s %.1f ms), tibio %.1f ms promedio" % [
        cold / TYPES.size(), worst, worst_ms, warm / TYPES.size()])
    # 2) N infectados persiguiendo (en el pasillo, de x=0 a 4, Isabella en x=-5).
    var list: Array[Node] = []
    for i in count:
        var inf := INFECTED.instantiate()
        inf.data = load("res://data/enemies/%s.tres" % TYPES[i % 4])
        inf.position = Vector3(0.5 + (i % 4) * 0.9, 0.05, -0.5 + (i / 4) * 0.8)
        room.get_node("Enemies").add_child(inf) if room.has_node("Enemies") else room.add_child(inf)
        list.append(inf)
    await physics_frame
    for inf in list:
        if inf.has_method("_alert"):
            inf._enter(Infected.State.CHASE)
    player.set("invulnerable_for_bench", true)
    var frames: Array[float] = []
    var phys_sum := 0.0
    var proc_sum := 0.0
    var phys_max := 0.0
    var last := Time.get_ticks_usec()
    for f in 300:
        player.global_position = Vector3(-5.0, 0.05, 0.0)   # Isabella quieta: siguen persiguiendo sin llegar
        if player.has_method("heal"):
            player.call("heal", 100)
        await process_frame
        var now := Time.get_ticks_usec()
        frames.append((now - last) / 1000.0)
        last = now
        var ph := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
        phys_sum += ph
        phys_max = maxf(phys_max, ph)
        proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
    frames.sort()
    var total := 0.0
    for v in frames:
        total += v
    print("BENCH %d infectados en CHASE: cuadro medio %.2f ms, p95 %.2f ms, máx %.2f ms (físico+scripts, headless)" % [
        count, total / frames.size(), frames[int(frames.size() * 0.95)], frames[-1]])
    print("BENCH monitores (promedio de 300 cuadros): _process %.2f ms, _physics_process %.2f ms (máx %.2f)" % [
        proc_sum / 300.0, phys_sum / 300.0, phys_max])
    # Costo de script puro: _physics_process de cada infectado llamado a mano (y el andar de E2, si existe).
    var t2 := Time.get_ticks_usec()
    for k in 200:
        for inf in list:
            inf._physics_process(1.0 / 60.0)
    var per := (Time.get_ticks_usec() - t2) / 1000.0 / 200.0
    var gait_ms := 0.0
    if list[0].get("_gait") != null:
        var t3 := Time.get_ticks_usec()
        for k in 200:
            for inf in list:
                var g = inf.get("_gait")
                if g != null and g.active:
                    g._process_modification_with_delta(1.0 / 60.0)
        gait_ms = (Time.get_ticks_usec() - t3) / 1000.0 / 200.0
    print("BENCH script por cuadro con %d infectados: _physics_process %.3f ms, andar E2 %.3f ms" % [count, per, gait_ms])
    for inf in list:
        inf.queue_free()
    await physics_frame
    # 3) Abrir y cerrar un documento.
    var doc := load("res://data/documents/platform_note.tres") as DocumentData
    var t1 := Time.get_ticks_usec()
    Dialogue.read(doc)
    var open_ms := (Time.get_ticks_usec() - t1) / 1000.0
    await process_frame
    Dialogue._instance._close_reader()
    await process_frame
    print("BENCH abrir documento: %.2f ms" % open_ms)
    SaveSystem.delete_save()
    quit(0)
