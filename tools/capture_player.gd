extends SceneTree
## Isabella con cada arma: apuntando, recargando y su mano de cerca; y sus otros movimientos.
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x720 -s res://tools/capture_player.gd -- <carpeta> [armas|cuerpo] [modelo.glb]
const WEAPONS: PackedStringArray = ["pistol", "mauser", "shotgun", "assault_rifle", "sniper_rifle", "grenade_launcher", "bazooka"]
const BODY := [["Idle", .3, 100], ["Walk", .25, 100], ["Walk", .25, 15], ["Jog", .2, 100], ["Jog", .2, 45], ["Sprint", .2, 100], ["Hit_Chest", .15, 60], ["Hit_Head", .15, 60], ["PickUp_Table", .5, 100], ["Interact", .5, 100], ["Crouch_Idle", .3, 100], ["Death01", .6, 0], ["Death01", 1.2, 0], ["Death01", 2.3, 0]]
var cam: Camera3D
var player: Player
var out: String


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    out = args[0]
    GameState.new_game()
    var stage := Node3D.new()
    root.add_child(stage)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color(0.36, 0.37, 0.40)
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color(0.8, 0.8, 0.84)
    env.environment.ambient_light_energy = 0.55
    stage.add_child(env)
    for cfg: Array in [[Vector3(-35, -30, 0), 0.7], [Vector3(-20, 150, 0), 0.4]]:
        var sun := DirectionalLight3D.new()
        sun.rotation_degrees = cfg[0]
        sun.light_energy = cfg[1]
        stage.add_child(sun)
    var ground := MeshInstance3D.new()
    ground.mesh = PlaneMesh.new()
    ground.mesh.size = Vector2(30, 30)
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.3, 0.3, 0.32)
    ground.material_override = paint
    stage.add_child(ground)
    cam = Camera3D.new()
    stage.add_child(cam)
    cam.make_current()
    player = (load("res://actors/player/player.tscn") as PackedScene).instantiate()
    if args.size() > 2:
        var old := player.get_node("Model")
        player.remove_child(old)
        old.free()
        var model := (load(args[2]) as PackedScene).instantiate()
        model.name = "Model"
        player.add_child(model)
        player.move_child(model, 0)
    stage.add_child(player)
    player.set_physics_process(false)
    player.combat.set_physics_process(false)
    await create_timer(0.4).timeout
    if args.size() > 1 and args[1] == "cuerpo":
        for k in BODY.size():
            player.health = BODY[k][2]
            player._speed = 1.0 if BODY[k][0] in ["Walk", "Jog"] else 0.0
            _pose(BODY[k][0], BODY[k][1])
            await _shot("%02d_%s_%d" % [k, BODY[k][0], BODY[k][2]], 50.0, "")
            await _shot("%02d_%s_%d_atras" % [k, BODY[k][0], BODY[k][2]], 230.0, "")
    else:
        for id in WEAPONS if args.size() < 4 else args[3].split(","):
            var item := load("res://data/items/%s.tres" % id) as ItemData
            GameState.inventory.clear()
            GameState.inventory.add(item)
            GameState.equip(item)
            player.combat.sync_from_state()
            player.combat.aiming = true
            await process_frame
            player.combat.held.visible = true
            _pose("Pistol_Aim_Neutral", 0.3)
            await _shot(id + "_1_derecha", 115.0, "")
            await _shot(id + "_2_izquierda", -65.0, "")
            await _shot(id + "_3_mano_d", 105.0, "RightHand")
            await _shot(id + "_4_mano_i", -90.0, "LeftHand")
            await _shot(id + "_7_mano_d_izq", -80.0, "RightHand", 0.8)
            await _shot(id + "_8_mano_i_der", 100.0, "LeftHand", 0.8)
            await _shot(id + "_5_frente", 20.0, "RightHand", 1.5)
            player.combat.reloading = true
            _pose("Pistol_Reload", 0.5)
            for t: float in [0.2, 0.46]:
                player.combat._reload_timer = item.weapon.reload_time * (1.0 - t)
                await _shot("%s_6_recarga_%02d" % [id, int(t * 100)], 40.0, "")
            player.combat.reloading = false
    quit()


func _pose(clip: String, at: float) -> void:
    player.anim.play("cony/" + clip, 0.0)
    player.anim.seek(at, true)
    player.anim.pause()


func _shot(file: String, yaw: float, hand: String, away := 1.1) -> void:
    player.model.rotation_degrees.y = yaw
    await create_timer(0.25).timeout
    if hand != "":
        var skeleton := player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
        var at := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(hand)).origin
        cam.fov = 20.0
        cam.global_position = at + Vector3(0.0, 0.10, away)
        cam.look_at(at)
    else:
        cam.fov = 24.0
        cam.global_position = Vector3(0.0, 1.0, 4.8)
        cam.look_at(Vector3(0.0, 0.85, 0.0))
    await process_frame
    await process_frame
    root.get_viewport().get_texture().get_image().save_jpg(out.path_join(file + ".jpg"), 0.9)
