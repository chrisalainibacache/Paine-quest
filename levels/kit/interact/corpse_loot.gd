extends Pickup
## Ítem que quedó en un cuerpo (p. ej. la escopeta del carabinero). Al registrarlo la cámara
## se acerca en plano directo hasta el objeto; aparece «MANTÉN PARA COGER» y Isabella lo
## toma despacio (hay que sostener el botón; si lo suelta, la barra retrocede).
## Sin cinemáticas (pruebas) se comporta como un ítem normal.

## Texto que se ve durante el acercamiento.
@export var look_text: String = "Aún lo aprieta contra el pecho."
## Desde dónde se mira (dirección horizontal del objeto hacia la cámara). Cero = desde donde mira la cámara de la sala.
@export var closeup_from: Vector3 = Vector3.ZERO
@export var closeup_distance: float = 1.1
@export var closeup_height: float = 0.8
## Cuánto sube el punto al que apunta la cámara (para que entre el rostro del cuerpo).
@export var closeup_look_up: float = 0.0

const FX := preload("res://levels/kit/interact/corpse_closeup_fx.gd")
const ZOOM_TIME := 2.0
const BACK_TIME := 0.9
const HOLD_TIME := 2.2
const CLOSE_FOV := 32.0
const GRAB_FOV := 24.0
## Plano de agarre: la cámara baja y se acerca al arma mientras el jugador mantiene el botón.
## Plano del rostro: al llegar la cámara se acerca despacio a la cara del cuerpo antes de que el jugador decida.
const FACE_TIME := 3.5
const FACE_FOV := 24.0
const FACE_DISTANCE := 0.7
const GRAB_DISTANCE := 0.95
const GRAB_HEIGHT := 0.42

var _busy := false
var _holding := false
var _progress := 0.0
var _chose := 0  # 1 = cogió, -1 = lo dejó


func _ready() -> void:
    if prompt == "RECOGER":
        prompt = "REGISTRAR"
    super()


func interact(player: Player) -> void:
    var room_camera := get_viewport().get_camera_3d()
    if not SceneLoader.cinematics_enabled or room_camera == null or _busy:
        await super.interact(player)
        return
    _busy = true
    var was_locked := player.controls_locked
    player.controls_locked = true
    # Los infectados vivos se quedan quietos durante el acercamiento (no atacan ni se cruzan en el plano).
    var frozen: Array[Node] = []
    var hidden: Array[Node3D] = []
    for enemy: Node in get_tree().get_nodes_in_group("enemies"):
        if enemy.process_mode != Node.PROCESS_MODE_DISABLED:
            frozen.append(enemy)
            enemy.process_mode = Node.PROCESS_MODE_DISABLED
        # Los que estén cerca del cuerpo se esconden: no deben taparle la cámara.
        var enemy_3d := enemy as Node3D
        if enemy_3d != null and enemy_3d.visible and enemy_3d.global_position.distance_to(global_position) < 3.5:
            hidden.append(enemy_3d)
            enemy_3d.visible = false
    var player_was_visible := player.model.visible
    player.model.visible = false
    var leo := get_tree().get_first_node_in_group("leo") as Node3D
    var leo_was_visible := leo.visible if leo else false
    if leo:
        leo.visible = false
    var hud := get_tree().get_first_node_in_group("hud") as CanvasLayer
    var hud_was_visible := hud.visible if hud else false
    if hud:
        hud.visible = false

    # Acercamiento: la cámara de la sala se desliza hasta un plano corto del objeto.
    var cam := Camera3D.new()
    cam.near = room_camera.near
    cam.far = room_camera.far
    add_child(cam)
    cam.global_transform = room_camera.global_transform
    cam.fov = room_camera.fov
    cam.make_current()
    var focus := global_position + Vector3.UP * 0.1
    var away := room_camera.global_position - focus
    if closeup_from != Vector3.ZERO:
        away = closeup_from
    away.y = 0.0
    away = away.normalized()
    var close_pos := focus + away * closeup_distance + Vector3.UP * closeup_height
    var look_at_point := focus + Vector3.UP * closeup_look_up
    var close_view := Transform3D(Basis.looking_at(look_at_point - close_pos, Vector3.UP), close_pos)
    var grab_pos := focus + away * GRAB_DISTANCE + Vector3.UP * GRAB_HEIGHT
    var grab_view := Transform3D(Basis.looking_at(focus + Vector3.UP * 0.05 - grab_pos, Vector3.UP), grab_pos)
    var face_view := _face_view(close_view, away)
    # Luz dramática, polvo, viñeta y barras de cine.
    var fx := FX.new()
    add_child(fx)
    fx.setup(focus, away, get_parent())
    fx.fade_in(ZOOM_TIME * 0.7)
    Sfx.play("heartbeat", null, -8.0, 0.0)
    var zoom := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    zoom.tween_property(cam, "global_transform", close_view, ZOOM_TIME)
    zoom.tween_property(cam, "fov", CLOSE_FOV, ZOOM_TIME)
    await zoom.finished

    var layer := _build_overlay()
    _chose = 0
    _progress = 0.0
    _holding = false
    var bar: ProgressBar = layer.find_child("Bar", true, false)
    var clock := 0.0
    var beat := 0.0
    while _chose == 0 and is_inside_tree():
        await get_tree().process_frame
        var delta := get_process_delta_time()
        clock += delta
        _progress = clampf(_progress + (delta / HOLD_TIME if _holding else -delta / (HOLD_TIME * 0.5)), 0.0, 1.0)
        bar.value = _progress
        # Mientras la toma, la cámara baja hacia el arma (más cerca, más lenta) y el corazón late más rápido.
        var t := smoothstep(0.0, 1.0, _progress)
        # Primero la cámara se acerca despacio al rostro; al sostener el botón baja hacia el arma.
        var face_t := smoothstep(0.0, 1.0, clampf(clock / FACE_TIME, 0.0, 1.0))
        var base_view := close_view.interpolate_with(face_view, face_t)
        var view := base_view.interpolate_with(grab_view, t)
        # Pulso de mano: un temblor leve que crece al acercarse.
        var shake := 0.004 + 0.006 * t
        view.origin += Vector3(sin(clock * 1.7), sin(clock * 2.3 + 1.0), sin(clock * 1.3 + 2.0)) * shake
        cam.global_transform = view
        cam.fov = lerpf(lerpf(CLOSE_FOV, FACE_FOV, face_t), GRAB_FOV, t)
        beat += delta * (0.9 + 1.6 * t)
        if beat >= 1.0:
            beat = 0.0
            Sfx.play("heartbeat", null, -8.0 + 5.0 * t, 0.0)
            fx.pulse(0.06 + 0.12 * t)
        if _progress >= 1.0:
            _chose = 1
    layer.queue_free()
    if _chose == 1:
        Sfx.play("pickup", null, -4.0)
        fx.pulse(0.45)
        visible = false
    fx.fade_out(BACK_TIME)

    # Vuelve al plano de la sala.
    var back := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    back.tween_property(cam, "global_transform", room_camera.global_transform, BACK_TIME).from(cam.global_transform)
    back.tween_property(cam, "fov", room_camera.fov, BACK_TIME)
    await back.finished
    fx.finish()
    if is_instance_valid(room_camera):
        room_camera.make_current()
    cam.queue_free()
    if hud:
        hud.visible = hud_was_visible
    player.controls_locked = was_locked
    for enemy: Node in frozen:
        if is_instance_valid(enemy):
            enemy.process_mode = Node.PROCESS_MODE_INHERIT
    for enemy_3d: Node3D in hidden:
        if is_instance_valid(enemy_3d):
            enemy_3d.visible = true
    player.model.visible = player_was_visible
    if leo:
        leo.visible = leo_was_visible
    _busy = false
    if _chose == 1:
        await super.interact(player)
        # Mochila llena: el ítem sigue ahí y vuelve a verse.
        if is_instance_valid(self) and not is_queued_for_deletion() and count > 0:
            visible = true


