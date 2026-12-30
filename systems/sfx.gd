class_name Sfx
extends Node
## Efectos de sonido: usa muestras OGG cuando existen y conserva recetas sintetizadas como respaldo.
## Cada sonido se sintetiza una vez al iniciar y se reutiliza. El nodo vive como
## autoload ("SfxPlayer"); el juego llama a la función estática Sfx.play().
## La firma pública de Sfx.play() se mantiene estable.

const RATE := 22050
const POOL_SIZE := 8
const SYNTHETIC_ALIASES := {
    "assault": "rifle",
    "bazooka": "launcher",
    "mauser": "shot",
    "chase": "groan_short",
    "death": "fall",
    "rise": "groan",
    "heavy_step": "fall",
    "groan_far": "groan",
    "hurt_low": "hurt",
    "breath_low": "hurt",
    "door_close": "door",
    "door_metal": "door",
    "gate_chain": "locked",
    "heal": "pickup",
    "radio_static": "typewriter",
    "hit_pistol": "hit", "hit_light": "hit", "hit_heavy": "hit",
    "head_pistol": "hit", "head_light": "hit", "head_heavy": "hit",
    "heartbeat_slow": "heartbeat", "heartbeat_fast": "heartbeat",
}
## Momento del segundo golpe («dub») de cada latido grabado, para vibrar a la par (tools/audio/build_pro.py).
const HEARTBEAT_DUB := {"heartbeat_slow": 0.30, "heartbeat_fast": 0.19}
## Skull: cuando aparece, ruge o revienta algo, el teléfono vibra largo (ms), más que con el latido.
const SKULL_RUMBLE := {"creature_door_smash": 450, "creature_roar_far": 600, "creature_scream_far": 350}

## El celular de Isabella: lo que dura cada zumbido (ms), para que el teléfono de verdad vibre a la par del que se oye.
const PHONE_RUMBLE := {"phone_buzz": 550, "phone_ring": 1300}

const GAIN := preload("res://systems/sound_gain.gd")

static var _instance: Sfx
static var _play_counts: Dictionary = {}
## Pulsos de vibración pedidos por los latidos y por Skull (para las pruebas; en escritorio Godot no vibra).
static var heartbeat_pulses := 0
static var phone_pulses := 0   # zumbidos del celular de Isabella que hicieron vibrar el teléfono
static var _vibrates_until := 0   # milisegundo en que termina la vibración en curso
## Bus con el eco de la sala actual (lo fija AudioDirector al cambiar de sala; ver room_acoustics.gd).
static var _room_bus := "Sfx"

var _streams: Dictionary = {}
var _real_streams: Dictionary = {}
var _players_3d: Array[AudioStreamPlayer3D] = []
var _players_2d: Array[AudioStreamPlayer] = []
var _next_3d := 0
var _next_2d := 0
## Última variante usada por sonido: nunca suena la misma muestra dos veces seguidas.
var _last_variant: Dictionary = {}
## Nombre de archivo de cada muestra (para buscar su corrección de volumen) y corrección de la última elegida.
var _variant_names: Dictionary = {}
var _picked_gain := 0.0


func _ready() -> void:
    _instance = self
    process_mode = Node.PROCESS_MODE_ALWAYS
    seed(1234)
    _streams["shot"] = _make(0.32, _shot)
    _streams["click"] = _make(0.06, _click)
    _streams["reload"] = _make(0.5, _reload)
    _streams["hit"] = _make(0.14, _hit)
    _streams["groan"] = _make(1.3, _groan)
    _streams["groan_short"] = _make(0.6, _groan)
    _streams["bite"] = _make(0.35, _bite)
    _streams["hurt"] = _make(0.3, _hurt)
    _streams["fall"] = _make(0.45, _fall)
    _streams["hiss"] = _make(0.7, _hiss)
    _streams["meow"] = _make(0.62, _meow)
    _streams["bark"] = _make(0.3, _bark)
    _streams["bark_deep"] = _make(0.42, _bark_deep)
    _streams["shotgun"] = _make(0.55, _shotgun)
    _streams["rifle"] = _make(0.28, _rifle)
    _streams["launcher"] = _make(0.4, _launcher)
    _streams["explosion"] = _make(1.6, _explosion)
    _streams["door"] = _make(0.9, _door)
    _streams["locked"] = _make(0.3, _locked)
    _streams["unlock"] = _make(0.35, _unlock)
    _streams["pickup"] = _make(0.3, _pickup)
    _streams["menu"] = _make(0.07, _menu)
    _streams["page"] = _make(0.3, _page)
    _streams["typewriter"] = _make(1.1, _typewriter)
    _streams["heartbeat"] = _make(0.6, _heartbeat)
    for i in POOL_SIZE:
        var p3 := AudioStreamPlayer3D.new()
        p3.unit_size = 4.0
        p3.max_distance = 30.0
        p3.bus = "Sfx"
        add_child(p3)
        _players_3d.append(p3)
        var p2 := AudioStreamPlayer.new()
        p2.bus = "Sfx"
        add_child(p2)
        _players_2d.append(p2)


