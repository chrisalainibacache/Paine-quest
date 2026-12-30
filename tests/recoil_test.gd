extends "res://tests/test_case.gd"
## Culatazo de Isabella (recoil_kick.gd): datos por arma, huesos que se mueven y vuelven, ráfaga con tope y bloqueo en cinemáticas.
## Uso: godot --headless --path . -s res://tests/recoil_test.gd

const WEAPON_DIR := "res://data/weapons/"
const TARGETS := ["Spine", "Chest", "Head", "RightUpperArm", "LeftUpperArm"]
const MOVE_MIN := 0.02   # rad que debe moverse cada hueso objetivo
const REST_MAX := 0.004   # rad: «volvió a su pose»
const RETURN_MAX := 0.5   # s
## rad: por debajo no es movimiento sino redondeo. Quaternion.angle_to() usa acos(): un solo paso de float32 bajo 1 ya da
## 0,00069 rad con la pose idéntica, y según el redondeo aparecía o no (cortó la compilación del APK dos veces).
const STILL_MAX := 0.002

var skeleton: Skeleton3D
var kick: SkeletonModifier3D
var _hips := 0
var _sample_base: Array[Quaternion] = []
var _hips_base := Vector3.ZERO
var _peak: Array[float] = []
var _hips_peak := 0.0
var _last_moved := 0


func _run() -> void:
    _weapon_data()
    await _start_game("user://recoil_test.json")
    var player: Player = main.player
    skeleton = player.model.find_child("GeneralSkeleton", true, false) as Skeleton3D
    await _frames(5)
    kick = player.combat._recoil
    _check(skeleton != null and kick != null, "culatazo: Isabella tiene el modificador de huesos")
    if kick == null:
        _finish()
        return
    player.anim.active = false   # pose congelada: se mide solo el culatazo
    # La postura RE3 (player_posture.gd) también mueve estos huesos: apagada, para medir solo el culatazo.
    for child in skeleton.get_children():
        if child.get_script() == Player.POSTURE:
            child.active = false
    await _frames(3)
    for file in _weapon_files():
        await _kick_weapon(load(WEAPON_DIR + file) as WeaponData, file.get_basename())
    await _stacking()
    await _blocked(player)
    await _from_combat(player)
    _finish()


func _weapon_files() -> Array:
    var out := []
    for file in DirAccess.get_files_at(WEAPON_DIR):
        if file.ends_with(".tres"):
            out.append(file)
    return out


## Datos válidos: fuerza, tiempo y paso en rango.
func _weapon_data() -> void:
    for file in _weapon_files():
        var w := load(WEAPON_DIR + file) as WeaponData
        var id: String = file.get_basename()
        _check(w.recoil > 0.0 and w.recoil <= 4.0, "%s: recoil %.2f en (0, 4]" % [id, w.recoil])
        _check(w.recoil_time >= 0.15 and w.recoil_time <= 0.36, "%s: recoil_time %.2f s entre 0,15 y 0,36" % [id, w.recoil_time])
        _check(w.recoil_step >= 0.0 and w.recoil_step <= 0.1, "%s: recoil_step %.2f m entre 0 y 0,1" % [id, w.recoil_step])
    var shotgun := load(WEAPON_DIR + "shotgun.tres") as WeaponData
    var pistol := load(WEAPON_DIR + "pistol.tres") as WeaponData
    _check(shotgun.recoil > pistol.recoil * 2.0 and shotgun.recoil_step > 0.0, "la escopeta patea mucho más que la pistola y da un paso")


## Pose global de los huesos objetivo (lo que se dibuja: el esqueleto restaura la pose local tras los modificadores).
func _pose() -> Array[Quaternion]:
    var out: Array[Quaternion] = []
    for bone_name: String in TARGETS:
        out.append(skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).basis.get_rotation_quaternion())
    return out


func _max_dev(base: Array[Quaternion]) -> Array[float]:
    var out: Array[float] = []
    for i in TARGETS.size():
        out.append(skeleton.get_bone_global_pose(skeleton.find_bone(TARGETS[i])).basis.get_rotation_quaternion().angle_to(base[i]))
    return out


## Se mide justo al terminar el modificador (modification_processed): después el esqueleto restaura la pose local.
func _sample() -> void:
    var dev := _max_dev(_sample_base)
    var biggest := 0.0
    for i in dev.size():
        _peak[i] = maxf(_peak[i], dev[i])
        biggest = maxf(biggest, dev[i])
    _hips_peak = maxf(_hips_peak, skeleton.get_bone_global_pose(_hips).origin.distance_to(_hips_base) * skeleton.global_transform.basis.get_scale().x)
    if biggest >= REST_MAX:
        _last_moved = Time.get_ticks_msec()


