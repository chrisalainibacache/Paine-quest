extends Node3D
## Retumbo de un derrumbe: golpe grave, polvo y vibración, la primera vez que se entra a la sala.
## SceneLoader lo reproduce justo antes de las líneas de intro (vía norte: el túnel se vino abajo detrás).
## No mueve la cámara: con fondos prerenderizados el fondo quedaría desfasado de lo 3D.

@export var sound := "brick_thud"
@export var dust_color := Color(0.42, 0.4, 0.34)
## Hacia dónde sale el polvo (en coordenadas de la sala).
@export var dust_direction := Vector3(1, 0.4, 0)

var _dust: CPUParticles3D


func _ready() -> void:
    add_to_group("intro_rumbles")
    _dust = CPUParticles3D.new()
    _dust.name = "Dust"
    _dust.amount = 48
    _dust.lifetime = 2.2
    _dust.one_shot = true
    _dust.emitting = false
    _dust.explosiveness = 0.85
    _dust.direction = dust_direction
    _dust.spread = 55.0
    _dust.gravity = Vector3(0, -0.6, 0)
    _dust.initial_velocity_min = 0.8
    _dust.initial_velocity_max = 2.6
    _dust.scale_amount_min = 0.5
    _dust.scale_amount_max = 1.6
    _dust.color = dust_color
    var mesh := SphereMesh.new()
    mesh.radius = 0.08
    mesh.height = 0.16
    mesh.radial_segments = 5
    mesh.rings = 3
    _dust.mesh = mesh
    add_child(_dust)


## Dos golpes graves (el segundo más suave), polvo desde la boca y vibración del teléfono.
func play() -> void:
    Sfx.play(sound, global_position, 2.0, 0.02, 0.55)
    Input.vibrate_handheld(260)
    _dust.restart()
    await get_tree().create_timer(0.35).timeout
    Sfx.play(sound, global_position, -4.0, 0.04, 0.45)
    await get_tree().create_timer(0.6).timeout
