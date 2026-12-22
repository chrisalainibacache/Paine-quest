"""Sonidos hechos por síntesis para la escena del galpón (lápiz, papel, vagón, gota, celular). Propios: no piden crédito.
Uso: python3 tools/cinematics/galpon_salinas_sfx.py <carpeta de salida>"""
import sys, subprocess, wave, os
import numpy as np
SR = 44100; R = np.random.RandomState(7); OUT = sys.argv[1]
T = lambda d: np.arange(int(d * SR)) / SR
def band(x, lo, hi):
    f = np.fft.rfftfreq(len(x), 1 / SR); X = np.fft.rfft(x); g = 1 / (1 + (lo / np.maximum(f, 1)) ** 6) / (1 + (f / hi) ** 6); return np.fft.irfft(X * np.sqrt(g), len(x))
def noise(d, lo, hi): x = band(R.randn(int(d * SR)), lo, hi); return x / np.abs(x).max()
def lfo(d, f, seed): r = np.random.RandomState(seed); n = int(d * f) + 3; return np.interp(T(d) * f, np.arange(n), r.rand(n))
def room(x, d=0.9, wet=0.25, lo=200, hi=3500):   # galpón: cola corta y oscura
    ir = band(R.randn(int(d * SR)) * np.exp(-T(d) * 6 / d), lo, hi); ir /= np.sqrt((ir ** 2).sum()); n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n); out = np.zeros(n); out[:len(x)] = x; return out + wet * y
def put(a, b, at): i = int(at * SR); e = min(len(a), i + len(b)); a[i:e] += b[:e - i]
def save(name, x, peak=0.9):
    x = x / np.abs(x).max() * peak; n = int(0.01 * SR); x[-n:] *= np.linspace(1, 0, n); w = "/tmp/_%s.wav" % name
    with wave.open(w, "wb") as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w, "-c:a", "libvorbis", "-q:a", "4", "%s/%s.ogg" % (OUT, name)], check=True); os.remove(w)

# Lápiz: trazos cortos de distinto largo sobre papel.
x = np.zeros(int(1.5 * SR)); at = 0.03
while at < 1.35:
    d = 0.05 + R.rand() * 0.10; e = np.sin(np.pi * T(d) / d) ** 0.6; put(x, noise(d, 1800, 7500) * e * (0.5 + 0.5 * R.rand()) * (0.6 + 0.4 * np.sin(2 * np.pi * 180 * T(d))), at); at += d + 0.015 + R.rand() * 0.06
save("pencil_1", x, 0.5)
# Papel que se rasga: fibras que se cortan cada vez más rápido.
d = 0.95; t = T(d); x = noise(d, 900, 9000) * 0.25 * np.clip(t / 0.1, 0, 1) * np.exp(-np.maximum(t - 0.6, 0) * 9)
for a in np.sort(R.rand(260) ** 0.8 * 0.72): put(x, noise(0.006, 1500, 11000) * np.exp(-T(0.006) * 500) * (0.3 + R.rand()), a)
save("paper_tear_1", x, 0.75)
# Topetón lejano: hierro pesado contra hierro.
def iron(d, base, decay, seed, n=14):
    r = np.random.RandomState(seed); t = T(d); return sum(np.sin(2 * np.pi * base * (1 + i * 0.83 + r.rand() * 0.6) * t + r.rand() * 6) * np.exp(-t * decay * (0.5 + 0.35 * i)) / (1 + i * 0.5) for i in range(n))
def thump(d, f0, f1, k): t = T(d); return np.sin(2 * np.pi * (f1 * t + (f0 - f1) * (1 - np.exp(-t * k)) / k)) * np.exp(-t * 7)
x = np.zeros(int(1.6 * SR)); put(x, thump(1.0, 95, 42, 18) * 1.3, 0); put(x, iron(1.5, 118, 4.5, 3) * 0.22, 0.004); put(x, noise(0.12, 200, 2500) * np.exp(-T(0.12) * 40) * 0.7, 0); put(x, iron(0.8, 210, 9, 4) * 0.10, 0.11)
save("wagon_bump_1", room(x, 1.4, 0.5))
# Vagón rodando: rumor que crece, juntas del riel y chillido del freno.
d = 3.6; t = T(d); g = (t / d) ** 1.5; x = noise(d, 30, 180) * (0.25 + 0.9 * g) + noise(d, 300, 1600) * 0.22 * g * (0.6 + 0.4 * lfo(d, 18, 2))
at = 0.35; gap = 0.62
while at < d - 0.1:
    put(x, iron(0.4, 160, 14, int(at * 100)) * 0.12 * (0.4 + at / d) + thump(0.4, 90, 50, 30) * 0.4 * (0.3 + at / d), at); at += gap; gap = max(gap * 0.80, 0.13)
