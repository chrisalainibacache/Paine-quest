extends RefCounted
## Biblioteca de animaciones de infectado reasignada a cada modelo (una por escena de modelo, compartida por todos los
## infectados con ese modelo). Reasignar es caro: con los clips de Z4/E2 la biblioteca creció de 203 a 312 KB y armarla
## pasó de ~70 a ~150 ms por modelo en PC (varias veces eso en el Redmi 13C), justo al cargar la sala: un tirón.
## `precache_async()` las arma en un hilo apenas parte el juego; `get_for()` espera ese hilo si todavía no llega a su modelo.

const ANIMATIONS := preload("res://actors/enemies/infected_animations.res")
const RETARGET := preload("res://actors/enemies/infected_retarget.gd")
const BIPED_NAMES := preload("res://actors/shared/biped_names.gd")
const ENEMY_DIR := "res://data/enemies/"

static var _cache: Dictionary = {}
static var _mutex := Mutex.new()
static var _task := -1
## Modelos que usa el hilo: [ruta de la escena, modelo, esqueleto]. Los crea y los libera el hilo principal.
static var _waiting: Array[Array] = []


## Arma en segundo plano las bibliotecas de todos los modelos de infectado (una sola vez por partida).
static func precache_async() -> void:
    if _task >= 0 or not _waiting.is_empty():
        return
    # Todo `load()` e `instantiate()` se hace aquí, en el hilo principal (los 13 modelos toman ~4 ms en PC). Un `load()` dentro del hilo
    # puede necesitar al principal y se traban; y al reabrir la app en una sala con infectados, el hilo instanciaba y liberaba las mismas
    # escenas que el principal al mismo tiempo, algo que Godot no protege. El hilo solo hace las cuentas de las animaciones.
    RETARGET._load_source(RETARGET.SOURCE_SCENE)   # registro estático de esqueletos fuente listo antes del hilo
    RETARGET._load_source(RETARGET.VINISH_SCENE)
    var paths := PackedStringArray()
    for file in DirAccess.get_files_at(ENEMY_DIR):
        var clean := file.trim_suffix(".remap")
        if not clean.ends_with(".tres"):
            continue
        var data := load(ENEMY_DIR + clean) as EnemyData
        if data == null:
            continue
        var scenes: Array = [data.model_scene, data.modern_model_scene]
        scenes.append_array(data.modern_variants)
        for scene: PackedScene in scenes:
            if scene != null and not scene.resource_path.is_empty() and not paths.has(scene.resource_path):
                paths.append(scene.resource_path)
                var model := scene.instantiate() as Node3D
                BIPED_NAMES.humanize(model)
                _waiting.append([scene.resource_path, model, _find_skeleton(model)])
    _task = WorkerThreadPool.add_task(_build_all.bind(_waiting.duplicate()), false, "infected_library")


static func _build_all(models: Array) -> void:
    for entry: Array in models:
        _mutex.lock()
        var done := _cache.has(entry[0])
        _mutex.unlock()
        if not done and entry[2] != null:
            _build(entry[0], entry[1], entry[2])
    _free_models.call_deferred()


## En el hilo principal, cuando el otro terminó.
static func _free_models() -> void:
    for entry: Array in _waiting:
        entry[1].free()
    _waiting.clear()
    _reap()


## Biblioteca para `model` (instancia de `model.scene_file_path`). Si el hilo todavía no llega a ese modelo, se arma aquí mismo
## (nunca se espera al hilo: su `load()` puede necesitar al hilo principal y se trabarían los dos).
static func get_for(model: Node3D, skeleton: Skeleton3D) -> AnimationLibrary:
    var key := model.scene_file_path
    _mutex.lock()
    var cached: AnimationLibrary = _cache.get(key)
    _mutex.unlock()
    if cached != null:
        return cached
    _reap()
    return _build(key, model, skeleton)


## Libera la tarea del hilo cuando ya terminó (no bloquea).
static func _reap() -> void:
    if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
        WorkerThreadPool.wait_for_task_completion(_task)
        _task = -2   # terminada: no se vuelve a lanzar


## Reasigna las pistas de huesos a la ruta real del esqueleto del modelo y compensa su pose de reposo.
static func _build(key: String, model: Node3D, skeleton: Skeleton3D) -> AnimationLibrary:
    _mutex.lock()   # los dos hilos copian el mismo recurso
    var library := ANIMATIONS.duplicate(true) as AnimationLibrary
    _mutex.unlock()
    var skeleton_path := str(model.get_path_to(skeleton))
    var mapped_tracks := 0
    for anim_name: StringName in library.get_animation_list():
        var animation := library.get_animation(anim_name)
        for track in animation.get_track_count():
            var source_path := animation.track_get_path(track)
            if source_path.get_subname_count() == 0:
                continue
            var source_bone := String(source_path.get_subname(0))
            # El root de movimiento no existe en los esqueletos Mixamo: la traslación la resuelve CharacterBody3D.
            if source_bone.to_lower() == "root":
                continue
            var target_bone: String = Infected.UAL_TO_HUMANOID_BONES.get(source_bone, source_bone)
            if skeleton.find_bone(target_bone) < 0:
                continue   # algunos modelos no incluyen falanges opcionales
            animation.track_set_path(track, NodePath("%s:%s" % [skeleton_path, target_bone]))
            mapped_tracks += 1
    if mapped_tracks == 0:
        push_warning("No se encontraron pistas de huesos para las animaciones de %s." % key)
    RETARGET.apply(library, skeleton, model, skeleton_path)
    _mutex.lock()
    if not _cache.has(key):
        _cache[key] = library
    library = _cache[key]
    _mutex.unlock()
    return library


static func _find_skeleton(node: Node) -> Skeleton3D:
    if node is Skeleton3D:
        return node as Skeleton3D
    for child: Node in node.get_children():
        var found := _find_skeleton(child)
        if found != null:
            return found
    return null