## Reproduce un sonido. Con posición suena en 3D; sin ella, plano.
## `pitch` multiplica el tono (1,0 = normal): sirve para reutilizar una muestra más aguda o más grave.
static func play(sound: String, at: Variant = null, volume_db: float = 0.0, pitch_jitter: float = 0.06, pitch: float = 1.0) -> void:
    _play_counts[sound] = int(_play_counts.get(sound, 0)) + 1
    if SKULL_RUMBLE.has(sound):
        _pulse(int(SKULL_RUMBLE[sound]))
    if PHONE_RUMBLE.has(sound):
        phone_pulses += 1
        vibrate(int(PHONE_RUMBLE[sound]), true)
    if _instance:
        _instance._play(sound, at, volume_db, pitch_jitter, pitch)


## Como play(), con variación de tono y de volumen (impactos en carne: tono ±8 %, volumen ±1,5 dB).
static func play_varied(sound: String, at: Variant = null, volume_db: float = 0.0, pitch_spread := 0.08, volume_spread_db := 1.5) -> void:
    play(sound, at, volume_db + randf_range(-volume_spread_db, volume_spread_db), pitch_spread)


## Latido con vibración a la par: un pulso con cada golpe del «lub-dub».
static func heartbeat(volume_db: float, fast: bool) -> void:
    var sound := "heartbeat_fast" if fast else "heartbeat_slow"
    play(sound, null, volume_db, 0.0)
    _pulse(55 if fast else 45)
    if _instance and _instance.is_inside_tree():
        _instance.get_tree().create_timer(HEARTBEAT_DUB[sound]).timeout.connect(_pulse.bind(35 if fast else 30))


static func _pulse(ms: int) -> void:
    heartbeat_pulses += 1
    vibrate(ms)


## Toda vibración del juego pasa por aquí. En Android una vibración nueva corta la que está sonando: la de un paso o un golpe chico
## apagaba la larga de la puerta que revienta. Por eso la corta se omite si la otra todavía dura más; `cut` la impone igual.
## Se apaga entera en Opciones.
static func vibrate(ms: int, cut := false) -> void:
    if not GameSettings.get_vibration():
        return
    var now := Time.get_ticks_msec()
    if not cut and now + ms <= _vibrates_until:
        return
    _vibrates_until = now + ms
    Input.vibrate_handheld(ms)


## Sala con eco: los efectos en 3D y planos (no los del menú) pasan por este bus.
static func set_room_bus(bus: String) -> void:
    _room_bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Sfx"


static func room_bus() -> String:
    return _room_bus


## Espía determinista para pruebas: cuenta solicitudes aunque falte el reproductor.
static func play_count(sound: String) -> int:
    return int(_play_counts.get(sound, 0))


static func reset_play_counts() -> void:
    _play_counts.clear()