## Vista del rostro del cadáver más cercano (el que tiene el ítem): de frente y un poco de lado. Si no hay, la misma vista.
func _face_view(fallback: Transform3D, away: Vector3) -> Transform3D:
    var body: Infected = null
    var best := 2.5
    for node: Node in get_parent().get_parent().find_children("*", "Infected", true, false):
        var d := (node as Node3D).global_position.distance_to(global_position)
        if d < best:
            best = d
            body = node as Infected
    if body == null:
        return fallback
    var skeleton := body._skeleton_of_model()
    if skeleton == null or skeleton.find_bone("Head") < 0:
        return fallback
    var head := (skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Head"))).origin + Vector3(0, 0.1, 0)
    var forward := -(body.model.global_basis * Vector3.FORWARD).slide(Vector3.UP).normalized()
    var direction := (forward * 0.8 + away * 0.5).normalized()
    var position := head + direction * FACE_DISTANCE + Vector3(0, 0.1, 0)
    return Transform3D(Basis.looking_at(head - position, Vector3.UP), position)


## Texto, barra y botones del acercamiento (se arman por código: son pocos).
func _build_overlay() -> CanvasLayer:
    var layer := CanvasLayer.new()
    layer.layer = 60
    var root := Control.new()
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(root)
    var title := Label.new()
    title.text = look_text
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    title.add_theme_color_override("font_color", Color(0.9, 0.84, 0.74))
    title.add_theme_color_override("font_shadow_color", Color.BLACK)
    title.add_theme_constant_override("shadow_offset_x", 2)
    title.add_theme_constant_override("shadow_offset_y", 2)
    # Dentro de la barra de cine de abajo.
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    title.anchor_top = 1.0
    title.anchor_bottom = 1.0
    title.anchor_right = 0.62
    title.offset_left = 40.0
    title.offset_top = -62.0
    title.offset_bottom = -14.0
    root.add_child(title)
    title.modulate.a = 0.0
    create_tween().tween_property(title, "modulate:a", 1.0, 1.6).set_delay(0.8)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 14)
    # A la derecha abajo: deja libre el centro de la pantalla, donde está el cuerpo.
    column.anchor_left = 1.0
    column.anchor_right = 1.0
    column.anchor_top = 1.0
    column.anchor_bottom = 1.0
    column.offset_left = -400.0
    column.offset_right = -30.0
    column.offset_top = -250.0
    column.offset_bottom = -30.0
    root.add_child(column)
    var bar := ProgressBar.new()
    bar.name = "Bar"
    bar.max_value = 1.0
    bar.show_percentage = false
    bar.custom_minimum_size = Vector2(0, 22)
    column.add_child(bar)
    var grab := Button.new()
    grab.text = "MANTÉN PARA COGER"
    grab.custom_minimum_size = Vector2(0, 88)
    grab.add_theme_font_size_override("font_size", 30)
    grab.button_down.connect(func() -> void: _holding = true)
    grab.button_up.connect(func() -> void: _holding = false)
    column.add_child(grab)
    var leave := Button.new()
    leave.text = "DEJAR"
    leave.custom_minimum_size = Vector2(0, 64)
    leave.add_theme_font_size_override("font_size", 24)
    leave.pressed.connect(func() -> void: _chose = -1)
    column.add_child(leave)
    add_child(layer)
    return layer
