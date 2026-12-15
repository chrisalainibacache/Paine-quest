extends Node3D
## La persona viva de una escena de encuentro (hijo del director). Modelo vinish vestido de civil (civilian_look.gd), clips UAL
## Idle / Walk / Jog_Fwd, un GestureRig para mirar y gesticular, y un recorrido a velocidad constante SIN colisión (los recorridos se
## validan en pruebas: tramos libres de muros). Los pasos suenan según el piso (footsteps.gd: surface_below). No es un infectado.
## Se construye al cargar la sala (precarga: nada de cargas síncronas en mitad de la escena) y queda oculto.

const LOOK := preload("res://levels/kit/civilian_look.gd")
const RIG_SCRIPT := preload("res://actors/shared/gesture_rig.gd")
const FOOTSTEPS := preload("res://actors/player/footsteps.gd")
const CLIPS := ["Idle", "Walk", "Jog_Fwd"]
## Velocidad natural de cada clip (m/s, medida con tools/measure_stride.gd -- ual:<modelo> Walk Jog_Fwd): con speed_scale = velocidad / natural
## los pies no patinan.
const WALK_NATURAL := {"woman": 0.73, "nurse": 0.74, "office_worker": 0.77, "prisoner": 0.78, "soldier": 0.79, "brute": 0.90}
const JOG_NATURAL := {"woman": 2.16, "nurse": 2.19, "office_worker": 2.25, "prisoner": 2.29, "soldier": 2.32, "brute": 2.65}
const TURN_RATE := 5.0   # rad/s al doblar una esquina del recorrido
const TURN_FIRST := 0.9   # rad: si debe girar más que esto, se detiene y gira antes de avanzar
const FACE_RATE := PI    # rad/s al girarse hacia alguien
const STEP_DB := -14.0

var kind := "office_worker"
var model: Node3D
var anim: AnimationPlayer
var rig: Node
var moving := false
var path_done := false
var steps_played := 0
var _path := PackedVector3Array()
var _next := 0
var _speed := 1.0
var _clip := "Walk"
var _step_every := 0.5
var _step_left := 0.0
var _face_goal := 0.0
var _facing := false


## Arma el modelo (oculto). Devuelve false si el modelo no existe.
func build(model_kind: String, cloth_names: PackedStringArray, cloth_colors: PackedColorArray, briefcase: bool, photo: bool = false, backpack: bool = false) -> bool:
    kind = model_kind
    visible = false
    set_physics_process(false)
    model = LOOK.build_model(self, kind, cloth_names, cloth_colors)
    if model == null:
        return false
    var skeleton := LOOK.find_skeleton(model)
    if skeleton == null:
        return false
    if briefcase:
        LOOK.attach_briefcase(skeleton)
    if photo:
        LOOK.attach_photo(skeleton)
    if backpack:
        LOOK.attach_backpack(skeleton)
    anim = AnimationPlayer.new()
    anim.name = "AnimationPlayer"
    add_child(anim)
    anim.root_node = anim.get_path_to(model)
    var library := LOOK.library_for(model, skeleton, PackedStringArray(CLIPS))
    anim.add_animation_library(&"z", library)
    anim.play("z/Idle")
    _step_every = library.get_animation("Walk").length / 2.0   # dos pasos por ciclo
    rig = RIG_SCRIPT.new()
    rig.name = "GestureRig"
    skeleton.add_child(rig)
    rig.setup(model, skeleton, hash(String(name)))
    return true


## Pone a la persona en un punto del mundo mirando hacia `yaw` y la muestra.
func place(world_point: Vector3, yaw: float) -> void:
    global_position = world_point
    if model != null:
        model.rotation.y = yaw
    visible = true
    if rig != null:
        rig.set_life(true)


## Camina por los puntos (mundo) en orden a `speed` m/s con el clip `clip` (Walk, o Jog_Fwd para el trote). `path_done` avisa del final.
func walk_path(points: PackedVector3Array, speed: float, clip: String = "Walk") -> void:
    _path = points
    _next = 0
    _speed = speed
    _clip = clip
    moving = true
    path_done = false
    _facing = false
    _step_left = _step_every * 0.5
    var natural: float = (JOG_NATURAL if clip == "Jog_Fwd" else WALK_NATURAL).get(kind, 0.8)
    anim.speed_scale = speed / natural
    anim.play("z/" + clip, 0.15)
    set_physics_process(true)


## Acelera el resto del recorrido (ya fuera de pantalla): Isabella no espera quieta a que llegue a la puerta. Pasos y clip siguen su ritmo.
func hurry(factor: float) -> void:
    _speed *= factor
    _step_every /= factor
    _step_left = minf(_step_left, _step_every)
    anim.speed_scale *= factor


## Se detiene en seco y queda en Idle (si no, solo gira hacia `face_toward`).
func stop() -> void:
    moving = false
    anim.speed_scale = 1.0
    anim.play("z/Idle", 0.2)


## Gira hacia un punto del mundo (a FACE_RATE) y se queda mirando de ese lado.
func face_toward(world_point: Vector3) -> void:
    var d := world_point - global_position
    _face_goal = atan2(d.x, d.z)
    _facing = true
    set_physics_process(true)


func facing_error() -> float:
    return absf(angle_difference(model.rotation.y, _face_goal)) if _facing else 0.0


func gesture(gesture_name: String, side: int = 1, arg: Variant = null, hold: float = NAN) -> void:
    if rig != null:
        rig.play(gesture_name, side, arg, hold)


func look_at_node(target: Node3D) -> void:
    if rig != null:
        rig.look_at_node(target)


func look_at_point(world_point: Vector3) -> void:
    if rig != null:
        rig.look_at_point(world_point)


func look_clear() -> void:
    if rig != null:
        rig.look_clear()


## ¿Se ve (a la altura del pecho) en la pantalla de la cámara activa?
func is_on_screen() -> bool:
    var camera := get_viewport().get_camera_3d()
    if camera == null or not visible:
        return false
    var chest := global_position + Vector3.UP * 1.0
    return not camera.is_position_behind(chest) and get_viewport().get_visible_rect().grow(40.0).has_point(camera.unproject_position(chest))


func _physics_process(delta: float) -> void:
    if moving:
        _walk(delta)
    elif _facing:
        model.rotation.y += clampf(angle_difference(model.rotation.y, _face_goal), -FACE_RATE * delta, FACE_RATE * delta)
        if facing_error() < 0.01:
            set_physics_process(false)
    else:
        set_physics_process(false)


func _walk(delta: float) -> void:
    var goal := _path[_next]
    var to_goal := goal - global_position
    to_goal.y = 0.0
    var step := _speed * delta
    if to_goal.length() <= step:
        global_position = Vector3(goal.x, global_position.y, goal.z)
        _next += 1
        if _next >= _path.size():
            moving = false
            path_done = true
            return
    else:
        var direction := to_goal.normalized()
        var yaw := atan2(direction.x, direction.z)
        var diff := angle_difference(model.rotation.y, yaw)
        model.rotation.y += clampf(diff, -TURN_RATE * delta, TURN_RATE * delta)
        if absf(diff) > TURN_FIRST:
            return   # una vuelta grande se hace en el sitio (no se desliza de lado)
        global_position += direction * step
    _step_left -= delta
    if _step_left <= 0.0:
        _step_left = _step_every
        steps_played += 1
        Sfx.play("step_" + FOOTSTEPS.surface_below(self), global_position, STEP_DB, 0.05)