f = 1150 + 260 * (lfo(d, 5, 3) - 0.5) + 160 * t / d; ph = 2 * np.pi * np.cumsum(f) / SR; x += (np.sin(ph) + 0.6 * np.sin(2.01 * ph) + 0.3 * np.sin(3.02 * ph)) * 0.10 * np.clip((t - 0.9) / 1.6, 0, 1) * (0.35 + 0.65 * lfo(d, 9, 6))
save("wagon_roll_1", room(x, 0.8, 0.3))
# El choque: golpe grave, hierro que canta, madera que cruje y algo blando. Después, el eco.
x = np.zeros(int(3.0 * SR)); put(x, thump(1.4, 120, 34, 14) * 2.0, 0); put(x, noise(0.35, 80, 5000) * np.exp(-T(0.35) * 16) * 1.3, 0); put(x, iron(2.8, 92, 2.2, 11, 18) * 0.30, 0.003); put(x, iron(1.6, 310, 5, 12) * 0.12, 0.02)
for a in 0.03 + R.rand(26) ** 1.6 * 0.5: put(x, noise(0.03, 300, 3500) * np.exp(-T(0.03) * 130) * 0.6 * R.rand(), a)
for a in 0.06 + R.rand(40) * 0.35: put(x, noise(0.02, 150, 1100) * np.exp(-T(0.02) * 160) * 0.5 * R.rand(), a)
save("wagon_crash_1", room(x, 2.4, 0.6, 80, 2500), 0.97)
# Gota.
for k, (f0, f1) in enumerate(((1500, 850), (1250, 760), (1750, 980))):
    t = T(0.09); x = np.zeros(int(0.5 * SR)); ph = 2 * np.pi * np.cumsum(f1 + (f0 - f1) * (t / 0.09) ** 1.5) / SR; put(x, np.sin(ph) * np.exp(-t * 55), 0.01); put(x, noise(0.008, 2000, 9000) * 0.25, 0.0)
    save("drip_%d" % (k + 1), room(x, 1.0, 0.45, 500, 6000), 0.6)
# Celular vibrando dentro de un bolsillo.
x = np.zeros(int(0.75 * SR)); t = T(0.55); buzz = np.sign(np.sin(2 * np.pi * 158 * t)) * 0.5 + np.sin(2 * np.pi * 158 * t); buzz = band(buzz * (0.8 + 0.2 * np.sin(2 * np.pi * 27 * t)), 110, 1400) * np.clip(t / 0.03, 0, 1) * np.clip((0.55 - t) / 0.05, 0, 1); put(x, buzz, 0.02)
save("phone_buzz_1", x, 0.7)
# Lámpara que se mece: fierro seco.
d = 1.7; t = T(d); e = np.maximum(np.sin(2 * np.pi * 0.62 * t), 0) ** 1.5 + 0.8 * np.maximum(-np.sin(2 * np.pi * 0.62 * t), 0) ** 1.5; f = 620 + 170 * np.sin(2 * np.pi * 0.62 * t) + 60 * lfo(d, 22, 5); ph = 2 * np.pi * np.cumsum(f) / SR
save("lamp_creak_1", room((np.sin(ph) + 0.5 * np.sin(2.7 * ph) + 0.3 * np.sin(4.1 * ph)) * e * (0.3 + 0.7 * lfo(d, 60, 8)), 1.0, 0.4), 0.45)
# Viento por las rendijas de la plancha (un tramo largo, sin repetir).
d = 25.0; t = T(d); gust = np.convolve(lfo(d, 0.45, 21), np.ones(SR // 2) / (SR // 2), "same"); x = noise(d, 90, 420) * (0.35 + 0.65 * gust) + noise(d, 480, 760) * 0.22 * gust ** 2.5
save("shed_wind_1", x * np.clip(t / 1.5, 0, 1) * np.clip((d - t) / 2.0, 0, 1), 0.5)