func _play(sound: String, at: Variant, volume_db: float, pitch_jitter: float, pitch_mul: float = 1.0) -> void:
    _picked_gain = 0.0
    var stream := _stream_for(sound)
    if stream == null:
        return
    volume_db += _picked_gain
    var pitch := (1.0 + randf_range(-pitch_jitter, pitch_jitter)) * pitch_mul
    var bus := "Ui" if sound in ["menu", "page", "typewriter"] else _room_bus
    if at is Vector3:
        var p3 := _players_3d[_next_3d]
        _next_3d = (_next_3d + 1) % POOL_SIZE
        p3.stream = stream
        p3.bus = bus
        p3.global_position = at
        p3.volume_db = volume_db
        p3.pitch_scale = pitch
        p3.play()
    else:
        var p2 := _players_2d[_next_2d]
        _next_2d = (_next_2d + 1) % POOL_SIZE
        p2.stream = stream
        p2.bus = bus
        p2.volume_db = volume_db
        p2.pitch_scale = pitch
        p2.play()


## Busca <nombre>.ogg y <nombre>_1.._8. Si no hay muestra, usa la receta
## sintetizada equivalente (incluidos los alias de armas definidos en AUDIO_PLAN §9).
func _stream_for(sound: String) -> AudioStream:
    if _real_streams.has(sound):
        return _choose_stream(sound, _real_streams[sound])
    var variants: Array[AudioStream] = []
    var names: Array[String] = []
    for index in 9:
        var suffix := "" if index == 0 else "_" + str(index)
        var path := "res://assets/audio/sfx/%s%s.ogg" % [sound, suffix]
        if ResourceLoader.exists(path):
            var audio := load(path) as AudioStream
            if audio:
                variants.append(audio)
                names.append(sound + suffix)
    _real_streams[sound] = variants
    _variant_names[sound] = names
    return _choose_stream(sound, variants)


## Separa la selección de muestras del fallback para poder probarlo sin borrar assets.
func _choose_stream(sound: String, variants: Array) -> AudioStream:
    if not variants.is_empty():
        var pick := randi_range(0, variants.size() - 1)
        if variants.size() > 1 and pick == int(_last_variant.get(sound, -1)):
            pick = (pick + randi_range(1, variants.size() - 1)) % variants.size()
        _last_variant[sound] = pick
        var names: Array = _variant_names.get(sound, [])
        if pick < names.size():
            _picked_gain = float(GAIN.SFX.get(names[pick], 0.0))
        return variants[pick] as AudioStream
    return _fallback_stream(sound)


func _fallback_stream(sound: String) -> AudioStream:
    var fallback_name := String(SYNTHETIC_ALIASES.get(sound, sound))
    return _streams.get(fallback_name)


func _make(seconds: float, generator: Callable) -> AudioStreamWAV:
    var count := int(seconds * RATE)
    var data := PackedByteArray()
    data.resize(count * 2)
    var lowpass := 0.0
    for i in count:
        var t := float(i) / RATE
        var sample: float = generator.call(t, seconds, lowpass)
        lowpass = sample
        data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32000.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    stream.data = data
    return stream


# --- Recetas de sonido (t = segundos, length = duración, prev = muestra anterior)

func _shot(t: float, _length: float, prev: float) -> float:
    var noise := randf_range(-1.0, 1.0)
    var body := lerpf(prev, noise, 0.35)  # ruido filtrado: estampido grave
    var crack := noise * exp(-t * 90.0)
    var thump := sin(TAU * 70.0 * t) * exp(-t * 18.0)
    return (body * 1.4 + crack * 0.8 + thump * 0.9) * exp(-t * 11.0)


func _click(t: float, _length: float, _prev: float) -> float:
    return sin(TAU * 2400.0 * t) * exp(-t * 160.0) * 0.6


func _reload(t: float, _length: float, _prev: float) -> float:
    var a := sin(TAU * 1800.0 * t) * exp(-t * 120.0)
    var t2 := maxf(t - 0.28, 0.0)
    var b := sin(TAU * 1300.0 * t2) * exp(-t2 * 90.0) * (1.0 if t > 0.28 else 0.0)
    return (a + b) * 0.5


func _hit(t: float, _length: float, prev: float) -> float:
    var noise := lerpf(prev, randf_range(-1.0, 1.0), 0.25)
    return (noise * 1.6 + sin(TAU * 110.0 * t) * 0.5) * exp(-t * 28.0)


