extends Interactable
## Máquina de escribir: guarda la partida (una ranura, sin cintas de tinta).

const SESSION_RESUME := preload("res://systems/session_resume.gd")


## Si es true, la máquina trae su propia mesita dibujada en vivo (para salas sin el mueble en el fondo).
@export var with_table := false


func _init() -> void:
    prompt = "USAR"


func _ready() -> void:
    super._ready()
    if with_table:
        _build_table()


## Mesita + máquina + lámpara verde (sin luces reales: cuida el rendimiento en Android).
func _build_table() -> void:
    _box(Vector3(0.9, 0.06, 0.6), Vector3(0, -0.03, 0), Color(0.30, 0.20, 0.12))
    for lx in [-0.4, 0.4]:
        for lz in [-0.25, 0.25]:
            _box(Vector3(0.06, 0.74, 0.06), Vector3(lx, -0.43, lz), Color(0.22, 0.15, 0.09))
    _box(Vector3(0.36, 0.13, 0.28), Vector3(-0.05, 0.065, 0), Color(0.10, 0.11, 0.10))
    _box(Vector3(0.22, 0.17, 0.012), Vector3(-0.05, 0.2, -0.1), Color(0.92, 0.90, 0.82))
    var lamp := _box(Vector3(0.07, 0.07, 0.07), Vector3(0.32, 0.035, 0.18), Color(0.2, 0.9, 0.35))
    var mat := lamp.material_override as StandardMaterial3D
    mat.emission_enabled = true
    mat.emission = Color(0.2, 0.9, 0.35)
    mat.emission_energy_multiplier = 1.6
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(0.9, 0.8, 0.6)
    shape.shape = box
    shape.position = Vector3(0, -0.4, 0)
    body.add_child(shape)
    add_child(body)


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mesh.mesh = bm
    mesh.position = pos
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.8
    mesh.material_override = mat
    add_child(mesh)
    return mesh


func interact(player: Player) -> void:
    var choice := await Dialogue.ask("Una máquina de escribir vieja. Todavía tiene una hoja puesta.\n¿Guardar la partida?", ["GUARDAR", "NO"])
    if choice != 0:
        return
    GameState.room_path = SceneLoader.current_room_path()
    GameState.spawn_transform = Transform3D(Basis(Vector3.UP, player.model.rotation.y), player.global_position)
    GameState.use_spawn_transform = true
    GameState.health = player.health
    GameState.clip = player.combat.clip
    Sfx.play("typewriter", null, -3.0)
    if SaveSystem.save_game():
        # Un snapshot antiguo nunca debe imponerse sobre este guardado manual.
        SESSION_RESUME.clear_session()
        await Dialogue.say(["Partida guardada."])
    else:
        await Dialogue.say(["No se pudo guardar la partida."])
