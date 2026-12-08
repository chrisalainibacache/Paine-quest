extends CanvasLayer
## Interfaz en pantalla: controles táctiles, munición, estado de Isabella,
## destello rojo al recibir daño y pantalla de muerte.
## ACCIÓN aparece en el lugar de DISPARAR cuando Isabella tiene algo a mano.

signal inventory_requested
signal retry_requested
signal rewarded_continue_requested

const CONDITION_COLORS := {
    "Bien": Color(0.45, 0.85, 0.45),
    "Precaución": Color(0.95, 0.75, 0.25),
    "Peligro": Color(0.95, 0.25, 0.2),
}

@onready var fire_button: Control = $FireButton
@onready var action_button: Control = $ActionButton
@onready var aim_button: Control = $AimButton
@onready var ammo_label: Label = $AmmoLabel
@onready var condition_label: Label = $ConditionLabel
@onready var damage_flash: ColorRect = $DamageFlash
@onready var death_screen: Control = $DeathScreen
@onready var reward_continue_button: Button = $DeathScreen/RewardContinue

var player: Player
var _help_button: Button
var _reward_continue_used := false


func _ready() -> void:
    add_to_group("hud")
    add_to_group("hud")
    fire_button.visible = false
    action_button.visible = false
    damage_flash.color.a = 0.0
    death_screen.visible = false
    $DeathScreen/Retry.pressed.connect(func() -> void: retry_requested.emit())
    reward_continue_button.visible = false
    reward_continue_button.pressed.connect(_offer_rewarded_continue)
    _create_help_button()
    _apply_safe_area()
    get_viewport().size_changed.connect(_apply_safe_area)


static func calculate_safe_insets(viewport_size: Vector2, safe_rect: Rect2) -> Vector4:
    return Vector4(
        maxf(0.0, safe_rect.position.x),
        maxf(0.0, safe_rect.position.y),
        maxf(0.0, viewport_size.x - safe_rect.end.x),
        maxf(0.0, viewport_size.y - safe_rect.end.y)
    )


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        _release_touch_inputs()


func _release_touch_inputs() -> void:
    var stick := get_node_or_null("VirtualStick") as Control
    if stick:
        stick.set("_touch_index", -1)
        stick.set("_vector", Vector2.ZERO)
        stick.queue_redraw()
    for action in [&"move_left", &"move_right", &"move_forward", &"move_back"]:
        Input.action_release(action)
    _force_release_button(fire_button, &"fire")
    _force_release_button(action_button, &"interact")
    _force_release_button(aim_button, &"aim")
    _force_release_button(get_node_or_null("BagButton") as Control, &"inventory")


func _force_release_button(button: Control, action: StringName) -> void:
    if button == null:
        return
    button.set("_touch_index", -1)
    button.set("_release_token", int(button.get("_release_token")) + 1)
    button.queue_redraw()
    Input.action_release(action)


func _apply_safe_area() -> void:
    var viewport_size := get_viewport().get_visible_rect().size
    var window_size := Vector2(DisplayServer.window_get_size())
    if window_size.x <= 0.0 or window_size.y <= 0.0:
        return
    var safe_area := DisplayServer.get_display_safe_area()
    if safe_area.size.x <= 0 or safe_area.size.y <= 0:
        return
    var window_position := DisplayServer.window_get_position()
    var scale := viewport_size / window_size
    var safe_rect := Rect2(Vector2(safe_area.position - window_position) * scale, Vector2(safe_area.size) * scale)
    var insets := calculate_safe_insets(viewport_size, safe_rect)
    aim_button.offset_left = 118.0 + insets.x
    aim_button.offset_top = -452.0 - insets.w
    aim_button.offset_right = 242.0 + insets.x
    aim_button.offset_bottom = -328.0 - insets.w
    for button: Control in [fire_button, action_button]:
        button.offset_left = -208.0 - insets.z
        button.offset_top = -208.0 - insets.w
        button.offset_right = -92.0 - insets.z
        button.offset_bottom = -92.0 - insets.w
    var bag := get_node_or_null("BagButton") as Control
    if bag:
        bag.offset_left = -132.0 - insets.z
        bag.offset_top = 20.0 + insets.y
        bag.offset_right = -32.0 - insets.z
        bag.offset_bottom = 120.0 + insets.y
    ammo_label.offset_left = -250.0 - insets.z
    ammo_label.offset_top = -270.0 - insets.w
    ammo_label.offset_right = -50.0 - insets.z
    ammo_label.offset_bottom = -230.0 - insets.w
    condition_label.position = Vector2(28.0 + insets.x, 20.0 + insets.y)
    if _help_button:
        _help_button.offset_left = -260.0 - insets.z
        _help_button.offset_top = 38.0 + insets.y
        _help_button.offset_right = -144.0 - insets.z
        _help_button.offset_bottom = 102.0 + insets.y