func _groan(t: float, length: float, prev: float) -> float:
    var wobble := 1.0 + sin(TAU * 3.1 * t) * 0.08 + sin(TAU * 0.7 * t) * 0.12
    var phase := fmod(t * 82.0 * wobble, 1.0)
    var saw := phase * 2.0 - 1.0
    var rasp := lerpf(prev, randf_range(-1.0, 1.0), 0.2) * 0.6
    var envelope := sin(PI * clampf(t / length, 0.0, 1.0))
    return lerpf(prev, saw * 0.6 + rasp, 0.18) * envelope * 1.6


func _bite(t: float, _length: float, prev: float) -> float:
    var noise := lerpf(prev, randf_range(-1.0, 1.0), 0.5)
    var crunch: float = noise * (0.6 + 0.4 * signf(sin(TAU * 34.0 * t)))
    return crunch * exp(-t * 8.0)


func _hurt(t: float, length: float, _prev: float) -> float:
    var f := lerpf(520.0, 330.0, t / length)
    return sin(TAU * f * t) * sin(PI * t / length) * 0.5


func _fall(t: float, _length: float, prev: float) -> float:
    var noise := lerpf(prev, randf_range(-1.0, 1.0), 0.12)
    return (noise * 2.2 + sin(TAU * 55.0 * t) * 0.6) * exp(-t * 9.0)


func _hiss(t: float, length: float, prev: float) -> float:
    # Bufido de gata: ruido agudo con ataque rápido y cola larga.
    var noise := randf_range(-1.0, 1.0) - prev * 0.6
    var envelope := minf(t / 0.03, 1.0) * pow(1.0 - t / length, 1.5)
    return noise * envelope * 0.45


func _door(t: float, _length: float, prev: float) -> float:
    # Chirrido de bisagra + golpe de la puerta al cerrarse.
    var creak_f := 240.0 + sin(TAU * 7.0 * t) * 60.0
    var creak := signf(sin(TAU * creak_f * t)) * 0.12 * exp(-t * 3.0) * (1.0 if t < 0.6 else 0.0)
    var t2 := maxf(t - 0.62, 0.0)
    var thud := (lerpf(prev, randf_range(-1.0, 1.0), 0.15) * 1.5 + sin(TAU * 60.0 * t2) * 0.7) * exp(-t2 * 14.0) * (1.0 if t > 0.62 else 0.0)
    return creak + thud


func _locked(t: float, _length: float, prev: float) -> float:
    # Manilla que no gira: dos golpecitos metálicos secos.
    var a := sin(TAU * 900.0 * t) * exp(-t * 70.0)
    var t2 := maxf(t - 0.12, 0.0)
    var b := sin(TAU * 820.0 * t2) * exp(-t2 * 70.0) * (1.0 if t > 0.12 else 0.0)
    return (a + b) * 0.4 + lerpf(prev, randf_range(-1.0, 1.0), 0.3) * exp(-t * 40.0) * 0.3


func _unlock(t: float, _length: float, _prev: float) -> float:
    var a := sin(TAU * 1500.0 * t) * exp(-t * 60.0)
    var t2 := maxf(t - 0.16, 0.0)
    var b := sin(TAU * 1100.0 * t2) * exp(-t2 * 40.0) * (1.0 if t > 0.16 else 0.0)
    return (a * 0.5 + b * 0.6) * 0.6


func _pickup(t: float, length: float, _prev: float) -> float:
    var f := 660.0 if t < length * 0.4 else 990.0
    return sin(TAU * f * t) * exp(-fmod(t, length * 0.4) * 12.0) * 0.3


## Latido grave (lub-dub), para los planos tensos.
func _heartbeat(t: float, _length: float, _prev: float) -> float:
    var first := sin(TAU * 52.0 * t) * exp(-t * 22.0)
    var t2 := maxf(t - 0.2, 0.0)
    var second := sin(TAU * 44.0 * t2) * exp(-t2 * 26.0) * (0.0 if t < 0.2 else 0.7)
    return (first + second) * 0.8


func _menu(t: float, _length: float, _prev: float) -> float:
    return sin(TAU * 1200.0 * t) * exp(-t * 60.0) * 0.35


