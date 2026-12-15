extends "res://tests/test_case.gd"
## Impactos en carne por arma: clase de impacto en los datos, 4 a 6 variantes por tipo, sin repetir muestra seguida y
## el infectado suena según el arma y la zona (cuerpo o cabeza). Uso: godot --headless --path . -s res://tests/impact_sound_test.gd

const WEAPON_DIR := "res://data/weapons/"
const IMPACTS := ["pistol", "light", "heavy"]


func _run() -> void:
    _impact_data()
    await _start_game("user://impact_sound_test.json")
    await _flesh_sounds()
    _finish()


func _weapon_files() -> Array:
    var out := []
    for file in DirAccess.get_files_at(WEAPON_DIR):
        if file.ends_with(".tres"):
            out.append(file)
    return out


## Clase de impacto válida por arma y sus muestras (4 a 6 variantes por tipo).
func _impact_data() -> void:
    for file in _weapon_files():
        var w := load(WEAPON_DIR + file) as WeaponData
        _check(w.impact in IMPACTS, "%s: impact «%s» es pistol, light o heavy" % [file.get_basename(), w.impact])
    for kind: String in IMPACTS:
        for prefix in ["hit_", "head_"]:
            var count := 0
            for i in 8:
                if ResourceLoader.exists("res://assets/audio/sfx/%s%s_%d.ogg" % [prefix, kind, i + 1]):
                    count += 1
            _check(count >= 4 and count <= 6, "%s%s: %d variantes (4 a 6)" % [prefix, kind, count])
    _check((load(WEAPON_DIR + "shotgun.tres") as WeaponData).impact == "heavy" and (load(WEAPON_DIR + "assault_rifle.tres") as WeaponData).impact == "light"
            and (load(WEAPON_DIR + "pistol.tres") as WeaponData).impact == "pistol", "escopeta heavy, fusil light, pistola pistol")


## Impactos en carne: nunca la misma muestra dos veces seguidas, y el infectado usa la clase del arma (cuerpo o cabeza).
func _flesh_sounds() -> void:
    var sfx: Sfx = Sfx._instance
    for kind: String in ["hit_pistol", "head_light", "hit_heavy"]:
        var last: AudioStream = null
        var repeats := 0
        var distinct := {}
        for i in 120:
            var s: AudioStream = sfx._stream_for(kind)
            if s == last:
                repeats += 1
            last = s
            distinct[s] = true
        _check(repeats == 0 and distinct.size() >= 4, "%s: sin repetir seguido, %d variantes distintas" % [kind, distinct.size()])
    var stage := Node3D.new()
    root.add_child(stage)
    var z := (load("res://actors/enemies/infected.tscn") as PackedScene).instantiate() as Infected
    z.data = load("res://data/enemies/infected_heavy.tres")
    stage.add_child(z)
    z.global_position = Vector3(0, 0.05, 300)
    await _frames(2)
    z.health = 999
    Sfx.reset_play_counts()
    z.take_hit(1, z.global_position + Vector3(0, 1.2, 4), z.global_position + Vector3(0, 1.0, 0), 0.0, 1, false, "pistol")
    z.take_hit(1, z.global_position + Vector3(0, 1.2, 4), z.global_position + Vector3(0, 1.6, 0), 0.0, 1, true, "light")
    z.take_hit(1, z.global_position + Vector3(0, 1.2, 4), z.global_position + Vector3(0, 1.0, 0), 0.0, 5, false, "heavy")
    _check(Sfx.play_count("hit_pistol") == 1 and Sfx.play_count("head_light") == 1 and Sfx.play_count("hit_heavy") == 1,
            "infectado: cuerpo y cabeza suenan según el arma")
    stage.queue_free()