## Un disparo mueve cada hueso objetivo más que el umbral y todos vuelven a la pose en menos de 0,5 s.
func _kick_weapon(w: WeaponData, id: String) -> void:
    _hips = skeleton.find_bone("Hips")
    _sample_base = _pose()
    _hips_base = skeleton.get_bone_global_pose(_hips).origin
    _peak = []
    _peak.resize(TARGETS.size())
    _peak.fill(0.0)
    _hips_peak = 0.0
    kick.modification_processed.connect(_sample)
    var start := Time.get_ticks_msec()
    _last_moved = start
    kick.kick(w.recoil, w.recoil_time, w.recoil_step)
    await _seconds(0.9)
    kick.modification_processed.disconnect(_sample)
    for i in TARGETS.size():
        _check(_peak[i] > MOVE_MIN, "%s: %s se mueve %.3f rad (> %.2f)" % [id, TARGETS[i], _peak[i], MOVE_MIN])
    var returned := (_last_moved - start) / 1000.0
    _check(returned < RETURN_MAX, "%s: vuelve a la pose en %.2f s (< %.1f)" % [id, returned, RETURN_MAX])
    var final_dev := _max_dev(_sample_base)
    _check(final_dev.max() < 0.001 and not kick.active, "%s: termina en la pose original y se apaga" % id)
    if w.recoil_step > 0.0:
        _check(_hips_peak > w.recoil_step * 0.4, "%s: la cadera da su paso (%.3f m de %.2f)" % [id, _hips_peak, w.recoil_step])
    _check(skeleton.get_bone_global_pose(_hips).origin.distance_to(_hips_base) < 0.0005, "%s: la cadera vuelve a su sitio" % id)


## Ráfaga: se acumula con tope (1,6× la fuerza) y vuelve a reposo.
func _stacking() -> void:
    var w := load(WEAPON_DIR + "assault_rifle.tres") as WeaponData
    var top := 0.0
    for i in 3:
        for shot in 3:
            kick.kick(w.recoil, w.recoil_time, w.recoil_step)
            await process_frame
            top = maxf(top, kick.current())
    for i in 120:
        await process_frame
        top = maxf(top, kick.current())
    _check(top <= w.recoil * 1.6 + 0.001, "ráfaga: el culatazo acumulado (%.2f) respeta el tope %.2f" % [top, w.recoil * 1.6])
    _check(top > w.recoil * 0.8, "ráfaga: sí se nota (%.2f)" % top)
    await _seconds(0.7)
    _check(not kick.active and kick.current() == 0.0, "ráfaga: vuelve a reposo")


## Con cinemática o controles bloqueados no hay retroceso.
func _blocked(player: Player) -> void:
    player.cinematic_immune = true
    _check(await _stays_still(), "cinemática: no se mueve")
    player.cinematic_immune = false
    player.controls_locked = true
    _check(await _stays_still(), "controles bloqueados: no se mueve")
    player.controls_locked = false
    # CinematicGuard.begin también bloquea: mismo resultado.
    CinematicGuard.begin(self, player)
    _check(await _stays_still(), "CinematicGuard: sin culatazo")
    CinematicGuard.end(self, player)
    player.controls_locked = false   # end() solo devuelve la inmunidad y los enemigos


## Intenta un culatazo fuerte y dice si Isabella siguió quieta. Mide dentro del modificador (como _kick_weapon):
## al terminar el cuadro el esqueleto ya restauró la pose y no se vería ni un golpe real.
func _stays_still() -> bool:
    _sample_base = _pose()
    _peak.fill(0.0)
    kick.modification_processed.connect(_sample)
    kick.kick(2.0, 0.3, 0.05)
    await _frames(6)
    kick.modification_processed.disconnect(_sample)
    return _peak.max() < STILL_MAX and not kick.active and kick.current() == 0.0


## Un disparo real de PlayerCombat dispara el culatazo (y sin munición no).
func _from_combat(player: Player) -> void:
    var combat: PlayerCombat = player.combat
    combat.aiming = true
    var clip_before := combat.clip
    combat._fire_one(combat.weapon)
    await _frames(2)
    _check(combat.clip == clip_before - 1 and kick.current() > 0.05, "disparo real: PlayerCombat mueve el culatazo (%.2f)" % kick.current())
    await _seconds(0.6)
    combat.aiming = false
    _check(not kick.active, "disparo real: vuelve a reposo")