func _page(t: float, length: float, prev: float) -> float:
    var noise := lerpf(prev, randf_range(-1.0, 1.0), 0.6)
    return noise * sin(PI * t / length) * 0.35


func _typewriter(t: float, _length: float, prev: float) -> float:
    # Teclazos irregulares y la campanita al final.
    var beat := fmod(t * 9.0, 1.0)
    var keys := lerpf(prev, randf_range(-1.0, 1.0), 0.7) * exp(-beat * 18.0) * (1.0 if t < 0.8 else 0.0)
    var t2 := maxf(t - 0.85, 0.0)
    var bell := sin(TAU * 2100.0 * t2) * exp(-t2 * 9.0) * (1.0 if t > 0.85 else 0.0)
    return keys * 0.6 + bell * 0.3


func _shotgun(t: float, _length: float, prev: float) -> float:
    # Estampido más grave y largo que la pistola.
    var noise := randf_range(-1.0, 1.0)
    var body := lerpf(prev, noise, 0.22)
    var thump := sin(TAU * 52.0 * t) * exp(-t * 9.0)
    return (body * 1.8 + thump * 1.1 + noise * exp(-t * 70.0) * 0.7) * exp(-t * 6.5)


func _rifle(t: float, _length: float, prev: float) -> float:
    # Seco y agudo.
    var noise := randf_range(-1.0, 1.0)
    return (lerpf(prev, noise, 0.5) * 1.3 + noise * exp(-t * 120.0)) * exp(-t * 16.0)


func _launcher(t: float, _length: float, prev: float) -> float:
    # "Plop" del tubo más soplido.
    var pop := sin(TAU * lerpf(160.0, 60.0, t * 3.0) * t) * exp(-t * 14.0)
    var hiss := lerpf(prev, randf_range(-1.0, 1.0), 0.6) * exp(-t * 6.0) * 0.5
    return pop * 1.2 + hiss


func _explosion(t: float, _length: float, prev: float) -> float:
    var noise := randf_range(-1.0, 1.0)
    var rumble := lerpf(prev, noise, 0.06)
    var boom := sin(TAU * lerpf(70.0, 30.0, t) * t) * exp(-t * 3.5)
    return (rumble * 3.2 + boom * 1.2 + noise * exp(-t * 30.0) * 0.8) * exp(-t * 2.2)


## Maullido corto: tono que sube y baja ("miau"), con armónicos y un poco de aire.
func _meow(t: float, length: float, prev: float) -> float:
    var base := 560.0
    var bend := 420.0
    var phase := TAU * (base * t + bend * length / PI * (1.0 - cos(PI * t / length)))
    var tone := sin(phase) + 0.55 * sin(phase * 2.0) + 0.3 * sin(phase * 3.0) + 0.12 * sin(phase * 4.0)
    var envelope := minf(t / 0.05, 1.0) * pow(1.0 - t / length, 1.4)
    # "m" inicial: más apagado al principio.
    var open := smoothstep(0.0, 0.12, t)
    var breath := lerpf(prev, randf_range(-1.0, 1.0), 0.3) * 0.08
    return (tone * 0.32 * lerpf(0.4, 1.0, open) + breath) * envelope


## Ladrido: golpe de tono que baja rápido, con ruido de garganta.
func _bark(t: float, length: float, prev: float) -> float:
    return _bark_voice(t, length, prev, 520.0)


## Ladrido grave (Kiara, perra grande).
func _bark_deep(t: float, length: float, prev: float) -> float:
    return _bark_voice(t, length, prev, 300.0)


func _bark_voice(t: float, length: float, prev: float, pitch: float) -> float:
    var f := pitch * (1.0 + 0.6 * exp(-t * 18.0))
    var phase := TAU * f * t
    var tone := sin(phase) + 0.6 * sin(phase * 2.0) + 0.35 * sin(phase * 3.0)
    var growl := lerpf(prev, randf_range(-1.0, 1.0), 0.5) * 0.35
    var envelope := minf(t / 0.012, 1.0) * exp(-t * 9.0 / length)
    return (tone * 0.4 + growl) * envelope
