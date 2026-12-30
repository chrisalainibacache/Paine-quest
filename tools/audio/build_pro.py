#!/usr/bin/env python3
"""Versión corta de sonido profesional (27-12-2026): reemplaza los golpes de bala, Skull, el latido, los
disparos y los zombies por grabaciones reales CC0, y arma el tema de persecución de Skull.
Todo sale a 44,1 kHz y Vorbis de buena calidad (los demás sonidos siguen a 32 kHz).

Fuentes (todas CC0 en OpenGameArt; descargar cada página en $AUDIO_RAW/<página>/ y descomprimir los
.zip/.7z como <archivo>_x):
- 37-hitspunches y 2-wooden-squish-splatter-sequences (Independent.nu), 40-wet-towel-clubpoundhitattack-sounds y
  metal-interactions (qubodup): golpes de bala y puerta de Skull.
- monster-sound-effects-pack y monster-sound-effects-2 (Ogrebane), silent-beast-growls4 (pauliuw): Skull.
- heartbeat-sounds (bart): latido.  the-free-firearm-sound-library (bart): disparos.
- zombies-sound-pack (artisticdude): todos los zombies salen de este paquete, para que calcen entre sí.
- chase-2 (Adiutorium): tema de Skull.

Uso: AUDIO_RAW=/ruta/raw python3 tools/audio/build_pro.py ; luego python3 tools/audio/measure_gain.py
"""
import glob, os, subprocess, sys
import numpy as np

R = 44100
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW = os.environ.get("AUDIO_RAW", "/home/user/raw")
SFX = os.path.join(ROOT, "assets/audio/sfx")
MUSIC = os.path.join(ROOT, "assets/audio/music")
rng = np.random.default_rng(27)
written = []


def load(path):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                       capture_output=True, check=True).stdout
    return np.frombuffer(b, np.float32).astype(np.float64)


def files(pattern):
    return sorted(f for f in glob.glob(os.path.join(RAW, pattern), recursive=True) if not os.path.basename(f).startswith("._"))


def env(x, ms=10):
    n = max(1, int(R * ms / 1000))
    return np.convolve(np.abs(x), np.ones(n) / n, mode="same")


def trim(x, floor_db=-50.0, pre=0.004, tail=0.08):
    e = env(x)
    peak = e.max() or 1.0
    on = np.nonzero(e > peak * 10 ** (floor_db / 20))[0]
    if len(on) == 0:
        return x
    a = max(0, on[0] - int(R * pre))
    b = min(len(x), on[-1] + int(R * tail))
    return x[a:b]


def fade(x, out=0.08, inn=0.003):
    x = x.copy()
    n = min(len(x), int(R * out))
    x[len(x) - n:] *= np.linspace(1, 0, n) ** 2
    m = min(len(x), int(R * inn))
    x[:m] *= np.linspace(0, 1, m)
    return x


def pitch(x, factor):
    """factor < 1 = más grave y más largo (cambio de velocidad, como un sampler)."""
    idx = np.arange(0, len(x) - 1, factor)
    return np.interp(idx, np.arange(len(x)), x)


def band(x, lo, hi):
    """Pasa banda suave (12 dB/oct aprox.) por FFT."""
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1 / R)
    hp = (f / lo) ** 2 / (1 + (f / lo) ** 2)
    lp = 1 / (1 + (f / hi) ** 2)
    return np.fft.irfft(X * hp * lp, n)


def mix(parts):
    n = max(int(R * off) + len(p) for p, off, _ in parts)
    y = np.zeros(n)
    for p, off, g in parts:
        o = int(R * off)
        y[o:o + len(p)] += p * g
    return y


def room(x, delays):
    y = np.concatenate([x, np.zeros(int(R * (max(d for d, _ in delays) + 0.3)))])
    for d, g in delays:
        o = int(R * d)
        y[o:o + len(x)] += x * g
    return y


def save(name, x, peak_db=-1.0, out=0.08, folder=SFX, quality=6):
    x = fade(x, out)
    x = x / (np.max(np.abs(x)) or 1.0) * 10 ** (peak_db / 20)
    path = os.path.join(folder, name + ".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f64le", "-ar", str(R), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), path], input=x.astype(np.float64).tobytes(), check=True)
    written.append((name, len(x) / R))


def remove_old(prefix, keep):
    """Borra variantes viejas que ya no existen (ej. groan_far_3 si ahora hay 2)."""
    for f in glob.glob(os.path.join(SFX, prefix + "_[0-9].ogg")):
        if int(f[-5]) > keep:
            os.remove(f)
            if os.path.exists(f + ".import"):
                os.remove(f + ".import")


def centroid(x):
    X = np.abs(np.fft.rfft(x))
    f = np.fft.rfftfreq(len(x), 1 / R)
    return float((X * f).sum() / (X.sum() or 1))