func bind(new_player: Player) -> void:
    player = new_player
    player.health_changed.connect(_on_health_changed)
    player.damaged.connect(_on_damaged)
    player.died.connect(_on_died)
    player.combat.ammo_changed.connect(_on_ammo_changed)
    player.combat.aiming_changed.connect(_on_aiming_changed)
    player.interaction.focus_changed.connect(_on_focus_changed)
    action_button.tapped.connect(player.interaction.queue_use)
    player.interaction.used.connect(_on_used)
    player.interaction.finished.connect(_on_used_finished)
    _on_health_changed(player.health, Player.MAX_HEALTH)
    _on_ammo_changed(player.combat.clip, player.combat.reserve)


func _process(delta: float) -> void:
    if _help_button:
        var leo: Node = get_tree().get_first_node_in_group("leo")
        _help_button.visible = leo != null and leo.has_news() and player != null \
                and player.is_alive() and not player.controls_locked \
                and not Dialogue.is_open() and not SceneLoader.is_busy()
    if player and player.is_alive() and not player.controls_locked and Input.is_action_just_pressed(&"inventory"):
        inventory_requested.emit()


## Botón táctil dinámico: no requiere editar hud.tscn ni un generador inexistente.
func _create_help_button() -> void:
    _help_button = Button.new()
    _help_button.name = "HelpButton"
    _help_button.text = "AYUDA"
    _help_button.custom_minimum_size = Vector2(116, 64)
    _help_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    _help_button.anchor_left = 1.0
    _help_button.anchor_right = 1.0
    _help_button.offset_left = -260.0
    _help_button.offset_top = 38.0
    _help_button.offset_right = -144.0
    _help_button.offset_bottom = 102.0
    _help_button.theme = preload("res://ui/theme/paine_theme.tres")
    _help_button.add_theme_font_size_override("font_size", 22)
    _help_button.focus_mode = Control.FOCUS_NONE
    _help_button.visible = false
    add_child(_help_button)
    _help_button.pressed.connect(_on_help_tapped)


func _on_help_tapped() -> void:
    var leo: Node = get_tree().get_first_node_in_group("leo")
    if leo != null and leo.has_news():
        leo.explain_news()


## Aviso chico y discreto del último uso (sirve para ver si un toque llegó).
func _on_used(target: Interactable) -> void:
    var label := get_node_or_null("UseNotice") as Label
    if label == null:
        label = Label.new()
        label.name = "UseNotice"
        label.position = Vector2(24.0, 668.0)
        label.add_theme_font_size_override("font_size", 15)
        label.modulate = Color(0.75, 0.75, 0.7, 0.55)
        add_child(label)
    label.text = "%s · %s" % [target.prompt, target.name]
    label.visible = true
    get_tree().create_timer(3.0, true, false, true).timeout.connect(func() -> void:
        if is_instance_valid(label):
            label.visible = false)


func _on_used_finished(target: Interactable, seconds: float) -> void:
    var label := get_node_or_null("UseNotice") as Label
    if label:
        label.text = "%s · %s · %.1f s" % [target.prompt, target.name, seconds]
        label.visible = true


func _on_aiming_changed(aiming: bool) -> void:
    fire_button.visible = aiming
    if aiming:
        action_button.visible = false


func _on_focus_changed(target: Interactable) -> void:
    action_button.visible = target != null and not player.combat.aiming
    if target:
        action_button.label = target.prompt
        action_button.queue_redraw()


func _on_ammo_changed(clip: int, reserve: int) -> void:
    ammo_label.visible = player.combat.has_weapon()
    aim_button.visible = player.combat.has_weapon()
    ammo_label.text = "%d  /  %d" % [clip, reserve]
    ammo_label.modulate = Color(1, 0.4, 0.35) if clip == 0 else Color.WHITE


func _on_health_changed(_health: int, _max_health: int) -> void:
    var condition := player.get_condition()
    condition_label.text = condition.to_upper()
    condition_label.add_theme_color_override("font_color", CONDITION_COLORS[condition])


func _on_damaged(_amount: int) -> void:
    damage_flash.color.a = 0.45
    create_tween().tween_property(damage_flash, "color:a", 0.0, 0.5)


func _on_died() -> void:
    await get_tree().create_timer(1.8).timeout
    death_screen.visible = true
    reward_continue_button.visible = not _reward_continue_used and Ads.available()
    reward_continue_button.disabled = false
    death_screen.modulate.a = 0.0
    create_tween().tween_property(death_screen, "modulate:a", 1.0, 0.8)


func _offer_rewarded_continue() -> void:
    if _reward_continue_used or not reward_continue_button.visible:
        return
    reward_continue_button.disabled = true
    Ads.show_rewarded(&"death_continue", func(rewarded: bool) -> void:
        if rewarded:
            _reward_continue_used = true
            reward_continue_button.visible = false
            rewarded_continue_requested.emit()
            return
        reward_continue_button.disabled = false
        reward_continue_button.visible = Ads.available()
    )
