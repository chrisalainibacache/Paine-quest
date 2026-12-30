extends Node
## Escena de juego: crea a Isabella y a Leo, conecta la interfaz y entra a la sala
## que indique GameState (la inicial, o la de la partida cargada).
## El cambio de sala lo hace el nodo SceneLoader.

const PLAYER_SCENE := preload("res://actors/player/player.tscn")
const LEO_SCENE := preload("res://actors/companion/leo.tscn")
const SESSION_RESUME := preload("res://systems/session_resume.gd")

@onready var loader: SceneLoader = $SceneLoader

var player: Player
var leo: Node3D
var room: Room:
    get:
        return loader.room


func _ready() -> void:
    # Si Android destruyó el proceso, reconstruimos primero el estado persistido
    # antes de que SceneLoader decida qué sala y punto de aparición cargar.
    var resume_data: Dictionary = SESSION_RESUME.pending_session
    if resume_data.is_empty():
        resume_data = SESSION_RESUME.load_session()
    if not resume_data.is_empty():
        SESSION_RESUME.restore_game_state(resume_data)
        SESSION_RESUME.pending_session = resume_data
    elif not GameState.started:
        GameState.new_game()

    player = PLAYER_SCENE.instantiate() as Player
    $World.add_child(player)
    player.health = GameState.health

    leo = LEO_SCENE.instantiate()
    $World.add_child(leo)
    leo.target = player

    $HUD.bind(player)
    $HUD.inventory_requested.connect(func() -> void: $InventoryMenu.open(player))
    $HUD.retry_requested.connect(retry)
    $HUD.rewarded_continue_requested.connect(continue_after_reward)
    $HUD.restart_requested.connect(restart_game)
    $HUD.title_requested.connect(back_to_title)
    loader.setup($World, player, leo, $Fade/Black)
    await loader.enter_first_room()
    SESSION_RESUME.apply_pending(player, room, $InventoryMenu)


func _process(delta: float) -> void:
    if not get_tree().paused:
        GameState.play_time += delta
        if loader.room != null and not SceneLoader.is_busy():
            Diag.frame(loader.room.scene_file_path.get_file().get_basename() + (" (escena)" if Dialogue.holds() > 0 else ""), delta)


## Tras morir: vuelve al último punto de ESTA partida (la entrada de la sala, o la máquina de escribir si es más nueva), nunca a un
## guardado viejo de otra partida.
func retry() -> void:
    SESSION_RESUME.clear_session()
    if not GameState.restore_checkpoint():
        GameState.new_game()
    get_tree().paused = false
    get_tree().reload_current_scene()


## Tras morir: empieza la partida desde el principio (sin guardado).
func restart_game() -> void:
    SESSION_RESUME.clear_session()
    GameState.new_game()
    get_tree().paused = false
    get_tree().reload_current_scene()


## Tras morir: sale al menú principal.
func back_to_title() -> void:
    SESSION_RESUME.clear_session()
    get_tree().paused = false
    get_tree().change_scene_to_file("res://ui/title/title_screen.tscn")


## Tras ver un anuncio con recompensa: sigue en la MISMA sala (por su entrada), con la
## vida llena y el mismo inventario y balas. No salta de capítulo ni pierde el avance.
func continue_after_reward() -> void:
    SESSION_RESUME.clear_session()
    GameState.health = 100
    GameState.use_spawn_transform = false
    get_tree().paused = false
    get_tree().reload_current_scene()


## Android puede pausar la aplicación al abrir otra app. Guardamos una sesión
## temporal independiente del guardado manual de las máquinas de escribir.
func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        _go_back()
        return
    if what == NOTIFICATION_APPLICATION_RESUMED:
        # Si seguimos en el mismo proceso, no necesitamos restaurar nada: la
        # escena y la UI siguen vivas. Borra el snapshot de la pausa anterior.
        if SESSION_RESUME.pending_session.is_empty():
            SESSION_RESUME.clear_persisted_snapshot()
        return
    if what != NOTIFICATION_APPLICATION_PAUSED and what != NOTIFICATION_WM_CLOSE_REQUEST:
        return
    # Con un mensaje abierto también se guarda: lo que el mensaje cuenta (recoger, abrir,
    # leer) ya quedó aplicado en GameState. Antes se borraba el snapshot y, si Android
    # cerraba el juego, se volvía a la última máquina de escribir. Solo las escenas
    # guionadas (Dialogue.hold) siguen sin foto, porque su estado no está en GameState.
    if player != null and player.is_alive() and loader.room != null and not loader.busy \
            and Dialogue.holds() == 0:
        var saved: bool = SESSION_RESUME.save_session(player, $InventoryMenu, loader.room)
        if not saved:
            SESSION_RESUME.clear_session()
    else:
        SESSION_RESUME.clear_session()


## Botón o gesto «atrás» del teléfono: abre y cierra la mochila. Antes cerraba el juego de golpe, y con el gesto desde el borde eso pasaba
## al mover el stick.
func _go_back() -> void:
    if $InventoryMenu.visible:
        if not Dialogue.is_open():
            $InventoryMenu.close()
    elif player != null and player.is_alive() and not player.controls_locked and not Dialogue.is_open() and not loader.busy and not get_tree().paused:
        $InventoryMenu.open(player)