# --- Golpes de bala en carne y cabeza -------------------------------------------------------------
def impacts():
    hits = [trim(load(f)) for f in files("37-hitspunches/**/*.flac")]
    wet = [trim(load(f)) for f in files("40-wet-towel-clubpoundhitattack-sounds/**/*.flac")]
    crack = load(files("2-wooden-squish-splatter-sequences/**/crack11*")[0])
    hits.sort(key=centroid)            # de más grave a más agudo
    wet.sort(key=centroid)
    # trozos cortos del «crack» (hueso y salpicadura) para la cabeza
    e = env(crack, 5)
    peaks = [i for i in range(int(R * 0.05), len(crack) - int(R * 0.3), int(R * 0.02))
             if e[i] == e[max(0, i - 2000):i + 2000].max() and e[i] > e.max() * 0.25][:12]
    bones = [trim(crack[p - 200:p + int(R * 0.28)], -40) for p in peaks] or [crack[:int(R * 0.3)]]
    kinds = {"pistol": (len(hits) // 3, 1.0, 0.55), "light": (2 * len(hits) // 3, 1.08, 0.4), "heavy": (0, 0.86, 0.8)}
    for kind, (start, sp, wet_gain) in kinds.items():
        for i in range(5):
            h = hits[(start + i * 2) % len(hits)]
            w = wet[(start // 2 + i * 3) % len(wet)]
            body = mix([(pitch(h, sp), 0.0, 1.0), (pitch(w, sp * 0.95), 0.005, wet_gain)])
            save(f"hit_{kind}_{i + 1}", band(body, 60, 9000), -2.0, 0.06)
            head = mix([(body, 0.0, 0.9), (pitch(bones[(i + start) % len(bones)], sp), 0.0, 0.7)])
            save(f"head_{kind}_{i + 1}", band(head, 60, 11000), -1.5, 0.08)


# --- Skull: rugidos, respiración, grito, pasos y puerta ------------------------------------------------
def skull():
    mons = [load(f) for f in files("monster-sound-effects-pack/**/*.wav") + files("monster-sound-effects-2/**/*.wav")]
    mons = [trim(m) for m in mons if len(m) > R * 0.2]
    growls = [trim(load(f)) for f in files("silent-beast-growls4/*.mp3")]
    by_len = sorted(mons, key=len)
    long_ = by_len[-4:]
    low = sorted(mons, key=centroid)
    high = sorted(mons, key=centroid, reverse=True)
    # rugido lejano: el más largo, más grave, con cola de túnel
    roar = pitch(long_[-1], 0.82)
    save("creature_roar_far", room(band(roar, 40, 5000), [(0.09, 0.35), (0.21, 0.2), (0.38, 0.1)]), -1.0, 0.6)
    # grito: el más agudo y largo de los altos
    scream = max(high[:6], key=len)
    save("creature_scream_far", room(band(pitch(scream, 0.9), 80, 7000), [(0.11, 0.3), (0.26, 0.15)]), -1.0, 0.5)
    # respiración: gruñidos graves y bajos, sin ataque
    for i, g in enumerate((growls + low)[:3], 1):
        save(f"creature_breath_{i}", band(pitch(g, 0.75), 40, 3000), -4.0, 0.3)
    # pasos lejanos de algo enorme: golpe grave de los «hits» bajado una octava, con retumbo
    hits = sorted((trim(load(f)) for f in files("37-hitspunches/**/*.flac")), key=centroid)
    for i in range(3):
        step = band(pitch(hits[i * 2], 0.5), 30, 900)
        save(f"creature_step_far_{i + 1}", room(step, [(0.05, 0.4), (0.12, 0.2)]), -2.0, 0.3)
    # puerta reventada: metal + golpe grave + crujido
    metal = [trim(load(f)) for f in files("metal-interactions/**/*.wav")]
    smash = mix([(pitch(max(metal, key=len), 0.7), 0.0, 1.0), (pitch(hits[0], 0.6), 0.0, 0.9),
                 (pitch(hits[3], 0.75), 0.06, 0.5)])
    save("creature_door_smash", room(band(smash, 35, 8000), [(0.07, 0.3), (0.17, 0.15)]), -1.0, 0.4)


# --- Latido --------------------------------------------------------------------------------------
def heartbeat():
    slow = load(files("heartbeat-sounds/heartbeat_slow_0.wav")[0])
    fast = load(files("heartbeat-sounds/heartbeat_fast_0.wav")[0])
    # un «lub-dub» de cada uno (el juego lo repite al ritmo que corresponde). El segundo golpe cae a 0,30 s
    # (lento) y 0,19 s (rápido): Sfx.heartbeat() vibra el teléfono en esos mismos momentos.
    for f in glob.glob(os.path.join(SFX, "heartbeat_[0-9].ogg*")):
        os.remove(f)
    for name, x in (("heartbeat_slow_1", slow), ("heartbeat_fast_1", fast)):
        i = 1 if "slow" in name else 2
        e = env(x, 20)
        on = np.nonzero(e > e.max() * 0.2)[0]
        a = on[0]
        b = a + int(R * (0.75 if i == 1 else 0.45))
        beat = band(x[max(0, a - 200):b], 40, 2500)
        # Parlante de teléfono: casi no da bajo 150 Hz. Saturación suave para que el golpe tenga armónicos
        # en 150-600 Hz, y un toque de golpe húmedo encima, sin perder el grave en audífonos.
        drive = np.tanh(6.0 * beat / (np.max(np.abs(beat)) or 1.0))
        save(name, mix([(beat, 0.0, 0.35), (band(drive, 140, 1200), 0.0, 1.0)]), -2.0, 0.08)


# --- Zombies (un solo paquete) ------------------------------------------------------------------------
def zombies():
    z = {os.path.basename(f): trim(load(f)) for f in files("zombies-sound-pack/**/zombie-*.wav")}
    pick = lambda *names: [z[n] for n in names if n in z]
    plan = {
        "groan": (pick("zombie-17.wav", "zombie-16.wav", "zombie-21.wav", "zombie-18.wav"), 1.0, 0.12),
        "groan_short": (pick("zombie-3.wav", "zombie-4.wav", "zombie-1.wav", "zombie-15.wav"), 1.0, 0.06),
        "chase": (pick("zombie-10.wav", "zombie-12.wav", "zombie-11.wav"), 1.0, 0.06),
        "death": (pick("zombie-19.wav", "zombie-9.wav", "zombie-8.wav"), 0.9, 0.25),
        "rise": (pick("zombie-22.wav", "zombie-2.wav"), 0.82, 0.2),
    }
    for name, (clips, sp, out) in plan.items():
        remove_old(name, len(clips))
        for i, c in enumerate(clips, 1):
            save(f"{name}_{i}", band(pitch(c, sp), 70, 10000), -1.5, out)
    far = pick("zombie-20.wav", "zombie-23.wav")
    remove_old("groan_far", len(far))
    for i, c in enumerate(far, 1):
        save(f"groan_far_{i}", room(band(c, 120, 2200), [(0.15, 0.4), (0.32, 0.2)]), -6.0, 0.3)
    wet = sorted((trim(load(f)) for f in files("40-wet-towel-clubpoundhitattack-sounds/**/*.flac")), key=centroid)
    snarl = pick("zombie-5.wav", "zombie-7.wav", "zombie-6.wav")
    remove_old("bite", len(snarl))
    for i, s in enumerate(snarl, 1):
        save(f"bite_{i}", band(mix([(s, 0.0, 0.9), (wet[-1 - i * 3], 0.04, 0.9), (wet[i * 4], 0.09, 0.5)]), 60, 11000), -1.0, 0.1)


# --- Disparos (biblioteca de armas reales) ---------------------------------------------------------------
def shots_of(path, count, max_len):
    x = load(path)
    e = env(x, 2)
    thr = e.max() * 0.35
    out, i = [], 0
    while i < len(e) and len(out) < count:
        if e[i] > thr:
            seg = x[max(0, i - 120): i + int(R * max_len)]
            out.append(seg)
            i += int(R * max_len)
        else:
            i += 1
    return out


def guns():
    lib = os.path.join(RAW, "the-free-firearm-sound-library", "Prepared SFX Library_x")
    if not os.path.isdir(lib):
        print("falta la biblioteca de armas: se dejan los disparos actuales")
        return
    find = lambda pat: (glob.glob(os.path.join(lib, "**", pat), recursive=True) or [None])[0]
    plan = [("shot", "X_39P.wav", 3, 1.4), ("mauser", "A_42P.wav", 2, 1.5), ("shotgun", "N_30P.wav", 2, 1.9),
            ("shotgun", "O_21P.wav", 2, 1.9), ("rifle", "M_21P.wav", 3, 2.4)]
    count = {}
    for name, f, n, ln in plan:
        p = find(f)
        if p is None:
            print("no está", f)
            continue
        for seg in shots_of(p, n, ln):
            count[name] = count.get(name, 0) + 1
            save(f"{name}_{count[name]}", band(seg, 35, 16000), -0.5, 0.35)
    for name, n in count.items():
        remove_old(name, n)


# --- Tema de Skull ------------------------------------------------------------------------------------
def music():
    src = files("chase-2/chase.mp3")
    if not src:
        print("falta el tema de persecución")
        return
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", src[0], "-ac", "2", "-ar", str(R), "-f", "f32le", "-"],
                       capture_output=True, check=True).stdout
    st = np.frombuffer(b, np.float32).reshape(-1, 2)
    st = st / (np.abs(st).max() or 1) * 10 ** (-1 / 20)
    path = os.path.join(MUSIC, "skull.ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", path], input=st.astype(np.float32).tobytes(), check=True)
    written.append(("music/skull", len(st) / R))


if __name__ == "__main__":
    steps = sys.argv[1:] or ["impacts", "skull", "heartbeat", "zombies", "guns", "music"]
    for s in steps:
        globals()[s]()
    for n, d in written:
        print(f"{n:24s} {d:5.2f} s")
    print(len(written), "archivos")
